B=/tmp/claude-0/s/954265419635/scratchpad
i=1; for h in rolled_curls_bow,head:low_hat_melon long_fade,head:low_hat_melon long_fade; do VIEWS=180,150,120 SPAN=45 LIFT=42 bash $B/mvx.sh hair:low_hair_$h,top:low_hoodie_raglan idle@0.0 | tail -1; cp $B/mve/moves_male.png $B/beard/f$i.png; cp $B/mve/moves_female.png $B/beard/g$i.png; i=$((i+1)); done
python3 -c "
from PIL import Image
I=[Image.open('$B/beard/%s%d.png'%(c,i)).convert('RGB') for i in(1,2,3) for c in 'fg'];I=[a.crop((0,0,700,254)) for a in I]
o=Image.new('RGB',(1400,254*3))
for k,a in enumerate(I):o.paste(a,(k%2*700,k//2*254))
o.resize((2400,1306)).save('$B/beard/z10.png')"
