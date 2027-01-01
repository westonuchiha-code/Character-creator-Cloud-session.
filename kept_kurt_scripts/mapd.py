import glob
S='/tmp/claude-0/s/954265419635/scratchpad/'
for f in sorted(glob.glob(S+'map_new_*')):
    n=open(f).read().split('\n'); o=open(f.replace('map_new','map_old')).read().split('\n')
    ho={(x,y) for y,l in enumerate(o) for x,c in enumerate(l) if c=='*'}; hn={(x,y) for y,l in enumerate(n) for x,c in enumerate(l) if c=='*'}
    print(f.split('map_new_')[1],len(ho),len(hn),'new only',sorted(hn-ho)[:9],'old only',sorted(ho-hn)[:9])
    d=sorted(hn-ho)
    if d:
        x,y=d[0]
        for r in range(max(0,y-7),y+8): print('   ',o[r][max(0,x-14):x+15],'  ',n[r][max(0,x-14):x+15])
