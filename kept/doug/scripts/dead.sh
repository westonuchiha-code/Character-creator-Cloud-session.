#!/bin/bash
cd "/home/user/Character-creator-Cloud-session./apps/character_creator"; S=/tmp/claude-0/s/106461917821/scratchpad; . $S/env.sh
flutter test --no-pub build/probe/dead_test.dart --dart-define=OUT=$S/walk --dart-define=WHICH=$1 --dart-define=SECS=${2:-60} --dart-define=SEED=${3:-1} > $S/walk/dead_$1.log 2>&1; tail -1 $S/walk/dead_$1.log
