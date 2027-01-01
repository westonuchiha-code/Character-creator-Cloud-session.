# wear  (env VIEWS SPAN LIFT TILE SEX)
B=/tmp/claude-0/s/954265419635/scratchpad; cd "/home/user/Character-creator-Cloud-session./.claude/worktrees/hair-earrings/apps/character_creator"
cp $B/zz_moves.dart tool/zz_moves_test.dart
/opt/flutter/bin/flutter test --no-pub tool/zz_moves_test.dart --dart-define=OUT=$B/mve --dart-define=WEAR=$1 --dart-define=IDS=idle > $B/mve.log 2>&1 || tail -5 $B/mve.log
/opt/flutter/bin/flutter test --no-pub tool/realistic_ps2_moves_sheet_test.dart --enable-impeller --enable-flutter-gpu --dart-define=OUT=$B/mve --dart-define=MOVES=idle@0.0 --dart-define=SPAN=$SPAN --dart-define=LIFT=$LIFT --dart-define=VIEWS=$VIEWS --dart-define=TILE=$TILE > $B/mve.s.log 2>&1; tail -n1 $B/mve.s.log | cut -c1-80
rm tool/zz_moves_test.dart
