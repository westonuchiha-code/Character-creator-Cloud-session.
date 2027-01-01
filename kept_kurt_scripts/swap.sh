cd "/home/user/Character-creator-Cloud-session./.claude/worktrees/agent-a2217e9bec0e76f9a/apps/character_creator"
S=/tmp/claude-0/s/954265419635/scratchpad
K=../../packages/character_kit/lib/src/facet
for f in ankle.dart body.dart wardrobe/socks.dart wardrobe/armour_greaves.dart; do
if [ $1 = old ]; then cp $K/$f $S/new/$(basename $f); git show 18f1a80:packages/character_kit/lib/src/facet/$f > $K/$f; else cp $S/new/$(basename $f) $K/$f; fi; done
