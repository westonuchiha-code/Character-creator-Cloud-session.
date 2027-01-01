import json,struct,sys,numpy as np
S=sys.argv[1]
def load(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); bn=b[20+n+8:]
    T={5120:'i1',5121:'u1',5122:'i2',5123:'u2',5125:'u4',5126:'f4'}; N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
    def acc(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; c=N[a['type']]; dt=np.dtype('<'+T[a['componentType']])
        o=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride',0) or dt.itemsize*c
        r=np.ndarray((a['count'],c),dt,bn,o,(st,dt.itemsize)); r=r.astype('f8')
        if a.get('normalized'): r=np.maximum(r/ (np.iinfo(dt).max),-1)
        return r
    out=[]
    def rot(q):
        x,y,z,w=q; return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
    def visit(i,M):
        nd=j['nodes'][i]; L=np.eye(4)
        if 'matrix' in nd: L=np.array(nd['matrix']).reshape(4,4).T
        else:
            L[:3,:3]=rot(nd.get('rotation',[0,0,0,1]))*np.array(nd.get('scale',[1,1,1])); L[:3,3]=nd.get('translation',[0,0,0])
        M=M@L
        if 'mesh' in nd:
            for p in j['meshes'][nd['mesh']]['primitives']:
                v=acc(p['attributes']['POSITION']); v=(M[:3,:3]@v.T).T+M[:3,3]
                ix=acc(p['indices']).astype(int).ravel() if 'indices' in p else np.arange(len(v))
                out.append((nd.get('name','?')+'|'+j['materials'][p.get('material',0)].get('name','?'),v[ix].reshape(-1,3,3)))
        for c in nd.get('children',[]): visit(c,M)
    for r in j['scenes'][0]['nodes']: visit(r,np.eye(4))
    return out
cache={}
W=json.load(open('assets/exports/west_pass/west_pass.world.json'))
for ln in open(S+'/rays.txt'):
    f=ln.split(); s,up=int(f[1]),float(f[2]); o=np.array(list(map(float,f[3:6]))); d=np.array([float(f[6]),0,float(f[7])]); solid=float(f[8]); c,r=int(f[-2]),int(f[-1])
    best=(99,'')
    k=(c,r)
    if k not in cache: cache[k]=load(f'assets/exports/west_pass/tiles/{c}_{r}.glb')
    ox,_,oz=[t for t in W['tiles'] if t['id']==f'{c}_{r}'][0]['at']
    for name,t in cache[k]:
        if name.split('|')[1].startswith(('film','shadow')): continue
        for shift in ((ox,oz),):
            q=o-np.array([shift[0],0,shift[1]])
            a,b,e=t[:,0],t[:,1],t[:,2]; e1=b-a;e2=e-a;h=np.cross(d,e2);det=(e1*h).sum(1);ok=abs(det)>1e-9
            inv=np.where(ok,1/np.where(ok,det,1),0);sv=q-a;u=(sv*h).sum(1)*inv;qq=np.cross(sv,e1);v=(qq@d)*inv;tt=(e2*qq).sum(1)*inv
            m=ok&(u>=0)&(v>=0)&(u+v<=1)&(tt>3)&(tt<14)
            if m.any() and tt[m].min()<best[0]: best=(tt[m].min(),name+str(shift!=(0,0)))
    print(s,up,'solid %.2f picture %.2f  behind %+.2f %s'%(solid,best[0],solid-best[0],best[1]))
