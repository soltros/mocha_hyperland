#!/usr/bin/env python3
"""Install the portable Catppuccin Mocha Hyprland profile on Arch Linux."""
import argparse
import configparser
import datetime
import hashlib
import io
import json
import os
from pathlib import Path
import pwd
import re
import shlex
import shutil
import subprocess
import sys
import tarfile
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
DESKTOPS = json.loads((ROOT / 'config/desktops.json').read_text())
AUR_PKGBUILDS_REPO = 'https://github.com/soltros/aur_pkgbuilds.git'


def lines(name):
    return [s.strip() for s in (ROOT / 'config' / name).read_text().splitlines()
            if s.strip() and not s.startswith('#')]


def parse_args(argv=None):
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--desktop', choices=sorted(DESKTOPS), default='hyprland',
                   help='Desktop profile to install (default: hyprland)')
    p.add_argument('--dry-run', action='store_true', help='Print plan without changing anything or using the network')
    p.add_argument('--user', help='Existing desktop user (defaults to sudo caller)')
    p.add_argument('--aur', action='store_true', help='Opt in to custom and third-party AUR packages')
    p.add_argument('--no-aur', action='store_true', help='Disable all AUR packages (kept for compatibility)')
    p.add_argument('--no-flatpak', action='store_true', help='Skip optional Flatpak packages')
    p.add_argument('--pkgbuilds-dir', type=Path, help='Use an existing local aur_pkgbuilds checkout instead of cloning')
    p.add_argument('--allow-gaps', action='store_true', help='Exit zero despite documented gaps; failures still exit nonzero')
    p.add_argument('--antigravity-only', action='store_true', help='Install the official Antigravity CLI as the desktop user, without system setup')
    p.add_argument('--shell-only', action='store_true', help='Install and repair Zsh, Starship and aliases without system packages or desktop themes')
    p.add_argument('--user-settings', action='store_true', help='Apply desktop settings only, as your normal user')
    return p.parse_args(argv)


def os_release(path=Path('/etc/os-release')):
    return dict(line.split('=', 1)[0:2] for line in path.read_text().replace('"', '').splitlines() if '=' in line)


def safe_extract(archive, destination):
    """Do not permit an upstream archive to write outside the staging directory."""
    destination = destination.resolve()
    with tarfile.open(archive) as tar:
        for m in tar.getmembers():
            dest = (destination / m.name).resolve()
            if not dest.is_relative_to(destination) or m.isdev() or m.isfifo():
                raise ValueError(f'Unsafe archive member: {m.name}')
            if m.issym() or m.islnk():
                base = dest.parent if m.issym() else destination
                if not (base / m.linkname).resolve().is_relative_to(destination):
                    raise ValueError(f'Unsafe archive link: {m.name}')
        tar.extractall(destination, filter='data')


def safe_unzip(archive, destination):
    destination = destination.resolve()
    with zipfile.ZipFile(archive) as z:
        for m in z.infolist():
            target = (destination / m.filename).resolve()
            if not target.is_relative_to(destination):
                raise ValueError(f'Unsafe ZIP member: {m.filename}')
            if (m.external_attr >> 16) & 0o170000 == 0o120000:
                link = z.read(m).decode()
                if not (target.parent / link).resolve().is_relative_to(destination):
                    raise ValueError(f'Unsafe ZIP link: {m.filename}')
                target.parent.mkdir(parents=True, exist_ok=True)
                target.symlink_to(link)
            elif m.is_dir():
                target.mkdir(parents=True, exist_ok=True)
            else:
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_bytes(z.read(m))
                target.chmod((m.external_attr >> 16) & 0o777 or 0o644)


def merge_resource_tree(source, destination):
    """Overlay managed resources without following old destination symlinks."""
    source, destination = Path(source), Path(destination)
    if destination.is_symlink():
        destination.unlink()
    destination.mkdir(parents=True, exist_ok=True)
    for item in source.iterdir():
        target = destination / item.name
        if item.is_symlink():
            if target.is_symlink() or target.is_file():
                target.unlink()
            target.symlink_to(os.readlink(item))
        elif item.is_dir():
            merge_resource_tree(item, target)
        else:
            if target.is_symlink():
                target.unlink()
            shutil.copy2(item, target)


def enable_multilib_text(text):
    """Uncomment [multilib] and its Include line in /etc/pacman.conf."""
    pattern = re.compile(r'(?m)^#\[multilib\]\n#Include = /etc/pacman\.d/mirrorlist$')
    if pattern.search(text):
        return pattern.sub('[multilib]\nInclude = /etc/pacman.d/mirrorlist', text, count=1)
    if '[multilib]' not in text:
        return text.rstrip() + '\n\n[multilib]\nInclude = /etc/pacman.d/mirrorlist\n'
    return text


class Installer:
    def __init__(self, args):
        self.args = args
        self.user = args.user or os.environ.get('SUDO_USER') or pwd.getpwuid(os.getuid()).pw_name
        self.desktop = DESKTOPS[args.desktop]
        self.account = pwd.getpwnam(self.user)
        self.home = Path(self.account.pw_dir)
        self.failures = []
        self.gaps = {}
        stamp = datetime.datetime.now(datetime.timezone.utc).strftime('%Y%m%dT%H%M%S.%fZ')
        self.backup = Path('/var/backups/arch-post-installer') / stamp
        self.cache = Path('/var/cache/arch-post-installer')
        self.state = Path('/var/lib/arch-post-installer')

    def run(self, *cmd, user=False, check=True, capture=False, **kwargs):
        cmd = list(map(str, cmd))
        if user:
            cmd = ['runuser', '-u', self.user, '--', 'env', f'HOME={self.home}',
                   f'XDG_CONFIG_HOME={self.home}/.config',
                   f'XDG_DATA_HOME={self.home}/.local/share',
                   f'XDG_RUNTIME_DIR=/run/user/{self.account.pw_uid}',
                   f'DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/{self.account.pw_uid}/bus'] + cmd
        print('+', shlex.join(cmd), flush=True)
        return subprocess.run(cmd, check=check, text=True, capture_output=capture, **kwargs)

    def attempt(self, label, action):
        try:
            action()
        except (subprocess.SubprocessError, OSError, ValueError, RuntimeError) as exc:
            self.failures.append(f'{label}: {exc}')
            print(f'FAILED: {label}: {exc}', file=sys.stderr, flush=True)

    def write(self, path, text, mode=0o644):
        p = Path(path)
        if p.exists() and p.read_text() == text:
            return
        if p.exists() or p.is_symlink():
            b = self.backup / str(p).lstrip('/')
            b.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(p, b, follow_symlinks=True)
        p.parent.mkdir(parents=True, exist_ok=True)
        with tempfile.NamedTemporaryFile(mode='w', dir=p.parent, delete=False) as f:
            f.write(text)
        os.chmod(f.name, mode)
        os.replace(f.name, p)

    def pacman(self, packages):
        available = []
        for package in packages:
            # base-devel is a pacman group, installed explicitly by system().
            if package == 'base-devel':
                continue
            probe = self.run('pacman', '-Si', package, check=False, capture=True)
            if probe.returncode != 0:
                self.gaps[package] = 'Package not found in configured pacman repositories.'
            else:
                available.append(package)
        if available:
            self.run('pacman', '-S', '--needed', '--noconfirm', *available)

    def ensure_aur_helper(self):
        for helper in ('yay', 'paru'):
            if shutil.which(helper):
                return helper
        with tempfile.TemporaryDirectory(prefix='yay-bin-') as tmp:
            tmp_path = Path(tmp)
            self.run('chown', f'{self.user}:{self.account.pw_gid}', tmp_path)
            self.run('git', 'clone', '--depth=1', 'https://aur.archlinux.org/yay-bin.git', tmp_path / 'yay-bin', user=True)
            self.run('makepkg', '-si', '--noconfirm', cwd=tmp_path / 'yay-bin', user=True)
        return 'yay'

    def install_soltros_pkgbuilds(self):
        pkgbuilds_dir = self.args.pkgbuilds_dir
        if not pkgbuilds_dir:
            local_sibling = ROOT.parent / 'aur_pkgbuilds'
            if local_sibling.is_dir():
                pkgbuilds_dir = local_sibling
        temp_dir = None
        if not pkgbuilds_dir:
            temp_dir = tempfile.TemporaryDirectory(prefix='soltros-aur-')
            pkgbuilds_dir = Path(temp_dir.name) / 'aur_pkgbuilds'
            self.run('chown', f'{self.user}:{self.account.pw_gid}', temp_dir.name)
            self.run('git', 'clone', '--depth=1', AUR_PKGBUILDS_REPO, pkgbuilds_dir, user=True)
        try:
            for pkg in lines('soltros-aur.txt'):
                pkg_dir = pkgbuilds_dir / pkg
                if not (pkg_dir / 'PKGBUILD').is_file():
                    self.gaps[pkg] = f'Missing PKGBUILD in {pkgbuilds_dir}'
                    continue
                self.attempt(f'soltros PKGBUILD {pkg}', lambda d=pkg_dir: self.run(
                    'makepkg', '-si', '--needed', '--noconfirm', cwd=d, user=True
                ))
        finally:
            if temp_dir is not None:
                temp_dir.cleanup()

    def antigravity(self):
        script = ROOT / 'scripts/install-antigravity.sh'
        if os.geteuid() == 0:
            if self.account.pw_uid == 0:
                raise RuntimeError('Select a non-root desktop account with --user, or run without sudo.')
            self.run('bash', script, user=True)
        else:
            if os.getuid() != self.account.pw_uid:
                raise RuntimeError('Use sudo with --user to install for a different desktop account.')
            self.run('bash', script)

    def set_default_shell(self):
        desired = '/usr/bin/zsh'
        if os.path.realpath(pwd.getpwnam(self.user).pw_shell) != os.path.realpath(desired):
            self.run('usermod', '-s', desired, self.user)
        actual = pwd.getpwnam(self.user).pw_shell
        if os.path.realpath(actual) != os.path.realpath(desired):
            raise RuntimeError(f'Login shell for {self.user} is still {actual}; expected {desired}.')
        print(f'Default login shell verified for {self.user}: {actual}. Log out and back in to refresh SHELL.')

    def shell(self):
        self.run('pacman', '-Syu', '--noconfirm')
        self.pacman(lines('shell-pacman.txt'))
        self.set_default_shell()
        self.run('starship', '--version')
        resources = json.loads((ROOT / 'config/themes.json').read_text())
        symbols = next(item for item in resources if item['name'] == 'nerd-fonts')
        self.theme(symbols)
        terminal_font = next(item for item in resources if item['name'] == 'terminal-font')
        self.theme(terminal_font)
        self.run('fc-cache', '-f')
        framework = next(item for item in resources if item['name'] == 'ohmyzsh')
        self.attempt('Oh My Zsh framework', lambda: self.theme(framework))
        self.run('python3', ROOT / 'scripts/shell_settings.py', ROOT, user=True)
        self.run('zsh', '-ic', '[[ "$STARSHIP_SHELL" = zsh ]] && command -v starship && alias ll && alias pac-search && whence -w urb', user=True)

    def system(self):
        pacman_conf = Path('/etc/pacman.conf')
        if pacman_conf.is_file():
            self.write(pacman_conf, enable_multilib_text(pacman_conf.read_text()))
        self.run('pacman', '-Syu', '--noconfirm')
        self.run('pacman', '-S', '--needed', '--noconfirm', 'base-devel')
        self.pacman(lines('pacman.txt') + self.desktop['packages'])
        for group in ['input', 'uinput', 'video', 'render']:
            self.run('groupadd', '-f', group)
            self.run('usermod', '-aG', group, self.user)
        locale_gen = Path('/etc/locale.gen')
        if locale_gen.is_file():
            text = locale_gen.read_text()
            if '#en_US.UTF-8 UTF-8' in text:
                self.write(locale_gen, text.replace('#en_US.UTF-8 UTF-8', 'en_US.UTF-8 UTF-8', 1))
        self.run('locale-gen')
        self.write('/etc/locale.conf', 'LANG=en_US.UTF-8\n')
        self.write(
            '/etc/udev/rules.d/90-mocha-hyprland-uinput.rules',
            'KERNEL=="uinput", GROUP="uinput", MODE="0660", OPTIONS+="static_node=uinput"\n',
        )
        bluetooth = Path('/etc/bluetooth/main.conf')
        settings = configparser.ConfigParser(strict=False, interpolation=None)
        settings.optionxform = str
        if bluetooth.exists():
            settings.read(bluetooth)
        for section, key, value in [('General', 'ControllerMode', 'dual'), ('Policy', 'AutoEnable', 'true')]:
            if not settings.has_section(section):
                settings.add_section(section)
            settings.set(section, key, value)
        stream = io.StringIO()
        settings.write(stream)
        self.write(bluetooth, stream.getvalue())
        self.run('udevadm', 'control', '--reload-rules')
        self.run('systemctl', 'daemon-reload')
        dm = self.desktop['display_manager']
        for service in ['NetworkManager', 'bluetooth']:
            self.run('systemctl', 'enable', '--now', service)
        for service in ['cups', dm]:
            self.attempt(service, lambda s=service: self.run('systemctl', 'enable', *([] if s == dm else ['--now']), s))
        self.run('modprobe', 'uinput')
        if shutil.which('mkinitcpio'):
            self.run('mkinitcpio', '-P')
        if shutil.which('grub-mkconfig') and Path('/boot/grub/grub.cfg').exists():
            self.run('grub-mkconfig', '-o', '/boot/grub/grub.cfg')

    def apps(self):
        if self.args.aur and not self.args.no_aur:
            self.install_soltros_pkgbuilds()
            helper = self.ensure_aur_helper()
            for pkg in lines('aur.txt'):
                self.attempt(f'AUR {pkg}', lambda p=pkg: self.run(helper, '-S', '--needed', '--noconfirm', p, user=True))
        if not self.args.no_flatpak:
            flatpaks = lines('flatpak.txt')
            if flatpaks:
                self.run('flatpak', 'remote-add', '--system', '--if-not-exists', 'flathub', 'https://dl.flathub.org/repo/flathub.flatpakrepo')
                for app in flatpaks:
                    self.attempt(f'Flatpak {app}', lambda a=app: self.run('flatpak', 'install', '--system', '-y', '--noninteractive', 'flathub', a))

    def themes(self):
        allowed = set(self.desktop['themes'])
        for spec in json.loads((ROOT / 'config/themes.json').read_text()):
            if spec['name'] in ['nerd-fonts', 'terminal-font', 'ohmyzsh']:
                continue
            if spec['name'] not in allowed:
                continue
            self.attempt('theme ' + spec['name'], lambda item=spec: self.theme(item))
        self.attempt('Kvantum Catppuccin theme', self.kvantum_theme)

    def kvantum_theme(self):
        commit = '71105d224fef95dd023691303477ce3eea487457'
        with tempfile.TemporaryDirectory(prefix='catppuccin-kvantum-') as temporary:
            checkout = Path(temporary) / 'kvantum'
            self.run('git', 'clone', '--filter=blob:none', '--no-checkout',
                     'https://github.com/catppuccin/kvantum.git', checkout)
            self.run('git', '-C', checkout, 'checkout', '--detach', commit)
            source = checkout / 'themes/catppuccin-mocha-blue'
            if not (source / 'catppuccin-mocha-blue.kvconfig').is_file():
                raise RuntimeError('Pinned Catppuccin Kvantum theme files are missing')
            merge_resource_tree(source, '/usr/share/Kvantum/catppuccin-mocha-blue')
        self.write('/etc/xdg/Kvantum/kvantum.kvconfig', '[General]\ntheme=catppuccin-mocha-blue\n')

    def theme(self, spec):
        path = self.cache / spec['sha256']
        if not path.exists() or hashlib.sha256(path.read_bytes()).hexdigest() != spec['sha256']:
            self.run('curl', '-fL', '--retry', '3', '--proto', '=https', spec['url'], '-o', path)
        if hashlib.sha256(path.read_bytes()).hexdigest() != spec['sha256']:
            raise ValueError('Theme SHA256 mismatch: ' + spec['name'])
        if spec['format'] == 'font':
            dest = Path('/usr/local/share/fonts/RobotoMono.ttf')
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(path, dest)
            return
        with tempfile.TemporaryDirectory() as temp:
            unpack = Path(temp) / 'unpack'
            unpack.mkdir()
            if spec['format'] == 'zip':
                safe_unzip(path, unpack)
            else:
                safe_extract(path, unpack)
            name = spec['name']
            candidates = sorted(p for p in unpack.iterdir() if p.is_dir())
            if name == 'gtk':
                # Catppuccin publishes default, hdpi, and xhdpi variants in
                # one archive. The high-DPI variants contain only xfwm4;
                # choose the actual GTK theme tree for GTK applications.
                source = next((p for p in candidates if (p / 'gtk-3.0').is_dir()), None)
                if source is None:
                    raise RuntimeError('Catppuccin archive has no GTK 3 theme directory')
            else:
                source = candidates[0] if candidates else unpack
            targets = {
                'gtk': '/usr/share/themes/catppuccin-mocha-blue-standard',
                'cursors': '/usr/share/icons/catppuccin-mocha-dark-cursors',
                'sddm': '/usr/share/sddm/themes/catppuccin-mocha-blue',
                'nerd-fonts': '/usr/local/share/fonts/soltros-symbols',
                'terminal-font': '/usr/local/share/fonts/soltros-terminal',
                'ohmyzsh': '/usr/share/soltros/themes/ohmyzsh',
                'plymouth': '/usr/share/plymouth/themes/catppuccin-mocha',
            }
            if name in ['nerd-fonts', 'terminal-font']:
                source = unpack
            if name == 'plymouth':
                source /= 'themes/catppuccin-mocha'
            merge_resource_tree(source, targets[name])
            if name == 'sddm':
                self.write('/etc/sddm.conf.d/90-soltros.conf', '[Theme]\nCurrent=catppuccin-mocha-blue\n[General]\nDisplayServer=wayland\n')
            if name == 'plymouth':
                self.configure_plymouth_boot()

    def configure_plymouth_boot(self):
        mkinitcpio = Path('/etc/mkinitcpio.conf')
        if mkinitcpio.is_file():
            text = mkinitcpio.read_text()
            match = re.search(r'(?m)^HOOKS=\(([^)]*)\)', text)
            if match and 'plymouth' not in match.group(1).split():
                hooks = match.group(1).split()
                anchor = 'systemd' if 'systemd' in hooks else 'udev'
                if anchor not in hooks:
                    raise RuntimeError('Could not find systemd or udev in mkinitcpio HOOKS')
                hooks.insert(hooks.index(anchor) + 1, 'plymouth')
                text = text[:match.start(1)] + ' '.join(hooks) + text[match.end(1):]
                self.write(mkinitcpio, text)
        grub_defaults = Path('/etc/default/grub')
        if grub_defaults.is_file():
            text = grub_defaults.read_text()
            match = re.search(r'(?m)^GRUB_CMDLINE_LINUX_DEFAULT="([^"]*)"', text)
            if match and 'splash' not in match.group(1).split():
                params = (match.group(1) + ' splash').strip()
                text = text[:match.start(1)] + params + text[match.end(1):]
                self.write(grub_defaults, text)
        if shutil.which('plymouth-set-default-theme'):
            self.run('plymouth-set-default-theme', '-R', 'catppuccin-mocha')
        if shutil.which('grub-mkconfig') and Path('/boot/grub/grub.cfg').exists():
            self.run('grub-mkconfig', '-o', '/boot/grub/grub.cfg')

    def user_files(self):
        self.run('python3', ROOT / 'scripts/user-settings.py', ROOT, user=True)

    def plan(self):
        print(f"Target: Arch Linux x86_64; {self.desktop['label']}.")
        print('User:', self.user)
        if self.args.antigravity_only:
            print('Install official Antigravity CLI as', self.user, 'under', self.home / '.local/bin/agy')
            return
        if self.args.shell_only:
            print('Shell packages:', ' '.join(lines('shell-pacman.txt')))
            print('Apply Zsh, Starship, history, completions, git/sudo plugins and pacman aliases only.')
            return
        print('Pacman (base):', ' '.join(lines('pacman.txt')))
        print(f"Pacman ({self.args.desktop}):", ' '.join(self.desktop['packages']))
        print('Display manager:', self.desktop['display_manager'])
        if self.args.aur and not self.args.no_aur:
            print('Soltros AUR PKGBUILDs (from soltros/aur_pkgbuilds):', ' '.join(lines('soltros-aur.txt')))
            print('Third-party AUR packages:', ' '.join(lines('aur.txt')))
        else:
            print('AUR packages: skipped (pass --aur to opt in).')
        if not self.args.no_flatpak:
            print('Flatpak packages:', ' '.join(lines('flatpak.txt')))
        print('Apply: multilib, Hyprland and Quickshell, Kitty, Thunar with SMB/NFS GVfs backends, NetworkManager, Bluetooth, CUPS, PipeWire, locale, Zsh, fonts, and Catppuccin Mocha GTK/Qt/SDDM/Plymouth themes.')

    def main(self):
        self.plan()
        if self.args.dry_run:
            return 0
        if self.args.shell_only and self.args.antigravity_only:
            raise RuntimeError('Run --shell-only and --antigravity-only separately.')
        if self.args.antigravity_only:
            self.antigravity()
            return 0
        release = os_release()
        if release.get('ID') != 'arch' and 'arch' not in release.get('ID_LIKE', ''):
            raise RuntimeError('Only Arch Linux (or Arch-based distributions) is supported.')
        if os.uname().machine != 'x86_64':
            raise RuntimeError('This desktop hardware profile requires x86_64.')
        if self.args.user_settings:
            if os.geteuid() == 0:
                raise RuntimeError('Run --user-settings without sudo, as your desktop user.')
            return subprocess.call(['python3', str(ROOT / 'scripts/user-settings.py'), str(ROOT)])
        if os.geteuid() != 0 or self.account.pw_uid == 0:
            raise RuntimeError('Run sudo bash run.sh from your desktop account, or specify --user.')
        self.cache.mkdir(parents=True, exist_ok=True)
        self.state.mkdir(parents=True, exist_ok=True)
        self.backup.mkdir(parents=True, mode=0o700)
        try:
            self.shell()
            if self.args.shell_only:
                return 1 if self.failures else 0
            self.system()
            self.apps()
            self.themes()
            self.attempt('desktop settings', self.user_files)
        except (subprocess.SubprocessError, OSError, ValueError, RuntimeError) as exc:
            self.failures.append(str(exc))
        report = {'failures': self.failures, 'known_gaps': self.gaps, 'backups': str(self.backup)}
        self.write(self.state / 'last-report.json', json.dumps(report, indent=2) + '\n')
        print(json.dumps(report, indent=2))
        print('Log out/reboot after reviewing the report. Authenticate with sudo tailscale up and codex login separately.')
        return 1 if self.failures else (0 if self.args.allow_gaps or not self.gaps else 2)


if __name__ == '__main__':
    try:
        sys.exit(Installer(parse_args()).main())
    except (RuntimeError, OSError, subprocess.SubprocessError) as exc:
        print(f'ERROR: {exc}', file=sys.stderr)
        sys.exit(1)
