import json,sys
def tw(f,**k):
  p='sounds/%s.synth.json'%f; t=open(p).read(); j=json.loads(t)
  for id,v in k.items():
    a,b=id.split('__'); j.setdefault(a,{})[b]=v
  out='{\n'+',\n'.join('  %s: %s'%(json.dumps(k),json.dumps(v) if k!='play' else '[\n    '+',\n    '.join(json.dumps(n) for n in v)+'\n  ]') for k,v in j.items())+'\n}\n'
  open(p,'w').write(out)
