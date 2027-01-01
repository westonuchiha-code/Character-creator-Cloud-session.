import 'dart:io';
import 'dart:ui' as ui;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('i',() async {
  final rec=ui.PictureRecorder(); final c=ui.Canvas(rec);
  final scene=Scene(sky:0xFF5A8A4A,ambient:0xFFFFFFFF,sunDirection:Vector3(-.3,-1,-.5),sunColor:0xFFFFFFFF,fogNear:200,fogFar:300);
  final l=ItemKit.presetsOf('coin');
  for(final (i,d) in l.indexed){
    print('$i ${d.name}');
    final it=await buildItemNode(ItemKit.repair(d));
    for (final (row,yaw) in [(0,0.45),(1,3.6)]) {
      final n=Node(position:Vector3((i%5-2)*.5,(i < 5 ? 0.6 : -0.4)-row*.42,0),rotation:Quaternion.axisAngle(Vector3(0,1,0),yaw));
      n.scale=Vector3.all(d.name.contains('POG')||d.name.contains('Slam')?8.0:12.0);
      final j=row==0?it:await buildItemNode(ItemKit.repair(d));
      n.add(j.root); scene.root.add(n);
    }
  }
  final cam=Camera(position:Vector3(0,.1,3),fov:45,near:.05);
  Renderer().paint(c,const ui.Size(1200,1000),scene,cam,const RenderOptions(lowRes:500));
  final im=await rec.endRecording().toImage(1200,1000);
  File('../pv/coins.png').writeAsBytesSync((await im.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());
});}
