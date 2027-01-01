import 'dart:math' as math; import 'dart:typed_data'; import 'package:synth_engine/synth_engine.dart';
void main(List<String> a){ for (final v in ['plain','arp','mono','arp mono','chord','chord arp','chord mono','keep','strum chord']) { if (a.isNotEmpty && RegExp('chord|keep').hasMatch(v)) continue; var bad=0; 
 for (var seed=0;seed<40;seed++){ final s=Synth(), d=math.Random(seed), b=Float32List(step*2), down=<int>{};
  bool h(String x)=>v.contains(x);
  for(var i=0;i<400;i++){ if(i%23==0) s.use(Patch(name:'x',values:{'amp.release':.01,
    if(h('arp')) 'arp.mode': d.nextInt(3)==0?2.0:0.0, if(h('mono')) 'voice.notes': d.nextInt(3)==0?1.0:12.0, if(h('chord')) 'chord.kind': d.nextInt(9).toDouble(), if(h('strum')) 'chord.strum': d.nextInt(2)*.1, if(h('keep')) 'scale.keep': d.nextInt(9).toDouble()}));
   final k=50+d.nextInt(12); if(i%5==0){ if(down.remove(k)) s.noteOff(k); else {down.add(k); s.noteOn(k,.8);} } s.process(b,step); }
  down.forEach(s.noteOff); for(var i=0;i<900;i++) s.process(b,step); if(s.sounding>0) bad++; }
 print('$v: $bad of 40 left something on'); } }
