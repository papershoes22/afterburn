#!/bin/bash
# Exports the game to build/afterburn (one file, nothing else needed).
cd "$(dirname "$0")/.." || exit 1
tools/lint.sh || exit 1
tools/run.sh import >/dev/null 2>&1
WHAT=${1:-Linux}                             # "Test" = the same game with the test pilot left in
OUT=$PWD/build/afterburn$([ "$WHAT" = Test ] && echo _test)
rm -f "$OUT"
CAP=()
command -v systemd-run >/dev/null && CAP=(systemd-run --user --scope --collect -q -p MemoryMax=4G)
XDG_DATA_HOME=$PWD/build/test-data "${CAP[@]}" timeout 300 \
	godot --headless --path game --export-release "$WHAT" "$OUT" 2>&1 | grep -E "ERROR|SCRIPT" | head
ls -la "$OUT"
