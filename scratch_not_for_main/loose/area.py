import json,numpy as np,sys
exec(open('/tmp/claude-0/s/657987531631/scratchpad/vis.py').read().split('for sex in D:')[0])
for sex in D:
  H=[t for t in D[sex]['middle'] if not(t[1]=='fist' and t[3]==9)]; allH=D[sex]['middle']
  V=np.array([t[4:7] for t in allH]); A=V[:,0];E1=V[:,1]-A;E2=V[:,2]-A
  idx=[n for n,t in enumerate(allH) if not(t[1]=='fist' and t[3]==9)]
  out=[]
  for n in idx:
    t=allH[n];a,b,c=np.array(t[4:7]);N=np.cross(b-a,c-a);ar=np.linalg.norm(N)/2*1e6;N/=np.linalg.norm(N)
    dd=dirs[(dirs@N)>0.05][:350]
    k=24; g=[((i+.33)/k,(j+.33)/k) for i in range(k) for j in range(k-i)]
    fr=np.array([(~hit(a+(b-a)*u+(c-a)*v,dd,A,E1,E2,n)).mean() for u,v in g if u+v<1])
    out.append((round(ar*(fr>0).mean(),1),round(ar*fr.mean(),2),round(ar,0),t[1],t[2],t[3]))
  out.sort(key=lambda x:x[1]); print(sex)
  for o in out[:26]: print(o)
