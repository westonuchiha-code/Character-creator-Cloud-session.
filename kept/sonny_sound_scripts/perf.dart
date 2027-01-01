import 'dart:io'; import 'dart:typed_data'; import 'package:synth_engine/synth_engine.dart';
void main(){ for (final n in ['warm_pad','bass_and_lead','cave_to_sky']) { final p=Patch.fromText(File('sounds/$n.synth.json').readAsStringSync());
 final s=Synth(rate:48000)..use(p); for(final k in [48,52,55,60,64,67]) s.noteOn(k,.8); final b=Float32List(384); var w=Stopwatch(); for(var i=0;i<2500;i++){ if(i==500) w.start(); s.process(b,192);} print('$n ${(w.elapsedMicroseconds/1e6/8*100).toStringAsFixed(1)}% of real time'); } }
