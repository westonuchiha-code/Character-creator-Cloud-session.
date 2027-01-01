S=/tmp/claude-0/s/106461917821/scratchpad; . $S/env.sh; cd $S/rm/packages/car_kit
flutter test --no-pub -j 1 test/glb_export_test.dart test/brake_light_export_test.dart test/lamp_parts_test.dart test/car_glb_data_test.dart test/front_seats_export_test.dart test/lights_test.dart 2>&1
cd $S/rm/apps/character_creator; flutter test --no-pub -j 1 test/every_option_car_2_test.dart 2>&1
echo done
