import sys
from PIL import Image
D=sys.argv[1]+'/';ids=sys.argv[2].split(',')
for k in range(0,len(ids),4):
    im=Image.new('RGB',(1820,2600),'red')
    for j,i in enumerate(ids[k:k+4]): im.paste(Image.open(D+f's_{i}.png'),(0,j*650))
    im.save(D+f'p{k//4}.png')
