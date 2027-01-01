import sys,re,json
sys.argv=[sys.argv[0]]+sys.argv[1:]
src=open('SCRATCH/spec.py').read().split("k=sys.argv[2]")[0].replace("{S}/w/","{S}/w7/")
exec(src)
t=open(S+'/batch7.txt').read(); a=[(m[1],m[3]) for m in re.finditer(r'(?m)^@(\w+)\|([^|]*)\|([^|]*)\|',t)]
fx=('Game effects','Drums','Machines','Atmosphere')
sheet([i for i,k in a if k in fx],S+'/s7a.png',7)
sheet([i for i,k in a if k not in fx],S+'/s7b.png',7)
