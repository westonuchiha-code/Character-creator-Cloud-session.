import 'dart:typed_data'; import 'package:synth_engine/synth_engine.dart';
void main(){ for (final (a,b) in [(0.0,2.0),(2.0,0.0)]) { final s=Synth(); final b0=Float32List(step*2); Patch p(double m)=>Patch(name:'x',values:{'arp.mode':m,'amp.release':.01}); s.use(p(a)); s.noteOn(60,.8); for(var i=0;i<400;i++) s.process(b0,step);
 s.use(p(b)); s.noteOn(64,.8); s.process(b0,step); s.noteOff(60); s.noteOff(64); for(var i=0;i<4000;i++) s.process(b0,step); print('$a to $b: ${s.sounding} left on'); } }
