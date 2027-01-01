import re
class F:
    "edits a file, a move's section at a time; writes only when all went in"
    def __init__(f,p): f.p=p; f.s=open(p).read()
    def span(f,sec):
        if not sec: return 0,len(f.s)
        i=re.search(r"plantedMove\(\s*'%s'"%sec,f.s).start(); j=f.s.find("plantedMove(",i+15)
        return i,(len(f.s) if j<0 else j)
    def one(f,pat,rep,sec=None,count=1,after=None):
        i,j=f.span(sec)
        if after: i=f.s.index(after,i)
        t,n=re.subn(pat,rep,f.s[i:j],flags=re.S); assert count is None or n==count,(sec,pat,n); f.s=f.s[:i]+t+f.s[j:]
    def save(f): open(f.p,'w').write(f.s)
