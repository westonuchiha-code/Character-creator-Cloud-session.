export PATH=/opt/flutter/bin:$PATH; R=/home/user/Character-creator-Cloud-session.; S=/tmp/claude-0/s/657987531631/scratchpad; sleep 40
cd $R/apps/character_creator; flutter pub get >/dev/null 2>&1; flutter analyze --no-pub lib/src/rooms | grep error
flutter test --no-pub --dart-define=RUN=b -j 2 --timeout 20m test/room_*_test.dart test/every_option_room*_test.dart > $S/app5.log 2>&1; grep "\[E\]" $S/app5.log | cut -c1-220; tail -1 $S/app5.log; date -u
