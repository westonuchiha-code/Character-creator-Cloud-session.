cd /tmp/claude-0/s/954265419635/scratchpad/mainwt/packages
while pgrep -f scratchpad/pm.sh > /dev/null; do sleep 5; done
for m in a e; do
 rm -f /tmp/claude-0/s/954265419635/scratchpad/m_room_$m.txt /tmp/claude-0/s/954265419635/scratchpad/m_car_$m.txt
 (cd room_kit; MODE=$m FLOG=/tmp/claude-0/s/954265419635/scratchpad/m_room_$m.txt /opt/flutter/bin/flutter test --no-pub test/flush_test.dart > /tmp/claude-0/s/954265419635/scratchpad/lroom_$m.log 2>&1) &
 (cd car_kit; MODE=$m FLOG=/tmp/claude-0/s/954265419635/scratchpad/m_car_$m.txt /opt/flutter/bin/flutter test --no-pub -j 1 $(grep -l "flushCheck(" test/*_test.dart) > /tmp/claude-0/s/954265419635/scratchpad/lcar_$m.log 2>&1) &
 wait
done
for k in room car; do python3 /tmp/claude-0/s/954265419635/scratchpad/cmp2.py $k e; done
for f in /tmp/claude-0/s/954265419635/scratchpad/lroom_?.log /tmp/claude-0/s/954265419635/scratchpad/lcar_?.log; do echo $f; grep "\[E\]" $f | sed 's/.*test\///' | sort -u | cut -c1-120; tr '\r' '\n' < $f | tail -1 | cut -c1-80; done
