#!/bin/bash
# Checks all the code: gdlint (from gdtoolkit), ruff and shellcheck. It must say "all clean".
cd "$(dirname "$0")/.." || exit 1
# shellcheck disable=SC1091
[ -f tools/local.sh ] && source tools/local.sh       # this computer's own paths, not in git
for t in gdlint ruff shellcheck; do
	command -v $t >/dev/null || { echo "Not checked: $t is missing (README.md, 'The tools')."; exit 1; }
done
bad=0
gdlint game/*.gd game/dev/*.gd || bad=1
ruff check -q --no-cache --select E,F,W --ignore E501,E731,E741,E402,E701,E702 tools/*.py || bad=1
python3 tools/names.py || bad=1                        # one name for two things: a file that won't load
shopt -s extglob
shellcheck -S warning tools/!(local).sh || bad=1
[ $bad = 0 ] && echo "all clean"
exit $bad
