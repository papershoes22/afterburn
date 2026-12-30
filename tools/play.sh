#!/bin/bash
# The test pilot flies: tools/play.sh SECONDS WIDTH HEIGHT --sortie 0 [--view cockpit] [--shots EVERY] ...
# Pictures land in build/s, the sheet in build/s/sheet.png.
# shellcheck disable=SC2086,SC2046,SC2012
cd "$(dirname "$0")/.." || exit 1
T=$1; W=$2; H=$3; shift 3
D=${AB_OUT:-$PWD/build/s}
A=()
while [ $# -gt 0 ]; do
	if [ "$1" = --shots ]; then A+=(--shots "$D,$2"); rm -rf "$D"; mkdir -p "$D"; shift; else A+=("$1"); fi
	shift
done
tools/run.sh "$T" "$W" "$H" ${AB_GODOT:-} -- ${AB_WHO:---bot} --quiet "${A[@]}" 2>&1 | grep -E "^AB|SCRIPT|ERROR|WARNING|at:" | grep -viE "wayland|setup2|Gamescope|main.cpp" | awk '!seen[$0]++' | head -"${LINES_MAX:-70}"
# (all pictures on one sheet, but not hundreds of them: 457 took 9.5 GB of memory)
if [ -d "$D" ] && ls "$D"/s*.png >/dev/null 2>&1 && [ "$(ls "$D"/s[0-9]*.png | wc -l)" -le 60 ]; then montage $(ls "$D"/s[0-9]*.png) -tile "${TILE:-3x}" -geometry "${GEO:-640x400}+3+3" -background '#222' "$D/sheet.png" 2>/dev/null; ls "$D" | wc -l; fi
