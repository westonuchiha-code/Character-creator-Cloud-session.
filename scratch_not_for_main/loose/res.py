import re,subprocess,difflib
A='apps/character_creator/'
def sub(p,f):
    s=open(p).read(); n=s.count('<<<<<<< HEAD\n')
    out=re.sub(r'<<<<<<< HEAD\n(.*?)=======\n(.*?)>>>>>>> 675f37e2\n',lambda m:f(m.group(1),m.group(2)),s,flags=re.S)
    assert '<<<<<<<' not in out and n; open(p,'w').write(out)
sub(A+'lib/src/moves/fists.dart',lambda a,b:"""          crawlHands[id] ??
          walkerHands[id] ??
          phoneHands[id] ??
          everydayById[id]?.shapes)?[side];
""")
p=A+'lib/src/moves/fists.dart'; s=open(p).read()
s=s.replace("import 'moves_everyday.dart' show phoneHands;\n","").replace("show everydayById;","show everydayById, phoneHands;"); open(p,'w').write(s)
def hg(a,b):
    assert a.startswith("    this.lies = false,\n  });")
    b=b.replace("  }) : wrist = null,","    this.lies = false,\n  }) : wrist = null,",1)
    b=b.replace("        fist = 0;","        fist = 0,\n        lies = false;"); return b
sub(A+'lib/src/moves/hand_everyday.dart',hg)
def rj(a,b): return """      extras: {
        'clipSet': {
          // (the held props the clips show, each a .glb of its own)
          ...glbPropSet(job.$2),
          // (which clips to mix on a slope or stairs)
          if (job.$2.any(groundIds.contains)) 'ground': groundClipSet(),
        },
      },
"""
sub(A+'lib/src/realistic/realistic_jobs.dart',rj)
def rm(a,b):
    if 'import' in a: return "import 'moves/moves_everyday.dart'\n    show everydayById, everydayFirstMove, phoneHands;\n"
    return a+b
sub(A+'lib/src/realistic_moves.dart',rm)
sub(A+'lib/src/stage.dart',lambda a,b:a+b)
sub(A+'test/everyday_moves_test.dart',lambda a,b:a+b)
def bg(a,b):
    if 'Map<String' in a: return a
    return "      // (a group with nothing in it is left out)\n      for (final MapEntry(:key, :value) in extras.entries)\n        if (value is! Map || value.isNotEmpty) key: value,\n"
sub('packages/character_kit/lib/src/facet/realistic/body_glb.dart',bg)
sub('LOG.md',lambda a,b:a+b)
sub(A+'CATALOGUE.md',lambda a,b:a)
base=subprocess.run(['git','merge-base','HEAD','675f37e2'],capture_output=True,text=True).stdout.strip()
def show(r): return subprocess.run(['git','show',f'{r}:{A}EXPORTS.md'],capture_output=True,text=True).stdout.split('\n')
B={l.split(' | ')[0]:l for l in show(base) if l.startswith('| `')}
def words(l): return re.findall(r'\s+|[^\s]+',l)
def m3(o,a,b):
    import tempfile,os
    fs=[]
    for l in (a,o,b):
        f=tempfile.NamedTemporaryFile('w',delete=False); f.write('\n'.join(w.replace('\n','') for w in words(l))+'\n'); f.close(); fs.append(f.name)
    r=subprocess.run(['git','merge-file','-p']+fs,capture_output=True,text=True).stdout
    return r
def ex(a,b):
    ka={l.split(' | ')[0]:l for l in a.strip().split('\n')}; kb={l.split(' | ')[0]:l for l in b.strip().split('\n')}
    out=[]
    for k,l in ka.items():
        if k not in kb or kb[k]==l: out.append(l); continue
        r=m3(B[k],l,kb[k])
        if '<<<<<<<' in r:
            i=r.index('<<<<<<<'); print('WORD CONFLICT',k,repr(r[i-80:i+900]))
            r=re.sub(r'<<<<<<<[^\n]*\n(.*?)=======\n(.*?)>>>>>>>[^\n]*\n',lambda m:'@@A{'+m.group(1)+'}B{'+m.group(2)+'}@@',r,flags=re.S)
        out.append(r.rstrip('\n').replace('\n',''))
    assert all(k in ka for k in kb); return '\n'.join(out)+'\n'
sub(A+'EXPORTS.md',ex)
