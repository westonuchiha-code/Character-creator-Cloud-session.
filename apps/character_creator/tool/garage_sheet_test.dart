// Review sheets of the garage set and the auto shop (room_kit's
// garage_tools.dart and garage_kit.dart, the auto shop building in
// buildings.dart / building_build.dart; master list 10j3), everything read
// back from the exported .glb and drawn by the GPU renderer with a kei car
// (from its own .glb) for scale.
//   MODE=objects: every garage object in each of its colourways, and the
//     whole set lined up beside a kei car.
//   MODE=room: a garage furnished with them round a kei car on the lift.
//   MODE=shop: the auto shop on a street, by day and by night, its bay
//     doors open and shut.
//   MODE=all: every sheet.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/garage_sheet_test.dart --dart-define=OUT=/some/dir \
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

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

Uint8List? _carGlb;

Future<Node> _car(Vector3 at, double yaw) async {
  final glb = _carGlb ??= exportCarGlb(
    buildCarModel(
      CarKit.repair(
        const CarDesign(
          name: 'kei',
          parts: {'body': 'hotHatch'},
          colors: {'paint': 0xFF2E5CC8},
        ),
      ),
    ),
  );
  final n = (await loadGltfModel(glb, name: 'kei')).node;
  n.position = at;
  n.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), yaw);
  return n;
}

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

Future<ui.Image> _shot(Scene s, Camera cam, double w, double h) =>
    _renderer.renderImage(
      s,
      cam,
      const RenderOptions(drawDistance: 200),
      width: w.round(),
      height: h.round(),
    );

Scene _scene(int sky, {int ambient = 0xFFB0B4BC}) => Scene(
  sky: sky,
  ambient: ambient,
  sunDirection: Vector3(-0.4, -1, -0.3),
  fogColor: sky,
  fogNear: 70,
  fogFar: 220,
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

/// The world-space bounds of what [n] shows.
(Vector3, Vector3) _bounds(Node n) {
  final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
  n.visit(Matrix4.identity(), (m, w) {
    final mesh = m.mesh;
    if (mesh == null || !m.visible) return;
    final ps = mesh.positions;
    for (var i = 0; i < ps.length; i += 3) {
      final p = w.transformed3(Vector3(ps[i], ps[i + 1], ps[i + 2]));
      lo.setValues(
        math.min(lo.x, p.x),
        math.min(lo.y, p.y),
        math.min(lo.z, p.z),
      );
      hi.setValues(
        math.max(hi.x, p.x),
        math.max(hi.y, p.y),
        math.max(hi.z, p.z),
      );
    }
  });
  return (lo, hi);
}

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    final f = _find(c, name);
    if (f != null) return f;
  }
  return null;
}

/// A bare concrete floor [w] by [d] cells with [objects] on it (no walls:
/// an outdoor lot, so the camera sees everything).
RoomDesign _lot(int w, int d, List<PlacedObject> objects) {
  final base = RoomDesign(
    name: 'lot',
    width: w,
    depth: d,
    floor: 'concrete',
    outdoor: true,
    objects: objects,
  );
  return base.copyWith(terrain: () => RoomTerrain.flat(base));
}

/// A working garage furnished with the set (each in its second
/// colourway): the lift in the middle with the oil drain, the jack, the
/// stands and the creeper beside it; along the back wall the pegboard
/// over the bench (vise, tool box, socket case and hand tools on it), the
/// tool chest with its top chest; the compressor by the tyre changer in
/// the corner; the engine hoist by the door.
RoomDesign _garage({bool second = true}) {
  var d = const RoomDesign(
    name: 'Garage',
    width: 24,
    depth: 20,
    height: 3.9,
    floor: 'concrete',
    walls: 'brick',
    ceiling: 'concrete',
  );
  void put(
    String type,
    int x,
    int z, {
    String? id,
    int turn = 0,
    bool open = false,
    bool own = false,
  }) {
    id ??= 'g_$type';
    final t = roomObjectType(type)!;
    final (next, problem) = placeObject(d, type, x, z, turn, id: id);
    if (next == null) throw StateError('$type at $x, $z: $problem');
    var o = next.object(id)!;
    final ways = colourwaysOf(t);
    if (second && !own && ways.length > 1) {
      o = o.copyWith(colourway: () => ways[1].id);
    }
    if (open) o = o.copyWith(state: const {'open': true}, value: () => 'open');
    d = next.withObject(o);
  }

  // The lift in the middle, what is used on a car round it.
  put('gtLift', 8, 8);
  put('gtOilDrain', 16, 10);
  put('gtFloorJack', 4, 13, turn: 1);
  put('gtJackStand', 6, 9, id: 'g_stand1');
  put('gtJackStand', 6, 10, id: 'g_stand2');
  put('gtCreeper', 16, 7);
  // The back wall: pegboard over the bench, the chest beside it.
  put('gtPegboard', 1, 0);
  put('gtBench', 1, 0);
  put('gtToolBox', 3, 0);
  put('gtSocketCase', 2, 1, open: true);
  put('gtHammer', 4, 1);
  put('gtPliers', 3, 1);
  put('gtChest', 6, 0, open: true);
  put('gtTopBox', 6, 0, open: true);
  put('gtWrench', 6, 1);
  put('gtRatchet', 7, 1);
  put('gtScrewdriver', 8, 1);
  // The tyre corner: the changer and the compressor feeding it.
  put('gtCompressor', 17, 0);
  put('gtTyreChanger', 20, 0);
  // By the door: the hoist, the chocks.
  put('gtHoist', 1, 14, turn: 1);
  put('gtChock', 21, 18, id: 'g_chock1');
  put('gtChock', 22, 18, id: 'g_chock2');
  return d;
}

/// Every triangle [n] shows, in world space.
List<List<Vector3>> _tris(Node n) {
  final out = <List<Vector3>>[];
  n.visit(Matrix4.identity(), (m, w) {
    final mesh = m.mesh;
    if (mesh == null || !m.visible) return;
    final ps = mesh.positions, ix = mesh.indices;
    Vector3 v(int i) =>
        w.transformed3(Vector3(ps[i * 3], ps[i * 3 + 1], ps[i * 3 + 2]));
    for (var i = 0; i + 2 < ix.length; i += 3) {
      out.add([v(ix[i]), v(ix[i + 1]), v(ix[i + 2])]);
    }
  });
  return out;
}

/// The lowest height where the upright line through ([x], [z]) meets
/// [tris] (null: nothing over it).
double? _under(List<List<Vector3>> tris, double x, double z) {
  double? lo;
  for (final t in tris) {
    final a = t[0], b = t[1], c = t[2];
    final d = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z);
    if (d.abs() < 1e-12) continue;
    final l1 = ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / d;
    final l2 = ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / d;
    final l3 = 1 - l1 - l2;
    if (l1 < 0 || l2 < 0 || l3 < 0) continue;
    final y = l1 * a.y + l2 * b.y + l3 * c.y;
    if (lo == null || y < lo) lo = y;
  }
  return lo;
}

/// A [body] car (its .glb) up on a lift whose middle is [at], its arms in
/// [room] raised by [rise]: the car's wheelbase middle over the lift's,
/// its sills on the pads (as a game puts it there, by the lift's extras).
Future<Node> _onLift(
  Node room,
  Map<String, Object?> roomJson,
  String liftId,
  Vector3 at,
  double rise, {
  String body = 'hotHatch',
  int paint = 0xFF2E5CC8,
}) async {
  final nodes = (roomJson['nodes']! as List).cast<Map>();
  final ex =
      nodes.firstWhere((n) => n['name'] == '${liftId}_arms')['extras'] as Map;
  final padTop = (ex['padHeight']! as num).toDouble();
  final pads = [
    for (final p in (ex['pads']! as List).cast<List>())
      ((p[0] as num).toDouble(), (p[2] as num).toDouble()),
  ];
  _find(room, '${liftId}_arms')!.position = Vector3(0, rise, 0);
  final glb = exportCarGlb(
    buildCarModel(
      CarKit.repair(
        CarDesign(name: body, parts: {'body': body}, colors: {'paint': paint}),
      ),
    ),
  );
  final car = (await loadGltfModel(glb, name: body)).node;
  final tris = _tris(car);
  final touch = [
    for (final t in tris)
      for (final p in t)
        if (p.y < 0.01) p.z,
  ];
  final midZ = (touch.reduce(math.min) + touch.reduce(math.max)) / 2;
  var lowest = double.infinity;
  for (final (px, pz) in pads) {
    lowest = math.min(lowest, _under(tris, px, pz + midZ)!);
  }
  car.position = Vector3(at.x, at.y + rise - (lowest - padTop), at.z - midZ);
  return car;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    await _fonts();
  });
  bool on(String m) => _mode == 'all' || _mode == m;

  test('objects sheets', skip: !on('objects'), () async {
    // Two pages: the floor equipment, the chests, bench and small things.
    final pages = [
      [
        for (final t in garageToolObjects)
          if (!t.small && t.mount == RoomMount.floor) t,
      ],
      [
        for (final t in garageToolObjects)
          if (t.small || t.mount != RoomMount.floor) t,
      ],
    ];
    for (final (pi, types) in pages.indexed) {
      const cols = 5, cw = 300.0, ch = 230.0, head = 44.0;
      final lineupH = pi == 0 ? 520.0 : 0.0;
      final w = cw * cols, h = head + lineupH + ch * types.length;
      final rec = ui.PictureRecorder();
      final c = _start(rec, w, h);
      _text(
        c,
        pi == 0
            ? 'Garage set (1/2): the floor equipment, read back from the '
                  'room export, each in every colourway (its own look first).'
            : 'Garage set (2/2): the chests, the pegboard, the bench and the '
                  'small things, each in every colourway (its own look first).',
        12,
        12,
        size: 18,
      );
      if (pi == 0) {
        // The line-up: each in its own look beside a kei hatch (3.3 m).
        final objs = <PlacedObject>[];
        var x = 2;
        for (final t in types) {
          objs.add(PlacedObject(id: 'o_${t.id}', type: t.id, x: x, z: 8));
          x += t.w + 1;
        }
        final d = _lot(x + 12, 20, objs);
        final glb = exportRoomGlb(d);
        final node = (await loadGltfModel(glb, name: 'lineup')).node;
        final s = _scene(0xFF9CC4E4)..root.add(node);
        final carX = (x + 3) * 0.5 - d.widthM / 2;
        final (lo, hi) = _bounds(node);
        s.root.add(await _car(Vector3(carX, 0, 8.5 * 0.5 - d.depthM / 2), 0));
        final span = carX + 4.0 - lo.x;
        final mx = (lo.x + carX + 4.0) / 2, mz = 8.5 * 0.5 - d.depthM / 2;
        final img = await _shot(
          s,
          _look(
            Vector3(mx, hi.y + 2.5, mz + span * 0.42),
            Vector3(mx, 0.9, mz),
            34,
          ),
          w - 8,
          lineupH - 8,
        );
        c.drawImage(img, ui.Offset(4, head + 4), ui.Paint());
        _text(
          c,
          'Line-up beside a kei hatch (3.3 m long, 1.48 m wide).',
          14,
          head + 10,
          size: 15,
        );
      }
      for (final (r, t) in types.indexed) {
        final ways = colourwaysOf(t);
        for (final (k, way) in ways.indexed) {
          final wall = t.mount == RoomMount.wall;
          final d = _lot(12, 12, [
            PlacedObject(
              id: 'o',
              type: t.id,
              x: 4,
              z: wall ? 0 : 4,
              colourway: way.isOriginal ? null : way.id,
              // (Chests and the case open, their insides showing.)
              state: t.tags.container != null ? const {'open': true} : const {},
              value: t.tags.container != null ? 'open' : null,
            ),
          ]);
          final glb = exportRoomGlb(d);
          final node = (await loadGltfModel(glb, name: 'c$r$k')).node;
          final obj = _find(node, 'obj_o')!;
          final (lo, hi) = _bounds(obj);
          final mid = (lo + hi)..scale(0.5);
          final size = (hi - lo).length;
          final s = _scene(0xFF3C4048, ambient: 0xFFC0C4CC)..root.add(node);
          final dist = math.max(0.3, size * 1.25);
          final from = Vector3(
            mid.x + dist * 0.62,
            mid.y + dist * 0.55,
            mid.z + dist * 0.78,
          );
          final img = await _shot(s, _look(from, mid, 42), cw - 6, ch - 6);
          final x = k * cw, y = head + lineupH + r * ch;
          c.drawImage(img, ui.Offset(x + 3, y + 3), ui.Paint());
          _text(
            c,
            k == 0 ? '${t.label}: ${way.label}' : way.label,
            x + 10,
            y + 8,
            size: 13,
            width: cw - 20,
          );
        }
      }
      await _save(rec, w, h, 'garage_objects_${pi + 1}.png');
    }
  });

  test('room sheet', skip: !on('room'), () async {
    const w = 1500.0, head = 44.0, ph = 820.0, gh = 300.0;
    const h = head + ph * 2 + 40 + gh * 3;
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, h);
    _text(
      c,
      'A working garage furnished with the set (second colourways), the '
      'kei hatch up on the lift, read back from the room export.',
      12,
      12,
      size: 18,
    );
    final d = _garage();
    final glb = exportRoomGlb(d);
    final node = (await loadGltfModel(glb, name: 'garage')).node;
    final s = _scene(0xFF20242C, ambient: 0xFFC8CCD4)..root.add(node);
    final lift = d.object('g_gtLift')!;
    final at = Vector3(
      (lift.x + 4) * 0.5 - d.widthM / 2,
      0,
      (lift.z + 2.5) * 0.5 - d.depthM / 2,
    );
    s.root.add(await _onLift(node, _json(glb), 'g_gtLift', at, 1.5));
    final views = [
      (
        Vector3(4.6, 3.2, 4.6),
        Vector3(-0.4, 1.0, -1.6),
        72.0,
        'The lift raised (its arms up 1.5 m, the car on its four pads), the '
            'jack, stands and creeper beside it, the oil drain ready.',
      ),
      (
        Vector3(-1.0, 2.0, -0.6),
        Vector3(-3.6, 0.9, -5.0),
        64.0,
        'The back wall: pegboard over the bench (vise, tool box, socket '
            'case, hand tools), the chest open.',
      ),
    ];
    for (final (i, (from, to, fov, label)) in views.indexed) {
      final img = await _shot(s, _look(from, to, fov), w - 8, ph - 8);
      c.drawImage(img, ui.Offset(4, head + i * ph + 4), ui.Paint());
      _text(c, label, 14, head + i * ph + 10, size: 15);
    }
    // Every body on the lift, raised: the pads under its sills, between
    // its wheels.
    final y0 = head + ph * 2;
    _text(
      c,
      'Every car body up on the lift (pads under the sills, between the '
      'wheels; the same pads, read from the lift arms\' extras).',
      12,
      y0 + 10,
      size: 16,
    );
    const cw = w / 3;
    for (final (i, body) in carBodies.indexed) {
      final base = _lot(12, 10, [
        const PlacedObject(id: 'l', type: 'gtLift', x: 8, z: 7),
      ]);
      final lg = exportRoomGlb(base);
      final ln = (await loadGltfModel(lg, name: 'l$i')).node;
      final ls = _scene(0xFF3C4048, ambient: 0xFFC8CCD4)..root.add(ln);
      final la = Vector3(
        (8 + 4) * 0.5 - base.widthM / 2,
        0,
        (7 + 2.5) * 0.5 - base.depthM / 2,
      );
      ls.root.add(
        await _onLift(
          ln,
          _json(lg),
          'l',
          la,
          1.2,
          body: body.id,
          paint: const [
            0xFF2E5CC8,
            0xFFD84A3A,
            0xFFE8C040,
            0xFF3AA870,
            0xFFE070B0,
            0xFF8A5AD0,
            0xFF30B8C8,
            0xFFF08A30,
            0xFFE8E8E8,
          ][i],
        ),
      );
      final img = await _shot(
        ls,
        _look(la + Vector3(3.6, 1.0, 3.4), la + Vector3(0, 1.3, 0), 50),
        cw - 6,
        gh - 6,
      );
      final x = (i % 3) * cw, y = y0 + 40 + (i ~/ 3) * gh;
      c.drawImage(img, ui.Offset(x + 3, y + 3), ui.Paint());
      _text(c, body.label, x + 10, y + 8, size: 13);
    }
    await _save(rec, w, h, 'garage_room.png');
  });

  test('shop sheet', skip: !on('shop'), () async {
    const w = 1500.0, head = 44.0, ph = 560.0;
    const h = head + ph * 4;
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, h);
    _text(
      c,
      'The auto shop (a building type: office, three service bays, a sign '
      'band) on a street, read back from the room export.',
      12,
      12,
      size: 18,
    );
    RoomDesign street(bool night) {
      final shop = BuildingType.autoShop
          .make('shop', 16, 6)
          .copyWith(lit: night);
      final base = RoomDesign(
        name: 'street',
        width: 64,
        depth: 44,
        floor: 'phAsphalt',
        outdoor: true,
        time: night ? DayTime.night : null,
        streets: const [
          RoomStreet(id: 'main', points: [(0, 36), (63, 36)], width: 7),
        ],
        buildings: [shop],
      );
      return repairRoom(base.copyWith(terrain: () => RoomTerrain.flat(base)));
    }

    // (Which of each bay's door parts shows: [open] per bay; [night] its
    // lit twin; as a game switches them, by their names in the export.)
    void bays(Node root, List<bool> open, bool night) {
      for (var k = 1; k <= open.length; k++) {
        _find(root, 'shop_bay_${k}_shut')!.visible = !open[k - 1];
        _find(root, 'shop_bay_${k}_open')!.visible = open[k - 1] && !night;
        _find(root, 'shop_bay_${k}_open_lit')!.visible = open[k - 1] && night;
      }
    }

    final views = [
      (false, [true, true, true], false, 'By day, the bays open.'),
      (false, [false, false, false], false, 'By day, the bays shut.'),
      (
        true,
        [true, true, true],
        true,
        'At night, the bays open and lit, the lamps on, a kei hatch in '
            'the middle bay.',
      ),
      (
        true,
        [false, true, false],
        true,
        'At night, one bay open (a game picks each bay\'s door by its parts).',
      ),
    ];
    for (final (i, (night, open, car, label)) in views.indexed) {
      final d = street(night);
      final glb = exportRoomGlb(d);
      final node = (await loadGltfModel(glb, name: 'st$i')).node;
      bays(node, open, night);
      final s = night
          ? _scene(0xFF141830, ambient: 0xFF8088A8)
          : _scene(0xFF9CC4E4);
      s.root.add(node);
      final nodes = (_json(glb)['nodes']! as List).cast<Map>();
      final door =
          nodes.firstWhere((n) => n['name'] == 'shop_door_bay_2')['extras']
              as Map;
      if (car) {
        // (The door node's place: the bay's foot at its front.)
        final dn = _find(node, 'shop_door_bay_2')!;
        final (lo, _) = _bounds(dn.children.isEmpty ? node : dn);
        final p = Vector3.zero();
        node.visit(Matrix4.identity(), (m, wm) {
          if (m.name == 'shop_door_bay_2') p.setFrom(wm.getTranslation());
        });
        lo.setZero();
        final carN = await _car(Vector3(p.x, p.y + 0.01, p.z - 2.4), 0);
        s.root.add(carN);
      }
      expect(door['kind'], 'bay');
      final (lo, hi) = _bounds(node);
      final mid = Vector3(0, 0, 0);
      node.visit(Matrix4.identity(), (m, wm) {
        if (m.name == 'shop_door_bay_2') mid.setFrom(wm.getTranslation());
      });
      final img = await _shot(
        s,
        _look(
          Vector3(mid.x + 1.5, 2.2, mid.z + 10.0),
          Vector3(mid.x - 0.6, 2.0, mid.z - 1.5),
          60,
        ),
        w - 8,
        ph - 8,
      );
      expect(hi.y, greaterThan(lo.y));
      c.drawImage(img, ui.Offset(4, head + i * ph + 4), ui.Paint());
      _text(c, label, 14, head + i * ph + 10, size: 15);
    }
    await _save(rec, w, h, 'garage_shop.png');
  });
}
