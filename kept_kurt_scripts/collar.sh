cd "/home/user/Character-creator-Cloud-session./.claude/worktrees/more-hair/packages/character_kit"; B=/tmp/claude-0/s/954265419635/scratchpad
H=low_hair_rolled_curls_bow,low_hair_long_waves,low_hair_side_twist,low_hair_loose_locs,low_hair_flower_pinned,low_hair_bubble_strands,low_hair_long_fade,low_hair_fall_long,low_hair_messy_curls,low_hair_ringlets
for x in none low_hat_melon; do ( [ $x != none ] && export HAT=$x; HAIR=$H TOP=low_hoodie_raglan,low_jacket_varsity,low_long_roll OUT=$B/k2_$x.txt timeout 300 /opt/flutter/bin/flutter test --no-pub test/zz_collar_test.dart > $B/k2_$x.log 2>&1 ) & done; wait
for x in none low_hat_melon; do echo "== $x"; tail -n 1 $B/k2_$x.log | cut -c1-200; wc -l < $B/k2_$x.txt; awk '{print $4, $0}' $B/k2_$x.txt | sort -rn | cut -d' ' -f2- | head -${1:-24}; done
mkdir -p $B/w1 $B/w2; rm -f $B/c3/*.png
bash $B/hq.sh $B/w1 low_hair_rolled_curls_bow,low_hair_long_waves,low_hair_side_twist,low_hair_flower_pinned true "--dart-define=WEAR=top:low_hoodie_raglan --dart-define=DOWN=1.6" | tail -1
bash $B/hq.sh $B/w2 low_hair_bubble_strands,low_hair_loose_locs,low_hair_rolled_curls_bow,low_hair_flower_pinned true "--dart-define=WEAR=top:low_hoodie_raglan,head:low_hat_melon --dart-define=DOWN=1.6" | tail -1
cp $B/w1/hair_1.png $B/c3/hair_1.png; cp $B/w2/hair_1.png $B/c3/hair_2.png; python3 $B/sh.py c3
