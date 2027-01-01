S=/tmp/claude-0/s/657987531631/scratchpad; export PATH=/opt/flutter/bin:$PATH; mkdir -p $S/ph/mt; true
run(){ for t in $2; do flutter test --no-pub --dart-define=RUN=a test/${t}_test.dart > $S/ph/mt/$1_$t.out 2>&1; echo "$1 $t $?" >> $S/ph/mt.done; done; }
cd $S/sl/apps/character_creator
run cc "pack_faces random_export stage_undo body_use body_blood first_person gun_moves brush_moves stick_moves vape_moves energy_moves manners_moves elder_moves cloth_moves climb_moves platform_moves ride_moves battle_clips"
cd $S/sl/packages/character_kit
run kit "realistic_body realistic_carry realistic_chest realistic_panels realistic_ps2 realistic_trousers realistic_wear realistic_jewellery realistic_fine_denim realistic_accessories export_contract export_size equipment_export equip_set_export hand_export bare_body"
echo; grep -v " 0$" $S/ph/mt.done; wc -l < $S/ph/mt.done
