#!/bin/bash
# The test pilot flies each sortie a few times: tools/tour.sh "0 1 2" "seeds" [more options]. One line for each flight.
cd "$(dirname "$0")/.." || exit 1
S=$1; SEEDS=$2; shift 2
for i in $S; do for d in $SEEDS; do
	r=$(LINES_MAX=400 tools/play.sh 200 1280 800 --sortie "$i" --seed "$d" --fast 8 --secs 700 "$@")
	echo "$r" | grep -E "SCRIPT|ERROR|WARNING" -A1 | head -4
	echo "$r" | grep RESULT | python3 -c "
import sys, json
for l in sys.stdin:
    r = json.loads(l.split('RESULT ')[1]); print('sortie %d seed $d: %s grade %s  %3d s  kills %d  acc %.0f%%  jets lost %d  score %d wave %d' % (r['sortie'] + 1, 'WON ' if r['won'] else 'LOST', r['grade'], r['time'], r['kills'], r['accuracy'] * 100, r['jets_lost'], r['score'], r['wave']), {k: int(v) for k, v in r.get('hurt', {}).items()})"
	echo "$r" | grep -q RESULT || echo "sortie $((i+1)) seed $d: NO RESULT: $(echo "$r" | grep -E ' step ' | tail -1 | cut -c1-120)"
done; done
