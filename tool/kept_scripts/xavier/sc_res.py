import re,sys
# res.py file choice... : o ours, t theirs, ot both, to both, or @path text file
p=sys.argv[1]; ch=sys.argv[2:]
s=open(p).read()
pat=re.compile(r'^<<<<<<< [^\n]*\n(.*?)^=======\n(.*?)^>>>>>>> [^\n]*\n',re.S|re.M)
i=-1
def f(m):
    global i; i+=1
    c=ch[i] if len(ch)>1 else ch[0]
    o,t=m.group(1),m.group(2)
    if c[0]=='@': return open(c[1:]).read()
    return {'o':o,'t':t,'ot':o+t,'to':t+o}[c]
s=pat.sub(f,s)
if len(ch)>1 and len(ch)!=i+1: sys.exit(f'{i+1} hunks, {len(ch)} choices')
open(p,'w').write(s); print(p,i+1)
