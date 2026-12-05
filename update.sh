#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
if [[ ! -d "$ROOT_DIR/.git" ]]; then
  echo 'Run this from a Git checkout of soltros/mocha_hyperland.' >&2
  exit 1
fi

git -C "$ROOT_DIR" pull --ff-only origin main
exec bash "$ROOT_DIR/install.sh" "$@"
