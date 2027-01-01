import json,struct,collections
b=open('assets/exports/town.glb','rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); N=j['nodes']; e=j['extras']
print(len(b)//1024,'KB',len(N),'nodes',e['triangles'],e['vertices'],{k:json.dumps(v)[:200] for k,v in e.items() if k not in('design','objects','solids','walk','floor','grid','textureSizes')})
c=collections.Counter()
def show(i,d,path):
    x=N[i]; nm=x.get('name',''); ex=x.get('extras',{})
    if d<=1: c[nm.split('_')[0]]+=1
    if ('room' in ex and d) or 'door' in ex or nm.startswith('mark'): print(path[-50:],nm,x.get('translation'),json.dumps(ex)[:240])
    for k in x.get('children',[]): show(k,d+1,path+'/'+nm)
for r in j['scenes'][0]['nodes']: show(r,0,'')
print(c)
