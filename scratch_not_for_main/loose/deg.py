import sys;sys.path.insert(0,sys.argv[1]);from jump import *
S=sys.argv[1];D=sys.argv[2];names=['Small small','Small','Small big','Large small','Large','Large big','Mini small','Mini','Mini big','tall','short','Real m','Real f']
js=['upperL','foreL','handL','upperR','foreR','handR']
def deg(t,f,j):
    return [0]+[2*math.degrees(math.acos(min(1,abs(sum(t[i*24+j*4+a]*t[(i-1)*24+j*4+a] for a in range(4)))))) for i in range(1,f)]
worst=[]
for n in range(13):
    a=load(S+'/c0',n);b=load(D,n)
    for id in b:
        f,_,ra,ta=a[id];_,_,rb,tb=b[id]
        if ta==tb: continue
        ch=[i for i in range(f) if ta[i*24:i*24+24]!=tb[i*24:i*24+24]]
        out=[];s=set(ch)|{i+1 for i in ch if i+1<f}
        for j in range(6):
            x=deg(ta,f,j);y=deg(tb,f,j);X=max(x[i] for i in s);Y=max(y[i] for i in s)
            if X>25 and Y<X-3 or Y>X+8 and Y>25: out.append(f'{js[j]} {X:.0f}->{Y:.0f}')
            if Y>45: worst.append((round(Y),round(X),names[n],id,js[j]))
        if id in ('throwWindup','energyHand','energyFinger','energyFire','hammer','sweep','selectIdle') or (n not in(8,10)): print(names[n],id,f'{len(ch)} frames','; '.join(out))
print('STILL OVER 45',sorted(worst,reverse=True))
