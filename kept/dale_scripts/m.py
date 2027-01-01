import json,struct,sys,glob
from collections import Counter
def J(f):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; return json.loads(b[20:20+n])
mats=Counter(); non=Counter(); unl=Counter()
for f in sys.argv[1:]:
    j=J(f)
    for m in j.get('meshes',[]):
        for p in m['primitives']:
            mt=j['materials'][p['material']]
            n=mt['name'].split(':')[0]
            u='KHR_materials_unlit' in mt.get('extensions',{})
            mats[(n,u,'NORMAL' in p['attributes'],mt.get('alphaMode','O'),mt.get('extras',{}).get('blend'))]+=1
for k,v in sorted(mats.items(),key=str): print(k,v)
