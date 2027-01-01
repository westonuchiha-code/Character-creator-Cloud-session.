import sys,wave,array,math
for f in sys.argv[1:]:
    w=wave.open(f);r=w.getframerate();c=w.getnchannels();a=array.array('h',w.readframes(w.getnframes()))
    x=[a[i]/32768 for i in range(0,len(a),c)];k=int(r*.3)
    out=[]
    for i in range(0,len(x)-k,k):
        s=x[i:i+k]; e=math.sqrt(sum(v*v for v in s)/k)+1e-9; d=math.sqrt(sum((s[j]-s[j-1])**2 for j in range(1,k))/k)
        out.append(f"{20*math.log10(e):.0f}/{d/e*r/6.283:.0f}")
    print(f.split('/')[-1],*out)
