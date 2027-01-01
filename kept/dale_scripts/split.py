import json,os,struct,collections,re,zlib,sys
def glb(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); return j,b[20+n+8:],n
hs={}
for t in ['switchback','ridge_run']:
    raw=collections.Counter(); zp=collections.Counter(); tri=collections.Counter()
    for r,_,q in os.walk(t):
        for x in q:
            p=os.path.join(r,x)
            if x.endswith('.md'): continue
            b=open(p,'rb').read()
            if x.endswith('.png'):
                hs.setdefault(x,set()).add(t); raw['pictures']+=len(b); zp['pictures']+=len(zlib.compress(b,6)); continue
            m=re.match(r'.*\.(dawn\.lightsoff|dawn|dusk|night)\.glb$',x)
            if m: raw['time '+m[1]]+=len(b); zp['time '+m[1]]+=len(zlib.compress(b,6)); continue
            if not r.endswith('tiles'): raw['sky, backdrop, map']+=len(b); zp['sky, backdrop, map']+=len(zlib.compress(b,6)); continue
            j,bn,n=glb(p); raw['tiles: lists (json)']+=n; zp['tiles: lists (json)']+=len(zlib.compress(b[20:20+n],6))
            seen=set()
            for nd in j['nodes']:
                if 'mesh' not in nd: continue
                nm=nd.get('name','')
                k='land' if nm.startswith(('terrain','floor','ground_','terrain_edge')) else 'roads' if nm.startswith(('street','edge_')) else 'blocks' if nm.startswith('b') and '_' in nm else 'trees' if nm.startswith('o') or 'cedar' in nm else 'other'
                if k=='roads' and 'shine' in nm: k='roads: wet shine twin'
                for pr in j['meshes'][nd['mesh']]['primitives']:
                    tri[k]+=j['accessors'][pr['indices']]['count']//3
                    for a in [pr['indices'],*pr['attributes'].values()]:
                        v=j['accessors'][a]['bufferView']
                        if v in seen: continue
                        seen.add(v); V=j['bufferViews'][v]; o=V.get('byteOffset',0); c=bn[o:o+V['byteLength']]
                        raw['tiles: '+k]+=len(c); zp['tiles: '+k]+=len(zlib.compress(c,6))
    print(t,'raw',round(sum(raw.values())/1048576),'zipped',round(sum(zp.values())/1048576))
    for k,v in raw.most_common(): print('  %-28s %6.1f MB  zipped %5.1f  %s'%(k,v/1048576,zp[k]/1048576,tri.get(k.replace('tiles: ',''),'')))
both=[x for x,v in hs.items() if len(v)==2]; print('shared pictures',len(both),sum(os.path.getsize('switchback/pictures/'+x) for x in both)>>10,'KB')
