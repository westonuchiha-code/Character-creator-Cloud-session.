#!/bin/bash
# after the big run: whatever failed there, on main
S=SCRATCH
while pgrep -f "$S/alltests.sh" >/dev/null; do sleep 20; done
for c in $S/tlogs/wt_spatter/*/*.code; do grep -q '^0 ' $c || echo "$(basename $(dirname $c)) $(basename $c .code).dart"; done | xargs -r -P2 -L1 $S/onetest.sh wt_main
ls $S/tlogs/wt_spatter/*/*.code | wc -l; for c in $S/tlogs/wt_spatter/*/*.code; do grep -q '^0 ' $c || { m=${c/wt_spatter/wt_main}; echo "$c $(cat $c) main: $(cat $m)"; }; done
