import json,struct,sys,collections,re
R=[]
for f in sys.argv[1:3]:
    b=open(f,'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);A=j['accessors'];nm=[x.get('name','') for x in j['nodes']];d={};use=collections.Counter()
    for a in j['animations']:
        for s in a['samplers']: use[s['output']]+=1
        e=[]
        for c in a['channels']:
            s=a['samplers'][c['sampler']];e.append((nm[c['target']['node']],c['target']['path'],A[s['output']]['count']))
        d[a['name']]=(e,max(A[s['input']]['max'][0] for s in a['samplers']))
    R.append(d);print(j['extras'].get('look'),'outputs used more than once',sum(v>1 for v in use.values()),'saved uses',sum(v-1 for v in use.values()),j['images'][30].get('name'),j['extras'].get('textureSize'))
    pic={i['name']:j['bufferViews'][i['bufferView']]['byteLength'] for i in j['images'] if 'name' in i}
    import struct as T
    v=j['bufferViews'][[i for i in j['images'] if i.get('name')=='mood_rage'][0]['bufferView']];o=28+n+v['byteOffset'];print('mood_rage',pic['mood_rage'],T.unpack('>II',b[o+16:o+24]),'colourtype',b[o+25])
a,b=R;common=set(a)&set(b);fam=lambda n:'cloth' if n.startswith('cloth') else 'bend' if n.startswith('bend') else 'finger' if re.search('finger|thumb|index',n,re.I) else 'joint'
for nmx,r in(('before',a),('now',b)):
    c=collections.Counter();ch=collections.Counter();one=0
    for k in common:
        for n,p,q in r[k][0]: c[(fam(n),p)]+=q; ch[(fam(n),p)]+=1; one+=q==1
    print(nmx,len(common),'common clips keys',c.most_common(6),'channels',ch.most_common(6),'single-key',one)
g=sorted(((sum(q for _,_,q in b[k][0])-sum(q for _,_,q in a[k][0])),k,round(a[k][1],2),round(b[k][1],2)) for k in common)[::-1];print(g[:15],g[-5:])
