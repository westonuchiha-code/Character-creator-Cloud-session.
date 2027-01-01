import 'dart:math' as math;
const R=88200.0;
class D{final b=List<double>.filled(16384,0);int p=0;void put(double x){b[p]=x;p=(p+1)&16383;}
 double at(double w){final n=w.floor();final t=w-n;double g(int k)=>b[(p-n-k)&16383];return g(-1)*(-t*(t-1)*(t-2)/6)+g(0)*((t+1)*(t-1)*(t-2)/2)+g(1)*(-(t+1)*t*(t-2)/2)+g(2)*((t+1)*t*(t-1)/6);}}
// own share and level
(double,double) go(double key,double v0,double place,double corner,double gain,double off,double slope){final f=440*math.pow(2,(key-69)/12).toDouble(),round=R/f,w=2*math.pi/round;
 final a=math.exp(-2*math.pi*math.min(corner,R*.4)/R);final dull=math.atan2(a*math.sin(w),1-a*math.cos(w))/w;final T=round-dull;final x=D(),y=D();double lp=0,m=0;
 final n=(R*.6).round(),h=(R*.35).round();final c=List<double>.filled(20,0),s=List<double>.filled(20,0);double e=0;
 for(var i=0;i<n;i++){final u=math.min(1.0,i/(R*.05));final v=v0*u*u*(3-2*u);lp=(1-a)*x.at(math.max(2.0,(1-place)*T))+a*lp;final t=-gain*lp;final l=t-y.at(math.max(2.0,place*T));final pd=v-l;y.put(t);x.put(v-pd*(off+slope*pd).clamp(-1.0,1.0)-t);m+=(l-m)*.0008;final o=l-m;
  if(i>=h){e+=o*o;final g=.5-.5*math.cos(2*math.pi*(i-h)/(n-h));for(var k=1;k<=12&&k*f<20000;k++){c[k]+=o*g*math.cos(k*w*i);s[k]+=o*g*math.sin(k*w*i);}}}
 var own=0.0;for(var k=1;k<=12;k++)own+=(c[k]*c[k]+s[k]*s[k]);final N=n-h;final r2=e/N;return(r2<1e-9?0:own*4/N/N*2/ (r2+1e-12)/ .667/1.5,math.sqrt(r2));}
void main(){final keys=[31.0,43.0,55.0,67.0,73.0,79.0,85.0,91.0];
 final rows=<(int,String)>[];
 for(final (off,slope) in [(.7,.3),(.7,.4),(.6,.4),(.8,.3)])for(final gain in [.95,.9])for(final (c1,c2) in [(4.0,4000.0),(3.0,4000.0),(2.0,3000.0),(6.0,4000.0)]){var ok=0,all=0;final bad=<String>[];
  for(final v in [.62,.72,.82,.92])for(final pl in [.15,.22,.3,.42])for(final k in keys){all++;final f=440*math.pow(2,(k-69)/12);final (o,r)=go(k,v,pl,math.max(f*c1,c2),gain,off,slope);if(o>.5&&r>.03)ok++;else bad.add('$k/$v/$pl');}
  rows.add((ok,'off $off slope $slope gain $gain corner max(${c1}f,$c2): $ok/$all  ${bad.take(6).join(" ")}'));}
 rows.sort((a,b)=>b.$1-a.$1);for(final r in rows.take(12))print(r.$2);}
