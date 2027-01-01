F=/opt/flutter/bin/flutter; S=/tmp/claude-0/s/954265419635/scratchpad; cd /home/user/Character-creator-Cloud-session./.claude/worktrees/agent-a9be801d33ae4da99/packages/character_kit
for t in brush weapon_flush weapons weapon_parts export_contract weapon_fit; do echo "== $t $(date -u +%H:%M)"; $F test test/${t}_test.dart > $S/t3_$t.log 2>&1; tail -1 $S/t3_$t.log; done
cd /home/user/Character-creator-Cloud-session./.claude/worktrees/agent-a9be801d33ae4da99/apps/character_creator
for t in weapon held_props; do echo "== app $t $(date -u +%H:%M)"; $F test test/${t}_test.dart > $S/t3_app_$t.log 2>&1; tail -1 $S/t3_app_$t.log; done
echo ALLDONE
