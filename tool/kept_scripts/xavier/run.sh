export PATH=/opt/flutter/bin:$PATH
R="/home/user/Character-creator-Cloud-session."
f() { grep -v "available)\|ALSA\|miniaudio" | tr '\r' '\n' | grep "ome tests\|All tests\|^Failing\|_test.dart: .*\[E\]\|^  /home\|^real" ; }
cd "$R/apps/character_creator"; echo APP; (time flutter test test/item_test.dart test/monster_test.dart test/monster_colourways_test.dart test/vehicle_test.dart test/room_items_test.dart test/book_reader_test.dart test/glb_colour_test.dart test/export_standard_test.dart test/game_pack_test.dart 2>&1) 2>&1 | f
for k in item_kit vehicle_kit monster_kit; do cd "$R/packages/$k"; echo $k; (time flutter test 2>&1) 2>&1 | f; done
