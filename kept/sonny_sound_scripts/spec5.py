import sys,re,json
sys.argv=[sys.argv[0]]+sys.argv[1:]
src=open('SCRATCH/spec.py').read().split("k=sys.argv[2]")[0].replace("{S}/w/","{S}/w5/")
exec(src)
t=open(S+'/batch5.txt').read(); a=[(m[1],m[3]) for m in re.finditer(r'(?m)^@(\w+)\|([^|]*)\|([^|]*)\|',t)]
sheet([i for i,k in a if k=='Game effects'],S+'/s5a.png',6)
sheet([i for i,k in a if k in('Drums','Machines','Atmosphere')],S+'/s5b.png',6)
