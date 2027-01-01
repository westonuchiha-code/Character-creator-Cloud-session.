S=/tmp/claude-0/s/954265419635/scratchpad
SETS="$*" /opt/flutter/bin/flutter test test/zz_tune_test.dart 2>&1 | grep -a "rror\|failed" | head -5
for x in $*; do n=${x%%:*}; echo "## $x"; bash $S/cmp.sh $n $V; done
