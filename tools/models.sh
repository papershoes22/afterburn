#!/bin/bash
# Builds every model (Blender) into game/data/models.bin.gz.
cd "$(dirname "$0")/.." || exit 1
# shellcheck disable=SC1091
[ -f tools/local.sh ] && source tools/local.sh       # this computer's own paths, not in git
CAP=()
command -v systemd-run >/dev/null && CAP=(systemd-run --user --scope --collect -q -p MemoryMax=6G)
exec "${CAP[@]}" "$(command -v blender)" -b --factory-startup -P tools/models.py
