#!/bin/bash
# ab.sh: the same cloth tests on main and on lighter-meshes at the same time, without the time limit.
export PATH=/opt/flutter/bin:$PATH; S=SCRATCH; L=$S/sc/l
for p in "skirt:^(Small|Large) frame.*long skirt" "jeans:^(Mini|Extreme).*baggy jeans"; do for t in wt_join wt_light; do
 (cd $S/$t/apps/character_creator; flutter test -j 1 --ignore-timeouts --name "${p#*:}" test/cloth_moves_test.dart > $L/ab_${p%%:*}_$t.log 2>&1) & sleep 10; done; done; wait
for f in $L/ab_*.log; do echo "== $f"; tr '\r' '\n' < $f | grep -E "^[0-9]+:[0-9]+ |stretched" | cut -c1-130 | awk '!s[$0]++'; done
