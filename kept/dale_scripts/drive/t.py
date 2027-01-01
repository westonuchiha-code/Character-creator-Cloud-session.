import math
def L(H,aim,I,R,inn,out,d,x,y,n):  # light at height H aimed at road point aim ahead
    to=(-x,H-y,-d); D=math.sqrt(sum(a*a for a in to)); r=D/R
    nl=max(0,sum(a*b for a,b in zip(n,to))/D); k=nl/(1+4*r*r)
    w=(0,-H,aim); W=math.hypot(H,aim); c=-(to[1]*w[1]+to[2]*w[2])/D/W
    ci,co=math.cos(math.radians(inn)),math.cos(math.radians(out))
    return I*k*max(0,min(1,(c-co)/(ci-co)))
def show(name,ls,night=.23):
    print(name)
    for lab,x,y,n in [('road',0,0,(0,1,0)),('verge6',6,0,(0,1,0)),('wall',0,1.5,(0,0,-1)),('side wall',7,2,(-1,0,0))]:
        print('  %-9s'%lab,' '.join('%4.1f'%(1+sum(L(*l,d,x,y,n) for l in ls)/night) for d in (2,4,6,8,12,16,20,30,40,50,60,80,100)))
print('             ',' '.join('%4d'%d for d in (2,4,6,8,12,16,20,30,40,50,60,80,100)))
h=.55
show('now high',[(2.35,16,2.8*1.5,55,4.8,26)]*2)
show('A high',[(7,45,.7,140,0,38)]*2+[(3,8,.5,30,0,75)])
show('B high',[(7,60,1.0,160,0,34)]*2+[(3,10,.6,30,0,75)])
show('C high',[(5,60,1.4,160,0,30)]*2+[(3,10,.6,30,0,75)])
show('B low',[(6,28,.6,70,0,40)]*2+[(3,8,.6,30,0,75)])
