import json,struct,sys
b=open(sys.argv[1],'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n])
print({k:(v if len(json.dumps(v))<300 else '...') for k,v in (j.get('extras') or {}).items()})
for x in j['nodes'][:int(sys.argv[2])]:
    e=x.get('extras') or {}
    print(x.get('name'),x.get('translation'),x.get('extensions',''),json.dumps(e)[:int(sys.argv[3])])
