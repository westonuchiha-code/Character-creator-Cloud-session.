cd "/home/user/Character-creator-Cloud-session./apps/test_track"; export PATH=$PATH:/opt/flutter/bin; S=/tmp/claude-0/s/529021773904/scratchpad
flutter test tool/world_build/build_test.dart --dart-define=OUT=$S/exp --dart-define=OPEN=$2 --dart-define=TRACKS=$1 --plain-name $1 2>&1 | grep -v "%$" | grep "\] \|rror\|assed\|ailed\|xception" | cut -c1-240
[ "$2" = false ] && cp $S/exp/$1.glb $S/exp/$1_open.glb
flutter test tool/world_build/shots_test.dart --enable-impeller --enable-flutter-gpu --dart-define=EXPORTS=$S/exp --dart-define=OUT=$S/exp --dart-define=TRACKS=$1 2>&1 | grep "triang\|rror\|xcept\|ailed\|assed"
python3 -c "
from PIL import Image
im=Image.open('$S/exp/$1.png');im.resize((im.width//2,im.height//2),3).save('$S/exp/$1_s.png')"
