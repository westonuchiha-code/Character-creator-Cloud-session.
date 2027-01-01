cd "/home/user/Character-creator-Cloud-session./apps/character_creator"; S=/tmp/scratch
rm -f $S/race/shots/*.png
flutter test --enable-impeller --enable-flutter-gpu tool/test_drive/race_play_test.dart --name "the grid" --dart-define=OUT=$S/race 2>&1 | grep -a -A12 "══\|passed\|\[E\]"| cut -c1-200 | head -30
cd $S/race/shots; python3 $S/sheet.py $S/race/n2.png 2 960 *grid_night.png *grid_night_front.png *beam_off.png *beam_low.png *beam_high.png *beam_brake.png
