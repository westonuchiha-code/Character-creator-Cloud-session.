#!/bin/bash
# usage: boss.sh [ONLY]
cd /home/user/Character-creator-Cloud-session./apps/character_creator
export PATH=/opt/flutter/bin:$PATH
O=/home/user/Character-creator-Cloud-session./review/boss
D=""; [ -n "$1" ] && D="--dart-define=ONLY=$1"
timeout 900 flutter test --enable-impeller --enable-flutter-gpu tool/boss_sketch_sheet_test.dart --dart-define=OUT=$O $D 2>&1 | grep "passed\|failed\|rror\|Exception" | head -8 | cut -c1-240
python3 - "$1" <<'PY'
import sys
from PIL import Image
only=sys.argv[1] if len(sys.argv)>1 else ''
O='/home/user/Character-creator-Cloud-session./review/boss/'
im=Image.open(O+('boss_versions_%s.png'%only if only else 'boss_versions.png'))
ids=[int(x) for x in only.split(',')] if only else [1,2,3,4,5]
for r,i in enumerate(ids):
    im.crop((0,r*620,1520,(r+1)*620)).save(O+f'v{i}.png')
PY
