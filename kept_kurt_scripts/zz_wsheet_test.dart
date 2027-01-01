import 'dart:io';import 'dart:math' as math;import 'dart:ui' as ui;
import 'package:character_creator/src/graphics_safety.dart';import 'package:character_creator/src/moves/gear_moves.dart';import 'package:character_creator/src/moves/moves.dart';import 'package:character_creator/src/moves/rig.dart';import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';import 'package:engine3d/engine3d.dart';import 'package:engine3d/gpu.dart';import 'package:flutter_test/flutter_test.dart';
import 'equip_fit_common.dart' show equipBases;
const out=String.fromEnvironment('OUT'),mode=String.fromEnvironment('MODE',defaultValue:'wrist');const T=int.fromEnvironment('CELL',defaultValue:200);
// STANCE: SHOTS=type:size:length:t[:move]
const shots=String.fromEnvironment('SHOTS',defaultValue:'axeWand:2.2:1.4:5.4,axeWand:2.2:1.4:9,axeWand:2.2:1.4:12.5');
Quaternion ax(double x,double y,double z,double a)=>Quaternion.axisAngle(Vector3(x,y,z),a);
void main(){TestWidgetsFlutterBinding.ensureInitialized();test('s',()async{await GpuRenderer.prepare();final r=GpuRenderer();final rec=ui.PictureRecorder();final cv=ui.Canvas(rec);
final only=const String.fromEnvironment('B');final bs=[for(final (i,b) in equipBases.indexed)if(only.isEmpty||only.split(',').contains('$i'))b];
final list=mode=='wrist'?6*2:shots.split(',').length*2;
for(final (row,(_,d)) in bs.indexed){final spec=d.toSpec();var col=0;
 Future<void> shoot(FacetCharacter c,Vector3 at,double span,double yaw,double pitch)async{updateSkins(c.root);final cam=Camera(yaw:yaw,pitch:pitch,fov:24,near:0.02);cam.position=at-cam.forward*(span/2/math.tan(12*math.pi/180));final img=await r.renderImage(Scene(sky:0xFF3A3F47,fogNear:50,fogFar:90)..root.add(c.root),cam,GraphicsSafety.stage(FacetLook.ps1),width:T,height:T);cv.drawImage(img,ui.Offset(col*(T+3.0),row*(T+3.0)),ui.Paint());col++;}
 if(mode=='wrist'){
  for(final (shape,wand,pose) in [(HandShape.open,null,ax(0,0,1,0)),(HandShape.open,null,ax(1,0,0,-1.1)),(HandShape.open,null,ax(0,0,1,1.1)),(HandShape.open,null,ax(0,0,1,-1.1)),(HandShape.cup,'twinSlot',ax(1,0,0,0)),(HandShape.cup,'pebble',ax(0,0,1,-0.5))]){
   final c=await instantiateFacet(FacetModel.holding(spec,FacetLook.ps1,leftHand:HandShape.open,rightHand:shape));if(wand!=null)attachWeapon(c,await instantiateWeapon(buildWeaponModel(WeaponDesign(wand))!));
   c.joints['upperArmR']!.rotation=ax(0,0,1,-0.9);c.joints['handR']!.rotation=pose;Vector3? at;c.root.visit(Matrix4.identity(),(n,m){if(n.name=='handR')at=m.getTranslation();});
   for(final yaw in [0.5,2.3])await shoot(c,at!,spec.head.height*0.95,yaw,-0.1);c.dispose();}
 }else{for(final q in [for(final s in shots.split(','))s.split(':')]){final c=await instantiateFacet(FacetModel.holding(spec,FacetLook.ps1,leftHand:HandShape.open,rightHand:HandShape.cup));
   final w=await instantiateWeapon(buildWeaponModel(WeaponDesign(q[0],'','',{},{'body.size':double.parse(q[1]),'body.length':double.parse(q[2])}))!);attachWeapon(c,w);
   final rig=Character('human',c.root,c.joints,c.rest,c.hipsY,liftRef:FacetCharacter.liftRef);final m=gearMove(moveById(q.length>4?q[4]:'gearStance')!,sword:true,loadout:Loadout.vape,bigRight:gearBigness(w.model));final clip=buildClip(m,rig);restPose(rig);clip.apply(double.parse(q[3]));
   Vector3? at;c.root.visit(Matrix4.identity(),(n,m){if(n.name=='chest')at=m.getTranslation();});final hh=spec.head.height;
   for(final yaw in [0.0,math.pi/2])await shoot(c,at!,math.max(hh*4.4,1.3*spec.shoulderY),yaw,-0.05);c.dispose();}}
}
final img=await rec.endRecording().toImage(list*(T+3),bs.length*(T+3));File(out).writeAsBytesSync((await img.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());},timeout:const Timeout(Duration(minutes:30)));}
