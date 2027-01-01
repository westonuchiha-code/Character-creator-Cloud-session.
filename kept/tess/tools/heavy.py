import json,struct,sys,collections
b=open(sys.argv[1],'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n])
acc=j['accessors']; bv=j['bufferViews']
def tris(m): return sum((acc[p['indices']]['count'] if 'indices' in p else acc[p['attributes']['POSITION']]['count'])//3 for p in j['meshes'][m]['primitives'])
N=j['nodes']
def total(i):
    n=N[i]; return (tris(n['mesh']) if 'mesh' in n else 0)+sum(total(c) for c in n.get('children',[]))
c=collections.Counter(); k=collections.Counter(); use=collections.Counter()
import re
def walk(i,d):
    n=N[i]; nm=n.get('name','')
    if nm.startswith('obj_') or d>=3 or 'mesh' in n and not n.get('children'):
        key=re.sub(r'[_\d]+$','',nm); c[key]+=total(i); k[key]+=1; return
    if 'mesh' in n: c[nm]+=tris(n['mesh']); k[nm]+=1
    for x in n.get('children',[]): walk(x,d+1)
for r in j['scenes'][0]['nodes']: walk(r,0)
for a,t in c.most_common(28): print(a,k[a],t)
img=[(bv[i['bufferView']]['byteLength'],i.get('name')) for i in j.get('images',[])]
print('images',len(img),sum(x for x,_ in img)//1024,'KB; geometry',(len(b)-sum(x for x,_ in img))//1024,'KB; meshes',len(j['meshes']),'materials',len(j['materials']), 'prims',sum(len(m['primitives']) for m in j['meshes']), j.get('extensionsUsed'))
print('mesh reuse', len([1 for n in N if 'mesh' in n]))
