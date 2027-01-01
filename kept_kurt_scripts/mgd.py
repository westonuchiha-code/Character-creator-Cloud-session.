import re
R=re.compile(r'<<<<<<< HEAD\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n',re.S)
def rep(s,a,b):
    assert s.count(a)==1,(s.count(a),a); return s.replace(a,b)
def ex(m):
    o,t=m[1],m[2]
    ol={l.split('|')[1].strip():l for l in o.splitlines()}; out=[]
    for l in t.splitlines():
        k=l.split('|')[1].strip()
        if k in('`openings`','`objects`'): l=ol[k]
        if k=='`decks`':
            mine=ol[k]; i=mine.index('; when dressed'); j=mine.rindex(' |')
            l=l[:l.rindex(' |')]+mine[i:j]+' |'
        out.append(l)
    return '\n'.join(out)+'\n'
p='EXPORTS.md'; s=open(p).read(); s,n=R.subn(ex,s); assert n==1
a="round a corner, "
s=rep(s,"| `lamps` | Indoors, only when set: `brightness` (0.1-3) and `reach` (0.3-3), times each lamp's own, and `daylight` (0.1-1), the room's own light","| `lamps` | Indoors (a walled yard too), only when set: `brightness` (0.1-3) and `reach` (0.3-3), times each lamp's own, and `daylight` (0.1-1; not in a yard, whose light is its sky's), the room's own light")
open(p,'w').write(s)
def mn(m):
    o,t=m[1],m[2]
    assert t.startswith("  or none).\n") and o.startswith("  or none). ")
    return o+t[len("  or none).\n"):]
p='MANUAL.md'; s=open(p).read(); s,n=R.subn(mn,s); assert n==1
s=rep(s,"    down and they make pools of light.\n","    down and they make pools of light. (Not in a walled yard: its light\n    is its sky's.)\n")
open(p,'w').write(s)
for p in('CATALOGUE.md','catalogue/rooms.md'):
    s=open(p).read(); s,n=R.subn(lambda m:m[1],s); open(p,'w').write(s)
