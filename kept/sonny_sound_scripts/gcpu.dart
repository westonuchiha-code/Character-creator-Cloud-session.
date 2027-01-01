import 'dart:math' as math; import 'dart:typed_data';
import 'package:synth_engine/synth_engine.dart';
void main(){
 final d=math.Random(2); final rec=Audio([for(var c=0;c<2;c++) Float64List.fromList([for(var i=0;i<96000;i++) d.nextDouble()-.5])],48000);
 for(final many in [0.0,5.0,12.0,24.0]) for (final keys in [1,8]) { final p=Patch(name:'x').copyWith(change:{'osc1.level':0,'grain.level':many==0?0:.7,if(many>0)'grain.many':many,'grain.size':.2});
  final s=Synth()..use(p,recording:Recording.prepare(rec,p)); for(var k=0;k<keys;k++) s.noteOn(50+3*k,.8);
  final b=Float32List(step*2); final n=44100*3~/step; for(var i=0;i<n~/3;i++) s.process(b,step); final w=Stopwatch()..start(); for(var i=0;i<n;i++) s.process(b,step); print('$many grains, $keys keys: ${(w.elapsedMilliseconds/30).toStringAsFixed(1)} %'); } }
