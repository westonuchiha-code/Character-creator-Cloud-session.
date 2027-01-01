import json,sys
for p in sys.argv[1:]:
  w=json.load(open(p)); g={(t['column'],t['row']):t['triangles'] for t in w['tiles']}
  best=max(((sum(g.get((c+i,r+j),0) for i in (-1,0,1) for j in (-1,0,1)),c,r) for c,r in g))
  print(p,'tiles',len(g),'all',sum(g.values()),'heaviest 3x3',best,'one',max(g.values()))
