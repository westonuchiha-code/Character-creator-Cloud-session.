// Fit markers sheet (racing): a few character sizes in a few cars, each
// sat from its own .glb in the car's .glb (seatGlbCharacter), labelled
// with the marker its file says for the driver's seat (green good,
// yellow small, red looks bad) and each conflict in words.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/fit_marker_sheet_test.dart --dart-define=OUT=/some/dir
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
const _bg = 0xFF8C8C90, _floor = 0xFF76767C;
const _cw = 400.0, _ch = 330.0, _label = 100.0;
const _look = RenderOptions(lowRes: 0, wobble: false, fog: false);
const _fov = 14.0;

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

/// The Kei body [h] metres tall (its height slider), bare-headed.
CharacterDesign _kei(double h, {String hair = 'buzzCut', String? hat}) {
  var k = h / keiDesign.toSpec().height;
  for (var i = 0; i < 4; i++) {
    k *=
        h /
        keiDesign.copyWith(proportions: Proportions(height: k)).toSpec().height;
  }
  return keiDesign.copyWith(
    hair: hair,
    proportions: Proportions(height: k),
    accessories: {...keiDesign.accessories}
      ..remove(PartSlot.head)
      ..addAll({PartSlot.head: ?hat}),
  );
}

const _markerColor = {
  'green': 0xFF5BD16A,
  'yellow': 0xFFF2C94C,
  'red': 0xFFF0605A,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    await _fonts();
    Directory(_out).createSync(recursive: true);
  });

  test('fit markers: sizes in cars', () async {
    final people = [
      (
        'child (Bo)',
        boDesign.copyWith(
          hair: 'buzzCut',
          accessories: {...boDesign.accessories}..remove(PartSlot.head),
        ),
      ),
      ('grown-up 1.75 m', _kei(1.75)),
      ('grown-up 2.0 m', _kei(2.0)),
      ('1.85 m, traffic cone', _kei(1.85, hat: 'hat_traffic_cone')),
    ];
    const bodies = ['hotHatch', 'tallWagon', 'roadster', 'retroCoupe'];
    final cars = [
      for (final id in bodies) plainCars.firstWhere((m) => m.body.id == id),
    ];
    final glbs = <Uint8List>[];
    for (final (_, d) in people) {
      final model = FacetModel.holding(
        d.toSpec(),
        FacetLook.ps1,
        left: true,
        right: true,
      );
      final parts = seatedGlbParts(model, cars: cars);
      glbs.add(
        exportFacetGlb(
          model,
          clips: parts.clips,
          extras: parts.extras,
          hairVariants: parts.hairVariants,
        ),
      );
    }
    final s = _Sheet(
      'Fit markers (racing): the driver\'s seat',
      'Each person sat from their own .glb in the car\'s .glb '
          '(seatGlbCharacter), doors open. The label is what the '
          'character file says (extras.fitMarkers.racing): green no '
          'conflicts, yellow something small and barely visible, red '
          'clearly looks bad; each conflict in words with its mm. Nothing '
          'is refused: a red is still sat. Second line: the car file\'s '
          'heights for the Kei body in that seat (green / works).',
      people.length * cars.length,
      cols: people.length,
    );
    for (final m in cars) {
      final seat = m.seats.firstWhere((x) => x.driver);
      for (var i = 0; i < people.length; i++) {
        final (root, glb) = await _readCar(m);
        final ch = await loadGltfModel(glbs[i], name: 'p$i');
        seatGlbCharacter(
          carGlb: glb,
          car: root,
          characterGlb: glbs[i],
          character: ch,
          seat: seat.id,
        );
        _openAll(root, glb);
        updateSkins(root);
        final who =
            ((_json(glbs[i])['extras']! as Map)['fitMarkers']!
                    as Map)[racingProfile]!
                as Map;
        final mk = (who['seats']! as List).cast<Map>().firstWhere(
          (e) => e['body'] == m.body.id && e['seat'] == seat.id,
        );
        final carMk =
            (((((_json(glb)['extras']! as Map)['fitMarkers']!
                                as Map)[racingProfile]!
                            as Map)['seats']!
                        as Map)[seat.id]!
                    as Map)['bodies']!
                as Map;
        final kei = carMk[keiDesign.body]! as Map;
        final marker = mk['marker'] as String;
        final extra = [
          for (final c in ((mk['conflicts'] as List?) ?? const []).cast<Map>())
            '${(c['level'] as String).toUpperCase()}: ${c['says']}',
        ].join('; ');
        final (x, y) = s.cell(
          '${m.body.label}: ${people[i].$1} (${who['height']} m)\n'
          'car file, Kei body: green ${kei['green']} works ${kei['works']}',
        );
        _text(
          s.canvas,
          extra.isEmpty ? 'GREEN: no conflicts' : extra,
          x + 6,
          y + 34,
          size: 12,
          width: _cw - 12,
          color: _markerColor[marker]!,
        );
        var at = Vector3.zero();
        root.visit(Matrix4.identity(), (n, world) {
          if (n.name == 'seat_${seat.id}') {
            at = world.transformed3(Vector3.zero());
          }
        });
        await _render(
          s.canvas,
          [root],
          _camera(
            at.x > 0 ? math.pi / 2 - 0.35 : -math.pi / 2 + 0.35,
            -0.18,
            2.1,
            at + Vector3(0, 0.45, 0),
          ),
          x,
          y,
        );
      }
    }
    await s.save('fit_markers_racing.png');
  }, timeout: const Timeout(Duration(minutes: 10)));
}
