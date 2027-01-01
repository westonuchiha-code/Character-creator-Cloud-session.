# out wear moves
cd "/home/user/Character-creator-Cloud-session./.claude/worktrees/hair-earrings/apps/character_creator"
IDS=$(echo $3 | tr ',' '\n' | cut -d@ -f1 | sort -u | paste -sd,)
/opt/flutter/bin/flutter test --no-pub tool/zz_moves_test.dart --dart-define=OUT=$1 --dart-define=WEAR=$2 --dart-define=IDS=$IDS > $1.log 2>&1 || tail -20 $1.log
/opt/flutter/bin/flutter test --no-pub tool/realistic_ps2_moves_sheet_test.dart --enable-impeller --enable-flutter-gpu --dart-define=OUT=$1 --dart-define=MOVES=$3 --dart-define=SPAN=${SPAN:-95} --dart-define=LIFT=${LIFT:-50} --dart-define=VIEWS=${VIEWS:-0,90,180} > $1.s.log 2>&1; tail -1 $1.s.log
