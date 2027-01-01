cd /tmp/claude-0/s/954265419635/scratchpad/mainwt/packages/room_kit
OUT=/tmp/claude-0/s/954265419635/scratchpad/h_main.txt /opt/flutter/bin/flutter test --no-pub tool/old_rooms_hash_test.dart > /tmp/claude-0/s/954265419635/scratchpad/h1.log 2>&1
git checkout -q --detach 9140f6de
OUT=/tmp/claude-0/s/954265419635/scratchpad/h_now.txt /opt/flutter/bin/flutter test --no-pub tool/old_rooms_hash_test.dart > /tmp/claude-0/s/954265419635/scratchpad/h2.log 2>&1
wc -l /tmp/claude-0/s/954265419635/scratchpad/h_main.txt /tmp/claude-0/s/954265419635/scratchpad/h_now.txt; diff /tmp/claude-0/s/954265419635/scratchpad/h_main.txt /tmp/claude-0/s/954265419635/scratchpad/h_now.txt && echo SAME
