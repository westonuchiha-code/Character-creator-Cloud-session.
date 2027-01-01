cd "/home/user/Character-creator-Cloud-session./apps/test_track"; export PATH=$PATH:/opt/flutter/bin; S=/tmp/claude-0/s/529021773904/scratchpad
T=$1; shift
date; flutter test tool/world_build/build_test.dart --dart-define=EXPORT=false --dart-define=TRACKS=$T --plain-name $T 2>&1 | grep "NOTE\|things\|rror\|ailed"
flutter test tool/world_build/export_test.dart --dart-define=OUT=$S/tiled --dart-define=TRACKS=$T "$@" 2>&1 | grep "MB\|rror\|xcept\|ailed\|assed"
date; python3 $S/weigh.py $S/tiled/$T
