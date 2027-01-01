export FOLLOW=1 VIEWS=0,40,90 COLS=1 W=1050 H=350 ZOOM=-0.05,0.75 WHO=herjeans,herstripe MOVES=kneel,ladderClimb,kickHighRound,run TIMES=0.6
for g in $*; do TAG=_g$g GH=$g bash /tmp/claude-0/s/657987531631/scratchpad/film.sh; done
python3 -I - $* <<'P'
import sys
from PIL import Image
gs=sys.argv[1:]; o=Image.new('RGB',(1050*len(gs),2800))
for c,g in enumerate(gs):
  for r,(w,m) in enumerate([(w,m) for w in('herjeans','herstripe') for m in('kneel','ladderClimb','kickHighRound','run')]): o.paste(Image.open(f'/tmp/claude-0/s/657987531631/scratchpad/st/{w}_{m}_g{g}.png').crop((0,0,1050,350)),(c*1050,r*350))
o.resize((o.width*2//3,o.height*2//3)).save('/tmp/claude-0/s/657987531631/scratchpad/st/hem.png')
P
