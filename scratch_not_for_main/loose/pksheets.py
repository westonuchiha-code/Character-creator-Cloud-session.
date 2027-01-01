from PIL import Image,ImageDraw,ImageFont
import glob
ft=ImageFont.truetype([g for g in glob.glob('/usr/share/fonts/**/*.ttf',recursive=True) if 'Sans' in g][0],22)
o=Image.new('RGB',(1920,1620));d=ImageDraw.Draw(o)
for i,n in enumerate(['you','her','man_skinny','man_heavy','woman_skinny','woman_plus']):
    for j,b in enumerate(['low_jeans_skinny','low_jeans_cargo_baggy']):
        o.paste(Image.open(f'{n}_walkPockets_pk_{b}.png').crop((0,0,960,270)),(960*j,270*i)); d.text((960*j+8,270*i+6),['tight','loose'][j],font=ft,fill='white')
o.save('pockets_bodies.png')
o=Image.new('RGB',(1920,1120),(20,22,26));d=ImageDraw.Draw(o)
for j,t in enumerate(['before','after']):
    d.text((960*j+10,8),t,font=ft,fill='white')
    for i,n in enumerate(['you','her']):
        im=Image.open(f'{n}_walkPockets_pk_{t}.png')
        for k in range(4): o.paste(im.crop((480*k,0,480*k+480,270)),(960*j+480*(k%2),40+540*i+270*(k//2)))
o.save('pockets_before_after.png')
o=Image.new('RGB',(1920,2160));d=ImageDraw.Draw(o)
k=0
for l,f in [('side','you_walkPockets_pk_side'),('side','her_walkPockets_pk_side')]+[(f'{w}, {m}',f'{n}_{m}{t}') for w,n,t in (('skirt','her','_fb_skirt'),('leggings','her','_fb_leg'),('anime','kei','_fb')) for m in ('walkPocket','walkPockets')]:
    o.paste(Image.open(f+'.png').crop((0,0,1920,270)),(0,270*k)); d.text((8,270*k+6),l,font=ft,fill='white'); k+=1
o.save('pockets_other.png')
