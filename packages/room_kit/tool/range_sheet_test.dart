// The shooting range's pieces for review, each read back from an exported
// .glb and drawn close by the GPU renderer (clean, then the ones with a
// second look: shot, glasses), then a small range with all of them in it.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/range_sheet_test.dart --dart-define=OUT=/some/dir
//   (WAY=dust: every piece in that colourway.)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/range');
const _way = String.fromEnvironment('WAY');
const _back = 0xFF5C5878;
const _tw = 480, _th = 400;

final _renderer = GpuRenderer();

Future<ui.Image> _shot(Node area, Vector3 eye, Vector3 at, int w, int h) {
  final d = at - eye;
  final cam = Camera(
    yaw: math.atan2(-d.x, -d.z),
    pitch: math.asin(d.y / d.length),
    fov: 36,
    near: 0.02,
  )..position = eye;
  final s = Scene(
    sky: _back,
    ambient: 0xFFC4BCC8,
    sunDirection: Vector3(-0.5, -1, -0.6),
    fogColor: _back,
    fogNear: 100,
    fogFar: 200,
  )..root.add(area);
  return _renderer.renderImage(
    s,
    cam,
    RenderOptions.clean,
    width: w,
    height: h,
  );
}

void _text(ui.Canvas c, String s, double x, double y) {
  final pb =
      ui.ParagraphBuilder(ui.ParagraphStyle(fontFamily: 'Inter', fontSize: 22))
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFFFF6E0)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 2000));
  c.drawParagraph(p, ui.Offset(x, y));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    final f = File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
    if (f.existsSync()) {
      await (FontLoader('Inter')
            ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync()))))
          .load();
    }
  });

  test('range sheet', timeout: const Timeout(Duration(minutes: 5)), () async {
    final tiles = <(String, ui.Image)>[];
    for (final (t, alt) in [
      for (final t in rangeObjects) (t, false),
      for (final t in rangeObjects)
        if (t.tags.swap != null) (t, true),
    ]) {
      final d = RoomDesign(
        name: 'Sheet',
        width: 8,
        depth: 8,
        outdoor: true,
        objects: [
          PlacedObject(
            id: 'a',
            type: t.id,
            x: 4,
            z: 4,
            colourway: _way.isEmpty ? null : _way,
            state: {'open': true, if (alt) 'alt': true},
          ),
        ],
      );
      final root = (await loadGltfModel(
        exportRoomGlb(d, look: FacetLook.clean),
        name: t.id,
      )).node;
      // (Close round what the piece really fills.)
      final parts = t.shape().parts;
      var lo = Vector3.all(9), hi = Vector3.all(-9);
      for (final p in parts) {
        for (var i = 0; i < p.mesh.positions.length; i += 3) {
          final v = p.mesh.positions;
          lo = Vector3(
            math.min(lo.x, v[i]),
            math.min(lo.y, v[i + 1]),
            math.min(lo.z, v[i + 2]),
          );
          hi = Vector3(
            math.max(hi.x, v[i]),
            math.max(hi.y, v[i + 1]),
            math.max(hi.z, v[i + 2]),
          );
        }
      }
      Vector3? where;
      root.visit(Matrix4.identity(), (n, world) {
        if (n.name.contains('obj_a')) where ??= world.getTranslation();
      });
      final mid = where! + (lo + hi) / 2;
      final reach = (hi - lo).length * (t.tags.container == null ? 1.7 : 2.0);
      tiles.add((
        alt ? '${t.label}: ${t.tags.swap}' : t.label,
        await _shot(
          root,
          mid + Vector3(0.45, 0.42, 0.85).normalized() * reach,
          mid,
          _tw,
          _th,
        ),
      ));
    }

    // A small range: three lanes, its targets at the far end (-z).
    var n = 0;
    PlacedObject at(
      String type,
      int x,
      int z, {
      int turn = 0,
      String? on,
      bool alt = false,
      bool open = false,
    }) => PlacedObject(
      id: 'o${n++}',
      type: type,
      x: x,
      z: z,
      turn: turn,
      on: on,
      colourway: _way.isEmpty ? null : _way,
      state: {if (alt) 'alt': true, if (open) 'open': true},
    );
    var d = RoomDesign(
      name: 'Range',
      width: 16,
      depth: 26,
      objects: [
        for (final x in const [2, 7, 12]) ...[
          at('rgBench', x, 18),
          at('rgRail', x + 1, x == 7 ? 4 : 8),
          for (final z in const [4, 8, 12])
            if (z != (x == 7 ? 4 : 8)) at('rgRailPlain', x + 1, z),
        ],
        for (final x in const [5, 10]) at('rgDivider', x, 17),
        at('rgRings', 3, 3, alt: true),
        at('rgFigure', 7, 3, alt: true),
        at('rgPlates', 11, 3),
        at('rgBucket', 0, 20),
        at('rgRack', 12, 0),
      ],
    );
    for (final (type, x, z) in const [
      ('rgCase', 2, 18),
      ('rgRest', 7, 18),
      ('rgEars', 8, 19),
      ('rgGlasses', 9, 19),
      ('rgKit', 12, 18),
    ]) {
      final (next, problem) = placeObject(d, type, x, z, 0);
      expect(problem, isNull, reason: type);
      d = next!;
    }
    final room = (await loadGltfModel(
      exportRoomGlb(d, look: FacetLook.clean),
      name: 'range',
    )).node;
    const cols = 4;
    final wide = await _shot(
      room,
      Vector3(0.9, 2.35, 6.2),
      Vector3(0, 1.05, 0),
      _tw * cols,
      _th * 2,
    );
    final rows = (tiles.length / cols).ceil();
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    const w = _tw * cols;
    final h = _th * (rows + 2);
    c.drawColor(const ui.Color(0xFF34304A), ui.BlendMode.src);
    for (final (i, (label, img)) in tiles.indexed) {
      final x = (i % cols * _tw).toDouble(), y = (i ~/ cols * _th).toDouble();
      c.drawImage(img, ui.Offset(x, y), ui.Paint());
      _text(c, label, x + 10, y + 8);
    }
    c.drawImage(wide, ui.Offset(0, (rows * _th).toDouble()), ui.Paint());
    final png = await (await rec.endRecording().toImage(
      w,
      h,
    )).toByteData(format: ui.ImageByteFormat.png);
    File('$_out/range_pieces.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}
