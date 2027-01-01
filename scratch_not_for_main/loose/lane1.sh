export PATH=/opt/flutter/bin:$PATH; R=/home/user/Character-creator-Cloud-session.; S=/tmp/claude-0/s/657987531631/scratchpad
cd $R/packages/room_kit; flutter pub get >/dev/null 2>&1; flutter analyze --no-pub lib | grep error
flutter test --no-pub --dart-define=RUN=a -j 3 --timeout 20m $(ls test/*_test.dart | grep -v gpu_) > $S/rk5.log 2>&1; grep "\[E\]" $S/rk5.log | cut -c1-220; tail -1 $S/rk5.log; date -u
