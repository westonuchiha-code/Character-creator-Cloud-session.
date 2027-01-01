import glob,os
S='/tmp/claude-0/s/954265419635/scratchpad'
def rd(fs):
    r={}
    for f in fs:
        for x in open(f):
            n,w,c=x.rstrip('\n').split('\t'); k=n; i=2
            while k in r: k=f'{n}#{i}'; i+=1
            r[k]=(int(w),int(c))
    return r
B={}; 
big={'back_fit_flush','bed_parts_flush','engine_flush'}
A0=rd([S+'/m_car_a_part.txt']); tot=[0,0,0,0,0]
for d in sorted(glob.glob(S+'/cars_z/*.done')):
    n=os.path.basename(d)[:-5]; Z=rd([d[:-5]+'.txt'])
    A=A0 if n in big or n.startswith('body_parts') else rd([f'{S}/cars_a/{n}.txt'])
    miss=[k for k in Z if k not in A]; ks=[k for k in Z if k in A]
    w=[(k,A[k][0],Z[k][0]) for k in ks if Z[k][0]>A[k][0]]; b=sum(Z[k][0]<A[k][0] for k in ks)
    x=[len(ks),sum(A[k][0] for k in ks),sum(Z[k][0] for k in ks),b,len(w)]; tot=[p+q for p,q in zip(tot,x)]
    print(n,*x,w[:5],'missing',len(miss))
print('TOTAL',*tot)
