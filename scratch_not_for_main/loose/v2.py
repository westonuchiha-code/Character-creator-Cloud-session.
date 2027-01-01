import json,struct,sys
b=open(sys.argv[1],'rb').read()
n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); B=b[28+n:]
def acc(i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0)
    c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]; t={5126:'f',5121:'B',5123:'H',5125:'I'}[a['componentType']]
    z=struct.calcsize(t)*c; st=v.get('byteStride') or z
    return [struct.unpack_from('<%d%s'%(c,t),B,o+k*st) for k in range(a['count'])]
m=[m for m in j['meshes'] if m.get('name')=='body'][0]['primitives'][0]; A=m['attributes']; print(A.keys())
P,N,T,J,W=[acc(A[k]) for k in('POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0')]
sk=j['skins'][0]['joints']; nm=lambda q:j['nodes'][sk[q]]['name']
for k,(p,q) in enumerate(zip(P,T)):
    if .55<p[1]<.83 and q[1]>.405 and p[2]>-.12 and -.001<p[0]<.12 and q[0]<.32:
        ww=[(nm(a),round(w,2)) for a,w in zip(J[k],W[k]) if w>.001]
        print(k,'leg' if q[1]>.405 else 'trunk','p',[round(v,3) for v in p],'n',[round(v,2) for v in N[k]],'px',round(q[0]*512,1),round(q[1]*512,1),ww)
