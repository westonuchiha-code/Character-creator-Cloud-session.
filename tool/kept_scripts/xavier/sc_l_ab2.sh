#!/bin/bash
# ab2.sh: the random characters' export on main and on lighter-meshes at the same time, without the time limit.
export PATH=/opt/flutter/bin:$PATH; S=SCRATCH; L=$S/sc/l
for t in wt_join wt_light; do (cd $S/$t/apps/character_creator; flutter test -j 1 --ignore-timeouts test/random_export_test.dart > $L/ab_rnd_$t.log 2>&1) & sleep 10; done; wait
for t in wt_join wt_light; do echo "$t $(tr '\r' '\n' < $L/ab_rnd_$t.log | grep -E '^[0-9]+:' | tail -1 | cut -c1-90)"; done
