#!/bin/bash
# usage: shoot.sh [name filter]
export PATH=SCRATCH/fl/flutter/bin:$PATH
cd /home/user/Character-creator-Cloud-session./apps/modern_synth
dart format lib tool test >/dev/null
flutter test tool/shot_test.dart --dart-define=OUT=SCRATCH/shots ${1:+--name "$1"} 2>&1 | grep -v "Woah\|strongly\|^  /\|📎\|^#[0-9]\|^(elided\|^<asynch" | grep -v "^00:.*+[0-9]*\( -[0-9]*\)\?: [a-z_0-9]*$" | cut -c1-260 | head -${2:-60}
