import sys,subprocess,os
out,w,h,cols=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4]); f=sys.argv[5:]
a=[]
for x in f: a+=['-i',x]
n=len(f); fl=''.join(f'[{i}]scale={w}:{h}[a{i}];' for i in range(n))+''.join(f'[a{i}]' for i in range(n))+f'xstack=inputs={n}:fill=black:layout='+'|'.join(f'{i%cols*w}_{i//cols*h}' for i in range(n))
subprocess.run(['ffmpeg','-y','-loglevel','error',*a,'-filter_complex',fl,'-frames:v','1',out],check=True)
