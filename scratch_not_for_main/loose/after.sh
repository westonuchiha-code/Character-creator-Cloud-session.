export PATH=/opt/flutter/bin:$PATH S=/tmp/claude-0/s/657987531631/scratchpad R=/home/user/Character-creator-Cloud-session.
cd $R/packages/room_kit; flutter pub get >/dev/null 2>&1; flutter analyze --no-pub lib 2>&1 | grep "error"
flutter test --no-pub --dart-define=RUN=a -j 2 --timeout 20m $(ls test/*_test.dart | grep -v gpu_) > $S/rk2.log 2>&1; echo RK; grep "\[E\]" $S/rk2.log; tail -1 $S/rk2.log
cd $R/apps/character_creator; flutter pub get >/dev/null 2>&1; flutter analyze --no-pub lib/src/rooms 2>&1 | grep "error"
flutter test --no-pub --dart-define=RUN=a -j 2 --timeout 20m test/room_*_test.dart test/every_option_room*_test.dart > $S/app2.log 2>&1; echo APP; grep "\[E\]" $S/app2.log; tail -1 $S/app2.log
cd $R/packages/car_kit; flutter pub get >/dev/null 2>&1; flutter test --no-pub --timeout 20m test/room_car_test.dart 2>&1 | tail -1
cd $R/packages/sfx_kit; dart test test/creator_table_test.dart 2>&1 | tail -1; date -u
cd $R/apps/character_creator; flutter test --no-pub --timeout 30m tool/catalogue_test.dart > $S/cat.log 2>&1; tail -1 $S/cat.log; git -C $R status --short | head -20; date -u
