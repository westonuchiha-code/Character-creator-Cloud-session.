W="/home/user/Character-creator-Cloud-session./.claude/worktrees/realistic-objects"
cd "$W/packages/engine3d"; /opt/flutter/bin/flutter test --no-pub --reporter compact > /tmp/claude-0/s/954265419635/scratchpad/u_engine.log 2>&1
/opt/flutter/bin/flutter test --no-pub --reporter compact --enable-impeller --enable-flutter-gpu test/gpu_*_test.dart > /tmp/claude-0/s/954265419635/scratchpad/u_gpu.log 2>&1
cd "$W/packages/monster_kit"; /opt/flutter/bin/flutter test --no-pub --reporter compact -j 2 > /tmp/claude-0/s/954265419635/scratchpad/u_monster.log 2>&1
cd "$W/packages/character_kit"; /opt/flutter/bin/flutter test --no-pub --reporter compact -j 2 > /tmp/claude-0/s/954265419635/scratchpad/u_char.log 2>&1
for f in engine gpu monster char; do echo "== $f"; tr '\r' '\n' < /tmp/claude-0/s/954265419635/scratchpad/u_$f.log | tail -1 | cut -c1-80; tr '\r' '\n' < /tmp/claude-0/s/954265419635/scratchpad/u_$f.log | grep "\[E\]" | sed 's/.*test\///' | sort -u | cut -c1-140; done
