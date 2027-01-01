#!/bin/bash
# walk.sh WHICH SIZE [PICS] [ONLY]
cd "/home/user/Character-creator-Cloud-session./apps/character_creator"; . /tmp/claude-0/s/106461917821/scratchpad/env.sh; S=/tmp/claude-0/s/106461917821/scratchpad
S=/tmp/claude-0/s/106461917821/scratchpad
flutter test --no-pub build/probe/walk_test.dart --dart-define=OUT=$S/walk --dart-define=WHICH=$1 --dart-define=SIZE=$2 --dart-define=PICS=${3:-false} --dart-define=ONLY=$4 > $S/walk/$1_$2.log 2>&1
tail -1 $S/walk/$1_$2.log
