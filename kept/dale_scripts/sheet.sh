. /tmp/claude-0/s/529021773904/scratchpad/env.sh
flutter test tool/shot_test.dart --enable-impeller --enable-flutter-gpu --dart-define=OUT="/home/user/Character-creator-Cloud-session./review/test_track" --dart-define=SHEETS=$1 2>&1 | grep -v "^ \|Woah\|^📎\|^00" | cut -c1-250 | tail -12
