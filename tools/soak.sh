#!/bin/bash
# Endless at real speed for a long time, the test pilot unkillable: watches memory every 60 s. tools/soak.sh SECONDS
cd "$(dirname "$0")/.." || exit 1
AB_GAME=build/afterburn_test AB_DATA=$PWD/build/d_soak tools/run.sh $(($1 + 60)) 1280 800 -- --bot --sortie -1 --god --view cycle --secs "$1" --vol 5,5,5 > build/soak.log 2>&1 &
P=$!
while kill -0 $P 2>/dev/null; do
	sleep 60
	ps -C afterburn_test -o rss= | sort -n | tail -1 | awk -v t="$(date '+%I:%M %p')" '{printf "%s  %d MB\n", t, $1 / 1024}'
done
grep -E "SCRIPT|ERROR|AB END" build/soak.log | grep -vi wayland | sort | uniq -c | head
