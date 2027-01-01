cd "/home/user/Character-creator-Cloud-session./apps/test_track"; export PATH=$PATH:/opt/flutter/bin
flutter test tool/world_build/drive_test.dart "$@" 2>&1 | grep -v "^00:\|root\|super\|^ */\|📎" | cut -c1-260
