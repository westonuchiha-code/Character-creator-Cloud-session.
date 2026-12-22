// Size sheets: every body's real size, read back from its exported .glb,
// with Character Creator people standing beside it and driving it (from
// their own character .glb, seatGlbCharacter), measured:
//   size_overview.png      all nine bodies from the side and the front,
//                          the smallest, a middle and the tallest person
//                          standing beside each; length, width, height
//                          and wheelbase drawn on
//   size_<body>.png        in the driver's seat: the tallest grown-up who
//                          looks right in that body with the biggest hair
//                          and with the biggest hat, and a middle one with
//                          the biggest hat; close up and as a player sees
//                          it
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/size_sheet_test.dart --dart-define=OUT=/some/dir
//   (BODY=<id> draws one body's seat sheet; TAG=before names the files)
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

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _onlyBody = String.fromEnvironment('BODY');
const _tag = String.fromEnvironment('TAG');
const _bg = 0xFF8C8C90, _floor = 0xFF76767C;
const _cw = 480.0, _ch = 360.0, _label = 54.0;
const _look = RenderOptions(lowRes: 0, wobble: false, fog: false);
const _fov = 14.0;

String get _suffix => _tag.isEmpty ? '' : '_$_tag';

void _text(
  ui.Canvas c,
  String s,
  double x,
  double y, {
  double size = 12,
  double width = 2400,
  int color = 0xFFF2F2F4,
}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: ui.Color(color)))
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

/// A car read back from its file alone.
Future<(Node, Uint8List)> _readCar(CarModel m) async {
  final glb = exportCarGlb(m);
  final root = (await loadGltfModel(glb, name: m.body.id)).node;
  _walk(root, (n) {
    n
      ..sortGroup = carSortGroup
      ..sortSlack = carSortSlack;
  });
  return (root, glb);
}

/// Opens every part the file says opens.
void _openAll(Node root, Uint8List glb) {
  final named = <String, Node>{};
  _walk(root, (n) => named.putIfAbsent(n.name, () => n));
  for (final n in (_json(glb)['nodes']! as List).cast<Map<String, Object?>>()) {
    final e = n['extras'];
    if (e is! Map || e['opens'] != true) continue;
    final node = named[n['name']];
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
}

/// How far the character's meshes (as drawn) come over the file's roof
/// lining (`cabin.lining`), the worst, metres.
double _overLining(Node car, Uint8List glb, Node who) {
  final cabin = (_json(glb)['extras']! as Map)['cabin']! as Map;
  final lining = [
    for (final e in (cabin['lining']! as List).cast<List>())
      ((e[0] as num).toDouble(), (e[1] as num).toDouble()),
  ];
  double roof(double z) {
    if (z <= lining.first.$1) return lining.first.$2;
    for (var i = 1; i < lining.length; i++) {
      final (z0, y0) = lining[i - 1];
      final (z1, y1) = lining[i];
      if (z <= z1) return y0 + (y1 - y0) * (z - z0) / (z1 - z0);
    }
    return lining.last.$2;
  }

  final mine = <Node>{};
  _walk(who, mine.add);
  updateSkins(car);
  var worst = -1.0;
  car.visit(Matrix4.identity(), (n, world) {
    final mesh = n.mesh;
    if (mesh == null || !mine.contains(n) || !n.visible) return;
    final ps = mesh.positions;
    for (var i = 0; i + 2 < ps.length; i += 3) {
      final v = world.transformed3(Vector3(ps[i], ps[i + 1], ps[i + 2]));
      worst = math.max(worst, v.y - roof(v.z));
    }
  });
  return worst;
}

final _renderer = GpuRenderer();
final _floorNode = Node(
  name: 'floor',
  mesh: planeMesh(60, 60, split: 30),
  material: Surface(color: _floor, lit: false, fogged: false),
  layer: -1,
);

/// The camera for a view of [yaw] (file space: nose +Z) taking in [span]
/// metres of height... wide, at [target].
Camera _camera(double yaw, double pitch, double span, Vector3 target) {
  final cam = Camera(yaw: yaw, pitch: pitch, fov: _fov, near: 0.3);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(_fov / 2 * math.pi / 180));
  return cam;
}

/// Where [p] lands in a [w]x[h] picture taken by [cam].
ui.Offset _project(Camera cam, Vector3 p, double w, double h) {
  final v = cam.view.transformed3(p.clone());
  final t = math.tan(_fov * math.pi / 360);
  return ui.Offset(
    w / 2 + v.x / -v.z / t * h / 2,
    h / 2 - v.y / -v.z / t * h / 2,
  );
}

Future<void> _render(
  ui.Canvas canvas,
  List<Node> nodes,
  Camera cam,
  double x,
  double y,
) async {
  final scene = Scene(
    sky: _bg,
    fogNear: 150,
    fogFar: 200,
    ambient: 0xFF9098A0,
    sunDirection: Vector3(-0.5, -1, -0.45),
  );
  scene.root.add(_floorNode);
  for (final n in nodes) {
    scene.root.add(n);
  }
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

/// A measuring line from [a] to [b] (picture space) with [label].
void _dim(ui.Canvas c, ui.Offset a, ui.Offset b, String label, ui.Offset at) {
  final paint = ui.Paint()
    ..color = const ui.Color(0xFFFFE04A)
    ..strokeWidth = 1.5;
  c.drawLine(a, b, paint);
  final d = b - a;
  final n = ui.Offset(-d.dy, d.dx) / d.distance * 5;
  c.drawLine(a - n, a + n, paint);
  c.drawLine(b - n, b + n, paint);
  _text(c, label, at.dx, at.dy, size: 13, color: 0xFFFFE04A);
}

class _Sheet {
  _Sheet(this.title, this.note, int cells, {this.cols = 4}) {
    rows = (cells / cols).ceil();
    w = cols * _cw;
    h = 84 + rows * _ch;
    canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    _text(canvas, title, 10, 8, size: 20);
    _text(canvas, note, 10, 40, size: 12, width: w - 20);
  }
  final String title, note;
  final int cols;
  final rec = ui.PictureRecorder();
  late final ui.Canvas canvas;
  late final int rows;
  late final double w, h;
  int _n = 0;

  (double, double) cell(String label) {
    final x = (_n % cols) * _cw, y = 84 + (_n ~/ cols) * _ch;
    _n++;
    _text(canvas, label, x + 6, y + 3, size: 11, width: _cw - 12);
    return (x, y);
  }

  Future<void> save(String name) async {
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name').writeAsBytesSync(png!.buffer.asUint8List());
  }
}

String _m(double v) => '${v.toStringAsFixed(2)} m';

/// The people: the smallest and the tallest every slider allows, and a
/// middle one.
CharacterDesign _smallest() => boDesign.copyWith(
  proportions: const Proportions(
    height: Proportions.min,
    legs: Proportions.min,
    head: Proportions.min,
  ),
  tweaks: const BodyTweaks(torsoLength: -1, neckLength: -1),
);
CharacterDesign _tallest() => keiDesign.copyWith(
  proportions: const Proportions(
    height: Proportions.max,
    legs: Proportions.max,
    head: Proportions.max,
  ),
  tweaks: const BodyTweaks(torsoLength: 1, neckLength: 1),
);

/// The tallest person's biggest hair (no hat) and biggest hat (over their
/// own hair): the most each stands over the head.
(String, double, String, double) _biggest() {
  final t = _tallest();
  var hair = ('', -1.0), hat = ('', -1.0);
  for (final h in FacetParts.inSlot(PartSlot.hair)) {
    final m = FacetModel.build(
      t
          .copyWith(
            hair: h.id,
            accessories: {...t.accessories}..remove(PartSlot.head),
          )
          .toSpec(),
      FacetLook.ps1,
    );
    final up = headwearProfile(
      m,
      hair: true,
    ).fold(-1.0, (a, e) => math.max(a, e.$2));
    if (up > hair.$2) hair = (h.id, up);
  }
  for (final h in FacetParts.inSlot(PartSlot.head)) {
    final m = FacetModel.build(
      t.copyWith(accessories: {...t.accessories, PartSlot.head: h.id}).toSpec(),
      FacetLook.ps1,
    );
    final up = headwearProfile(m).fold(-1.0, (a, e) => math.max(a, e.$2));
    if (up > hat.$2) hat = (h.id, up);
  }
  return (hair.$1, hair.$2, hat.$1, hat.$2);
}

Future<GltfModel> _loadPerson(Uint8List glb, String name) =>
    loadGltfModel(glb, name: name);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    await _fonts();
    Directory(_out).createSync(recursive: true);
  });

  test('overview: every body with people beside it', () async {
    if (_onlyBody.isNotEmpty) return;
    final standing = <(String, double, Uint8List)>[];
    for (final (n, d) in [
      ('smallest', _smallest()),
      ('middle', keiDesign),
      ('tallest', _tallest()),
    ]) {
      final model = FacetModel.build(d.toSpec(), FacetLook.ps1);
      standing.add((n, model.spec.height, exportFacetGlb(model)));
    }
    final s = _Sheet(
      'Every car body, to scale, with people beside it$_suffix',
      'Read back from each car\'s .glb. Beside each: the smallest person '
          '(${_m(standing[0].$2)}), a middle one (${_m(standing[1].$2)}) '
          'and the tallest every slider allows (${_m(standing[2].$2)}). '
          'Side view, then the front. Yellow: the real measures.',
      carBodies.length * 2,
      cols: 6,
    );
    for (final b in carBodies) {
      final m = buildCarModel(CarKit.repair(CarDesign(parts: {'body': b.id})));
      final c = m.mounts.cabin;
      final seat = c.driverSeat;
      final headroom = c.headroomY - seat.cushionY;
      for (final front in [false, true]) {
        final (root, _) = await _readCar(m);
        final people = <Node>[];
        for (var i = 0; i < standing.length; i++) {
          final p = await _loadPerson(standing[i].$3, standing[i].$1);
          // Beside the car's left side (file +x faces the camera), along it.
          p.node.position = front
              ? Vector3(b.width / 2 + 0.35 + i * 0.5, 0, b.length / 2 + 0.4)
              : Vector3(
                  b.width / 2 + 0.45,
                  0,
                  b.length / 2 - 0.4 - i * (b.length - 0.8) / 2,
                );
          people.add(p.node);
        }
        final h = _ch - _label - 2;
        final cam = front
            ? _camera(math.pi * 0.0, -0.04, 2.6, Vector3(0.45, 1.05, 0))
            : _camera(math.pi / 2, -0.03, 2.6, Vector3(0, 1.05, 0));
        final (x, y) = s.cell(
          front
              ? '${b.label}: front. Inside ${_m(2 * c.doorHalfWidth)} wide '
                    'at the doors'
              : '${b.label}: ${_m(b.length)} x ${_m(b.width)} x '
                    '${_m(b.height)}; driver\'s headroom over the cushion '
                    '${_m(headroom)}',
        );
        await _render(s.canvas, [root, ...people], cam, x, y);
        final w = _cw - 2;
        ui.Offset p(Vector3 v) =>
            _project(cam, v, w, h) + ui.Offset(x, y + _label);
        if (!front) {
          final z0 = -b.length / 2, z1 = b.length / 2, xs = b.width / 2;
          final a = p(Vector3(xs, 0.04, z1)), bb = p(Vector3(xs, 0.04, z0));
          _dim(
            s.canvas,
            a,
            bb,
            'length ${_m(b.length)}',
            bb + const ui.Offset(4, 4),
          );
          final fa = b.length / 2 - b.frontAxleS,
              ra = b.length / 2 - b.rearAxleS;
          final wa = p(Vector3(xs, 0.15, fa)), wb = p(Vector3(xs, 0.15, ra));
          _dim(
            s.canvas,
            wa,
            wb,
            'wheelbase ${_m(b.wheelbase)}',
            ui.Offset((wa.dx + wb.dx) / 2 - 40, wa.dy - 18),
          );
          final ha = p(Vector3(xs, 0, z0 - 0.15)),
              hb = p(Vector3(xs, b.height, z0 - 0.15));
          _dim(s.canvas, ha, hb, _m(b.height), hb + const ui.Offset(-50, -16));
        } else {
          final za = b.length / 2;
          final a = p(Vector3(-b.width / 2, 0.06, za)),
              bb = p(Vector3(b.width / 2, 0.06, za));
          _dim(
            s.canvas,
            a,
            bb,
            'width ${_m(b.width)}',
            a + const ui.Offset(0, 4),
          );
        }
      }
    }
    await s.save('size_overview$_suffix.png');
  });

  for (final b in carBodies) {
    if (_onlyBody.isNotEmpty && b.id != _onlyBody) continue;
    test('${b.id}: adults in the driver\'s seat', () async {
      final (hairId, hairUp, hatId, hatUp) = _biggestCache ??= _biggest();
      final m = buildCarModel(CarKit.repair(CarDesign(parts: {'body': b.id})));
      final tall = _tallestDriver(b.id);
      final mid = keiDesign;
      final people = [
        (
          'tallest that looks right (${_m(tall.toSpec().height)}), '
              'biggest hair $hairId',
          tall.copyWith(
            hair: hairId,
            accessories: {...tall.accessories}..remove(PartSlot.head),
          ),
        ),
        (
          'tallest that looks right, biggest hat $hatId',
          tall.copyWith(
            accessories: {...tall.accessories, PartSlot.head: hatId},
          ),
        ),
        (
          'middle (${_m(mid.toSpec().height)}), biggest hat $hatId',
          mid.copyWith(accessories: {...mid.accessories, PartSlot.head: hatId}),
        ),
      ];
      final glbs = <Uint8List>[];
      for (final (_, d) in people) {
        final model = FacetModel.holding(
          d.toSpec(),
          FacetLook.ps1,
          left: true,
          right: true,
        );
        final parts = seatedGlbParts(model, cars: [m]);
        glbs.add(
          exportFacetGlb(
            model,
            clips: parts.clips,
            extras: parts.extras,
            hairVariants: parts.hairVariants,
          ),
        );
      }
      final seat = m.seats.firstWhere((s) => s.driver);
      final c = m.mounts.cabin;
      final s = _Sheet(
        '${b.label}$_suffix: ${_m(b.length)} long, ${_m(b.width)} wide, '
            '${_m(b.height)} high; the driver',
        'From each person\'s own .glb sat in the car\'s .glb '
            '(seatGlbCharacter). Left: close up, doors open; middle: from the '
            'front, doors shut; right: the empty front seat from its own '
            'side, doors open (a hat taken off lies on it). Biggest hair: $hairId '
            '(${(hairUp * 100).round()} cm over the head); biggest hat: '
            '$hatId (${(hatUp * 100).round()} cm). Roof lining '
            '${_m(c.headroomY + m.lift)} up, inside '
            '${_m(2 * c.doorHalfWidth)} wide at the doors.',
        people.length * 3,
        cols: 3,
      );
      for (var i = 0; i < people.length; i++) {
        for (final view in ['in', 'front', 'beside']) {
          final outside = view == 'front';
          final (root, glb) = await _readCar(m);
          final ch = await _loadPerson(glbs[i], 'p$i');
          final e = seatGlbCharacter(
            carGlb: glb,
            car: root,
            characterGlb: glbs[i],
            character: ch,
            seat: seat.id,
          );
          if (!outside) _openAll(root, glb);
          updateSkins(root);
          final over = _overLining(root, glb, ch.node);
          var at = Vector3.zero(), beside = Vector3.zero();
          Vector3? hat;
          root.visit(Matrix4.identity(), (n, world) {
            if (n.name == 'seat_${seat.id}') {
              at = world.transformed3(Vector3.zero());
            }
            if (n.name ==
                    'seat_${e?['hatOff'] == null ? '' : (e!['hatOff']! as Map)['seat']}' ||
                (e?['hatOff'] == null &&
                    n.name.startsWith('seat_front') &&
                    n.name != 'seat_${seat.id}')) {
              beside = world.transformed3(Vector3.zero());
            }
            if (n.name.startsWith('hatOff') && n.mesh != null) {
              hat = world.transformed3(Vector3.zero());
            }
          });
          final (x, y) = s.cell(
            '${people[i].$1}\n'
            '${e?['grips'] == true ? 'hands on the wheel' : 'HANDS OFF the wheel'}; '
            '${over > 0.003 ? 'THROUGH the roof ${(over * 1000).round()} mm' : 'under the roof'}'
            '${e?['flattensHair'] == true ? ', hair flattened' : ''}'
            '${e?['hatOff'] != null ? ', hat off on the other seat' : ''}\n'
            'seat set: down ${((e?['drop'] as num? ?? 0) * 100).round()} cm, '
            'leaned back ${((e?['recline'] as num? ?? 0) * 180 / math.pi).round()}°',
          );
          // ignore: avoid_print
          print(
            '${b.id} $i $view: hat at $hat, '
            '${over > 0.003 ? 'THROUGH ${(over * 1000).round()} mm' : 'under'}, '
            'grips ${e?['grips']}, hatOff ${e?['hatOff'] != null}',
          );
          await _render(
            s.canvas,
            [root],
            view == 'beside'
                ? _camera(
                    beside.x > 0 ? math.pi / 2 - 0.3 : -math.pi / 2 + 0.3,
                    -0.45,
                    1.7,
                    beside + Vector3(0, 0.2, 0),
                  )
                : outside
                ? _camera(
                    at.x > 0 ? 0.55 : -0.55,
                    -0.22,
                    2.0,
                    Vector3(0, 0.85, at.z),
                  )
                : _camera(
                    at.x > 0 ? math.pi / 2 - 0.25 : -math.pi / 2 + 0.25,
                    -0.2,
                    1.9,
                    at + Vector3(0, 0.45, 0),
                  ),
            x,
            y,
          );
        }
      }
      await s.save('size_${b.id}$_suffix.png');
    });
  }
}

/// The tallest grown-up who looks right driving each body (the head under
/// the roof, the hands on the wheel, nothing out through the doors or
/// windows or over the passenger seat): the Kei and Juno bodies' height
/// slider measured, the lower of the two (the Roadster: with the biggest
/// hair, flattened under its low top).
const _tallestLooksRight = {
  'hotHatch': 2.04,
  'keiTruck': 2.03,
  'keiVan': 2.11,
  'tallWagon': 2.01,
  'roadster': 1.85,
  'gullwingCoupe': 1.87,
  'microVan': 2.06,
  'retroCoupe': 1.87,
  'kei4x4': 1.98,
};

/// The Kei body as tall as [_tallestLooksRight] for [body].
CharacterDesign _tallestDriver(String body) {
  final want = _tallestLooksRight[body]!;
  var k = want / keiDesign.toSpec().height;
  for (var i = 0; i < 4; i++) {
    final h = keiDesign
        .copyWith(proportions: Proportions(height: k))
        .toSpec()
        .height;
    k *= want / h;
  }
  return keiDesign.copyWith(proportions: Proportions(height: k));
}

(String, double, String, double)? _biggestCache;
