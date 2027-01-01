cd /tmp/claude-0/s/954265419635/scratchpad/mainwt/packages
r(){ cd $1; rm -f /tmp/claude-0/s/954265419635/scratchpad/m_$2_l.txt; MODE=l FLOG=/tmp/claude-0/s/954265419635/scratchpad/m_$2_l.txt /opt/flutter/bin/flutter test --no-pub -j 1 $3 > /tmp/claude-0/s/954265419635/scratchpad/l$2_l.log 2>&1; tr '\r' '\n' < /tmp/claude-0/s/954265419635/scratchpad/l$2_l.log | tail -1 | cut -c1-80; python3 /tmp/claude-0/s/954265419635/scratchpad/cmp2.py $2 l; cd ..; }
r room_kit room test/flush_test.dart
r item_kit item_kit "test/flush_test.dart test/mushroom_test.dart"
r vehicle_kit vehicle_kit test/flush_test.dart
r monster_kit mon tool/flush_monsters_test.dart
r character_kit people tool/flush_people_test.dart
