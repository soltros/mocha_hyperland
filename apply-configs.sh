#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
if [[ "${EUID}" -eq 0 ]]; then
  echo 'Run apply-configs.sh as your desktop user, without sudo.' >&2
  exit 1
fi

python3 "$ROOT_DIR/arch-post-installer/scripts/user-settings.py" \
  "$ROOT_DIR/arch-post-installer"

if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] && command -v hyprctl >/dev/null; then
  hyprctl reload
  if command -v quickshell >/dev/null; then
    pkill -x quickshell 2>/dev/null || true
    nohup quickshell --path "$HOME/.local/share/hyprshell/quickshell" \
      >/dev/null 2>&1 </dev/null &
  fi
  echo 'User configuration deployed; Hyprland and Quickshell restarted.'
else
  echo 'User configuration deployed. Log into Hyprland to load it.'
fi
