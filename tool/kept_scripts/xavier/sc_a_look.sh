#!/bin/bash
L=SCRATCH/sc/a; cd $L; date -u; echo "$(ls out/*.done 2>/dev/null | wc -l) of $(wc -l < list.txt)"
grep -Lx "0 .*" out/*.done 2>/dev/null | while read f; do n=$(basename $f .done); [ -f seen/$n ] && continue; echo "=== $(cat $f) $n"; tr '\r' '\n' < out/$n.log | grep -A9 "\[E\]" | cut -c1-240 | head -30; done
for c in claim3/*; do n=$(basename $c); [ -f out/$n.done ] || echo "running $n since $(stat -c %y $c | cut -c12-16)"; done; free -g | sed -n 2p
