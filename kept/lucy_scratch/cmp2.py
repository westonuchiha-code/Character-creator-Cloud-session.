import sys
from PIL import Image,ImageChops,ImageStat
S='/tmp/claude-0/s/592422551017/scratchpad/'
rows=sys.argv[2:]
im=Image.new('RGB',(960*2+6,546*len(rows)))
for k,v in enumerate(rows):
  a,b=[Image.open(f'{S}{p}/{v}.png').convert('RGB') for p in ('pb','pa')]
  print(v,'mean colour',[round(x,1) for x in ImageStat.Stat(a).mean],[round(x,1) for x in ImageStat.Stat(b).mean],'mean diff',round(sum(ImageStat.Stat(ImageChops.difference(a,b)).mean)/3,2))
  im.paste(a,(0,k*546)); im.paste(b,(966,k*546))
im.save(S+sys.argv[1])
