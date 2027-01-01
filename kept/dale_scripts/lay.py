import math,sys
def go(x,z,h,seq):
    s=0
    for e in seq:
        a=math.radians(h)
        if e[0]=='s': x+=math.sin(a)*e[1]; z-=math.cos(a)*e[1]; s+=e[1]
        else:
            k=1 if e[0]=='r' else -1; b=math.radians(h+k*e[2]); R=e[1]
            x+=k*R*(math.cos(a)-math.cos(b)); z+=-k*R*(math.sin(b)-math.sin(a)); h+=k*e[2]; s+=R*math.radians(e[2])
        print(e,'->',round(x,1),round(z,1),round(h,1),'s',round(s))
go(-35,-20,0,[('r',62,110),('r',44,100),('r',62,60),('s',8),('l',40,90),('s',20),('s',16),('s',14),('s',60),('r',32,80),('s',62),('l',17,165),('s',64),('r',30,95),('l',45,50),('s',12),('r',45,40),('s',20),('r',32,90)])
