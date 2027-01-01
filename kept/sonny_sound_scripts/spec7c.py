import sys,re,json
sys.argv=[sys.argv[0]]+sys.argv[1:]
src=open('SCRATCH/spec.py').read().split("k=sys.argv[2]")[0].replace("{S}/w/","{S}/w7/")
exec(src)
t=open(S+'/batch7.txt').read(); a=[(m[1],m[3]) for m in re.finditer(r'(?m)^@(\w+)\|([^|]*)\|([^|]*)\|',t)]
fx=('Game effects','Drums','Machines','Atmosphere')
sheet(['heartbeat','crossing_bells','timer_runs','footsteps_run','wrong_way','call_and_answer','sonar','tower_answer'],S+'/s7c.png',4)
