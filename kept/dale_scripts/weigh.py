import json,sys,struct,os,zipfile,io
def glb(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; return json.loads(b[20:20+n])
for f in sys.argv[1:]:
    n=os.path.basename(f.rstrip('/')); j=json.load(open(f'{f}/{n}.world.json')); T={}
    ts=j['tileSize']; reach=(0,'')
    for t in j['tiles']:
        g=glb(f"{f}/{t['file']}"); vis=set()
        m=0; mats=set(); tri=0
        st=[(k,True) for k in g['scenes'][g.get('scene',0)]['nodes']]
        while st:
            k,v=st.pop(); q=g['nodes'][k]
            if q.get('extensions',{}).get('KHR_node_visibility',{}).get('visible',True) is False: v=False
            if v and 'mesh' in q:
                for p in g['meshes'][q['mesh']]['primitives']: m+=1; mats.add((p.get('material'),q.get('extras',{}).get('street'))); tri+=g['accessors'][p['indices']]['count']//3
            st+=[(c,v) for c in q.get('children',[])]
        T[(t['column'],t['row'])]=(t['triangles'],tri,m,len(mats),t['bytes'])
        x,_,z=t['at']; b=t['box']; h=ts/2
        for v in (x-h-b['min'][0],b['max'][0]-x-h,z-h-b['min'][2],b['max'][2]-z-h):
            if v>reach[0]: reach=(v,t['id'])
    best=max(((sum(T.get((c+a,r+b),(0,)*5)[0] for a in(-1,0,1) for b in(-1,0,1)),sum(T.get((c+a,r+b),(0,)*5)[1] for a in(-1,0,1) for b in(-1,0,1)),sum(T.get((c+a,r+b),(0,)*5)[2] for a in(-1,0,1) for b in(-1,0,1)),sum(T.get((c+a,r+b),(0,)*5)[3] for a in(-1,0,1) for b in(-1,0,1)),c,r) for c,r in T))
    dr=max(sum(T.get((c+a,r+b),(0,)*5)[3] for a in(-1,0,1) for b in(-1,0,1)) for c,r in T)
    top=max(T.items(),key=lambda k:k[1][0])
    size=sum(os.path.getsize(os.path.join(d,x)) for d,_,fs in os.walk(f) for x in fs)
    print(n,'tiles',len(T),'grid',j['columns'],j['rows'],'| heaviest tile',top,'| 3x3 (tri, shown tri, meshes, materials)',best,'most materials in a 3x3',dr,'| reach %.1f m (%s)'%reach,'| %.0f MB'%(size/1048576))
