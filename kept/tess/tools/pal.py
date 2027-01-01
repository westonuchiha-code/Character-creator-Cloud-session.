import json,struct,sys,io,zlib
import numpy as np
from PIL import Image
b=open(sys.argv[1],'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);V=j['bufferViews'];B=b[28+n:];was=now=0;c=0
for i in j['images']:
    v=V[i['bufferView']];x=B[v['byteOffset']:][:v['byteLength']];im=Image.open(io.BytesIO(x));was+=len(x);col=im.getcolors(256)
    if not col: now+=len(x);continue
    a=np.asarray(im);k=a.shape[2];u,ix=np.unique(a.reshape(-1,k),axis=0,return_inverse=True);h,w=a.shape[:2]
    bits=1 if len(u)<=2 else 2 if len(u)<=4 else 4 if len(u)<=16 else 8
    p=ix.reshape(h,w).astype('u1');per=8//bits;p=np.pad(p,((0,0),(0,-w%per)));q=np.zeros((h,p.shape[1]//per),'u1')
    for m in range(per): q|=p[:,m::per]<<(8-bits*(m+1))
    z=len(zlib.compress(np.hstack([np.zeros((h,1),'u1'),q]).tobytes(),9))+57+12+len(u)*3+((12+len(u)) if k==4 else 0)
    c+=z<len(x);now+=min(z,len(x))
print(sys.argv[1].split('/')[-1],'pictures %.2f MB, with palettes %.2f MB, %d of %d smaller'%(was/1e6,now/1e6,c,len(j['images'])))
