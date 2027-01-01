S=/tmp/claude-0/s/657987531631/scratchpad; export PATH=/opt/flutter/bin:$PATH
run(){ cd $S/sl/$3; for t in $2; do flutter test --no-pub --dart-define=RUN=a test/${t}_test.dart > $S/ph/mt/$1_$t.out 2>&1; echo "$1 $t $?" >> $S/ph/lanes.done; done; }
: > $S/ph/lanes.done
( until grep -q "cc cloth_moves" $S/ph/mt.done; do sleep 2; done; kill 20540 ) &
( run kit "realistic_body realistic_carry realistic_chest realistic_panels realistic_ps2 realistic_trousers realistic_wear realistic_jewellery realistic_fine_denim realistic_accessories export_contract export_size equipment_export equip_set_export hand_export bare_body" packages/character_kit ) &
( run cc "climb_moves platform_moves ride_moves battle_clips" apps/character_creator ) &
wait; cat $S/ph/lanes.done
