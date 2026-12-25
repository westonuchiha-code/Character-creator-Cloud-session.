// The parts from the owner's Japan photos (master list 10m3), as
// exported: each .glb read back and drawn by the GPU renderer, on every
// body.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/japan_sheet_test.dart --dart-define=OUT=/some/dir
//   (SHEETS=front,box,close... for some of them, ONLY=<body id> for one
//   body, REF=<photo> to set a photo beside the close-up)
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
const _ref = String.fromEnvironment('REF');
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
    'the Japan photos\' parts on every body',
    timeout: const Timeout(Duration(minutes: 60)),
    () async {
      await _fonts();
      Directory(_out).createSync(recursive: true);
      final presets = [
        for (final p in CarKit.presets)
          if (_only.isEmpty || p.body == _only) p,
      ];
      final which = const String.fromEnvironment('SHEETS', defaultValue: 'all');
      bool want(String s) => which == 'all' || which.split(',').contains(s);

      CarDesign look(CarDesign p, int i) =>
          shopLooks[i % shopLooks.length].applyTo(p);
      CarDesign blue(CarDesign p, int _) => shopLooks[0].applyTo(p);
      if (want('stock')) {
        await _sheet('japan_stock.png', 'Every body as it is', presets, [
          ('Stock: nose', (p, _) => p, const {}, _View.nose),
          ('Stock: front', (p, _) => p, const {}, _View.front),
          ('Stock: side', (p, _) => p, const {}, _View.side),
        ]);
      }
      if (want('front')) {
        await _sheet(
          'japan_front.png',
          'The retro front on every body: ribbed panel, round pods, chunky '
              'bumper (each car read back from its exported .glb)',
          presets,
          [
            ('All three, a look a body', look, const {}, _View.close),
            ('Front', look, const {}, _View.front),
            (
              'Ribbed panel alone (stock paint)',
              (p, _) => _with(p, {'grille': 'ribbed'}),
              const {},
              _View.close,
            ),
            (
              'Round pods alone',
              (p, _) => _with(p, {'headlights': 'roundPod'}),
              const {},
              _View.close,
            ),
            (
              'Chunky bumper alone',
              (p, _) => _with(p, {'bumperF': 'chunky'}),
              const {},
              _View.close,
            ),
            ('Stock', (p, _) => p, const {}, _View.close),
          ],
          cw: 400,
          ch: 300,
        );
      }
      if (want('faces')) {
        _Cell lamp(String title, String id, [Set<String> open = const {}]) =>
            (title, (p, _) => _with(p, {'headlights': id}), open, _View.close);
        await _sheet(
          'faces_lamps.png',
          'The new headlights, each alone on every body in its stock paint '
              '(each car read back from its exported .glb)',
          presets,
          [
            lamp('Round eyes', 'roundEyes'),
            lamp('Frog eyes', 'frogEye'),
            lamp('Pop-up lids, shut', 'popUp'),
            lamp('Pop-up lids, open', 'popUp', const {'lamps'}),
            lamp('Cut-in', 'cutIn'),
            lamp('Box four', 'boxFour'),
            lamp('Slim', 'slim'),
          ],
          cw: 360,
          ch: 270,
        );
      }
      if (want('faceparts')) {
        _Cell part(String title, Map<String, String> parts, _View view) =>
            (title, (p, _) => _with(p, parts), const {}, view);
        await _sheet(
          'faces_parts.png',
          'The chrome bar grille and the two new front bumpers, each alone '
              '(each car read back from its exported .glb)',
          presets,
          [
            part('Chrome bars', {'grille': 'chromeBar'}, _View.close),
            part('Chrome blade', {'bumperF': 'overrider'}, _View.close),
            part('Wide mouth', {'bumperF': 'wideMouth'}, _View.close),
            part('Wide mouth, front', {'bumperF': 'wideMouth'}, _View.front),
            ('Stock', (p, _) => p, const {}, _View.close),
          ],
          cw: 400,
          ch: 300,
        );
      }
      if (want('facesets')) {
        const sets = <(String, Map<String, String>, Map<String, int>)>[
          (
            'Retro: round eyes, chrome bars, chrome blade',
            {
              'headlights': 'roundEyes',
              'grille': 'chromeBar',
              'bumperF': 'overrider',
            },
            {'paint': 0xFFE9D48A},
          ),
          (
            'Frog eyes, no grille, chrome blade',
            {
              'headlights': 'frogEye',
              'grille': 'delete',
              'bumperF': 'overrider',
            },
            {'paint': 0xFF8CC8E8},
          ),
          (
            'Box four, chrome bars, chunky bumper',
            {
              'headlights': 'boxFour',
              'grille': 'chromeBar',
              'bumperF': 'chunky',
            },
            {'paint': 0xFFD8A21E, 'accent': 0xFF202226},
          ),
          (
            'Slim, no grille, wide mouth',
            {'headlights': 'slim', 'grille': 'delete', 'bumperF': 'wideMouth'},
            {'paint': 0xFF2A56C8, 'accent': 0xFF202226},
          ),
          (
            'Pop-up lids (shut), wide mouth',
            {'headlights': 'popUp', 'grille': 'delete', 'bumperF': 'wideMouth'},
            {'paint': 0xFFD8362A},
          ),
          (
            'Cut-in, mesh grille, full aero',
            {'headlights': 'cutIn', 'grille': 'mesh', 'bumperF': 'aero'},
            {'paint': 0xFFF1EBD8},
          ),
        ];
        await _sheet(
          'faces_sets.png',
          'Whole fronts on every body (each car read back from its exported '
              '.glb)',
          presets,
          [
            for (final (title, parts, colors) in sets)
              (
                title,
                (p, _) => _with(p, {
                  ...parts,
                  'twoTone': 'mono',
                  'livery': 'none',
                }).copyWith(colors: {...p.colors, ...colors}),
                const {},
                _View.close,
              ),
          ],
          cw: 400,
          ch: 300,
        );
      }
      if (want('stripe')) {
        // (Paint, the band, its fine line: the first is the photo's.)
        const sets = [
          (0xFFF4F1E6, 0xFFF0802A, 0xFF5A3A22),
          (0xFF2BA8A4, 0xFFF4EBD2, 0xFF1D2B5C),
          (0xFFF2D640, 0xFF5A2DA8, 0xFFF4F1E6),
          (0xFF1D2B5C, 0xFFF08CB4, 0xFFF2D640),
          (0xFF9BE0C0, 0xFFD8362A, 0xFF202226),
          (0xFF202226, 0xFFB6E04A, 0xFFF4F1E6),
          (0xFFF29CC0, 0xFF1E8C8A, 0xFFF4F1E6),
          (0xFFF0802A, 0xFFF4F1E6, 0xFF1D2B5C),
          (0xFF7EC8F0, 0xFF202A5C, 0xFFF2C81E),
        ];
        CarDesign Function(CarDesign, int) striped(int shift) => (p, i) {
          final (paint, band, line) = sets[(i + shift) % sets.length];
          return _with(p, {
            'livery': 'businessStripe',
            'twoTone': 'mono',
            'paintFinish': 'solid',
          }).copyWith(
            colors: {
              ...p.colors,
              'paint': paint,
              'livery1': band,
              'livery2': line,
            },
          );
        };
        await _sheet(
          'japan_stripe.png',
          'The business stripe (a livery, two colours) on every body (each '
              'car read back from its exported .glb)',
          presets,
          [
            ('Front corner', striped(0), const {}, _View.wide),
            ('Side', striped(0), const {}, _View.side),
            ('Rear corner', striped(0), const {}, _View.rear),
            (
              'Kerb side, another colour set',
              striped(4),
              const {},
              _View.hatch,
            ),
            (
              'The photo\'s colours',
              (p, _) => striped(0)(p, 0),
              const {},
              _View.side,
            ),
          ],
          cw: 440,
          ch: 320,
        );
      }
      if (want('combos')) {
        const front = {
          'grille': 'ribbed',
          'headlights': 'roundPod',
          'bumperF': 'chunky',
        };
        CarDesign Function(CarDesign, int) on(Map<String, String> more) =>
            (p, i) => _with(look(p, i), more);
        await _sheet(
          'japan_combos.png',
          'The retro front with what else stands at the nose (each car read '
              'back from its exported .glb)',
          presets,
          [
            (
              'Rally lamps, tow strap',
              on({...front, 'fogLamps': 'rallyPods', 'towHook': 'strap'}),
              const {},
              _View.close,
            ),
            (
              'Round fogs, eyelids',
              on({
                ...front,
                'fogLamps': 'roundYellow',
                'lightCovers': 'eyelids',
              }),
              const {},
              _View.close,
            ),
            (
              'Square fogs, clear covers, hook',
              on({
                ...front,
                'fogLamps': 'square',
                'lightCovers': 'clear',
                'towHook': 'steel',
              }),
              const {},
              _View.close,
            ),
            (
              'Bull bar over the panel and pods',
              on({'bumperF': 'bullBar'}),
              const {},
              _View.close,
            ),
            ('Push bar', on({'bumperF': 'pushBar'}), const {}, _View.close),
            (
              'Winch bumper, yellow film',
              on({'bumperF': 'winch', 'lightCovers': 'yellow'}),
              const {},
              _View.close,
            ),
          ],
          cw: 400,
          ch: 300,
        );
      }
      final beds = [
        for (final p in presets)
          if (CarKit.repair(blue(p, 0)).parts['backFit'] == 'shopBox') p,
      ];
      if (want('box')) {
        const hatch = {'box.hatch'};
        await _sheet(
          'japan_box.png',
          'The shop box, shut and open, on every body with a bed (each car '
              'read back from its exported .glb)',
          beds,
          [
            ('Shut', blue, const {}, _View.wide),
            ('Shut: kerb side', blue, const {}, _View.hatch),
            ('Hatch open', blue, hatch, _View.hatch),
            ('Open: inside', blue, hatch, _View.inside),
            ('Rear', blue, const {}, _View.rear),
            ('Side', blue, const {}, _View.side),
          ],
          cw: 480,
          ch: 400,
        );
        await _sheet(
          'japan_box_looks.png',
          'The shop looks (each car read back from its exported .glb)',
          beds,
          [
            for (final (i, l) in shopLooks.indexed)
              (
                l.label + (l.faithful ? ' (the photo\'s)' : ''),
                (p, _) => l.applyTo(p),
                i.isOdd ? const {'box.hatch'} : const <String>{},
                i.isOdd ? _View.hatch : _View.wide,
              ),
          ],
          cw: 440,
          ch: 380,
        );
      }
      if (want('trike')) {
        const three = {'nose': 'cowlTwin'};
        await _sheet(
          'japan_three_wheel.png',
          'The three-wheeler nose on every body (each car read back from '
              'its exported .glb)',
          presets,
          [
            ('Three-wheeler', (p, _) => _with(p, three), const {}, _View.wide),
            (
              'Low, front corner',
              (p, _) => _with(p, three),
              const {},
              _View.low,
            ),
            (
              'One lamp, front',
              (p, _) => _with(p, {'nose': 'cowlSingle'}),
              const {},
              _View.front,
            ),
            ('Side', (p, _) => _with(p, three), const {}, _View.side),
            (
              'Bonnet-open pose (nothing opens)',
              (p, _) => _with(p, {...three, 'engineView': 'model'}),
              const {'bonnet'},
              _View.wide,
            ),
            (
              'Lifted, off-road tyres',
              (p, _) =>
                  _with(p, {...three, 'ride': 'lifted', 'tyre': 'offroad'}),
              const {},
              _View.low,
            ),
            (
              'Slammed',
              (p, _) => _with(p, {...three, 'ride': 'slammed'}),
              const {},
              _View.low,
            ),
          ],
          cw: 400,
          ch: 300,
        );
      }
      if (want('extras')) {
        // The seven small parts of the kei faces, each on every body.
        const all = {
          'mirrors': 'fender',
          'bonnet': 'scoop',
          'overfenders': 'bubble',
          'sideLouvres': 'slats',
          'louvres': 'slats',
          'tyre': 'whitewall',
          'aerial': 'whip',
          'cornerLamps': 'amber',
        };
        await _sheet(
          'faces_extras.png',
          'Stalk mirrors, scoop, arch flares, side and rear louvres, '
              'whitewalls, whip aerial and bumper corner indicators on '
              'every body (each car read back from its exported .glb)',
          presets,
          [
            ('All of them', (p, _) => _with(p, all), const {}, _View.wide),
            ('Front', (p, _) => _with(p, all), const {}, _View.nose),
            ('Side', (p, _) => _with(p, all), const {}, _View.side),
            ('Rear', (p, _) => _with(p, all), const {}, _View.rear),
            (
              'Twin vents',
              (p, _) => _with(p, {...all, 'bonnet': 'twinVents'}),
              const {},
              _View.nose,
            ),
            (
              'Vented race, riveted flares',
              (p, _) => _with(p, {
                ...all,
                'bonnet': 'ventedRace',
                'overfenders': 'riveted',
              }),
              const {},
              _View.nose,
            ),
          ],
          cw: 400,
          ch: 300,
        );
      }
      if (want('pipes')) {
        // The show exhausts, each on every body.
        await _sheet(
          'mods_pipes.png',
          'Show exhausts on every body: four tips, side pipes, and the '
              'takeyari pipes in six forms (each car read back from its '
              'exported .glb)',
          presets,
          [
            for (final (label, id, view) in const [
              ('Quad tips', 'quad', _View.rearLeft),
              ('Side pipes', 'sidePipes', _View.sideLeft),
              ('Takeyari', 'takeyari', _View.rearLeft),
              ('Upright', 'takeyariTall', _View.rearLeft),
              ('Crossed', 'takeyariCross', _View.rearLeft),
              ('Over the roof', 'takeyariRoof', _View.rearLeft),
              ('Lightning (painted)', 'takeyariZigzag', _View.rearLeft),
              ('Lightning', 'takeyariZigzag', _View.sideLeft),
              ('Organ pipes', 'takeyariOrgan', _View.rearLeft),
            ])
              (
                label,
                (p, _) => _with(p, {
                  'exhaust': id,
                  'engine': 'stockThree',
                  if (label.contains('painted')) 'pipeFinish': 'painted',
                }),
                const <String>{},
                view,
              ),
          ],
          cw: 340,
          ch: 300,
        );
      }
      if (want('nose')) {
        // What is hung on the nose, each on every body, and damaged.
        CarDesign Function(CarDesign, int) nose(
          Map<String, String> parts, [
          DamageStage? stage,
        ]) => (p, _) {
          final d = _with(p, parts);
          return stage == null ? d : damagePart(d, 'bumper.front', stage);
        };
        const all = {
          'chin': 'deppa',
          'canards': 'twin',
          'oilCooler': 'front',
          'noseSpare': 'nose',
        };
        await _sheet(
          'mods_nose.png',
          'Nose parts on every body: six chins, canards, an exposed oil '
              'cooler, a nose spare; last columns: beat up, damaged and '
              'wrecked with the front bumper (each car read back from its '
              'exported .glb)',
          presets,
          [
            (
              'Splitter on rods',
              nose({'chin': 'splitter'}),
              const {},
              _View.nose,
            ),
            ('Deppa shelf', nose({'chin': 'deppa'}), const {}, _View.nose),
            ('Deppa point', nose({'chin': 'deppaPoint'}), const {}, _View.nose),
            ('Jaw scoops', nose({'chin': 'jaws'}), const {}, _View.nose),
            ('Tusk blocks', nose({'chin': 'tusks'}), const {}, _View.nose),
            (
              'Billboard nose',
              nose({'chin': 'billboard'}),
              const {},
              _View.nose,
            ),
            (
              'Twin canards, oil cooler',
              nose({'canards': 'twin', 'oilCooler': 'front'}),
              const {},
              _View.nose,
            ),
            (
              'Nose spare, canards',
              nose({'noseSpare': 'nose', 'canards': 'single'}),
              const {},
              _View.nose,
            ),
            ('All, side', nose(all), const {}, _View.side),
            (
              'All, beat up',
              nose(all, DamageStage.beatUp),
              const {},
              _View.nose,
            ),
            (
              'All, damaged',
              nose(all, DamageStage.damaged),
              const {},
              _View.nose,
            ),
            (
              'All, wrecked',
              nose(all, DamageStage.wrecked),
              const {},
              _View.nose,
            ),
          ],
          cw: 340,
          ch: 280,
        );
      }
      if (want('wings')) {
        // The show wings, each on every body, and damaged with the boot.
        CarDesign Function(CarDesign, int) wing(
          String id, [
          DamageStage? stage,
        ]) => (p, _) {
          final d = _with(p, {'wing': id});
          return stage == null ? d : damagePart(d, 'boot', stage);
        };
        await _sheet(
          'mods_wings.png',
          'Show wings on every body (on a pickup: on the bed\'s rails); '
              'last columns: beat up, damaged and wrecked with the boot '
              '(each car read back from its exported .glb)',
          presets,
          [
            for (final w in Wing.values)
              if (w.show) (w.label, wing(w.name), const {}, _View.rearLeft),
            ('Tall stands, side', wing('stands'), const {}, _View.side),
            (
              'Stands, beat up',
              wing('stands', DamageStage.beatUp),
              const {},
              _View.rearLeft,
            ),
            (
              'Whale tail, damaged',
              wing('whaleTail', DamageStage.damaged),
              const {},
              _View.rearLeft,
            ),
            (
              'Stands, wrecked',
              wing('stands', DamageStage.wrecked),
              const {},
              _View.rearLeft,
            ),
          ],
          cw: 340,
          ch: 300,
        );
      }
      if (want('sides')) {
        // The side parts, each on every body, and damaged.
        CarDesign Function(CarDesign, int) side(
          Map<String, String> parts, [
          DamageStage? stage,
        ]) => (p, _) {
          final d = _with(p, parts);
          return stage == null ? d : damageAll(d, stage);
        };
        const all = {
          'overfenders': 'box',
          'mudFlaps': 'painted',
          'sideMoulding': 'chrome',
          'sidePanels': 'ribbed',
        };
        await _sheet(
          'mods_sides.png',
          'Side parts on every body: box flares, fat rear arches, fender '
              'skirts, mud flaps, side strips, ribbed sides; last columns: '
              'damaged and wrecked (each car read back from its exported '
              '.glb)',
          presets,
          [
            ('Box flares', side({'overfenders': 'box'}), const {}, _View.wide),
            (
              'Box flares, side',
              side({'overfenders': 'box'}),
              const {},
              _View.side,
            ),
            (
              'Fat rear arches',
              side({'overfenders': 'fatRear'}),
              const {},
              _View.rearLeft,
            ),
            (
              'Fender skirts',
              side({'overfenders': 'skirts'}),
              const {},
              _View.side,
            ),
            (
              'Mud flaps',
              side({'mudFlaps': 'black'}),
              const {},
              _View.rearLeft,
            ),
            (
              'Painted flaps, rub strip',
              side({'mudFlaps': 'painted', 'sideMoulding': 'rub'}),
              const {},
              _View.side,
            ),
            (
              'Chrome strip, ribbed sides',
              side({'sideMoulding': 'chrome', 'sidePanels': 'ribbed'}),
              const {},
              _View.side,
            ),
            (
              'Ribbed sides',
              side({'sidePanels': 'ribbed'}),
              const {},
              _View.wide,
            ),
            (
              'All, damaged',
              side(all, DamageStage.damaged),
              const {},
              _View.wide,
            ),
            (
              'All, wrecked',
              side(all, DamageStage.wrecked),
              const {},
              _View.side,
            ),
          ],
          cw: 340,
          ch: 280,
        );
      }
      if (want('bed')) {
        // The bed parts, each on every body (a truck's bed, a coupe's
        // deck, the roof's back of the rest), and damaged.
        const clear = {
          'roofRack': 'none',
          'roofSign': 'none',
          'roofShow': 'none',
          'roofLoad': 'none',
          'roofPoles': 'none',
          'topper': 'none',
          'decor': 'none',
          'backFit': 'none',
          'wing': 'none',
          'cabGuard': 'none',
        };
        CarDesign Function(CarDesign, int) bed(
          String id, [
          DamageStage? stage,
        ]) => (p, _) {
          final d = _with(p, {...clear, 'bedTop': id});
          return stage == null ? d : damagePart(d, 'bedTop', stage);
        };
        const wings = {'bedTop.wing.right', 'bedTop.wing.left'};
        await _sheet(
          'bed_parts.png',
          'Bed parts on every body: side tool boxes, bed rack, hard cover, '
              'gull-wing work box shut and open (each car read back from '
              'its exported .glb)',
          presets,
          [
            ('Side tool boxes', bed('toolBoxes'), const {}, _View.rearLeft),
            ('Bed rack', bed('bedRack'), const {}, _View.rearLeft),
            ('Hard bed cover', bed('hardCover'), const {}, _View.rearLeft),
            ('Work box, shut', bed('workBox'), const {}, _View.rear),
            ('Work box, open', bed('workBox'), wings, _View.rearLeft),
          ],
          cw: 420,
          ch: 330,
        );
        await _sheet(
          'bed_parts_damage.png',
          'Bed parts damaged: beat up, damaged, wrecked',
          presets,
          [
            (
              'Tool boxes, beat up',
              bed('toolBoxes', DamageStage.beatUp),
              const {},
              _View.rearLeft,
            ),
            (
              'Tool boxes, wrecked',
              bed('toolBoxes', DamageStage.wrecked),
              const {},
              _View.rearLeft,
            ),
            (
              'Rack, wrecked',
              bed('bedRack', DamageStage.wrecked),
              const {},
              _View.rearLeft,
            ),
            (
              'Cover, damaged',
              bed('hardCover', DamageStage.damaged),
              const {},
              _View.rearLeft,
            ),
            (
              'Work box, damaged',
              bed('workBox', DamageStage.damaged),
              const {},
              _View.rearLeft,
            ),
            (
              'Work box, wrecked, open',
              bed('workBox', DamageStage.wrecked),
              wings,
              _View.rearLeft,
            ),
          ],
          cw: 420,
          ch: 330,
        );
      }
      if (want('roof')) {
        // What stands on the roof, each on every body, and damaged.
        const clear = {
          'roofRack': 'none',
          'roofSign': 'none',
          'topper': 'none',
          'decor': 'none',
          'backFit': 'none',
        };
        CarDesign Function(CarDesign, int) roof(
          Map<String, String> parts, [
          DamageStage? stage,
        ]) => (p, _) {
          final d = _with(p, {
            ...clear,
            ...parts,
          }).copyWith(texts: {...p.texts, 'sign': 'NIGHT RUN'});
          return stage == null ? d : damagePart(d, 'roofGear', stage);
        };
        const all = {
          'roofShow': 'spikeCrown',
          'roofPoles': 'flags',
          'sunVisor': 'visor',
        };
        await _sheet(
          'mods_roof.png',
          'Roof parts on every body: horn fins, spike crown, mirror ball, '
              'air horns, rainbow horn rack; flags, whips, radio masts; '
              'last columns: beat up, damaged, wrecked (each car read back '
              'from its exported .glb)',
          presets,
          [
            ('Horn fins', roof({'roofShow': 'hornFins'}), const {}, _View.wide),
            (
              'Spike crown',
              roof({'roofShow': 'spikeCrown'}),
              const {},
              _View.wide,
            ),
            (
              'Mirror ball, whips',
              roof({'roofShow': 'mirrorBall', 'roofPoles': 'whips'}),
              const {},
              _View.wide,
            ),
            (
              'Air horns, radio masts',
              roof({'roofShow': 'airHorns', 'roofPoles': 'radio'}),
              const {},
              _View.wide,
            ),
            (
              'Horn rack, flags',
              roof({'roofShow': 'hornRack', 'roofPoles': 'flags'}),
              const {},
              _View.rearLeft,
            ),
            ('Beat up', roof(all, DamageStage.beatUp), const {}, _View.wide),
            ('Damaged', roof(all, DamageStage.damaged), const {}, _View.wide),
            ('Wrecked', roof(all, DamageStage.wrecked), const {}, _View.wide),
          ],
          cw: 380,
          ch: 330,
        );
        await _sheet(
          'mods_roof_loads.png',
          'Roof loads and what is over the windscreen, on every body: '
              'cargo pod, luggage, kayak, surfboards; sun visor, lit sign; '
              'last columns: damaged, wrecked',
          presets,
          [
            ('Cargo pod', roof({'roofLoad': 'pod'}), const {}, _View.wide),
            ('Luggage', roof({'roofLoad': 'luggage'}), const {}, _View.wide),
            ('Kayak', roof({'roofLoad': 'kayak'}), const {}, _View.side),
            (
              'Surfboards',
              roof({'roofLoad': 'surfboard'}),
              const {},
              _View.wide,
            ),
            ('Sun visor', roof({'sunVisor': 'visor'}), const {}, _View.wide),
            ('Lit sign', roof({'sunVisor': 'litSign'}), const {}, _View.front),
            (
              'Luggage and sign, damaged',
              roof({
                'roofLoad': 'luggage',
                'sunVisor': 'litSign',
              }, DamageStage.damaged),
              const {},
              _View.wide,
            ),
            (
              'Kayak and visor, wrecked',
              roof({
                'roofLoad': 'kayak',
                'sunVisor': 'visor',
              }, DamageStage.wrecked),
              const {},
              _View.wide,
            ),
          ],
          cw: 380,
          ch: 330,
        );
      }
      if (want('lamps')) {
        // The show lamps, each on every body, lit and damaged.
        CarDesign Function(CarDesign, int) lamp(
          Map<String, String> parts, [
          DamageStage? stage,
          String part = 'bumper.front',
        ]) => (p, _) {
          final d = _with(p, parts);
          return stage == null || !damagePartsFor(d).any((q) => q.id == part)
              ? d
              : damagePart(d, part, stage);
        };
        const front = {'dayLights': 'ledStrips', 'noseStrip': 'lightStrip'};
        await _sheet(
          'mods_lamps.png',
          'Show lamps on every body: LED strips (lit), halo rings (lit), light '
              'strip (lit), lamp band; rear light bar (lit), panel louvres; '
              'last columns: damaged, wrecked',
          presets,
          [
            (
              'LED strips',
              lamp({'dayLights': 'ledStrips'}),
              const {'lit!'},
              _View.nose,
            ),
            (
              'Halo rings, lit',
              lamp({'dayLights': 'halo'}),
              const {'lit!'},
              _View.front,
            ),
            (
              'Light strip, lit',
              lamp({'noseStrip': 'lightStrip'}),
              const {'lit!'},
              _View.front,
            ),
            (
              'Lamp band',
              lamp({'noseStrip': 'lampBand'}),
              const {},
              _View.wide,
            ),
            (
              'Rear light bar, lit',
              lamp({'rearBar': 'lightBar'}),
              const {'lit!'},
              _View.rear,
            ),
            (
              'Panel louvres',
              lamp({'rearBar': 'louvres'}),
              const {},
              _View.rear,
            ),
            (
              'Strips, damaged',
              lamp(front, DamageStage.damaged),
              const {},
              _View.wide,
            ),
            (
              'Bar, wrecked',
              lamp({'rearBar': 'lightBar'}, DamageStage.wrecked, 'bumper.rear'),
              const {},
              _View.rearLeft,
            ),
          ],
          cw: 380,
          ch: 330,
        );
      }
      if (want('wheels')) {
        // The new rims and the bus mirrors, on every body.
        CarDesign Function(CarDesign, int) w(Map<String, String> parts) =>
            (p, _) => _with(p, parts);
        await _sheet(
          'mods_wheels.png',
          'Wheels and stance on every body: slot mags, wire wheels (chrome, '
              'gold), bus mirrors, bus mirrors with the doors open',
          presets,
          [
            (
              'Slot mags',
              w({'rim': 'slotMag', 'rimFinish': 'polishedLip'}),
              const {},
              _View.side,
            ),
            (
              'Wire wheels',
              w({'rim': 'wire', 'rimFinish': 'chrome'}),
              const {},
              _View.side,
            ),
            (
              'Wire wheels, gold',
              w({'rim': 'wire', 'rimFinish': 'gold', 'tyre': 'whitewall'}),
              const {},
              _View.wide,
            ),
            ('Bus mirrors', w({'mirrors': 'bus'}), const {}, _View.wide),
            ('Bus mirrors', w({'mirrors': 'bus'}), const {}, _View.front),
            (
              'Bus mirrors, doors open',
              w({'mirrors': 'bus'}),
              const {'door.right', 'door.left', 'door.front.right'},
              _View.wide,
            ),
          ],
          cw: 380,
          ch: 300,
        );
      }
      if (want('truck')) {
        // The outside roll cage, the roof tent and the recovery boards.
        const clear = {
          'roofRack': 'none',
          'roofSign': 'none',
          'topper': 'none',
          'decor': 'none',
          'backFit': 'none',
        };
        CarDesign Function(CarDesign, int) roof(
          Map<String, String> parts, [
          DamageStage? stage,
        ]) => (p, _) {
          final d = _with(p, {...clear, ...parts});
          return stage == null ? d : damagePart(d, 'roofGear', stage);
        };
        await _sheet(
          'mods_truck.png',
          'On every body: outside roll cage, roof tent, recovery boards; '
              'last columns: cage and tent damaged, wrecked',
          presets,
          [
            ('Roll cage', roof({'roofShow': 'rollCage'}), const {}, _View.wide),
            (
              'Roll cage',
              roof({'roofShow': 'rollCage'}),
              const {},
              _View.rearLeft,
            ),
            ('Roof tent', roof({'roofLoad': 'tentBox'}), const {}, _View.wide),
            (
              'Recovery boards',
              roof({'roofLoad': 'boards'}),
              const {},
              _View.wide,
            ),
            (
              'Cage, damaged',
              roof({'roofShow': 'rollCage'}, DamageStage.damaged),
              const {},
              _View.wide,
            ),
            (
              'Tent, wrecked',
              roof({'roofLoad': 'tentBox'}, DamageStage.wrecked),
              const {},
              _View.wide,
            ),
          ],
          cw: 380,
          ch: 330,
        );
      }
      if (want('guard')) {
        CarDesign Function(CarDesign, int) guard([DamageStage? stage]) =>
            (p, _) {
              final d = _with(p, {'louvres': 'mesh', 'backFit': 'none'});
              return stage == null ? d : damagePart(d, 'boot', stage);
            };
        await _sheet(
          'mods_guard.png',
          'On every body: the mesh guard over the back glass; last '
              'column: with the boot or hatch damaged',
          presets,
          [
            ('Mesh guard', guard(), const {}, _View.rear),
            ('Mesh guard', guard(), const {}, _View.rearLeft),
            ('Hatch open', guard(), const {'hatch'}, _View.rearLeft),
            (
              'Boot damaged',
              guard(DamageStage.damaged),
              const {},
              _View.rearLeft,
            ),
          ],
          cw: 380,
          ch: 300,
        );
      }
      if (want('pipesDamage')) {
        // Every fitted exhaust at each damage stage, on every body.
        for (final stage in DamageStage.values.skip(1)) {
          await _sheet(
            'mods_pipes_${stage.name}.png',
            'Exhausts, ${stage.label.toLowerCase()}, on every body (each car '
                'read back from its exported .glb, the exhaust switched to '
                'the stage; the rest of the car in good condition)',
            presets,
            [
              for (final (label, id, view) in const [
                ('Twin tips', 'twin', _View.rearLeft),
                ('High exit', 'highExit', _View.rearLeft),
                ('Quad tips', 'quad', _View.rearLeft),
                ('Side pipes', 'sidePipes', _View.sideLeft),
                ('Takeyari', 'takeyari', _View.rearLeft),
                ('Upright', 'takeyariTall', _View.rearLeft),
                ('Crossed', 'takeyariCross', _View.rearLeft),
                ('Over the roof', 'takeyariRoof', _View.rearLeft),
                ('Lightning (painted)', 'takeyariZigzag', _View.rearLeft),
                ('Organ pipes (black)', 'takeyariOrgan', _View.rearLeft),
              ])
                (
                  label,
                  (p, _) => damagePart(
                    _with(p, {
                      'exhaust': id,
                      'engine': 'stockThree',
                      if (label.contains('painted')) 'pipeFinish': 'painted',
                      if (label.contains('black')) 'pipeFinish': 'black',
                    }),
                    'exhaust',
                    stage,
                  ),
                  const <String>{},
                  view,
                ),
            ],
            cw: 340,
            ch: 300,
          );
        }
      }
      if (want('pipesLoose')) {
        await _sheet(
          'mods_pipes_loose.png',
          'Wrecked exhausts: the stub left on the car, and the broken-off '
              'pipes (the .glb\'s hidden loose piece, shown here moved '
              'back and up from where it broke)',
          presets,
          [
            for (final (label, id, view) in const [
              ('Twin tips', 'twin', _View.rearLeft),
              ('Quad tips', 'quad', _View.rearLeft),
              ('Side pipes', 'sidePipes', _View.sideLeft),
              ('Takeyari', 'takeyari', _View.rearLeft),
              ('Upright', 'takeyariTall', _View.rearLeft),
              ('Crossed', 'takeyariCross', _View.rearLeft),
              ('Over the roof', 'takeyariRoof', _View.rearLeft),
              ('Lightning (painted)', 'takeyariZigzag', _View.rearLeft),
              ('Organ pipes (black)', 'takeyariOrgan', _View.rearLeft),
            ])
              (
                label,
                (p, _) => damagePart(
                  _with(p, {
                    'exhaust': id,
                    'engine': 'stockThree',
                    if (label.contains('painted')) 'pipeFinish': 'painted',
                    if (label.contains('black')) 'pipeFinish': 'black',
                  }),
                  'exhaust',
                  DamageStage.wrecked,
                ),
                const {'loose!'},
                view,
              ),
          ],
          cw: 340,
          ch: 300,
        );
      }
      if (want('work')) {
        const work = {
          'roofRack': 'ladder',
          'cabGuard': 'frame',
          'backFit': 'paper',
          'rearCabin': 'cargoFloor',
        };
        await _sheet(
          'japan_work_parts.png',
          'Ladder rack, guard frame and a tied-down paper load on every '
              'body (each car read back from its exported .glb; a part a '
              'body has no place for is left off)',
          presets,
          [
            ('All three', (p, _) => _with(p, work), const {}, _View.wide),
            ('Side', (p, _) => _with(p, work), const {}, _View.side),
            ('Rear', (p, _) => _with(p, work), const {}, _View.rear),
            ('From above', (p, _) => _with(p, work), const {}, _View.top),
            (
              'Doors and hatch open',
              (p, _) => _with(p, work),
              const {
                'door.rear.right',
                'door.rear.left',
                'door.right',
                'hatch',
                'tailgate',
              },
              _View.rear,
            ),
          ],
          cw: 420,
          ch: 320,
        );
      }
      if (want('show')) {
        const arts = ['waves', 'skyline', 'desert', 'flames', 'gears'];
        Map<String, String> show(int i) => {
          'artPanel': arts[i % arts.length],
          'topper': i.isEven ? 'crest' : 'board',
          'decor': 'both',
        };
        await _sheet(
          'japan_show_parts.png',
          'Painted panels, sign board, ivy and gears on every body (each '
              'car read back from its exported .glb)',
          presets,
          [
            (
              'All of them, a three-wheeler',
              (p, i) => _with(p, {...show(i), 'nose': 'cowlTwin'}),
              const {},
              _View.wide,
            ),
            ('Side', (p, i) => _with(p, show(i)), const {}, _View.side),
            ('Rear', (p, i) => _with(p, show(i + 2)), const {}, _View.rear),
            ('From above', (p, i) => _with(p, show(i)), const {}, _View.top),
            ('Sign', (p, i) => _with(p, show(i + 1)), const {}, _View.front),
            (
              'Doors open',
              (p, i) => _with(p, show(i + 3)),
              const {
                'door.rear.right',
                'door.rear.left',
                'door.right',
                'box.hatch',
              },
              _View.wide,
            ),
          ],
          cw: 400,
          ch: 300,
        );
        if (beds.isNotEmpty) {
          await _sheet(
            'japan_show_box.png',
            'On a shop box: the panels on its wall and its hatch, the sign '
                'and decorations on its top',
            beds,
            [
              for (final (i, a) in arts.indexed)
                (
                  a,
                  (p, _) => _with(shopLooks[i % shopLooks.length].applyTo(p), {
                    ...show(i),
                    'artPanel': a,
                    'nose': 'cowlTwin',
                  }),
                  i == 4 ? const {'box.hatch'} : const <String>{},
                  i.isOdd || i == 4 ? _View.hatch : _View.wide,
                ),
            ],
            cw: 440,
            ch: 380,
          );
        }
      }
      if (want('photo') && _ref.isNotEmpty && beds.isNotEmpty) {
        // The photo's truck from the photo's side, beside the photo.
        final shown = await _Shown.of(CarKit.repair(blue(beds.first, 0)));
        const h = 1100, w = 820;
        final ours = await shown.draw(view: _View.photo, w: w, h: h);
        final codec = await ui.instantiateImageCodec(
          File(_ref).readAsBytesSync(),
          targetHeight: h,
        );
        final photo = (await codec.getNextFrame()).image;
        final rec = ui.PictureRecorder();
        final canvas = ui.Canvas(rec);
        final full = (w + photo.width).toDouble();
        canvas.drawRect(
          ui.Rect.fromLTWH(0, 0, full, h + 40),
          ui.Paint()..color = const ui.Color(0xFF30323A),
        );
        _text(canvas, 'Ours (read back from the exported .glb)', 10, 10);
        _text(canvas, 'Photo 1 (style only)', w + 10, 10);
        canvas.drawImage(ours, const ui.Offset(0, 40), ui.Paint());
        canvas.drawImage(photo, ui.Offset(w.toDouble(), 40), ui.Paint());
        final sheet = await rec.endRecording().toImage(full.round(), h + 40);
        final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
        File('$_out/japan_photo.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      }
    },
  );
}
