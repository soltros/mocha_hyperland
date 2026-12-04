# Arch Linux Post-Installer: Hyprland profile

This is the complete `hyprland` branch snapshot used by the Mocha Hyprland
bundle. It includes the full package lists, Hyprland/Quickshell configuration,
Catppuccin GTK/Qt/SDDM/Plymouth theming, Kitty and shell settings, Thunar with
SMB/NFS/GVfs support, PipeWire, NetworkManager, Bluetooth, screenshots, and
the user settings installer.

Run from a TTY or an existing session as your regular account:

```sh
sudo bash run.sh --desktop hyprland --no-aur
```

The profile does not install AUR packages by default. The standalone bundle
also includes the settings app PKGBUILD and stages the optional `pipemixer`
AUR PKGBUILD in `~/Downloads/pipemixer/`; it never builds or installs
pipemixer automatically. Existing Plasma packages are left in place by this
sub-installer; the top-level `install.sh` offers an explicit, reviewable
Pacman removal transaction after the Hyprland setup is installed.
