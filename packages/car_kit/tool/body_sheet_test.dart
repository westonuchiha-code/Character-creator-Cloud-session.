// A body's review sheet (package:car_kit), drawn with engine3d's
// renderer in the PS1 look:
//   body_<name>.png  eight views shut and eight all open beside a
//               person, the cabin; then a sample of every slot's options
//               fitted (an option the body cannot take says why); then a
//               few full builds
//
//   flutter test tool/body_sheet_test.dart --dart-define=OUT=/some/dir
//       --dart-define=BODY=keiTruck   (PART=body, parts or builds draws
//       only that part of the sheet: body_<name>_<part>.png)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart' show visibleBounds;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _bg = 0xFF8C8C90, _floor = 0xFF76767C;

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

/// How a slot's options are shown: which way the camera looks (yaw,
/// pitch), how much it sees, what it looks at (along, up, across; in
/// body lengths, heights and widths from the middle of the car on the
/// ground), whether the car is open, lit, and what is hidden.
typedef _Look = ({
  double yaw,
  double pitch,
  double span,
  double x,
  double y,
  double z,
  bool open,
  bool lit,
  Set<String> hide,
  String shot,
});

_Look _look(
  double yaw,
  double pitch,
  double span, {
  double x = 0,
  double y = 0.45,
  double z = 0,
  bool open = false,
  bool lit = false,
  Set<String> hide = const {},
  String shot = '',
}) => (
  yaw: yaw,
  pitch: pitch,
  span: span,
  x: x,
  y: y,
  z: z,
  open: open,
  lit: lit,
  hide: hide,
  shot: shot,
);

final _frontQ = _look(math.pi / 4, -0.22, 0.75, x: 0.3);
final _rearQ = _look(-math.pi / 4, -0.22, 0.75, x: -0.3);
final _whole = _look(math.pi / 4, -0.26, 1.2);
final _wholeRear = _look(-math.pi / 4, -0.26, 1.2);
final _side = _look(0.25, -0.12, 1.05, y: 0.25);
final _inside = _look(
  math.pi / 2 - 0.5,
  -0.95,
  1.0,
  y: 0.4,
  hide: const {'roof', 'headliner', 'glass', 'sticker', 'rack', 'roofRack'},
);

final _looks = <String, _Look>{
  for (final id in [
    'engine',
    'intake',
    'intercooler',
    'strutBrace',
    'battery',
    'radiator',
  ])
    id: _look(0, 0, 0, open: true, shot: 'engine'),
  'skidPlates': _look(0, 0, 0, shot: 'under'),
  'spareWheel': _look(0, 0, 0, shot: 'under'),
  for (final id in [
    'bumperF',
    'grille',
    'towHook',
    'headlights',
    'lightCovers',
    'fogLamps',
    'plateFront',
  ])
    id: _frontQ,
  for (final id in ['taillights', 'bumperR', 'exhaust', 'plate']) id: _rearQ,
  'underglow': _look(math.pi / 4, -0.2, 1.2, lit: true),
  'dashGlow': _look(0, 0, 0, lit: true, open: true, shot: 'cabin'),
  'skirts': _side,
  'overfenders': _side,
  'mirrors': _frontQ,
  'visors': _look(0.5, -0.1, 0.8, y: 0.7),
  'bonnet': _look(math.pi / 4, -0.5, 0.8, x: 0.3),
  'wing': _wholeRear,
  'louvres': _wholeRear,
  'roofRack': _look(math.pi / 4, -0.4, 1.2, y: 0.7),
  'snorkel': _look(math.pi / 4 + 0.4, -0.2, 0.9, x: 0.2, y: 0.7),
  for (final id in ['rim', 'rimFinish', 'tyre', 'brakes'])
    id: _look(0, 0, 0, shot: 'wheel'),
  for (final id in ['wheelSize', 'tyreWidth', 'offset', 'camber', 'ride'])
    id: _look(math.pi / 2 - 0.35, -0.08, 1.1),
  for (final id in [
    'seats',
    'seatCover',
    'steering',
    'shifter',
    'shiftKnob',
    'dash',
    'mats',
    'rollCage',
    'harness',
    'rearCabin',
  ])
    id: _inside,
  'stickerRear': _rearQ,
  'banner': _look(math.pi / 2 - 0.3, -0.15, 0.8, x: 0.2, y: 0.75),
  'stickerWindow': _look(-0.3, -0.1, 0.9, y: 0.7),
  'stickerBonnet': _look(math.pi / 4, -0.6, 1.0, x: 0.2),
};

/// Up to [n] of [s]'s options that are not its start, spread over them.
List<CarOption> _sample(CarSlot s, int n) {
  final rest = s.options.skip(1).toList();
  if (rest.length <= n) return rest;
  return [
    for (var i = 0; i < n; i++) rest[(i * (rest.length - 1) / (n - 1)).round()],
  ];
}

/// Full builds: what goes with what.
const _builds = <String, Map<String, String>>{
  'Stock': {},
  'Street': {
    'bumperF': 'lip',
    'grille': 'mesh',
    'headlights': 'square',
    'fogLamps': 'square',
    'taillights': 'smoked',
    'bumperR': 'diffuser',
    'exhaust': 'twin',
    'skirts': 'aero',
    'wing': 'roofLip',
    'rim': 'mesh',
    'rimFinish': 'gold',
    'ride': 'lowered',
    'camber': 'mild',
    'paintFinish': 'metallic',
    'twoTone': 'mono',
    'livery': 'beltStripe',
    'seats': 'racing',
    'steering': 'deepDish',
    'underglow': 'sides',
  },
  'Stance': {
    'bumperF': 'aero',
    'grille': 'intercooler',
    'engine': 'turboThree',
    'intercooler': 'front',
    'headlights': 'roundTwin',
    'lightCovers': 'yellow',
    'taillights': 'clear',
    'bumperR': 'diffuser',
    'exhaust': 'oval',
    'skirts': 'plain',
    'overfenders': 'riveted',
    'wing': 'gtLow',
    'bonnet': 'ventedRace',
    'rim': 'deepDish',
    'rimFinish': 'polishedLip',
    'tyre': 'stretched',
    'wheelSize': '14',
    'tyreWidth': '185',
    'offset': 'out20',
    'ride': 'slammed',
    'camber': 'stance',
    'paintFinish': 'candy',
    'livery': 'fadeBack',
    'rollCage': 'half',
    'seats': 'racing',
    'harness': 'fourPoint',
    'underglow': 'full',
  },
  'Off-road': {
    'bumperF': 'bullBar',
    'grille': 'slats',
    'towHook': 'steel',
    'headlights': 'roundSingle',
    'fogLamps': 'rallyPods',
    'taillights': 'round',
    'bumperR': 'step',
    'exhaust': 'highExit',
    'skirts': 'rockSliders',
    'overfenders': 'offroad',
    'roofRack': 'basket',
    'snorkel': 'snorkel',
    'rim': 'steelDome',
    'tyre': 'offroad',
    'ride': 'lifted',
    'skidPlates': 'plates',
    'spareWheel': 'under',
    'paintFinish': 'satin',
    'twoTone': 'sills',
    'wear': 'weathered',
    'dirt': 'muddy',
    'mats': 'chequer',
  },
  'Rally': {
    'bumperF': 'rally',
    'grille': 'mesh',
    'towHook': 'strap',
    'headlights': 'roundTwin',
    'fogLamps': 'roundYellow',
    'taillights': 'ledBar',
    'exhaust': 'singleRound',
    'roofRack': 'lightBar',
    'mirrors': 'aero',
    'rim': 'rally8',
    'ride': 'raised',
    'livery': 'rallySplit',
    'number': 'roundel',
    'stickerDoor': 'rowTrack',
    'rollCage': 'full',
    'seats': 'racing',
    'dirt': 'dusty',
  },
  'Retro': {
    'bumperF': 'steelBar',
    'grille': 'chromeRetro',
    'headlights': 'roundSingle',
    'taillights': 'round',
    'mirrors': 'fender',
    'visors': 'smoke',
    'louvres': 'slats',
    'rim': 'steelCap',
    'tyre': 'whitewall',
    'trimStyle': 'chrome',
    'twoTone': 'roof',
    'seats': 'bench',
    'seatCover': 'check',
    'steering': 'thinRetro',
    'shifter': 'column',
    'wear': 'scratched',
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const bodyId = String.fromEnvironment('BODY', defaultValue: 'keiTruck');
  const part = String.fromEnvironment('PART');
  const slots = String.fromEnvironment('SLOTS');
  const way = String.fromEnvironment('WAY', defaultValue: 'Tangerine Teal');

  test('body sheet', () async {
    await _fonts();
    const ps1 = RenderOptions(fog: false);
    final body = carBody(bodyId)!;
    final person = await buildFacet(keiDesign.toSpec(), look: FacetLook.ps1);
    final personBox = visibleBounds(person.root)!;
    final personH = personBox[4] - personBox[1];
    final floor = Node(
      name: 'floor',
      mesh: planeMesh(200, 200, split: 20),
      material: Surface(color: _floor, lit: false, fogged: false),
      layer: -2,
    );
    CarDesign of(Map<String, String> parts, {bool colour = false}) {
      var d = CarDesign(parts: {'body': bodyId, ...parts});
      if (colour) {
        for (final w in CarKit.colorways) {
          if (w.label == way) d = w.applyTo(d);
        }
      }
      return CarKit.repair(d);
    }

    final renderer = Renderer();
    final span0 = math.max(body.length, 2.6);

    // --- What is drawn --------------------------------------------------
    void draw(
      ui.Canvas canvas,
      double cw,
      double ch,
      Car car,
      Camera cam, {
      Vector3? personAt,
      double turn = 0,
      Set<String> hide = const {},
    }) {
      final scene =
          Scene(
              sky: _bg,
              fogNear: 150,
              fogFar: 200,
              ambient: 0xFF9098A0,
              sunDirection: Vector3(-0.5, -1, -0.45),
            )
            ..root.add(floor)
            ..root.add(car.root);
      if (personAt != null) {
        person.root
          ..position = personAt
          ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), turn);
        scene.root.add(person.root);
      }
      final nodes = car.root.byName();
      final was = {for (final e in nodes.entries) e.key: e.value.visible};
      for (final e in nodes.entries) {
        if (hide.any((p) => e.key.startsWith(p))) e.value.visible = false;
      }
      canvas.save();
      canvas.clipRect(ui.Rect.fromLTWH(0, 0, cw - 2, ch - 2));
      renderer.paint(canvas, ui.Size(cw - 2, ch - 2), scene, cam, ps1);
      canvas.restore();
      renderer.clearCache();
      for (final e in nodes.entries) {
        e.value.visible = was[e.key]!;
      }
    }

    Camera camera(double yaw, double pitch, double span, Vector3 target) {
      const fov = 14.0;
      final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.3);
      cam.position =
          target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
      return cam;
    }

    final images = <ui.Image>[];
    Future<ui.Image> render(
      double w,
      double h,
      void Function(ui.Canvas) paint,
    ) async {
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      c.drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(_bg),
      );
      paint(c);
      return rec.endRecording().toImage(w.round(), h.round());
    }

    const sheetW = 2080.0;
    String mm(double m) => '${(m * 1000).round()}';

    // --- The body: shut, open, the cabin --------------------------------
    if (part.isEmpty || part == 'body') {
      const cols = 4, cw = sheetW / cols, ch = 360.0, label = 26.0;
      final rhd = await buildCar(of({}));
      final lhd = await buildCar(of({'drive': 'lhd'}));
      const views = [
        ('front', math.pi / 2, -0.08),
        ('front three-quarter, right', math.pi / 4, -0.26),
        ('right side', 0.0, -0.05),
        ('rear three-quarter, right', -math.pi / 4, -0.26),
        ('rear', -math.pi / 2, -0.08),
        ('rear three-quarter, left', -3 * math.pi / 4, -0.26),
        ('left side', math.pi, -0.05),
        ('front three-quarter, left', 3 * math.pi / 4, -0.26),
      ];
      const header = 64.0;
      const rows = 6;
      images.add(
        await render(sheetW, header + rows * (ch + label), (canvas) {
          _text(
            canvas,
            'Car Creator: the ${body.label} body '
            '(${mm(body.length)} x ${mm(body.width)} x ${mm(body.height)} mm, '
            '${rhd.model.triangleCount} triangles stock) beside a person '
            '(${(personH * 1000).round()} mm)',
            12,
            10,
            size: 19,
          );
          _text(
            canvas,
            'PS1 look. Rows 1-2: shut. Rows 3-4: everything that opens, '
            'open. Rows 5-6: the cabin, right-hand drive and left-hand '
            'drive.',
            12,
            38,
            size: 13,
          );
          var cell = 0;
          void shot(
            String name,
            Car car,
            Camera cam, {
            Vector3? personAt,
            double turn = 0,
            Set<String> hide = const {},
          }) {
            final x = (cell % cols) * cw;
            final y = header + (cell ~/ cols) * (ch + label);
            cell++;
            canvas.save();
            canvas.translate(x, y + label);
            draw(
              canvas,
              cw,
              ch,
              car,
              cam,
              personAt: personAt,
              turn: turn,
              hide: hide,
            );
            canvas.restore();
            _text(canvas, name, x + 8, y + 5, size: 13);
          }

          for (final pose in [CarPose.shut, CarPose.allOpen]) {
            rhd.pose = pose;
            final open = pose == CarPose.allOpen;
            for (final (name, yaw, pitch) in views) {
              final c = math.cos(yaw), s = math.sin(yaw);
              final right = Vector3(c, 0, -s), back = Vector3(-s, 0, -c);
              final reach = (c.abs() * body.length + s.abs() * body.width) / 2;
              final at =
                  right * (reach + 0.55 + (open ? 0.15 + 0.7 * s.abs() : 0)) +
                  back * 0.3;
              shot(
                '${open ? 'open' : 'shut'}: $name',
                rhd,
                camera(
                  yaw,
                  pitch,
                  (open ? 1.2 : 1.0) * (span0 + 0.2),
                  Vector3(0, body.height * (open ? 0.6 : 0.52), 0) +
                      right * 0.45,
                ),
                personAt: at,
                turn: yaw,
              );
            }
          }
          const lifted = {'roof', 'headliner', 'glass'};
          for (final (drive, car) in [
            ('right-hand drive', rhd),
            ('left-hand drive', lhd),
          ]) {
            final cabin = car.model.mounts.cabin;
            final dz = cabin.driverSide.sign;
            final hip = cabin.driverSeat.hip;
            car.pose = CarPose.shut;
            shot(
              '$drive: from above, roof and glass lifted off',
              car,
              camera(
                math.pi / 2 - 0.5 * dz,
                -0.95,
                span0,
                Vector3(-0.1, 0.6, 0),
              ),
              hide: lifted,
            );
            shot(
              '$drive: through the windscreen',
              car,
              camera(
                math.pi / 2 + 0.22 * dz,
                -0.2,
                1.9,
                Vector3(hip.x + 0.3, hip.y + 0.35, 0),
              ),
            );
            car.pose = CarPose.allOpen;
            shot(
              "$drive: in at the driver's door",
              car,
              camera(
                -0.5 + (dz > 0 ? 0 : math.pi + 1.0),
                -0.3,
                2.3,
                Vector3(hip.x + 0.1, hip.y + 0.15, dz * 0.45),
              ),
            );
            shot(
              '$drive: all open, from behind',
              car,
              camera(
                -math.pi / 2 - 0.5 * dz,
                -0.34,
                span0 + 0.3,
                Vector3(-0.3, body.height * 0.6, 0),
              ),
            );
          }
        }),
      );
      rhd.dispose();
      lhd.dispose();
    }

    // --- A sample of every slot's options -----------------------------
    if (part.isEmpty || part == 'parts') {
      const cols = int.fromEnvironment('COLS', defaultValue: 6);
      const cw = sheetW / cols, ch = cw * 0.72, label = 24.0;
      final todo = <(CarSlot, CarOption)>[
        for (final s in CarKit.slots)
          if (s.id != 'body' &&
              s.id != 'drive' &&
              (slots.isEmpty || slots.split(',').contains(s.id)))
            for (final o in _sample(s, slots.isEmpty ? 3 : 99)) (s, o),
      ];
      const header = 52.0;
      final rows = (todo.length / cols).ceil();
      final cars = <Car>[];
      final shown = <(String, String, Car?, CarPose, Camera?, Set<String>)>[];
      for (final (s, o) in todo) {
        final why = CarKit.fitProblem(o, body);
        final d = of({s.id: o.id}, colour: true);
        final took = d.parts[s.id] == o.id;
        if (why != null || !took) {
          shown.add((
            '${s.label}: ${o.label}',
            why ?? 'Not on this body as it stands',
            null,
            CarPose.shut,
            null,
            const {},
          ));
          continue;
        }
        final car = await buildCar(d);
        cars.add(car);
        final look = _looks[s.id] ?? _whole;
        var pose = look.open ? CarPose.allOpen : CarPose.shut;
        if (look.lit) {
          pose = pose.withLights(
            const CarLights(beam: Beam.low, glow: true, dials: true),
          );
        }
        final Camera cam;
        if (identical(look, _inside)) {
          final hip = car.model.mounts.cabin.driverSeat.hip;
          final rows = car.model.mounts.cabin.rows.length;
          cam = camera(
            math.pi / 2 - 0.5,
            -0.95,
            rows > 1 ? 2.4 : 1.9,
            Vector3(hip.x - (rows > 1 ? 0.3 : 0.0), hip.y, 0),
          );
        } else if (look.shot.isNotEmpty) {
          cam = car.model.shots[look.shot]!.camera();
        } else {
          cam = camera(
            look.yaw,
            look.pitch,
            look.span * span0,
            Vector3(
              look.x * body.length,
              look.y * body.height,
              look.z * body.width,
            ),
          );
        }
        shown.add(('${s.label}: ${o.label}', '', car, pose, cam, look.hide));
      }
      images.add(
        await render(sheetW, header + rows * (ch + label), (canvas) {
          _text(
            canvas,
            'The ${body.label}: a sample of every slot\'s options fitted '
            '(one changed at a time on the stock car)',
            12,
            10,
            size: 19,
          );
          for (final (i, (name, why, car, pose, cam, hide)) in shown.indexed) {
            final x = (i % cols) * cw, y = header + (i ~/ cols) * (ch + label);
            _text(canvas, name, x + 6, y + 3, size: 11, width: cw - 10);
            if (car == null) {
              canvas.drawRect(
                ui.Rect.fromLTWH(x, y + label, cw - 2, ch - 2),
                ui.Paint()..color = const ui.Color(0xFF6E6E74),
              );
              _text(
                canvas,
                why,
                x + 10,
                y + label + 60,
                size: 13,
                width: cw - 24,
                color: 0xFFE8E0C8,
              );
              continue;
            }
            car.pose = pose;
            canvas.save();
            canvas.translate(x, y + label);
            draw(canvas, cw, ch, car, cam!, hide: hide);
            canvas.restore();
          }
        }),
      );
      for (final c in cars) {
        c.dispose();
      }
    }

    // --- Full builds ----------------------------------------------------
    if (part.isEmpty || part == 'builds') {
      const cols = 4, cw = sheetW / cols, ch = 340.0, label = 26.0;
      const header = 44.0;
      final ways = CarKit.colorways;
      final cars = <(String, Car)>[];
      for (final (i, e) in _builds.entries.indexed) {
        var d = CarDesign(parts: {'body': bodyId, ...e.value});
        d = CarKit.repair(ways[(i * 3) % ways.length].applyTo(d));
        cars.add((e.key, await buildCar(d)));
      }
      images.add(
        await render(
          sheetW,
          header + (cars.length * 2 / cols).ceil() * (ch + label),
          (canvas) {
            _text(canvas, 'The ${body.label}: full builds', 12, 10, size: 19);
            var cell = 0;
            for (final (name, car) in cars) {
              for (final (what, yaw) in [
                ('front', math.pi / 4),
                ('rear', -3 * math.pi / 4),
              ]) {
                final x = (cell % cols) * cw;
                final y = header + (cell ~/ cols) * (ch + label);
                cell++;
                final right = Vector3(math.cos(yaw), 0, -math.sin(yaw));
                canvas.save();
                canvas.translate(x, y + label);
                draw(
                  canvas,
                  cw,
                  ch,
                  car,
                  camera(
                    yaw,
                    -0.24,
                    span0 + 0.5,
                    Vector3(0, body.height * 0.5, 0) + right * 0.4,
                  ),
                  personAt:
                      right * (body.length * 0.45 + 0.75) +
                      Vector3(-math.sin(yaw), 0, -math.cos(yaw)) * 0.3,
                  turn: yaw,
                );
                canvas.restore();
                _text(canvas, '$name: $what', x + 8, y + 5, size: 13);
              }
            }
          },
        ),
      );
      for (final (_, c) in cars) {
        c.dispose();
      }
    }

    // --- One sheet ------------------------------------------------------
    final h = images.fold(0.0, (a, i) => a + i.height);
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    var y = 0.0;
    for (final i in images) {
      canvas.drawImage(i, ui.Offset(0, y), ui.Paint());
      y += i.height;
    }
    final img = await rec.endRecording().toImage(sheetW.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    final name =
        {
          'keiTruck': 'farm_truck',
          'keiVan': 'cabover_van',
          'tallWagon': 'tall_wagon',
          'roadster': 'pocket_roadster',
          'gullwingCoupe': 'gullwing_coupe',
          'microVan': 'bubble_van',
          'retroCoupe': 'round_retro',
          'kei4x4': 'mini_4x4',
        }[bodyId] ??
        bodyId;
    File('$out/body_$name${part.isEmpty ? '' : '_$part'}.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
    person.dispose();
  }, timeout: const Timeout(Duration(minutes: 30)));
}
