cd "/home/user/Character-creator-Cloud-session./apps/creature_collector/tool/export"; export PATH=/opt/flutter/bin:$PATH
timeout 280 flutter test --no-pub test/town_2_test.dart 2>&1 | tr '\r' '\n' | grep -a "\[E\]\|Expected\|Actual\|rror:\|state\|passed\|failed\|npc\|^  [a-z][^:]*$" | grep -v "package:\|test/town" | cut -c1-240 | head -50; date -u
