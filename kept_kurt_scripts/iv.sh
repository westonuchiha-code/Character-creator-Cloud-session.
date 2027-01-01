cd /tmp/claude-0/s/954265419635/scratchpad/mainwt/packages
while pgrep -f scratchpad/last.sh > /dev/null; do sleep 5; done
for p in item_kit vehicle_kit; do cd $p; /opt/flutter/bin/flutter pub get --offline > /dev/null 2>&1
for m in a g; do rm -f /tmp/claude-0/s/954265419635/scratchpad/m_${p}_$m.txt; MODE=$m FLOG=/tmp/claude-0/s/954265419635/scratchpad/m_${p}_$m.txt /opt/flutter/bin/flutter test --no-pub -j 1 $(grep -l "flushCheck(" test/*.dart) > /tmp/claude-0/s/954265419635/scratchpad/l${p}_$m.log 2>&1; tail -1 /tmp/claude-0/s/954265419635/scratchpad/l${p}_$m.log; done; cd ..; python3 /tmp/claude-0/s/954265419635/scratchpad/cmp2.py $p g; done
