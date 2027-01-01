import re,math,sys
src=open('/home/user/Character-creator-Cloud-session./apps/test_track/tool/world_build/race_tracks.dart').read()
def seq(name):
    a=src.index('RaceTrack %s()'%name); b=src.index('RoadLine.lay(',a)+len('RoadLine.lay('); 
    i=src.index('[',b); d=0
    for j in range(i,len(src)):
        if src[j]=='[':d+=1
        if src[j]==']':
            d-=1
            if d==0:break
    t=re.sub(r'//.*','',src[i:j+1]).replace('true','True').replace('false','False')
    tail=src[j:j+300]
    g=lambda k:float(re.search(k+r': (-?[\d.]+)',tail).group(1))
    return eval(t),g(r'\bx'),g(r'\bz'),g('heading'),g(r'\by')
def al(x,z,h,r,ang,s):
    H=math.radians(h)
    if r==0:return x+math.sin(H)*s,z-math.cos(H)*s,h
    sd=1 if ang>0 else -1
    cx=x+math.cos(H)*r*sd;cz=z+math.sin(H)*r*sd;a=s/r*sd;ox=x-cx;oz=z-cz
    return cx+ox*math.cos(a)-oz*math.sin(a),cz+ox*math.sin(a)+oz*math.cos(a),h+math.degrees(a)
def lay(name):
    q,x,z,h,y=seq(name);s=0;pts=[];kn=[(0,y)];marks=[];ps=[]
    st=[x,z,h,0]
    def put(L,r,a):
        if L<.05:return
        n=max(1,int(L/2))
        for k in range(n):
            X,Z,H=al(st[0],st[1],st[2],r,a,L*k/n);pts.append((st[3]+L*k/n,X,Z,H))
        ps.append((st[3],L,r,a))
        st[0],st[1],st[2]=al(st[0],st[1],st[2],r,a,L);st[3]+=L
    def arcto(bx,bz):
        a=math.radians(st[2]);dx=bx-st[0];dz=bz-st[1];tx=math.sin(a);tz=-math.cos(a)
        k=dx*-tz+dz*tx;al_=dx*tx+dz*tz;d2=dx*dx+dz*dz
        if d2<1e-6:return
        if abs(k)<1e-3 or d2/(2*abs(k))>4000: put(math.sqrt(d2),0,0)
        else:
            r=abs(d2/(2*k));A=math.degrees(2*math.atan2(k,al_));put(r*abs(math.radians(A)),r,A)
    for e in q:
        c=e[0]
        if c=='s':put(e[1],0,0)
        elif c in'lr' and len(c)==1:put(e[1]*math.radians(e[2]),e[1],e[2]*(1 if c=='r' else -1))
        elif c in('hill','rock'):pass
        elif c=='y':kn.append((st[3],e[1]))
        elif c=='mark':marks.append((st[3],st[0],st[1],e))
        elif c=='p':
            tx,tz,hd=e[1:4];a=math.radians(st[2]);b=math.radians(hd)
            ax,az=math.sin(a),-math.cos(a);bx,bz=math.sin(b),-math.cos(b);vx=tx-st[0];vz=tz-st[1]
            den=2*(1-(ax*bx+az*bz));vt=vx*(ax+bx)+vz*(az+bz);vv=vx*vx+vz*vz
            d=vv/(4*(vx*bx+vz*bz)) if den<1e-9 else (-vt+math.sqrt(vt*vt+den*vv))/den
            mx=(st[0]+d*ax+tx-d*bx)/2;mz=(st[1]+d*az+tz-d*bz)/2
            arcto(mx,mz);arcto(tx,tz);st[0],st[1]=tx,tz;st[2]=hd+round((st[2]-hd)/360)*360
            if len(e)>4:kn.append((st[3],e[4]))
    return pts,kn,marks,ps,st
def hy(kn,s):
    for (a,p),(b,q) in zip(kn,kn[1:]):
        if s<=b: return q if a==b else p+(q-p)*(s-a)/(b-a)
    return kn[-1][1]
from PIL import Image,ImageDraw
def plot(name):
    pts,kn,marks,ps,st=lay(name)
    x0=min(p[1] for p in pts)-20;z0=min(p[2] for p in pts)-20;x1=max(p[1] for p in pts)+20;z1=max(p[2] for p in pts)+20
    k=min(1300/(x1-x0),1000/(z1-z0));im=Image.new('RGB',(int((x1-x0)*k),int((z1-z0)*k)),'white');d=ImageDraw.Draw(im)
    f=lambda x,z:((x-x0)*k,(z-z0)*k)
    w=int((11 if name=='switchback' else 9)*k)
    lim=0
    for a,b in zip(pts,pts[1:]):
        g=(hy(kn,b[0])-hy(kn,a[0]))/(b[0]-a[0]);c=int(min(1,abs(g)/.14)*255)
        d.line([f(a[1],a[2]),f(b[1],b[2])],fill=(c,90,255-c),width=w)
    for s,x,z,e in marks:
        if e[1]=='corner':d.text(f(x,z),'%s %d y%.0f'%(e[2],s,hy(kn,s)),fill='black')
    im.save(name+'.png')
    print(name,'len %.0f end %.1f %.1f %.1f'%(st[3],st[0],st[1],st[2]))
    for (a,p),(b,q) in zip(kn,kn[1:]):
        if b-a>.1 and abs(q-p)/(b-a)>.125: print('  steep %.1f%% at %.0f-%.0f'%((q-p)/(b-a)*100,a,b))
    for s,L,r,a in ps: print('  %5.0f %5.1f r%4.0f a%5.0f'%(s,L,r,a), end='')
    print()
for n in sys.argv[1:]:plot(n)
