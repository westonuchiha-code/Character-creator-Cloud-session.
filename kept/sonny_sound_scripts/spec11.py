import sys,re,json
sys.argv=[sys.argv[0]]+sys.argv[1:]
src=open('SCRATCH/spec.py').read().split("k=sys.argv[2]")[0].replace("{S}/w/","{S}/w9/")
exec(src)
t=''; a=[(l.split('|')[0][1:],l.split('|')[2]) for l in open(S+'/rows11.txt') if '|' in l]
fx=('Game effects','Drums','Machines','Atmosphere')
sheet([i for i,k in a if k in fx],S+'/s11a.png',7)
sheet([i for i,k in a if k not in fx],S+'/s11b.png',7)
