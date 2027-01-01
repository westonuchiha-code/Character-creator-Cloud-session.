cd /home/user/Character-creator-Cloud-session./apps/test_track; export PATH=$PATH:/opt/flutter/bin; O=$PWD/../../review/world/drive/ui
timeout 110 flutter test tool/ui_shot_test.dart --enable-impeller --enable-flutter-gpu --dart-define=OUT=$O --dart-define=SIZES=$1 --dart-define=SCREENS=touch --dart-define=LOOKS=$2 $3 2>&1 | grep -A8 'EXCEPTION\|All tests\|\[E\]' | cut -c1-200 | head -30
