S=/tmp/claude-0/s/657987531631/scratchpad; export PATH=/opt/flutter/bin:$PATH; mkdir -p $S/chk11
cd /home/user/Character-creator-Cloud-session./apps/character_creator
t(){ flutter test test/$1_test.dart > $S/chk11/$1.log 2>&1; echo "$1 exit $? $(tail -1 $S/chk11/$1.log | cut -c1-120)"; }
( flutter test tool/move_fit_test.dart --dart-define=PART=base > $S/chk11/base.log 2>&1; echo "base exit $?"; for x in move_fit_export goofy_walks planted_moves everyday_moves; do t $x; done ) &
sleep 15; ( for x in clip_smooth placed_hands moves_picker; do t $x; done ) &
sleep 15; ( for x in export_clips_match gear_flag skirt_legs; do t $x; done ) &
sleep 15; ( for x in glb_moves glb_hands_loadouts dance_room realistic_hand_shapes; do t $x; done; cd ../../packages/character_kit; flutter test test/hand_set_test.dart test/hand_export_test.dart > $S/chk11/kit.log 2>&1; echo "kit hands exit $?" ) &
wait
