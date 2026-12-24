#!/bin/bash
# lab.sh <tag>  (env: BASES WEAR MOVES MOMENTS DUMP)
S=/tmp/claude-0/s/458543304456/scratchpad
cd $S/cloth3wt/apps/character_creator
timeout 3000 /opt/flutter/bin/flutter test test/_cloth_lab_test.dart --timeout none > $S/cloth3/lab_$1.log 2>&1
grep -E "^(LAB|GRID|PTS|JNT)|rror|passed|failed" $S/cloth3/lab_$1.log
