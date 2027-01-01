from PIL import Image
import sys
n=sys.argv[1:]; o=Image.new('RGB',(3*800,((len(n)+2)//3)*600))
for i,f in enumerate(n): o.paste(Image.open('/tmp/claude-0/s/592422551017/scratchpad/road/'+f+'_fog.png').convert('RGB').resize((800,600)),(i%3*800,i//3*600))
o.save('/tmp/claude-0/s/592422551017/scratchpad/road/all.png')
