import json,struct,sys
def nodes(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n]); d={}
    for x in g['nodes']:
        if 'school' in x.get('name',''): continue
        d.setdefault(x.get('name',''),[]).append((x.get('translation'),x.get('rotation'),x.get('scale')))
    return d
a,b=nodes(sys.argv[1]),nodes(sys.argv[2])
print('gone',[k for k in a if k not in b][:10],'new',[k for k in b if k not in a][:10],'moved',[k for k in a if k in b and a[k]!=b[k]][:10],'same',sum(a[k]==b.get(k) for k in a))
