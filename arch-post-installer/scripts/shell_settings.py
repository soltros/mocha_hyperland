#!/usr/bin/env python3
"""Apply the Kitty and Zsh user configuration independently of the desktop."""
import datetime
import os
from pathlib import Path
import re
import shlex
import shutil
import sys

SOURCE_LINE = 'source "$HOME/.config/soltros/zshrc"'
KITTY_START = '# BEGIN arch-post-installer Catppuccin Mocha'
KITTY_END = '# END arch-post-installer Catppuccin Mocha'
KITTY_THEME = '''# BEGIN arch-post-installer Catppuccin Mocha
font_family Hack Nerd Font Mono
font_size 11.0
foreground #cdd6f4
background #1e1e2e
selection_foreground #1e1e2e
selection_background #f5e0dc
cursor #f5e0dc
cursor_text_color #1e1e2e
url_color #f5e0dc
active_border_color #cba6f7
inactive_border_color #585b70
bell_border_color #f38ba8
color0 #45475a
color1 #f38ba8
color2 #a6e3a1
color3 #f9e2af
color4 #89b4fa
color5 #f5c2e7
color6 #94e2d5
color7 #bac2de
color8 #585b70
color9 #f38ba8
color10 #a6e3a1
color11 #f9e2af
color12 #89b4fa
color13 #f5c2e7
color14 #94e2d5
color15 #a6adc8
confirm_os_window_close 0
# END arch-post-installer Catppuccin Mocha
'''


def configure_shell(root, home):
    if os.geteuid() == 0:
        raise RuntimeError('Shell settings must be written as the desktop user')
    stamp = datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f')
    backup = home / '.local/state/arch-post-installer/backups' / stamp

    def write(path, content):
        if path.exists() and path.read_text() == content:
            return
        if path.exists():
            dest = backup / path.relative_to(home)
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(path, dest)
        path.parent.mkdir(parents=True, exist_ok=True)
        temp = path.with_name(path.name + '.soltros-tmp')
        temp.write_text(content)
        temp.replace(path)

    kitty_conf = home / '.config/kitty/kitty.conf'
    kitty_text = kitty_conf.read_text() if kitty_conf.is_file() else ''
    block_pattern = re.compile(re.escape(KITTY_START) + r'.*?' + re.escape(KITTY_END) + r'\n?', re.S)
    kitty_text = block_pattern.sub('', kitty_text).rstrip()
    write(kitty_conf, (kitty_text + '\n\n' if kitty_text else '') + KITTY_THEME)

    write(home / '.config/fontconfig/conf.d/99-soltros-terminal-icons.conf', '''<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
<fontconfig>
 <match target="pattern">
  <edit name="family" mode="append" binding="strong"><string>Symbols Nerd Font Mono</string></edit>
 </match>
</fontconfig>
''')

    framework = Path('/usr/share/soltros/themes/ohmyzsh')
    if framework.exists() and not (home / '.oh-my-zsh').exists():
        shutil.copytree(framework, home / '.oh-my-zsh')
    config = 'export SOLTROS_INSTALLER_DIR=' + shlex.quote(str(root.resolve())) + '\n'
    config += (root / 'assets/zsh/soltros.zsh').read_text()
    write(home / '.config/soltros/zshrc', config)
    rc = home / '.zshrc'
    current = rc.read_text() if rc.exists() else ''
    filtered = [line for line in current.splitlines() if line.strip() not in {
        SOURCE_LINE, '# Managed Kubuntu desktop settings', '# Managed Soltros shell settings'}]
    result = '\n'.join(filtered).rstrip() + '\n\n# Managed Soltros shell settings\n' + SOURCE_LINE + '\n'
    write(rc, result)
    starship = home / '.config/starship.toml'
    if not starship.exists():
        write(starship, '# Use the standard Starship prompt and modules.\nadd_newline = true\n')
    print('Kitty Catppuccin Mocha and Zsh configuration installed. Backups:', backup)


if __name__ == '__main__':
    root_arg = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path(__file__).resolve().parents[1]
    configure_shell(root_arg, Path.home())
