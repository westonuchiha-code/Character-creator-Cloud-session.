import sys,glob,struct,json,hashlib
sys.argv=['x']; exec(open('/tmp/scratch/dedupe.py').read())
S='/tmp/scratch/'
for n in('the_scrapyard','the_town_street','the_great_hall'):
    a=open(S+'rooms_now/%s.glb'%n,'rb').read();b=open(S+'rooms2/%s.glb'%n,'rb').read()
    ja,jb=[json.loads(x[20:20+struct.unpack('<I',x[12:16])[0]]) for x in(a,b)]
    print(n,'geometry same',content(a)==content(b),'nodes same',ja['nodes']==jb['nodes'],'materials same',ja.get('materials')==jb.get('materials'),'extras same',ja.get('extras')==jb.get('extras'))
def rep(f):
    _,j,B=load(f);seen=set();r=t=0
    for v in j['bufferViews']:
        o=v.get('byteOffset',0);d=B[o:o+v['byteLength']];h=hashlib.sha1(d).digest();t+=len(d)
        if h in seen:r+=len(d)
        seen.add(h)
    return r,t
for lab,p in(('monsters','apeout/Ape/monsters/*.glb'),('characters','d4/Drive/characters/*.glb'),('race pack','race/Race 5/**/*.glb'),('drive pack','d4/Drive/**/*.glb')):
    x=[(*rep(f),f) for f in glob.glob(S+p,recursive=True) if '/rooms/' not in f]
    if x: print(lab,len(x),'files, repeated %.2f of %.1f MB;'%(sum(a[0] for a in x)/1e6,sum(a[1] for a in x)/1e6),'worst',[('%.0f%%'%(100*a[0]/a[1]),'%.2f MB'%(a[1]/1e6),a[2].split('/')[-1]) for a in sorted(x,key=lambda a:-a[0])[:3]])
