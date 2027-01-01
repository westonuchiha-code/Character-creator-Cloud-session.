import wave,glob,os,numpy as np
S='SCRATCH'
r=lambda f:np.frombuffer(wave.open(f).readframes(1<<30),'<i2').astype(float)
bad=[]
for a in sorted(glob.glob(S+'/gA/*.wav')):
    x=r(a);y=r(a.replace('gA','gC'))
    if len(x)!=len(y): bad.append((os.path.basename(a),'len',len(x)/88200,len(y)/88200)); continue
    d=((x-y)**2).mean(); 
    if d: bad.append((os.path.basename(a),round(10*np.log10(d/(x**2).mean()),1)))
print(len(bad),bad)
