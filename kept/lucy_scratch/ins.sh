export PATH=/opt/flutter/bin:$PATH; cd "/home/user/Character-creator-Cloud-session./apps/creature_collector/tool/export"
timeout 280 flutter test --no-pub --enable-impeller --enable-flutter-gpu test/insides_view_test.dart --dart-define=OUT=/tmp/claude-0/s/592422551017/scratchpad/ins "$@" 2>&1 | grep -a "rror\|\[E\]\|All tests\|Bad state" | head
