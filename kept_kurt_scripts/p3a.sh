S=/tmp/claude-0/s/954265419635/scratchpad; F=/opt/flutter/bin/flutter; W=/home/user/Character-creator-Cloud-session./.claude/worktrees/agent-a9be801d33ae4da99
cd $S/old3/packages/character_kit; SETS=p3old: $F test test/zz_p3_test.dart 2>&1 | grep -a "rror\|passed\|ailed" | head -5
cd $W/packages/character_kit; SETS=p3now: $F test test/zz_p3_test.dart 2>&1 | grep -a "rror\|passed\|ailed" | head -5; echo ALLDONE
