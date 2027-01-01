import json,struct,sys
b=open(sys.argv[1],'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); bin=b[28+n:]
def acc(i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; k={'SCALAR':1,'VEC3':3,'VEC4':4}[a['type']]
    o=v.get('byteOffset',0)+a.get('byteOffset',0)
    f=struct.unpack('<%df'%(a['count']*k),bin[o:o+a['count']*k*4]); return [f[i*k:i*k+k] for i in range(a['count'])]
want=sys.argv[2].split(',')
ex=j['extras'].get('clips',{})
for a in j['animations']:
    if a['name'] not in want: continue
    print('==',a['name'],json.dumps(ex.get(a['name']))[:700])
    for c in a['channels']:
        if c['target']['path']=='translation':
            nm=j['nodes'][c['target']['node']]['name']; s=a['samplers'][c['sampler']]; t=acc(s['input']); p=acc(s['output'])
            if nm in('hips','root'):
                step=max(1,len(t)//12); print(nm,' '.join('%.2f:(%.2f,%.2f,%.2f)'%(t[i][0],*p[i]) for i in range(0,len(t),step)),'end',t[-1],p[-1])
