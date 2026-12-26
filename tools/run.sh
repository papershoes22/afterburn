#!/bin/bash
# Runs the game (or one of its test scenes) in a window nobody sees, memory-capped, saves in a scratch folder.
#   tools/run.sh SECONDS WIDTH HEIGHT [godot arguments] -- [game arguments]
#   AB_GAME=build/afterburn_test tools/run.sh ...   the exported game instead of the project
#   tools/run.sh import                 lets Godot read new files
#   AB_WINDOW=1 tools/run.sh ...        in a window you can see (also what happens without gamescope)
HERE=$(cd "$(dirname "$0")/.." && pwd)
export XDG_DATA_HOME=${AB_DATA:-$HERE/build/test-data}
mkdir -p "$XDG_DATA_HOME/godot"
[ -e "$XDG_DATA_HOME/godot/export_templates" ] || ln -s "$HOME/.local/share/godot/export_templates" "$XDG_DATA_HOME/godot/export_templates"
CAP=()
command -v systemd-run >/dev/null && CAP=(systemd-run --user --scope --collect -q -p MemoryMax=4G -p MemorySwapMax=1G)
if [ "$1" = import ]; then
	exec "${CAP[@]}" timeout -k 10 200 godot --headless --path "$HERE/game" --import
fi
SECS=$1; W=$2; H=$3; shift 3
GAME=(godot --path "$HERE/game")
[ -n "${AB_GAME:-}" ] && GAME=("$HERE/$AB_GAME")
# (no session bus for it: a test nobody sees must not ask the desktop to keep the screen on)
if [ -n "${AB_WINDOW:-}" ] || ! command -v gamescope >/dev/null; then
	exec "${CAP[@]}" timeout -k 10 "$SECS" "${GAME[@]}" --windowed --resolution "${W}x$H" --audio-driver Dummy "$@"
fi
exec "${CAP[@]}" timeout -k 10 "$SECS" \
	gamescope --backend headless -r "${AB_HZ:-60}" -W "$W" -H "$H" -w "$W" -h "$H" -- \
	env DBUS_SESSION_BUS_ADDRESS=disabled: "${GAME[@]}" --audio-driver Dummy "$@"
