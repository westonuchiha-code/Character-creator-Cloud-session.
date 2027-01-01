import sys
S='/tmp/claude-0/s/954265419635/scratchpad/'
for n in sys.argv[1:]:
  d={}
  for l in open(S+f'n_{n}.pairs'):
    p=l.rstrip('\n').split('\t')
    if p[0].startswith('houseBrush/') and p[1]=='0' and p[2]=='wrong' and p[3].count('brushFace')==2: d[p[0]]=d.get(p[0],0)+int(p[4])
  print(n,{k:v for k,v in d.items() if v>50})
  print('   preset',[l.strip() for l in open(S+f'n_{n}.txt') if l.startswith(('houseBrush/googly/crimped#0','mopStaff/sleepy/crimped#0'))])
