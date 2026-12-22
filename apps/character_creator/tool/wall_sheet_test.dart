// Review sheets of building walls that break (room_kit's
// building_breaks.dart; master list 10j5, step 2), read back from the
// exported area .glb and set to each state as a game would (each
// section's `<section>_state_*` nodes), drawn by the GPU renderer with a
// kei car (from its own .glb) for scale.
//   MODE=states: buildings of each wall finish (brick, render, concrete,
//     timber, corrugated metal) and a shop's glass front, every state.
//   MODE=street: a street of buildings with walls broken in.
//   MODE=all: both.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/wall_sheet_test.dart --dart-define=OUT=/some/dir \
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

/// Shows each section under [n] in [state] (its own `*_state_*` nodes
/// by the states in their names), as a game does.
void _setState(Node n, String state) {
  final i = n.name.indexOf('_state_');
  if (i > 0) {
    n.visible = n.name.substring(i + 7).split('+').contains(state);
  }
  for (final c in n.children) {
    _setState(c, state);
  }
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
    near: 0.1,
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

Scene _scene(RoomDesign d) => Scene(
  sky: d.sky,
  ambient: 0xFFB0B4BC,
  sunDirection: Vector3(-0.4, -1, -0.3),
  fogColor: d.sky,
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

/// The node named [name] under [n], and its world matrix.
(Node, Matrix4)? _find(Node n, String name, [Matrix4? m]) {
  final w = (m ?? Matrix4.identity()) * n.local;
  if (n.name == name) return (n, w);
  for (final c in n.children) {
    final r = _find(c, name, w);
    if (r != null) return r;
  }
  return null;
}

/// The middle of what [n] (at [m]) holds.
Vector3 _middle(Node n, Matrix4 m) {
  final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
  void walk(Node n, Matrix4 w) {
    final mesh = n.mesh;
    if (mesh != null) {
      final p = mesh.positions;
      for (var i = 0; i + 2 < p.length; i += 3) {
        final v = w.transform3(Vector3(p[i], p[i + 1], p[i + 2]));
        lo.setValues(
          math.min(lo.x, v.x),
          math.min(lo.y, v.y),
          math.min(lo.z, v.z),
        );
        hi.setValues(
          math.max(hi.x, v.x),
          math.max(hi.y, v.y),
          math.max(hi.z, v.z),
        );
      }
    }
    for (final c in n.children) {
      walk(c, w * c.local);
    }
  }

  walk(n, m);
  return (lo + hi) / 2;
}

/// The design of the states sheet: a building of each finish, side by
/// side, every ground-floor wall breakable.
RoomDesign _row() {
  final base = RoomDesign(
    name: 'walls',
    width: 200,
    depth: 60,
    floor: 'phGrass',
    outdoor: true,
  );
  AreaBuilding bld(String id, int x, WallFinish w, GroundFloor g) =>
      AreaBuilding(
        id: id,
        x: x,
        z: 20,
        width: 18,
        depth: 16,
        wall: w,
        ground: g,
        floors: 2,
        breakWalls: BreakWalls.all,
      );
  return base.copyWith(
    terrain: () => RoomTerrain.flat(base),
    buildings: [
      bld('brick', 4, WallFinish.brick, GroundFloor.plain),
      bld('render', 34, WallFinish.stucco, GroundFloor.house),
      bld('concrete', 64, WallFinish.cast, GroundFloor.garage),
      bld('timber', 94, WallFinish.boards, GroundFloor.plain),
      bld('metal', 124, WallFinish.metal, GroundFloor.plain),
      bld('shop', 154, WallFinish.stucco, GroundFloor.shop),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    await _fonts();
  });
  bool on(String m) => _mode == 'all' || _mode == m;

  test('states sheet', skip: !on('states'), () async {
    final d = _row();
    final glb = exportRoomGlb(d);
    final ex = _json(glb)['extras']! as Map;
    final walls = ((ex['breakables'] as List?) ?? const [])
        .cast<Map>()
        .where((b) => b['object'] == 'buildingWall')
        .toList();
    // (One section of each: a wall's on its left side (a plain run), the
    // shop's glass front.)
    final rows = <(String, String)>[
      for (final (id, label, glass) in const [
        ('brick', 'Brick', false),
        ('render', 'Render (brick core)', false),
        ('concrete', 'Concrete', false),
        ('timber', 'Timber boards', false),
        ('metal', 'Corrugated metal', false),
        ('shop', 'Shop window (glass)', true),
      ])
        if (walls
                .where(
                  (w) =>
                      w['building'] == id &&
                      ((w['pieces'] as List).first as Map)['object'] ==
                          (glass ? 'glassShard' : 'wallChunk') &&
                      (glass || (w['node'] as String).contains('_left_')),
                )
                .firstOrNull
            case final w?)
          (label, w['node'] as String),
    ];
    const states = ['intact', 'cracked', 'holed', 'caved'];
    const cw = 420.0, ch = 300.0, head = 44.0, label = 22.0;
    final w = cw * states.length, h = head + (ch + label) * rows.length;
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, h);
    _text(
      c,
      'Building walls that break, read back from the area export and set '
      'to each state as a game would; a kei hatch (3.3 m) for scale.',
      12,
      12,
      size: 18,
    );
    for (final (r, (name, node)) in rows.indexed) {
      _text(c, name, 10, head + r * (ch + label) + 2, size: 15);
      for (final (i, st) in states.indexed) {
        final root = (await loadGltfModel(glb, name: 'w$r$i')).node;
        final (sec, m) = _find(root, node)!;
        _setState(sec, st);
        final (intact, mi) = _find(root, '${node}_state_intact')!;
        final mid = _middle(intact, mi);
        // (Out of the wall: away from its building's middle.)
        final bId = node.substring(0, node.indexOf('_break_'));
        final b = d.buildings.firstWhere((x) => x.id == bId);
        final (x0, z0, x1, z1) = buildingRect(d, b);
        final out = Vector3(mid.x - (x0 + x1) / 2, 0, mid.z - (z0 + z1) / 2);
        if (out.x.abs() > out.z.abs()) {
          out.setValues(out.x.sign, 0, 0);
        } else {
          out.setValues(0, 0, out.z.sign);
        }
        final along = Vector3(-out.z, 0, out.x);
        final s = _scene(d)..root.add(root);
        s.root.add(
          await _car(
            Vector3(mid.x, 0, mid.z) + out * 2.4 + along * 3.2,
            math.atan2(along.x, along.z),
          ),
        );
        final img = await _shot(
          s,
          _look(
            mid + out * 6.2 - along * 2.6 + Vector3(0, 1.4, 0),
            mid + out * 0.6 + Vector3(0, -0.3, 0),
            52,
          ),
          cw - 8,
          ch - 8,
        );
        c.drawImage(
          img,
          ui.Offset(i * cw + 4, head + r * (ch + label) + label + 4),
          ui.Paint(),
        );
        _text(
          c,
          st,
          i * cw + 10,
          head + r * (ch + label) + label + 8,
          size: 14,
        );
      }
    }
    await _save(rec, w, h, 'wall_states.png');
  });

  test('street sheet', skip: !on('street'), () async {
    final base = RoomDesign(
      name: 'Smashed street',
      width: 130,
      depth: 70,
      floor: 'phGrass',
      outdoor: true,
    );
    AreaBuilding bld(
      String id,
      int x,
      WallFinish w,
      GroundFloor g, {
      int floors = 2,
    }) => AreaBuilding(
      id: id,
      x: x,
      z: 16,
      width: 18,
      depth: 14,
      wall: w,
      ground: g,
      floors: floors,
      breakWalls: BreakWalls.front,
    );
    final d = base.copyWith(
      terrain: () => RoomTerrain.flat(base),
      streets: [
        RoomStreet(
          id: 'road',
          points: const [(2, 40)],
          heading: 90,
          walk: 2,
          pieces: const [RoadPiece(length: 124)],
        ),
      ],
      buildings: [
        bld('brick', 6, WallFinish.brick, GroundFloor.plain, floors: 3),
        bld('shop', 30, WallFinish.stucco, GroundFloor.shop),
        bld('concrete', 54, WallFinish.cast, GroundFloor.plain, floors: 3),
        bld('timber', 78, WallFinish.boards, GroundFloor.plain),
        bld('metal', 102, WallFinish.metal, GroundFloor.plain, floors: 1),
      ],
    );
    final glb = exportRoomGlb(d);
    final ex = _json(glb)['extras']! as Map;
    final walls = [
      for (final b in (ex['breakables'] as List).cast<Map>())
        if (b['object'] == 'buildingWall') b['node'] as String,
    ];
    // (Each building's sections set as cars left them.)
    String stateOf(String node) => switch (node.split('_').first) {
      'brick' => 'holed',
      'shop' => 'caved',
      'concrete' => 'cracked',
      'timber' => 'caved',
      _ => 'holed',
    };

    const w = 1600.0, h = 1000.0;
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, h);
    _text(
      c,
      'A street of buildings with breakable fronts (${walls.length} '
      'sections), read back from the export, set as cars would leave them; '
      'a kei hatch for scale.',
      12,
      10,
      size: 16,
    );
    String first(String b) => walls.firstWhere((x) => x.startsWith('${b}_'));
    final views = [
      ('Down the street', first('brick'), 'wide'),
      ('Brick wall holed', first('brick'), 'close'),
      ('Shop window caved in', first('shop'), 'close'),
      ('Concrete cracked; timber caved in beyond', first('concrete'), 'close'),
    ];
    for (final (i, (label, target, kind)) in views.indexed) {
      final root = (await loadGltfModel(glb, name: 'st$i')).node;
      for (final wn in walls) {
        _setState(_find(root, wn)!.$1, stateOf(wn));
      }
      final (n, m) = _find(root, '${target}_state_intact')!;
      final mid = _middle(n, m);
      final s = _scene(d)..root.add(root);
      final out = Vector3(0, 0, 1), along = Vector3(1, 0, 0);
      // (The car that did it, backed off from the wall onto the road.)
      s.root.add(
        await _car(
          Vector3(mid.x, 0, mid.z) + out * 5.6 + along * 2.0,
          math.pi,
        ),
      );
      final cam = kind == 'wide'
          ? _look(
              mid + out * 9 - along * 7 + Vector3(0, 2.2, 0),
              mid + along * 14 + Vector3(0, -0.2, 0),
              60,
            )
          : _look(
              mid + out * 8.5 - along * 5.5 + Vector3(0, 1.8, 0),
              mid + along * 0.5 + Vector3(0, -0.2, 0),
              58,
            );
      final img = await _shot(s, cam, w / 2 - 8, (h - 40) / 2 - 8);
      final ox = (i % 2) * w / 2 + 4, oy = 40 + (i ~/ 2) * (h - 40) / 2 + 4;
      c.drawImage(img, ui.Offset(ox, oy), ui.Paint());
      _text(c, label, ox + 8, oy + 6, size: 15);
    }
    await _save(rec, w, h, 'wall_street.png');
  });
}
