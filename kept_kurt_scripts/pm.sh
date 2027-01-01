cd /tmp/claude-0/s/954265419635/scratchpad/mainwt/packages
while [ ! -f /tmp/claude-0/s/954265419635/scratchpad/zz.done ]; do sleep 5; done
rm -f /tmp/claude-0/s/954265419635/scratchpad/m_people_* /tmp/claude-0/s/954265419635/scratchpad/m_mon_*
for m in a d; do
 (cd monster_kit; MODE=$m FLOG=/tmp/claude-0/s/954265419635/scratchpad/m_mon_$m.txt /opt/flutter/bin/flutter test --no-pub tool/flush_monsters_test.dart > /tmp/claude-0/s/954265419635/scratchpad/mon_$m.log 2>&1)
 (cd character_kit; MODE=$m FLOG=/tmp/claude-0/s/954265419635/scratchpad/m_people_$m.txt /opt/flutter/bin/flutter test --no-pub tool/flush_people_test.dart > /tmp/claude-0/s/954265419635/scratchpad/people_$m.log 2>&1)
done
for k in obj mon people; do python3 /tmp/claude-0/s/954265419635/scratchpad/cmp2.py $k d; done
for f in /tmp/claude-0/s/954265419635/scratchpad/zz_?.log /tmp/claude-0/s/954265419635/scratchpad/mon_?.log /tmp/claude-0/s/954265419635/scratchpad/people_?.log; do tail -1 $f | cut -c1-80; done
