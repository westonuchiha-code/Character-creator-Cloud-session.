S=/tmp/claude-0/s/954265419635/scratchpad
(cd $S/wt_old/packages/character_kit; SETS="old:" /opt/flutter/bin/flutter test test/zz_noise_test.dart 2>&1 | grep -a "rror\|ailed\|passed" | head)
SETS="a1: g1:CAP=2,CAPN=-0.02 $(tr ' ' '\n' < $S/setsA | grep -E '^z(0|3):' | tr '\n' ' ')$(cat $S/setsB $S/setsA | tr ' ' '\n' | grep -E '^z(20|7):' | tr '\n' ' ' | sed 's/ $//')" /opt/flutter/bin/flutter test test/zz_noise_test.dart 2>&1 | grep -a "rror\|ailed\|passed" | head
echo ALLDONE
