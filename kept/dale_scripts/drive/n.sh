cd /home/user/Character-creator-Cloud-session./apps/test_track; export PATH=$PATH:/opt/flutter/bin
timeout 900 flutter test tool/night_shots_test.dart --enable-impeller --enable-flutter-gpu --dart-define=OUT=$PWD/../../review/world/drive --dart-define=SHEETS=$1 --dart-define=AT=${2:-0.12,0.3,0.5,0.7} > /tmp/claude-0/s/529021773904/scratchpad/drive/n.log 2>&1
tail -20 /tmp/claude-0/s/529021773904/scratchpad/drive/n.log | cut -c1-330
