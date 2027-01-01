cd "/home/user/Character-creator-Cloud-session./apps/wizard_school"
/opt/flutter/bin/flutter test --no-pub --enable-impeller --enable-flutter-gpu --dart-define=SCENE=$1 --dart-define=OUT=/tmp/claude-0/s/295714559589/scratchpad/vid tool/street_video_test.dart 2>&1 | grep -vE "^$|root|superuser|^  /|📎|body_gear|dog_bark" | tail -${2:-40}
