import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:character_kit/facet.dart';
import 'package:character_kit/weapon_check.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
void main(){ TestWidgetsFlutterBinding.ensureInitialized(); test('x',(){
 final c = WeaponChecker(); final r = Renderer()..keepOrder = true; const n=240;
 for (final spec in Platform.environment['CASES']!.split(',')) {
  final [t,f,fe] = spec.split('/');
  final d = WeaponDesign(t).withPart(weaponPart(WeaponSlot.brushFace,f)!).withPart(weaponPart(WeaponSlot.ferrule,fe)!);
  final m = buildWeaponModel(d)!; final p = m.mesh.positions, idx = m.mesh.indices, so = m.mesh.sortOffsets!;
  final nc = m.clear.fold(0, (a, q) => a + q.$2);
  final sum = <String,int>{};
  for (final e in fitSequences(WeaponKind.brush).entries) for (final (i,v) in e.value.indexed) {
   final (scene, cam, node) = c.sceneFor(m, v);
   final rec = ui.PictureRecorder(); r.draw(ui.Canvas(rec), 240, 240, scene, cam, const RenderOptions().copyWith(fog: false)); rec.endRecording().dispose();
   final sh = List.filled(n*n,-1), tr = List.filled(n*n,-1); final sz = List.filled(n*n,0.0), tz = List.filled(n*n,-1e9);
   for (final q in r.lastOrder) { if (!identical(q.node,node) || q.triangle >= m.triangleCount-nc) continue;
    final a=q.xy, z=q.z; final ar=(a[2]-a[0])*(a[5]-a[1])-(a[4]-a[0])*(a[3]-a[1]); if (ar.abs()<1e-9) continue;
    for (var y=math.max(0,[a[1],a[3],a[5]].reduce(math.min).floor()); y<=math.min(n-1,[a[1],a[3],a[5]].reduce(math.max).ceil()); y++) for (var x=math.max(0,[a[0],a[2],a[4]].reduce(math.min).floor()); x<=math.min(n-1,[a[0],a[2],a[4]].reduce(math.max).ceil()); x++) {
     final px=x+.5, py=y+.5; final w0=((a[2]-px)*(a[5]-py)-(a[4]-px)*(a[3]-py))/ar, w1=((a[4]-px)*(a[1]-py)-(a[0]-px)*(a[5]-py))/ar, w2=1-w0-w1;
     if (w0< -1e-9||w1< -1e-9||w2< -1e-9) continue; final zz=1/(w0/z[0]+w1/z[1]+w2/z[2]); final k=y*n+x; sh[k]=q.triangle; sz[k]=zz; if (zz>tz[k]) {tz[k]=zz; tr[k]=q.triangle;} } }
   String nm(int q) { final a=m.trianglePieces[q]; Vector3 at(int k)=>Vector3(p[idx[q*3+k]*3],p[idx[q*3+k]*3+1],p[idx[q*3+k]*3+2]); final A=at(0),B=at(1),C=at(2); final mid=(A+B+C)..scale(1000/3); final nn=(B-A).cross(C-A)..normalize(); final vd=node.rotation.rotated(nn).dot(-cam.forward);
    return '${m.pieces[a]}#$a t$q mid(${mid.x.toStringAsFixed(1)},${mid.y.toStringAsFixed(1)},${mid.z.toStringAsFixed(1)}) n(${nn.x.toStringAsFixed(1)},${nn.y.toStringAsFixed(1)},${nn.z.toStringAsFixed(1)}) facing${vd.toStringAsFixed(2)}'; }
   final cnt=<(int,int),List<double>>{};
   for (var k=0;k<n*n;k++) { if (tr[k]<0) continue; final a=m.trianglePieces[tr[k]], b=m.trianglePieces[sh[k]]; if (a!=b && sz[k]<tz[k]-.0015) { final l=cnt[(tr[k],sh[k])]??=[0,0]; l[0]++; l[1]=math.max(l[1],tz[k]-sz[k]); } }
   for (final q in cnt.entries) { final key='${m.pieces[m.trianglePieces[q.key.$1]]} | ${m.pieces[m.trianglePieces[q.key.$2]]}'; if (!key.contains('brushFace')) continue; sum[key]=(sum[key]??0)+q.value[0].round();
    if (q.value[0]>=(int.parse(Platform.environment['MIN']??'2'))) print('F $spec ${e.key} $i ${q.value[0].round()}px ${(q.value[1]*1000).toStringAsFixed(1)}mm TRUE ${nm(q.key.$1)} SHOWN ${nm(q.key.$2)}'); }
  }
  print('F SUM $spec $sum');
 }
});}
