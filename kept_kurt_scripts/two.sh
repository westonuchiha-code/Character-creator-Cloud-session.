B=/tmp/claude-0/s/954265419635/scratchpad; K=lib/src/facet/realistic
for v in i k; do cp $B/keep/h_$v.dart $K/ps2_hair.dart; for h in solid_long_fringe solid_long_middle; do VIEWS=180,150,120 SPAN=45 LIFT=42 bash $B/mvx.sh hair:low_hair_$h,head:low_hat_melon,top:low_hoodie_raglan idle@0.0 | tail -1; cp $B/mve/moves_male.png $B/beard/$v$h.png; done; done
python3 -c "
from PIL import Image
I=[Image.open('$B/beard/%s%s.png'%(v,h)).convert('RGB').crop((0,0,700,254)) for h in('solid_long_fringe','solid_long_middle') for v in 'ik']
o=Image.new('RGB',(1400,508))
for k,a in enumerate(I):o.paste(a,(k%2*700,k//2*254))
o.resize((2400,870)).save('$B/beard/z10.png')"
