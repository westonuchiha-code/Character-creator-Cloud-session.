import 'dart:math' as math; import 'dart:typed_data';
import 'package:synth_engine/synth_engine.dart';
void main(){
 final rec=Audio([Float64List.fromList([for(var i=0;i<96000;i++) .5*math.sin(2*math.pi*9000*i/48000)])],48000);
 for (final (st,scale) in [(0.0,1),(24.0,1),(30.0,1),(36.0,1),(48.0,1)]) {
  final p=Patch.fromText('{"format":"synth-sound/1","name":"x"}').copyWith(change:{'osc1.level':0,'grain.level':.7,'grain.wide':0,'grain.semis':st,'grain.size':.2,'filter.cutoff':20000});
  final a=render(p,recording:rec,notes:[PlayedNote(60,0,3)]); final x=a.channels[0];
  var s=0.0; for(var i=a.rate~/2;i<2*a.rate;i++) s+=x[i]*x[i];
  print('$st rms ${math.sqrt(s/(1.5*a.rate))}');
  var best=<(double,double)>[];
  for(var f=100.0;f<20000;f+=100){ var c=0.0,q=0.0; for(var i=0;i<8820;i++){final w=.5-.5*math.cos(2*math.pi*i/8820); c+=w*x[22050+i]*math.cos(2*math.pi*f*i/a.rate);q+=w*x[22050+i]*math.sin(2*math.pi*f*i/a.rate);} best.add((math.sqrt(c*c+q*q)/2205,f)); }
  best.sort((a,b)=>b.$1.compareTo(a.$1)); print(best.take(4));
 }
}
