B='/tmp/claude-0/s/954265419635/scratchpad/'
def rd(f):
    d={}
    for l in open(B+f):
        if l.startswith('Q '):
            a=l.split();d[tuple(a[1:4])]=list(map(float,a[4:]))
    return d
o,n=rd('s_old.log'),rd('s_new.log');print(len(o),len(n))
for h in('null','low_hat_melon'):
    print(h,[round(sum(v[i] for k,v in o.items() if k[1]==h)) for i in range(5)],[round(sum(v[i] for k,v in n.items() if k[1]==h)) for i in range(5)])
c=sorted(((sum(n[k])-sum(o[k])),k) for k in o)
for x,k in c[:4]+c[-7:]:print(round(x,1),k,o[k],n[k])
print('worst new')
for k in sorted(n,key=lambda k:-max(n[k]))[:12]:print(k,o[k],n[k])
