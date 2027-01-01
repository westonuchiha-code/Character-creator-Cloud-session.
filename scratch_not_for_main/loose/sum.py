import re,sys
name='';out={}
for l in open('/tmp/claude-0/s/657987531631/scratchpad/t_planted.log'):
    m=re.search(r'\+\d+ -\d+: (.*) \[E\]',l) or re.search(r'not a failure\) (.*):',l)
    if m: name=m[1]
    m=re.search(r"'(\w+)[: ](.*?)( off the floor)? at ([\d.]+) s'",l) 
    if m: out.setdefault((name,m[1]),[]).append(m[2]+'@'+m[4])
for k,v in out.items(): print(k,len(v),v[0],v[len(v)//2],v[-1])
