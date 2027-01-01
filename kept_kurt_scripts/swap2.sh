cd "/home/user/Character-creator-Cloud-session./.claude/worktrees/agent-a2217e9bec0e76f9a"
S=/tmp/claude-0/s/954265419635/scratchpad/new2; mkdir -p $S
for f in mesh.dart equip_pieces.dart body.dart parts.dart wardrobe/socks.dart wardrobe/armour_greaves.dart; do K=packages/character_kit/lib/src/facet/$f
if [ $1 = old ]; then cp $K $S/$(basename $f); git show a178e83:$K > $K; else cp $S/$(basename $f) $K; fi; done
