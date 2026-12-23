// Review sheets of the skid marks (skid_kit, room_kit's skid_grounds.dart),
// everything read back from exported files: each room's .glb (its ground
// picture and its `skidMarks` extras) and the marks' pictures written
// beside it (roomSkidCompanions), the cars from their .glb.
//   MODE=types: every mark type of every tread on asphalt (start, two
//     middles, end), at the world's scale (a kei tyre, 165 mm).
//   MODE=grounds: every ground finish with marks: its set's marks of one
//     tread on it, plus grass and a road under snow.
//   MODE=scene: an area by day: a car braking on the road, one sliding
//     and spinning on the grass, their marks laid behind their wheels.
//   MODE=popped: popped tyres' marks (flat, rim scrape) beside the
//     others on asphalt, the rim sparks' flipbooks read back from a car's
//     .glb, and a car on a flat and a bare rim on the road, its marks
//     behind it and sparks at the rim.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/skid_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=MODE=types
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:skid_kit/skid_kit.dart';

/// A kei car's tyre width (m): what the sheets lay marks at.
const _tyreM = 0.165;

void _text(
  ui.Canvas c,
  String s,
  double x,
  double y, {
  double size = 12,
  double width = 1600,
}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(ui.ParagraphConstraints(width: width));
  c.drawParagraph(p, ui.Offset(x, y));
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
    'C:/Windows/Fonts/arial.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

(Map<String, Object?>, Uint8List) _chunks(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  final json = jsonDecode(
    utf8.decode(glb.sublist(20, 20 + len)),
  ) as Map<String, Object?>;
  final o = 20 + len;
  final bl = bd.getUint32(o, Endian.little);
  return (json, glb.sublist(o + 8, o + 8 + bl));
}

Future<ui.Image> _decode(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  return (await codec.getNextFrame()).image;
}

/// The picture called [name] in [glb], and how many metres it covers
/// (its material's texture transform is not used by rooms: a ground
/// picture covers its finish's metres).
Future<ui.Image> _image(Uint8List glb, String name) async {
  final (json, bin) = _chunks(glb);
  final im = (json['images']! as List).cast<Map>().firstWhere(
    (i) => i['name'] == name,
  );
  final v = (json['bufferViews']! as List)[im['bufferView'] as int] as Map;
  final off = (v['byteOffset'] as int?) ?? 0;
  return _decode(bin.sublist(off, off + (v['byteLength'] as int)));
}

Map<String, Object?> _skid(Uint8List glb) =>
    ((_chunks(glb).$1['extras']! as Map)['skidMarks']! as Map)
        .cast<String, Object?>();

/// A room of ground [floor] ([snow] deep): its .glb.
Uint8List _roomOf(String floor, {double snow = 0}) => exportRoomGlb(
  RoomDesign(
    name: floor,
    width: 8,
    depth: 8,
    floor: floor,
    outdoor: true,
    snow: snow,
  ),
);

/// The marks' pictures beside [glb], decoded, by set.
Future<Map<String, ui.Image>> _marks(Uint8List glb) async => {
  for (final e in roomSkidCompanions(glb).entries)
    e.key.substring(6, e.key.length - 4): await _decode(e.value),
};

/// [ground] tiled over ([x], [y], [w], [h]) at [ppm] screen pixels a
/// metre, it covering [metres].
void _ground(
  ui.Canvas c,
  ui.Image ground,
  double metres,
  double x,
  double y,
  double w,
  double h,
  double ppm,
) {
  final tile = metres * ppm;
  final paint = ui.Paint()..filterQuality = ui.FilterQuality.none;
  c.save();
  c.clipRect(ui.Rect.fromLTWH(x, y, w, h));
  for (var ty = y; ty < y + h; ty += tile) {
    for (var tx = x; tx < x + w; tx += tile) {
      c.drawImageRect(
        ground,
        ui.Rect.fromLTWH(0, 0, ground.width * 1.0, ground.height * 1.0),
        ui.Rect.fromLTWH(tx, ty, tile + 0.5, tile + 0.5),
        paint,
      );
    }
  }
  c.restore();
}

/// A mark laid left to right at ([x], [y]): start, [middles] middles,
/// end, [px] screen pixels a mark pixel; the layout from the file's
/// `skidMarks`.
void _lay(
  ui.Canvas c,
  ui.Image atlas,
  Map layout,
  String tread,
  String mark,
  double x,
  double y,
  double px, {
  int middles = 2,
}) {
  final rects = ((layout['rects']! as Map)[tread]! as Map)[mark]! as Map;
  final paint = ui.Paint()..filterQuality = ui.FilterQuality.none;
  var at = x;
  for (final piece in [
    'start',
    for (var i = 0; i < middles; i++) 'middle',
    'end',
  ]) {
    final r = (rects[piece]! as List).cast<int>();
    c.drawImageRect(
      atlas,
      ui.Rect.fromLTWH(r[0] * 1.0, r[1] * 1.0, r[2] * 1.0, r[3] * 1.0),
      ui.Rect.fromLTWH(at, y, r[2] * px, r[3] * px),
      paint,
    );
    at += r[2] * px;
  }
}

Future<void> _save(ui.PictureRecorder rec, double w, double h, String n) async {
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$out/$n').writeAsBytesSync(png!.buffer.asUint8List());
}

ui.Canvas _start(ui.PictureRecorder rec, double w, double h) {
  final c = ui.Canvas(rec);
  c.drawRect(
    ui.Rect.fromLTWH(0, 0, w, h),
    ui.Paint()..color = const ui.Color(0xFF3A3A40),
  );
  return c;
}

/// The finish's metres a picture (room_kit).
double _metres(String id) => roomFinish(id, FinishUse.floor).metres;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const mode = String.fromEnvironment('MODE', defaultValue: 'types');
  setUpAll(GpuRenderer.prepare);

  test('types sheet', skip: mode != 'types', () async {
    await _fonts();
    final glb = _roomOf('phAsphalt');
    final skid = _skid(glb);
    expect((skid['materials']! as Map)['floor'], 'rubber');
    final layout = (skid['sets']! as Map)['rubber']! as Map;
    final atlas = (await _marks(glb))['rubber']!;
    final ground = await _image(glb, 'floor');
    const px = 1.5, left = 170.0, head = 64.0;
    final marks = (layout['marks']! as List).cast<String>();
    final cellW = 4 * skidPiece * px + 16, rowH = skidTyre * px + 26;
    final w = left + cellW * marks.length, h = head + rowH * 12;
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, h);
    _text(
      c,
      'Skid marks on asphalt (rubber): every tread, every type; start, '
      'middle, middle, end. Read back from the room export.',
      12,
      8,
      size: 17,
    );
    for (final (i, m) in marks.indexed) {
      _text(c, SkidMark.values.byName(m).label, left + i * cellW, 38, size: 13);
    }
    // (Ground at the world's scale: the mark's 32 pixels are a tyre.)
    final ppm = skidTyre * px / _tyreM;
    for (final (r, t) in treadPatterns.indexed) {
      final y = head + r * rowH;
      _text(c, t.label, 12, y + 14, size: 13, width: left - 16);
      for (final (i, m) in marks.indexed) {
        final x = left + i * cellW;
        _ground(
          c,
          ground,
          _metres('phAsphalt'),
          x,
          y,
          cellW - 16,
          skidTyre * px,
          ppm,
        );
        _lay(c, atlas, layout, t.id, m, x, y, px);
      }
    }
    await _save(rec, w, h, 'skid_types.png');
  });

  test('grounds sheet', skip: mode != 'grounds', () async {
    await _fonts();
    final rows = <(String, String, double)>[
      for (final e in groundSkidSets.entries)
        if (e.value != null) (e.key, e.key, 0.0),
      ('grass', 'Grass under snow', 0.6),
      ('phAsphalt', 'Asphalt under snow', 0.6),
    ];
    const px = 1.0, left = 230.0, head = 60.0;
    final cellW = 3 * skidPiece * px + 10;
    const rowH = 48 * px + 22;
    final w = left + cellW * 6, h = head + rowH * rows.length;
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, h);
    _text(
      c,
      'Skid marks on every ground (the Street tread): each room export '
      'says its set; its pictures read back from beside the file.',
      12,
      8,
      size: 17,
    );
    for (final (i, m) in SkidMark.values.indexed) {
      _text(c, m.label, left + i * cellW, 36, size: 12);
    }
    final street = treadById('street');
    final ppm = skidTyre * px / _tyreM;
    for (final (r, (id, label, snow)) in rows.indexed) {
      final glb = _roomOf(id, snow: snow);
      final skid = _skid(glb);
      final set = (skid['materials']! as Map)['floor'] as String;
      final layout = (skid['sets']! as Map)[set]! as Map;
      final atlas = (await _marks(glb))[set]!;
      final ground = await _image(glb, 'floor');
      final y = head + r * rowH;
      _text(c, '$label: $set', 12, y + 14, size: 12, width: left - 16);
      final strip = (layout['strip']! as int) * px;
      for (final m in (layout['marks']! as List).cast<String>()) {
        final x = left + SkidMark.values.byName(m).index * cellW;
        _ground(c, ground, _metres(id), x, y, cellW - 10, strip, ppm);
        _lay(c, atlas, layout, street.id, m, x, y, px, middles: 1);
      }
    }
    await _save(rec, w, h, 'skid_grounds.png');
  });

  test('scene sheet', skip: mode != 'scene', () async {
    await _fonts();
    // An area: grass, a road across it.
    final area = RoomDesign(
      name: 'Skids',
      width: 40,
      depth: 40,
      floor: 'phGrass',
      outdoor: true,
    );
    final d = area.copyWith(
      terrain: () => RoomTerrain.flat(area),
      streets: const [
        RoomStreet(id: 'main', points: [(20, 0), (20, 39)], width: 6.5),
      ],
    );
    final roomGlb = exportRoomGlb(d);
    final skid = _skid(roomGlb);
    final atlases = await _marks(roomGlb);
    final room = (await loadGltfModel(roomGlb, name: 'room')).node;
    final car = CarKit.repair(
      const CarDesign(
        name: 'car',
        parts: {'body': 'hotHatch', 'tyre': 'street'},
      ),
    );
    final carGlb = exportCarGlb(buildCarModel(car));
    final (cj, _) = _chunks(carGlb);
    final wheels = [
      for (final n in (cj['nodes']! as List).cast<Map>())
        // (The wheels shown, not their other tyre states.)
        if ((n['extras'] as Map?)?['wheel'] == true &&
            (n['extras'] as Map)['visible'] != false)
          n,
    ];
    final tread = (wheels.first['extras'] as Map)['tread'] as String;
    final width =
        ((wheels.first['extras'] as Map)['width'] as num?)?.toDouble() ??
        _tyreM;

    /// Marks of [set]'s [mark] behind each wheel of a car standing at
    /// [at] (facing +Z), [length] metres of middle; [curve]: how far the
    /// marks swing sideways (m) over their length.
    Future<Node> marksBehind(
      String set,
      String mark,
      Vector3 at,
      int middles, {
      double curve = 0,
    }) async {
      final layout = (skid['sets']! as Map)[set]! as Map;
      final atlas = atlases[set]!;
      final rects = ((layout['rects']! as Map)[tread]! as Map)[mark]! as Map;
      final strip = (layout['strip'] as int) / skidTyre * width;
      final piece = skidPiece / skidTyre * width;
      // (Just over the ground, and drawn over it.)
      const lift = 0.03;
      final b = MeshBuilder();
      for (final w in wheels) {
        final t = (w['translation'] as List).cast<num>();
        final hx = at.x + t[0], hz = at.z + t[2];
        final pieces = [
          'start',
          for (var i = 0; i < middles; i++) 'middle',
          'end',
        ];
        final total = piece * pieces.length;
        for (final (k, p) in pieces.indexed) {
          final r = (rects[p]! as List).cast<int>();
          final u0 = r[0] / atlas.width, u1 = (r[0] + r[2]) / atlas.width;
          final v0 = r[1] / atlas.height, v1 = (r[1] + r[3]) / atlas.height;
          // (Along -Z behind the wheel; the end piece at the wheel.)
          final z0 = hz - total + k * piece, z1 = z0 + piece;
          double sway(double z) {
            final f = (hz - z) / total;
            return curve * f * f;
          }

          final a = b.vertex(
            hx + sway(z0) + strip / 2,
            lift,
            z0,
            0,
            1,
            0,
            u0,
            v0,
          );
          final bb = b.vertex(
            hx + sway(z0) - strip / 2,
            lift,
            z0,
            0,
            1,
            0,
            u0,
            v1,
          );
          final cc = b.vertex(
            hx + sway(z1) - strip / 2,
            lift,
            z1,
            0,
            1,
            0,
            u1,
            v1,
          );
          final dd = b.vertex(
            hx + sway(z1) + strip / 2,
            lift,
            z1,
            0,
            1,
            0,
            u1,
            v0,
          );
          b.triangle(a, bb, cc);
          b.triangle(a, cc, dd);
        }
      }
      return Node(
        name: 'marks_$set',
        mesh: b.build(),
        depthBias: 0.05,
        material: Surface(
          texture: atlas,
          lit: false,
          fogged: false,
          doubleSided: true,
          crisp: true,
        ),
      );
    }

    // (The road runs along Z at x = 0; the grass west of it.)
    final roadAt = Vector3(-0.9, 0, 2), grassAt = Vector3(-6.5, 0, 3);
    // (The road's ground, as the file says.)
    expect((skid['materials']! as Map).values, contains('rubber'));
    const roadSet = 'rubber';
    final scene = Scene(
      sky: d.sky,
      ambient: 0xFFB0B4BC,
      sunDirection: Vector3(-0.4, -1, -0.3),
    )..root.add(room);
    final carRoad = (await loadGltfModel(carGlb, name: 'car1')).node
      ..position = roadAt;
    final carGrass = (await loadGltfModel(carGlb, name: 'car2')).node
      ..position = grassAt;
    scene.root
      ..add(await marksBehind(roadSet, 'brake', roadAt, 14))
      ..add(
        await marksBehind(roadSet, 'burnout', roadAt + Vector3(2.4, 0, -6), 4),
      )
      ..add(await marksBehind('turf', 'yaw', grassAt, 8, curve: 2.4))
      ..add(carRoad)
      ..add(carGrass);
    const w = 1600.0, h = 1000.0;
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, h + 40);
    final renderer = GpuRenderer();
    Future<void> shot(
      Vector3 from,
      Vector3 to,
      double x,
      double y,
      double sw,
      double sh,
      double fov,
    ) async {
      final dd = to - from;
      final cam = Camera(
        yaw: math.atan2(-dd.x, -dd.z),
        pitch: math.asin(dd.y / dd.length),
        fov: fov,
        near: 0.1,
      )..position = from;
      final img = await renderer.renderImage(
        scene,
        cam,
        const RenderOptions(),
        width: sw.round(),
        height: sh.round(),
      );
      c.drawImage(img, ui.Offset(x, y), ui.Paint());
    }

    await shot(Vector3(5, 6, -14), Vector3(-2.5, 0, -2), 0, 40, w, h * 0.6, 50);
    await shot(
      Vector3(-1.5, 2.2, -6),
      Vector3(-1.5, 0, -1),
      0,
      40 + h * 0.6,
      w / 2,
      h * 0.4,
      45,
    );
    await shot(
      Vector3(-6, 2.6, -5),
      Vector3(-6.5, 0, 0),
      w / 2,
      40 + h * 0.6,
      w / 2,
      h * 0.4,
      45,
    );
    _text(
      c,
      'By day: braking skid and a burnout on the road ($roadSet), a slide '
      'on the grass (turf), tread "$tread", read back from the room and car '
      'exports.',
      12,
      10,
      size: 16,
    );
    await _save(rec, w, h + 40, 'skid_scene.png');
  });

  test('popped sheet', skip: mode != 'popped', () async {
    await _fonts();
    // The road's marks, read back from a room export.
    final road = _roomOf('phAsphalt');
    final skid = _skid(road);
    final layout = (skid['sets']! as Map)['rubber']! as Map;
    final atlas = (await _marks(road))['rubber']!;
    final ground = await _image(road, 'floor');
    // A car with its front right tyre flat and its rear right on the
    // bare rim: its sparks and what its tyres leave, from its .glb.
    final car = CarKit.repair(
      const CarDesign(
        name: 'popped',
        parts: {'body': 'hotHatch', 'tyre': 'street'},
        colors: {'paint': 0xFF2E5CC8},
      ),
    ).copyWith(tyres: const {'front.right': 'flat', 'rear.right': 'rim'});
    final carGlb = exportCarGlb(buildCarModel(car));
    final (cj, _) = _chunks(carGlb);
    final tyres = (cj['extras']! as Map)['tyres']! as Map;
    final tread = tyres['tread'] as String;
    final markOf = (tyres['marks']! as Map).cast<String, String>();
    final sparks = ((tyres['sparks']! as Map)['effects']! as Map)
        .cast<String, Map>();

    const w = 1600.0, px = 2.0, left = 150.0;
    final rec = ui.PictureRecorder();
    const stripsH = 64.0 + 5 * (skidTyre * px + 28);
    const sparkFrame = 96.0;
    final sparksH = 40.0 + sparks.length * (sparkFrame + 26);
    const sceneH = 620.0;
    final h = stripsH + sparksH + sceneH + 40;
    final c = _start(rec, w, h);
    _text(
      c,
      'Popped tyres: their marks beside the others on asphalt, the rim '
      'sparks, and a car on a flat and a bare rim. All read back from the '
      'room and car exports.',
      12,
      8,
      size: 17,
    );
    // (1) The marks, tread "$tread": three of the old, then the new two.
    final ppm = skidTyre * px / _tyreM;
    final rows = [
      ('print', 'Rolling print (as before)'),
      ('brake', 'Braking skid (as before)'),
      ('burnout', 'Burnout (as before)'),
      (markOf['flat']!, 'Flat tyre (new)'),
      (markOf['rim']!, 'Rim scrape (new)'),
    ];
    for (final (r, (m, label)) in rows.indexed) {
      final y = 50 + r * (skidTyre * px + 28);
      _text(c, label, 12, y + 20, size: 13, width: left - 16);
      final len = 5 * skidPiece * px;
      _ground(
        c,
        ground,
        _metres('phAsphalt'),
        left,
        y,
        len + 40,
        skidTyre * px,
        ppm,
      );
      _lay(c, atlas, layout, tread, m, left + 20, y, px, middles: 3);
    }
    // (2) The sparks' flipbooks, every frame over the road.
    var y = stripsH;
    _text(
      c,
      'Rim sparks (the car file\'s images "sparks:<name>"), every frame of '
      'the loop over asphalt; sparks thrown back (left) from the rim on '
      'the road (the frame\'s pivot).',
      12,
      y,
      size: 13,
    );
    y += 30;
    for (final e in sparks.entries) {
      final side = e.value;
      final img = await _image(carGlb, side['image'] as String);
      final fw = (side['frameWidth'] as num).toDouble();
      final cols = side['columns'] as int, n = side['frameCount'] as int;
      _text(
        c,
        '${e.key}: ${side['name']}, ${side['billboardMetres']} m',
        12,
        y + sparkFrame / 2 - 8,
        size: 12,
        width: left - 16,
      );
      final metres = (side['billboardMetres'] as num).toDouble();
      for (var k = 0; k < n && left + (k + 1) * (sparkFrame + 4) < w; k++) {
        final x = left + k * (sparkFrame + 4);
        _ground(
          c,
          ground,
          _metres('phAsphalt'),
          x,
          y,
          sparkFrame,
          sparkFrame,
          sparkFrame / metres,
        );
        c.drawImageRect(
          img,
          ui.Rect.fromLTWH((k % cols) * fw, (k ~/ cols) * fw, fw, fw),
          ui.Rect.fromLTWH(x, y, sparkFrame, sparkFrame),
          ui.Paint()
            ..filterQuality = ui.FilterQuality.none
            ..blendMode = ui.BlendMode.plus,
        );
      }
      y += sparkFrame + 26;
    }
    // (3) The car on the road, settled on its tyres, its marks behind
    // the popped wheels and a spark billboard at the bare rim.
    final area = RoomDesign(
      name: 'Popped',
      width: 30,
      depth: 30,
      floor: 'phAsphalt',
      outdoor: true,
    );
    final roomGlb = exportRoomGlb(area);
    final room = (await loadGltfModel(roomGlb, name: 'room')).node;
    final loaded = (await loadGltfModel(carGlb, name: 'car')).node;
    final sw = CarGlbSwitches(loaded, carGlb);
    final lean = sw.settleOnTyres();
    final at = Vector3(0, 0, 2);
    final holder = Node(
      name: 'lean',
      position: at - Vector3(0, lean.down, 0),
      rotation: lean.turn,
    )..add(loaded);
    final wheels = (tyres['wheels']! as Map).cast<String, Map>();
    const lift = 0.03;
    final width = _tyreM;
    Node marks(String wheel, String mark, int middles) {
      final rects = ((layout['rects']! as Map)[tread]! as Map)[mark]! as Map;
      final hub = (wheels[wheel]!['hub'] as List).cast<num>();
      final hx = at.x + hub[0], hz = at.z + hub[2];
      final piece = skidPiece / skidTyre * width;
      final names = [
        'start',
        for (var i = 0; i < middles; i++) 'middle',
        'end',
      ];
      final total = piece * names.length;
      final b = MeshBuilder();
      for (final (k, p) in names.indexed) {
        final r = (rects[p]! as List).cast<int>();
        final u0 = r[0] / atlas.width, u1 = (r[0] + r[2]) / atlas.width;
        final v0 = r[1] / atlas.height, v1 = (r[1] + r[3]) / atlas.height;
        final z0 = hz - total + k * piece, z1 = z0 + piece;
        final a = b.vertex(hx + width / 2, lift, z0, 0, 1, 0, u0, v0);
        final bb = b.vertex(hx - width / 2, lift, z0, 0, 1, 0, u0, v1);
        final cc = b.vertex(hx - width / 2, lift, z1, 0, 1, 0, u1, v1);
        final dd = b.vertex(hx + width / 2, lift, z1, 0, 1, 0, u1, v0);
        b.triangle(a, bb, cc);
        b.triangle(a, cc, dd);
      }
      return Node(
        name: 'marks_$wheel',
        mesh: b.build(),
        depthBias: 0.05,
        material: Surface(
          texture: atlas,
          lit: false,
          fogged: false,
          doubleSided: true,
          crisp: true,
        ),
      );
    }

    // The spark billboard: one frame of the steady stream standing at
    // the bare rim's outer contact, facing out from the car's right side
    // (-X), thrown back along the road (-Z).
    final steady = sparks['steady']!;
    final sparkImg = await _image(carGlb, steady['image'] as String);
    final fw = (steady['frameWidth'] as num).toDouble();
    final bm = (steady['billboardMetres'] as num).toDouble();
    final piv = (steady['pivot'] as List).cast<num>();
    final cnt = ((wheels['rear.right']!['rimContacts'] as List).first as List)
        .cast<num>();
    final cx = at.x + cnt[0] - 0.06, cz = at.z + cnt[2];
    final frame = 5, cols = steady['columns'] as int;
    final u0 = (frame % cols) * fw / sparkImg.width;
    final u1 = u0 + fw / sparkImg.width;
    final v0 = (frame ~/ cols) * fw / sparkImg.height;
    final v1 = v0 + fw / sparkImg.height;
    // (Frame +x is the way the car goes, +Z; its pivot on the contact.)
    final zl = cz - piv[0] * bm, zr = zl + bm;
    final yt = piv[1] * bm, yb = yt - bm;
    final sb = MeshBuilder();
    final s0 = sb.vertex(cx, yt, zl, -1, 0, 0, u0, v0);
    final s1 = sb.vertex(cx, yt, zr, -1, 0, 0, u1, v0);
    final s2 = sb.vertex(cx, yb, zr, -1, 0, 0, u1, v1);
    final s3 = sb.vertex(cx, yb, zl, -1, 0, 0, u0, v1);
    sb.triangle(s0, s1, s2);
    sb.triangle(s0, s2, s3);
    final spark = Node(
      name: 'sparks',
      mesh: sb.build(),
      depthBias: 0.2,
      material: Surface(
        texture: sparkImg,
        lit: false,
        fogged: false,
        doubleSided: true,
        crisp: true,
      ),
    );
    final scene = Scene(
      sky: area.sky,
      ambient: 0xFFB0B4BC,
      sunDirection: Vector3(-0.4, -1, -0.3),
    )..root.add(room);
    scene.root
      ..add(marks('front.right', markOf['flat']!, 16))
      ..add(marks('rear.right', markOf['rim']!, 4))
      ..add(holder)
      ..add(spark);
    final renderer = GpuRenderer();
    Future<void> shot(
      Vector3 from,
      Vector3 to,
      double x,
      double sw,
      double fov,
    ) async {
      final dd = to - from;
      final cam = Camera(
        yaw: math.atan2(-dd.x, -dd.z),
        pitch: math.asin(dd.y / dd.length),
        fov: fov,
        near: 0.1,
      )..position = from;
      final img = await renderer.renderImage(
        scene,
        cam,
        const RenderOptions(),
        width: sw.round(),
        height: (sceneH - 30).round(),
      );
      c.drawImage(img, ui.Offset(x, h - sceneH - 10), ui.Paint());
    }

    _text(
      c,
      'On the road: front right flat (its mark "${markOf['flat']}" behind '
      'it), rear right on the bare rim (its "${markOf['rim']}" gouges and '
      'the steady sparks at its contact), the car settled on its tyres.',
      12,
      h - sceneH - 34,
      size: 13,
    );
    await shot(
      Vector3(-6.5, 2.4, -3),
      Vector3(-0.4, 0.3, 0.6),
      0,
      w * 0.55,
      45,
    );
    await shot(
      Vector3(-3.2, 1.2, -2.6),
      Vector3(-0.7, 0.15, 0.4),
      w * 0.55 + 4,
      w * 0.45 - 4,
      40,
    );
    await _save(rec, w, h, 'tyres_marks_sparks.png');
  });
}
