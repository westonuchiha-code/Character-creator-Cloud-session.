#!/bin/bash
# town.sh LOOK FAR [extra]
cd /home/user/Character-creator-Cloud-session./apps/creature_collector/tool/export; export PATH=/opt/flutter/bin:$PATH S=/tmp/claude-0/s/592422551017/scratchpad
flutter test --no-pub --enable-impeller --enable-flutter-gpu test/town_view_test.dart --dart-define=OUT=$S/town --dart-define=LOOK=$1 --dart-define=FAR=$2 ${@:3} 2>&1 | grep -v "^$" | tail -8
cd $S/town; python3 -c "
from PIL import Image
o=Image.new('RGB',(1920,960))
for i,k in enumerate(['lane','square','grass','lake','lab','homes']):
    o.paste(Image.open(k+'_$1.png').convert('RGB').resize((640,480)),(i%3*640,i//3*480))
o.save('sheet_$1.png')"
