cd /home/user/Character-creator-Cloud-session./apps/test_track; export PATH=/opt/flutter/bin:$PATH FLUTTER_ROOT=/opt/flutter
O=/home/user/Character-creator-Cloud-session./review/world/ui
flutter test tool/ui_shot_test.dart --enable-impeller --enable-flutter-gpu --dart-define=OUT=$O "$@" 2>&1 | grep -v "review/\|loading\|root" | tail -40
