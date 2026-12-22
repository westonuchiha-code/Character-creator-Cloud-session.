// Review sheets of the Track kit (room_kit's tracks.dart, track_build.dart,
// track_props.dart; master list step 10j), everything read back from the
// exported files: each area's .glb (its meshes and its `extras.tracks`),
// the cars from their own .glb (car_kit), drawn by the GPU renderer.
//   MODE=pieces: each piece and side alone (a car on it for scale), and
//     the props.
//   MODE=chase: the sample circuit from a chase camera's height, cars on
//     the grid and round the lap.
//   MODE=above: the sample circuit from above with what its export says
//     drawn over it: checkpoints, racing line, respawn points, the grid,
//     boost and ramp zones, barrier lines.
//   MODE=grounds: a corner of track in each surface (asphalt, dirt, sand,
//     grass, gravel, snow, a road under snow).
//   MODE=all: every sheet.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/track_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=MODE=all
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

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _mode = String.fromEnvironment('MODE', defaultValue: 'all');

void _text(
  ui.Canvas c,
  String s,
  double x,
  double y, {
  double size = 13,
  double width = 1800,
  int colour = 0xFFF2F2F4,
}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: ui.Color(colour)))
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

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

/// The area's .glb, read back: its node and its tracks' game data.
Future<(Node, List<Map>)> _area(RoomDesign d, String name) async {
  final glb = exportRoomGlb(d);
  final ex = _json(glb)['extras']! as Map;
  final node = (await loadGltfModel(glb, name: name)).node;
  return (node, ((ex['tracks'] as List?) ?? const []).cast<Map>());
}

/// Hides node [name] under [n].
void _hide(Node n, String name) {
  if (n.name == name) n.visible = false;
  for (final c in n.children) {
    _hide(c, name);
  }
}

final _cars = <String, Uint8List>{};

/// Car [body]'s .glb, read back, standing at [at] facing [yaw] degrees
/// (0 along +Z).
Future<Node> _car(String body, List at, num yaw, {int paint = 0}) async {
  final glb = _cars['$body$paint'] ??= () {
    final colours = [0xFFD8322E, 0xFF2E5CC8, 0xFFF2C434, 0xFF3A8C8A];
    final d = CarKit.repair(
      CarDesign(
        name: body,
        parts: {'body': body},
        colors: {'paint': colours[paint % colours.length]},
      ),
    );
    return exportCarGlb(buildCarModel(d));
  }();
  final n = (await loadGltfModel(glb, name: '$body$paint')).node;
  n.position = Vector3(
    (at[0] as num).toDouble(),
    (at[1] as num).toDouble(),
    (at[2] as num).toDouble(),
  );
  n.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), yaw * math.pi / 180);
  return n;
}

Scene _scene(RoomDesign d) => Scene(
  sky: d.sky,
  ambient: 0xFFB0B4BC,
  sunDirection: Vector3(-0.4, -1, -0.3),
  fogColor: d.sky,
  fogNear: 70,
  fogFar: 220,
);

Camera _look(Vector3 from, Vector3 to, double fov) {
  final dd = to - from;
  return Camera(
    yaw: math.atan2(-dd.x, -dd.z),
    pitch: math.asin(dd.y / dd.length),
    fov: fov,
    near: 0.1,
  )..position = from;
}

/// Where world point [p] lands in a [w] × [h] picture from [cam] (null:
/// behind it).
ui.Offset? _project(Camera cam, Vector3 p, double w, double h) {
  final v = cam.view.transformed3(p.clone());
  if (v.z > -0.05) return null;
  final t = math.tan(cam.fov * math.pi / 360);
  return ui.Offset(
    w / 2 + (v.x / -v.z) / t * h / 2,
    h / 2 - (v.y / -v.z) / t * h / 2,
  );
}

Vector3 _v(List p) => Vector3(
  (p[0] as num).toDouble(),
  (p[1] as num).toDouble(),
  (p[2] as num).toDouble(),
);

final _renderer = GpuRenderer();

Future<ui.Image> _shot(Scene s, Camera cam, double w, double h) =>
    _renderer.renderImage(
      s,
      cam,
      // (The PS1 look, seeing as far as a racing game's view does.)
      const RenderOptions(drawDistance: 200),
      width: w.round(),
      height: h.round(),
    );

Future<void> _save(ui.PictureRecorder rec, double w, double h, String n) async {
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory(_out).createSync(recursive: true);
  File('$_out/$n').writeAsBytesSync(png!.buffer.asUint8List());
}

ui.Canvas _start(ui.PictureRecorder rec, double w, double h) {
  final c = ui.Canvas(rec);
  c.drawRect(
    ui.Rect.fromLTWH(0, 0, w, h),
    ui.Paint()..color = const ui.Color(0xFF2E3036),
  );
  return c;
}

/// An area [w] × [dp] cells of [floor] with track [t] on it.
RoomDesign _with(RoomTrack t, {int w = 80, int dp = 80, String? floor}) {
  final d = RoomDesign(
    name: t.id,
    width: w,
    depth: dp,
    floor: floor ?? 'phGrass',
    outdoor: true,
  );
  return d.copyWith(terrain: () => RoomTerrain.flat(d), tracks: [t]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    await _fonts();
  });
  bool on(String m) => _mode == 'all' || _mode == m;

  test('pieces sheet', skip: !on('pieces'), () async {
    RoomTrack open(
      List<TrackPiece> pieces, {
      TrackSide side = TrackSide.guardrail,
      bool gantry = false,
      int grid = 0,
      bool chevrons = true,
    }) => RoomTrack(
      id: 'p',
      x: 40,
      z: 20,
      closed: false,
      gantry: gantry,
      grid: grid,
      left: side,
      right: side,
      chevrons: chevrons,
      pieces: pieces,
    );
    final cells = <(String, RoomTrack)>[
      ('Straight 24 m, guardrails', open([const TrackPiece(length: 24)])),
      (
        'Curve right, 16 m radius, 90°: kerbs, chevron boards',
        open([
          const TrackPiece(kind: TrackPieceKind.curve, radius: 16, angle: 90),
        ]),
      ),
      (
        'Banked curve left, 20°',
        open([
          const TrackPiece(
            kind: TrackPieceKind.curve,
            radius: 16,
            angle: -90,
            bank: 20,
          ),
        ]),
      ),
      (
        'Ramp: 2 m up over 20 m, then level',
        open([
          const TrackPiece(length: 20, rise: 2),
          const TrackPiece(length: 8),
        ]),
      ),
      (
        'Jump: 1.5 m kicker, a gap, the landing',
        open([const TrackPiece(kind: TrackPieceKind.jump, height: 1.5)]),
      ),
      (
        'Widening 9 m to 14 m, a boost pad',
        open([const TrackPiece(length: 22, width: 14, boost: true)]),
      ),
      (
        'Concrete walls',
        open([const TrackPiece(length: 24)], side: TrackSide.concrete),
      ),
      (
        'Tyre walls',
        open([const TrackPiece(length: 24)], side: TrackSide.tyres),
      ),
      (
        'Wooden fences',
        open([const TrackPiece(length: 24)], side: TrackSide.fence),
      ),
      (
        'Marker posts',
        open([const TrackPiece(length: 30)], side: TrackSide.posts),
      ),
      for (final b in TrackBanner.values)
        (
          'Start/finish gantry, banner "${b.label}", grid of 4',
          open(
            [const TrackPiece(length: 30)],
            gantry: true,
            grid: 4,
            side: TrackSide.concrete,
          ).copyWith(banner: b),
        ),
    ];
    const cw = 480.0, ch = 340.0, cols = 4, head = 40.0;
    final rows = ((cells.length + 1) / cols).ceil();
    final w = cw * cols, h = head + (ch + 24) * rows;
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, h);
    _text(
      c,
      'Track kit: each piece alone, read back from the area export; a kei '
      'hatch (3.3 m) on each for scale; start/finish lines shown only on '
      'the gantry cells.',
      12,
      10,
      size: 18,
    );
    for (final (i, (label, t)) in cells.indexed) {
      final d = _with(t);
      final (node, tracks) = await _area(d, 'p$i');
      // (A piece alone is an open track: its start and finish lines and
      // grid are hidden here, but on the gantry's cells.)
      if (!t.gantry) _hide(node, 'track_p_lines');
      final s = _scene(d)..root.add(node);
      final line = trackLinesOf(d).first;
      final mid = line.sampleAt(line.length / 2);
      final grid = (tracks.first['grid'] as List).cast<Map>();
      final respawns = (tracks.first['respawns'] as List).cast<Map>();
      final start = tracks.first['start'] as Map;
      final f = start['forward'] as List;
      final at = grid.isNotEmpty
          ? grid.first
          : respawns.isNotEmpty
          ? respawns.first
          : {
              'position': start['centre'],
              'yaw': math.atan2(f[0] as num, f[2] as num) * 180 / math.pi,
            };
      s.root.add(
        await _car('hotHatch', at['position'] as List, at['yaw'] as num),
      );
      final (mx, my, mz) = mid.at(0);
      var target = Vector3(mx, my, mz);
      var from =
          target +
          Vector3(-mid.fz, 0, mid.fx) * (-18) +
          Vector3(mid.fx, 0, mid.fz) * (-14) +
          Vector3(0, 11, 0);
      if (t.gantry) {
        // (The banner from up the track, looking back at the grid.)
        final c = start['centre'] as List;
        final fw = Vector3((f[0] as num).toDouble(), 0, (f[2] as num) * 1.0);
        target = Vector3(
          (c[0] as num) * 1.0,
          (c[1] as num) + 3.5,
          (c[2] as num) * 1.0,
        );
        from =
            target + fw * 16 + Vector3(-fw.z, 0, fw.x) * 5 + Vector3(0, 0.5, 0);
      }
      final x = (i % cols) * cw, y = head + (i ~/ cols) * (ch + 24);
      final img = await _shot(s, _look(from, target, 50), cw - 8, ch);
      c.drawImage(img, ui.Offset(x + 4, y + 20), ui.Paint());
      _text(c, label, x + 6, y + 2, width: cw - 12);
    }
    // The props.
    {
      final i = cells.length;
      var d = const RoomDesign(
        name: 'props',
        width: 24,
        depth: 16,
        floor: 'phAsphaltGrey',
        outdoor: true,
      );
      var k = 0;
      for (final (type, x) in const [
        ('tkTyreWall', 1),
        ('tkJersey', 6),
        ('tkChevronR', 11),
        ('tkChevronL', 14),
        ('tkMarkerPost', 17),
        ('tkBarrel', 19),
        ('tkCrate', 21),
        ('sfCone', 23),
      ]) {
        final (next, _) = placeObject(d, type, x, 7, 0);
        if (next != null) d = next;
        k++;
      }
      expect(k, 8);
      final (node, _) = await _area(d, 'props');
      final s = _scene(d)..root.add(node);
      final x = (i % cols) * cw, y = head + (i ~/ cols) * (ch + 24);
      final img = await _shot(
        s,
        _look(Vector3(0.5, 3.2, 8), Vector3(0.5, 0.6, -0.5), 55),
        cw - 8,
        ch,
      );
      c.drawImage(img, ui.Offset(x + 4, y + 20), ui.Paint());
      _text(
        c,
        'Props: tyre wall, concrete wall, chevrons R/L, post, barrel, crate, '
        'cone',
        x + 6,
        y + 2,
        width: cw - 12,
      );
    }
    await _save(rec, w, h, 'track_pieces.png');
  });

  test('chase sheet', skip: !on('chase'), () async {
    final d = trackSample;
    final (node, tracks) = await _area(d, 'circuit');
    final t = tracks.first;
    final s = _scene(d)..root.add(node);
    // Cars on the grid, one each of six bodies, and two out on the lap.
    final grid = (t['grid'] as List).cast<Map>();
    const bodies = [
      'hotHatch',
      'keiVan',
      'roadster',
      'kei4x4',
      'tallWagon',
      'gullwingCoupe',
      'retroCoupe',
      'microVan',
    ];
    for (final (k, slot) in grid.indexed) {
      s.root.add(
        await _car(
          bodies[k % bodies.length],
          slot['position'] as List,
          slot['yaw'] as num,
          paint: k,
        ),
      );
    }
    final line = (t['racingLine'] as Map)['points'] as List;
    final racing = (t['racingLine'] as Map)['spacing'] as num;
    Future<void> onLine(int i, String body, int paint) async {
      final a = _v(line[i] as List),
          b = _v(line[(i + 1) % line.length] as List);
      final yaw = math.atan2(b.x - a.x, b.z - a.z) * 180 / math.pi;
      s.root.add(await _car(body, line[i] as List, yaw, paint: paint));
    }

    int at(double metres) => (metres / racing).round() % line.length;
    await onLine(at(60), 'keiTruck', 1);
    await onLine(at(64), 'roadster', 2);
    await onLine(at(130), 'hotHatch', 3);
    await onLine(at(188), 'kei4x4', 0);
    const w = 1800.0, ph = 560.0;
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, ph * 2 + 120);
    _text(
      c,
      'Track kit circuit from a chase camera (2.2 m up, 7 m behind), read '
      'back from its export; cars from their own exports.',
      12,
      10,
      size: 18,
    );
    final centre = (t['centreLine'] as Map)['points'] as List;
    Camera chase(
      double s0, {
      double back = 7,
      double up = 2.2,
      double fov = 60,
    }) {
      final n = centre.length;
      final i = (s0 / 2).round() % n;
      final p = _v(centre[i] as List);
      final ahead = _v(centre[(i + 3) % n] as List);
      final dir = (ahead - p)..y = 0;
      dir.normalize();
      final from = p - dir * back + Vector3(0, up, 0);
      return _look(from, p + dir * 6 + Vector3(0, 0.6, 0), fov);
    }

    final views = [
      ('Behind the grid', chase((t['length'] as num).toDouble() - 30)),
      ('The banked right-hander (tyre wall outside)', chase(80)),
      ('Up the crest', chase(96)),
      ('The jump', chase(122, back: 9, up: 3)),
      ('The chicane (marker posts), the boost pad', chase(168)),
      (
        'The arena corner in the infield',
        _look(Vector3(-8, 6, -6), Vector3(1, 0.5, 0), 55),
      ),
    ];
    for (final (k, (label, cam)) in views.indexed) {
      final x = (k % 3) * (w / 3), y = 50 + (k ~/ 3) * (ph / 1 + 10);
      final img = await _shot(s, cam, w / 3 - 8, ph);
      c.drawImage(img, ui.Offset(x + 4, y + 20), ui.Paint());
      _text(c, label, x + 6, y, width: w / 3 - 12);
    }
    await _save(rec, w, ph * 2 + 120, 'track_chase.png');
  });

  test('above sheet', skip: !on('above'), () async {
    final d = trackSample;
    final (node, tracks) = await _area(d, 'circuit');
    final t = tracks.first;
    final s = _scene(d)..root.add(node);
    final grid = (t['grid'] as List).cast<Map>();
    for (final (k, slot) in grid.indexed) {
      s.root.add(
        await _car(
          k.isEven ? 'hotHatch' : 'keiVan',
          slot['position'] as List,
          slot['yaw'] as num,
          paint: k,
        ),
      );
    }
    const w = 1400.0, h = 1400.0;
    final cam = Camera(yaw: 0, pitch: -math.pi / 2 + 1e-4, fov: 44, near: 1)
      ..position = Vector3(0, 125, 0.0);
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, h + 150);
    final img = await _shot(s, cam, w, h);
    c.drawImage(img, const ui.Offset(0, 0), ui.Paint());
    ui.Offset? p(List q) => _project(cam, _v(q), w, h);
    ui.Paint pen(int colour, double width) => ui.Paint()
      ..color = ui.Color(colour)
      ..strokeWidth = width
      ..style = ui.PaintingStyle.stroke;
    void poly(List pts, ui.Paint paint, {bool closed = false}) {
      final path = ui.Path();
      var first = true;
      for (final q in pts) {
        final o = p(q as List);
        if (o == null) continue;
        if (first) {
          path.moveTo(o.dx, o.dy);
        } else {
          path.lineTo(o.dx, o.dy);
        }
        first = false;
      }
      if (closed) path.close();
      c.drawPath(path, paint);
    }

    // Barriers (each style's colour), ramps and jumps, boost pads.
    const barrierColours = {
      'guardrail': 0xFFB4BAC2,
      'concrete': 0xFFE8E0D0,
      'tyres': 0xFF111111,
      'fence': 0xFFC08040,
      'posts': 0xFFFFFFFF,
    };
    for (final b in (t['barriers'] as List).cast<Map>()) {
      poly(b['points'] as List, pen(barrierColours[b['style']]!, 3));
    }
    for (final r in (t['rampZones'] as List).cast<Map>()) {
      poly(
        [...(r['left'] as List), ...(r['right'] as List).reversed],
        pen(0xFFFF8C1A, 3),
        closed: true,
      );
      if (r['lip'] case final List lip) {
        final o = p(lip)!;
        c.drawCircle(o, 6, ui.Paint()..color = const ui.Color(0xFFFF8C1A));
      }
    }
    for (final b in (t['boostZones'] as List).cast<Map>()) {
      poly(
        [...(b['left'] as List), ...(b['right'] as List).reversed],
        pen(0xFF20E0FF, 3),
        closed: true,
      );
    }
    // The racing line, the checkpoints (numbered), respawns, grid.
    poly(
      ((t['racingLine'] as Map)['points'] as List),
      pen(0xFFFF3CC8, 2.5),
      closed: true,
    );
    for (final cp in (t['checkpoints'] as List).cast<Map>()) {
      final a = p(cp['left'] as List)!, b = p(cp['right'] as List)!;
      c.drawLine(a, b, pen(cp['index'] == 0 ? 0xFFFFFFFF : 0xFFFFE040, 3));
      _text(
        c,
        '${cp['index']}',
        b.dx + 4,
        b.dy - 8,
        size: 14,
        colour: 0xFFFFE040,
      );
    }
    for (final r in (t['respawns'] as List).cast<Map>()) {
      final o = p(r['position'] as List)!;
      final f = r['forward'] as List;
      final pos = _v(r['position'] as List);
      final tip = p([
        pos.x + (f[0] as num) * 3,
        pos.y,
        pos.z + (f[2] as num) * 3,
      ])!;
      c.drawCircle(o, 4, ui.Paint()..color = const ui.Color(0xFF40FF60));
      c.drawLine(o, tip, pen(0xFF40FF60, 2));
    }
    for (final g in grid) {
      final o = p(g['position'] as List)!;
      c.drawCircle(o, 5, pen(0xFFFFFFFF, 2));
    }
    _text(
      c,
      'Track kit circuit from above, with what its export says '
      '(extras.tracks[0], read back): checkpoints (yellow, 0 = the start/'
      'finish line, white), racing line (pink), respawn points and their '
      'way (green), grid slots (white rings, a car in each), boost pads '
      '(cyan), the crest\'s ramps and the jump (orange; dot: the lip), '
      'barrier lines (grey guardrail, cream concrete, black tyres, brown '
      'fence, white posts). Length ${(t['length'] as num).round()} m, '
      '${(t['checkpoints'] as List).length} checkpoints, '
      '${(t['respawns'] as List).length} respawns, ${t['laps']} laps.',
      12,
      h + 10,
      size: 16,
      width: w - 24,
    );
    await _save(rec, w, h + 150, 'track_above.png');
  });

  test('grounds sheet', skip: !on('grounds'), () async {
    const surfaces = [
      ('phAsphalt', 'phGrass', 0.0, 'Town road (the default)'),
      ('phAsphaltGrey', 'phGrass', 0.0, 'Plain road'),
      ('phDirt', 'phGrass', 0.0, 'Dirt'),
      ('phSand', 'phSandWhite', 0.0, 'Sand'),
      ('grass', 'phDirt', 0.0, 'Grass'),
      ('phGravel', 'phGrass', 0.0, 'Gravel'),
      ('snowPacked', 'snowFresh', 0.0, 'Packed snow'),
      ('phAsphalt', 'phGrass', 0.7, 'Town road under snow (slush)'),
    ];
    const cw = 450.0, ch = 320.0, cols = 4;
    final w = cw * cols, h = 40 + (ch + 24) * 2;
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, h);
    _text(
      c,
      'Track kit: one corner in each surface, read back from the export '
      '(the skid marks each takes are in its extras).',
      12,
      10,
      size: 18,
    );
    for (final (i, (surface, floor, snow, label)) in surfaces.indexed) {
      final t = RoomTrack(
        id: 'g',
        x: 30,
        z: 14,
        closed: false,
        gantry: false,
        grid: 0,
        surface: surface,
        left: TrackSide.tyres,
        right: TrackSide.guardrail,
        lines: surface.contains('Asphalt'),
        kerbs: surface.contains('Asphalt')
            ? TrackKerbs.redWhite
            : TrackKerbs.none,
        pieces: const [
          TrackPiece(length: 14),
          TrackPiece(kind: TrackPieceKind.curve, radius: 14, angle: 90),
          TrackPiece(length: 8),
        ],
      );
      var d = _with(t, w: 70, dp: 70, floor: floor);
      if (snow > 0) d = d.copyWith(snow: snow);
      final (node, tracks) = await _area(d, 'g$i');
      final s = _scene(d)..root.add(node);
      final resp = (tracks.first['respawns'] as List).cast<Map>()[1];
      s.root.add(
        await _car(
          'hotHatch',
          resp['position'] as List,
          resp['yaw'] as num,
          paint: i,
        ),
      );
      final line = trackLinesOf(d).first;
      final mid = line.sampleAt(line.length * 0.45);
      final (mx, my, mz) = mid.at(0);
      final target = Vector3(mx, my, mz);
      final from =
          target +
          Vector3(-mid.fz, 0, mid.fx) * 16 +
          Vector3(mid.fx, 0, mid.fz) * (-10) +
          Vector3(0, 8, 0);
      final x = (i % cols) * cw, y = 40 + (i ~/ cols) * (ch + 24);
      final img = await _shot(s, _look(from, target, 50), cw - 8, ch);
      c.drawImage(img, ui.Offset(x + 4, y + 20), ui.Paint());
      _text(
        c,
        '$label · skid set: ${tracks.first['skidSet']}',
        x + 6,
        y + 2,
        width: cw - 12,
      );
    }
    await _save(rec, w, h, 'track_grounds.png');
  });
}
