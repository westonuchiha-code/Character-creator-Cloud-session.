import 'dart:math' as math; import 'package:synth_engine/synth_engine.dart';
double hz(num k)=>440*math.pow(2,(k-69)/12).toDouble();
Audio play(Map<String,double> m,int k,[double l=1.5])=>render(Patch(name:'x',values:{'osc1.level':0,'string.level':1,'string.scratch':0,'string.velocity':0,'amp.sustain':1,'amp.attack':0.001,'filter.cutoff':20000,'voice.drift':0,'echo.mix':0,'room.mix':0,...m}),notes:[PlayedNote(k,0,l)]);
double at(Audio a,double f,double t0,double t1){final x=a.channels[0];final i0=(t0*a.rate).round(),i1=(t1*a.rate).round();var c=0.0,s=0.0;for(var i=i0;i<i1&&i<x.length;i++){final w=2*math.pi*f*i/a.rate,g=math.sin(math.pi*(i-i0)/(i1-i0));c+=x[i]*math.cos(w)*g;s+=x[i]*math.sin(w)*g;}return math.sqrt(c*c+s*s)/(i1-i0);}
double db(num a,num b)=>20*math.log(a/b)/math.ln10;
(double,double) loud(Audio a){final x=a.channels[0];var s=0.0,p=0.0;final n=(a.rate*.4).round();for(var i=0;i<n;i++){s+=x[i]*x[i];p=math.max(p,x[i].abs());}return(db(math.sqrt(s/n),1),db(p,1));}
void main(){
 for(final lv in [1.0,.1]) for(final r in [.6,2.0]){final a=play({'string.ring':r,'string.level':lv},60,2);print('level $lv ring $r fell ${db(at(a,hz(60),.1,.3),at(a,hz(60),.4,.6)).toStringAsFixed(2)} want ${18/r}');}
 for(final h in [0.0,.1,.5,1.0]) print('hard $h: '+[for(final k in [28,48,60,72,90]) (){final (r,p)=loud(play({'string.hard':h,'string.ring':8,'string.level':.1},k));return '$k ${r.toStringAsFixed(1)}/${p.toStringAsFixed(1)}';}()].join('  '));
 for(final st in [.2,.35,.6,1.0]) print('stiff $st: '+[for(final n in [1,5]) (){final a=play({'string.stiff':st,'string.bright':1,'string.hard':1,'string.ring':10,'string.level':.1},48);var b=0.0,c0=0;for(var c=-30;c<150;c+=2){final v=at(a,hz(48)*n*math.pow(2,c/1200),.1,.8);if(v>b){b=v;c0=c;}}return 'n$n ${c0}c';}()].join(' '));
 for(final air in [.3,.8]) for(final k in [40,60,80]){final a=play({'string.air':air,'string.ring':.8,'string.level':.1},k,4);final x=a.channels[0];var s=0.0;for(var i=88200;i<150000;i++)s+=x[i]*x[i];print('air $air key $k later ${db(math.sqrt(s/61800),1).toStringAsFixed(1)} start ${loud(a).$1.toStringAsFixed(1)}');}
}
