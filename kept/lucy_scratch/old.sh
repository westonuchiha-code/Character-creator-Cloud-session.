S=/tmp/claude-0/s/592422551017/scratchpad; export PATH=/opt/flutter/bin:$PATH
cd "/home/user/Character-creator-Cloud-session./apps/creature_collector/tool/export"
while pgrep -f "town_2_view_test.dart" >/dev/null; do sleep 5; done
timeout 1700 flutter test --no-pub --enable-impeller --enable-flutter-gpu test/town_view_test.dart --dart-define=OUT=$S/old $1 > $S/old.log 2>&1
tr '\r' '\n' < $S/old.log | tail -25 | cut -c1-300; ls $S/old
