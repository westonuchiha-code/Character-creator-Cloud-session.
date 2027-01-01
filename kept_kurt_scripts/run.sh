S=/tmp/claude-0/s/954265419635/scratchpad
OUTF=$S/o_$1.txt /opt/flutter/bin/flutter test test/zz_order_test.dart 2>&1 | grep -a "rror\|failed" | head -5; echo "## $1"; bash $S/cmp.sh $S/o_$1.txt $2
