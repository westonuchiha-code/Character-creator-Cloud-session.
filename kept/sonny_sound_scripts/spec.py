import sys,wave,json,numpy as np
from PIL import Image,ImageDraw
S='SCRATCH'
def one(i,W=300,H=150):
    w=wave.open(f'{S}/w/{i}.wav'); n=w.getnframes(); a=np.frombuffer(w.readframes(n),'<i2').reshape(-1,w.getnchannels()).mean(1)/32768.; sr=w.getframerate()
    N=1024; a2=np.pad(a,(N//2,N)); idx=np.linspace(0,len(a)-1,W).astype(int)
    fr=np.stack([a2[k:k+N]*np.hanning(N) for k in idx]); m=20*np.log10(np.abs(np.fft.rfft(fr))/N*4+1e-6)
    f=np.geomspace(40,18000,H)[::-1]; b=np.clip((f*N/sr).astype(int),0,N//2); im=m[:,b].T; im=np.clip((im+90)/80,0,1)
    rgb=np.stack([np.clip(im*2-.3,0,1),np.clip(im*1.6-.6,0,1),np.clip(im*1.2,0,1)*(1-im*.5)],2)
    # level in white under it
    im=Image.new('RGB',(W,H+46),'#111'); im.paste(Image.fromarray((rgb*255).astype('uint8')),(0,14)); d=ImageDraw.Draw(im)
    e=[np.abs(a[int(k*len(a)/W):int((k+1)*len(a)/W)+1]).max() for k in range(W)]
    for k,v in enumerate(e): d.line([(k,H+45),(k,H+45-int(v*30))],fill='#8f8')
    d.text((3,1),f'{i} {n/sr:.1f}s',fill='white'); return im
def sheet(ids,out,C=5):
    R=-(-len(ids)//C); o=Image.new('RGB',(C*306,R*202),'#444')
    for k,i in enumerate(ids): o.paste(one(i),(k%C*306,k//C*202))
    o.save(out)
k=sys.argv[2]; r=[x['id'] for x in json.load(open(S+'/all.json')) if x['kind'] in k.split(',')]
sheet(r,f'{S}/{sys.argv[1]}.png')
