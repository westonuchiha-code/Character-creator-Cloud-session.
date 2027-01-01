S=/tmp/claude-0/s/657987531631/scratchpad; export PATH=/opt/flutter/bin:$PATH
cd /home/user/Character-creator-Cloud-session./apps/character_creator
t(){ flutter test test/$1_test.dart > $S/chk8/$1.log 2>&1; echo "$1 exit $? $(tail -1 $S/chk8/$1.log | cut -c1-120)"; }
( flutter test tool/move_fit_test.dart --dart-define=PART=base > $S/chk8/base.log 2>&1; echo "base exit $?"; for x in move_fit_export goofy_walks planted_moves glb_hands_loadouts dance_room placed_hands; do t $x; done ) &
sleep 15; ( for x in clip_smooth everyday_moves; do t $x; done ) &
sleep 15; ( for x in moves_picker gear_flag skirt_legs realistic_hand_shapes export_clips_match; do t $x; done ) &
wait
