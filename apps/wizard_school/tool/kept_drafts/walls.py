import json,struct,sys,re
def m(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n])
    return {x['name'] for x in g['nodes'] if '_building_' in x.get('name','')}
S='/tmp/claude-0/s/295714559589/scratchpad/'
a,b,c=m(S+'street_loud.glb'),m('assets/exports/street.glb'),m(S+'street_soft.glb')
print('old',len(a),'now',len(b),'| wall/part colours in old not now:',sorted(a-b),'| in now not old:',sorted(b-a),'| soft differed by',len(a-c))
