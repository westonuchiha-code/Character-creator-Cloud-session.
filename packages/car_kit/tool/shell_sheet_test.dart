// The parts that cut into the shell (open top, pop-up and high roofs,
// bubble and roof windows, twin rear doors), as exported: each .glb read
// back and drawn by the GPU renderer, on every body.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/shell_sheet_test.dart --dart-define=OUT=/some/dir
//   (SHEETS=open,... for some of them, ONLY=<body id>,... for some bodies)
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _only = String.fromEnvironment('ONLY');

final _renderer = GpuRenderer();

void _text(ui.Canvas c, String s, double x, double y, {double size = 12}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 2400));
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

void _walk(Node n, void Function(Node) f) {
  f(n);
  for (final c in n.children) {
    _walk(c, f);
  }
}

/// The blended materials of a read-back file drawn see-through.
void _blend(Node n) {
  n
    ..sortGroup = carSortGroup
    ..sortSlack = carSortSlack;
  for (final s in [n.material, ...?n.parts?.map((p) => p.$3)]) {
    if (s == null) continue;
    final clear = switch (s.name) {
      'glass' => carGlass,
      'lens' => carLens,
      'film' => carFilm,
      'plastic' => Clear.plastic,
      _ => null,
    };
    if (clear != null) {
      s
        ..clear = clear
        ..doubleSided = true
        ..color = s.color | 0xFF000000;
    }
  }
  for (final c in n.children) {
    _blend(c);
  }
}

enum _View {
  wide,
  nose,
  close,
  front,
  side,
  rear,
  rearLeft,
  sideLeft,
  hatch,
  inside,
  photo,
  low,
  top,
  over,
}

/// A car read back from its file.
class _Shown {
  _Shown(this.root, this.sw, this.json);
  final Node root;
  final CarGlbSwitches sw;
  final Map<String, Object?> json;

  static Future<_Shown> of(CarDesign d) async {
    final glb = exportCarGlb(buildCarModel(d), look: FacetLook.clean);
    final root = (await loadGltfModel(glb, name: d.body)).node;
    _blend(root);
    final bd = ByteData.sublistView(glb);
    final len = bd.getUint32(12, Endian.little);
    final json = jsonDecode(
      utf8.decode(Uint8List.sublistView(glb, 20, 20 + len)),
    ) as Map<String, Object?>;
    return _Shown(root, CarGlbSwitches(root, glb), json);
  }

  /// Opens the parts named in [ids], by the file's `opens` extras.
  void open(Set<String> ids) {
    final named = <String, Node>{};
    _walk(root, (n) => named.putIfAbsent(n.name, () => n));
    // (What is inside the body until a part opens, shown as a game
    // would: only with it open.)
    for (final n in (json['nodes']! as List).cast<Map<String, Object?>>()) {
      final e = n['extras'];
      if (e is Map && e['showsWith'] is String) {
        named[n['name'] as String]?.visible = ids.contains(e['showsWith']);
      }
    }
    for (final n in (json['nodes']! as List).cast<Map<String, Object?>>()) {
      final e = n['extras'];
      if (e is! Map ||
          e['opens'] != true ||
          !ids.contains(e['opensWith'] ?? n['name'])) {
        continue;
      }
      final node = named[n['name'] as String];
      if (node == null) continue;
      // (A sliding door: slid, in the file's own axes.)
      if (e['slide'] case final List sl) {
        node.position += Vector3(
          (sl[0] as num).toDouble(),
          (sl[1] as num).toDouble(),
          (sl[2] as num).toDouble(),
        );
        continue;
      }
      final a = (e['axis']! as List).cast<num>();
      node.rotation =
          Quaternion.axisAngle(
            Vector3(a[0].toDouble(), a[1].toDouble(), a[2].toDouble()),
            (e['openAngle']! as num).toDouble(),
          ) *
          node.rotation;
    }
  }

  late final (Vector3, Vector3) box = () {
    final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
    root.visit(Matrix4.identity(), (n, w) {
      final p = n.mesh?.positions;
      if (p == null || !n.visible) return;
      for (var i = 0; i + 2 < p.length; i += 3) {
        final v = w.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
        Vector3.min(lo, v, lo);
        Vector3.max(hi, v, hi);
      }
    });
    return (lo, hi);
  }();

  /// Drawn as [view] has it (the file's nose is +Z, its right -X).
  Future<ui.Image> draw({
    int w = 300,
    int h = 225,
    _View view = _View.wide,
    CarLights lights = CarLights.off,
  }) async {
    sw.lights = lights;
    final s = Scene(
      sky: 0xFF9CB4CC,
      ambient: 0xFFB0B4BC,
      sunColor: 0xFFE8E0D0,
      sunDirection: Vector3(-0.4, -1, 0.5),
      fogNear: 200,
      fogFar: 300,
    )..root.add(root);
    final top = box.$2.y, nose = box.$2.z, tail = box.$1.z;
    final (at, from) = switch (view) {
      _View.wide => _look(
        Vector3(0, top * 0.5, 0),
        -0.56,
        0.3,
        0.75,
        5.2 + top * 1.1,
      ),
      _View.nose => _look(Vector3(-0.1, 0.62, nose - 0.3), -0.5, 0.22, 0.8, 3),
      _View.close => _look(
        Vector3(-0.05, (box.$1.y + top) * 0.28 + 0.3, nose - 0.1),
        -0.5,
        0.2,
        0.8,
        2.1,
      ),
      _View.photo => _look(
        Vector3(0.1, top * 0.5, nose * 0.45),
        0.42,
        0.05,
        1,
        6.2,
      ),
      _View.front => _look(Vector3(0, 0.62, nose), 0, 0.08, 1, 3.3),
      _View.low => _look(Vector3(0, 0.42, nose - 0.25), -0.8, 0.1, 1, 3.4),
      _View.top => _look(
        Vector3(0, top * 0.6, nose * 0.3),
        -0.5,
        0.75,
        0.75,
        5.6 + top,
      ),
      _View.over => _look(
        Vector3(0, top * 0.55, 0),
        -0.55,
        0.9,
        -0.45,
        4.2 + top * 0.8,
      ),
      _View.side => _look(Vector3(0, top * 0.48, 0), -1, 0.08, 0.1, 6.6),
      _View.rear => _look(
        Vector3(0, top * 0.5, 0),
        -0.6,
        0.3,
        -0.75,
        5.2 + top * 1.1,
      ),
      _View.rearLeft => _look(
        Vector3(0, top * 0.5, 0),
        0.6,
        0.3,
        -0.75,
        5.2 + top * 1.1,
      ),
      _View.sideLeft => _look(Vector3(0, top * 0.48, 0), 1, 0.08, 0.1, 6.6),
      _View.hatch => _look(
        Vector3(0.3, top * 0.5, tail * 0.3),
        1,
        0.25,
        0.45,
        7.4,
      ),
      _View.inside => _look(
        Vector3(0, top * 0.62, tail * 0.42),
        1,
        0.05,
        0.1,
        3.4,
      ),
    };
    final dd = at - from;
    final cam = Camera(
      yaw: math.atan2(-dd.x, -dd.z),
      pitch: math.asin(dd.y / dd.length),
      fov: 34,
      near: 0.05,
    )..position = from;
    final image = await _renderer.renderImage(
      s,
      cam,
      RenderOptions.clean,
      width: w,
      height: h,
    );
    s.root.children.clear();
    return image;
  }
}

(Vector3, Vector3) _look(
  Vector3 at,
  double x,
  double y,
  double z,
  double far,
) => (at, at + (Vector3(x, y, z)..normalize()) * far);

typedef _Cell = (
  String title,
  CarDesign Function(CarDesign preset, int row) design,
  Set<String> open,
  _View view,
);

/// A sheet: [cells] across, [presets] down, each car read back from its
/// exported file.
Future<void> _sheet(
  String file,
  String title,
  List<CarDesign> presets,
  List<_Cell> cells, {
  double cw = 300,
  double ch = 225,
}) async {
  const head = 60.0, left = 110.0;
  final w = left + cw * cells.length, h = head + ch * presets.length;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, w, h),
    ui.Paint()..color = const ui.Color(0xFF30323A),
  );
  _text(canvas, title, 12, 8, size: 18);
  for (final (c, cell) in cells.indexed) {
    _text(canvas, cell.$1, left + c * cw + 6, head - 20, size: 11);
  }
  for (final (r, preset) in presets.indexed) {
    final row = CarKit.presets.indexWhere((p) => p.body == preset.body);
    _text(canvas, CarKit.bodyOf(preset).label, 8, head + r * ch + ch / 2 - 8);
    for (final (c, (_, design, open, view)) in cells.indexed) {
      final d = CarKit.repair(design(preset, row));
      final shown = await _Shown.of(d)
        ..open(open);
      // ('loose!': what broke off a wrecked exhaust shown too, set down
      // behind the car as a game would fling it.)
      if (open.contains('loose!')) {
        for (final n in shown.sw.looseOf('exhaust')) {
          n.visible = true;
          n.position += Vector3(0, 0.25, -0.75);
        }
      }
      final image = await shown.draw(
        view: view,
        w: cw.round(),
        h: ch.round(),
        // ('lit!': the lights on.)
        lights: open.contains('lit!') ? CarLights.night : CarLights.off,
      );
      canvas.drawImage(
        image,
        ui.Offset(left + c * cw, head + r * ch),
        ui.Paint(),
      );
    }
  }
  final sheet = await rec.endRecording().toImage(w.round(), h.round());
  final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/$file').writeAsBytesSync(png!.buffer.asUint8List());
}

CarDesign _with(CarDesign d, Map<String, String> parts) =>
    d.copyWith(parts: {...d.parts, ...parts});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);

  test(
    'the shell cuts on every body',
    timeout: const Timeout(Duration(minutes: 60)),
    () async {
      await _fonts();
      Directory(_out).createSync(recursive: true);
      final presets = [
        for (final p in CarKit.presets)
          if (_only.isEmpty || _only.split(',').contains(p.body)) p,
      ];
      final which = const String.fromEnvironment('SHEETS', defaultValue: 'all');
      bool want(String s) => which == 'all' || which.split(',').contains(s);
      CarDesign Function(CarDesign, int) top(
        String id, [
        DamageStage? stage,
        String? part,
      ]) => (p, _) {
        final d = CarKit.repair(_with(p, {'top': id}));
        return stage == null ? d : damageAll(d, stage);
      };
      if (want('open')) {
        await _sheet(
          'shell_open_top.png',
          'Open top on every body (each car read back from its exported '
              '.glb)',
          presets,
          [
            ('Stock', top('stock'), const {}, _View.wide),
            ('Open top', top('open'), const {}, _View.wide),
            ('From above', top('open'), const {}, _View.top),
            ('Side', top('open'), const {}, _View.side),
            ('From behind', top('open'), const {}, _View.rear),
            ('Over the back', top('open'), const {}, _View.over),
            (
              'Windows down',
              top('open'),
              CarPose.windowsDown.open.keys.toSet(),
              _View.wide,
            ),
          ],
          cw: 380,
          ch: 290,
        );
      }
      if (want('pop')) {
        await _sheet(
          'shell_pop_top.png',
          'Pop-up top on every body (each car read back from its exported '
              '.glb)',
          presets,
          [
            ('Stock', top('stock'), const {}, _View.wide),
            ('Shut', top('popTop'), const {}, _View.wide),
            ('Open', top('popTop'), const {popTopLid}, _View.wide),
            ('Side, open', top('popTop'), const {popTopLid}, _View.side),
            ('From behind', top('popTop'), const {popTopLid}, _View.rear),
            ('Shut, side', top('popTop'), const {}, _View.side),
          ],
          cw: 380,
          ch: 290,
        );
      }
      if (want('high')) {
        await _sheet(
          'shell_high_roof.png',
          'High roof on every body (each car read back from its exported '
              '.glb)',
          presets,
          [
            ('Stock', top('stock'), const {}, _View.wide),
            ('High roof', top('highRoof'), const {}, _View.wide),
            ('Side', top('highRoof'), const {}, _View.side),
            ('From behind', top('highRoof'), const {}, _View.rear),
            (
              'With a basket',
              (p, _) => CarKit.repair(
                _with(p, {'top': 'highRoof', 'roofRack': 'basket'}),
              ),
              const {},
              _View.wide,
            ),
            (
              'Doors open',
              top('highRoof'),
              CarPose.allOpen.open.keys.toSet(),
              _View.wide,
            ),
          ],
          cw: 380,
          ch: 290,
        );
      }
      if (want('gwdoors')) {
        // The Gullwing Coupe's doors under a hardtop: still gull-wings,
        // hinged along the hard roof's edge.
        final doors = {
          ...CarPose.allOpen.open.keys.where((k) => k.startsWith('door.')),
        };
        final gw = [
          for (final p in presets)
            if (p.body == 'gullwingCoupe') p,
        ];
        if (gw.isNotEmpty) {
          await _sheet(
            'shell_gullwing_doors.png',
            'Gullwing Coupe: doors open, stock and under the hardtop tops',
            gw,
            [
              for (final t in ['stock', 'highRoof', 'popTop']) ...[
                ('$t: doors open', top(t), doors, _View.front),
                (
                  '$t: from behind',
                  top(t),
                  {...doors, popTopLid},
                  _View.rearLeft,
                ),
              ],
            ],
            cw: 380,
            ch: 290,
          );
        }
      }
      if (want('topdamage')) {
        await _sheet(
          'shell_top_damage.png',
          'Pop-up top and high roof damaged (every part at each stage)',
          presets,
          [
            for (final t in ['popTop', 'highRoof'])
              for (final st in DamageStage.values.skip(1))
                (
                  '${t == 'popTop' ? 'Pop-up' : 'High'}: ${st.label}',
                  top(t, st),
                  t == 'popTop' ? const {popTopLid} : const <String>{},
                  _View.wide,
                ),
          ],
          cw: 300,
          ch: 230,
        );
      }
      if (want('windows')) {
        CarDesign Function(CarDesign, int) win(Map<String, String> parts) =>
            (p, _) => CarKit.repair(_with(p, parts));
        await _sheet(
          'shell_windows.png',
          'Bubble windows and roof windows on every body (each car read '
              'back from its exported .glb)',
          presets,
          [
            ('Stock', top('stock'), const {}, _View.wide),
            ('Bubbles', win({'bubbles': 'bubble'}), const {}, _View.wide),
            ('Bubbles, side', win({'bubbles': 'bubble'}), const {}, _View.side),
            (
              'Bubbles, behind',
              win({'bubbles': 'bubble'}),
              const {},
              _View.rear,
            ),
            (
              'Roof windows',
              win({'roofWindows': 'strip'}),
              const {},
              _View.top,
            ),
            (
              'Both, wrecked',
              (p, _) => damageAll(
                CarKit.repair(
                  _with(p, {'bubbles': 'bubble', 'roofWindows': 'strip'}),
                ),
                DamageStage.wrecked,
              ),
              const {},
              _View.wide,
            ),
          ],
          cw: 380,
          ch: 290,
        );
      }
      if (want('doors')) {
        CarDesign Function(CarDesign, int) twin() =>
            (p, _) =>
                CarKit.repair(_with(p, {'rearDoors': 'twin', 'wing': 'none'}));
        const open = {'hatch', 'engineCover'};
        await _sheet(
          'shell_rear_doors.png',
          'Twin rear doors on every body, shut and open (each car read back '
              'from its exported .glb)',
          presets,
          [
            ('Stock, open', top('stock'), open, _View.rear),
            ('Twin, shut', twin(), const <String>{}, _View.rear),
            ('Twin, open, rear left', twin(), open, _View.rearLeft),
            ('Twin, open', twin(), open, _View.rear),
            ('Twin, open, above', twin(), open, _View.over),
            (
              'Twin, wrecked',
              (p, i) => damageAll(twin()(p, i), DamageStage.wrecked),
              const <String>{},
              _View.rear,
            ),
          ],
          cw: 380,
          ch: 290,
        );
      }
      if (want('openclose')) {
        await _sheet(
          'shell_open_close.png',
          'Open top close up',
          presets,
          [
            ('Nose', top('open'), const {}, _View.close),
            ('Over', top('open'), const {}, _View.over),
            ('Inside', top('open'), const {}, _View.inside),
            ('Hatch', top('open'), const {}, _View.hatch),
          ],
          cw: 600,
          ch: 450,
        );
      }
      if (want('opendamage')) {
        await _sheet(
          'shell_open_top_damage.png',
          'Open top damaged (every part at each stage) and opened',
          presets,
          [
            (
              'Doors open',
              top('open'),
              CarPose.allOpen.open.keys.toSet(),
              _View.wide,
            ),
            ('Beat up', top('open', DamageStage.beatUp), const {}, _View.wide),
            ('Damaged', top('open', DamageStage.damaged), const {}, _View.wide),
            ('Wrecked', top('open', DamageStage.wrecked), const {}, _View.rear),
          ],
          cw: 380,
          ch: 290,
        );
      }
    },
  );
}
