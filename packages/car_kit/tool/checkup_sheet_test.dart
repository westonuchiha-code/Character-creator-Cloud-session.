// Check-up sheets of the cars read back from their exported .glb alone
// (exportCarGlb, read with engine3d's loadGltfModel, switched with
// CarGlbSwitches and the file's own `opens` extras), drawn with the GPU
// renderer at full resolution (PS1 textures, no wobble, no fog), one set
// of sheets a body:
//   checkup_<body>_views.png    plain and kitted: front, back, both sides,
//                               the four corners, top and underside
//   checkup_<body>_compare.png  the creator's car beside its file, shut,
//                               all open and at night
//   checkup_<body>_open.png     doors, bonnet and boot open (bay shown)
//   checkup_<body>_night.png    the lamps and glow switched in the file
//                               (the file's unlit body darkened, as a
//                               game would at night)
//   checkup_<body>_damage.png   the four damage stages, plain and kitted
//   checkup_<body>_wheels.png   every tyre on the body, close up
//   checkup_<body>_seated.png   people of several sizes, tall hair and
//                               hats, sat from their character .glb
//                               (seatGlbCharacter)
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/checkup_sheet_test.dart --dart-define=OUT=/some/dir
//   (BODY=<id> draws one body; ONLY=views,night... draws those sheets)
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/export_designs.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _onlyBody = String.fromEnvironment('BODY');
const _only = String.fromEnvironment('ONLY');
const _bg = 0xFF8C8C90, _floor = 0xFF76767C;
const _cw = 360.0, _ch = 270.0, _label = 42.0, _cols = 5;
const _look = RenderOptions(lowRes: 0, wobble: false, fog: false);

bool _wants(String sheet) => _only.isEmpty || _only.split(',').contains(sheet);

void _text(
  ui.Canvas c,
  String s,
  double x,
  double y, {
  double size = 12,
  double width = 1800,
  int? lines,
}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(
            fontFamily: 'Inter',
            fontSize: size,
            maxLines: lines,
            ellipsis: lines == null ? null : '…',
          ),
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
  return jsonDecode(utf8.decode(Uint8List.sublistView(glb, 20, 20 + len)))
      as Map<String, Object?>;
}

void _walk(Node n, void Function(Node) f) {
  f(n);
  for (final c in n.children) {
    _walk(c, f);
  }
}

/// A car read back from its file: only the sort settings a game using
/// engine3d would give it (its clear materials are the loader's own,
/// from the file's `extras.clear`).
class _File {
  _File(this.root, this.glb, this.json) : sw = CarGlbSwitches(root, glb);
  final Node root;
  final Uint8List glb;
  final Map<String, Object?> json;
  final CarGlbSwitches sw;

  Map<String, Object?> get extras => json['extras']! as Map<String, Object?>;

  /// Opens the parts named (all that open when [ids] is null) by the
  /// file's `opens` extras.
  void open([Set<String>? ids]) {
    final named = <String, Node>{};
    _walk(root, (n) => named.putIfAbsent(n.name, () => n));
    for (final n in (json['nodes']! as List).cast<Map<String, Object?>>()) {
      final e = n['extras'];
      if (e is! Map || e['opens'] != true) continue;
      final name = n['name'] as String;
      if (ids != null && !ids.contains(name)) continue;
      final node = named[name];
      if (node == null) continue;
      if (e['slide'] case final List s) {
        node.position =
            node.position +
            Vector3(
              (s[0] as num).toDouble(),
              (s[1] as num).toDouble(),
              (s[2] as num).toDouble(),
            );
      } else {
        final a = (e['axis']! as List).cast<num>();
        node.rotation =
            Quaternion.axisAngle(
              Vector3(a[0].toDouble(), a[1].toDouble(), a[2].toDouble()),
              (e['openAngle']! as num).toDouble(),
            ) *
            node.rotation;
      }
    }
    if (ids == null || ids.contains(sw.bayCover)) sw.bayShown = true;
  }

  /// Every opaque surface darkened, as a game's night does to an unlit
  /// file (the lamps' lit looks are made by the switches, untouched).
  void darken() {
    final seen = <Surface>{};
    _walk(root, (n) {
      for (final s in [n.material, ...?n.parts?.map((p) => p.$3)]) {
        if (s == null || s.clear != null || !seen.add(s)) continue;
        s.color = _mul(s.color, 0xFF343C50);
      }
    });
  }
}

/// How far the character [who] (sat in [f]) comes over the file's roof
/// lining (`cabin.lining`) and out past its sides, worst mesh first.
String _overRoof(_File f, Node who) {
  final cabin = f.extras['cabin']! as Map<String, Object?>;
  final lining = [
    for (final e in (cabin['lining']! as List).cast<List>())
      ((e[0] as num).toDouble(), (e[1] as num).toDouble()),
  ];
  final half = (cabin['sideHalfWidth']! as num).toDouble();
  double roof(double z) {
    if (z <= lining.first.$1) return lining.first.$2;
    for (var i = 1; i < lining.length; i++) {
      final (z0, y0) = lining[i - 1];
      final (z1, y1) = lining[i];
      if (z <= z1) return y0 + (y1 - y0) * (z - z0) / (z1 - z0);
    }
    return lining.last.$2;
  }

  final up = <String, double>{}, out = <String, double>{};
  final mine = <Node>{};
  _walk(who, mine.add);
  updateSkins(f.root);
  f.root.visit(Matrix4.identity(), (n, world) {
    final mesh = n.mesh;
    if (mesh == null) return;
    // (Only the character's pieces, as drawn.)
    final p = n;
    if (!mine.contains(n)) return;
    final ps = mesh.positions;
    for (var i = 0; i + 2 < ps.length; i += 3) {
      final v = world.transformed3(Vector3(ps[i], ps[i + 1], ps[i + 2]));
      final over = v.y - roof(v.z);
      if (over > (up[p.name] ?? -1)) up[p.name] = over;
      final side = v.x.abs() - half;
      if (v.y > 0.9 && side > (out[p.name] ?? -1)) out[p.name] = side;
    }
  });
  String worst(Map<String, double> m) {
    final e = m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return e
        .take(2)
        .map((e) => '${e.key} ${(e.value * 1000).round()} mm')
        .join(', ');
  }

  return 'over lining: ${worst(up)}; past sides (above 0.9 m): ${worst(out)}';
}

int _mul(int a, int b) {
  int ch(int s) => (((a >> s) & 255) * ((b >> s) & 255) / 255).round() << s;
  return (a & 0xFF000000) | ch(16) | ch(8) | ch(0);
}

Future<_File> _read(CarModel m) async {
  final glb = exportCarGlb(m);
  final root = (await loadGltfModel(glb, name: m.body.id)).node;
  _walk(root, (n) {
    n
      ..sortGroup = carSortGroup
      ..sortSlack = carSortSlack;
  });
  return _File(root, glb, _json(glb));
}

final _renderer = GpuRenderer();
final _floorNode = Node(
  name: 'floor',
  mesh: planeMesh(60, 60, split: 30),
  material: Surface(color: _floor, lit: false, fogged: false),
  layer: -1,
);

/// A view: the creator's yaw (0: the right side; pi/2: the front), the
/// pitch, how wide it takes in, and where it looks (creator space: nose
/// +X; null: the middle of the car).
class _View {
  const _View(
    this.name,
    this.yaw,
    this.pitch, {
    this.span = 1.25,
    this.target,
    this.floor = true,
    this.fileTarget = false,
  });
  final String name;
  final double yaw, pitch, span;
  final Vector3? target;
  final bool floor;

  /// [target] is in the file's space already (nose +Z).
  final bool fileTarget;
}

final _nightFloor = Node(
  name: 'floor',
  mesh: planeMesh(60, 60, split: 30),
  material: Surface(color: 0xFF22242C, lit: false, fogged: false),
  layer: -1,
);

const _pi = math.pi;
const _views = [
  _View('front', _pi / 2, -0.06, span: 0.62),
  _View('back', -_pi / 2, -0.06, span: 0.62),
  _View('right side', 0, -0.04, span: 1.06),
  _View('left side', _pi, -0.04, span: 1.06),
  _View('front right', _pi / 4, -0.3, span: 0.95),
  _View('front left', 3 * _pi / 4, -0.3, span: 0.95),
  _View('back right', -_pi / 4, -0.3, span: 0.95),
  _View('back left', -3 * _pi / 4, -0.3, span: 0.95),
  _View('top', 0, -1.5, span: 1.06),
  _View('underside', _pi / 4, 0.75, span: 0.95, floor: false),
];

/// Draws [root] seen as [v] into the cell at ([x], [y]). [file]: nose +Z
/// (a quarter turn from the creator's).
Future<void> _draw(
  ui.Canvas canvas,
  Node root,
  CarModel m,
  _View v,
  double x,
  double y, {
  bool file = true,
  int sky = _bg,
  int ambient = 0xFF9098A0,
  List<Node> extra = const [],
}) async {
  final scene = Scene(
    sky: sky,
    fogNear: 150,
    fogFar: 200,
    ambient: ambient,
    sunDirection: Vector3(-0.5, -1, -0.45),
  );
  if (v.floor) scene.root.add(sky == _bg ? _floorNode : _nightFloor);
  scene.root.add(root);
  for (final n in extra) {
    scene.root.add(n);
  }
  const fov = 14.0;
  final cam = Camera(
    yaw: file ? v.yaw - _pi / 2 : v.yaw,
    pitch: v.pitch,
    fov: fov,
    near: 0.3,
  );
  var t = v.target ?? Vector3(0, m.body.height * 0.45, 0);
  if (file && !v.fileTarget) t = Vector3(-t.z, t.y, t.x);
  final span = v.span * m.body.length;
  cam.position = t - cam.forward * (span / 2 / math.tan(fov / 2 * _pi / 180));
  final img = await _renderer.renderImage(
    scene,
    cam,
    _look,
    width: (_cw - 2).round(),
    height: (_ch - _label - 2).round(),
  );
  canvas.drawImage(img, ui.Offset(x, y + _label), ui.Paint());
  scene.root.children.clear();
}

/// A sheet of cells, [_cols] a row, under a title.
class _Sheet {
  _Sheet(this.title, this.note, int cells) {
    rows = (cells / _cols).ceil();
    w = _cols * _cw;
    h = 64 + rows * _ch;
    canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    _text(canvas, title, 10, 8, size: 18);
    _text(canvas, note, 10, 36, size: 11);
  }
  final String title, note;
  final rec = ui.PictureRecorder();
  late final ui.Canvas canvas;
  late final int rows;
  late final double w, h;
  int _n = 0;

  /// The next cell's corner, labelled.
  (double, double) cell(String label) {
    final x = (_n % _cols) * _cw, y = 64 + (_n ~/ _cols) * _ch;
    _n++;
    // (Wrapped in its own cell, so labels never run into each other.)
    _text(canvas, label, x + 6, y + 3, size: 11, width: _cw - 12, lines: 3);
    return (x, y);
  }

  Future<void> save(String name) async {
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name').writeAsBytesSync(png!.buffer.asUint8List());
  }
}

/// A body's car in one of its colourways (a different one a body).
CarDesign _design(CarBody b, {bool kit = false}) {
  final d = kit ? kittedCar(b.id) : plainCar(b.id);
  final ways = CarKit.colorwaysFor(b.id);
  final i = carBodies.indexOf(b);
  return CarKit.repair(ways[i % ways.length].applyTo(d));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    await _fonts();
    Directory(_out).createSync(recursive: true);
  });

  for (final b in carBodies) {
    if (_onlyBody.isNotEmpty && b.id != _onlyBody) continue;

    test('${b.id}: views', skip: !_wants('views'), () async {
      final s = _Sheet(
        '${b.label}: every side, from its .glb',
        'Rows 1-2: as it starts (a colourway); rows 3-4: kitted '
            '(as much as fits). Read back from the file alone.',
        _views.length * 2,
      );
      for (final kit in [false, true]) {
        final m = buildCarModel(_design(b, kit: kit));
        final f = await _read(m);
        File('$_out/checkup_${b.id}_${kit ? 'kitted' : 'plain'}.glb')
            .writeAsBytesSync(f.glb);
        for (final v in _views) {
          final (x, y) = s.cell('${kit ? 'kitted' : 'plain'}: ${v.name}');
          await _draw(s.canvas, f.root, m, v, x, y);
        }
      }
      await s.save('checkup_${b.id}_views.png');
    });

    test('${b.id}: creator vs file', skip: !_wants('compare'), () async {
      final s = _Sheet(
        '${b.label}: the creator beside its .glb',
        'Creator (nose +X, its own light) and file (read back) from the '
            'same corner: shut, all open, at night (low beam, glow).',
        10,
      );
      final m = buildCarModel(_design(b, kit: true));
      for (final (name, pose) in [
        ('shut, front right', CarPose.shut),
        ('shut, back left', CarPose.shut),
        ('all open, front right', CarPose.allOpen),
        ('all open, back left', CarPose.allOpen),
      ]) {
        final v = name.endsWith('front right') ? _views[4] : _views[7];
        final car = await instantiateCar(m);
        car.pose = pose;
        var (x, y) = s.cell('creator: $name');
        await _draw(s.canvas, car.root, m, v, x, y, file: false);
        car.dispose();
        final f = await _read(m);
        if (pose != CarPose.shut) f.open();
        (x, y) = s.cell('file: $name');
        await _draw(s.canvas, f.root, m, v, x, y);
      }
      const night = CarLights(beam: Beam.low, glow: true, fogs: true);
      final car = await instantiateCar(m, lit: true);
      car.lights = night;
      var (x, y) = s.cell('creator: night (lit by the scene)');
      await _draw(
        s.canvas,
        car.root,
        m,
        _views[4],
        x,
        y,
        file: false,
        sky: 0xFF10121C,
        ambient: 0xFF283048,
      );
      car.dispose();
      final f = await _read(m);
      f.darken();
      f.sw.lights = night;
      (x, y) = s.cell('file: night (darkened, switched)');
      await _draw(
        s.canvas,
        f.root,
        m,
        _views[4],
        x,
        y,
        sky: 0xFF10121C,
        ambient: 0xFF283048,
      );
      await s.save('checkup_${b.id}_compare.png');
    });

    test('${b.id}: open', skip: !_wants('open'), () async {
      final s = _Sheet(
        '${b.label}: what opens, from its .glb',
        'Everything open by the file\'s `opens` extras, the bay shown; '
            'then each part alone; plain and kitted.',
        15,
      );
      for (final kit in [false, true]) {
        final m = buildCarModel(_design(b, kit: kit));
        for (final v in [_views[4], _views[5], _views[6], _views[7]]) {
          final f = await _read(m);
          f.open();
          final (x, y) = s.cell(
            '${kit ? 'kitted' : 'plain'}: all open, ${v.name}',
          );
          await _draw(s.canvas, f.root, m, v, x, y);
        }
        if (kit) continue;
        final probe = await _read(m);
        final ids = [
          for (final n in (probe.json['nodes']! as List).cast<Map>())
            if (n['extras'] is Map && (n['extras'] as Map)['opens'] == true)
              n['name'] as String,
        ];
        for (final id in ids) {
          final f = await _read(m);
          f.open({id});
          final back =
              id.contains('hatch') ||
              id.contains('boot') ||
              id == 'engineCover' ||
              id.contains('tail');
          final left = id.endsWith('left');
          final v = back
              ? (left ? _views[7] : _views[6])
              : (left ? _views[5] : _views[4]);
          final (x, y) = s.cell('plain: $id open');
          await _draw(s.canvas, f.root, m, v, x, y);
        }
        // The bay from above, open.
        final f = await _read(m);
        f.open();
        final shot = m.shots['engine']!;
        final (x, y) = s.cell('plain: engine bay (${f.sw.bayCover})');
        await _draw(
          s.canvas,
          f.root,
          m,
          _View(
            'bay',
            shot.yaw,
            shot.pitch,
            span: shot.span / m.body.length,
            target: shot.target,
          ),
          x,
          y,
        );
      }
      await s.save('checkup_${b.id}_open.png');
    });

    test('${b.id}: night', skip: !_wants('night'), () async {
      final s = _Sheet(
        '${b.label}: lights, switched in its .glb',
        'The file read back, its body darkened (night), the lamps lit by '
            'CarGlbSwitches. Plain, then kitted (fogs, roof lamps, glow).',
        20,
      );
      const low = CarLights(beam: Beam.low);
      final cells = <(String, bool, CarLights, _View)>[
        ('off', false, CarLights.off, _views[4]),
        ('low beam', false, low, _views[0]),
        ('high beam', false, const CarLights(beam: Beam.high), _views[0]),
        ('low beam, tails', false, low, _views[1]),
        ('brakes', false, low.copyWith(brake: true), _views[1]),
        ('reversing', false, low.copyWith(reverse: true), _views[1]),
        (
          'hazards',
          false,
          const CarLights(indicate: Indicate.hazard),
          _views[6],
        ),
        (
          'left indicator',
          false,
          low.copyWith(indicate: Indicate.left),
          _views[5],
        ),
        ('low beam, corner', false, low, _views[4]),
        (
          'hazards on, front',
          false,
          low.copyWith(indicate: Indicate.hazard),
          _views[0],
        ),
        (
          'hazards between flashes, front',
          false,
          low.copyWith(indicate: Indicate.hazard, blink: false),
          _views[0],
        ),
        ('glow + low, side', true, low.copyWith(glow: true), _views[2]),
        (
          'everything on, front',
          true,
          const CarLights(beam: Beam.high, fogs: true, roof: true, glow: true),
          _views[4],
        ),
        (
          'everything on, back',
          true,
          const CarLights(
            beam: Beam.low,
            brake: true,
            fogs: true,
            roof: true,
            glow: true,
          ),
          _views[7],
        ),
        ('glow, from above', true, const CarLights(glow: true), _views[8]),
        ('dials (cabin)', true, low.copyWith(glow: true), _views[8]),
      ];
      for (final (name, kit, lights, v) in cells) {
        final m = buildCarModel(_design(b, kit: kit));
        final f = await _read(m);
        f.darken();
        f.sw.lights = lights;
        var view = v;
        if (name.startsWith('dials')) {
          f.open();
          final c = m.shots['cabin']!;
          view = _View(
            'cabin',
            c.yaw,
            c.pitch,
            span: c.span / m.body.length,
            target: c.target,
          );
        }
        final (x, y) = s.cell('${kit ? 'kitted' : 'plain'}: $name');
        await _draw(
          s.canvas,
          f.root,
          m,
          view,
          x,
          y,
          sky: 0xFF10121C,
          ambient: 0xFF283048,
        );
      }
      await s.save('checkup_${b.id}_night.png');
    });

    test('${b.id}: damage', skip: !_wants('damage'), () async {
      final s = _Sheet(
        '${b.label}: damage stages, switched in its .glb',
        'The whole car at each stage (CarGlbSwitches.damage): plain front '
            'right and back left, kitted front left and back right.',
        16,
      );
      for (final kit in [false, true]) {
        final m = buildCarModel(_design(b, kit: kit));
        final f = await _read(m);
        for (final v in kit ? [_views[5], _views[6]] : [_views[4], _views[7]]) {
          for (final st in DamageStage.values) {
            f.sw.damage = {for (final p in f.sw.damageParts) p: st};
            final (x, y) = s.cell(
              '${kit ? 'kitted' : 'plain'}: ${st.name}, ${v.name}',
            );
            await _draw(s.canvas, f.root, m, v, x, y);
          }
        }
      }
      await s.save('checkup_${b.id}_damage.png');
    });

    test('${b.id}: wheels', skip: !_wants('wheels'), () async {
      final s = _Sheet(
        '${b.label}: every tyre, from its .glb',
        'Each tyre set on the body (repaired as the creator would: the '
            'label says what it got), the front right wheel close up, '
            'then a few whole sides.',
        TyreKind.values.length * 2 + 4,
      );
      CarModel? mud, slick;
      for (final t in TyreKind.values) {
        final d = CarKit.repair(_design(b).withPart(WheelSlots.tyre, t.name));
        final m = buildCarModel(d);
        if (t == TyreKind.mudLug) mud = m;
        if (t == TyreKind.slick) slick = m;
        final f = await _read(m);
        final shot = m.shots['wheel']!;
        final got = d.parts[WheelSlots.tyre];
        final what =
            '${t.label}${got == t.name ? '' : ' -> got $got'}, '
            '${d.parts[WheelSlots.size]}';
        for (final (view, yaw, pitch, span) in [
          ('side', shot.yaw, -0.1, shot.span),
          ('tread (the wheel node alone)', 1.05, -0.35, 0.95),
        ]) {
          final (x, y) = s.cell('$what: $view');
          if (view == 'side') {
            await _draw(
              s.canvas,
              f.root,
              m,
              _View(
                'wheel',
                yaw,
                pitch,
                span: span / m.body.length,
                target: shot.target,
              ),
              x,
              y,
            );
            continue;
          }
          // The front right wheel's node taken out of the file's car,
          // turned a little, on its own.
          Node? wheel, holder;
          _walk(f.root, (n) {
            for (final c in n.children) {
              if (wheel == null && c.name == 'wheel.front.right') {
                wheel = c;
                holder = n;
              }
            }
          });
          if (wheel == null) continue;
          holder!.children.remove(wheel);
          final hub = wheel!.position.clone();
          await _draw(
            s.canvas,
            wheel!,
            m,
            _View(
              'tread',
              yaw,
              pitch,
              span: span / m.body.length,
              target: hub,
              fileTarget: true,
            ),
            x,
            y,
          );
        }
      }
      for (final (name, m, v) in [
        ('mud lug, right side', mud!, _views[2]),
        ('mud lug, from below', mud, _views[9]),
        ('slick, front', slick!, _views[0]),
        ('kitted, right side', buildCarModel(_design(b, kit: true)), _views[2]),
      ]) {
        final f = await _read(m);
        final (x, y) = s.cell(name);
        await _draw(s.canvas, f.root, m, v, x, y);
      }
      await s.save('checkup_${b.id}_wheels.png');
    });

    test('${b.id}: seated', skip: !_wants('seated'), () async {
      final people = [
        (
          'Juno small, hero spikes',
          junoDesign,
          Proportions.min,
          'heroSpikes',
          null,
        ),
        ('Kei middle, afro', keiDesign, 1.0, 'afro', null),
        ('Bo tall, top hat', boDesign, Proportions.max, 'mohawk', 'hat_top'),
        ('Juno tall, mohawk', junoDesign, Proportions.max, 'mohawk', null),
      ];
      final s = _Sheet(
        '${b.label}: people sat from their .glb in its .glb',
        'seatGlbCharacter: the character file\'s carSeats clip, seat '
            'setting and flattened hair, in the car file. Driver door open, '
            'through the side glass, through the windscreen; then the '
            'passenger seats.',
        people.length * 3 + 8,
      );
      final m = buildCarModel(_design(b));
      final notes = <String>[];
      final glbs = <Uint8List>[];
      for (final (name, d, k, hair, hat) in people) {
        final spec = d
            .copyWith(
              hair: hair,
              proportions: Proportions(height: k, legs: k),
              accessories: {...d.accessories, PartSlot.head: ?hat},
            )
            .toSpec();
        final model = FacetModel.holding(
          spec,
          FacetLook.ps1,
          left: true,
          right: true,
        );
        final parts = seatedGlbParts(model, cars: [m]);
        final glb = exportFacetGlb(
          model,
          clips: parts.clips,
          extras: parts.extras,
          hairVariants: parts.hairVariants,
        );
        glbs.add(glb);
        final driverSeat = m.mounts.cabin.driverSeat;
        for (final view in ['door open', 'side glass', 'windscreen']) {
          final f = await _read(m);
          final character = await loadGltfModel(glb, name: name);
          final seatId = (f.extras['seats']! as List)
              .cast<String>()
              .first
              .substring('seat.'.length);
          final e = seatGlbCharacter(
            carGlb: f.glb,
            car: f.root,
            characterGlb: glb,
            character: character,
            seat: seatId,
          );
          updateSkins(f.root);
          final side = driverSeat.hip.z.sign;
          final hip = driverSeat.hip;
          final head = Vector3(hip.x, hip.y + 0.55, hip.z);
          _View v;
          if (view == 'door open') {
            f.open({
              for (final n in (f.json['nodes']! as List).cast<Map>())
                if (n['extras'] is Map &&
                    (n['extras'] as Map)['opens'] == true &&
                    (n['name'] as String).startsWith('door') &&
                    !(n['name'] as String).contains('rear'))
                  n['name'] as String,
            });
            v = _View(
              'door',
              side > 0 ? 0.35 : _pi - 0.35,
              -0.2,
              span: 1.7 / m.body.length,
              target: head,
            );
          } else if (view == 'side glass') {
            v = _View(
              'glass',
              side > 0 ? 0 : _pi,
              -0.05,
              span: 1.6 / m.body.length,
              target: head,
            );
          } else {
            v = _View(
              'screen',
              _pi / 2,
              -0.12,
              span: 1.6 / m.body.length,
              target: Vector3(0, head.y, 0),
            );
          }
          final fits = e == null
              ? 'no seat entry'
              : '${e['fits'] == true ? 'fits' : 'NO: ${e['why']}'}'
                    '${e['flattensHair'] == true ? ', flat hair' : ''}'
                    '${e['grips'] == true ? ', grips' : ''}';
          if (view == 'door open') {
            notes.add('$name, $seatId: $fits; ${_overRoof(f, character.node)}');
          }
          final (x, y) = s.cell('$name: $view; $fits');
          await _draw(s.canvas, f.root, m, v, x, y);
        }
      }
      // Passengers: the middle person and the tall hat in every other
      // seat, every door open, from that seat's side.
      final f0 = await _read(m);
      final seats = (f0.extras['seats']! as List).cast<String>().skip(1);
      for (final seat in seats.take(4)) {
        for (final (who, glb) in [('Kei afro', glbs[1]), ('Bo hat', glbs[2])]) {
          final f = await _read(m);
          final id = seat.substring('seat.'.length);
          final character = await loadGltfModel(glb, name: who);
          final e = seatGlbCharacter(
            carGlb: f.glb,
            car: f.root,
            characterGlb: glb,
            character: character,
            seat: id,
          );
          updateSkins(f.root);
          notes.add(
            '$who, $id: ${e?['fits'] == true ? 'fits' : 'NO: ${e?['why']}'}'
            '${e?['flattensHair'] == true ? ', flat hair' : ''}; '
            '${_overRoof(f, character.node)}',
          );
          f.open();
          var at = Vector3.zero();
          f.root.visit(Matrix4.identity(), (n, world) {
            if (n.name == 'seat_$id') at = world.transformed3(Vector3.zero());
          });
          final (x, y) = s.cell(
            '$who in $id: ${e?['fits'] == true ? 'fits' : e?['why']}',
          );
          await _draw(
            s.canvas,
            f.root,
            m,
            _View(
              'seat',
              at.x < 0 ? 0.25 : _pi - 0.25,
              -0.22,
              span: 1.8 / m.body.length,
              target: at + Vector3(0, 0.45, 0),
              fileTarget: true,
            ),
            x,
            y,
          );
        }
      }
      File('$_out/checkup_${b.id}_seated.txt')
          .writeAsStringSync(notes.join('\n'));
      await s.save('checkup_${b.id}_seated.png');
    });
  }
}
