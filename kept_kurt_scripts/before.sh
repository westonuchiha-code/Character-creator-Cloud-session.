cd "/home/user/Character-creator-Cloud-session./.claude/worktrees/agent-a2217e9bec0e76f9a/apps/character_creator"
K=../../packages/character_kit/lib/src/facet
F="ankle.dart body.dart wardrobe/socks.dart wardrobe/armour_greaves.dart"
/opt/flutter/bin/flutter test test/zz_probe_test.dart --dart-define=PO=/tmp/claude-0/s/954265419635/scratchpad/socks/after.sums > /tmp/claude-0/s/954265419635/scratchpad/socks/p1.log 2>&1
mkdir -p /tmp/claude-0/s/954265419635/scratchpad/new; for f in $F; do cp $K/$f /tmp/claude-0/s/954265419635/scratchpad/new/$(basename $f); git show 18f1a80:packages/character_kit/lib/src/facet/$f > $K/$f; done
/opt/flutter/bin/flutter test test/zz_probe_test.dart --dart-define=PO=/tmp/claude-0/s/954265419635/scratchpad/socks/before.sums > /tmp/claude-0/s/954265419635/scratchpad/socks/p2.log 2>&1
/opt/flutter/bin/flutter test test/sock_shoe_fit_test.dart --dart-define=REPORT=true --name "bend with|every move" > /tmp/claude-0/s/954265419635/scratchpad/socks/b1.log 2>&1
. /tmp/claude-0/s/954265419635/scratchpad/senv; bash /tmp/claude-0/s/954265419635/scratchpad/ssheet.sh before_socks_gpu $P --dart-define=GPU=true > /tmp/claude-0/s/954265419635/scratchpad/socks/bs.log
bash /tmp/claude-0/s/954265419635/scratchpad/ssheet.sh before_socks_sorted $P >> /tmp/claude-0/s/954265419635/scratchpad/socks/bs.log
bash /tmp/claude-0/s/954265419635/scratchpad/ssheet.sh before_greaves_gpu $(echo $P | sed s/socks_crew_white/armour_greaves/g) --dart-define=GPU=true >> /tmp/claude-0/s/954265419635/scratchpad/socks/bs.log
bash /tmp/claude-0/s/954265419635/scratchpad/ssheet.sh before_greaves_sorted $(echo $P | sed s/socks_crew_white/armour_greaves/g) >> /tmp/claude-0/s/954265419635/scratchpad/socks/bs.log
for f in $F; do cp /tmp/claude-0/s/954265419635/scratchpad/new/$(basename $f) $K/$f; done
for x in socks:socks_crew_white greaves:armour_greaves; do
bash /tmp/claude-0/s/954265419635/scratchpad/ssheet.sh after_${x%%:*}_gpu $(echo $P | sed s/socks_crew_white/${x##*:}/g) --dart-define=GPU=true >> /tmp/claude-0/s/954265419635/scratchpad/socks/bs.log
bash /tmp/claude-0/s/954265419635/scratchpad/ssheet.sh after_${x%%:*}_sorted $(echo $P | sed s/socks_crew_white/${x##*:}/g) >> /tmp/claude-0/s/954265419635/scratchpad/socks/bs.log
done
echo done > /tmp/claude-0/s/954265419635/scratchpad/socks/beforedone
