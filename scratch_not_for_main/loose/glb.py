import json,struct,sys,io
from PIL import Image,ImageDraw
b=open(sys.argv[1],'rb').read()
n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); B=b[28+n:]
def im(i):
    v=j['bufferViews'][j['images'][i]['bufferView']]; o=v.get('byteOffset',0); return Image.open(io.BytesIO(B[o:o+v['byteLength']]))
print([(i.get('name'),im(k).size) for k,i in enumerate(j['images'])])
print([m.get('name') for m in j['meshes']])
im(0).convert('RGB').resize((1536,1536*im(0).size[1]//im(0).size[0])).save('st/atlas.png')
a=im(0).convert('RGB')
print('trunk bottom rows'); 
for y in range(185,208,2): print(y,[sum(a.getpixel((x,y)))//3 for x in range(5,130,8)])
print('leg top rows')
for y in range(208,250,3): print(y,[sum(a.getpixel((x,y)))//3 for x in range(2,160,10)])
