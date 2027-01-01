#!/bin/bash
# name pairs [extra defines]
cd "/home/user/Character-creator-Cloud-session./.claude/worktrees/agent-a2217e9bec0e76f9a"/apps/character_creator
n=$1; p=$2; shift 2
/opt/flutter/bin/flutter test --enable-impeller --enable-flutter-gpu tool/ankle_sheet_test.dart --plain-name "ankle sheet" --dart-define=OUT=/tmp/claude-0/s/954265419635/scratchpad/tights --dart-define=NAME=$n --dart-define=CELL=${CELL:-420} --dart-define=DIST_CM=75 --dart-define=VIEWS=0,45,90,180 --dart-define=FRAMES=$FRAMES "--dart-define=PAIRS=$p" "$@" 2>&1 | tail -12
