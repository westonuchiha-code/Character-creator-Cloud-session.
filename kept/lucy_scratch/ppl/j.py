from PIL import Image
import os
a=[Image.open(n+'.png').convert('RGB') for n in ('line','faces','sleep','h0','h10','h20','h30') if os.path.exists(n+'.png')]
o=Image.new('RGB',(2000,sum(i.height for i in a))); y=0
for i in a: o.paste(i,(0,y)); y+=i.height
o.save('folk.png')
