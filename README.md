# Mocha Hyprland for Arch

A reproducible Arch Linux desktop setup based on the `hyprland` branch of
[`soltros/arch-post-installer`](https://github.com/soltros/arch-post-installer).
It includes that branch’s full pacman and shell package lists, user settings,
Hyprland/Quickshell setup, and the matching
[`hyprland-settings`](https://github.com/soltros/hyprland-settings) app.

The desktop uses Hyprland with xjeffw’s Quickshell Hyprshell, Kitty, Thunar,
Catppuccin Mocha GTK and Qt styling, themed SDDM and Plymouth, and the
network, Bluetooth, PipeWire, screenshot, media, display, and file-sharing
support configured in the post-installer branch. Thunar includes GVfs SMB,
NFS, MTP, and network discovery backends. The settings app includes display,
wallpaper, Wi-Fi/Ethernet/VPN (including WireGuard), and Bluetooth controls.
Its Panel section can keep a single LG panel enabled while showing workspace
dots from every output and the globally focused window title.
Its optional Quickshell widgets include a searchable application and session
application menu (bar button or Ctrl+Shift+Space), VPN profile controls, Tailscale file send/receive, clipboard
history with QR generation, and Open-Meteo weather. Hyprland Settings supports
multiple independently placed, sized, and configured panels, including
auto-hide and intellihide. Widget visibility and placement are managed in the
app. Its system updater handles both
Pacman and installed Flatpak applications.

## Install

From a TTY or an existing desktop, clone the public repository and run the
installer from your regular account:

```sh
gh repo clone soltros/mocha_hyperland
cd mocha_hyperland
bash install.sh
```

`gh repo clone` is the GitHub CLI command for downloading the repository.
The installer asks before making system changes, updates Arch with `pacman -Syu`,
installs the branch’s package lists, applies the desktop and user
configuration, then builds and installs the bundled first-party
`hyprland-settings` PKGBUILD as your regular user. Review the scripts and
package lists before accepting the prompt.

After installing the replacement session, the installer offers to remove
installed Plasma group packages (including `plasma-meta` when present).
Pacman shows the exact removal transaction and asks you to confirm. Shared
services such as PipeWire and NetworkManager stay part of the curated setup.
The installer does not remove other desktop environments. It does not install
third-party AUR packages or use an AUR helper. The
`config/aur.txt` and `config/soltros-aur.txt` lists are included for reference,
but stay disabled. Flatpak apps listed by the post-installer are installed
through its normal package flow.

## Apply later GitHub changes

After `git pull`, deploy updated Quickshell and user configuration files with:

```sh
./apply-configs.sh
```

To pull updates and also refresh system packages and rebuild/install the
bundled `hyprland-settings` package, run `./update.sh`. These commands do not
enable third-party AUR package installation.

After installation, log out and select Hyprland in SDDM, or start Hyprland
from a TTY. Review the install report under
`~/.local/state/arch-post-installer/` if a package is unavailable in your
configured Arch repositories.

## PipeMixer (optional AUR package)

The installer copies the `pipemixer` AUR PKGBUILD to
`~/Downloads/pipemixer/PKGBUILD`. It does not build or install it. Inspect the
recipe first, then install it yourself if you choose:

```sh
cd ~/Downloads/pipemixer
makepkg -si
```

## Contents

- `arch-post-installer/`: full post-installer `hyprland` branch snapshot,
  including package lists, scripts, assets, and user configuration.
- `hyprland-settings/`: source snapshot of the settings application.
- `PKGBUILDs/hyprland-settings/PKGBUILD`: pinned first-party Arch package
  recipe used by `install.sh`.
- `optional/pipemixer/PKGBUILD`: AUR recipe staged in `~/Downloads` for your
  review and optional installation.
- `install.sh`: one entry point for the bundled setup.

The setup is Arch Linux focused and does not use Nix.

## License

GPL-3.0-only. See [LICENSE](LICENSE).
