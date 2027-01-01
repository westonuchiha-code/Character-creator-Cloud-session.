cd "/home/user/Character-creator-Cloud-session./.claude/worktrees/agent-a2217e9bec0e76f9a/apps/character_creator"
/opt/flutter/bin/flutter test test/zz_probe_test.dart --dart-define=PO=/tmp/claude-0/s/954265419635/scratchpad/socks/after.sums > /tmp/claude-0/s/954265419635/scratchpad/socks/p1.log 2>&1
/opt/flutter/bin/flutter test test/sock_shoe_fit_test.dart --dart-define=REPORT=true > /tmp/claude-0/s/954265419635/scratchpad/socks/final_sock.log 2>&1
. /tmp/claude-0/s/954265419635/scratchpad/senv
for x in socks:socks_crew_white greaves:armour_greaves; do
bash /tmp/claude-0/s/954265419635/scratchpad/ssheet.sh after_${x%%:*}_gpu $(echo $P | sed s/socks_crew_white/${x##*:}/g) --dart-define=GPU=true
bash /tmp/claude-0/s/954265419635/scratchpad/ssheet.sh after_${x%%:*}_sorted $(echo $P | sed s/socks_crew_white/${x##*:}/g)
done
T=Mini_frame:jeans_skinny:shoe_work_boot_timber:armour_greaves,Large_frame:jeans_skinny:skate:armour_greaves,Large_frame:leggings_plain:shoe_work_boot_timber:armour_greaves,Small_frame:jeans_skinny:shoe_platform_hi_quilted:armour_greaves,Small_frame:jeans_skinny:highTop:socks_crew_white,Mini_frame:pants_jogger_cuffed:skate:socks_crew_white,Mini_frame:skirt_pleated_mini:shoe_barefoot:socks_crew_white,Mini_frame,_small:skirt_pleated_mini:highTop:socks_crew_white
T=${T//,_small/__small}
bash /tmp/claude-0/s/954265419635/scratchpad/ssheet.sh trousers $T --dart-define=GPU=true
echo ok > /tmp/claude-0/s/954265419635/scratchpad/socks/run2done
