# stage_hunks.py <file> <regex>...: stages only the file's hunks (0 context) matching a regex.
import subprocess,sys,re
f,*pats=sys.argv[1:]
d=subprocess.run(['git','diff','-U0','--',f],capture_output=True,text=True,check=True).stdout
i=d.index('@@'); head,body=d[:i],d[i:]
hs=re.split(r'(?m)^(?=@@ )',body); hs=[h for h in hs if h]
keep=[h for h in hs if any(re.search(p,h) for p in pats)]
print(f,len(keep),'of',len(hs)); 
if keep: subprocess.run(['git','apply','--cached','--unidiff-zero','-'],input=head+''.join(keep),text=True,check=True)
