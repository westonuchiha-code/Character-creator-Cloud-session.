import 'dart:math' as math; import 'moves.dart'; import 'moves_gait.dart'; import 'moves_turning.dart'; import 'turns.dart';
typedef V=(double,double,double);
Turn m(Turn a,Turn b)=>(a.$1*b.$1-a.$2*b.$2-a.$3*b.$3-a.$4*b.$4,a.$1*b.$2+a.$2*b.$1+a.$3*b.$4-a.$4*b.$3,a.$1*b.$3-a.$2*b.$4+a.$3*b.$1+a.$4*b.$2,a.$1*b.$4+a.$2*b.$3-a.$3*b.$2+a.$4*b.$1);
V r(Turn q,V v){final x=m(m(q,(0,v.$1,v.$2,v.$3)),(q.$1,-q.$2,-q.$3,-q.$4));return(x.$2,x.$3,x.$4);}
V a(V x,V y)=>(x.$1+y.$1,x.$2+y.$2,x.$3+y.$3);
const size=.865/.95;
(V,V) foot(Pose p,String s){final sd=s=='L'?1.0:-1.0; final h=turnOfAngles(p['hips']!); final sl=p['slide']??(0.0,0.0,0.0);
 var at=(sl.$1*size,.865+p['lift']!.$1*size,sl.$2*size); at=a(at,r(h,(sd*.076,-.04,0)));
 final u=m(h,turnOfAngles(p['upperLeg$s']!)); at=a(at,r(u,(0,-.365,0))); final l=m(u,turnOfAngles(p['lowerLeg$s']!)); at=a(at,r(l,(0,-.355,0)));
 final f=m(l,turnOfAngles(p['foot$s']!)); return(at,a(at,r(f,(0,-.105,.21))));}
void main(){
 final w=gaitMove('walk','',1,walkGait), ru=gaitMove('run','',.62,runGait);
 for(final (o,g,d) in [(w,walkGait,1.0),(ru,runGait,.62)]){
  final s=gaitAlong('s','',g,GaitPath(from:0,to:1,seconds:(p)=>p*d,along:(p)=>p*g.speed,heading:(_)=>0,onSpot:true)); var e=0.0,wh='';
  for(var i=0;i<o.keys.length;i++) for(final j in o.keys[i].$2.keys){final x=o.keys[i].$2[j]!,y=s.keys[i].$2[j]!; for(final v in [x.$1-y.$1,x.$2-y.$2,x.$3-y.$3]) if(v.abs()>e){e=v.abs();wh='$j $i';}}
  print('${o.id} straight differs $e at $wh');}
 for(final mv in [w,ru,...turningMoves]){ final rate=turningRates[mv.id]??0, g=mv.id.startsWith('run')?runGait:walkGait;
  var slip=0.0,low=9.0,step=0.0,maxOut=0.0,maxFoot=0.0; 
  for(final s in ['L','R']){V? was; double last=0;
   for(final (t,p) in mv.keys){final (an,b)=foot(p,s); 
    // to world
    final y=rate*t*math.pi/180, v=g.speed/(mv.id.startsWith('run')? 0.62 : 1.0); final R=rate==0?0.0:v/(rate*math.pi/180);
    final root=mv.id=='walk'||mv.id=='run'?(0.0,v*t):rate==0?(0.0,0.0):(R*(1-math.cos(y)),R*math.sin(y)); final q=turnOfAngles((0,rate*t,0)); final bw=a(r(q,b),(root.$1,0,root.$2));
    low=math.min(low,b.$2); if(b.$2<.012&&was!=null){ slip=math.max(slip,math.sqrt(math.pow(bw.$1-was.$1,2)+math.pow(bw.$3-was.$3,2))/(t-last)); }
    was=b.$2<.012?bw:null; last=t; maxOut=math.max(maxOut,p['upperLeg$s']!.$2.abs()); maxFoot=math.max(maxFoot,math.max(p['foot$s']!.$2.abs(),p['foot$s']!.$3.abs()));}
  }
  for(var i=1;i<mv.keys.length;i++) for(final j in mv.keys[i].$2.keys.where((j)=>j!='lift'&&j!='slide')){ final x=turnOfAngles(mv.keys[i].$2[j]!),y=turnOfAngles(mv.keys[i-1].$2[j]!); final d=2*math.acos((x.$1*y.$1+x.$2*y.$2+x.$3*y.$3+x.$4*y.$4).abs().clamp(0,1))*57.3/(mv.keys[i].$1-mv.keys[i-1].$1); step=math.max(step,d);}
  final f=mv.keys.first.$2,l=mv.keys.last.$2; 
  print('${mv.id} ${mv.duration.toStringAsFixed(2)}s slip ${slip.toStringAsFixed(3)}m/s low ${low.toStringAsFixed(3)} fastest ${step.round()}d/s thighTwist ${maxOut.round()} footTwist ${maxFoot.round()} end slide ${l['slide']} hips ${l['hips']}');
  if(mv.id.startsWith('walkAbout')){final o=w.keys[mv.id.endsWith('Left')?0:24].$2, z=w.keys[mv.id.endsWith('Left')?24:0].$2; for(final (n,x,y) in [('start',f,o),('end',l,z)]){var e=0.0,wh='';for(final j in y.keys.where((j)=>j!='hips'&&j!='lift')){final q=turnOfAngles(x[j]!),k=turnOfAngles(y[j]!);final d=2*math.acos((q.$1*k.$1+q.$2*k.$2+q.$3*k.$3+q.$4*k.$4).abs().clamp(0,1))*57.3;if(d>e){e=d;wh=j;}}print('   $n off the walk by ${e.toStringAsFixed(1)} deg at $wh lift ${x['lift']!.$1-y['lift']!.$1}');}}
 }
}
