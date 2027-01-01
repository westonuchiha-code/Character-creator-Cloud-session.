S=/tmp/claude-0/s/954265419635/scratchpad; mkdir -p $S/w3/t; rm -f $S/w3/t/sum.txt
run(){ cd -P $S/wt/$1; /opt/flutter/bin/flutter test test/$2_test.dart $3 > $S/w3/t/$2.raw 2>&1; echo "$2 | $(grep -a '^[0-9:]* +' $S/w3/t/$2.raw | tail -1 | cut -c1-120)" >> $S/w3/t/sum.txt; }
A=apps/character_creator; K=packages/character_kit
for t in wand_clear export_clips_match gear_envelope vape_lips vape_moves mouth_point arm_wrist glb_moves glb_hands_loadouts weapon gear_flag battle_clips potion_drink brush_moves pose_export triangles prop_size glb_export_job glb_load equip_set_face_sets equip_set_page equip_cloth game_pack held_props export_standard shoe_bodies cloth_markers cloth_moves energy_moves emotion_moves manners_moves climb_moves moves_picker; do run $A $t; done
for t in wrist_export gltf_export depth_bias_export hand_set hand_export palm attach_points weapons weapon_parts weapon_zones equipment_export equip_set_export export_contract export_size weapon_fit weapon_flush character_kit facet clear_export; do run $K $t; done
echo DONE >> $S/w3/t/sum.txt
