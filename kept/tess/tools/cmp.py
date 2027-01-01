import json,struct,sys,collections,re
def L(f):
    b=open(f,'rb').read();n=struct.unpack('<I',b[12:16])[0];return json.loads(b[20:20+n]),len(b),b[28+n:]
r=[]
for f in sys.argv[1:]:
    j,z,B=L(f);A=j['accessors'];N={'SCALAR':1,'VEC3':3,'VEC4':4,'VEC2':2,'MAT4':16};S={5121:1,5123:2,5125:4,5126:4}
    names={a['name'] for a in j['animations']};r.append((j,names))
    o=collections.Counter();t=0;nk=0;ident=0;seen=set()
    for a in j['animations']:
        for c in a['channels']:
            s=a['samplers'][c['sampler']]
            for w,i in(('t',s['input']),('v',s['output'])):
                if i in seen: continue
                seen.add(i);o[w]+=S[A[i]['componentType']]*N[A[i]['type']]*A[i]['count']
    print(f[-40:],'%.2f MB'%(z/1e6),len(names),'clips',len(j['images']),'pics %.2f'%(sum(j['bufferViews'][i['bufferView']]['byteLength'] for i in j['images'])/1e6),'keys',{k:round(v/1e6,2) for k,v in o.items()},'json %.2f'%(len(json.dumps(j,separators=(',',':')))/1e6),'accessors',len(A))
if len(r)==2:
    g=collections.Counter(); cl=r[1][0]['extras']['clips']
    cl=cl if isinstance(cl,dict) else {c.get('name'):c for c in cl}
    for n in r[1][1]-r[0][1]: g[str(cl.get(n,{}).get('group'))]+=1
    print('new clips',len(r[1][1]-r[0][1]),g.most_common(30),'gone',len(r[0][1]-r[1][1]))
    p=lambda j:collections.Counter(re.sub(r'^(mood|face)_[^_@]*','\\1',i.get('name','')) for i in j['images'])
    print('pics before',p(r[0][0]).most_common(14),'\nnow',p(r[1][0]).most_common(24)); m=lambda j:{re.match(r'mood_([^_@]*)',i['name']).group(1) for i in j['images'] if i.get('name','').startswith('mood_')}
    print('moods',len(m(r[0][0])),len(m(r[1][0])),sorted(m(r[1][0])-m(r[0][0]))[:50])
