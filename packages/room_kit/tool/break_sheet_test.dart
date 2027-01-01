// What breakable things come apart into, for review: each thing whole and
// its pieces flying apart, read back from an exported .glb and drawn by
// the GPU renderer.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/break_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/school');
const _tw = 480, _th = 400;

Camera _look(Vector3 from, Vector3 to, double fov) {
  final dd = to - from;
  return Camera(
    yaw: math.atan2(-dd.x, -dd.z),
    pitch: math.asin(dd.y / dd.length),
    fov: fov,
    near: 0.05,
  )..position = from;
}

final _renderer = GpuRenderer();

/// [id] painted [way] standing whole ([out] 0), or its pieces from the
/// file set [out] times as far apart.
Future<ui.Image> _shot(
  String id,
  String? way,
  double out, {
  String? state,
  double up = 0.55,
}) async {
  final t = roomObjectType(id)!;
  var d = placeObject(
    const RoomDesign(
      name: 'Hall',
      width: 16,
      depth: 16,
      height: 5,
      floor: 'dgRuinFlags',
      walls: 'phPaperLilac',
    ),
    id,
    8 - t.w ~/ 2,
    8 - t.d ~/ 2,
    0,
    id: 'o',
  ).$1!;
  d = d.withObject(d.object('o')!.copyWith(colourway: () => way));
  // (One that has a broken state of its own stays, broken.)
  final stays = t.tags.breaks!.stages.any((s) => s.state == 'broken');
  final now = out > 0 && stays ? 'broken' : state;
  if (now != null) d = d.withObject(d.object('o')!.withValue(now));
  final room = (await loadGltfModel(
    exportRoomGlb(d, look: FacetLook.ps1),
    name: 'room',
  )).node;
  Node? find(Node n, String name) {
    if (n.name == name) return n;
    for (final c in n.children) {
      if (find(c, name) case final f?) return f;
    }
    return null;
  }

  final o = find(room, 'obj_o')!;
  final s = Scene(
    sky: 0xFF2A2C3C,
    ambient: 0xFFBCB4C0,
    sunColor: 0xFF807868,
    sunDirection: Vector3(-0.4, -0.8, -0.6),
    fogNear: 60,
    fogFar: 200,
  )..root.add(room);
  final size = math.max(t.height, math.max(t.w, t.d) * 0.42);
  if (out > 0) {
    o.visible = stays;
    find(room, 'break_pieces')!.visible = true;
    final pieces = (breakables(d).single['pieces']! as List).cast<Map>();
    for (final (i, p) in pieces.indexed) {
      final n = find(room, p['node'] as String)!;
      n.visible = true;
      final at = (p['at'] as List).cast<num>();
      n.position.setValues(
        o.position.x + at[0] * out,
        o.position.y + at[1] * (1 + (out - 1) * 0.45) + 0.1 * size,
        o.position.z + at[2] * out,
      );
      n.rotation.setFrom(
        Quaternion.axisAngle(
          Vector3(math.sin(i * 2.0), 0.4, math.cos(i * 2.0))..normalize(),
          0.22 + 0.1 * (i % 3),
        ),
      );
    }
  }
  final to = o.position + Vector3(0, t.height * 0.5, 0);
  return _renderer.renderImage(
    s,
    _look(to + Vector3(0.55, up, 1.0) * (size * 2.1), to, 42),
    RenderOptions.clean,
    width: _tw,
    height: _th,
  );
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  final f = File('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf');
  if (f.existsSync()) {
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
  }
  await l.load();
}

Future<void> _sheet(
  String name,
  List<(String, ui.Image)> tiles,
  int across, [
  ui.Image? wide,
]) async {
  final rows = (tiles.length / across).ceil();
  final w = _tw * across, top = wide?.height ?? 0;
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec)
    ..drawColor(const ui.Color(0xFF14161E), ui.BlendMode.src);
  if (wide != null) c.drawImage(wide, ui.Offset.zero, ui.Paint());
  for (final (i, (label, img)) in tiles.indexed) {
    final x = i % across * _tw * 1.0, y = top + i ~/ across * (_th + 26.0);
    c.drawImage(img, ui.Offset(x, y + 26), ui.Paint());
    final p =
        (ui.ParagraphBuilder(
                ui.ParagraphStyle(fontFamily: 'Inter', fontSize: 13),
              )
              ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFFFF6E0)))
              ..addText(label))
            .build()
          ..layout(const ui.ParagraphConstraints(width: _tw - 12.0));
    c.drawParagraph(p, ui.Offset(x + 8, y + 4));
  }
  final img = await rec.endRecording().toImage(w, top + rows * (_th + 26));
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/$name.png')
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    await _fonts();
  });

  test('pieces', timeout: const Timeout(Duration(minutes: 10)), () async {
    final tiles = <(String, ui.Image)>[];
    for (final (id, way) in const [
      ('tkCrate', null),
      ('tkCrate', 'red'),
      ('crate', null),
      ('hlFruitCrate', null),
      ('wcCrateTable', null),
      ('dgPallet', null),
      ('vgBarrel', null),
      ('tkBarrel', null),
      ('skCratePink', null),
      ('tkChevronR', null),
      ('hlUrn', null),
      ('hlUrn', 'jade'),
      ('sdGlass', null),
      ('tvBottles', null),
    ]) {
      final t = roomObjectType(id)!;
      final name = way == null ? t.label : '${t.label}, $way';
      tiles
        ..add((name, await _shot(id, way, 0)))
        ..add(('$name: broken', await _shot(id, way, 1.7)));
    }
    await _sheet('break_pieces', tiles, 4);
  });

  test('power core', timeout: const Timeout(Duration(minutes: 5)), () async {
    const id = 'lbPowerCore';
    final tiles = <(String, ui.Image)>[
      ('Lit', await _shot(id, null, 0, state: 'on')),
      ('Unlit', await _shot(id, null, 0, state: 'off')),
      ('Broken', await _shot(id, null, 0, state: 'broken')),
      ('Its pieces flying off', await _shot(id, null, 1.7)),
      for (final w in colourwaysOf(roomObjectType(id)!).skip(1))
        (w.label, await _shot(id, w.id, 0, state: 'on')),
      ('Lit, from above', await _shot(id, null, 0, state: 'on', up: 3)),
      ('Broken, from above', await _shot(id, null, 0, state: 'broken', up: 3)),
      ('Hot pink, broken', await _shot(id, 'pink', 0, state: 'broken')),
      ('Hot pink, its pieces', await _shot(id, 'pink', 1.7)),
    ];
    await _sheet('power_core', tiles, 4);
  });
}
