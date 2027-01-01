#!/bin/bash
# track: build, check surface, drive on the export, pictures
cd /home/user/Character-creator-Cloud-session./apps/test_track; export PATH=/opt/flutter/bin:$PATH
S=/tmp/claude-0/s/529021773904/scratchpad; T=$1
D="--dart-define=TRACKS=$T --dart-define=EXPORTS=$S/tracks"
flutter test tool/world_build/build_test.dart $D --dart-define=OUT=$S/tracks > $S/build_$T.log 2>&1
flutter test tool/world_build/surface_test.dart $D > $S/surface_$T.log 2>&1
flutter test tool/world_build/shots_test.dart --enable-impeller --enable-flutter-gpu $D --dart-define=OUT=/home/user/Character-creator-Cloud-session./review/world/tracks > $S/shots_$T.log 2>&1
flutter test tool/world_build/drive_test.dart $D > $S/drive_$T.log 2>&1
