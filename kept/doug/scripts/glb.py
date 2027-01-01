import json,struct,sys,numpy as np
CT={5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'};N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
class G:
    def __init__(s,p):
        b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; s.j=json.loads(b[20:20+n]); s.b=b[28+n:]; s.size=len(b)
    def acc(s,i):
        a=s.j['accessors'][i]; v=s.j['bufferViews'][a['bufferView']]; t=np.dtype(CT[a['componentType']]); k=N[a['type']]
        o=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride') or t.itemsize*k
        r=np.ndarray((a['count'],k),t,s.b,o,(st,t.itemsize)).copy()
        if a.get('normalized'): r=r.astype('f8')/np.iinfo(t).max
        return r
    def view(s,i):
        v=s.j['bufferViews'][i]; o=v.get('byteOffset',0); return s.b[o:o+v['byteLength']]
    def world(s):
        out={}
        def m(n):
            if 'matrix' in n: return np.array(n['matrix']).reshape(4,4).T
            t=n.get('translation',[0,0,0]);q=n.get('rotation',[0,0,0,1]);c=n.get('scale',[1,1,1]);x,y,z,w=q
            R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
            M=np.eye(4);M[:3,:3]=R*c;M[:3,3]=t;return M
        def go(i,P,par):
            n=s.j['nodes'][i];W=P@m(n);out[i]=(W,par)
            for c in n.get('children',[]):go(c,W,i)
        for r in s.j['scenes'][s.j.get('scene',0)]['nodes']:go(r,np.eye(4),None)
        return out
    def meshes(s):
        W=s.world()
        for i,(M,par) in W.items():
            n=s.j['nodes'][i]
            if 'mesh' not in n: continue
            for p in s.j['meshes'][n['mesh']]['primitives']:
                P=s.acc(p['attributes']['POSITION']).astype('f8'); I=s.acc(p['indices'])[:,0] if 'indices' in p else np.arange(len(P))
                yield n.get('name',''),n,p,P@M[:3,:3].T+M[:3,3],I.reshape(-1,3)
def area(P,I):
    a,b,c=P[I[:,0]],P[I[:,1]],P[I[:,2]]; return np.linalg.norm(np.cross(b-a,c-a),axis=1)/2
