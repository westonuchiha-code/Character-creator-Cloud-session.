import json,struct,sys,glob
import numpy as np
R='/tmp/claude-0/s/529021773904/scratchpad/town500/'
def rd(p):
    b=open(R+p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); return j,b[28+n:]
def acc(j,bi,a):
    A=j['accessors'][a]; v=j['bufferViews'][A['bufferView']]; o=v.get('byteOffset',0)+A.get('byteOffset',0)
    k={'VEC3':3,'VEC4':4,'SCALAR':1}[A['type']]; t={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[A['componentType']]
    d=np.frombuffer(bi,t,A['count']*k,o).reshape(-1,k).astype(float)
    return d/65535 if A.get('normalized') and t=='<u2' else d
srgb=lambda x:np.where(x<=.0031308,x*12.92,1.055*np.clip(x,0,None)**(1/2.4)-.055)*255
def far(base,time):
    j,b=rd(base+'.glb'); 
    nd=next(n for n in j['nodes'] if n['name']=='far'); p=j['meshes'][nd['mesh']]['primitives'][0]
    ca=p['attributes']['COLOR_0']; pos=acc(j,b,p['attributes']['POSITION']); idx=acc(j,b,p['indices']).astype(int).ravel()
    c=acc(j,b,ca)
    if time:
        tj,tb=rd(base+'.'+time+'.glb')
        for r in tj['extras']['replace']:
            if r['accessor']==ca: c=acc(tj,tb,r['with'])
    land=nd['extras']['land']
    P=pos[idx].reshape(-1,3,3); C=c[idx].reshape(-1,3,c.shape[1])[:,:,:3]
    n=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); l=np.linalg.norm(n,axis=1); l[l==0]=1; ny=n[:,1]/l
    walls=(abs(ny)<.3)&(P[:,:,1].max(1)>2); 
    m=j['materials'][p['material']]
    return srgb(C[walls].mean((0,1))).round(), srgb(C[:land].mean((0,1))).round(), int(walls.sum()), m.get('pbrMetallicRoughness',{}).get('baseColorFactor'), m.get('extensions')
for b in ('tiles/2_2.far','far/0_0','far/1_1','tiles/5_5.far'):
    for t in (None,'dusk','night'): print(b,t,far(b,t))
# the full tile's walls by day: baked colour alone
for t in (None,'dusk'):
    j,b=rd('tiles/2_2.glb'); tj=None
    if t: tj,tb=rd('tiles/2_2.'+t+'.glb'); rep={r['accessor']:r['with'] for r in tj['extras']['replace']}
    for i,n in enumerate(j['nodes']):
        if 'mesh' in n and 'building' in ' '.join(j['materials'][p['material']]['name'] for p in j['meshes'][n['mesh']]['primitives']):
            p=j['meshes'][n['mesh']]['primitives'][0]; ca=p['attributes']['COLOR_0']; c=acc(tj,tb,rep[ca]) if t and ca in rep else acc(j,b,ca)
            print(t,n['name'],j['materials'][p['material']]['name'],srgb(c[:,:3].mean(0)).round(),j['materials'][p['material']].get('pbrMetallicRoughness',{}).get('baseColorFactor'))
print('---- by direction, day')
def faces(P,C,n):
    out={}
    for k,v in {'+x':(1,0),'-x':(-1,0),'+z':(0,1),'-z':(0,-1)}.items():
        s=(n[:,0]*v[0]+n[:,2]*v[1]>.9)
        if s.any(): out[k]=srgb(C[s].mean((0,1))).round().tolist()
    return out
for t in (None,'dusk'):
    j,b=rd('tiles/2_2.glb'); jf,bf=rd('tiles/2_2.far.glb')
    rep=repf={}
    if t:
        tj,tb=rd('tiles/2_2.%s.glb'%t); rep={r['accessor']:r['with'] for r in tj['extras']['replace']}
        fj,fb=rd('tiles/2_2.far.%s.glb'%t); repf={r['accessor']:r['with'] for r in fj['extras']['replace']}
    def geo(j,b,node,rep,tj,tb):
        p=j['meshes'][node['mesh']]['primitives'][0]; ca=p['attributes']['COLOR_0']; tr=np.array(node.get('translation',[0,0,0]))
        idx=acc(j,b,p['indices']).astype(int).ravel(); P=acc(j,b,p['attributes']['POSITION'])[idx].reshape(-1,3,3)
        c=acc(tj,tb,rep[ca]) if ca in rep else acc(j,b,ca); C=c[idx].reshape(-1,3,c.shape[1])[:,:,:3]
        n=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); l=np.linalg.norm(n,axis=1); l[l==0]=1
        return P,C,n/l[:,None]
    par={c:i for i,n in enumerate(j['nodes']) for c in n.get('children',[])}
    for i,n in enumerate(j['nodes']):
        if n['name'].endswith('brick_A4583E'):
            q=i; o=np.zeros(3); 
            while q is not None: o+=np.array(j['nodes'][q].get('translation',[0,0,0])); q=par.get(q)
            P,C,N=geo(j,b,n,rep,tj if t else None,tb if t else None); print(t,'full brick',faces(P,C,N),'at',(P.reshape(-1,3).min(0)+o).round(1),(P.reshape(-1,3).max(0)+o).round(1),j['nodes'][par[i]].get('rotation')); lo=P.reshape(-1,3).min(0)+o; hi=P.reshape(-1,3).max(0)+o
    fn=next(n for n in jf['nodes'] if n['name']=='far'); P,C,N=geo(jf,bf,fn,repf,fj if t else None,fb if t else None)
    m=P.mean(1); s=(m[:,0]>lo[0]-1)&(m[:,0]<hi[0]+1)&(m[:,2]>lo[2]-1)&(m[:,2]<hi[2]+1)&(m[:,1]>.5)
    print(t,'far, same building',faces(P[s],C[s],N[s]),'heights',sorted(set(P[s][:,:,1].ravel().round(1))))
