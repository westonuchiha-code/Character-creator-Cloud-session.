S=/tmp/claude-0/s/954265419635/scratchpad; cd /home/user/Character-creator-Cloud-session./.claude/worktrees/agent-a9be801d33ae4da99/packages/character_kit
SETS="$*" /opt/flutter/bin/flutter test test/zz_p3_test.dart 2>&1 | grep -a "^T \|T .*most\|rror\|passed\|ailed" | head
for x in $*; do echo "#### $x"; python3 $S/pd.py p3old ${x%%:*}; done; echo ALLDONE
