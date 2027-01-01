# how the old sounds changed: loudness in the band one hears, and which differ
import os,array,math,wave,glob
S='SCRATCH/'; n=0; worst=[]
for f in sorted(os.listdir(S+'gA')):
    a=open(S+'gA/'+f,'rb').read(); b=open(S+'gB/'+f,'rb').read()
    if a==b: continue
    n+=1
    A,B=[array.array('h',x[44:len(x)&~1]) for x in (a,b)]; ln=min(len(A),len(B))
    A=A[:ln:2];B=B[:ln:2]
    k=1-math.exp(-2*math.pi*25/44100); 
    def hp(x):
        o=0;s=0
        for v in x[:176400]: o+=(v-o)*k; s+=(v-o)**2
        return 10*math.log10(s/len(x)+1e-9)
    worst.append((abs(hp(A)-hp(B)),f,round(hp(B)-hp(A),2)))
worst.sort(reverse=True); print(n,'differ; largest loudness change over 25 Hz (dB):',[(f,d) for _,f,d in worst[:6]])
