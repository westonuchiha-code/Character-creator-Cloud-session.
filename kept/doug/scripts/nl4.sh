S=/tmp/claude-0/s/106461917821/scratchpad; . $S/env.sh
cd $S/rm/apps/character_creator
F=$(for t in car_test car_act_test every_option_car_test export_standard_test game_pack_test garage_lift_test glb_colour_test lighting_look_test triangles_test room_wrecks_test; do find test -name $t.dart; done)
flutter test --no-pub -j 1 $F 2>&1
cd $S/rm/packages/skid_kit; flutter test --no-pub test/marks_test.dart 2>&1
echo done
