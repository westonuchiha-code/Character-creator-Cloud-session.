S=/tmp/claude-0/s/106461917821/scratchpad; . $S/env.sh; cd $S/rm/packages/car_kit
flutter test --no-pub -j 1 test/lamp_halo_test.dart test/damage_test.dart test/driver_moves_export_test.dart test/fire_seats_test.dart test/interior_wear_test.dart test/kei_size_export_test.dart 2>&1
echo done
