S=/tmp/claude-0/s/106461917821/scratchpad; . $S/env.sh
until tail -1 $S/car_all.txt | grep -q ^done; do sleep 10; done
cd $S/rm/apps/character_creator
timeout 7000 flutter test --no-pub -j 2 test/car_test.dart test/car_act_test.dart test/every_option_car_test.dart test/export_standard_test.dart test/game_pack_test.dart test/garage_lift_test.dart test/glb_colour_test.dart test/lighting_look_test.dart test/triangles_test.dart test/room_wrecks_test.dart > $S/app_t.txt 2>&1
(cd ../../packages/skid_kit && flutter pub get --offline >/dev/null 2>&1; flutter test --no-pub test/marks_test.dart) >> $S/app_t.txt 2>&1
echo done >> $S/app_t.txt
