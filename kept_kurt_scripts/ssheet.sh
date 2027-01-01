cd "/home/user/Character-creator-Cloud-session./.claude/worktrees/agent-a2217e9bec0e76f9a"/apps/character_creator
n=$1; p=$2; shift 2
/opt/flutter/bin/flutter test --enable-impeller --enable-flutter-gpu tool/ankle_sheet_test.dart --plain-name "ankle sheet" --dart-define=OUT=/tmp/claude-0/s/954265419635/scratchpad/socks --dart-define=NAME=$n --dart-define=CELL=${CELL:-230} --dart-define=DIST_CM=${DIST:-90} --dart-define=VIEWS=${VIEWS:-45,110} --dart-define=FRAMES=$FRAMES "--dart-define=PAIRS=$p" "$@" 2>&1 | grep -a "rows\|rror" 
