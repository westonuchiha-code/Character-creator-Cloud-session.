S=/tmp/claude-0/s/954265419635/scratchpad
W="/home/user/Character-creator-Cloud-session./.claude/worktrees/agent-a2217e9bec0e76f9a"
F=/opt/flutter/bin/flutter; R=$S/logs2/results; : > $R
run() { d=$1; t=$2; shift 2; cd "$W/$d"; $F test test/${t}_test.dart "$@" > $S/logs2/$t.log 2>&1; e=$?; echo "$t exit $e | $(git rev-parse --short HEAD) $(git status --short | wc -l) dirty | $(grep -a '^[0-9:]* +' $S/logs2/$t.log | tail -1)" >> $R; }
A=apps/character_creator; K=packages/character_kit
run $A legwear_shoe_fit
run $A sock_shoe_fit --dart-define=REPORT=true
run $A shoe_bodies
for t in ankle facet equip_pieces neck_ankle_fit wardrobe gltf_export bare_body; do run $K $t; done
touch $S/logs2/alldone
