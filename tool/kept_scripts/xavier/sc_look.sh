#!/bin/bash
# look.sh HH:MM - what finished since then, and what failed
S=SCRATCH/sc; cd $S/j; date -u; echo "$(ls out/*.done | wc -l) of 723"
find out again2 -name '*.done' -newermt "2026-12-31 $1" 2>/dev/null | while read f; do read c t < $f; [ "$c" != 0 ] && { echo "=== $c $t $f"; tr '\r' '\n' < ${f%.done}.log | grep -A9 "\[E\]" | cut -c1-240 | head -40; }; done
for c in claim/* again2.claim/*; do n=$(basename $c); d=out; [[ $c = again2* ]] && d=again2; [ -f $d/$n.done ] || echo "claimed $n since $(stat -c %y $c | cut -c12-16)"; done
ps -eo pid,etimes,args | grep "bin/bash /tmp.*qk2\?.sh" | grep -v grep | cut -c1-90; free -g | sed -n 2p
