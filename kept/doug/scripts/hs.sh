S=/tmp/claude-0/s/106461917821/scratchpad; . $S/env.sh; cd $S/rm/packages/car_kit
timeout 118 flutter test --no-pub --enable-impeller --enable-flutter-gpu tool/lamp_halo_sheet_test.dart --dart-define=OUT=$S/halo --dart-define=PARTS=$1 --dart-define=NAME=$2 2>&1 | tail -2 | cut -c1-300
python3 - $2 <<'PY'
from PIL import Image
import glob,sys
S='/tmp/claude-0/s/106461917821/scratchpad/halo/'
f=sorted(glob.glob(S+'halo_*_%s.png'%sys.argv[1]))
im=Image.new('RGB',(1260,1080))
for i,p in enumerate(f):
    a=Image.open(p).convert('RGB')
    for r in range(3):
        if r==1: continue
        t=a.crop((480,r*300+20,840,r*300+260)) if 0 else a.crop((420+80,r*300+10,840-60,r*300+190+80))
        t=t.resize((420,390)).crop((0,60,420,240)) if 0 else t.crop((0,70 if r==0 else 60,280,190+60)).resize((420,270)).resize((420,180))
        im.paste(t,((i%3)*420,(i//3)*360+(r//2)*180))
im.save(S+'all_%s.png'%sys.argv[1])
PY
