#!/bin/bash
# legs.sh <tag>
S=/tmp/claude-0/s/458543304456/scratchpad
cd $S/cloth3wt/apps/character_creator
timeout 5400 /opt/flutter/bin/flutter test test/skirt_legs_test.dart --timeout none --reporter expanded > $S/cloth3/legs_$1.log 2>&1
python3 $S/cloth2/ext.py $S/cloth3/legs_$1.log > $S/cloth3/legs_$1.txt
python3 $S/cloth/cmp.py $S/cloth2/legs_head.txt $S/cloth3/legs_$1.txt > $S/cloth3/legs_$1.cmp
tail -3 $S/cloth3/legs_$1.log >> $S/cloth3/legs_$1.cmp
