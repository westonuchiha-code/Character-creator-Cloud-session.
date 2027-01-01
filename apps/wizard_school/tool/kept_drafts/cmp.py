import json,struct
def load(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); return j
a=load('/tmp/claude-0/s/295714559589/scratchpad/street_before.glb'); b=load('assets/exports/street.glb')
def objs(j,dx):
    return {x['name']:tuple(round(v,3) for v in (x['translation'][0]+dx,*x['translation'][1:],*x.get('rotation',[0,0,0,1]))) for x in j['nodes'] if x.get('name','').startswith('obj_') and 'translation' in x}
A=objs(a,50); B=objs(b,36)
print(len(A),len(B),'gone',sorted(set(A)-set(B)),'new',sorted(set(B)-set(A))); print('moved',[(k,A[k],B[k]) for k in A if k in B and A[k]!=B[k]][:20])
for k in ('width','depth','triangles'): print(k,a['extras'][k],b['extras'][k])
