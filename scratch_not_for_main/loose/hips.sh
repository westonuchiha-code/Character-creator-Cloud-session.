export TAG=_$1 FOLLOW=1 VIEWS=0,40,90 COLS=1 W=1050 H=350 ZOOM=-0.05,0.75 WHO=you,herjeans,male:bottom=low_shorts_floral
MOVES=sit,kneel,ladderClimb TIMES=0.6 bash /tmp/claude-0/s/657987531631/scratchpad/film.sh
MOVES=kickFront,kickHighRound TIMES=0.45 bash /tmp/claude-0/s/657987531631/scratchpad/film.sh
MOVES=ropeClimb TIMES=0.3 bash /tmp/claude-0/s/657987531631/scratchpad/film.sh
python3 -I - $1 <<'P'
import sys
from PIL import Image
o=Image.new('RGB',(3150,2100)); t=sys.argv[1]
for r,m in enumerate(['sit','kneel','ladderClimb','kickFront','kickHighRound','ropeClimb']):
  for c,w in enumerate(['you','herjeans','male_bottom_low_shorts_floral']): o.paste(Image.open(f'/tmp/claude-0/s/657987531631/scratchpad/st/{w}_{m}_{t}.png').crop((0,0,1050,350)),(c*1050,r*350))
o.resize((2000,1333)).save(f'/tmp/claude-0/s/657987531631/scratchpad/st/hips_{t}.png')
P
