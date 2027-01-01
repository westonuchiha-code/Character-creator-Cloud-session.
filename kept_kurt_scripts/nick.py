from PIL import Image
S='/tmp/claude-0/s/954265419635/scratchpad/socks/'
o=Image.new('RGB',(460*5,488*4))
for j,(w,r) in enumerate((('old','sorted'),('new','sorted'),('old','gpu'),('new','gpu'))):
  im=Image.open(S+f'd_{w}_{r}_socks.png')
  for i,(y,x) in enumerate(((0,0),(2,0),(2,2),(4,0),(5,0))):
    o.paste(im.crop((x*230,y*244,x*230+230,y*244+244)).resize((460,488),Image.NEAREST),(i*460,j*488))
o.save(S+'nick.png')
