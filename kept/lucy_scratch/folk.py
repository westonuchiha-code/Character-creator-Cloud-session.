import sys
from PIL import Image
d,out,cols=sys.argv[1],sys.argv[2],int(sys.argv[3]); n=sys.argv[4:]
w,h=960,720; r=-(-len(n)//cols); o=Image.new('RGB',(cols*w,r*h))
for i,f in enumerate(n): o.paste(Image.open(f'{d}/{f}.png').convert('RGB').resize((w,h)),(i%cols*w,i//cols*h))
o.save(f'{d}/{out}.png')
