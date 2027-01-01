#!/bin/bash
export PATH=SCRATCH/fl/flutter/bin:$PATH
cd /home/user/Character-creator-Cloud-session./apps/modern_synth
dart format lib tool test >/dev/null
flutter analyze 2>&1 | grep -v "Woah\|strongly\|^  /\|📎" | tail -8
flutter test ${1:-test/widget_test.dart} 2>&1 | grep -v "Woah\|strongly\|^  /\|📎\|^#[0-9]\|^(elided\|^<asynch" | grep -v "^00:.*+[0-9]*\( -[0-9]*\)\?: [^\[]*$" | cut -c1-300 | head -${2:-70}
