cd "/home/user/Character-creator-Cloud-session./apps/wizard_school/tool/export"
timeout 200 /opt/flutter/bin/flutter test --no-pub --dart-define=ONLY=street test/export_test.dart 2>&1 | grep -E "KB|Expected|Actual|Error|NO ROOM|rror:|passed|failed" | head
cd ../..
timeout 150 /opt/flutter/bin/flutter test --no-pub --enable-impeller --enable-flutter-gpu tool/place_shot_test.dart --dart-define=OUT=/tmp/claude-0/s/295714559589/scratchpad/shots "--dart-define=SPOTS=$1" 2>&1 | grep -E "solid|rror|passed|failed" | head -5
