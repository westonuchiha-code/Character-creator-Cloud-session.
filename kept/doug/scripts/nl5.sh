S=/tmp/claude-0/s/106461917821/scratchpad; . $S/env.sh
cd $S/rm/apps/character_creator
flutter test --no-pub -j 1 test/every_option_car_test.dart --plain-name 'the usual file' 2>&1
F=$(for t in game_pack_test garage_lift_test glb_colour_test lighting_look_test triangles_test room_wrecks_test; do find test -name $t.dart; done)
flutter test --no-pub -j 1 $F 2>&1
cd $S/rm/packages/skid_kit; flutter test --no-pub test/marks_test.dart 2>&1
cd $S/rm/packages/car_kit; flutter test --no-pub -j 1 test/damage_test.dart 2>&1
echo done
