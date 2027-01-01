S=/tmp/claude-0/s/954265419635/scratchpad; cd "/home/user/Character-creator-Cloud-session./.claude/worktrees/realistic-objects/packages/character_kit"; mkdir -p $S/ch
for f in $(ls test/*_test.dart); do n=$(basename $f); grep -qx $n $S/char_done && continue; [ -f $S/ch/$n.done ] && continue
/opt/flutter/bin/flutter test --no-pub --reporter compact --dart-define=RUN=c $f > $S/ch/$n.log 2>&1; tr '\r' '\n' < $S/ch/$n.log | tail -1 | cut -c1-60 > $S/ch/$n.done; echo "$n $(cat $S/ch/$n.done)"; done; echo ALL
