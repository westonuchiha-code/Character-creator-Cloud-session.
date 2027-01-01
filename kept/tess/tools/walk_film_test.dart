import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/game/input.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'support/files.dart';
void main(){TestWidgetsFlutterBinding.ensureInitialized(); test('n',() async {
 await GpuRenderer.prepare(); final r=GpuRenderer();
 final s=Session(await WorldView.load(exported))..shape(const Size(960,540),()=>const []);
 final w=s.world; w.story..clockSet=true..momCalled=true..you='Nico'..rival='Dex';
 w.goTo('town','start_0'); w.you..x=-13.0..z=13.6..facing=math.pi/2; w.clock.set(11,0);
 s.advance(1/60,const Asked()); s.view.walking.yaw=-math.pi/2+0.5;
 print('NN walks ${s.view.you.walks} runs ${s.view.you.runs}');
 // Camera: a three-quarter view held by the right stick.
 Asked at(double t){
  double? to; var run=false;
  if(t<1.2){} else if(t<3.2){to=math.pi/2;} else if(t<4.1){to=math.pi/2+1.3;} else if(t<5.0){to=math.pi/2-1.3;} else if(t<8.0){to=math.pi/2+(5.5<t?0.06:0.12);run=true;}
  final side=-math.pi/2+(t<4.6?0.5:1.05);
  final yaw=s.view.walking.yaw, h=s.heading; var off=(side-yaw)%(2*math.pi); if(off>math.pi)off-=2*math.pi;
  final look=(-off*2.0).clamp(-0.8,0.8);
  if(to==null) return Asked(lookX:look);
  final dx=math.sin(to),dz=math.cos(to);
  return Asked(x:dx*math.cos(h)-dz*math.sin(h),z:dx*math.sin(h)+dz*math.cos(h),run:run,lookX:look);}
 Map<String,Vector3> feet(){ final m=<String,Vector3>{}; s.view.you.root.visit(Matrix4.identity(),(n,world){ if(n.name=='footL'||n.name=='footR') m[n.name]=world.getTranslation();}); return m; }
 var was=feet(); var n=0; const steps=4; final slide=<String,List<double>>{};
 for(var i=0;i<60*9.4;i++){ final t=i/60;
  if(i%steps==0){ final img=await r.renderImage(s.view.scene,s.camera,worldOptions,width:960,height:540);
   File('/tmp/scratch/w/${(n++).toString().padLeft(3,'0')}.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List()); }
  s.advance(1/60,at(t)); final now=feet(); 
  final g=w.you.y; final low=now['footL']!.y<now['footR']!.y?'footL':'footR';
  final v=(now[low]!-was[low]!)*60.0; final h=now[low]!.y-g; final sp=math.sqrt(v.x*v.x+v.z*v.z);
  final what=t<1.2?'stand':t<1.5?'start':t<3.2?'walk':t<3.5?'turnL':t<4?'walkL':t<4.3?'turnR':t<5?'walkR':t<5.3?'toRun':t<8?'run':t<8.3?'stop':'stand2';
  (slide[what]??=[]).add(sp);
  if(i%6==0) print('NN ${t.toStringAsFixed(2)} $what sp ${w.you.speed.toStringAsFixed(2)} x ${w.you.x.toStringAsFixed(2)} z ${w.you.z.toStringAsFixed(2)} f ${w.you.facing.toStringAsFixed(2)} low $low h ${h.toStringAsFixed(3)} slides ${sp.toStringAsFixed(2)}');
  was=now;}
 for(final e in slide.entries){ e.value.sort(); print('NN SLIDE ${e.key} middle ${e.value[e.value.length~/2].toStringAsFixed(2)} most ${e.value.last.toStringAsFixed(2)}');}
 print('NN frames $n');
 },timeout:const Timeout.factor(10));}
