#!/bin/bash
# Builds every model (Blender) into game/data/models.bin.gz, then cuts the buildings into rooms (game/data/rooms.json).
cd "$(dirname "$0")/.." || exit 1
PY=$(python3 -c 'import sys; print(sys.executable)')  # (the one with numpy, whatever local.sh puts first)
# shellcheck disable=SC1091
[ -f tools/local.sh ] && source tools/local.sh       # this computer's own paths, not in git
CAP=()
command -v systemd-run >/dev/null && CAP=(systemd-run --user --scope --collect -q -p MemoryMax=6G)
"${CAP[@]}" "$(command -v blender)" -b --factory-startup -P tools/models.py || exit 1
"${CAP[@]}" "$PY" tools/rooms.py
