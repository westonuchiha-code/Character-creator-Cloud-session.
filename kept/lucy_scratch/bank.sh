cd "/home/user/Character-creator-Cloud-session./packages/room_kit"; S=/tmp/claude-0/s/592422551017/scratchpad; export PATH=/opt/flutter/bin:$PATH
T="timeout 115 flutter test --no-pub --enable-impeller --enable-flutter-gpu tool/dark_woods_sheet_test.dart --dart-define=OUT=$S/dw"
($T --dart-define=SCENE=bank 2>&1 | grep -a "rror\|passed\|\[E\]" -A5 | head -20)& (sleep 4; $T --dart-define=ONLY=ntdEarthBank 2>&1 | grep -a "rror\|passed\|\[E\]" -A5 | head)& wait
python3 -c "
from PIL import Image
a=Image.open('$S/dw/bank.png').convert('RGB'); b=Image.open('$S/dw/pieces.png').convert('RGB'); print(a.size,b.size)
o=Image.new('RGB',(a.width+b.width,max(a.height,b.height))); o.paste(a,(0,0)); o.paste(b,(a.width,0)); o.save('$S/dw/both.png')"
