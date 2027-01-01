import json,struct,glob
for f in sorted(glob.glob('/tmp/scratch/apeout/Ape/monsters/*.glb')):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); x=j['extras']
    print('==',f.split('/')[-1],len(b)/1e6,'tris',x['triangles'],'size',x['size'],'joints',len(x['joints']),'loose',len(x['game']['loosePieces']),'mats',[m['name'] for m in j['materials']])
    acc=j['accessors']
    for a in j['animations']:
        d=max(acc[s['input']]['max'][0] for s in a['samplers']); e=a.get('extras',{}); print('  ',a['name'],round(d,3),{k:v for k,v in e.items() if k in('duration','loop','fps','events','rootOffset','rootSpeed','next','hold','group')})
    if 'Wrecker' not in f: print()
    else: print({k:v for k,v in x['game'].items() if k not in('loosePieces','phase2Pieces','parts')})
