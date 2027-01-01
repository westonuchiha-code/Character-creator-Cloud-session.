# cmp.sh <tree> <label>
S=/tmp/scratch; export PATH=$PATH:/opt/flutter/bin; cd "$1/apps/character_creator"
run(){ s=$(date +%s); flutter test "$@" 2>&1 | tr '\r' '\n' > $S/m/log_$L.tmp; echo "$(($(date +%s)-s))s $* :: $(grep "\[E\]\|All tests\|Some tests\|Actual\|imed out\|No tests" $S/m/log_$L.tmp | cut -c1-260 | sort -u | tr '\n' '|')" >> $S/m/cmp_$L.txt; cat $S/m/log_$L.tmp >> $S/m/cmp_$L.log; }
L=$2
run test/limb_shape_test.dart
for n in "Small frame, small, baggy jeans" "Small frame, baggy jeans" "Small frame, big, baggy jeans" "Large frame, small, baggy jeans" "Large frame, baggy jeans" "Large frame, big, baggy jeans" "Mini frame, baggy jeans" "Mini frame, tassets" "Large frame, small, tassets" "Large frame, big, long skirt" "Large frame, big, tassets"; do run test/cloth_moves_test.dart --ignore-timeouts --plain-name "$n: cloth"; done
echo DONE >> $S/m/cmp_$L.txt
