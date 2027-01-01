import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const w = 1100, h = 760;
const out = String.fromEnvironment('OUT');

RoomPart shaded(RoomPart p, RoomDesign d, Matrix4 at) {
  final o = at * Matrix4.compose(p.position, p.rotation, Vector3.all(1)) as Matrix4;
  final kids = [for (final c in p.children) shaded(c, d, o)];
  var m = p.mesh;
  if (m != null && (p.material == 'ceiling' || p.material == 'walls')) {
    final hw = d.widthM / 2, hd = d.depthM / 2;
    final ps = <double>[], ns = <double>[], us = <double>[];
    final cs = <int>[];
    final s = m;
    List<double> v(int i) => [
      for (var k = 0; k < 3; k++) s.positions[i * 3 + k],
      for (var k = 0; k < 3; k++) s.normals[i * 3 + k],
      for (var k = 0; k < 2; k++) s.uvs[i * 2 + k],
      for (final b in const [16, 8, 0])
        ((s.colors?[i] ?? 0xFFFFFFFF) >> b & 0xFF).toDouble(),
    ];
    void put(List<double> a) {
      double near(double q) => 1 - 0.42 * math.exp(-math.max(0, q) / 0.32);
      final q = o.transformed3(Vector3(a[0], a[1], a[2]));
      final n = o.getRotation().transformed(Vector3(a[3], a[4], a[5]));
      final x = q.x, y = q.y, z = q.z;
      var k = 1.0;
      if (n.x.abs() < 0.7) k *= near(hw - x.abs());
      if (n.y.abs() < 0.7) k *= near(d.height - y);
      if (n.z.abs() < 0.7) k *= near(hd - z.abs());
      ps.addAll(a.sublist(0, 3));
      ns.addAll(a.sublist(3, 6));
      us.addAll(a.sublist(6, 8));
      int c(int i) => (a[i] * k).round().clamp(0, 255);
      cs.add(0xFF000000 | c(8) << 16 | c(9) << 8 | c(10));
    }

    void cut(List<double> a, List<double> b, List<double> c, int n) {
      if (n == 0) return [a, b, c].forEach(put);
      List<double> mid(List<double> p, List<double> q) => [
        for (var i = 0; i < p.length; i++) (p[i] + q[i]) / 2,
      ];
      final ab = mid(a, b), bc = mid(b, c), ca = mid(c, a);
      cut(a, ab, ca, n - 1);
      cut(ab, b, bc, n - 1);
      cut(ca, bc, c, n - 1);
      cut(ab, bc, ca, n - 1);
    }

    for (var t = 0; t < s.indices.length; t += 3) {
      cut(v(s.indices[t]), v(s.indices[t + 1]), v(s.indices[t + 2]), 4);
    }
    m = Mesh(
      positions: Float32List.fromList(ps),
      normals: Float32List.fromList(ns),
      uvs: Float32List.fromList(us),
      colors: Uint32List.fromList(cs),
      indices: Uint32List.fromList([for (var i = 0; i < cs.length; i++) i]),
    );
  }
  return RoomPart(p.name, mesh: m, material: p.material, position: p.position,
    rotation: p.rotation, children: kids, extras: p.extras, layer: p.layer,
    visible: p.visible, wall: p.wall, run: p.run, stub: p.stub);
}

void main() => test('corner', () async {
  await (FontLoader('L')..addFont(Future.value(ByteData.sublistView(File(
    '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf').readAsBytesSync())))).load();
  expect(await GpuRenderer.prepare(), isTrue);
  final d = livingRoomSample.copyWith(style: RoomStyle.realistic);
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  for (final dark in [false, true]) {
    final m = buildRoomModel(d, look: FacetLook.clean);
    if (dark) {
      final kids = [for (final p in m.root.children) shaded(p, d, Matrix4.identity())];
      m.root.children..clear()..addAll(kids);
    }
    final view = await instantiateRoom(m);
    final s = Scene(sky: 0xFF101214, ambient: 0xFF8A8A88,
      sunDirection: Vector3(-0.4, -0.7, -0.6), sunColor: 0xFF6A6862,
      fogNear: 200, fogFar: 400)..root.add(view.root);
    final eye = Vector3(-1.9, 1.5, 1.9), to = Vector3(1.9, 1.62, -2.2);
    final v = (to - eye).normalized();
    final cam = Camera(yaw: math.atan2(-v.x, -v.z), pitch: math.asin(v.y),
      fov: 62, near: 0.1)..position = eye;
    late ui.Image img;
    for (var i = 0; i < 2; i++) {
      img = await GpuRenderer().renderImage(s, cam,
        RenderOptions.clean.copyWith(drawDistance: 300), width: w, height: h);
    }
    final x = dark ? w + 10.0 : 0.0;
    c.drawImage(img, ui.Offset(x, 0), ui.Paint());
    final b = ui.ParagraphBuilder(ui.ParagraphStyle(fontFamily: 'L', fontSize: 30))
      ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFFFFFFF),
        shadows: const [ui.Shadow(blurRadius: 6)]))
      ..addText(dark ? 'Corners darker' : 'As it is now');
    c.drawParagraph(b.build()..layout(const ui.ParagraphConstraints(width: 800)), ui.Offset(x + 14, h - 50));
  }
  final img = await rec.endRecording().toImage(w * 2 + 10, h);
  File(out).writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
}, timeout: const Timeout(Duration(minutes: 4)));
