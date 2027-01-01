L=$1
(cd "/home/user/Character-creator-Cloud-session./.claude/worktrees/realistic-objects/packages/character_kit"; FLOG=/tmp/claude-0/s/954265419635/scratchpad/fl_weapon_$L.txt /opt/flutter/bin/flutter test --no-pub test/weapon_flush_test.dart > /tmp/claude-0/s/954265419635/scratchpad/fl_weapon_$L.log 2>&1) &
(cd "/home/user/Character-creator-Cloud-session./.claude/worktrees/realistic-objects/packages/ride_kit"; FLOG=/tmp/claude-0/s/954265419635/scratchpad/fl_ride_$L.txt /opt/flutter/bin/flutter test --no-pub test/flush_test.dart > /tmp/claude-0/s/954265419635/scratchpad/fl_ride_$L.log 2>&1) &
wait
