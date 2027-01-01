import array
a=array.array('h',open('SCRATCH/live/morph.raw','rb').read())
L=a[0::2]; R=a[1::2]; n=len(L)
st=next((i for i in range(n) if abs(L[i])>200),None)
if st is None: print('silent'); raise SystemExit
z=0;g=[]
for i in range(st,n):
    if L[i]==0 and R[i]==0: z+=1
    else:
        if z>16: g.append((round(i/48000,3),z))
        z=0
d=[abs(L[i+1]-2*L[i]+L[i-1]) for i in range(st+1,n-1)]
b=[max(d[k:k+4800]) for k in range(0,len(d)-4800,4800)]
print('start',round(st/48000,2),'gaps',g[:10],'peak',max(map(abs,L)),'sharpest bend per 0.1 s',b)
