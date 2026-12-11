// See-through shield sheets: painted shield faces on a clear body, from
// the front, three quarters and behind, over a checked backdrop (so what
// shows through reads). In the PS1 look and the clean one.
//
//   cd apps/character_creator && flutter test tool/glass_shield_sheet_test.dart --dart-define=OUT=some/dir
//
// OUT is a folder: it gets glass_shields_ps1.png and glass_shields_clean.png.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;
import 'package:path/path.dart' as p;

const _out = String.fromEnvironment('OUT', defaultValue: 'glass_shields');
const _cell = 360, _gap = 6, _head = 28, _perRow = 3;
final _looks = [FacetLook.ps1, FacetLook.clean];

const _cases = [
  ('roundShield', 'quartered', 'plastic.clear'),
  ('kiteShield', 'knotwork', 'glass.clear'),
  ('roundShield', 'wyrm', 'plastic.blue'),
  ('kiteShield', 'lozenge', 'glass.amber'),
];
const _views = [(0.0, 'front'), (0.8, '3/4'), (math.pi, 'back')];

TextPainter _text(String s, double size) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      color: const Color(0xFFF2F2F4),
    ),
  ),
  textDirection: TextDirection.ltr,
)..layout(maxWidth: _cell - 8.0);

Camera _camera(Vector3 target, double span, double yaw) {
  const fov = 26.0;
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: yaw, fov: fov, near: 0.02);
  cam.position = target - cam.forward * dist;
  return cam;
}

/// A checked board square to [forward], [d] behind the middle.
Node _board(Vector3 forward, double d) {
  final f = forward.normalized();
  final right = f.cross(Vector3(0, 1, 0)).normalized();
  final up = right.cross(f).normalized();
  const n = 8, size = 1.6;
  final pos = <double>[], nor = <double>[], uv = <double>[];
  final idx = <int>[], col = <int>[];
  for (var i = 0; i < n; i++) {
    for (var j = 0; j < n; j++) {
      final c = (i + j).isEven ? 0xFFD8D8D0 : 0xFF404850;
      final x0 = -size / 2 + i * size / n, y0 = -size / 2 + j * size / n;
      final base = pos.length ~/ 3;
      for (final (a, b) in [(0, 0), (1, 0), (1, 1), (0, 1)]) {
        final v =
            f * d + right * (x0 + a * size / n) + up * (y0 + b * size / n);
        pos.addAll([v.x, v.y, v.z]);
        nor.addAll([-f.x, -f.y, -f.z]);
        uv.addAll([0, 0]);
        col.add(c);
      }
      idx.addAll([base, base + 1, base + 2, base, base + 2, base + 3]);
    }
  }
  return Node(
    name: 'board',
    mesh: Mesh(
      positions: Float32List.fromList(pos),
      normals: Float32List.fromList(nor),
      uvs: Float32List.fromList(uv),
      indices: Uint32List.fromList(idx),
      colors: Uint32List.fromList(col),
    ),
    material: Surface(lit: false, doubleSided: true, fogged: false),
  );
}

/// [d] with its body (the shape's material) in [tint].
WeaponDesign _clearBody(WeaponDesign d, String tint) {
  final part = d.partAt(WeaponSlot.shape)!;
  final o = part.options.firstWhere((o) => o.material);
  return d.withOption(
    WeaponSlot.shape,
    o,
    o.clearIndex(clearTint(tint)!).toDouble(),
  );
}

Future<void> _sheet(FacetLook look) async {
  final shots = [
    for (final c in _cases)
      for (final v in _views) (c, v),
  ];
  final rows = (shots.length / _perRow).ceil();
  final w = _perRow * (_cell + _gap), h = _head + rows * (_cell + _gap);
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  _text(
    'Glass shields: ${look.label}',
    16,
  ).paint(canvas, const ui.Offset(6, 4));
  final r = Renderer();
  final keep = <ui.Image>[];
  for (final (i, ((type, face, tint), (yaw, view))) in shots.indexed) {
    final d = _clearBody(
      WeaponDesign(type).withPart(weaponPart(WeaponSlot.face, face)!),
      tint,
    );
    final wpn = await instantiateWeapon(buildWeaponModel(d)!);
    wpn.node.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), -math.pi / 2);
    final target = Vector3(0, 0, 0);
    final cam = _camera(target, 0.8, yaw);
    final s = Scene(sky: 0xFF3A3F47, fogNear: 50, fogFar: 90)
      ..root.add(_board(cam.forward, 0.45))
      ..root.add(wpn.node);
    final pr = ui.PictureRecorder();
    r.paint(
      ui.Canvas(pr),
      const ui.Size(_cell + 0.0, _cell + 0.0),
      s,
      cam,
      look.render.copyWith(fog: false),
    );
    final pic = pr.endRecording();
    final img = await pic.toImage(_cell, _cell);
    pic.dispose();
    keep.add(img);
    final x = (i % _perRow) * (_cell + _gap) + 0.0,
        y = _head + (i ~/ _perRow) * (_cell + _gap) + 0.0;
    canvas.drawImage(img, ui.Offset(x, y), ui.Paint());
    _text(
      '$face on ${clearTint(tint)!.label} ($view)',
      13,
    ).paint(canvas, ui.Offset(x + 4, y + 3));
    r.clearCache();
    wpn.dispose();
  }
  final sheet = await rec.endRecording().toImage(w, h);
  final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
  final file = File(p.join(_out, 'glass_shields_${look.name}.png'));
  await file.writeAsBytes(png!.buffer.asUint8List());
  for (final i in keep) {
    i.dispose();
  }
  // ignore: avoid_print
  print('wrote ${file.path}');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('glass shield sheets', () async {
    final l = FontLoader('Inter');
    final f = [
      File('/usr/share/fonts/opentype/inter/Inter-Regular.otf'),
      File('C:/Windows/Fonts/segoeui.ttf'),
    ].firstWhere((f) => f.existsSync(), orElse: () => File(''));
    if (f.path.isNotEmpty) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    Directory(_out).createSync(recursive: true);
    for (final look in _looks) {
      await _sheet(look);
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
