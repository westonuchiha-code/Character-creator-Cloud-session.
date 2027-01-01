import json,struct,sys
def load(p):
    b=open(p,'rb').read()
    n=struct.unpack('<I',b[12:16])[0]
    j=json.loads(b[20:20+n])
    return j,b[20+n+8:]
import math
CT={5120:'b',5121:'B',5122:'h',5123:'H',5125:'I',5126:'f'}
NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def acc(j,b,i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]
    off=v.get('byteOffset',0)+a.get('byteOffset',0); n=NC[a['type']]; f=CT[a['componentType']]
    sz=struct.calcsize(f)*n; stride=v.get('byteStride',sz)
    return [struct.unpack_from('<%d%s'%(n,f),b,off+k*stride) for k in range(a['count'])]
def tris(j,b,node):
    out=[]
    m=j['nodes'][node].get('mesh')
    if m is None: return out
    for p in j['meshes'][m]['primitives']:
        pos=acc(j,b,p['attributes']['POSITION'])
        idx=[x[0] for x in acc(j,b,p['indices'])] if 'indices' in p else list(range(len(pos)))
        mat=j['materials'][p['material']]['name'] if 'material' in p else None
        for k in range(0,len(idx),3):
            out.append((pos[idx[k]],pos[idx[k+1]],pos[idx[k+2]],mat))
    return out
def normal(t):
    a,b,c=t[0],t[1],t[2]
    u=[b[i]-a[i] for i in range(3)]; v=[c[i]-a[i] for i in range(3)]
    n=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]]
    l=math.sqrt(sum(x*x for x in n)) or 1
    return [x/l for x in n], l/2
