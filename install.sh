#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
if [[ "${EUID}" -ne 0 ]]; then
  exec sudo bash "$ROOT_DIR/install.sh" "$@"
fi

if [[ ! -r /etc/arch-release ]]; then
  echo 'This installer supports Arch Linux and Arch-based systems only.' >&2
  exit 1
fi

LOGIN_USER="${SUDO_USER:-}"
if [[ -z "$LOGIN_USER" || "$LOGIN_USER" == root ]]; then
  echo 'Run this from your regular account with: bash install.sh' >&2
  exit 1
fi
USER_HOME="$(getent passwd "$LOGIN_USER" | cut -d: -f6)"
if [[ -z "$USER_HOME" || ! -d "$USER_HOME" ]]; then
  echo "Could not resolve home directory for $LOGIN_USER" >&2
  exit 1
fi

echo 'This installs the complete Hyprland profile and its full pacman/shell package lists.'
echo 'AUR packages stay disabled. Plasma is not removed. Review README.md before continuing.'
read -r -p 'Continue? [y/N] ' answer
[[ "$answer" =~ ^[Yy]$ ]] || exit 0

bash "$ROOT_DIR/arch-post-installer/run.sh" \
  --desktop hyprland --user "$LOGIN_USER" --allow-gaps --no-aur

# Build the bundled first-party settings app as the desktop user, never as root.
BUILD_DIR="$(mktemp -d /tmp/mocha-hyprland-settings.XXXXXX)"
trap 'rm -rf -- "$BUILD_DIR"' EXIT
cp "$ROOT_DIR/PKGBUILDs/hyprland-settings/PKGBUILD" "$BUILD_DIR/PKGBUILD"
chown -R "$LOGIN_USER":"$(id -gn "$LOGIN_USER")" "$BUILD_DIR"
runuser -u "$LOGIN_USER" -- env HOME="$USER_HOME" \
  bash -c 'cd "$1" && makepkg --noconfirm --cleanbuild --clean' _ "$BUILD_DIR"
PACKAGE_FILE="$(find "$BUILD_DIR" -maxdepth 1 -type f -name 'hyprland-settings-*.pkg.tar.*' -print -quit)"
if [[ -z "$PACKAGE_FILE" ]]; then
  echo 'hyprland-settings package build completed without producing a package.' >&2
  exit 1
fi
pacman -U --needed --noconfirm "$PACKAGE_FILE"

# Remove the Plasma desktop only after the replacement session has been set
# up. Pacman displays the exact transaction and asks for a final confirmation.
mapfile -t PLASMA_PACKAGES < <(pacman -Qqg plasma 2>/dev/null || true)
if pacman -Qq plasma-meta >/dev/null 2>&1; then
  PLASMA_PACKAGES+=(plasma-meta)
fi
if (( ${#PLASMA_PACKAGES[@]} )); then
  echo
  echo 'Installed Plasma group packages:'
  printf '  %s\n' "${PLASMA_PACKAGES[@]}"
  read -r -p 'Remove these Plasma packages now? [y/N] ' remove_plasma
  if [[ "$remove_plasma" =~ ^[Yy]$ ]]; then
    pacman -Rns -- "${PLASMA_PACKAGES[@]}"
  fi
fi

# Stage the reviewed AUR recipe for an explicit, user-controlled install.
PIPEDIR="$USER_HOME/Downloads/pipemixer"
install -d -o "$LOGIN_USER" -g "$(id -gn "$LOGIN_USER")" "$PIPEDIR"
if [[ -e "$PIPEDIR/PKGBUILD" ]] && ! cmp -s "$ROOT_DIR/optional/pipemixer/PKGBUILD" "$PIPEDIR/PKGBUILD"; then
  cp -a "$PIPEDIR/PKGBUILD" "$PIPEDIR/PKGBUILD.backup.$(date +%Y%m%d-%H%M%S)"
fi
install -o "$LOGIN_USER" -g "$(id -gn "$LOGIN_USER")" -m 0644 \
  "$ROOT_DIR/optional/pipemixer/PKGBUILD" "$PIPEDIR/PKGBUILD"

echo
echo 'Setup complete. Review the pipemixer PKGBUILD, then install it yourself if desired:'
echo "  $PIPEDIR/PKGBUILD"
echo "  cd '$PIPEDIR' && makepkg -si"
echo 'The AUR package has not been built or installed automatically.'
echo 'Log out and select Hyprland in SDDM, or start it from a TTY.'
