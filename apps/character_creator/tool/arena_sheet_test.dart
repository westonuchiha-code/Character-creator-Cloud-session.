// Review sheets of the arenas (room_kit's arena.dart; its two samples),
// everything read back from the exported .glb files: the areas (their
// meshes and `extras.arenas`) and the cars (car_kit), drawn by the GPU
// renderer.
//   MODE=samples: each sample from above, over a bank and from a car.
//   MODE=data: each sample from straight above with what its export says
//     drawn over it: edge, crest, limit, walls, gates, starts, respawns.
//   MODE=options: the outlines, walls, gates and middles.
//   MODE=bowl: a 210 by 170 m mud bowl with a road round its rim.
//   MODE=times: the samples at each time of day, after rain, in snow and in
//     the realistic look.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/arena_sheet_test.dart --dart-define=OUT=/some/dir \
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

void _text(ui.Canvas c, String s, double x, double y, {double size = 18}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 1800));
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

/// [d]'s .glb read back: its node and its arenas' data.
Future<(Node, List<Map>)> _area(RoomDesign d) async {
  final glb = exportRoomGlb(d);
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  final j = jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
  final arenas = ((j['extras'] as Map)['arenas'] as Map?)?['arenas'] as List?;
  final node = (await loadGltfModel(glb, name: d.name)).node;
  return (node, (arenas ?? const []).cast<Map>());
}

const _long = Timeout(Duration(minutes: 20));

final _cars = <String, Uint8List>{};
const _bodies = ['hotHatch', 'keiTruck', 'kei4x4', 'tallWagon', 'keiVan'];

Future<Node> _car(int i, List at, num yaw) async {
  final body = _bodies[i % _bodies.length];
  const paints = [0xFFD8322E, 0xFF2E5CC8, 0xFFF2C434, 0xFF3A8C8A, 0xFFE878A8];
  final glb = _cars['$body$i'] ??= exportCarGlb(
    buildCarModel(
      CarKit.repair(
        CarDesign(
          name: body,
          parts: {'body': body},
          colors: {'paint': paints[(i * 2) % paints.length]},
        ),
      ),
    ),
  );
  return (await loadGltfModel(glb, name: '$body$i')).node
    ..position = _v(at)
    ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), yaw * math.pi / 180);
}

Vector3 _v(List p) => Vector3(
  (p[0] as num).toDouble(),
  (p[1] as num).toDouble(),
  (p[2] as num).toDouble(),
);

Scene _scene(RoomDesign d) {
  final look = SkyLook.of(d).toJson();
  expect(look, isNotEmpty);
  final night = d.time == DayTime.night;
  return Scene(
    sky: d.skyFade?.horizon ?? d.sky,
    ambient: night ? 0xFF8890A8 : 0xFFB0B4BC,
    sunDirection: Vector3(-0.4, -1, -0.3),
    fogColor: d.skyFade?.horizon ?? d.sky,
    fogNear: 110,
    fogFar: 420,
  );
}

Camera _look(Vector3 from, Vector3 to, double fov) {
  final dd = to - from;
  return Camera(
    yaw: math.atan2(-dd.x, -dd.z),
    pitch: math.asin(dd.y / dd.length),
    fov: fov,
    near: 0.1,
  )..position = from;
}

final _renderer = GpuRenderer();

Future<ui.Image> _shot(Scene s, Camera cam, double w, double h) =>
    _renderer.renderImage(
      s,
      cam,
      const RenderOptions(drawDistance: 420),
      width: w.round(),
      height: h.round(),
    );

/// Pictures of [cells] (label, painter) in [cols] columns.
Future<void> _sheet(
  String name,
  String title,
  List<(String, Future<ui.Image> Function(double w, double h))> cells, {
  int cols = 2,
  double cw = 960,
  double ch = 600,
}) async {
  final rows = (cells.length / cols).ceil();
  final w = cw * cols, h = 44 + (ch + 30) * rows;
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF2E3036),
    );
  _text(c, title, 12, 10, size: 22);
  for (final (i, (label, paint)) in cells.indexed) {
    final x = (i % cols) * cw, y = 44 + (i ~/ cols) * (ch + 30);
    c.drawImage(await paint(cw - 8, ch), ui.Offset(x + 4, y + 26), ui.Paint());
    _text(c, label, x + 8, y + 2);
  }
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory(_out).createSync(recursive: true);
  File('$_out/$name').writeAsBytesSync(png!.buffer.asUint8List());
}

/// [d] with cars on its starts, ready to shoot.
Future<(Scene, Map)> _ready(RoomDesign d, {int cars = 12}) async {
  final (node, arenas) = await _area(d);
  final s = _scene(d)..root.add(node);
  final starts = (arenas.first['starts'] as List).cast<Map>();
  for (final (i, p) in starts.take(cars).indexed) {
    s.root.add(await _car(i, p['position'] as List, p['yaw'] as num));
  }
  return (s, arenas.first);
}

/// From behind start [slot]'s car.
Camera _chase(Map arena, int slot) {
  final p = (arena['starts'] as List)[slot] as Map;
  final at = _v(p['position'] as List), f = _v(p['forward'] as List);
  return _look(
    at - f * 6.5 + Vector3(0, 2.6, 0),
    at + f * 8 + Vector3(0, 0.6, 0),
    62,
  );
}

final _high = _look(Vector3(0, 40, 62), Vector3(0, -2, 2), 50);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    await _fonts();
  });
  bool on(String m) => _mode == 'all' || _mode == m;
  final samples = [bangerSample, drainedPoolSample];

  test('samples', skip: !on('samples'), timeout: _long, () async {
    for (final d in samples) {
      final (s, a) = await _ready(d);
      final gate = ((a['gates'] as List).first as Map);
      final g = _v(gate['centre'] as List), f = _v(gate['forward'] as List);
      await _sheet(
        'arena_${d.name.toLowerCase().replaceAll(' ', '_')}.png',
        '${d.name}, from its exported file',
        [
          ('The whole ground', (w, h) => _shot(s, _high, w, h)),
          ('From a car at its start', (w, h) => _shot(s, _chase(a, 1), w, h)),
          (
            'Coming in at a gate',
            (w, h) => _shot(
              s,
              _look(g - f * 15 + Vector3(0, 3.4, 0), g + f * 14, 60),
              w,
              h,
            ),
          ),
          (
            'Over the bank',
            (w, h) => _shot(
              s,
              _look(Vector3(-31, 7, 24), Vector3(6, -1, -6), 62),
              w,
              h,
            ),
          ),
        ],
      );
    }
  });

  test('data', skip: !on('data'), timeout: _long, () async {
    await _sheet(
      'arena_data.png',
      'What the export says: edge white, crest yellow, limit red, walls '
          'pink, gates green, starts blue, respawns orange',
      [
        for (final d in samples)
          (
            d.name,
            (w, h) async {
              final (s, a) = await _ready(d, cars: 0);
              final cam = _look(Vector3(0, 98, 0.01), Vector3(0, 0, 0), 50);
              final img = await _shot(s, cam, w, h);
              final rec = ui.PictureRecorder();
              final c = ui.Canvas(rec)
                ..drawImage(img, ui.Offset.zero, ui.Paint());
              final t = math.tan(25 * math.pi / 180);
              ui.Offset at(List p) {
                final v = _v(p), k = h / 2 / t / (98 - v.y);
                return ui.Offset(w / 2 + v.x * k, h / 2 + v.z * k);
              }

              ui.Paint pen(int colour, [double wide = 2.5]) => ui.Paint()
                ..color = ui.Color(colour)
                ..strokeWidth = wide
                ..style = ui.PaintingStyle.stroke;
              void line(List pts, ui.Paint p, {bool closed = false}) =>
                  c.drawPath(
                    ui.Path()..addPolygon([
                      for (final q in pts) at(q as List),
                    ], closed),
                    p,
                  );
              line(a['edge'] as List, pen(0xFFFFFFFF), closed: true);
              line(a['crest'] as List, pen(0xFFFFE040), closed: true);
              line(a['limit'] as List, pen(0xFFFF3020), closed: true);
              for (final q in a['walls'] as List) {
                line((q as Map)['points'] as List, pen(0xFFFF60C0, 5));
              }
              for (final q in (a['gates'] as List).cast<Map>()) {
                line([q['left'], q['right']], pen(0xFF30FF60, 6));
                line([q['outside'], q['inside']], pen(0xFF30FF60));
              }
              for (final (key, colour) in const [
                ('starts', 0xFF3080FF),
                ('respawns', 0xFFFF9020),
              ]) {
                for (final q in (a[key] as List).cast<Map>()) {
                  final p = q['position'] as List, f = q['forward'] as List;
                  c.drawCircle(at(p), 7, ui.Paint()..color = ui.Color(colour));
                  line([
                    p,
                    [
                      for (var i = 0; i < 3; i++)
                        (p[i] as num) + 4 * (f[i] as num),
                    ],
                  ], pen(colour, 3));
                }
              }
              return rec.endRecording().toImage(w.round(), h.round());
            },
          ),
      ],
    );
  });

  test('options', skip: !on('options'), timeout: _long, () async {
    const flat = RoomDesign(
      name: 'options',
      width: 140,
      depth: 130,
      floor: 'phGrass',
      outdoor: true,
    );
    const base = RoomArena(
      id: 'a',
      x: 70,
      z: 65,
      width: 42,
      length: 34,
      gateTurn: 60,
      middleSize: 13,
    );
    final cells = <(String, RoomArena, String?)>[
      (
        'Oval, big tyres, a mound',
        base.copyWith(middle: ArenaMiddle.mound),
        null,
      ),
      (
        'Long with round ends, concrete blocks at the foot, a ridge',
        base.copyWith(
          outline: ArenaOutline.stadium,
          wall: ArenaWall.blocks,
          wallAtFoot: true,
          middle: ArenaMiddle.ridge,
          wallColourway: () => 'hazard',
          gateColourway: () => 'hazard',
        ),
        null,
      ),
      (
        'Rounded box, a sunk pit, safety wall, a crater',
        base.copyWith(
          outline: ArenaOutline.box,
          level: -2.5,
          bank: 2.5,
          wall: ArenaWall.safety,
          middle: ArenaMiddle.crater,
          patches: 'phMud',
        ),
        null,
      ),
      (
        'Eight sides, containers, wire gates shut',
        base.copyWith(
          outline: ArenaOutline.octagon,
          wall: ArenaWall.containers,
          gate: ArenaGate.shut,
          bank: 1,
          floor: 'phGravel',
          wallColourway: () => 'teal',
        ),
        null,
      ),
      (
        'Kidney, painted coral, no wall, open gates',
        base.copyWith(
          outline: ArenaOutline.kidney,
          floor: 'phPoolCoral',
          side: 'phPoolCream',
          wall: ArenaWall.none,
          gate: ArenaGate.open,
          level: -3,
          bank: 3,
          bumps: 0,
        ),
        null,
      ),
      (
        'Peanut, sand, a four-way ramp, a floodlight tower',
        base.copyWith(
          outline: ArenaOutline.peanut,
          width: 50,
          floor: 'phSandRipple',
          side: 'phSand',
          wallColourway: () => 'sunset',
          gateColourway: () => 'sunset',
        ),
        'arRamp',
      ),
    ];
    await _sheet(
      'arena_options.png',
      'Arena options, from their exported files',
      cols: 3,
      cw: 640,
      ch: 420,
      [
        for (final (label, a, object) in cells)
          (
            label,
            (w, h) async {
              var d = repairRoom(
                flat.copyWith(
                  terrain: () => RoomTerrain.flat(flat),
                  arenas: [a],
                ),
              );
              if (object != null) {
                d = placeObject(d, object, 60, 55, 0).$1!;
                d = placeObject(d, 'arTower', 68, 14, 0).$1!;
              }
              final (s, _) = await _ready(d, cars: 4);
              return _shot(
                s,
                _look(Vector3(0, 23, 37), Vector3(0, -2, 2), 52),
                w,
                h,
              );
            },
          ),
      ],
    );
  });

  test('bowl', skip: !on('bowl'), timeout: _long, () async {
    const plain = RoomDesign(
      name: 'Bowl',
      width: 600,
      depth: 520,
      floor: 'phGrass',
      outdoor: true,
    );
    final d = withTimeOfDay(
      repairRoom(
        plain.copyWith(
          terrain: () => terrainFrom(
            plain,
            (x, z) => 27 - z / 130 * 7,
            (x, z) => 'phGrass',
          ),
          arenas: const [
            RoomArena(
              id: 'bowl',
              x: 300,
              z: 260,
              width: 210,
              length: 170,
              level: 22,
              bank: 5,
              bankWidth: 14,
              crest: 7,
              patches: 'phMud',
              rim: 'phGravel',
              gateTurn: 0,
              gateWidth: 8,
              drops: 3,
              dropTurn: 30,
              dropWidth: 16,
              dropLow: 0.4,
              starts: 12,
            ),
          ],
        ),
      ),
      DayTime.day,
    );
    final (s, data) = await _ready(d);
    final drop = (data['drops'] as List).first as Map;
    final c = [for (final v in drop['centre'] as List) (v as num).toDouble()];
    final f = [for (final v in drop['forward'] as List) (v as num).toDouble()];
    await _sheet(
      'arena_bowl.png',
      'A big mud bowl, 210 by 170 m, a road round its rim',
      cols: 2,
      cw: 960,
      ch: 560,
      [
        (
          'The whole bowl',
          (w, h) => _shot(
            s,
            _look(Vector3(0, 130, 165), Vector3(0, 20, 12), 55),
            w,
            h,
          ),
        ),
        (
          'Along the rim, an opening on the left',
          (w, h) => _shot(
            s,
            _look(
              Vector3(
                c[0] - f[0] * 9 + f[2] * 26,
                c[1] + 6,
                c[2] - f[2] * 9 - f[0] * 26,
              ),
              Vector3(c[0], c[1], c[2]),
              60,
            ),
            w,
            h,
          ),
        ),
        (
          'Dropping in at an opening',
          (w, h) => _shot(
            s,
            _look(
              Vector3(c[0] - f[0] * 16, c[1] + 4, c[2] - f[2] * 16),
              Vector3(c[0] + f[0] * 14, c[1] - 2, c[2] + f[2] * 14),
              60,
            ),
            w,
            h,
          ),
        ),
        (
          'Out of it, from the floor',
          (w, h) => _shot(
            s,
            _look(
              Vector3(c[0] + f[0] * 34, c[1] + 0.5, c[2] + f[2] * 34),
              Vector3(c[0], c[1] + 0.5, c[2]),
              60,
            ),
            w,
            h,
          ),
        ),
      ],
    );
  });

  test('times', skip: !on('times'), timeout: _long, () async {
    for (final d in samples) {
      final looks = <(String, RoomDesign)>[
        ('Day', withTimeOfDay(d, DayTime.day)),
        ('Dusk', withTimeOfDay(d, DayTime.dusk)),
        ('Night', withTimeOfDay(d, DayTime.night)),
        ('After rain', withTimeOfDay(d.copyWith(wet: 1), DayTime.dawn)),
        ('Snow', withTimeOfDay(d.copyWith(snow: 0.8), DayTime.day)),
        (
          'The realistic look',
          withTimeOfDay(d.copyWith(style: RoomStyle.realistic), DayTime.day),
        ),
      ];
      await _sheet(
        'arena_times_${d.name.toLowerCase().replaceAll(' ', '_')}.png',
        '${d.name}: times, weather and looks',
        cols: 3,
        cw: 640,
        ch: 420,
        [
          for (final (label, q) in looks)
            (
              label,
              (w, h) async {
                final (s, _) = await _ready(q, cars: 8);
                return _shot(
                  s,
                  _look(Vector3(-24, 15, 34), Vector3(4, -3, -4), 56),
                  w,
                  h,
                );
              },
            ),
        ],
      );
    }
  });
}
