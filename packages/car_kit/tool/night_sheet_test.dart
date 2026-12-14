// Review sheet for the cars' lights (step 9), drawn with engine3d's
// renderer at night in the PS1 look:
//   night.png  the Hot Hatch with its lights off, parking, low and high
//              beam, brakes, reverse, indicators, hazards, fogs and roof
//              lamps; two grey boxes off and on; each underglow kind and
//              the under-dash glow in four colours; every headlamp,
//              cover, taillamp, fog lamp, roof lamp and dash option lit
//
//   flutter test tool/night_sheet_test.dart --dart-define=OUT=/some/dir
//   (SECTION=<part of a section's name> draws those sections to
//   night_part.png)
//
// The car is lit by the scene (instantiateCar(lit: true)) under a dim
// moon; what is switched on shows its lit look. The scene's point lights
// (a pool before the headlamps, the glow's colour under the car) are
// placed from the car's game data, as a game would.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _bg = 0xFF1C1E26, _sky = 0xFF0A0D18, _road = 0xFF3A3C42;

double _text(
  ui.Canvas c,
  String s,
  double x,
  double y, {
  double size = 12,
  int color = 0xFFF2F2F4,
  double width = 1600,
}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: ui.Color(color)))
        ..addText(s);
  final p = pb.build()..layout(ui.ParagraphConstraints(width: width));
  c.drawParagraph(p, ui.Offset(x, y));
  return p.height;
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

/// What a cut-away view of the cabin takes off.
const _cut = [
  'roof',
  'headliner',
  'glass',
  'visor',
  'louvre',
  'hatch',
  'panel.rear',
  'light.tail',
  'lens.tail',
  'plate.rear',
  'seat',
  'quarter',
  'door',
  'body',
  'mirror',
];

/// A cell: its name, the car, the lights, the view.
class _Cell {
  _Cell(this.name, this.design, this.lights, this.view);
  final String name, view;
  final CarDesign design;
  final CarLights lights;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const pick = String.fromEnvironment('SECTION');

  test('night sheet', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);
    const cols = 4, cw = 540.0, ch = 405.0, label = 40.0, title = 34.0;
    const ps1 = RenderOptions(fog: false);
    final floor = Node(
      name: 'floor',
      mesh: planeMesh(16, 16, split: 64),
      material: Surface(color: _road, fogged: false),
      layer: -2,
    );
    final way = CarKit.hatchColorways.firstWhere(
      (w) => w.label == 'Arcade Night',
    );
    CarDesign car(
      Map<String, String> parts, {
      String body = 'hotHatch',
      int? glow,
    }) {
      var d = way.applyTo(CarDesign(parts: {'body': body}));
      d = d.copyWith(
        parts: {...d.parts, ...parts},
        colors: {...d.colors, 'glow': ?glow},
      );
      return CarKit.repair(d);
    }

    const off = CarLights.off, low = CarLights.night;
    const glowOn = CarLights(beam: Beam.parking, glow: true);
    const colours = [
      (0xFF40F0FF, 'cyan'),
      (0xFFFF3CC8, 'pink'),
      (0xFF8A50FF, 'violet'),
      (0xFF50FF78, 'green'),
    ];
    String opt(String slot, String id) => CarKit.slot(slot)!.option(id)!.label;

    final sections = <(String, List<_Cell>)>[
      (
        'Hot Hatch: the switches',
        [
          _Cell('Lights off', car(const {}), off, 'front'),
          _Cell(
            'Parking: tails and dials',
            car(const {}),
            const CarLights(beam: Beam.parking),
            'back',
          ),
          _Cell('Low beam', car(const {}), low, 'front'),
          _Cell(
            'High beam',
            car(const {}),
            const CarLights(beam: Beam.high),
            'front',
          ),
          _Cell('Low beam: the tails', car(const {}), low, 'back'),
          _Cell('Brakes', car(const {}), low.copyWith(brake: true), 'back'),
          _Cell(
            'Reversing',
            car(const {}),
            low.copyWith(reverse: true),
            'back',
          ),
          _Cell(
            'Left indicator (on)',
            car(const {}),
            low.copyWith(indicate: Indicate.left),
            'frontLeft',
          ),
          _Cell(
            'Hazards (on), from behind',
            car(const {}),
            const CarLights(indicate: Indicate.hazard),
            'back',
          ),
          _Cell(
            'Hazards (between flashes)',
            car(const {}),
            const CarLights(indicate: Indicate.hazard, blink: false),
            'back',
          ),
          _Cell(
            'Fogs on, low beam',
            car(const {'bumperF': 'rally', 'fogLamps': 'roundYellow'}),
            low.copyWith(fogs: true),
            'front',
          ),
          _Cell(
            'Fogs on, lamps off',
            car(const {'bumperF': 'rally', 'fogLamps': 'roundYellow'}),
            const CarLights(fogs: true),
            'front',
          ),
          _Cell(
            'Light bar on',
            car(const {'roofRack': 'lightBar'}),
            low.copyWith(roof: true),
            'front',
          ),
          _Cell(
            'Rally rack and pods on',
            car(const {'roofRack': 'podRack', 'fogLamps': 'rallyPods'}),
            low.copyWith(roof: true, fogs: true),
            'front',
          ),
          _Cell('Dials off', car(const {}), off, 'cabin'),
          _Cell('Dials lit', car(const {}), low, 'cabin'),
        ],
      ),
      (
        'Grey boxes (stock lamps as housings on the face)',
        [
          for (final b in ['keiVan', 'roadster'])
            for (final (l, v, n) in [
              (off, 'front', 'off'),
              (low, 'front', 'low beam'),
              (
                low.copyWith(brake: true, indicate: Indicate.right),
                'back',
                'brakes, right indicator',
              ),
              (
                const CarLights(beam: Beam.high, reverse: true, glow: true),
                'low',
                'high beam, reversing, full underglow',
              ),
            ])
              _Cell(
                '${carBody(b)!.label}: $n',
                car(const {'underglow': 'full'}, body: b),
                l,
                v,
              ),
        ],
      ),
      (
        'Underglow: sides',
        [
          for (final (c, n) in colours)
            _Cell(
              'Sides, $n',
              car(const {'underglow': 'sides'}, glow: c),
              glowOn,
              'low',
            ),
        ],
      ),
      (
        'Underglow: full',
        [
          for (final (c, n) in colours)
            _Cell(
              'Full, $n',
              car(const {'underglow': 'full'}, glow: c),
              glowOn,
              n == 'pink' ? 'lowBack' : 'low',
            ),
        ],
      ),
      (
        'Under-dash glow (and the underglow off / on)',
        [
          for (final (i, (c, n)) in colours.indexed)
            _Cell(
              'Under-dash, $n',
              car(const {'dashGlow': 'on', 'underglow': 'sides'}, glow: c),
              i.isEven ? glowOn : const CarLights(glow: true),
              'footwell',
            ),
          _Cell(
            'Underglow off (fitted)',
            car(const {'underglow': 'full'}),
            low,
            'low',
          ),
          _Cell(
            'Full, from above',
            car(const {'underglow': 'full', 'dashGlow': 'on'}),
            glowOn,
            'top',
          ),
          _Cell(
            'Full, slammed',
            car(const {
              'underglow': 'full',
              'ride': 'slammed',
            }, glow: 0xFFFF5A28),
            glowOn,
            'low',
          ),
          _Cell(
            'Full, lifted',
            car(const {
              'underglow': 'full',
              'ride': 'lifted',
            }, glow: 0xFF3C78FF),
            glowOn,
            'low',
          ),
        ],
      ),
      (
        'Headlamps lit (low beam; twin round: high beam)',
        [
          for (final h in Headlights.values)
            _Cell(
              opt('headlights', h.name),
              car({'headlights': h.name}),
              h == Headlights.roundTwin
                  ? const CarLights(beam: Beam.high)
                  : low,
              'nose',
            ),
          for (final c in LightCovers.values.skip(1))
            _Cell(
              'Cover: ${opt('lightCovers', c.name)}',
              car({'lightCovers': c.name}),
              low,
              'nose',
            ),
          _Cell(
            'Indicator in a round set',
            car(const {'headlights': 'roundSingle'}),
            const CarLights(indicate: Indicate.hazard),
            'nose',
          ),
        ],
      ),
      (
        'Taillamps lit (tails and brakes; then indicator and reverse)',
        [
          for (final t in Taillights.values) ...[
            _Cell(
              opt('taillights', t.name),
              car({'taillights': t.name}),
              low,
              'tail',
            ),
            _Cell(
              '${opt('taillights', t.name)}: brakes',
              car({'taillights': t.name}),
              low.copyWith(brake: true),
              'tail',
            ),
          ],
          for (final t in ['stock', 'round'])
            _Cell(
              '${opt('taillights', t)}: hazards, reversing',
              car({'taillights': t}),
              const CarLights(indicate: Indicate.hazard, reverse: true),
              'tail',
            ),
        ],
      ),
      (
        'Fog lamps, roof lamps and dashes lit',
        [
          _Cell(
            'Round yellow fogs',
            car(const {'bumperF': 'rally', 'fogLamps': 'roundYellow'}),
            const CarLights(fogs: true, beam: Beam.parking),
            'nose',
          ),
          _Cell(
            'Square fogs',
            car(const {'fogLamps': 'square'}),
            const CarLights(fogs: true, beam: Beam.parking),
            'nose',
          ),
          _Cell(
            'Rally pods',
            car(const {'fogLamps': 'rallyPods'}),
            const CarLights(fogs: true, beam: Beam.parking),
            'nose',
          ),
          _Cell(
            'Light bar',
            car(const {'roofRack': 'lightBar'}),
            const CarLights(roof: true),
            'roof',
          ),
          _Cell(
            'Rally rack',
            car(const {'roofRack': 'podRack'}),
            const CarLights(roof: true),
            'roof',
          ),
          _Cell('Gauge pod lit', car(const {'dash': 'gaugePod'}), low, 'cabin'),
          _Cell('Screen lit', car(const {'dash': 'screen'}), low, 'cabin'),
          _Cell(
            'Grey box dials lit',
            car(const {'dashGlow': 'on'}, body: 'keiVan'),
            const CarLights(beam: Beam.low, glow: true),
            'footwell',
          ),
        ],
      ),
    ];

    final renderer = Renderer();
    final shown = [
      for (final s in sections)
        if (pick.isEmpty || s.$1.contains(pick)) s,
    ];
    const rowH = label + ch;
    var h = 64.0;
    for (final (_, cells) in shown) {
      h += title + rowH * ((cells.length + cols - 1) ~/ cols);
    }
    const w = cw * cols;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(_bg),
    );
    _text(
      canvas,
      'Car Creator, step 9: lights on, underglow, lit pages (night, PS1 look)',
      12,
      10,
      size: 19,
    );
    _text(
      canvas,
      'Lit by a dim moon. Each lamp has an unlit look (the car\'s page) and '
      'a lit one (a second page made once); a switch swaps which one '
      'a lamp shows. Tails are dim with the lights on, bright on the '
      'brakes. The pools before the headlamps and the glow\'s colour '
      'under the car are scene lights placed from the game data.',
      12,
      38,
      size: 13,
      width: w - 24,
    );
    var y = 64.0;
    for (final (name, cells) in shown) {
      _text(canvas, name, 12, y + 8, size: 15);
      y += title;
      for (final (i, cell) in cells.indexed) {
        final x = (i % cols) * cw, top = y + (i ~/ cols) * rowH;
        final c = await instantiateCar(buildCarModel(cell.design), lit: true);
        final m = c.model;
        final b = m.body;
        c.pose = CarPose.shut.withLights(cell.lights);
        if (cell.view == 'cabin' || cell.view == 'footwell') {
          for (final e in c.root.byName().entries) {
            if (_cut.any(e.key.startsWith)) e.value.visible = false;
          }
        }
        _text(canvas, cell.name, x + 8, top + 3, size: 12);
        _text(
          canvas,
          '${m.triangleCount} tris',
          x + 8,
          top + 20,
          size: 9.5,
          color: 0xFFB8BAC4,
          width: cw - 16,
        );
        final lift = m.lift;
        final nx = b.length / 2;
        final cab = m.mounts.cabin;
        // Yaw, pitch, metres across, what it looks at.
        final (yaw, pitch, span, target) = switch (cell.view) {
          'front' => (
            math.pi / 2 - 0.62,
            -0.2,
            3.7,
            Vector3(0.55, 0.55 + lift, 0),
          ),
          'frontLeft' => (
            math.pi / 2 + 0.62,
            -0.2,
            3.7,
            Vector3(0.55, 0.55 + lift, 0),
          ),
          'back' => (
            -math.pi / 2 + 0.62,
            -0.2,
            3.7,
            Vector3(-0.55, 0.55 + lift, 0),
          ),
          'low' => (math.pi / 4, -0.16, 4.5, Vector3(0, 0.4, 0)),
          'lowBack' => (-math.pi / 4, -0.16, 4.5, Vector3(0, 0.4, 0)),
          'top' => (math.pi / 4, -0.75, 5.2, Vector3(0, 0.3, 0)),
          'nose' => (
            math.pi / 2 - 0.35,
            -0.12,
            1.7,
            Vector3(nx - 0.1, 0.6 + lift, 0),
          ),
          'tail' => (
            -math.pi / 2 + 0.35,
            -0.12,
            1.6,
            Vector3(-nx + 0.1, 0.72 + lift, 0),
          ),
          'roof' => (
            math.pi / 2 - 0.5,
            -0.3,
            3.0,
            Vector3(0, b.height + lift - 0.25, 0),
          ),
          // Cut away (the roof, the hatch, the seats and the doors taken
          // off): the dash from behind, and down into the footwells.
          'cabin' => (
            -math.pi / 2 + 0.3,
            -0.3,
            1.3,
            Vector3(cab.dashX, cab.dashTopY - 0.07 + lift, 0),
          ),
          'footwell' => (
            -math.pi / 2 + 0.45,
            -0.16,
            1.5,
            Vector3(cab.dashX - 0.1, cab.dashLowY - 0.1 + lift, 0),
          ),
          _ => (math.pi / 4, -0.3, 4.4, Vector3(0, 0.6 + lift, 0)),
        };
        // The scene's lights from the game data: a pool before each lit
        // headlamp and fog lamp, the glow under the car.
        final lights = <PointLight>[];
        for (final l in m.lightsData) {
          final p = (l['position']! as List).cast<double>();
          final d = (l['direction']! as List).cast<double>();
          final at = Vector3(p[0], p[1], p[2]);
          final kind = l['kind'];
          final lamp = CarLamp.of(l['node']! as String)!;
          if (cell.lights.level(lamp) == LampLevel.off) continue;
          // (Well ahead and low: the pool is on the road, not the car.)
          if (kind == 'head' || kind == 'fog' || kind == 'high') {
            final far = kind == 'high' ? 4.0 : 3.0;
            lights.add(
              PointLight(
                position:
                    Vector3(at.x, 0.25, at.z * 1.4) +
                    Vector3(d[0], 0, d[2]) * far,
                color: l['color']! as int,
                range: kind == 'fog' ? 1.6 : 2.4,
                intensity: kind == 'fog' ? 0.45 : 0.6,
              ),
            );
          }
          // The under-dash glow lights the footwells.
          if (kind == 'dashGlow') {
            lights.add(
              PointLight(
                position: at + Vector3(-0.15, -0.12, 0),
                color: l['color']! as int,
                range: 0.45,
                intensity: 0.9,
              ),
            );
          }
        }
        if (cell.lights.glow && m.lampKinds.contains(LampKind.glow)) {
          for (final dx in [-0.8, 0.0, 0.8]) {
            for (final z in [-0.85, 0.85]) {
              lights.add(
                PointLight(
                  position: Vector3(dx, 0.12, z),
                  color: m.glowColor,
                  range: 0.9,
                  intensity: 0.55,
                ),
              );
            }
          }
        }
        final scene = Scene(
          sky: _sky,
          fogNear: 150,
          fogFar: 200,
          ambient: 0xFF262C3C,
          sunColor: 0xFF46506A,
          sunDirection: Vector3(-0.35, -1, 0.45),
          lights: lights,
        );
        scene.root.add(floor);
        scene.root.add(c.root);
        const fov = 14.0;
        final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.1);
        cam.position =
            target -
            cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
        canvas.save();
        canvas.translate(x, top + label);
        canvas.clipRect(ui.Rect.fromLTWH(0, 0, cw - 2, ch - 2));
        renderer.paint(canvas, ui.Size(cw - 2, ch - 2), scene, cam, ps1);
        canvas.restore();
        renderer.clearCache();
        c.dispose();
      }
      y += rowH * ((cells.length + cols - 1) ~/ cols);
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/night${pick.isEmpty ? '' : '_part'}.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 20)));
}
