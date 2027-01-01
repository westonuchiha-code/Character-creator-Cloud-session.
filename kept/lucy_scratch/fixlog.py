import re
p='LOG.md';s=open(p).read()
def fix(m):
    a=m.group(1).splitlines();b=m.group(2).splitlines();out={}
    for l in a+b:
        k=l[:60]
        if k not in out or len(l)>len(out[k]): out[k]=l
    return '\n'.join(out.values())+'\n'
s=re.sub(r'<<<<<<< [^\n]*\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n',fix,s,flags=re.S);open(p,'w').write(s)
