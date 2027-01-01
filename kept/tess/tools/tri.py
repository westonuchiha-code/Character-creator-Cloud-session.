from PIL import Image,ImageDraw,ImageFont
import glob
S='/tmp/scratch/race/shots/'
f=ImageFont.load_default(34)
g=lambda n:Image.open(glob.glob(S+'*_'+n+'.png')[0]).convert('RGB').resize((960,540),Image.LANCZOS)
o=Image.new('RGB',(2880,1140),(20,20,26)); d=ImageDraw.Draw(o)
for i,(t,a,b) in enumerate([('DAY','grid_day','grid_front'),('DUSK','grid_dusk','grid_dusk_front'),('NIGHT','grid_night','grid_night_front')]):
    d.text((i*960+20,10),t,font=f,fill=(255,255,255)); o.paste(g(a),(i*960,60)); o.paste(g(b),(i*960,600))
o.save('/tmp/scratch/race/day_dusk_night.png')
