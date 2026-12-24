#!/bin/bash
# tools/look.sh world : renders the world's test views and puts them on one sheet (build/look/sheet.png)
cd "$(dirname "$0")/.." || exit 1
rm -f build/look/*.png; mkdir -p build/look
tools/run.sh 90 1280 800 "res://dev/look_$1.tscn" -- --out "$PWD/build/look" 2>&1 | grep -E "ERROR|WARN|at:|SCRIPT|^AB" | grep -viE "wayland|setup2|Gamescope WSI" | head -20
montage build/look/*.png -tile "${2:-2x}" -geometry +4+4 -background '#222' build/look/sheet.png 2>/dev/null
ls build/look | tr '\n' ' '
