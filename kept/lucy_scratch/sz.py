import json,struct,sys,collections
b=open(sys.argv[1],'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n])
print('json',n//1024,'KB'); bv=j['bufferViews']; im=sum(bv[i['bufferView']]['byteLength'] for i in j.get('images',[]) if 'bufferView' in i); print('images',im//1024,'KB',len(j['images']))
use=collections.Counter(); by=collections.Counter(); tri=collections.Counter(); seen=set()
import re
for nd in j['nodes']:
  if 'mesh' in nd: use[nd['mesh']]+=1
for nd in j['nodes']:
  if 'mesh' not in nd: continue
  k=re.sub(r'[_0-9]+$','',nd.get('name','?')); m=nd['mesh']
  t=sum(j['accessors'][p['indices']]['count']//3 if 'indices' in p else 0 for p in j['meshes'][m]['primitives']); tri[k]+=t
  if m not in seen:
    seen.add(m)
    for p in j['meshes'][m]['primitives']:
      for a in list(p['attributes'].values())+([p['indices']] if 'indices' in p else []):
        if a not in seen: seen.add(('a',a)); by[k]+=bv[j['accessors'][a].get('bufferView',0)]['byteLength']
print([(k,v//1024) for k,v in by.most_common(8)]); print(tri.most_common(14))
