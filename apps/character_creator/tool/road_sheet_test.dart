// Review sheets of the open-world road system, steps 1 to 3 (room_kit's
// streets.dart, street_build.dart, road_data.dart; master list step
// 10j2): multi-lane roads and highways laid as pieces. Everything is read
// back from the exported files: each area's .glb (its meshes and its
// `extras.roads`), the cars from their own .glb (car_kit), drawn by the
// GPU renderer.
//   MODE=pieces: each kind of road and piece alone, kei cars on its lanes
//     (placed on the lanes' exported middle lines) for scale.
//   MODE=network: a small joined network from above, with the lanes'
//     exported lines drawn over it, and two views from the road.
//   MODE=bridges: step 2's pieces alone (ramps, a cutting, bridges over a
//     dip and over a road, slip roads), kei cars on their lanes.
//   MODE=interchange: the sample "Interchange" from above with its lanes
//     drawn, and views from the road.
//   MODE=town: step 3, the sample "Town streets" from above and from the
//     road, in the day (road_town.png) and at night (road_town_night.png):
//     a roundabout, guardrails, paved lots, lamps and street furniture,
//     the lamps lit from the lights the export carries; and the
//     Interchange's bridge close up (its concrete).
//   MODE=wet: step 10j4, wet after rain: "Town streets" wet, by day and
//     at night (road_wet.png): the wet roads, pavements and kerbs, and the
//     puddles, tinted by the lights near them (a shop lit up with an
//     arcade cabinet glowing pink at its door), all from the export.
//   MODE=times: step 10j4 part 2, "Town streets" at dawn, day, dusk and
//     night (road_times.png), each read back from its own file (the
//     dusk export and the three beside it): the sky and its glow from the
//     file's design, the light and the lamps' pools baked in.
//   MODE=banked: banked curves (road_banked.png): a four-lane road banked
//     12 degrees and climbing, on the land and on a bridge, from the
//     driver's seat and from beside it, all nine cars on its lanes
//     leaning as its exported `bank` says.
//   MODE=tunnels: road tunnels (road_tunnels.png): a two-lane one curving
//     and falling under flat land (concrete mouths, amber lamps) and a
//     four-lane one banked through a hill (cut rock, white lamps), from
//     the driver's seat and from outside.
//   MODE=slips: slip roads on curves (road_slips.png): an off-ramp out of
//     a banked climbing bend, one off a curved bridge.
//   MODE=viaduct: a long viaduct by night and day (road_viaduct.png).
//   MODE=hillbends: the hill inside bends that fall, climb and lean
//     (road_hill_bends.png).
//   MODE=murals: murals on their walls (road_murals.png): outside a
//     hairpin, along a straight, on a wall below the road.
//   MODE=murals_far: a world's tile and its far version (road_murals_far.png)
//   MODE=mountain: mountain roads (road_mountain.png): one cut into a
//     hillside, and three legs above one another.
//   MODE=forks: roads splitting and running together (road_forks.png).
//   MODE=example: packages/room_kit/example/race_roads.dart
//     (road_example.png).
//   MODE=jumps: crests and jumps (road_jumps.png).
//   MODE=hairpins: banked hairpins on a slope (road_hairpins.png).
//   MODE=mountainlooks: the same in every look: rock, walls and earth,
//     snow, rain, night, realistic (road_mountain_looks.png).
//   MODE=all: every sheet.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/road_sheet_test.dart --dart-define=OUT=/some/dir \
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

import '../../../packages/room_kit/example/race_roads.dart';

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

/// The area's .glb, read back: its node and its roads' game data.
Future<(Node, List<Map>)> _area(RoomDesign d, String name) async {
  final glb = exportRoomGlb(d);
  final ex = _json(glb)['extras']! as Map;
  final node = (await loadGltfModel(glb, name: name)).node;
  return (node, ((ex['roads'] as List?) ?? const []).cast<Map>());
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

/// A car of [body] on lane [lane] (its exported data), [f] of the way
/// along the stretch where it is its full width (`full`), facing the way
/// its traffic goes.
Future<Node> _onLane(Map lane, double f, String body, int paint) async {
  final pts = (lane['points'] as List).cast<List>();
  final ss = (lane['s'] as List).cast<num>();
  final full = (lane['full'] as List?)?.cast<num>();
  var lo = 0, hi = pts.length - 2;
  if (full != null) {
    final a = ss.indexWhere((v) => v == full[0]);
    final b = ss.indexWhere((v) => v == full[1]);
    lo = math.min(a, b).clamp(0, pts.length - 2);
    hi = math.max(a, b).clamp(0, pts.length - 2);
  }
  final k = (lo + (hi - lo) * f).round().clamp(0, pts.length - 2);
  final a = _v(pts[k]), b = _v(pts[k + 1]);
  final yaw = math.atan2(b.x - a.x, b.z - a.z) * 180 / math.pi;
  return _car(body, pts[k], yaw, paint: paint);
}

Scene _scene(RoomDesign d) => Scene(
  sky: d.sky,
  ambient: 0xFFB0B4BC,
  sunDirection: Vector3(-0.4, -1, -0.3),
  fogColor: d.sky,
  fogNear: 90,
  fogFar: 260,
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
      const RenderOptions(drawDistance: 220),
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

/// A flat 100 m area of grass with [streets] on it.
RoomDesign _with(List<RoomStreet> streets) {
  const d = RoomDesign(
    name: 'roads',
    width: 200,
    depth: 200,
    floor: 'phGrass',
    outdoor: true,
  );
  return d.copyWith(terrain: () => RoomTerrain.flat(d), streets: streets);
}

/// A road laid in [pieces] from the middle of the area's front edge,
/// heading back (+Z): [forward] + [backward] lanes [lane] m wide, a
/// [median].
RoomStreet _road(
  List<RoadPiece> pieces, {
  int forward = 1,
  int backward = 1,
  double lane = 3.0,
  double median = 0,
  double walk = 2.5,
  StreetStyle style = StreetStyle.town,
  StreetLine centre = StreetLine.dashed,
  bool edges = false,
  DriveSide drive = DriveSide.right,
  (int, int) start = (100, 50),
}) => RoomStreet(
  id: 'r',
  points: [start],
  walk: walk,
  style: style,
  centre: centre,
  edges: edges,
  drive: drive,
  pieces: pieces,
).withLanes(forward: forward, backward: backward, lane: lane, median: median);

Map _laneOf(List<Map> roads, String id) => roads
    .expand((r) => (r['lanes'] as List).cast<Map>())
    .firstWhere((l) => l['id'] == id);

/// Where a car is [f] of the way along lane [lane] of the export: the
/// point, the way it drives (level or climbing) and its road's bank as it
/// drives it (degrees; its right the lower over 0), all as a game reads
/// them.
(Vector3, Vector3, double) _place(List<Map> roads, Map lane, double f) {
  final pts = (lane['points'] as List).cast<List>();
  final k = ((pts.length - 2) * f).round();
  final a = _v(pts[k]), b = _v(pts[k + 1]);
  final road = roads.firstWhere((r) => r['id'] == lane['street']);
  var bank = 0.0;
  if (road['bank'] case final Map m) {
    final at = ((lane['s'] as List)[k] as num).toDouble();
    final ss = (m['s'] as List).cast<num>();
    final i = ss.indexWhere((v) => v >= at - 1e-6);
    bank = ((m['degrees'] as List)[i < 0 ? ss.length - 1 : i] as num)
        .toDouble();
    if (lane['direction'] == 'backward') bank = -bank;
  }
  return (a, (b - a)..normalize(), bank);
}

/// The car's own up there: square to its way, leaning with the road.
Vector3 _upAt(Vector3 way, double bank) {
  final right = way.cross(Vector3(0, 1, 0))..normalize();
  final up = right.cross(way)..normalize();
  final t = bank * math.pi / 180;
  return (up * math.cos(t) + right * math.sin(t))..normalize();
}

/// Car [body] on lane [lane], leaning and climbing with its road.
Future<Node> _leaning(
  List<Map> roads,
  Map lane,
  double f,
  String body,
  int paint,
) async {
  final (at, way, bank) = _place(roads, lane, f);
  final n = await _car(body, [at.x, at.y, at.z], 0, paint: paint);
  final yaw = math.atan2(way.x, way.z);
  final pitch = -math.asin(way.y.clamp(-1.0, 1.0));
  n.rotation =
      Quaternion.axisAngle(Vector3(0, 1, 0), yaw) *
      Quaternion.axisAngle(Vector3(1, 0, 0), pitch) *
      Quaternion.axisAngle(Vector3(0, 0, 1), bank * math.pi / 180);
  return n;
}

/// The view from the driver's seat of a car there (its eyes 1.15 m up).
Camera _seat(List<Map> roads, Map lane, double f, {double fov = 62}) {
  final (at, way, bank) = _place(roads, lane, f);
  final eye = at + _upAt(way, bank) * 1.15;
  return _look(eye, eye + way * 10 - Vector3(0, 0.35, 0), fov);
}

/// Over a picture from [cam], from the export: each lane's middle line
/// (forward lanes cyan, backward lanes orange) with an arrow the way it
/// drives, and the roads' ends (white: open, green: joins another
/// street).
void _overlay(ui.Canvas c, Camera cam, List<Map> roads, double w, double h) {
  ui.Offset? p(List q) => _project(cam, _v(q), w, h);
  ui.Paint pen(int colour, double width) => ui.Paint()
    ..color = ui.Color(colour)
    ..strokeWidth = width
    ..style = ui.PaintingStyle.stroke;
  for (final r in roads) {
    for (final l in (r['lanes'] as List).cast<Map>()) {
      final colour = l['direction'] == 'forward' ? 0xCC30E0F0 : 0xCCF0A030;
      final pts = (l['points'] as List).cast<List>();
      final path = ui.Path();
      for (final (i, q) in pts.indexed) {
        final o = p(q);
        if (o == null) continue;
        i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
      }
      c.drawPath(path, pen(colour, 2));
      for (var i = 4; i + 1 < pts.length; i += 10) {
        final a = p(pts[i]), b = p(pts[i + 1]);
        if (a == null || b == null) continue;
        final dir = (b - a) / (b - a).distance;
        final n = ui.Offset(-dir.dy, dir.dx);
        c.drawPath(
          ui.Path()
            ..moveTo(b.dx + dir.dx * 6, b.dy + dir.dy * 6)
            ..lineTo(b.dx - dir.dx * 4 + n.dx * 5, b.dy - dir.dy * 4 + n.dy * 5)
            ..lineTo(b.dx - dir.dx * 4 - n.dx * 5, b.dy - dir.dy * 4 - n.dy * 5)
            ..close(),
          ui.Paint()..color = ui.Color(colour | 0xFF000000),
        );
      }
    }
    for (final e in (r['ends'] as List).cast<Map>()) {
      final o = p(e['position'] as List);
      if (o == null) continue;
      c.drawCircle(o, 7, pen(e['open'] == true ? 0xFFFFFFFF : 0xFF40E060, 3));
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    await _fonts();
  });
  bool on(String m) => _mode == 'all' || _mode == m;

  test('pieces sheet', skip: !on('pieces'), () async {
    RoomStreet highway(
      List<RoadPiece> pieces, {
      int lanes = 2,
      double median = 3,
    }) => _road(
      pieces,
      forward: lanes,
      backward: lanes,
      lane: 3.5,
      median: median,
      walk: 0,
      style: StreetStyle.plain,
      centre: StreetLine.none,
      edges: true,
    );
    final cells = <(String, RoomStreet)>[
      (
        'Two-lane town street: 3 m lanes, pavements',
        _road([const RoadPiece(length: 40)]),
      ),
      (
        'Four-lane road: 2 + 2, 3.25 m lanes',
        _road(
          [const RoadPiece(length: 40)],
          forward: 2,
          backward: 2,
          lane: 3.25,
        ),
      ),
      (
        'Six-lane road: 3 + 3, plain style, edge lines',
        _road(
          [const RoadPiece(length: 40)],
          forward: 3,
          backward: 3,
          lane: 3.25,
          style: StreetStyle.plain,
          edges: true,
        ),
      ),
      (
        'One-way road: 2 lanes',
        _road(
          [const RoadPiece(length: 40)],
          forward: 2,
          backward: 0,
          lane: 3.25,
        ),
      ),
      (
        'Divided highway: 2 + 2, 3.5 m lanes, 3 m median',
        highway([const RoadPiece(length: 40)]),
      ),
      (
        'Divided highway: 4 + 4, 4 m median',
        highway([const RoadPiece(length: 40)], lanes: 4, median: 4),
      ),
      (
        'Curve right 45°, 30 m radius: four-lane road',
        _road(
          [
            const RoadPiece(length: 10),
            const RoadPiece(kind: RoadPieceKind.curve, radius: 30, angle: 45),
            const RoadPiece(length: 10),
          ],
          forward: 2,
          backward: 2,
          lane: 3.25,
        ),
      ),
      (
        'Curve left 90°, 40 m radius: divided highway',
        highway([
          const RoadPiece(length: 6),
          const RoadPiece(kind: RoadPieceKind.curve, radius: 40, angle: -90),
          const RoadPiece(length: 6),
        ]),
      ),
      (
        'Lane change: 1 + 1 to 2 + 2 over 40 m',
        _road([
          const RoadPiece(length: 12),
          const RoadPiece(length: 40, forward: 2, backward: 2),
          const RoadPiece(length: 12),
        ], lane: 3.25),
      ),
      (
        'Lane drop: highway 3 + 3 to 2 + 2 (outer lanes merge)',
        highway([
          const RoadPiece(length: 10),
          const RoadPiece(length: 50, forward: 2, backward: 2),
          const RoadPiece(length: 10),
        ], lanes: 3),
      ),
      (
        'Median opens: 2 + 2 undivided to a divided highway',
        _road(
          [
            const RoadPiece(length: 12),
            const RoadPiece(length: 40, median: 4),
            const RoadPiece(length: 12),
          ],
          forward: 2,
          backward: 2,
          lane: 3.5,
          walk: 0,
          style: StreetStyle.plain,
          centre: StreetLine.double,
          edges: true,
        ),
      ),
      (
        'Left-hand traffic: four-lane road (cars keep left)',
        _road(
          [const RoadPiece(length: 40)],
          forward: 2,
          backward: 2,
          lane: 3.25,
          drive: DriveSide.left,
        ),
      ),
    ];
    const cw = 480.0, ch = 340.0, cols = 4, head = 40.0;
    final rows = (cells.length / cols).ceil();
    final w = cw * cols, h = head + (ch + 24) * rows;
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, h);
    _text(
      c,
      'Roads, step 1: each road and piece alone, read back from the area '
      'export; kei cars (3.4 m) placed on the exported lane lines, facing '
      'their traffic.',
      12,
      10,
      size: 18,
    );
    const bodies = ['hotHatch', 'keiVan', 'keiTruck', 'tallWagon'];
    for (final (i, (label, st)) in cells.indexed) {
      final d = _with([st]);
      final (node, roads) = await _area(d, 'p$i');
      final s = _scene(d)..root.add(node);
      final lanes = (roads.first['lanes'] as List).cast<Map>();
      for (final (k, l) in lanes.indexed) {
        s.root.add(
          await _onLane(
            l,
            const [0.3, 0.75, 0.55, 0.1][k % 4],
            bodies[k % 4],
            k,
          ),
        );
      }
      // (From behind its right side, over its middle.)
      final net = streetNetOf(d);
      final mid = net.length(0) / 2;
      final (mx, mz, fx, fz) = net.frameAt(0, mid);
      final half = net.maxHalf(0);
      final target = Vector3(mx, 0, mz);
      final from =
          target +
          Vector3(-fz, 0, fx) * (half + 14) +
          Vector3(fx, 0, fz) * (-16) +
          Vector3(0, 10 + half * 0.6, 0);
      final x = (i % cols) * cw, y = head + (i ~/ cols) * (ch + 24);
      final img = await _shot(s, _look(from, target, 55), cw - 8, ch);
      c.drawImage(img, ui.Offset(x + 4, y + 20), ui.Paint());
      _text(c, label, x + 6, y + 2, width: cw - 12);
    }
    await _save(rec, w, h, 'road_pieces.png');
  });

  test('network sheet', skip: !on('network'), () async {
    final d = roadSample;
    final (node, roads) = await _area(d, 'network');
    final s = _scene(d)..root.add(node);
    // Cars on the lanes.
    const bodies = ['hotHatch', 'keiVan', 'keiTruck', 'tallWagon', 'roadster'];
    var k = 0;
    for (final r in roads) {
      for (final l in (r['lanes'] as List).cast<Map>()) {
        for (final f in const [0.25, 0.7]) {
          s.root.add(await _onLane(l, f, bodies[k % bodies.length], k));
          k++;
        }
      }
    }
    const w = 1400.0, h = 1400.0;
    final cam = Camera(yaw: 0, pitch: -math.pi / 2 + 1e-4, fov: 44, near: 1)
      ..position = Vector3(0, 125, 0.0);
    const vh = 460.0;
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, h + vh + 190);
    final img = await _shot(s, cam, w, h);
    c.drawImage(img, const ui.Offset(0, 0), ui.Paint());
    _overlay(c, cam, roads, w, h);
    _text(
      c,
      'The sample "Road network" from above (100 m square), read back from '
      'its export: a divided highway (2 + 2, a lane added each way, a '
      'curve, a lane dropped), a four-lane main road curving into a '
      'two-lane street, a town street joining it. Lines over it are the '
      'exported lanes (cyan forward, orange backward, arrows the way '
      'traffic drives); circles are road ends (white open for joining '
      'another area, green joining a street).',
      12,
      h + 8,
      width: w - 24,
      size: 15,
    );
    // Two views from the road.
    Camera behind(Map lane, double f, {double back = 9, double up = 3}) {
      final pts = (lane['points'] as List).cast<List>();
      final k = ((pts.length - 2) * f).round();
      final a = _v(pts[k]), b = _v(pts[k + 1]);
      final dir = (b - a)..y = 0;
      dir.normalize();
      final from = a - dir * back + Vector3(0, up, 0);
      return _look(from, a + dir * 12 + Vector3(0, 0.8, 0), 60);
    }

    Map lane(String id) => roads
        .expand((r) => (r['lanes'] as List).cast<Map>())
        .firstWhere((l) => l['id'] == id);
    final views = [
      (
        'On the highway: the lane added, before the curve',
        behind(lane('hw_f1'), 0.2),
      ),
      (
        'On the main road, coming round to where it narrows',
        behind(lane('main_f0'), 0.35),
      ),
    ];
    for (final (i, (label, cam)) in views.indexed) {
      final x = i * w / 2;
      final im = await _shot(s, cam, w / 2 - 8, vh);
      c.drawImage(im, ui.Offset(x + 4, h + 100 + 20), ui.Paint());
      _text(c, label, x + 6, h + 100, width: w / 2 - 12);
    }
    await _save(rec, w, h + vh + 190, 'road_network.png');
  });

  test('bridges sheet', skip: !on('bridges'), () async {
    RoomStreet highway(List<RoadPiece> pieces, {String id = 'r'}) => RoomStreet(
      id: id,
      points: const [(100, 4)],
      walk: 0,
      kerb: 0.15,
      style: StreetStyle.plain,
      centre: StreetLine.none,
      edges: true,
      crossings: false,
      pieces: pieces,
    ).withLanes(forward: 2, backward: 2, lane: 3.5, median: 3);
    RoomStreet slip(String id, double at, SlipKind kind, List<RoadPiece> p) =>
        RoomStreet(
          id: id,
          points: const [(100, 100)],
          walk: 0,
          kerb: 0.15,
          style: StreetStyle.plain,
          centre: StreetLine.none,
          edges: true,
          crossings: false,
          slip: RoadSlip(street: 'r', at: at, kind: kind),
          pieces: p,
        ).withLanes(forward: 1, backward: 0, lane: 3.75);
    // (A dip 4 m deep and about 16 m across, left to right.)
    RoomDesign dip(List<RoomStreet> streets) {
      final d = _with(streets);
      final t = RoomTerrain.flat(d);
      for (var k = 0; k < t.nz; k++) {
        final z = k * RoomTerrain.spacing - d.depthM / 2;
        final v = -4 * math.exp(-math.pow(z / 7, 4).toDouble());
        for (var i = 0; i < t.nx; i++) {
          t.heights[k * t.nx + i] = v;
        }
      }
      return d.copyWith(terrain: () => t);
    }

    final cells = <(String, RoomDesign, double)>[
      (
        'Ramp: a two-lane road climbs 3 m on an embankment and comes down',
        _with([
          _road(
            [
              const RoadPiece(length: 12),
              const RoadPiece(length: 30, rise: 3),
              const RoadPiece(length: 12),
              const RoadPiece(length: 30, rise: -3),
              const RoadPiece(length: 10),
            ],
            start: (100, 4),
          ),
        ]),
        0.5,
      ),
      (
        'Cutting: a four-lane road drops 3 m below the land and climbs out',
        _with([
          _road(
            [
              const RoadPiece(length: 12),
              const RoadPiece(length: 30, rise: -3),
              const RoadPiece(length: 12),
              const RoadPiece(length: 30, rise: 3),
              const RoadPiece(length: 10),
            ],
            forward: 2,
            backward: 2,
            lane: 3.25,
            start: (100, 4),
          ),
        ]),
        0.5,
      ),
      (
        'Bridge over a dip 4 m deep: deck, parapets, piers; the land left '
            'as it is under it',
        dip([
          _road(
            [
              const RoadPiece(length: 32),
              const RoadPiece(length: 30, bridge: true),
              const RoadPiece(length: 32),
            ],
            start: (100, 4),
          ),
        ]),
        0.5,
      ),
      (
        'Overpass: a two-lane road climbs 4.3 m and bridges a four-lane '
            'road dipping 1.5 m (5.2 m clear under it)',
        _with([
          _road(
            [
              const RoadPiece(length: 32.5, rise: 4.3),
              const RoadPiece(length: 30, bridge: true),
              const RoadPiece(length: 32.5, rise: -4.3),
            ],
            start: (100, 4),
          ),
          _road(
            [
              const RoadPiece(length: 25),
              const RoadPiece(length: 15, rise: -1.5),
              const RoadPiece(length: 19.5),
              const RoadPiece(length: 15, rise: 1.5),
              const RoadPiece(length: 25),
            ],
            forward: 2,
            backward: 2,
            lane: 3.25,
            walk: 0,
            style: StreetStyle.plain,
            start: (0, 100),
          ).copyWith(id: 'low', heading: 90),
        ]),
        0.5,
      ),
      (
        'Off-ramp: a lane leaves the highway\'s outer lane and curves away',
        _with([
          highway([const RoadPiece(length: 95)]),
          slip('off', 20, SlipKind.off, const [
            RoadPiece(kind: RoadPieceKind.curve, radius: 50, angle: 15),
            RoadPiece(length: 15),
            RoadPiece(kind: RoadPieceKind.curve, radius: 50, angle: -15),
            RoadPiece(length: 20),
          ]),
        ]),
        0.45,
      ),
      (
        'On-ramp: a lane curves in and merges into the highway\'s outer lane',
        _with([
          highway([const RoadPiece(length: 95)]),
          slip('on', 75, SlipKind.on, const [
            RoadPiece(kind: RoadPieceKind.curve, radius: 50, angle: -15),
            RoadPiece(length: 15),
            RoadPiece(kind: RoadPieceKind.curve, radius: 50, angle: 15),
            RoadPiece(length: 20),
          ]),
        ]),
        0.55,
      ),
    ];
    const cw = 640.0, ch = 400.0, cols = 3, head = 40.0;
    final rows = (cells.length / cols).ceil();
    final w = cw * cols, h = head + (ch + 24) * rows;
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, h);
    _text(
      c,
      'Roads, step 2: ramps, bridges and slip roads, each alone, read back '
      'from the area export; kei cars (3.4 m) on the exported lane lines '
      '(at their exported heights), facing their traffic.',
      12,
      10,
      size: 18,
    );
    const bodies = ['hotHatch', 'keiVan', 'keiTruck', 'tallWagon'];
    for (final (i, (label, d, at)) in cells.indexed) {
      final (node, roads) = await _area(d, 'b$i');
      final s = _scene(d)..root.add(node);
      var k = 0;
      for (final r in roads) {
        for (final l in (r['lanes'] as List).cast<Map>()) {
          for (final f in r['slip'] != null ? [0.2, 0.75] : [0.15, 0.6]) {
            s.root.add(await _onLane(l, f, bodies[k % 4], k));
            k++;
          }
        }
      }
      // (From the right of the first road, a little behind its middle.)
      final net = streetNetOf(d);
      final mid = net.length(0) * at;
      final (mx, mz, fx, fz) = net.frameAt(0, mid);
      final top = streetSurfaceAt(d, net, 0, mid);
      final target = Vector3(mx, top - 1, mz);
      // (Low from the side for the bridge over a dip, to see under it.)
      final low = i == 2;
      final from =
          target +
          Vector3(-fz, 0, fx) * (low ? 34 : 30) +
          Vector3(fx, 0, fz) * (low ? -6 : -22) +
          Vector3(0, low ? 3 : 13, 0);
      final x = (i % cols) * cw, y = head + (i ~/ cols) * (ch + 24);
      final img = await _shot(s, _look(from, target, 55), cw - 8, ch);
      c.drawImage(img, ui.Offset(x + 4, y + 20), ui.Paint());
      _text(c, label, x + 6, y + 2, width: cw - 12);
    }
    await _save(rec, w, h, 'road_bridges.png');
  });

  test('banked sheet', skip: !on('banked'), () async {
    const w = 1400.0, vh = 620.0;
    final d = _with([
      _road(
        const [
          RoadPiece(length: 14),
          RoadPiece(
            kind: RoadPieceKind.curve,
            radius: 36,
            angle: 80,
            bank: 12,
            rise: 3,
          ),
          RoadPiece(length: 8),
          RoadPiece(
            kind: RoadPieceKind.curve,
            radius: 30,
            angle: -75,
            bank: 10,
            bridge: true,
          ),
          RoadPiece(length: 10),
        ],
        forward: 2,
        backward: 2,
        lane: 3.5,
        walk: 0,
        style: StreetStyle.plain,
        centre: StreetLine.double,
        edges: true,
        start: (176, 6),
      ).copyWith(rails: StreetRails.both),
    ]);
    final (node, roads) = await _area(d, 'banked');
    final s = _scene(d)..root.add(node);
    var k = 0;
    for (final (id, f) in const [
      ('r_f0', 0.3),
      ('r_f1', 0.42),
      ('r_f0', 0.62),
      ('r_f1', 0.8),
      ('r_b0', 0.12),
      ('r_b1', 0.3),
      ('r_b0', 0.52),
      ('r_b1', 0.66),
      ('r_b0', 0.85),
    ]) {
      final lane = _laneOf(roads, id);
      s.root.add(await _leaning(roads, lane, f, carBodies[k].id, k));
      k++;
    }
    final views = [
      (
        'Coming into the bank, from the driver\'s seat',
        _seat(roads, _laneOf(roads, 'r_f0'), 0.16),
      ),
      (
        'On the banked bridge, from the driver\'s seat',
        _seat(roads, _laneOf(roads, 'r_f1'), 0.62),
      ),
      (
        'From beside it: the land, the bridge and the rails lean with it',
        _look(Vector3(44, 13, 22), Vector3(8, 1, 6), 60),
      ),
    ];
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, (vh + 34) * views.length);
    for (final (i, (label, cam)) in views.indexed) {
      final y = i * (vh + 34);
      _text(c, label, 10, y + 8, size: 17);
      c.drawImage(await _shot(s, cam, w, vh), ui.Offset(0, y + 34), ui.Paint());
    }
    await _save(rec, w, (vh + 34) * views.length, 'road_banked.png');
  });

  test('tunnels sheet', skip: !on('tunnels'), () async {
    const w = 1400.0, vh = 560.0;
    final flat = _with([
      _road(
        const [
          RoadPiece(length: 16),
          RoadPiece(
            kind: RoadPieceKind.curve,
            radius: 34,
            angle: 60,
            tunnel: true,
            rise: -2.2,
          ),
          RoadPiece(
            kind: RoadPieceKind.curve,
            radius: 34,
            angle: -40,
            tunnel: true,
            rise: 1.6,
          ),
          RoadPiece(length: 14),
        ],
        lane: 3.5,
        walk: 0,
        centre: StreetLine.double,
        edges: true,
        start: (150, 14),
      ),
    ]);
    // (A hill 13 m high across the middle.)
    final base = _with([
      _road(
        const [
          RoadPiece(length: 14),
          RoadPiece(
            kind: RoadPieceKind.curve,
            radius: 55,
            angle: 65,
            bank: 7,
            tunnel: true,
          ),
          RoadPiece(length: 14),
        ],
        forward: 2,
        backward: 2,
        lane: 3.5,
        walk: 0,
        style: StreetStyle.plain,
        centre: StreetLine.double,
        edges: true,
        start: (166, 6),
      ).copyWith(
        tunnel: const TunnelLook(
          mouth: TunnelMouth.rock,
          light: TunnelLight.white,
        ),
      ),
    ]);
    final t = RoomTerrain.flat(base);
    for (var k = 0; k < t.nz; k++) {
      for (var i = 0; i < t.nx; i++) {
        final x = i * RoomTerrain.spacing - 50 - 14;
        final z = k * RoomTerrain.spacing - 50 + 2;
        final r = (x * x / 900 + z * z / 420);
        t.heights[k * t.nx + i] = 13 * math.exp(-r * r);
      }
    }
    final hill = base.copyWith(terrain: () => t);
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, (vh + 34) * 4);
    var row = 0;
    for (final (name, d, eyes, from, to) in [
      (
        'Two lanes, curving and falling under flat land: concrete mouth, '
            'amber lamps',
        flat,
        const [('r_f0', 0.0), ('r_f0', 0.34)],
        Vector3(38, 15, -48),
        Vector3(14, 1, -14),
      ),
      (
        'Four lanes, banked, through a hill: cut rock mouth, white lamps',
        hill,
        const [('r_f1', 0.0), ('r_f1', 0.32)],
        Vector3(52, 20, -58),
        Vector3(20, 3, -14),
      ),
    ]) {
      final (node, roads) = await _area(d, 'tunnel$row');
      final s = _scene(d)..root.add(node);
      var k = 0;
      for (final l in (roads.single['lanes'] as List).cast<Map>()) {
        for (final f in const [0.14, 0.47, 0.8]) {
          s.root.add(await _leaning(roads, l, f, carBodies[k % 9].id, k));
          k++;
        }
      }
      _text(c, name, 10, row * (vh + 34) + 8, size: 17);
      for (final (i, (id, f)) in eyes.indexed) {
        c.drawImage(
          await _shot(s, _seat(roads, _laneOf(roads, id), f), w / 2 - 4, vh),
          ui.Offset(i * w / 2 + 2, row * (vh + 34) + 34),
          ui.Paint(),
        );
      }
      row++;
      _text(c, 'The same from outside', 10, row * (vh + 34) + 8, size: 17);
      c.drawImage(
        await _shot(s, _look(from, to, 58), w, vh),
        ui.Offset(0, row * (vh + 34) + 34),
        ui.Paint(),
      );
      row++;
    }
    await _save(rec, w, (vh + 34) * 4, 'road_tunnels.png');
  });

  test('slip roads on curves sheet', skip: !on('slips'), () async {
    const w = 1400.0, vh = 560.0;
    RoomStreet host(List<RoadPiece> pieces, [int x = 166]) => _road(
      pieces,
      forward: 2,
      backward: 2,
      lane: 3.5,
      walk: 0,
      style: StreetStyle.plain,
      centre: StreetLine.double,
      edges: true,
      start: (x, 6),
    );
    RoomStreet slip(double at, double beside, List<RoadPiece> pieces) =>
        RoomStreet(
          id: 'off',
          points: const [(10, 10)],
          pieces: pieces,
          walk: 0,
          crossings: false,
          style: StreetStyle.plain,
          edges: true,
          slip: RoadSlip(street: 'r', at: at, beside: beside),
        ).withLanes(forward: 1, backward: 0, lane: 3.5);
    const bend = RoadPieceKind.curve;
    final bank = _with([
      host(const [
        RoadPiece(length: 14),
        RoadPiece(kind: bend, radius: 60, angle: -90, bank: 8, rise: 3),
        RoadPiece(length: 10),
      ], 60),
      slip(26, 26, const [
        RoadPiece(kind: bend, radius: 40, angle: 50, rise: -2.5),
        RoadPiece(length: 12),
      ]),
    ]);
    final deck = _with([
      host(const [
        RoadPiece(length: 34, rise: 4.4),
        RoadPiece(kind: bend, radius: 60, angle: 60, bridge: true),
        RoadPiece(length: 34, rise: -4.4),
      ]),
      slip(40, 26, const [
            RoadPiece(kind: bend, radius: 45, angle: -40, bridge: true),
            RoadPiece(length: 34, rise: -4.4),
          ])
          .copyWith(
            slip: () => const RoadSlip(
              street: 'r',
              at: 40,
              beside: 26,
              right: false,
              kind: SlipKind.on,
            ),
          )
          .withLanes(forward: 0, backward: 1, lane: 3.5),
    ]);
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, (vh + 34) * 4);
    var row = 0;
    for (final (name, d, lane, eyes, from, to) in [
      (
        'An off-ramp out of a banked, climbing bend',
        bank,
        'r_f1',
        const [0.18, 0.4],
        Vector3(-52, 26, -36),
        Vector3(-10, 2, -14),
      ),
      (
        'An on-ramp joining a curved bridge',
        deck,
        'off_b0',
        const [0.36, 0.62],
        Vector3(60, 24, -44),
        Vector3(28, 4, -2),
      ),
    ]) {
      final (node, roads) = await _area(d, 'slip$row');
      final s = _scene(d)..root.add(node);
      var k = 0;
      for (final l in roads.expand((r) => (r['lanes'] as List).cast<Map>())) {
        for (final f in const [0.3, 0.75]) {
          s.root.add(await _leaning(roads, l, f, carBodies[k % 9].id, k));
          k++;
        }
      }
      _text(c, name, 10, row * (vh + 34) + 8, size: 17);
      for (final (i, f) in eyes.indexed) {
        c.drawImage(
          await _shot(s, _seat(roads, _laneOf(roads, lane), f), w / 2 - 4, vh),
          ui.Offset(i * w / 2 + 2, row * (vh + 34) + 34),
          ui.Paint(),
        );
      }
      row++;
      _text(c, 'The same from above', 10, row * (vh + 34) + 8, size: 17);
      c.drawImage(
        await _shot(s, _look(from, to, 58), w, vh),
        ui.Offset(0, row * (vh + 34) + 34),
        ui.Paint(),
      );
      row++;
    }
    await _save(rec, w, (vh + 34) * 4, 'road_slips.png');
  });

  test('viaduct sheet', skip: !on('viaduct'), () async {
    const w = 1400.0, vh = 560.0;
    const g = RoomDesign(
      name: 'Viaduct',
      width: 300,
      depth: 300,
      floor: 'phGrass',
      outdoor: true,
    );
    const bend = RoadPieceKind.curve;
    final d = g.copyWith(
      terrain: () => RoomTerrain.flat(g),
      streets: [
        _road(
          const [
            RoadPiece(length: 40, rise: 6.4),
            RoadPiece(length: 30, bridge: true, rise: 1),
            RoadPiece(
              kind: bend,
              radius: 60,
              angle: -80,
              bank: 6,
              bridge: true,
            ),
            RoadPiece(length: 30, bridge: true),
          ],
          forward: 2,
          backward: 2,
          lane: 3.5,
          walk: 0,
          style: StreetStyle.plain,
          centre: StreetLine.double,
          edges: true,
          start: (90, 4),
        ).copyWith(viaduct: () => const ViaductLook()),
        _road(
          const [RoadPiece(length: 140)],
          forward: 1,
          backward: 1,
          lane: 3.5,
          walk: 1.5,
          start: (4, 118),
        ).copyWith(id: 'under', heading: 90),
      ],
    );
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, (vh + 34) * 3);
    for (final (row, (name, t)) in const [
      ('By night, from the driver\'s seat', DayTime.night),
      ('By day', DayTime.day),
    ].indexed) {
      final at = withTimeOfDay(d, t);
      final (node, roads) = await _area(at, 'viaduct$row');
      final s = _scene(at)..root.add(node);
      s.ambient = outdoorLight(at).$1;
      var k = 0;
      for (final l in roads.expand((r) => (r['lanes'] as List).cast<Map>())) {
        for (final f in const [0.42, 0.62, 0.8]) {
          s.root.add(await _leaning(roads, l, f, carBodies[k % 9].id, k));
          k++;
        }
      }
      _text(c, name, 10, row * (vh + 34) + 8, size: 17);
      for (final (i, cam) in [
        _seat(roads, _laneOf(roads, 'r_f1'), 0.34),
        row == 0
            ? _seat(roads, _laneOf(roads, 'under_f0'), 0.12)
            : _look(Vector3(-62, 3, 6), Vector3(-10, 5, -14), 60),
      ].indexed) {
        c.drawImage(
          await _shot(s, cam, w / 2 - 4, vh),
          ui.Offset(i * w / 2 + 2, row * (vh + 34) + 34),
          ui.Paint(),
        );
      }
      if (row == 0) {
        _text(c, 'The whole of it', 10, 2 * (vh + 34) + 8, size: 17);
        c.drawImage(
          await _shot(
            s,
            _look(Vector3(-70, 34, 50), Vector3(-8, 3, -8), 58),
            w,
            vh,
          ),
          ui.Offset(0, 2 * (vh + 34) + 34),
          ui.Paint(),
        );
      }
    }
    await _save(rec, w, (vh + 34) * 3, 'road_viaduct.png');
  }, timeout: const Timeout(Duration(minutes: 10)));

  // The hill on the inside of bends that fall, climb and lean.
  test('hill bends sheet', skip: !on('hillbends'), () async {
    const w = 1400.0, vh = 460.0;
    final rows = [
      for (final (name, up, r, angle, rise, bank) in const [
        (
          'Rock, 30 m round, falling, banked',
          HillFace.rock,
          30.0,
          120.0,
          -4.4,
          8.0,
        ),
        (
          'Rock, a 17 m hairpin, climbing',
          HillFace.rock,
          17.0,
          180.0,
          4.3,
          9.0,
        ),
        (
          'A wall, 30 m round, falling, banked',
          HillFace.wall,
          30.0,
          120.0,
          -4.4,
          8.0,
        ),
        (
          'Steep earth, 30 m round, falling, banked',
          HillFace.earth,
          30.0,
          120.0,
          -4.4,
          8.0,
        ),
      ])
        (
          name,
          () {
            const g = RoomDesign(
              name: 'Bends',
              width: 360,
              depth: 360,
              floor: 'phGrass',
              outdoor: true,
            );
            final h = RoadHill(up: up, side: HillSide.right, high: 6);
            final straight = RoadPiece(
              length: 40,
              rise: rise.sign * 3,
              hill: h,
            );
            return g.copyWith(
              terrain: () => RoomTerrain.flat(g),
              streets: [
                _road(
                  [
                    straight,
                    RoadPiece(
                      kind: RoadPieceKind.curve,
                      radius: r,
                      angle: angle,
                      rise: rise,
                      bank: bank,
                      hill: h,
                    ),
                    straight,
                  ],
                  lane: 3.75,
                  walk: 0,
                  centre: StreetLine.double,
                  edges: true,
                  start: (180, 100),
                ),
              ],
            );
          }(),
        ),
    ];
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, (vh + 34) * rows.length);
    for (final (row, (name, d)) in rows.indexed) {
      final (node, roads) = await _area(d, 'bends$row');
      final s = _scene(d)..root.add(node);
      _text(c, name, 10, row * (vh + 34) + 8, size: 17);
      final net = streetNetOf(d);
      final (a, b) = net.pieceSpans(0)[1];
      final (x, z, fx, fz) = net.frameAt(0, (a + b) / 2);
      final y = streetSurfaceAt(d, net, 0, (a + b) / 2);
      c.drawImage(
        await _shot(
          s,
          _seat(roads, _laneOf(roads, 'r_f0'), 0.33),
          w / 2 - 4,
          vh,
        ),
        ui.Offset(2, row * (vh + 34) + 34),
        ui.Paint(),
      );
      // (From outside the bend, looking in at it.)
      c.drawImage(
        await _shot(
          s,
          _look(
            Vector3(x + fz * 30, y + 17, z - fx * 30),
            Vector3(x - fz * 6, y + 2, z + fx * 6),
            62,
          ),
          w / 2 - 4,
          vh,
        ),
        ui.Offset(w / 2 + 2, row * (vh + 34) + 34),
        ui.Paint(),
      );
    }
    await _save(rec, w, (vh + 34) * rows.length, 'road_hill_bends.png');
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('murals sheet', skip: !on('murals'), () async {
    const w = 1400.0, vh = 460.0;
    const g = RoomDesign(
      name: 'Murals',
      width: 360,
      depth: 360,
      floor: 'phGrass',
      outdoor: true,
    );
    const wall = HillFace.wall, bend = RoadPieceKind.curve;
    RoomDesign area(List<RoadPiece> pieces, List<RoadMural> murals) =>
        g.copyWith(
          terrain: () => RoomTerrain.flat(g),
          streets: [
            _road(
              pieces,
              lane: 3.75,
              walk: 0,
              centre: StreetLine.double,
              edges: true,
              start: (180, 60),
            ).copyWith(murals: murals),
          ],
        );
    const out = RoadHill(up: wall, side: HillSide.left, high: 8);
    const legs = RoadHill(
      up: wall,
      side: HillSide.right,
      high: 7,
      wallColour: 0xFF3E8C94,
    );
    const step = RoadHill(down: wall);
    final rows = [
      (
        'Outside a 17 m hairpin: an 8 m wall',
        area(
          const [
            RoadPiece(length: 40, rise: 3, hill: out),
            RoadPiece(
              kind: bend,
              radius: 17,
              angle: 180,
              rise: 3,
              bank: 8,
              hill: out,
            ),
            RoadPiece(length: 40, rise: 3, hill: out),
          ],
          const [
            RoadMural(44, 60, right: false, high: 5.5, art: MuralArt.sk8),
            RoadMural(
              62,
              80,
              right: false,
              high: 5.5,
              art: MuralArt.cats,
              colours: MuralColours.sunset,
            ),
          ],
        ),
        [(0.3, 0), (0.42, 0)],
      ),
      (
        'A straight leg: a painted wall',
        area(
          const [
            RoadPiece(length: 60, rise: 4, hill: legs),
            RoadPiece(length: 60, rise: 4, hill: legs),
          ],
          const [
            RoadMural(24, 44, high: 5, art: MuralArt.skater),
            RoadMural(48, 62, high: 4.5, art: MuralArt.zap),
            RoadMural(66, 84, high: 5, art: MuralArt.skyline),
            RoadMural(88, 104, high: 4, up: 0, art: MuralArt.flames),
          ],
        ),
        [(0.1, 0), (0.45, 0)],
      ),
      (
        'A step: the wall that holds the road up, from below',
        area(
          const [
            RoadPiece(length: 40, rise: 7, hill: step),
            RoadPiece(length: 60, hill: step),
            RoadPiece(length: 40, rise: -7, hill: step),
          ],
          const [
            RoadMural(42, 58, high: 5, art: MuralArt.bam),
            RoadMural(
              62,
              80,
              high: 5,
              art: MuralArt.stars,
              colours: MuralColours.sea,
            ),
            RoadMural(84, 98, high: 5, art: MuralArt.drips),
          ],
        ),
        [(0.5, 1), (0.36, 1)],
      ),
    ];
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, (vh + 34) * rows.length);
    for (final (row, (name, d, views)) in rows.indexed) {
      final (node, roads) = await _area(d, 'murals$row');
      final s = _scene(d)..root.add(node);
      _text(c, name, 10, row * (vh + 34) + 8, size: 17);
      final net = streetNetOf(d);
      for (final (i, (at, how)) in views.indexed) {
        final m = net.length(0) * at;
        final (x, z, fx, fz) = net.frameAt(0, m);
        final camera = how == 0
            ? _seat(roads, _laneOf(roads, 'r_f0'), at)
            // (On the ground below, a car's height up, looking along it.)
            : _look(
                Vector3(x - fz * 20 - fx * 8, 1.4, z + fx * 20 - fz * 8),
                Vector3(x + fx * 5, 3.6, z + fz * 5),
                62,
              );
        c.drawImage(
          await _shot(s, camera, w / 2 - 4, vh),
          ui.Offset(2 + i * w / 2, row * (vh + 34) + 34),
          ui.Paint(),
        );
      }
    }
    await _save(rec, w, (vh + 34) * rows.length, 'road_murals.png');
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('murals far sheet', skip: !on('murals_far'), () async {
    const w = 1400.0, vh = 460.0;
    const g = RoomDesign(
      name: 'Murals far',
      width: 384,
      depth: 384,
      floor: 'phGrass',
      outdoor: true,
    );
    const h = RoadHill(up: HillFace.wall, side: HillSide.right, high: 8);
    final d = g.copyWith(
      terrain: () => RoomTerrain.flat(g),
      streets: [
        _road(
          [
            const RoadPiece(length: 60, hill: h),
            RoadPiece(
              length: 70,
              hill: h.copyWith(wallColour: () => 0xFF3E8C94),
            ),
          ],
          lane: 3.75,
          walk: 0,
          edges: true,
          start: (200, 60),
        ).copyWith(
          murals: const [
            RoadMural(10, 28, high: 6, art: MuralArt.cats),
            RoadMural(36, 52, high: 6),
            RoadMural(70, 90, high: 6, art: MuralArt.skyline),
            RoadMural(98, 116, high: 6, art: MuralArt.flames),
          ],
        ),
      ],
    );
    final files = <String, Uint8List>{};
    final map = exportRoomWorld(
      d,
      times: const [],
      write: (path, bytes) => files[path] = bytes,
      read: (path) => files[path]!,
    );
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, (vh + 34) * 2);
    for (final (col, far) in const [(0, false), (1, true)]) {
      final s = _scene(d);
      if (!far) s.root.add((await _area(d, 'murals_near')).$1);
      for (final t in (map['tiles']! as List).cast<Map>()) {
        if (!far) break;
        final path = 'tiles/${t['id']}.far.glb';
        final n = (await loadGltfModel(files[path]!, name: path)).node;
        final [x, _, z] = (t['at'] as List).cast<num>();
        n.position = Vector3(x.toDouble(), 0, z.toDouble());
        s.root.add(n);
      }
      for (final (row, dist) in const [(0, 40.0), (1, 85.0)]) {
        _text(
          c,
          '${far ? 'Its far version' : 'In full'}, ${dist.round()} m off',
          10 + col * w / 2,
          row * (vh + 34) + 8,
          size: 17,
        );
        c.drawImage(
          await _shot(
            s,
            _look(
              Vector3(4 + dist, 6, -2),
              Vector3(4, 4, -2),
              row == 0 ? 80 : 60,
            ),
            w / 2 - 4,
            vh,
          ),
          ui.Offset(2 + col * w / 2, row * (vh + 34) + 34),
          ui.Paint(),
        );
      }
    }
    await _save(rec, w, (vh + 34) * 2, 'road_murals_far.png');
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('mountain roads sheet', skip: !on('mountain'), () async {
    const w = 1400.0, vh = 560.0;
    const bend = RoadPieceKind.curve;
    const g = RoomDesign(
      name: 'Mountain road',
      width: 400,
      depth: 400,
      floor: 'phGrass',
      outdoor: true,
    );
    // (A hillside, ribs and hollows along it.)
    final t = RoomTerrain.flat(g);
    for (var k = 0; k < t.nz; k++) {
      for (var i = 0; i < t.nx; i++) {
        final x = i * RoomTerrain.spacing - 100;
        final z = k * RoomTerrain.spacing - 100;
        t.heights[k * t.nx + i] =
            22 * (1 + math.sin((x / 62).clamp(-1.0, 1.0) * math.pi / 2)) +
            2.5 * math.sin(z / 14) +
            1.2 * math.sin((x + z) / 9);
      }
    }
    const h = RoadHill();
    final along = g.copyWith(
      terrain: () => t,
      streets: [
        _road(
          const [
            RoadPiece(length: 30, hill: h),
            RoadPiece(kind: bend, radius: 40, angle: 40, bank: 5, hill: h),
            RoadPiece(kind: bend, radius: 34, angle: -75, bank: 6, hill: h),
            RoadPiece(kind: bend, radius: 40, angle: 60, bank: 5, hill: h),
            RoadPiece(length: 40, hill: h),
          ],
          lane: 3.5,
          walk: 0,
          centre: StreetLine.double,
          edges: true,
          start: (200, 24),
        ),
      ],
    );
    const l = RoadHill(side: HillSide.left, high: 7);
    const r = RoadHill(side: HillSide.right, high: 7);
    final legs = g.copyWith(
      terrain: () => RoomTerrain.flat(g),
      streets: [
        _road(
          const [
            RoadPiece(length: 100, rise: 9, hill: l),
            RoadPiece(
              kind: bend,
              radius: 18,
              angle: -180,
              bank: 6,
              rise: 4,
              hill: h,
            ),
            RoadPiece(length: 90, rise: 8.5, hill: r),
            RoadPiece(
              kind: bend,
              radius: 18,
              angle: 180,
              bank: 6,
              rise: 4,
              hill: h,
            ),
            RoadPiece(
              length: 90,
              rise: 8,
              hill: RoadHill(side: HillSide.left, high: 6, up: HillFace.wall),
            ),
          ],
          lane: 3.75,
          walk: 0,
          centre: StreetLine.double,
          edges: true,
          start: (110, 90),
        ),
      ],
    );
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, (vh + 34) * 4);
    var row = 0;
    for (final (name, d, eyes, from, to) in [
      (
        'Cut into a hillside: rock on one side, rail and drop on the other',
        along,
        const [('r_f0', 0.3), ('r_f0', 0.62)],
        Vector3(-75, 34, -40),
        Vector3(0, 20, 5),
      ),
      (
        'Three legs above one another on flat land (rock; the top one a '
            'retaining wall)',
        legs,
        const [('r_f0', 0.08), ('r_f0', 0.9)],
        Vector3(-95, 48, -70),
        Vector3(-10, 10, 10),
      ),
    ]) {
      final (node, roads) = await _area(d, 'mountain$row');
      final s = _scene(d)..root.add(node);
      var k = 0;
      for (final l in roads.expand((r) => (r['lanes'] as List).cast<Map>())) {
        for (final f in const [0.2, 0.4, 0.55, 0.75]) {
          s.root.add(await _leaning(roads, l, f, carBodies[k % 9].id, k));
          k++;
        }
      }
      for (final f in (roads.first['faces'] as List).cast<Map>()) {
        final hs = (f['height'] as List).cast<num>();
        // ignore: avoid_print
        print(
          '${f['side']} ${f['where']} ${f['kind']} ${f['from']}..${f['to']} '
          'up to ${hs.reduce(math.max)}',
        );
      }
      _text(c, name, 10, row * (vh + 34) + 8, size: 17);
      for (final (i, (id, f)) in eyes.indexed) {
        c.drawImage(
          await _shot(s, _seat(roads, _laneOf(roads, id), f), w / 2 - 4, vh),
          ui.Offset(i * w / 2 + 2, row * (vh + 34) + 34),
          ui.Paint(),
        );
      }
      row++;
      c.drawImage(
        await _shot(s, _look(from, to, 58), w, vh),
        ui.Offset(0, row * (vh + 34) + 34),
        ui.Paint(),
      );
      row++;
    }
    await _save(rec, w, (vh + 34) * 4, 'road_mountain.png');
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('hairpins sheet', skip: !on('hairpins'), () async {
    const w = 1400.0, vh = 560.0;
    RoomDesign pass(int f, int b, double lane, double bank) {
      RoadPiece leg(HillSide side) =>
          RoadPiece(length: 70, rise: 6, hill: RoadHill(side: side, high: 6));
      RoadPiece bend(double angle) => RoadPiece(
        kind: RoadPieceKind.curve,
        radius: 15,
        angle: angle,
        bank: bank,
        rise: 4,
        hill: const RoadHill(),
      );
      return RoomDesign(
        name: 'Hairpins',
        width: 400,
        depth: 400,
        floor: 'phGrass',
        outdoor: true,
        streets: [
          _road(
            [
              leg(HillSide.left),
              bend(-180),
              leg(HillSide.right),
              bend(180),
              leg(HillSide.left),
            ],
            forward: f,
            backward: b,
            lane: lane,
            walk: 0,
            centre: StreetLine.double,
            edges: true,
            start: (140, 130),
          ),
        ],
      );
    }

    final rec = ui.PictureRecorder();
    final c = _start(rec, w, (vh + 34) * 4);
    var row = 0;
    for (final (name, d) in [
      ('Hairpins 15 m round, banked 9 degrees, 8 m wide', pass(1, 1, 4, 9)),
      ('The same, 14 m wide, banked 12', pass(2, 2, 3.5, 12)),
    ]) {
      final (node, roads) = await _area(d, 'hairpins$row');
      final s = _scene(d)..root.add(node);
      var k = 0;
      for (final l in roads.expand((r) => (r['lanes'] as List).cast<Map>())) {
        for (final f in const [0.12, 0.3, 0.5, 0.68, 0.9]) {
          s.root.add(await _leaning(roads, l, f, carBodies[k % 9].id, k));
          k++;
        }
      }
      _text(c, name, 10, row * (vh + 34) + 8, size: 17);
      for (final (i, f) in const [0.2, 0.61].indexed) {
        c.drawImage(
          await _shot(
            s,
            _seat(roads, _laneOf(roads, 'r_f0'), f),
            w / 2 - 4,
            vh,
          ),
          ui.Offset(i * w / 2 + 2, row * (vh + 34) + 34),
          ui.Paint(),
        );
      }
      row++;
      c.drawImage(
        await _shot(
          s,
          _look(Vector3(-88, 52, -30), Vector3(-6, 8, 8), 58),
          w,
          vh,
        ),
        ui.Offset(0, row * (vh + 34) + 34),
        ui.Paint(),
      );
      row++;
    }
    await _save(rec, w, (vh + 34) * 4, 'road_hairpins.png');
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('forks sheet', skip: !on('forks'), () async {
    const w = 1400.0, vh = 460.0;
    RoadPiece bend(double r, double a, double rise) =>
        RoadPiece(kind: RoadPieceKind.curve, radius: r, angle: a, rise: rise);
    RoomDesign fork(
      int f,
      int b,
      double lane, {
      ForkKind kind = ForkKind.split,
      double walk = 0,
      double median = 0,
    }) {
      final split = kind == ForkKind.split;
      return RoomDesign(
        name: 'Forks',
        width: 400,
        depth: 560,
        floor: 'phGrass',
        outdoor: true,
        streets: [
          _road(
            split
                ? [
                    const RoadPiece(length: 90, rise: 3),
                    bend(150, -30, 4),
                    const RoadPiece(length: 60),
                  ]
                : [
                    const RoadPiece(length: 60),
                    bend(150, 30, 4),
                    const RoadPiece(length: 90, rise: 3),
                  ],
            forward: f,
            backward: b,
            lane: lane,
            median: median,
            walk: walk,
            centre: StreetLine.double,
            edges: true,
            start: split ? (200, 40) : (160, 40),
          ),
          RoomStreet(
            id: 'fork',
            points: const [(0, 0)],
            walk: walk,
            centre: StreetLine.double,
            edges: true,
            crossings: false,
            fork: RoadFork(
              street: 'r',
              at: split ? 88 : 141,
              right: split,
              kind: kind,
            ),
            pieces: [
              bend(150, 30, split ? -1 : -4),
              const RoadPiece(length: 60, rise: -2),
            ],
          ).withLanes(
            forward: split ? f : b,
            backward: split ? b : f,
            lane: lane,
            median: median,
          ),
        ],
      );
    }

    // (The same up on a deck.)
    RoomDesign up(RoomDesign d, {ViaductLook? look}) => d.copyWith(
      streets: [
        for (final (k, st) in d.streets.indexed)
          st.copyWith(
            viaduct: () => look,
            pieces: [
              for (final (q, p) in st.pieces.indexed)
                k == 0 && q == 0
                    ? p.copyWith(length: 58, rise: 7)
                    : p.copyWith(bridge: true, rise: 0),
              if (k == 0) const RoadPiece(length: 10, bridge: true),
            ],
          ),
      ],
    );
    final rec = ui.PictureRecorder();
    final rows = [
      ('8 m, a lane each way', fork(1, 1, 4)),
      ('11 m, three lanes one way', fork(3, 0, 3.67)),
      ('14 m, two lanes each way, with pavements', fork(2, 2, 3.5, walk: 2.5)),
      ('22 m, three lanes each way', fork(3, 3, 3.5, median: 1)),
      (
        '14 m, two roads running into one',
        fork(2, 2, 3.5, kind: ForkKind.merge),
      ),
      ('14 m, up on a bridge', up(fork(2, 2, 3.5))),
      (
        '22 m, up on a viaduct',
        up(fork(3, 3, 3.5, median: 1), look: const ViaductLook()),
      ),
    ];
    final c = _start(rec, w, (vh + 34) * rows.length);
    for (final (row, (name, d)) in rows.indexed) {
      final (node, roads) = await _area(d, 'forks$row');
      final s = _scene(d)..root.add(node);
      final merge = row == 4;
      _text(c, name, 10, row * (vh + 34) + 8, size: 17);
      final from = merge ? _laneOf(roads, 'fork_b0') : _laneOf(roads, 'r_f0');
      final fork = roads.last['fork'] as Map;
      final nose = _v(fork['nose'] as List);
      c.drawImage(
        await _shot(s, _seat(roads, from, merge ? 0.72 : 0.42), w / 2 - 4, vh),
        ui.Offset(2, row * (vh + 34) + 34),
        ui.Paint(),
      );
      final back = merge ? 1.0 : -1.0;
      c.drawImage(
        await _shot(
          s,
          _look(
            nose + Vector3(0, 46, 52 * back),
            nose + Vector3(0, 0, 14 * back),
            50,
          ),
          w / 2 - 4,
          vh,
        ),
        ui.Offset(w / 2 + 2, row * (vh + 34) + 34),
        ui.Paint(),
      );
    }
    await _save(rec, w, (vh + 34) * rows.length, 'road_forks.png');
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('the race roads example', skip: !on('example'), () async {
    const w = 1400.0, vh = 460.0;
    final d = raceRoads();
    final (node, roads) = await _area(d, 'example');
    final s = _scene(d)..root.add(node);
    s.fogNear = 900;
    s.fogFar = 1000;
    for (final (k, (lane, f)) in const [
      ('pass_f0', 0.1),
      ('pass_f0', 0.36),
      ('pass_b0', 0.5),
      ('ridge_f0', 0.75),
      ('pass_b0', 0.12),
    ].indexed) {
      s.root.add(
        await _leaning(roads, _laneOf(roads, lane), f, carBodies[k].id, k),
      );
    }
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, vh * 3 + 34 * 3 + 200);
    _text(
      c,
      'The example: a pass with a banked hairpin, a jump and a fork',
      10,
      8,
      size: 17,
    );
    c.drawImage(
      await _shot(
        s,
        _look(Vector3(-120, 95, 95), Vector3(0, 0, 15), 52),
        w,
        vh + 200,
      ),
      const ui.Offset(0, 34),
      ui.Paint(),
    );
    for (final (k, (name, lane, f)) in const [
      ('Up to the hairpin', 'pass_f0', 0.2),
      ('Out of it, the drop on the right', 'pass_f0', 0.43),
      ('The fork', 'pass_f0', 0.54),
      ('The jump', 'pass_f0', 0.69),
    ].indexed) {
      final x = (k % 2) * w / 2 + 2, y = vh + 234 + (k ~/ 2) * (vh + 34);
      _text(c, name, x + 8, y + 8, size: 17);
      c.drawImage(
        await _shot(s, _seat(roads, _laneOf(roads, lane), f), w / 2 - 4, vh),
        ui.Offset(x, y + 34),
        ui.Paint(),
      );
    }
    await _save(rec, w, vh * 3 + 34 * 3 + 200, 'road_example.png');
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('crests and jumps sheet', skip: !on('jumps'), () async {
    const w = 1400.0, vh = 560.0;
    final d = RoomDesign(
      name: 'Jumps',
      width: 300,
      depth: 640,
      floor: 'phGrass',
      outdoor: true,
      streets: [
        _road(
          const [
            RoadPiece(length: 50),
            RoadPiece(length: 60, crest: RoadCrest(height: 3)),
            RoadPiece(length: 20),
            RoadPiece(length: 80, crest: RoadCrest.jump(height: 5)),
            RoadPiece(length: 80),
          ],
          forward: 1,
          backward: 1,
          lane: 4,
          walk: 0,
          centre: StreetLine.double,
          edges: true,
          start: (150, 20),
        ),
      ],
    );
    final (node, roads) = await _area(d, 'jumps');
    final s = _scene(d)..root.add(node);
    // (A car in the air every 0.15 s of its flight at 90 km/h.)
    final jump = (roads.single['crests'] as List)[1] as Map;
    final way = (jump['ways'] as List).single as Map;
    final flight = (way['flights'] as List).cast<Map>().firstWhere(
      (f) => f['speedKmh'] == 90,
    );
    final net = streetNetOf(d);
    final off = (flight['leaves'] as num).toDouble();
    final slope =
        (streetSurfaceAt(d, net, 0, off + 0.2) -
            streetSurfaceAt(d, net, 0, off - 0.2)) /
        0.4;
    final vh2 = 25 / math.sqrt(1 + slope * slope);
    for (var t = 0.0, k = 0; t < (flight['airtime'] as num); t += 0.3, k++) {
      final (x, z, fx, fz) = net.frameAt(0, off);
      final body = await _car(
        carBodies[k % 9].id,
        [
          x + fx * vh2 * t,
          streetSurfaceAt(d, net, 0, off) + slope * vh2 * t - 4.905 * t * t,
          z + fz * vh2 * t,
        ],
        0,
        paint: k,
      );
      s.root.add(body);
    }
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, (vh + 34) * 2);
    _text(
      c,
      'A crest, then a jump 5 m high: from the seat, and the flight at 90 km/h '
      '(${(flight['distance'] as num).round()} m, '
      '${(flight['airtime'] as num).toStringAsFixed(1)} s)',
      10,
      8,
      size: 17,
    );
    for (final (i, f) in const [0.08, 0.42].indexed) {
      c.drawImage(
        await _shot(s, _seat(roads, _laneOf(roads, 'r_f0'), f), w / 2 - 4, vh),
        ui.Offset(i * w / 2 + 2, 34),
        ui.Paint(),
      );
    }
    c.drawImage(
      await _shot(s, _look(Vector3(-48, 9, 22), Vector3(0, 4, 24), 62), w, vh),
      const ui.Offset(0, vh + 68),
      ui.Paint(),
    );
    await _save(rec, w, (vh + 34) * 2, 'road_jumps.png');
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('mountain roads in every look', skip: !on('mountainlooks'), () async {
    const w = 1400.0, vw = 696.0, vh = 500.0, cell = vh + 34;
    RoomDesign legs(
      HillFace up,
      HillFace down, {
      String? rock,
      String floor = 'phGrass',
    }) {
      final h = RoadHill(up: up, down: down, colourway: rock);
      return RoomDesign(
        name: 'Looks',
        width: 300,
        depth: 300,
        floor: floor,
        outdoor: true,
        streets: [
          _road(
            [
              RoadPiece(
                length: 90,
                rise: 8,
                hill: h.copyWith(side: HillSide.left, high: 7),
              ),
              RoadPiece(
                kind: RoadPieceKind.curve,
                radius: 18,
                angle: -180,
                bank: 6,
                rise: 4,
                hill: h,
              ),
              RoadPiece(
                length: 90,
                rise: 8,
                hill: h.copyWith(side: HillSide.right, high: 6),
              ),
            ],
            lane: 3.75,
            walk: 0,
            centre: StreetLine.double,
            edges: true,
            start: (130, 60),
          ),
        ],
      );
    }

    const rock = HillFace.rock, wall = HillFace.wall, earth = HillFace.earth;
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, cell * 4);
    for (final (i, (name, d, f)) in [
      ('Rock over the road, rock under it', legs(rock, rock), 0.0),
      ('Walls over it and under it', legs(wall, wall), 0.0),
      (
        'Steep earth, sand, canyon rock under it',
        legs(earth, rock, rock: 'canyon', floor: 'sand'),
        0.0,
      ),
      ('Snow', legs(rock, earth).copyWith(snow: 0.6), 0.1),
      ('After rain', legs(rock, earth).copyWith(wet: 1), 0.1),
      ('Night', legs(rock, earth).copyWith(time: () => DayTime.night), 0.1),
      ('Realistic', legs(rock, earth).copyWith(style: RoomStyle.realistic), .1),
      ('Realistic', legs(wall, wall).copyWith(style: RoomStyle.realistic), .0),
    ].indexed) {
      final (node, roads) = await _area(d, 'looks$i');
      var tris = 0, faces = 0;
      void count(Node n, bool on) {
        final here = on || n.name.startsWith('street_hill');
        final k = (n.mesh?.indices.length ?? 0) ~/ 3;
        tris += k;
        if (here) faces += k;
        for (final e in n.children) {
          count(e, here);
        }
      }

      count(node, false);
      // ignore: avoid_print
      print('$name: $tris triangles, $faces in the faces');
      final s = _scene(d)..root.add(node);
      var k = 0;
      for (final l in roads.expand((r) => (r['lanes'] as List).cast<Map>())) {
        for (final f in const [0.2, 0.45, 0.75]) {
          s.root.add(await _leaning(roads, l, f, carBodies[k % 9].id, k));
          k++;
        }
      }
      final x = (i % 2) * w / 2 + 2, y = (i ~/ 2) * cell;
      _text(c, name, x + 8, y + 8, size: 17);
      c.drawImage(
        await _shot(
          s,
          f > 0
              ? _seat(roads, _laneOf(roads, 'r_f0'), f)
              : _look(Vector3(-46, 16, -40), Vector3(14, 9, 6), 60),
          vw,
          vh,
        ),
        ui.Offset(x, y + 34),
        ui.Paint(),
      );
    }
    await _save(rec, w, cell * 4, 'road_mountain_looks.png');
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('interchange sheet', skip: !on('interchange'), () async {
    final d = interchangeSample;
    final (node, roads) = await _area(d, 'interchange');
    final s = _scene(d)..root.add(node);
    const bodies = ['hotHatch', 'keiVan', 'keiTruck', 'tallWagon', 'roadster'];
    var k = 0;
    for (final r in roads) {
      for (final l in (r['lanes'] as List).cast<Map>()) {
        final fs = r['slip'] != null ? const [0.5] : const [0.2, 0.5, 0.8];
        for (final f in fs) {
          s.root.add(await _onLane(l, f, bodies[k % bodies.length], k));
          k++;
        }
      }
    }
    const w = 1400.0, h = 1400.0;
    final cam = Camera(yaw: 0, pitch: -math.pi / 2 + 1e-4, fov: 44, near: 1)
      ..position = Vector3(0, 125, 0.0);
    const vh = 420.0;
    final rec = ui.PictureRecorder();
    final total = h + 2 * (vh + 40) + 110;
    final c = _start(rec, w, total);
    c.drawImage(await _shot(s, cam, w, h), ui.Offset.zero, ui.Paint());
    _overlay(c, cam, roads, w, h);
    _text(
      c,
      'The sample "Interchange" from above (100 m square), read back from '
      'its export: a divided highway (2 + 2) in a cutting 2.6 m deep, a '
      'two-lane road crossing over it on a 30 m bridge (4.5 m clear under '
      'it), four slip roads joining them (off-ramps climb from the highway '
      'before the bridge, on-ramps come down and join it after). Lines are '
      'the exported lanes (cyan forward, orange backward, arrows the way '
      'traffic drives); slip lanes leave and join the highway\'s outer '
      'lanes; circles are road ends (white open, green joining a road).',
      12,
      h + 8,
      width: w - 24,
      size: 15,
    );
    Map lane(String id) => roads
        .expand((r) => (r['lanes'] as List).cast<Map>())
        .firstWhere((l) => l['id'] == id);
    Camera behind(Map lane, double f, {double back = 9, double up = 3}) {
      final pts = (lane['points'] as List).cast<List>();
      final k = ((pts.length - 2) * f).round();
      final a = _v(pts[k]), b = _v(pts[k + 1]);
      final dir = (b - a)..y = 0;
      dir.normalize();
      final from = a - dir * back + Vector3(0, up, 0);
      return _look(from, a + dir * 12 + Vector3(0, 0.8, 0), 60);
    }

    final views = [
      (
        'On the highway, coming up to the bridge in the cutting',
        behind(lane('hw_f1'), 0.22),
      ),
      (
        'Taking the off-ramp up to the crossing road',
        behind(lane('nb_off_f0'), 0.3),
      ),
      (
        'On the crossing road, over the bridge',
        behind(lane('cross_f0'), 0.25, up: 3.5),
      ),
      (
        'From the highway\'s hard edge in the cutting: the bridge, its '
            'piers, traffic over and under it',
        _look(Vector3(-7, -0.6, -24), Vector3(0, 1.2, 0), 60),
      ),
    ];
    for (final (i, (label, cam)) in views.indexed) {
      final x = (i % 2) * w / 2;
      final y = h + 110 + (i ~/ 2) * (vh + 40);
      final im = await _shot(s, cam, w / 2 - 8, vh);
      c.drawImage(im, ui.Offset(x + 4, y + 20), ui.Paint());
      _text(c, label, x + 6, y, width: w / 2 - 12);
    }
    await _save(rec, w, total, 'road_interchange.png');
  });

  test('wet sheet', skip: !on('wet'), () async {
    await _wetSheet();
  }, timeout: const Timeout(Duration(minutes: 15)));

  test('times sheet', skip: !on('times'), () async {
    await _timesSheet();
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('town sheets', skip: !on('town'), () async {
    for (final night in [false, true]) {
      await _townSheet(night);
    }
  }, timeout: const Timeout(Duration(minutes: 15)));
}

/// The exported lights of an area's .glb ([j]: its JSON): each object
/// node's `extras.logic.light` (its glow's place in the object, colour,
/// reach), where the node stands; only those that are on.
List<PointLight> _lightsOf(Map<String, Object?> j) {
  final out = <PointLight>[];
  for (final n in (j['nodes']! as List).cast<Map>()) {
    final e = n['extras'];
    if (e is! Map || e['logic'] is! Map) continue;
    final l = (e['logic'] as Map)['light'];
    if (l is! Map) continue;
    if ((e['flags'] as Map?)?['on'] == false) continue;
    final t = ((n['translation'] as List?) ?? const [0, 0, 0]).cast<num>();
    final r = ((n['rotation'] as List?) ?? const [0, 0, 0, 1]).cast<num>();
    final q = Quaternion(
      r[0].toDouble(),
      r[1].toDouble(),
      r[2].toDouble(),
      r[3].toDouble(),
    );
    final g = _v(l['glow'] as List);
    final hex = (l['colour'] as String).substring(1);
    out.add(
      PointLight(
        position: _v(t) + q.rotated(g),
        color: 0xFF000000 | int.parse(hex, radix: 16),
        range: (l['range'] as num).toDouble(),
        intensity: 1.4,
      ),
    );
  }
  return out;
}

Future<void> _townSheet(bool night) async {
  final base = townStreetsSample;
  final d = night ? base.copyWith(sky: 0xFF141A30) : base;
  final glb = exportRoomGlb(d);
  final j = _json(glb);
  final roads = (((j['extras']! as Map)['roads'] as List?) ?? const [])
      .cast<Map>();
  final node = (await loadGltfModel(glb, name: 'town')).node;
  final s = night
      ? (Scene(
          sky: d.sky,
          ambient: 0xFF2A3048,
          sunDirection: Vector3(-0.4, -1, -0.3),
          fogColor: d.sky,
          fogNear: 60,
          fogFar: 200,
        )..lights.addAll(_lightsOf(j)))
      : _scene(d);
  s.root.add(node);
  const bodies = ['keiVan', 'keiTruck', 'hotHatch', 'tallWagon', 'roadster'];
  var k = 0;
  for (final r in roads) {
    for (final l in (r['lanes'] as List).cast<Map>()) {
      final fs = r['loop'] == true ? const [0.1, 0.6] : const [0.45];
      for (final f in fs) {
        s.root.add(await _onLane(l, f, bodies[k % bodies.length], k));
        k++;
      }
    }
  }
  // The Interchange's bridge, for its concrete (day only).
  Scene? bridge;
  if (!night) {
    final (bn, _) = await _area(interchangeSample, 'interchange');
    bridge = _scene(interchangeSample)..root.add(bn);
  }
  const w = 1400.0, h = 1400.0, vh = 420.0;
  final cam = Camera(yaw: 0, pitch: -math.pi / 2 + 1e-4, fov: 44, near: 1)
    ..position = Vector3(0, 125, 0.0);
  final rec = ui.PictureRecorder();
  final total = h + 3 * (vh + 40) + 110;
  final c = _start(rec, w, total);
  c.drawImage(await _shot(s, cam, w, h), ui.Offset.zero, ui.Paint());
  if (!night) _overlay(c, cam, roads, w, h);
  _text(
    c,
    'The sample "Town streets" ${night ? 'at night' : 'in the day'} from '
    'above (100 m square), read back from its export: a roundabout (one '
    'lane, one-way round its island) with four roads joining it; two town '
    'streets with pavements and lamps, the right one lined with buildings '
    'on paved lots; a country road with guardrails and utility poles '
    '(left); a plain road with a guardrail on its right and roadworks '
    '(front). ${night ? 'Each lamp\'s pool of light is baked into the export\'s colours (its colour and reach); its light data is in the export too.' : 'Lines are the exported lanes (cyan forward, orange backward, arrows the way traffic drives); green circles are ends joining a road, white open ones.'}',
    12,
    h + 8,
    width: w - 24,
    size: 15,
  );
  Map lane(String id) => roads
      .expand((r) => (r['lanes'] as List).cast<Map>())
      .firstWhere((l) => l['id'] == id);
  Camera behind(Map lane, double f, {double back = 9, double up = 2.4}) {
    final pts = (lane['points'] as List).cast<List>();
    final k = ((pts.length - 2) * f).round();
    final a = _v(pts[k]), b = _v(pts[k + 1]);
    final dir = (b - a)..y = 0;
    dir.normalize();
    final from = a - dir * back + Vector3(0, up, 0);
    return _look(from, a + dir * 12 + Vector3(0, 0.8, 0), 60);
  }

  final views = <(String, Scene, Camera)>[
    (
      'Coming up the town street to the roundabout',
      s,
      behind(lane('north_f0'), 0.3),
    ),
    ('Going round the roundabout', s, behind(lane('ring_f0'), 0.3)),
    (
      'On the country road: guardrails both sides, utility poles',
      s,
      behind(lane('west_f0'), 0.25),
    ),
    (
      'The shops\' paved lots on the street to the right, lamps, post box, '
          'bus shelter',
      s,
      _look(Vector3(15, 1.6, -5.2), Vector3(40, 1.2, -9), 60),
    ),
    (
      'The plain road: a guardrail on its right, roadworks on its verge',
      s,
      _look(Vector3(-6, 1.7, 26), Vector3(-2, 0.8, 40), 60),
    ),
    if (bridge != null)
      (
        'The Interchange\'s bridge, its sunny side: concrete deck, '
            'parapets and piers',
        bridge,
        _look(Vector3(6, -0.6, 20), Vector3(0, 1.6, 0), 62),
      )
    else
      (
        'Across the roundabout at night',
        s,
        _look(Vector3(-22, 2.2, -22), Vector3(0, 0.5, 0), 60),
      ),
  ];
  for (final (i, (label, sc, cam)) in views.indexed) {
    final x = (i % 2) * w / 2;
    final y = h + 110 + (i ~/ 2) * (vh + 40);
    final im = await _shot(sc, cam, w / 2 - 8, vh);
    c.drawImage(im, ui.Offset(x + 4, y + 20), ui.Paint());
    _text(c, label, x + 6, y, width: w / 2 - 12);
  }
  await _save(rec, w, total, night ? 'road_town_night.png' : 'road_town.png');
}

/// "Town streets" wet after rain: its shop b1 lit up, an arcade cabinet
/// at its door; [wet] 0 dry, 1 soaked, [night].
RoomDesign _wetTown({required double wet, required bool night}) {
  var d = townStreetsSample;
  d = d.copyWith(
    buildings: [
      for (final b in d.buildings) b.id == 'b1' ? b.copyWith(lit: true) : b,
    ],
  );
  final (next, _) = placeObject(
    d,
    'grArcade',
    146,
    84,
    0,
    state: roomObjectType('grArcade')!.tags.startState,
  );
  d = next ?? d;
  return d.copyWith(wet: wet, sky: night ? 0xFF141A30 : d.sky);
}

Future<void> _wetSheet() async {
  const w = 1400.0, vh = 430.0;
  final rows = <(String, RoomDesign, Camera)>[];
  final shop = _look(Vector3(19, 1.5, -0.5), Vector3(25.5, 0.2, -8.6), 58);
  final street = _look(Vector3(42, 1.6, -0.8), Vector3(20, 0.2, -1.6), 60);
  final ring = _look(Vector3(-2.2, 1.7, -40), Vector3(0, 0.2, -20), 60);
  for (final night in [false, true]) {
    final t = night ? 'At night' : 'By day';
    rows.addAll([
      (
        '$t, dry: the shop on the town street',
        _wetTown(wet: 0, night: night),
        shop,
      ),
      (
        '$t, wet after rain: the same, puddles on its lot',
        _wetTown(wet: 1, night: night),
        shop,
      ),
      (
        '$t, wet: down the town street (kerbside puddles)',
        _wetTown(wet: 1, night: night),
        street,
      ),
      (
        '$t, wet: up the town street to the roundabout',
        _wetTown(wet: 1, night: night),
        ring,
      ),
    ]);
  }
  final total = 4 * (vh + 40) + 110;
  final rec = ui.PictureRecorder();
  final c = _start(rec, w, total);
  _text(
    c,
    'Wet after rain (step 10j4, part 1), the sample "Town streets" read back '
    'from its export: the roads, pavements, kerbs and lines darker and '
    'glinting, and the puddles (along the kerbs, on wide pavements and on '
    'the shops\' lots) tinted by the lights near them: the lamps, the lit '
    'shop front and the arcade cabinet\'s pink glow at its door. Left: dry '
    'for comparison. The dry and wet looks and every puddle are in the '
    'same file.',
    12,
    10,
    width: w - 24,
    size: 15,
  );
  final models = <RoomDesign, (Node, Map<String, Object?>)>{};
  for (final (i, (label, d, cam)) in rows.indexed) {
    final (node, j) = models[d] ??= await () async {
      final glb = exportRoomGlb(d);
      return ((await loadGltfModel(glb, name: 'wet')).node, _json(glb));
    }();
    final night = outdoorNight(d) > 0.5;
    final s = night
        ? (Scene(
            sky: d.sky,
            ambient: 0xFF2A3048,
            sunDirection: Vector3(-0.4, -1, -0.3),
            fogColor: d.sky,
            fogNear: 60,
            fogFar: 200,
          )..lights.addAll(_lightsOf(j)))
        : _scene(d);
    s.root.add(node);
    final x = (i % 2) * w / 2;
    final y = 110 + (i ~/ 2) * (vh + 40);
    final im = await _shot(s, cam, w / 2 - 8, vh);
    c.drawImage(im, ui.Offset(x + 4, y + 20), ui.Paint());
    _text(c, label, x + 6, y, width: w / 2 - 12);
    s.root.children.remove(node);
  }
  await _save(rec, w, total, 'road_wet.png');
}

Future<void> _timesSheet() async {
  const w = 1400.0, vh = 430.0;
  // The dusk export and its three other times beside it.
  final d = withTimeOfDay(_wetTown(wet: 0, night: false), DayTime.dusk);
  final files = {
    'dusk': exportRoomGlb(d),
    for (final e in roomTimeOfDayFiles(d).entries)
      e.key.substring(1, e.key.length - 4): e.value,
  };
  final shop = _look(Vector3(19, 1.5, -0.5), Vector3(25.5, 0.2, -8.6), 58);
  final street = _look(Vector3(42, 1.8, -0.8), Vector3(14, 3.0, -1.6), 64);
  final total = 4 * (vh + 40) + 110;
  final rec = ui.PictureRecorder();
  final c = _start(rec, w, total);
  _text(
    c,
    'Times of day (step 10j4, part 2), the sample "Town streets" (its shop '
    'lit, an arcade cabinet at its door) exported at dusk with its dawn, day '
    'and night files beside it, each read back: the sky, its horizon and '
    'glow from the file, the light baked in (pinker at dawn, orange at dusk, '
    'blue at night), and the lamps and shop front on from dusk to dawn with '
    'their pools. The four files hold the same meshes, so a game blends the '
    'colours of two of them, and the sky, fog and light from the numbers in '
    'each file.',
    12,
    10,
    width: w - 24,
    size: 15,
  );
  var i = 0;
  for (final t in DayTime.values) {
    final glb = files[t.name]!;
    final j = _json(glb);
    final design = RoomDesign.fromJson((j['extras']! as Map)['design'])!;
    final node = (await loadGltfModel(glb, name: t.name)).node;
    for (final (label, cam) in [
      ('${t.label}: the shop on the town street', shop),
      ('${t.label}: down the town street', street),
    ]) {
      final s = Scene(sunDirection: Vector3(-0.4, -1, -0.3))
        ..fogNear = 70
        ..fogFar = 220;
      roomSkyOn(s, design);
      s.root.add(node);
      final x = (i % 2) * w / 2;
      final y = 110 + (i ~/ 2) * (vh + 40);
      final im = await _shot(s, cam, w / 2 - 8, vh);
      c.drawImage(im, ui.Offset(x + 4, y + 20), ui.Paint());
      _text(c, label, x + 6, y, width: w / 2 - 12);
      s.root.children.remove(node);
      i++;
    }
  }
  await _save(rec, w, total, 'road_times.png');
}
