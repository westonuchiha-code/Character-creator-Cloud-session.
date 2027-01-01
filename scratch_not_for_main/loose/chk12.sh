S=/tmp/claude-0/s/657987531631/scratchpad; export PATH=/opt/flutter/bin:$PATH; mkdir -p $S/chk12
cd /home/user/Character-creator-Cloud-session./apps/character_creator
t(){ flutter test test/$1_test.dart > $S/chk12/$1.log 2>&1; echo "$1 exit $? $(tr '\r' '\n' < $S/chk12/$1.log | tail -1 | cut -c1-120)"; }
( for x in move_fit_export planted_moves everyday_moves cartwheel clip_smooth; do t $x; done ) &
sleep 15; ( for x in export_clips_match placed_hands moves_picker gear_flag skirt_legs; do t $x; done ) &
sleep 15; ( for x in glb_moves glb_hands_loadouts goofy_walks dance_room realistic_hand_shapes; do t $x; done; cd ../../packages/character_kit; flutter test test/hand_set_test.dart test/hand_export_test.dart > $S/chk12/kit.log 2>&1; echo "kit hands exit $?" ) &
wait
