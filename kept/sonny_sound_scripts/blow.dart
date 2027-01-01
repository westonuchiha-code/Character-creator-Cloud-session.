import 'dart:math' as math;
const R=88200.0;
class D{final b=List<double>.filled(16384,0);int p=0;void put(double x){b[p]=x;p=(p+1)&16383;}
 double at(double w){final n=w.floor();final t=w-n;double g(int k)=>b[(p-n-k)&16383];final a=g(-1),c=g(0),d=g(1),e=g(2);return a*(-t*(t-1)*(t-2)/6)+c*((t+1)*(t-1)*(t-2)/2)+d*(-(t+1)*t*(t-2)/2)+e*((t+1)*t*(t-1)/6);}}
double hz(num k)=>440*math.pow(2,(k-69)/12).toDouble();
List<double> play(String kind,double key,{double force=.5,double place=.2,double bright=.6,double sec=1.2,double noise=0}){
 final f=hz(key),round=R/f,w=2*math.pi/round;final rnd=math.Random(3);
 // loop filter one-pole; corner by bright
 final fc=math.min(math.max(1200*math.pow(8,bright),f*(2+4*bright)),R*.4);final a=math.exp(-2*math.pi*fc/R);
 final dull=math.atan2(a*math.sin(w),1-a*math.cos(w))/w;
 final x=D(),y=D();double lp=0,dc=0,l1=0,l2=0;final out=<double>[];
 final n=(sec*R).round();final lr=.997;final c1=2*lr*math.cos(w),c2=-lr*lr;
 for(var i=0;i<n;i++){final up=math.min(1.0,i/(R*.03));double o=0;final nz=noise*(rnd.nextDouble()*2-1);
  if(kind=='bow'){final v=(.05+.3*force)*up*(1+nz);final br=place*(round-dull),nk=(1-place)*(round-dull);
   lp=(1-a)*x.at(br)+a*lp;final b=-.985*lp,nu=-y.at(nk);final dv=v-(b+nu);final sl=5-4*force;var q=math.pow((dv*sl).abs()+.75,-4).toDouble();q=q.clamp(.01,.98);final nv=dv*q;y.put(b+nv);x.put(nu+nv);o=x.b[(x.p-1)&16383];}
  if(kind=='reed'){final v=(.55+.35*force)*up*(1+nz);final d1=place*(round-dull),d0=(1-place)*(round-dull);
   lp=(1-a)*x.at(d0)+a*lp;final t=-.95*lp;final l=t-y.at(d1);final pd=v-l;y.put(t);final r=(.7+.3*pd).clamp(-1.0,1.0);x.put(v-pd*r-t);o=l*.6;}
  if(kind=='flute'){final v=(.8+.45*force)*up*(1+nz);final L=(round-dull+1.8);
   lp=(1-a)*x.at(L)+a*lp;var t=lp;dc+=(t-dc)*.0008;t-=dc;y.put(v-.5*t);var p=y.at(math.max(2.0,L*(.15+.5*place)));p=(p*(p*p-1)).clamp(-1.0,1.0);x.put(p+.5*t);o=x.b[(x.p-1)&16383]*.5;}
  if(kind=='brass'){final v=(.5+.4*force)*up*(1+nz);final T=round-dull;final d1=place*T,d0=(1-place)*T;final st=round*(.01+.09*force*force)*l1.clamp(-1.0,1.0).toDouble();
   lp=(1-a)*x.at(math.max(2.0,d0+st))+a*lp;final t=-.95*lp;l1=lp;final l=t-y.at(d1);final pd=v-l;y.put(t);final r=(.7+.3*pd).clamp(-1.0,1.0);x.put(v-pd*r-t);o=l*.6;}
  out.add(o);}
 return out;}
(double,double,double,double) look(List<double> o,double f){ // cents, rms, share of energy above 6f, purity
 final i0=(R*.5).round(),n=o.length-i0;double at(double h){var c=0.0,s=0.0;final d=2*math.pi*h/R;for(var i=0;i<n;i+=1){final g=.5-.5*math.cos(2*math.pi*i/n);c+=o[i0+i]*g*math.cos(d*i);s+=o[i0+i]*g*math.sin(d*i);}return 2*math.sqrt(c*c+s*s)/n;}
 var m=0.0,e=0.0;for(var i=i0;i<o.length;i++)m+=o[i];m/=n;for(var i=i0;i<o.length;i++)e+=(o[i]-m)*(o[i]-m);
 // autocorrelation refine around f
 var best=-1e9,bc=0.0;for(var c=-100.0;c<=100;c+=4){final h=f*math.pow(2,c/1200);final v=at(h)+at(2*h)+at(3*h);if(v>best){best=v;bc=c;}}
 final h1=at(f*math.pow(2,bc/1200)),r=math.sqrt(e/n);var hi=0.0,all=0.0;final fb=f*math.pow(2,bc/1200);for(var k=1;k<=16&&k*fb<20000;k++){final v=at(fb*k);all+=v*v;if(k>5)hi+=v*v;}
 return(bc,r,hi/(all+1e-12),all/2/(e/n+1e-12));}
void main(List<String> a){for(final kind in a){for(final (fo,pl,br) in kind=='flute'?[(.5,.6,.3),(.5,.7,.3),(.9,.7,.7),(.2,.8,.5)]:kind=='brass'?[(.1,.35,.8),(.5,.35,.8),(.9,.35,.8),(.9,.2,.8),(.9,.12,.9)]:[(.3,.2,.6),(.1,.3,.6),(1.0,.3,1.0),(.5,.03,.7),(0.0,.5,.3)]){final s=<String>[];for(final k in [36,48,60,72,84]){final f=hz(k);final (c,r,h,p)=look(play(kind,k.toDouble(),force:fo.toDouble(),place:pl,bright:br,sec:.8),f);s.add('$k:${c.toStringAsFixed(0)}c r${r.toStringAsFixed(2)} hi${h.toStringAsFixed(2)} p${p.toStringAsFixed(2)}');}print('$kind f$fo p$pl b$br  ${s.join("  ")}');}}}
