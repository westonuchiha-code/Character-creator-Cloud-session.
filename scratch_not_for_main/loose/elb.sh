export AT=lowerArmL VIEWS=${VIEWS:-0,90,180} COLS=1 W=900 H=300 ZOOM=0,0.5
for g in $EBS; do TAG=_e$g EB=${g%,*} EI=${g#*,} TIMES=$T MOVES=$M WHO=$PPL bash /tmp/claude-0/s/657987531631/scratchpad/film.sh; done
python3 -I - <<P
from PIL import Image
gs='$EBS'.split(); ws='$PPL'.replace(':','_').replace('=','_').split(','); ms='$M'.split(','); n=len('$T'.split(','))
R=[(w,m,k) for m in ms for w in ws for k in range(n)]
o=Image.new('RGB',(900*len(gs),300*len(R)))
for c,g in enumerate(gs):
  for r,(w,m,k) in enumerate(R): o.paste(Image.open(f'/tmp/claude-0/s/657987531631/scratchpad/st/{w}_{m}_e{g}.png').crop((0,300*k,900,300*k+300)),(900*c,300*r))
if o.height>2400: o=o.resize((o.width*2400//o.height,2400))
o.save('/tmp/claude-0/s/657987531631/scratchpad/st/elb.png')
P
