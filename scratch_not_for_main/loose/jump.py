import struct,sys,array,math
def load(d,n):
    out={};b=open(f'{d}/{n}.bin','rb').read();o=0
    for l in open(f'{d}/{n}.idx'):
        i,f,h=l.split();f=int(f)
        row=array.array('f');row.frombytes(b[o:o+f*56]);o+=f*56
        tr=array.array('f');tr.frombytes(b[o:o+f*96]);o+=f*96
        out[i]=(f,h,row,tr)
    return out
def pos(row,i,k,part): # part 0 elbow 3 hand
    a=i*14+k*6+part; return row[a:a+3]
def dist(a,b): return math.dist(a,b)
def handjumps(row,f,size,part=3):
    r=[]
    for k in (0,1):
        st=[0]+[dist(pos(row,i,k,part),pos(row,i-1,k,part)) for i in range(1,f)]
        for i in range(1,f):
            nb=max(st[i-1] if i>1 else 0, st[i+1] if i+1<f else 0)
            if st[i]>0.07*size and nb<st[i]*0.4: r.append((i/30,'LR'[k],round(st[i]*1000),round(nb*1000)))
    return r
