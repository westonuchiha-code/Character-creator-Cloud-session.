cd "/home/user/Character-creator-Cloud-session./apps/creature_collector/tool/export"; export PATH=$PATH:/opt/flutter/bin
flutter test test/export_test.dart --timeout 5m --dart-define=ONLY=$1 2>&1 | grep -E "KB|rror|All|Bad|such|\[E\]"
cd ../..; flutter test --enable-impeller --enable-flutter-gpu tool/people_view_test.dart --dart-define=WHO=$1 --dart-define=OUT=/tmp/scratch/people.png 2>&1 | grep -E "rror|All|\[E\]"
