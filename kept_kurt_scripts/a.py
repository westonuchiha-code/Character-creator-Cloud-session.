import re,subprocess,sys
F='print backPrint allOver treatment sleevePrint backName number outer'.split()
for f in subprocess.check_output(['git','ls-files','*.dart'],text=True).split('\n'):
    if not f: continue
    s=open(f,errors='ignore').read()
    for m in re.finditer(r'\bcopyWith\(',s):
        i=m.end();d=1;j=i;args=[];a=i
        q=None
        while d and j<len(s):
            c=s[j]
            if q:
                if c=='\\': j+=1
                elif c==q:q=None
            elif c in '\'"':q=c
            elif c in '([{':d+=1
            elif c in ')]}':
                d-=1
                if d==0: args.append(s[a:j])
            elif c==',' and d==1: args.append(s[a:j]);a=j+1
            j+=1
        for x in args:
            x=re.sub(r'//.*','',x).strip()
            k=re.match(r'(\w+):\s*(.*)',x,re.S)
            if k and k[1] in F and not re.fullmatch(r"'[^'$]*'",k[2]):
                print(f"{f}:{s.count(chr(10),0,m.start())+1}: {' '.join(x.split())[:170]}")
