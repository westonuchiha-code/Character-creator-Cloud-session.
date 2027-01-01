import 'dart:typed_data';
import 'package:synth_engine/synth_engine.dart';
void main(){ double t(Map<String,double> v){ final s=Synth()..use(Patch(name:'x',values:v)); for(final n in [48,52,55]) s.noteOn(n,.8); final l=Float32List(256*2); for(var i=0;i<400;i++) s.process(l,256); final w=Stopwatch()..start(); for(var i=0;i<1700;i++) s.process(l,256); return w.elapsedMicroseconds/1e6/(1700*256/44100)*100; }
 t({}); final b=t({}); print('plain ${b.toStringAsFixed(1)}% of a core');
 for(final e in ['crush.mix','vowel.mix','shift.mix','flanger.mix','rotor.mix','chop.depth','squeeze.much']) print('$e +${(t({e:.7})-b).toStringAsFixed(1)}');
 final r=t({'room.mix':.4}); print('room +${(r-b).toStringAsFixed(1)} shimmer +${(t({'room.mix':.4,'room.shimmer':.6})-r).toStringAsFixed(1)}'); }
