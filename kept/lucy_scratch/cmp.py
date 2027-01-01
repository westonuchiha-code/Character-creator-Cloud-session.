import collections
a,b=[open(f'/tmp/claude-0/s/592422551017/scratchpad/dump{i}.txt').read().split('\n') for i in (0,1)]
A,B=collections.Counter(a),collections.Counter(b)
for n,d in (('gone',A-B),('new',B-A)):
    print(n,collections.Counter(k.split(' ')[0] for k in d.elements())); print([k for k in d if not k.startswith('land') and n=='gone'][:12])
la,lb=[{tuple(x.split()[1:3]):float(x.split()[3]) for x in q if x.startswith('land')} for q in (a,b)]
c=sorted(((abs(la[k]-lb[k]),k) for k in la if la[k]!=lb[k]),reverse=True); print(len(c),c[:10])
