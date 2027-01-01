cd /home/user/Character-creator-Cloud-session./apps/character_creator; export PATH=/opt/flutter/bin:$PATH; S=/tmp/claude-0/s/657987531631/scratchpad; O=$1; rm -f $O/*
r(){ flutter test test/zz_goofy_test.dart --dart-define=OUT=$O --dart-define=ONLY=$1 2>&1 | grep -E "^walk|rror|tests failed" | cut -c1-500; }
r walkLoose,walkStomp & sleep 4; r walkHeadBack,walkFling & sleep 4; r walkCool,walkPunch,walkBouncy & wait
python3 $S/strip.py $O walkLoose walkHeadBack walkStomp walkCool walkPunch walkBouncy walkFling
python3 - $O <<'P'
import sys
from PIL import Image
O=sys.argv[1]
for k,ids in enumerate((['walkLoose','walkHeadBack','walkStomp','walkCool'],['walkPunch','walkBouncy','walkFling'])):
    im=Image.new('RGB',(1840,460*len(ids)))
    for i,d in enumerate(ids): im.paste(Image.open(f'{O}/strip_{d}.png'),(0,460*i))
    im.save(f'{O}/all{k}.png')
P
