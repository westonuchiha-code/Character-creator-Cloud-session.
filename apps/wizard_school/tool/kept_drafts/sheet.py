import sys,os
from PIL import Image
f,out,start,step,n,cols=sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4]),int(sys.argv[5]),int(sys.argv[6])
W,H=640,480; k=float(sys.argv[7]) if len(sys.argv)>7 else .75
tot=os.path.getsize(f)//(W*H*4); print('frames',tot)
w,h=int(W*k),int(H*k); S=Image.new('RGB',(cols*w,-(-n//cols)*h))
fh=open(f,'rb')
for i in range(n):
    j=start+i*step
    if j>=tot: break
    fh.seek(j*W*H*4); im=Image.frombytes('RGBA',(W,H),fh.read(W*H*4)).convert('RGB').resize((w,h)); S.paste(im,((i%cols)*w,i//cols*h))
S.save(out)
