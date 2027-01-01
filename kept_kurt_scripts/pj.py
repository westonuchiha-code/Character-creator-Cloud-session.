import sys
S='/tmp/claude-0/s/954265419635/scratchpad/w3/'
n={tuple(l.split('|')[1:4]):[float(x) for x in l.strip().split('|')[4:]] for l in open(S+sys.argv[1],errors='replace') if l.startswith('P|')}
print(len(n)); 
for k,v in sorted(n.items(),key=lambda e:-max(e[1][0],e[1][2])):
    d=k[2].startswith('vape') and not k[2].startswith('vapeCast@') or k[2] in('castMagic','heal','summon') or k[2].startswith('limit')
    if k[2]!='confused' and max(v[0],v[2])>(20 if d else 11): print(k,v)
