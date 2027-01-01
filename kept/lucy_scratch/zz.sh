cd "/home/user/Character-creator-Cloud-session./apps/creature_collector/tool/export"; S=/tmp/claude-0/s/592422551017/scratchpad; export PATH=/opt/flutter/bin:$PATH
timeout 280 flutter test --no-pub --enable-impeller --enable-flutter-gpu test/zz_view_test.dart --dart-define=OUT=$S/zz --dart-define=ONLY=$1 > $S/zz.log 2>&1; tr '\r' '\n' < $S/zz.log | grep -a "rror\|\[E\]\|KB\|passed" -A3 | cut -c1-200 | head -20
cd $S/zz && python3 join.py $(echo $1 | tr , ' '); ls
