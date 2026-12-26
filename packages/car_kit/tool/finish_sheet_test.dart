// The plan's last parts (CAR_MODS_PLAN.md, 10m5), on every body, as
// exported: each .glb read back and drawn by the GPU renderer.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/finish_sheet_test.dart --dart-define=OUT=/some/dir
//   (SHEETS=a1,a2... for some of them, ONLY=<body id> for one body)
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
  tail,
  nose3,
  cutaway,
  arch,
  bonnet,
  // (Close on the part named by a 'focus:<name start>' entry: from ahead
  // and low, or from ahead and above.)
  focusFront,
  focusAbove,
  focusRear,
  focusSide,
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
    for (final n in (json['nodes']! as List).cast<Map<String, Object?>>()) {
      final e = n['extras'];
      if (e is! Map || e['opens'] != true || !ids.contains(n['name'])) {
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

  /// The box of the shown nodes whose names start with [start].
  (Vector3, Vector3)? boxOf(String start) {
    final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
    var any = false;
    root.visit(Matrix4.identity(), (n, w) {
      final p = n.mesh?.positions;
      if (p == null || !n.visible || !n.name.startsWith(start)) return;
      any = true;
      for (var i = 0; i + 2 < p.length; i += 3) {
        final v = w.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
        Vector3.min(lo, v, lo);
        Vector3.max(hi, v, hi);
      }
    });
    return any ? (lo, hi) : null;
  }

  /// Drawn as [view] has it (the file's nose is +Z, its right -X).
  Future<ui.Image> draw({
    int w = 300,
    int h = 225,
    _View view = _View.wide,
    CarLights lights = CarLights.off,
    String? focus,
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
    final fb = focus == null ? null : boxOf(focus);
    final fc = fb == null ? Vector3(0, top * 0.5, nose) : (fb.$1 + fb.$2) / 2;
    final fs = fb == null ? 0.6 : math.max(0.25, (fb.$2 - fb.$1).length);
    final (at, from) = switch (view) {
      _View.focusFront => _look(fc, -0.5, 0.2, 1, 0.5 + fs * 1.6),
      _View.focusAbove => _look(fc, -0.35, 0.55, 1, 0.5 + fs * 1.6),
      _View.focusRear => _look(fc, -0.5, 0.12, -1, 0.5 + fs * 1.6),
      _View.focusSide => _look(fc, -1, 0.15, 0.25, 0.5 + fs * 1.6),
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
      // (The front wheel's arch, from ahead and to the side.)
      _View.arch => _look(
        Vector3(-0.55, 0.42, nose * 0.55),
        -0.9,
        0.25,
        0.55,
        2.3,
      ),
      // (The bonnet, or a cab-over's nose, from ahead and above.)
      _View.bonnet => _look(
        Vector3(0, top * 0.55, nose - 0.45),
        -0.35,
        0.5,
        0.8,
        2.9,
      ),
      _View.cutaway => _look(
        Vector3(0, top * 0.45, 0),
        -0.55,
        0.85,
        0.6,
        5.0 + top * 0.7,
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
      _View.tail => _look(Vector3(0, 0.5, tail + 0.25), -0.55, 0.18, -0.8, 2.6),
      _View.nose3 => _look(Vector3(0, 0.5, nose - 0.25), -0.55, 0.12, 0.8, 2.6),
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
      final asked = design(preset, row);
      final d = CarKit.repair(asked);
      final shown = await _Shown.of(d)
        ..open(open);
      // ('cut!': the roof, its lining, the glass and the back door off,
      // to see what is in the back.)
      if (open.contains('cut!')) {
        const top = ['roof', 'headliner', 'glass', 'visor', 'louvre', 'hatch'];
        shown.root.visit(Matrix4.identity(), (n, _) {
          if (top.any(n.name.startsWith)) n.visible = false;
        });
      }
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
        focus: [
          for (final o in open)
            if (o.startsWith('focus:')) o.substring(6),
        ].firstOrNull,
        w: cw.round(),
        h: ch.round(),
        // ('lit!': the lights on.)
        // ('lit!': the lights on; 'beacon!': the beacons on too.)
        lights: open.contains('beacon!')
            ? CarLights.night.copyWith(
                beacon: true,
                beaconLeft: true,
                beaconRight: true,
              )
            : open.contains('lit!')
            ? CarLights.night
            : CarLights.off,
      );
      canvas.drawImage(
        image,
        ui.Offset(left + c * cw, head + r * ch),
        ui.Paint(),
      );
      // (A part the body has no room for: why, from its fit marker.)
      String? why;
      for (final e in asked.parts.entries) {
        if (why != null || d.parts[e.key] == e.value) continue;
        final o = CarKit.slot(e.key)?.option(e.value);
        if (o == null) continue;
        why =
            CarKit.fitProblem(o, CarKit.bodyOf(d)) ??
            CarKit.comboProblem(d, o) ??
            'Not with the rest';
      }
      if (why != null) {
        canvas.drawRect(
          ui.Rect.fromLTWH(left + c * cw, head + r * ch + ch - 30, cw, 24),
          ui.Paint()..color = const ui.Color(0xCC30323A),
        );
        _text(
          canvas,
          why,
          left + c * cw + 8,
          head + r * ch + ch - 26,
          size: 12,
        );
      }
    }
  }
  final sheet = await rec.endRecording().toImage(w.round(), h.round());
  final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/$file').writeAsBytesSync(png!.buffer.asUint8List());
}

CarDesign _with(CarDesign d, Map<String, String> parts) =>
    d.copyWith(parts: {...d.parts, ...parts});

Map<String, String> _hurt(String stage) => {
  for (final p in const [
    'bumper.front',
    'bumper.rear',
    'headlight.right',
    'headlight.left',
    'bonnet',
    'roofGear',
    'bedTop',
    'shopBox',
    'door.right',
  ])
    p: stage,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);

  test(
    'the plan\'s last parts on every body',
    timeout: const Timeout(Duration(minutes: 90)),
    () async {
      await _fonts();
      Directory(_out).createSync(recursive: true);
      final presets = [
        for (final p in CarKit.presets)
          if (_only.isEmpty || p.body == _only) p,
      ];
      final which = const String.fromEnvironment('SHEETS', defaultValue: 'all');
      bool want(String s) => which == 'all' || which.split(',').contains(s);
      _Cell part(
        String title,
        Map<String, String> parts,
        _View view, {
        String? damage,
        Set<String> open = const {},
      }) => (
        title,
        (p, _) {
          final d = _with(p, parts);
          return damage == null ? d : d.copyWith(damage: _hurt(damage));
        },
        open,
        view,
      );
      for (final (id, file, title, cells) in _groups(part)) {
        if (!want(id)) continue;
        await _sheet(file, title, presets, cells, cw: 340, ch: 255);
      }
    },
  );
}

typedef _Part = _Cell Function(
  String title,
  Map<String, String> parts,
  _View view, {
  String? damage,
  Set<String> open,
});

List<(String, String, String, List<_Cell>)> _groups(_Part part) => [
  (
    'a1',
    'finish_a1_bumpers.png',
    'Rally and winch bumpers, step rear bumper: every body (the 4x4\'s hang '
        'below its line)',
    [
      part('Winch', {'bumperF': 'winch'}, _View.nose3),
      part('Rally + fog lamps', {
        'bumperF': 'rally',
        'fogLamps': 'roundYellow',
      }, _View.nose3),
      part(
        'Winch, wrecked',
        {'bumperF': 'winch'},
        _View.nose3,
        damage: 'wrecked',
      ),
      part('Step rear', {'bumperR': 'step'}, _View.tail),
      part(
        'Step rear, damaged',
        {'bumperR': 'step'},
        _View.tail,
        damage: 'damaged',
      ),
    ],
  ),
  (
    'a2',
    'finish_a2_intercooler.png',
    'Front-mount intercooler on every body: in the bay on front engines, a '
        'show core with looping hoses on the others',
    [
      part('Front-mount', {
        'engine': 'turboThree',
        'intercooler': 'front',
      }, _View.nose3),
      part('Core in the grille', {
        'engine': 'turboThree',
        'intercooler': 'front',
        'grille': 'intercooler',
      }, _View.nose3),
      part('With oil cooler + chin', {
        'engine': 'turboThree',
        'intercooler': 'front',
        'oilCooler': 'front',
        'chin': 'splitter',
      }, _View.nose3),
      part('Front-mount, side', {
        'engine': 'turboThree',
        'intercooler': 'front',
      }, _View.side),
      part(
        'Wrecked',
        {'engine': 'turboThree', 'intercooler': 'front'},
        _View.nose3,
        damage: 'wrecked',
      ),
    ],
  ),
  (
    'a3',
    'finish_a3_quad_lamps.png',
    'Quad round headlamps (twin round each side) on every body',
    [
      part('Twin round', {'headlights': 'roundTwin'}, _View.front),
      part('Twin round', {'headlights': 'roundTwin'}, _View.nose3),
      part('With yellow fogs, chrome blade', {
        'headlights': 'roundTwin',
        'fogLamps': 'roundYellow',
        'bumperF': 'overrider',
      }, _View.nose3),
      part(
        'Lit',
        {'headlights': 'roundTwin'},
        _View.nose3,
        open: const {'lit!'},
      ),
      part(
        'Damaged',
        {'headlights': 'roundTwin'},
        _View.nose3,
        damage: 'damaged',
      ),
    ],
  ),
  (
    'a4',
    'finish_a4_roof_racks.png',
    'Roof rack, basket and ladder rack on every body (the Roadster\'s short '
        'roof too), and on the high roof',
    [
      part('Rack', {'roofRack': 'rack'}, _View.wide),
      part('Basket', {'roofRack': 'basket'}, _View.wide),
      part('Ladder rack', {'roofRack': 'ladder'}, _View.wide),
      part('Basket on the high roof', {
        'roofRack': 'basket',
        'top': 'highRoof',
      }, _View.wide),
      part(
        'Ladder, damaged',
        {'roofRack': 'ladder'},
        _View.wide,
        damage: 'damaged',
      ),
    ],
  ),
  (
    'a3c',
    'finish_a3_quad_lamps_close.png',
    'Twin round headlights, close',
    [
      part('Twin round', {'headlights': 'roundTwin'}, _View.close),
    ],
  ),
  (
    'a5',
    'finish_a5_box_back.png',
    'Box back on every body (the shop box with no bed: on the body behind '
        'the front doors; double doors at its back)',
    [
      part('Box back', {
        'backFit': 'shopBox',
        'rearCabin': 'cargoFloor',
      }, _View.wide),
      part('From behind', {
        'backFit': 'shopBox',
        'rearCabin': 'cargoFloor',
      }, _View.rearLeft),
      part(
        'Hatch and doors open',
        {'backFit': 'shopBox', 'rearCabin': 'cargoFloor'},
        _View.rear,
        open: const {'box.hatch', 'box.door.right', 'box.door.left'},
      ),
      part(
        'Damaged',
        {'backFit': 'shopBox', 'rearCabin': 'cargoFloor'},
        _View.rearLeft,
        damage: 'damaged',
      ),
    ],
  ),
  (
    'a6',
    'finish_a6_fitted_backs.png',
    'Camper, show van, camp kitchen and sound wall reworked to each body\'s '
        'room, seen from above with the roof and glass off (no room even '
        'reworked: the reason, as its file marks it)',
    [
      part(
        'Camper',
        {'backFit': 'camper', 'rearCabin': 'cargoFloor'},
        _View.cutaway,
        open: const {'cut!'},
      ),
      part(
        'Show van',
        {'backFit': 'showVan', 'rearCabin': 'cargoFloor'},
        _View.cutaway,
        open: const {'cut!'},
      ),
      part(
        'Camp kitchen',
        {'backFit': 'campKit', 'rearCabin': 'cargoFloor'},
        _View.cutaway,
        open: const {'cut!'},
      ),
      part(
        'Sound wall',
        {'backFit': 'soundWall', 'rearCabin': 'cargoFloor'},
        _View.cutaway,
        open: const {'cut!'},
      ),
      part(
        'Camper, damaged',
        {'backFit': 'camper', 'rearCabin': 'cargoFloor'},
        _View.cutaway,
        damage: 'damaged',
        open: const {'cut!'},
      ),
    ],
  ),
  (
    'b1',
    'finish_b1_flares_lamps_bonnet.png',
    'Riveted over-fenders in three sizes, smoked headlamp covers, square '
        'yellow fog pods, the bonnet bulge',
    [
      part('Riveted, slim', {'overfenders': 'rivetedSlim'}, _View.arch),
      part('Riveted', {'overfenders': 'riveted'}, _View.arch),
      part('Riveted, wide', {'overfenders': 'rivetedWide'}, _View.arch),
      part('Smoked covers', {'lightCovers': 'smoked'}, _View.nose),
      part('Square yellow fogs', {'fogLamps': 'squareYellow'}, _View.nose),
      part('Bulge', {'bonnet': 'bulge'}, _View.bonnet),
      part(
        'Bulge, flares damaged',
        {'bonnet': 'bulge', 'overfenders': 'rivetedWide'},
        _View.bonnet,
        damage: 'damaged',
      ),
    ],
  ),
  (
    'b2',
    'finish_b2_windows_tail_redlamps.png',
    'Porthole and teardrop windows, the long tail with its fins, red front '
        'lamps (lit as beacons)',
    [
      part('Porthole', {'bubbles': 'porthole'}, _View.side),
      part('Porthole, behind', {'bubbles': 'porthole'}, _View.rear),
      part('Teardrop', {'bubbles': 'teardrop'}, _View.side),
      part('Long tail', {'bumperR': 'longTail'}, _View.rearLeft),
      part('Long tail, close', {'bumperR': 'longTail'}, _View.tail),
      part('Long tail, side', {'bumperR': 'longTail'}, _View.side),
      part(
        'Long tail, back open',
        {'bumperR': 'longTail'},
        _View.side,
        open: const {'hatch'},
      ),
      part(
        'Long tail, damaged',
        {'bumperR': 'longTail'},
        _View.rearLeft,
        damage: 'damaged',
      ),
      part('Red front lamps', {'noseStrip': 'redLamps'}, _View.nose),
      part(
        'Red lamps lit',
        {'noseStrip': 'redLamps'},
        _View.nose,
        open: const {'beacon!'},
      ),
    ],
  ),
  (
    'b3',
    'finish_b3_pipes_horns_bumper.png',
    'Centre exhaust cluster, single takeyari, air horns on the dash, the '
        'oil cooler pipe, the microcar bumper',
    [
      part('Centre cluster', {'exhaust': 'centre'}, _View.tail),
      part('Single takeyari', {'exhaust': 'takeyariSingle'}, _View.rearLeft),
      part('Air horns on the dash', {'ornament': 'airHorns'}, _View.bonnet),
      part('Oil cooler pipe', {'oilCooler': 'pipe'}, _View.nose3),
      part('Microcar bumper', {'bumperF': 'micro'}, _View.nose),
      part(
        'Microcar bumper, damaged',
        {'bumperF': 'micro'},
        _View.nose,
        damage: 'damaged',
      ),
    ],
  ),
  (
    'b4',
    'finish_b4_close_ups.png',
    'Close up: bonnet bulge, square yellow fog pods, air horns on the dash, '
        'the oil cooler pipe, the microcar bumper',
    [
      part(
        'Bonnet bulge',
        {'bonnet': 'bulge'},
        _View.focusAbove,
        open: const {'focus:bonnet.addon'},
      ),
      part(
        'Square yellow fogs',
        {'fogLamps': 'squareYellow'},
        _View.focusFront,
        open: const {'focus:fog.'},
      ),
      part(
        'Square yellow fogs, lit',
        {'fogLamps': 'squareYellow'},
        _View.focusFront,
        open: const {'focus:fog.', 'lit!'},
      ),
      part(
        'Air horns on the dash',
        {'ornament': 'airHorns'},
        _View.focusAbove,
        open: const {'focus:dash.ornament'},
      ),
      part(
        'Oil cooler pipe',
        {'oilCooler': 'pipe'},
        _View.focusFront,
        open: const {'focus:cooler.oil'},
      ),
      part(
        'Microcar bumper',
        {'bumperF': 'micro'},
        _View.focusFront,
        open: const {'focus:bumper.front'},
      ),
      part(
        'Centre exhaust, close',
        {'exhaust': 'centre'},
        _View.focusRear,
        open: const {'focus:chassis.exhaust'},
      ),
      part(
        'Porthole, close',
        {'bubbles': 'porthole'},
        _View.focusSide,
        open: const {'focus:bubble.'},
      ),
      part(
        'Stock bumper, to compare',
        const {},
        _View.focusFront,
        open: const {'focus:bumper.front'},
      ),
    ],
  ),
  (
    'c1',
    'finish_c1_microcar_bumper.png',
    'The microcar bumper (photo 102) at the usual distance, the stock '
        'bumper beside it; then close, and damaged',
    [
      part('Stock bumper', const {}, _View.wide),
      part('Microcar bumper', {'bumperF': 'micro'}, _View.wide),
      part('Microcar, front', {'bumperF': 'micro'}, _View.front),
      part('Microcar, nose', {'bumperF': 'micro'}, _View.nose),
      part('Microcar, lower half two-tone', {
        'bumperF': 'micro',
        'twoTone': 'halves',
      }, _View.wide),
      part(
        'Microcar, damaged',
        {'bumperF': 'micro'},
        _View.nose,
        damage: 'damaged',
      ),
    ],
  ),
];
