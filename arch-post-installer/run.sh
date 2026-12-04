#!/usr/bin/env bash
# Arch Linux workstation setup; run from a complete checkout.
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
command -v python3 >/dev/null || { echo 'Python 3 is required (install with: sudo pacman -S python).' >&2; exit 1; }
exec python3 "$SCRIPT_DIR/scripts/install.py" "$@"
