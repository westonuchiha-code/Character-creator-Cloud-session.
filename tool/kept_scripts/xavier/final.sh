SCRATCH/rt.sh f1.log test/every_option_room_lists_test.dart test/room_test.dart test/place_export_test.dart test/room_logic_test.dart test/room_wrecks_test.dart test/pack_room_files_test.dart test/room_items_test.dart test/room_battle_test.dart test/room_marks_test.dart
SCRATCH/rt.sh f2.log test/every_option_ride_test.dart test/every_option_item_test.dart
export PATH=/opt/flutter/bin:$PATH
cd "/home/user/Character-creator-Cloud-session./packages/room_kit"; (time timeout 1700 flutter test test/room_items_test.dart) 2>&1 | grep -v "available)" > SCRATCH/f3.log
cd "/home/user/Character-creator-Cloud-session./packages/item_kit"; (time timeout 1700 flutter test $(grep -l "exportItemGlb\|glb" test/*.dart)) 2>&1 | grep -v "available)" > SCRATCH/f4.log
SCRATCH/rt.sh f5.log test/every_option_room_2_test.dart
SCRATCH/rt.sh f6.log test/every_option_character_test.dart test/every_option_weapon_test.dart
