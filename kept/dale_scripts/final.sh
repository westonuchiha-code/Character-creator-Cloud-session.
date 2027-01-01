#!/bin/bash
S=/tmp/claude-0/s/529021773904/scratchpad; cd /home/user/Character-creator-Cloud-session./apps/test_track; export PATH=/opt/flutter/bin:$PATH
flutter test --no-test-assets tool/export_assets_test.dart --plain-name "race track" > $S/tracks_export.log 2>&1
flutter test --no-test-assets test/race_tracks_test.dart > $S/race_test.log 2>&1
flutter test --no-test-assets tool/world_build/shots_test.dart --enable-impeller --enable-flutter-gpu --dart-define=TRACKS=app --dart-define=OUT=/home/user/Character-creator-Cloud-session./review/world/tracks > $S/app.log 2>&1
echo done > $S/final.done
