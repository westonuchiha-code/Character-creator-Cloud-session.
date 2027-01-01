import re,sys
def loose(old):
    o=re.sub(r"\s+","",old)
    return r"\s*,?\s*".join(re.escape(c) for c in o)
def patch(path, edits):
    s=open(path).read()
    for name, old, new in edits:
        i=s.index(name) if name else 0
        m=re.compile(loose(old)).search(s,i)
        if not m: print("NOT FOUND:",name,old[:50]); continue
        s=s[:m.start()]+new+s[m.end():]
    open(path,'w').write(s)
