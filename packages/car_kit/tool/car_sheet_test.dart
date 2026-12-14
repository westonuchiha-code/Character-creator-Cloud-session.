// Review sheets for the cars (package:car_kit), drawn with engine3d's
// renderer:
//   scale.png   every body's grey box from the front, the side and the
//               front three-quarter, beside a Character Creator person,
//               all at one scale, labelled with its size in mm
//
//   hatch_body.png  the Hot Hatch (MODE=hatch): eight views shut and
//               eight all open, in the PS1 look, a person beside it; then
//               the cabin right-hand and left-hand drive
//
//   wheels.png  the wheels (MODE=wheels): every rim close up, the tyres,
//               size, width, offset, camber and ride height at their
//               extremes on the Hot Hatch beside a person, the front
//               wheels at full lock (fitting and rubbing), the arch-fit
//               rules at work, finished combinations, other bodies
//
//   paint.png   paint (MODE=paint): every finish on the Hot Hatch in one
//               colour (three-quarter, close, a door panel, the page's
//               texels), finishes in several colours, two-tone splits,
//               trim choices, the colourways beside a person
//
//   kits_front.png, kits_rear.png  the front and rear kits (MODE=kits):
//               every option of every slot close up on the Hot Hatch,
//               finished face kits beside a person, the grey boxes with
//               a kit (ONLY=front or rear draws one sheet)
//
//   aero_parts.png, aero_builds.png  sides and aero (MODE=aero): every
//               option of every slot on the Hot Hatch, the overfenders
//               with the wider wheels they allow; then finished builds
//               beside a person, the panels open, the grey boxes
//               (ONLY=parts or builds draws one sheet)
//
//   flutter test tool/car_sheet_test.dart --dart-define=OUT=/some/dir
//   (MODE=scale, hatch, wheels, paint, kits or aero)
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
const _headerH = 54.0, _labelH = 40.0, _cellH = 250.0;

/// Metres seen top to bottom in every cell (one scale for the sheet).
const _span = 2.3;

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

/// The labels' font: Inter where it is installed, else Windows' Arial.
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

/// A view: its name, cell width, yaw, pitch, and where the person stands
/// (and turns) for it, given the car's size.
typedef _View = (
  String name,
  double width,
  double yaw,
  double pitch,
  (Vector3, double) Function(CarBody b) person,
);

final List<_View> _views = [
  (
    'front',
    340,
    math.pi / 2,
    -0.06,
    (b) => (Vector3(0, 0, -(b.width / 2 + 0.5)), math.pi / 2),
  ),
  ('side', 560, 0, -0.04, (b) => (Vector3(b.length / 2 + 0.5, 0, 0), 0)),
  (
    'three-quarter',
    580,
    math.pi / 4,
    -0.3,
    (b) =>
        (Vector3(b.length / 2 + 0.25, 0, -(b.width / 2 + 0.65)), math.pi / 4),
  ),
];

/// A camera at [yaw], [pitch] whose picture's middle is the middle of
/// [points] (seen across), [_span] metres seen top to bottom.
Camera _camera(List<Vector3> points, double yaw, double pitch) {
  const fov = 12.0;
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.5);
  final f = cam.forward;
  final right = Vector3(math.cos(yaw), 0, -math.sin(yaw));
  final up = right.cross(f);
  (double, double) range(Vector3 axis) {
    var lo = double.infinity, hi = -double.infinity;
    for (final p in points) {
      lo = math.min(lo, p.dot(axis));
      hi = math.max(hi, p.dot(axis));
    }
    return (lo, hi);
  }

  final (r0, r1) = range(right);
  final (u0, u1) = range(up);
  final (f0, f1) = range(f);
  final target =
      right * ((r0 + r1) / 2) + up * ((u0 + u1) / 2) + f * ((f0 + f1) / 2);
  cam.position = target - f * (_span / 2 / math.tan(fov / 2 * math.pi / 180));
  return cam;
}

List<Vector3> _corners(List<double> b) => [
  for (final x in [b[0], b[3]])
    for (final y in [b[1], b[4]])
      for (final z in [b[2], b[5]]) Vector3(x, y, z),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const mode = String.fromEnvironment('MODE', defaultValue: 'scale');

  test('car sheets', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);
    if (mode == 'hatch') return _hatchSheet(out);
    if (mode == 'close') return _closeUps(out);
    if (mode == 'wheels') return _wheelsSheet(out);
    if (mode == 'paint') return _paintSheet(out);
    if (mode == 'kits') return _kitSheets(out);
    if (mode == 'aero') return _aeroSheets(out);
    if (mode != 'scale') return;

    final person = await buildFacet(keiDesign.toSpec(), look: FacetLook.clean);
    final personBox = visibleBounds(person.root)!;
    final personH = personBox[4] - personBox[1];
    final floor = Node(
      name: 'floor',
      mesh: planeMesh(60, 60, split: 30),
      material: Surface(color: _floor, lit: false, fogged: false),
      layer: -1,
    );

    final w = _views.fold(0.0, (a, v) => a + v.$2);
    final rowH = _labelH + _cellH;
    final h = _headerH + rowH * carBodies.length;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(_bg),
    );
    _text(
      canvas,
      'Car Creator, step 1: every body as a grey box at true size, beside '
      'a Character Creator person (${(personH * 1000).round()} mm tall)',
      12,
      10,
      size: 17,
    );
    _text(
      canvas,
      'One scale for the whole sheet. Front at the nose, right-hand drive. '
      'Sizes: length x width x height, wheelbase.',
      12,
      32,
    );
    final renderer = Renderer();
    for (final (row, b) in carBodies.indexed) {
      final car = await buildCar(
        CarKit.repair(CarDesign(parts: {'body': b.id})),
      );
      final y0 = _headerH + row * rowH;
      String mm(double m) => '${(m * 1000).round()}';
      _text(
        canvas,
        '${b.label}   ${mm(b.length)} x ${mm(b.width)} x ${mm(b.height)} mm,'
        ' wheelbase ${mm(b.wheelbase)} mm',
        12,
        y0 + 4,
        size: 15,
      );
      _text(
        canvas,
        '${b.note}. Seats ${b.seats}, engine: '
        '${b.engine.label.toLowerCase()}. Refs: ${b.refs}',
        12,
        y0 + 22,
        size: 11,
        color: 0xFFDADADF,
      );
      var x = 0.0;
      for (final (name, cw, yaw, pitch, place) in _views) {
        final (at, turn) = place(b);
        person.root
          ..position = at
          ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), turn);
        final scene = Scene(sky: _bg, fogNear: 60, fogFar: 90)
          ..root.add(floor)
          ..root.add(car.root)
          ..root.add(person.root);
        final cam = _camera(
          [
            ..._corners(car.model.bounds),
            ..._corners([
              at.x - 0.3,
              0,
              at.z - 0.3,
              at.x + 0.3,
              personH,
              at.z + 0.3,
            ]),
          ],
          yaw,
          pitch,
        );
        canvas.save();
        canvas.translate(x, y0 + _labelH);
        canvas.clipRect(ui.Rect.fromLTWH(0, 0, cw - 2, _cellH - 2));
        renderer.paint(
          canvas,
          ui.Size(cw - 2, _cellH - 2),
          scene,
          cam,
          RenderOptions.clean,
        );
        canvas.restore();
        renderer.clearCache();
        _text(canvas, name, x + 8, y0 + _labelH + _cellH - 20, size: 11);
        x += cw;
      }
      car.dispose();
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/scale.png').writeAsBytesSync(png!.buffer.asUint8List());
    person.dispose();
  }, timeout: const Timeout(Duration(minutes: 5)));
}

/// The Hot Hatch's sheet: 8 views shut, 8 all open, then the cabin with
/// the driver on the right and on the left.
Future<void> _hatchSheet(String out) async {
  const design = String.fromEnvironment('WAY', defaultValue: '');
  const cw = 520.0, ch = 360.0, header = 64.0, label = 26.0;
  const cols = 4;
  const ps1 = RenderOptions(fog: false);
  final person = await buildFacet(keiDesign.toSpec(), look: FacetLook.ps1);
  final personBox = visibleBounds(person.root)!;
  final personH = personBox[4] - personBox[1];
  final floor = Node(
    name: 'floor',
    mesh: planeMesh(200, 200, split: 20),
    material: Surface(color: _floor, lit: false, fogged: false),
    layer: -2,
  );
  CarDesign of(Drive drive) {
    var d = CarDesign(parts: {'body': 'hotHatch', 'drive': drive.name});
    for (final w in CarKit.colorways) {
      if (w.label == design) d = w.applyTo(d);
    }
    return CarKit.repair(d);
  }

  final rhd = await buildCar(of(Drive.rhd));
  final lhd = await buildCar(of(Drive.lhd));
  final b = rhd.model.body;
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
  final rowH = ch + label;
  final w = cw * cols, h = header + rowH * 6 + 40;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, w, h),
    ui.Paint()..color = const ui.Color(_bg),
  );
  String mm(double m) => '${(m * 1000).round()}';
  _text(
    canvas,
    'Car Creator, step 2: the Hot Hatch body '
    '(${mm(b.length)} x ${mm(b.width)} x ${mm(b.height)} mm, '
    '${rhd.model.triangleCount} triangles) beside a person '
    '(${(personH * 1000).round()} mm)',
    12,
    10,
    size: 19,
  );
  _text(
    canvas,
    'PS1 look. Rows 1-2: shut. Rows 3-4: doors, bonnet and hatch open. '
    'Rows 5-6: the cabin, right-hand drive and left-hand drive.',
    12,
    38,
    size: 13,
  );
  final renderer = Renderer();
  var cell = 0;
  void shot(
    String name,
    Car car,
    double yaw,
    double pitch, {
    double span = 3.5,
    Vector3? target,
    Vector3? personAt,
    double turn = 0,
    Set<String> hide = const {},
  }) {
    final x = (cell % cols) * cw, y = header + (cell ~/ cols) * rowH;
    cell++;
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
    for (final e in nodes.entries) {
      e.value.visible = !hide.any((p) => e.key.startsWith(p));
    }
    const fov = 14.0;
    final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.4);
    final t = target ?? Vector3(0, 0.72, 0);
    cam.position =
        t - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
    canvas.save();
    canvas.translate(x, y + label);
    canvas.clipRect(ui.Rect.fromLTWH(0, 0, cw - 2, ch - 2));
    renderer.paint(canvas, ui.Size(cw - 2, ch - 2), scene, cam, ps1);
    canvas.restore();
    renderer.clearCache();
    _text(canvas, name, x + 8, y + 5, size: 13);
    for (final n in nodes.values) {
      n.visible = true;
    }
  }

  // Where the person stands for a view: beside the car, clear of the
  // doors, never between it and the camera.
  (Vector3, double) stand(double yaw) {
    final c = math.cos(yaw), s = math.sin(yaw);
    // To the picture's right of the car, a little behind it.
    final right = Vector3(c, 0, -s), back = Vector3(-s, 0, -c);
    final reach = (c.abs() * b.length + s.abs() * b.width) / 2;
    final at = right * (reach + 0.55) + back * 0.3;
    return (at, yaw);
  }

  for (final pose in [CarPose.shut, CarPose.allOpen]) {
    rhd.pose = pose;
    for (final (name, yaw, pitch) in views) {
      final (at, turn) = stand(yaw);
      final open = pose == CarPose.allOpen;
      shot(
        '${open ? 'open' : 'shut'}: $name',
        rhd,
        yaw,
        pitch,
        span: open ? 3.7 : 3.1,
        target:
            Vector3(0, open ? 1.0 : 0.8, 0) +
            Vector3(math.cos(yaw), 0, -math.sin(yaw)) * 0.45,
        personAt:
            at +
            (open
                ? Vector3(math.cos(yaw), 0, -math.sin(yaw)) *
                      (0.15 + 0.7 * math.sin(yaw).abs())
                : Vector3.zero()),
        turn: turn,
      );
    }
  }
  // The cabin: from above with the roof and glass lifted off, through
  // the open doors, through the windscreen, and the boot.
  const lifted = {'roof', 'headliner', 'glass'};
  for (final (drive, car) in [
    ('right-hand drive', rhd),
    ('left-hand drive', lhd),
  ]) {
    final dz = car.model.mounts.cabin.driverSide.sign;
    car.pose = CarPose.shut;
    shot(
      '$drive: from above, roof and glass lifted off',
      car,
      math.pi / 2 - 0.5 * dz,
      -0.95,
      span: 3.3,
      target: Vector3(-0.1, 0.6, 0),
      hide: lifted,
    );
    shot(
      '$drive: through the windscreen',
      car,
      math.pi / 2 + 0.22 * dz,
      -0.2,
      span: 1.9,
      target: Vector3(0.5, 0.85, 0),
    );
    car.pose = CarPose.allOpen;
    shot(
      "$drive: in at the driver's door",
      car,
      -0.5 + (dz > 0 ? 0 : math.pi + 1.0),
      -0.3,
      span: 2.3,
      target: Vector3(0.45, 0.6, dz * 0.45),
    );
    shot(
      '$drive: all open, from behind',
      car,
      -math.pi / 2 - 0.5 * dz,
      -0.34,
      span: 3.3,
      target: Vector3(-0.3, 0.9, 0),
    );
  }
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File(
    '$out/hatch_body${design.isEmpty ? '' : '_${design.replaceAll(' ', '_')}'}.png',
  ).writeAsBytesSync(png!.buffer.asUint8List());
  person.dispose();
  rhd.dispose();
  lhd.dispose();
}

/// Close-ups of the Hot Hatch in the clean look (to check its details):
/// `close_<n>.png`. VIEWS: "yaw,pitch,span,x,y,z,open" separated by ";"
/// (degrees, metres; open 0 or 1).
Future<void> _closeUps(String out) async {
  const views = String.fromEnvironment(
    'VIEWS',
    defaultValue: '45,-15,3.2,0,0.7,0,0;-45,-15,3.2,0,0.7,0,0',
  );
  const drive = String.fromEnvironment('DRIVE', defaultValue: 'rhd');
  const hide = String.fromEnvironment('HIDE', defaultValue: '');
  const ps1 = bool.fromEnvironment('PS1');
  final car = await buildCar(
    CarKit.repair(CarDesign(parts: {'body': 'hotHatch', 'drive': drive})),
  );
  final floor = Node(
    name: 'floor',
    mesh: planeMesh(200, 200, split: 20),
    material: Surface(color: _floor, lit: false, fogged: false),
    layer: -2,
  );
  final renderer = Renderer();
  for (final (i, v) in views.split(';').indexed) {
    final n = [for (final x in v.split(',')) double.parse(x)];
    car.pose = n[6] > 0 ? CarPose.allOpen : CarPose.shut;
    for (final e in car.root.byName().entries) {
      e.value.visible =
          hide.isEmpty || !hide.split(',').any((p) => e.key.startsWith(p));
    }
    final scene = Scene(sky: _bg, fogNear: 100, fogFar: 200)
      ..root.add(floor)
      ..root.add(car.root);
    const fov = 20.0;
    final cam = Camera(
      yaw: n[0] * math.pi / 180,
      pitch: n[1] * math.pi / 180,
      fov: fov,
      near: 0.2,
    );
    cam.position =
        Vector3(n[3], n[4], n[5]) -
        cam.forward * (n[2] / 2 / math.tan(fov / 2 * math.pi / 180));
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    renderer.paint(
      canvas,
      const ui.Size(1000, 640),
      scene,
      cam,
      ps1 ? const RenderOptions(lowRes: 320, fog: false) : RenderOptions.clean,
    );
    final img = await rec.endRecording().toImage(1000, 640);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/close_$i.png').writeAsBytesSync(png!.buffer.asUint8List());
    renderer.clearCache();
  }
  car.dispose();
}

/// The wheels' sheet.
Future<void> _wheelsSheet(String out) async {
  const cols = 5, cw = 420.0, ch = 300.0, label = 40.0, title = 34.0;
  const ps1 = RenderOptions(fog: false);
  final person = await buildFacet(keiDesign.toSpec(), look: FacetLook.ps1);
  final floor = Node(
    name: 'floor',
    mesh: planeMesh(200, 200, split: 20),
    material: Surface(color: _floor, lit: false, fogged: false),
    layer: -2,
  );
  CarDesign car(
    Map<String, String> parts, {
    String body = 'hotHatch',
    String? way,
    Map<String, int> colors = const {},
  }) {
    var d = CarDesign(parts: {'body': body, ...parts});
    for (final w in CarKit.colorways) {
      if (w.label == way) d = w.applyTo(d);
    }
    return CarKit.repair(d.copyWith(colors: {...d.colors, ...colors}));
  }

  String says(CarDesign d) {
    final w = CarKit.wheelsOf(d);
    final mm = (w.radius * 2000).round();
    return '${w.rim.label}, ${w.finish.label.toLowerCase()}; '
        '${w.tyre.label.toLowerCase()} ${(w.width * 1000).round()} mm on '
        '${w.inch} in ($mm mm tall)';
  }

  // The sections: a title and its cells (label, design, view).
  final sections = <(String, List<(String, CarDesign, String)>)>[];
  const rims = <(RimStyle, RimFinish, int, String, String)>[
    (RimStyle.steelDome, RimFinish.painted, 0xFFC4C8CC, 'stock', 'drum'),
    (RimStyle.steelCap, RimFinish.painted, 0xFFDCDDE0, 'stock', 'drum'),
    (RimStyle.rally8, RimFinish.painted, 0xFFF4F1E6, '14', 'disc'),
    (RimStyle.spoke5, RimFinish.gunmetal, 0, '15', 'big'),
    (RimStyle.spoke6, RimFinish.polishedLip, 0xFF1D2B5C, '14', 'disc'),
    (RimStyle.split5, RimFinish.painted, 0xFF202226, '15', 'big'),
    (RimStyle.deepDish, RimFinish.painted, 0xFFC8302C, '15', 'disc'),
    (RimStyle.mesh, RimFinish.painted, 0xFFC4C8CC, '14', 'disc'),
    (RimStyle.fineMesh, RimFinish.gold, 0, '14', 'disc'),
    (RimStyle.turbine, RimFinish.chrome, 0, '14', 'disc'),
  ];
  sections.add((
    'Rims, close up (open rims show their brakes; the sheet picks a '
        'finish and colour for each, all can be any)',
    [
      for (final (rim, fin, c, size, brakes) in rims)
        () {
          final d = car(
            {
              'rim': rim.name,
              'rimFinish': fin.name,
              'wheelSize': size,
              'brakes': brakes,
            },
            colors: {if (c != 0) 'rim': c, 'caliper': 0xFFF2D640},
          );
          return (
            '${rim.label}: ${fin.label.toLowerCase()}, '
                '${CarKit.wheelsOf(d).inch} in, '
                '${Brakes.values.byName(brakes).label.toLowerCase()}',
            d,
            'close',
          );
        }(),
    ],
  ));
  sections.add((
    'Tyres (plain rubber: no lettering), on 14 inch 6-spokes',
    [
      for (final t in TyreKind.values)
        () {
          final d = car({
            'rim': 'spoke6',
            'wheelSize': '14',
            'tyre': t.name,
            if (t == TyreKind.offroad) 'ride': 'lifted',
            if (t == TyreKind.stretched) 'tyreWidth': '175',
          });
          final w = CarKit.wheelsOf(d);
          return (
            '${t.label}: ${(w.width * 1000).round()} mm, '
                '${(w.radius * 2000).round()} mm tall',
            d,
            'tyre',
          );
        }(),
    ],
  ));
  sections.add((
    'Extremes on the Hot Hatch (each the furthest the stock arches take)',
    [
      ('Size: 12 inch', car({'wheelSize': '12', 'rim': 'spoke5'}), 'side'),
      ('Size: 17 inch', car({'wheelSize': '17', 'rim': 'spoke5'}), 'side'),
      (
        'Width: 135 mm',
        car({'tyreWidth': '135', 'rim': 'spoke5', 'wheelSize': '14'}),
        'corner',
      ),
      (
        'Width: 195 mm (the widest that fits)',
        car({'tyreWidth': '195', 'rim': 'spoke5', 'wheelSize': '14'}),
        'corner',
      ),
      (
        'Offset: tucked in 20 mm',
        car({'offset': 'in20', 'rim': 'deepDish', 'wheelSize': '14'}),
        'corner',
      ),
      (
        'Offset: out 20 mm',
        car({'offset': 'out20', 'rim': 'deepDish', 'wheelSize': '14'}),
        'corner',
      ),
      (
        'Camber: extreme 8°, out 20 mm',
        car({
          'camber': 'extreme',
          'offset': 'out20',
          'rim': 'deepDish',
          'wheelSize': '14',
          'tyre': 'stretched',
        }),
        'corner',
      ),
      (
        'Ride: slammed (-45 mm), stretched',
        car({
          'ride': 'slammed',
          'tyre': 'stretched',
          'wheelSize': '14',
          'rim': 'deepDish',
        }),
        'side',
      ),
      ('Ride: lowered (-20 mm)', car({'ride': 'lowered'}), 'side'),
      (
        'Ride: lifted (+70 mm), off-road',
        car({'ride': 'lifted', 'tyre': 'offroad', 'rim': 'spoke6'}),
        'side',
      ),
    ],
  ));
  // Steering: the same wheels at stock height (they fit) and lowered
  // (they rub at full lock), built as asked, then as repair makes them.
  CarDesign asked(Map<String, String> parts) {
    final d = car({});
    return d.copyWith(parts: {...d.parts, ...parts});
  }

  const turned = {'rim': 'mesh', 'wheelSize': '15', 'offset': 'out20'};
  final rubs = asked({...turned, 'ride': 'lowered'});
  sections.add((
    'Steering: the front wheels at full lock '
        '(${(steerLock * 180 / math.pi).round()}° either way), checked to '
        'clear the arches',
    [
      ('15 in, out 20 mm, stock height: right lock', asked(turned), 'steer-'),
      ('The same from above: left lock', asked(turned), 'steerTop+'),
      ('15 in, out 20 mm, lowered: right lock', rubs, 'steer-'),
      ('The same from above: left lock', rubs, 'steerTop+'),
      ('What repair makes of it', CarKit.repair(rubs), 'steer-'),
    ],
  ));
  sections.add((
    'Finished combinations',
    [
      (
        'Rally',
        car(
          {
            'rim': 'rally8',
            'wheelSize': '13',
            'ride': 'raised',
            'brakes': 'disc',
          },
          way: 'Lemon Navy',
          colors: {'rim': 0xFFF4F1E6, 'caliper': 0xFFC8302C},
        ),
        'full',
      ),
      (
        'Stance',
        car(
          {
            'rim': 'deepDish',
            'tyre': 'stretched',
            'wheelSize': '15',
            'tyreWidth': '175',
            'ride': 'slammed',
            'camber': 'stance',
            'offset': 'out10',
          },
          way: 'Mint Plum',
          colors: {'rim': 0xFF5B2E5E},
        ),
        'full',
      ),
      (
        'Gold mesh',
        car(
          {
            'rim': 'fineMesh',
            'rimFinish': 'gold',
            'wheelSize': '14',
            'ride': 'lowered',
          },
          colors: {'paint': 0xFF2A2C30, 'paint2': 0xFF2A2C30},
        ),
        'full',
      ),
      (
        'Track',
        car(
          {
            'rim': 'split5',
            'tyre': 'slick',
            'wheelSize': '15',
            'tyreWidth': '185',
            'ride': 'lowered',
            'camber': 'mild',
            'brakes': 'big',
          },
          way: 'Tangerine Teal',
          colors: {'rim': 0xFF202226, 'caliper': 0xFFF2D640},
        ),
        'full',
      ),
      (
        'Trail',
        car(
          {
            'rim': 'steelCap',
            'tyre': 'offroad',
            'ride': 'lifted',
            'tyreWidth': '165',
          },
          way: 'Coral Slate',
          colors: {'rim': 0xFFF4F1E6},
        ),
        'full',
      ),
    ],
  ));
  sections.add((
    'Any body (grey boxes until their panels are made)',
    [
      (
        'Kei Truck: turbine, white walls',
        car({
          'rim': 'turbine',
          'rimFinish': 'chrome',
          'tyre': 'whitewall',
        }, body: 'keiTruck'),
        'full',
      ),
      (
        'Roadster: mesh, lowered',
        car({'rim': 'mesh', 'ride': 'lowered'}, body: 'roadster'),
        'full',
      ),
      (
        'Kei 4x4: 6-spoke, off-road, lifted',
        car({
          'rim': 'spoke6',
          'tyre': 'offroad',
          'ride': 'lifted',
        }, body: 'kei4x4'),
        'full',
      ),
      (
        'Retro Coupe: steel, white walls',
        car({'rim': 'steelCap', 'tyre': 'whitewall'}, body: 'retroCoupe'),
        'full',
      ),
      (
        'Tall Wagon: deep dish, stretched, slammed',
        car({
          'rim': 'deepDish',
          'tyre': 'stretched',
          'ride': 'slammed',
          'wheelSize': '14',
        }, body: 'tallWagon'),
        'full',
      ),
    ],
  ));

  // The arch-fit rules at work: what is asked, what is flagged, what
  // repair picks.
  final asks = <(String, Map<String, String>)>[
    ('17 in, 205 mm', {'wheelSize': '17', 'tyreWidth': '205'}),
    ('Chunky off-road at stock height', {'tyre': 'offroad'}),
    ('Slammed on stock tyres', {'ride': 'slammed'}),
    ('Poke 35 mm', {'offset': 'out35'}),
    ('Extreme camber', {'camber': 'extreme'}),
    (
      'Lowered on 15 in, out 20 mm',
      {'wheelSize': '15', 'offset': 'out20', 'ride': 'lowered'},
    ),
    (
      'Big brakes on 12 in',
      {'wheelSize': '12', 'brakes': 'big', 'rim': 'spoke5'},
    ),
  ];
  final rules = <String>[
    for (final (what, parts) in asks)
      () {
        final d = CarDesign(parts: {'body': 'hotHatch', ...parts});
        final why = CarKit.wheelFit(d).map((p) => p.message).join('; ');
        final fixed = CarKit.repair(d);
        final changed = [
          for (final e in parts.keys)
            if (fixed.parts[e] != parts[e]) '$e ${fixed.parts[e]}',
          for (final e in ['ride', 'tyre', 'wheelSize', 'offset'])
            if (!parts.containsKey(e) &&
                fixed.parts[e] != 'stock' &&
                fixed.parts[e] != 'street')
              '$e ${fixed.parts[e]}',
        ];
        return '$what: $why.  Repair: ${changed.join(', ')}';
      }(),
  ];

  final rowH = label + ch;
  var h = 64.0;
  for (final (_, cells) in sections) {
    h += title + rowH * ((cells.length + cols - 1) ~/ cols);
  }
  h += title + rules.length * 20 + 60;
  const w = cw * cols;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, w, h),
    ui.Paint()..color = const ui.Color(_bg),
  );
  _text(
    canvas,
    'Car Creator, step 3: wheels (rims, tyres, size, width, offset, '
    'camber, ride height, brakes; arch-fit rules)',
    12,
    10,
    size: 19,
  );
  _text(
    canvas,
    'PS1 look. Ten rims in five finishes, five tyres (tread from the '
    'tread tile), 12-17 in, 135-205 mm. Triangles per car shown under '
    'each.',
    12,
    38,
    size: 13,
  );
  final renderer = Renderer();
  var y = 64.0;
  for (final (name, cells) in sections) {
    _text(canvas, name, 12, y + 8, size: 15);
    y += title;
    for (final (i, (what, d, view)) in cells.indexed) {
      final x = (i % cols) * cw, top = y + (i ~/ cols) * rowH;
      final steers = view.startsWith('steer');
      final c = steers
          ? await instantiateCar(buildCarModelAsAsked(d))
          : await buildCar(d);
      if (steers) c.steer(view.endsWith('-') ? -steerLock : steerLock);
      final m = c.model;
      final hub = m.pieces.firstWhere((p) => p.name == 'wheel.front.right');
      final b = m.body;
      final (yaw, pitch, span, target, personAt) = switch (view) {
        'close' => (0.3, -0.1, 0.78, hub.position + Vector3(0, 0, 0.05), null),
        'tyre' => (0.6, -0.18, 0.95, hub.position + Vector3(0, 0, 0.03), null),
        'side' => (
          0.0,
          -0.04,
          3.6,
          Vector3(0.4, 0.75, 0),
          Vector3(b.length / 2 + 0.55, 0, -0.2),
        ),
        'corner' => (
          1.2,
          -0.03,
          0.95,
          hub.position + Vector3(0, 0.04, 0),
          null,
        ),
        'steer-' || 'steer+' => (
          0.95,
          -0.16,
          1.5,
          hub.position + Vector3(0.05, 0.14, 0),
          null,
        ),
        'steerTop-' || 'steerTop+' => (
          math.pi / 2,
          -1.35,
          2.0,
          Vector3(hub.position.x - 0.1, 0.5, 0),
          null,
        ),
        'front' => (
          math.pi / 2,
          -0.04,
          2.4,
          Vector3(0, 0.7, -0.35),
          Vector3(0, 0, -(b.width / 2 + 0.45)),
        ),
        _ => (
          math.pi / 4,
          -0.22,
          3.4,
          Vector3(0.2, 0.75, -0.2),
          Vector3(b.length / 2 + 0.1, 0, -(b.width / 2 + 0.7)),
        ),
      };
      final scene =
          Scene(
              sky: _bg,
              fogNear: 150,
              fogFar: 200,
              ambient: 0xFF9098A0,
              sunDirection: Vector3(-0.5, -1, -0.45),
            )
            ..root.add(floor)
            ..root.add(c.root);
      if (personAt != null) {
        person.root
          ..position = personAt
          ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), yaw);
        scene.root.add(person.root);
      }
      const fov = 14.0;
      final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.2);
      cam.position =
          target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
      canvas.save();
      canvas.translate(x, top + label);
      canvas.clipRect(ui.Rect.fromLTWH(0, 0, cw - 2, ch - 2));
      renderer.paint(canvas, ui.Size(cw - 2, ch - 2), scene, cam, ps1);
      canvas.restore();
      renderer.clearCache();
      _text(canvas, what, x + 8, top + 3, size: 12);
      final fit = CarKit.wheelFit(d).map((p) => p.message).join('; ');
      _text(
        canvas,
        steers
            ? (fit.isEmpty ? 'Fits: clears the arches at full lock' : fit)
            : '${says(d)}; ${m.triangleCount} tris',
        x + 8,
        steers && fit.isNotEmpty ? top + 17 : top + 20,
        size: 10,
        color: 0xFFDADADF,
        width: cw - 16,
      );
      c.dispose();
    }
    y += rowH * ((cells.length + cols - 1) ~/ cols);
  }
  _text(
    canvas,
    'Arch fit: asked for on the Hot Hatch -> flagged with the reason -> '
    'what repair picks',
    12,
    y + 8,
    size: 15,
  );
  y += title;
  for (final r in rules) {
    y += _text(canvas, r, 12, y, size: 12, width: w - 24) + 4;
  }
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$out/wheels.png').writeAsBytesSync(png!.buffer.asUint8List());
  person.dispose();
}

/// The paint sheet (step 4).
Future<void> _paintSheet(String out) async {
  const cols = 6, cw = 360.0, ch = 270.0, label = 40.0, title = 34.0;
  const ps1 = RenderOptions(fog: false);
  final person = await buildFacet(keiDesign.toSpec(), look: FacetLook.ps1);
  final floor = Node(
    name: 'floor',
    mesh: planeMesh(200, 200, split: 20),
    material: Surface(color: _floor, lit: false, fogged: false),
    layer: -2,
  );
  CarDesign car({
    Map<String, String> parts = const {},
    Map<String, int> colors = const {},
    CarColorway? way,
    String body = 'hotHatch',
  }) {
    var d = CarDesign(parts: {'body': body});
    if (way != null) d = way.applyTo(d);
    return CarKit.repair(
      d.copyWith(
        parts: {...d.parts, ...parts},
        colors: {...d.colors, ...colors},
      ),
    );
  }

  String says(CarDesign d) {
    final f = PaintFinish.of(d), t = TwoTone.of(d), tr = TrimStyle.of(d);
    return '${f.label}; two-tone: ${t.label.toLowerCase()}; '
        'trim: ${tr.label.toLowerCase()}';
  }

  const cobalt = 0xFF2E58C8;
  const one = {'twoTone': 'mono', 'trimStyle': 'plastic'};
  final sections = <(String, List<(String, CarDesign, String)>)>[];
  sections.add((
    'Every finish in one colour (cobalt, one colour all over): front '
        'three-quarter',
    [
      for (final f in PaintFinish.values)
        (
          f.label,
          car(
            parts: {...one, 'paintFinish': f.name},
            colors: {'paint': cobalt},
          ),
          'car',
        ),
    ],
  ));
  sections.add((
    'The same, close: the front half',
    [
      for (final f in PaintFinish.values)
        (
          f.label,
          car(
            parts: {...one, 'paintFinish': f.name},
            colors: {'paint': cobalt},
          ),
          'close',
        ),
    ],
  ));
  sections.add((
    'The grain kept under the paint: the driver\'s door up close, then '
        'the page itself (the right side, texels x4)',
    [
      for (final f in PaintFinish.values)
        (
          f.label,
          car(
            parts: {...one, 'paintFinish': f.name},
            colors: {'paint': cobalt},
          ),
          'panel',
        ),
      for (final f in [
        PaintFinish.solid,
        PaintFinish.metallic,
        PaintFinish.pearl,
        PaintFinish.candy,
        PaintFinish.matte,
      ])
        (
          'Page: ${f.label.toLowerCase()}',
          car(
            parts: {...one, 'paintFinish': f.name},
            colors: {'paint': cobalt},
          ),
          'page',
        ),
    ],
  ));
  const shades = [
    ('white', 0xFFF0F0EC),
    ('silver', 0xFFB8BCC2),
    ('black', 0xFF202228),
    ('red', 0xFFC8302C),
    ('lime', 0xFFB6E04A),
    ('purple', 0xFF6A3FA0),
  ];
  for (final f in [
    PaintFinish.metallic,
    PaintFinish.pearl,
    PaintFinish.candy,
  ]) {
    sections.add((
      '${f.label} in several colours',
      [
        for (final (name, c) in shades)
          (
            '${f.label} $name',
            car(parts: {...one, 'paintFinish': f.name}, colors: {'paint': c}),
            'car',
          ),
      ],
    ));
  }
  sections.add((
    'Two-tone: where the second colour goes (metallic tangerine over '
        'navy)',
    [
      for (final t in TwoTone.values)
        (
          t.label,
          car(
            parts: {'twoTone': t.name, 'paintFinish': 'metallic'},
            colors: {'paint': 0xFFE8742A, 'paint2': 0xFF1D2B5C},
          ),
          t.top ? 'high' : 'car',
        ),
      (
        'Roof, from behind',
        car(
          parts: {'twoTone': 'roof', 'paintFinish': 'metallic'},
          colors: {'paint': 0xFFE8742A, 'paint2': 0xFF1D2B5C},
        ),
        'rear',
      ),
    ],
  ));
  sections.add((
    'Trim: plastic (in the trim colour), chrome, body colour; the accent '
        'is the pinstripe in the side strip and the bar in the bumper',
    [
      for (final t in TrimStyle.values)
        (
          '${t.label}: the nose',
          car(
            parts: {'trimStyle': t.name, 'twoTone': 'mono'},
            colors: {'paint': 0xFF9EDFC0, 'accent': 0xFFE0408C},
          ),
          'nose',
        ),
      for (final t in TrimStyle.values)
        (
          '${t.label}: the side',
          car(
            parts: {'trimStyle': t.name, 'twoTone': 'mono'},
            colors: {'paint': 0xFF9EDFC0, 'accent': 0xFFE0408C},
          ),
          'strip',
        ),
    ],
  ));
  sections.add((
    'Hot Hatch colourways (each sets its finish, two-tone and trim; '
        'the last is the one faithful look)',
    [
      for (final w in CarKit.hatchColorways)
        ('${w.label}${w.faithful ? ' (faithful)' : ''}', car(way: w), 'full'),
    ],
  ));
  sections.add((
    'The generic colourways (any body; the grey boxes stay grey until '
        'their panels are made), here on the Hot Hatch',
    [
      for (final w in CarKit.colorways)
        ('${w.label}${w.faithful ? ' (faithful)' : ''}', car(way: w), 'full'),
    ],
  ));
  sections.add((
    'Moving panels keep their finish: doors, bonnet and hatch open',
    [
      for (final w in CarKit.hatchColorways.take(3))
        (w.label, car(way: w), 'open'),
      (
        'Pearl white, open',
        car(
          parts: {...one, 'paintFinish': 'pearl'},
          colors: {'paint': 0xFFF0F0EC},
        ),
        'open',
      ),
    ],
  ));

  final rowH = label + ch;
  var h = 64.0;
  for (final (_, cells) in sections) {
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
    'Car Creator, step 4: paint (finishes, two-tone, trim, accent; '
    'colourways)',
    12,
    10,
    size: 19,
  );
  _text(
    canvas,
    'PS1 look. Seven finishes baked into the page and the vertex light '
    '(nothing per frame): panels on the enamel tile, bumpers on the '
    'plastic tile, chrome on the metal tile, primer on the paper tile.',
    12,
    38,
    size: 13,
  );
  final renderer = Renderer();
  var y = 64.0;
  for (final (name, cells) in sections) {
    _text(canvas, name, 12, y + 8, size: 15);
    y += title;
    for (final (i, (what, d, view)) in cells.indexed) {
      final x = (i % cols) * cw, top = y + (i ~/ cols) * rowH;
      _text(canvas, what, x + 8, top + 3, size: 12);
      _text(
        canvas,
        says(d),
        x + 8,
        top + 20,
        size: 10,
        color: 0xFFDADADF,
        width: cw - 16,
      );
      if (view == 'page') {
        // The right side's paint as the page holds it, around the door.
        final m = buildCarModel(d);
        const x0 = 40, y0 = 8, n = 88, k = 3.0;
        final px = m.page!;
        canvas.save();
        canvas.translate(x + 2, top + label + 2);
        for (var ty = 0; ty < 64; ty++) {
          for (var tx = 0; tx < n; tx++) {
            final c = px[(y0 + ty) * m.pageSize + x0 + tx];
            canvas.drawRect(
              ui.Rect.fromLTWH(
                tx * k * 4 / 3,
                ty * k * 4 / 3,
                k * 4 / 3,
                k * 4 / 3,
              ),
              ui.Paint()..color = ui.Color(c),
            );
          }
        }
        canvas.restore();
        continue;
      }
      final c = await buildCar(d);
      if (view == 'open') c.pose = CarPose.allOpen;
      final b = c.model.body;
      final lift = c.model.lift;
      final (yaw, pitch, span, target, personAt) = switch (view) {
        'close' => (
          math.pi / 4,
          -0.2,
          1.6,
          Vector3(0.95, 0.6 + lift, 0.25),
          null,
        ),
        'panel' => (0.22, -0.06, 0.42, Vector3(0.25, 0.62 + lift, 0.7), null),
        'nose' => (
          math.pi / 2 - 0.25,
          -0.1,
          1.25,
          Vector3(1.55, 0.42 + lift, 0.05),
          null,
        ),
        'strip' => (0.18, -0.08, 1.0, Vector3(0.45, 0.62 + lift, 0.7), null),
        'car' => (math.pi / 4, -0.22, 3.0, Vector3(0.05, 0.7, 0), null),
        'high' => (math.pi / 4, -0.55, 3.0, Vector3(0.05, 0.6, 0), null),
        'rear' => (
          -3 * math.pi / 4 + math.pi / 2,
          -0.3,
          3.0,
          Vector3(-0.05, 0.7, 0),
          null,
        ),
        'open' => (math.pi / 4, -0.25, 3.6, Vector3(0.05, 0.75, 0), null),
        _ => (
          math.pi / 4,
          -0.22,
          3.4,
          Vector3(0.2, 0.75, -0.2),
          Vector3(b.length / 2 + 0.1, 0, -(b.width / 2 + 0.7)),
        ),
      };
      final scene =
          Scene(
              sky: _bg,
              fogNear: 150,
              fogFar: 200,
              ambient: 0xFF9098A0,
              sunDirection: Vector3(-0.5, -1, -0.45),
            )
            ..root.add(floor)
            ..root.add(c.root);
      if (personAt != null) {
        person.root
          ..position = personAt
          ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), yaw);
        scene.root.add(person.root);
      }
      const fov = 14.0;
      final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.1);
      cam.position =
          target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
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
  File('$out/paint.png').writeAsBytesSync(png!.buffer.asUint8List());
  person.dispose();
}

/// A cell of a kit sheet: its name, the car, the view, a note.
typedef Cell = (String, CarDesign, String, String);

/// The kit sheets (step 5): kits_front.png and kits_rear.png.
Future<void> _kitSheets(String out) async {
  const only = String.fromEnvironment('ONLY');
  const cols = 6, cw = 360.0, ch = 270.0, label = 40.0, title = 34.0;
  const ps1 = RenderOptions(fog: false);
  final person = await buildFacet(keiDesign.toSpec(), look: FacetLook.ps1);
  final floor = Node(
    name: 'floor',
    mesh: planeMesh(200, 200, split: 20),
    material: Surface(color: _floor, lit: false, fogged: false),
    layer: -2,
  );
  // One colour for the option rows: parts read against a mid paint.
  const base = {
    'twoTone': 'mono',
    'paintFinish': 'solid',
    'trimStyle': 'plastic',
  };
  const teal = {'paint': 0xFF2BA8A4, 'accent': 0xFFF2D640};
  CarDesign car(
    Map<String, String> parts, {
    Map<String, int> colors = teal,
    CarColorway? way,
    String body = 'hotHatch',
  }) {
    var d = CarDesign(parts: {'body': body, ...base});
    if (way != null) d = way.applyTo(d);
    return CarKit.repair(
      d.copyWith(
        parts: {...d.parts, ...parts},
        colors: {...d.colors, if (way == null) ...colors},
      ),
    );
  }

  final stockTris = buildCarModel(car(const {})).triangleCount;
  List<Cell> slotRow(
    String slot,
    String view, [
    Map<String, String> more = const {},
  ]) => [
    for (final o in CarKit.slot(slot)!.options)
      (o.label, car({...more, slot: o.id}), view, o.note),
  ];
  Cell combo(
    String name,
    String view,
    Map<String, String> parts,
    CarColorway way, [
    String body = 'hotHatch',
  ]) => (name, car(parts, way: way, body: body), view, '');
  final ways = CarKit.hatchColorways;
  CarColorway way(String name) => ways.firstWhere((w) => w.label == name);

  const rally = {
    'bumperF': 'rally',
    'grille': 'mesh',
    'fogLamps': 'rallyPods',
    'towHook': 'strap',
    'headlights': 'roundTwin',
    'bumperR': 'stock',
    'taillights': 'stock',
    'exhaust': 'singleRound',
    'ride': 'stock',
    'rim': 'rally8',
  };
  const street = {
    'bumperF': 'lip',
    'grille': 'slats',
    'headlights': 'slant',
    'lightCovers': 'eyelids',
    'fogLamps': 'square',
    'bumperR': 'diffuser',
    'taillights': 'smoked',
    'exhaust': 'twin',
    'ride': 'lowered',
    'rim': 'deepDish',
    'wheelSize': '14',
  };
  const offroad = {
    'bumperF': 'bullBar',
    'grille': 'mesh',
    'fogLamps': 'rallyPods',
    'towHook': 'steel',
    'bumperR': 'towHitch',
    'taillights': 'ledBar',
    'exhaust': 'highExit',
    'ride': 'lifted',
    'tyre': 'offroad',
  };
  const winch = {
    'bumperF': 'winch',
    'grille': 'intercooler',
    'engine': 'turboThree',
    'intercooler': 'front',
    'headlights': 'square',
    'fogLamps': 'roundYellow',
    'towHook': 'steel',
    'bumperR': 'step',
    'taillights': 'round',
    'exhaust': 'highExit',
    'ride': 'lifted',
    'tyre': 'offroad',
  };
  const retro = {
    'bumperF': 'steelBar',
    'grille': 'chromeRetro',
    'headlights': 'roundSingle',
    'lightCovers': 'yellow',
    'fogLamps': 'roundYellow',
    'bumperR': 'step',
    'taillights': 'round',
    'exhaust': 'singleRound',
    'trimStyle': 'chrome',
  };
  const aero = {
    'bumperF': 'aero',
    'grille': 'delete',
    'headlights': 'roundTwin',
    'lightCovers': 'clear',
    'towHook': 'strap',
    'bumperR': 'diffuser',
    'taillights': 'clear',
    'exhaust': 'oval',
    'ride': 'lowered',
  };
  final faces = <(String, Map<String, String>, CarColorway)>[
    ('Rally', rally, way('Tricolour')),
    ('Street', street, way('Midnight Cherry')),
    ('Off-road', offroad, way('Olive Tangerine')),
    ('Winch truck', winch, way('Mustard Brick')),
    ('Retro', retro, way('Seafoam Coral')),
    ('Aero', aero, way('Arcade Night')),
  ];
  const greyKit = {
    'bumperF': 'bullBar',
    'grille': 'mesh',
    'headlights': 'roundSingle',
    'fogLamps': 'roundYellow',
    'towHook': 'strap',
    'bumperR': 'towHitch',
    'taillights': 'round',
    'exhaust': 'twin',
  };
  const greyKit2 = {
    'bumperF': 'aero',
    'grille': 'chromeRetro',
    'headlights': 'square',
    'lightCovers': 'eyelids',
    'fogLamps': 'square',
    'towHook': 'steel',
    'bumperR': 'step',
    'taillights': 'ledBar',
    'exhaust': 'highExit',
  };

  final sheets = <(String, String, List<(String, List<Cell>)>)>[
    (
      'kits_front',
      'Car Creator, step 5: front kits (bumpers, grilles, headlights, '
          'covers, fog lamps, tow hooks)',
      [
        ('Front bumper', slotRow('bumperF', 'nose')),
        ('Grille', slotRow('grille', 'face')),
        (
          'Headlights (set back in their sockets: bezel, bowl, lens)',
          slotRow('headlights', 'lamp'),
        ),
        (
          'Light covers',
          [
            ...slotRow('lightCovers', 'lamp'),
            (
              'Eyelids on round lamps',
              car({'lightCovers': 'eyelids', 'headlights': 'roundTwin'}),
              'lamp',
              '',
            ),
            (
              'Yellow film on round lamps',
              car({'lightCovers': 'yellow', 'headlights': 'roundSingle'}),
              'lamp',
              '',
            ),
          ],
        ),
        (
          'Fog lamps',
          [
            ...slotRow('fogLamps', 'nose'),
            (
              'Round yellow in the rally bumper\'s pockets',
              car({'fogLamps': 'roundYellow', 'bumperF': 'rally'}),
              'nose',
              '',
            ),
            (
              'Pods on the bull bar',
              car({'fogLamps': 'rallyPods', 'bumperF': 'bullBar'}),
              'nose',
              '',
            ),
          ],
        ),
        (
          'Tow hook',
          [
            ...slotRow('towHook', 'hook'),
            (
              'Strap, on the aero bumper',
              car({'towHook': 'strap', 'bumperF': 'aero'}),
              'hook',
              '',
            ),
          ],
        ),
        (
          'Face kits beside a person',
          [for (final (name, parts, w) in faces) combo(name, 'full', parts, w)],
        ),
        (
          'The same, close',
          [for (final (name, parts, w) in faces) combo(name, 'nose', parts, w)],
        ),
        (
          'The grey boxes with a kit (rough: parts stand on the box\'s face; '
              'what a body has no room for is swapped by repair)',
          [
            for (final b in carBodies.skip(1))
              (
                b.label,
                car(b.id.hashCode.isEven ? greyKit : greyKit2, body: b.id),
                'grey',
                '',
              ),
          ],
        ),
      ],
    ),
    (
      'kits_rear',
      'Car Creator, step 5: rear kits (bumpers, taillights, exhausts)',
      [
        ('Rear bumper', slotRow('bumperR', 'tail')),
        (
          'Taillights (set back in their sockets)',
          slotRow('taillights', 'tlamp'),
        ),
        ('Exhaust', slotRow('exhaust', 'pipe')),
        (
          'Face kits beside a person, from behind',
          [
            for (final (name, parts, w) in faces)
              combo(name, 'fullRear', parts, w),
          ],
        ),
        (
          'The same, close',
          [
            for (final (name, parts, w) in faces)
              combo(name, 'tailL', parts, w),
          ],
        ),
        (
          'The grey boxes with a kit, from behind',
          [
            for (final b in carBodies.skip(1))
              (
                b.label,
                car(b.id.hashCode.isEven ? greyKit : greyKit2, body: b.id),
                'greyRear',
                '',
              ),
          ],
        ),
      ],
    ),
  ];

  final renderer = Renderer();
  for (final (file, heading, sections) in sheets) {
    if (only.isNotEmpty && !file.endsWith(only)) continue;
    final rowH = label + ch;
    var h = 64.0;
    for (final (_, cells) in sections) {
      h += title + rowH * ((cells.length + cols - 1) ~/ cols);
    }
    const w = cw * cols;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(_bg),
    );
    _text(canvas, heading, 12, 10, size: 19);
    _text(
      canvas,
      'PS1 look, on the Hot Hatch (stock: $stockTris triangles). Every part is '
      'built from the body\'s mounts alone. Under each name: the whole '
      'car\'s triangles (and the change from stock).',
      12,
      38,
      size: 13,
    );
    var y = 64.0;
    for (final (name, cells) in sections) {
      _text(canvas, name, 12, y + 8, size: 15);
      y += title;
      for (final (i, (what, d, view, note)) in cells.indexed) {
        final x = (i % cols) * cw, top = y + (i ~/ cols) * rowH;
        final c = await buildCar(d);
        final m = c.model;
        final b = m.body;
        final lift = m.lift;
        final tris = m.triangleCount;
        final own = buildCarModel(car(const {}, body: d.body)).triangleCount;
        _text(canvas, what, x + 8, top + 3, size: 12);
        _text(
          canvas,
          '$tris tris (${tris - own >= 0 ? '+' : ''}${tris - own})'
          '${note.isEmpty ? '' : '. $note'}',
          x + 8,
          top + 20,
          size: 10,
          color: 0xFFDADADF,
          width: cw - 16,
        );
        final nx = b.length / 2, hw = b.width / 2;
        final (yaw, pitch, span, target, personAt) = switch (view) {
          'nose' => (
            math.pi / 2 - 0.6,
            -0.14,
            1.55,
            Vector3(nx - 0.12, 0.4 + lift, 0.1),
            null,
          ),
          'face' => (
            math.pi / 2 - 0.35,
            -0.16,
            1.0,
            Vector3(nx, 0.5 + lift, 0.05),
            null,
          ),
          'lamp' => (
            math.pi / 2 - 0.5,
            -0.12,
            0.62,
            Vector3(nx, 0.54 + lift, 0.36),
            null,
          ),
          'hook' => (
            math.pi / 2 - 0.75,
            -0.1,
            0.8,
            Vector3(nx, 0.24 + lift, 0.3),
            null,
          ),
          'tail' => (
            -math.pi / 2 + 0.6,
            -0.14,
            1.55,
            Vector3(-nx + 0.12, 0.42 + lift, 0.1),
            null,
          ),
          'tailL' => (
            -math.pi / 2 - 0.6,
            -0.14,
            1.7,
            Vector3(-nx + 0.12, 0.5 + lift, -0.1),
            null,
          ),
          'tlamp' => (
            -math.pi / 2 + 0.5,
            -0.1,
            0.62,
            Vector3(-nx, 0.7 + lift, 0.42),
            null,
          ),
          'pipe' => (
            -math.pi / 2 - 0.65,
            -0.08,
            d.parts['exhaust'] == 'highExit' ? 1.9 : 1.0,
            d.parts['exhaust'] == 'highExit'
                ? Vector3(-nx + 0.2, 0.7 + lift, -0.3)
                : d.parts['exhaust'] == 'sideExit'
                ? Vector3(-nx + 0.75, 0.25 + lift, -hw)
                : Vector3(-nx + 0.1, 0.25 + lift, -0.3),
            null,
          ),
          'grey' => (
            math.pi / 2 - 0.6,
            -0.16,
            2.3,
            Vector3(nx - 0.45, 0.6 + lift, 0),
            null,
          ),
          'greyRear' => (
            -math.pi / 2 - 0.6,
            -0.16,
            2.3,
            Vector3(-nx + 0.45, 0.6 + lift, 0),
            null,
          ),
          'fullRear' => (
            -math.pi / 2 - 0.75,
            -0.22,
            3.4,
            Vector3(-0.2, 0.75, 0.2),
            Vector3(-(b.length / 2 + 0.1), 0, b.width / 2 + 0.7),
          ),
          _ => (
            math.pi / 4,
            -0.22,
            3.4,
            Vector3(0.2, 0.75, -0.2),
            Vector3(b.length / 2 + 0.1, 0, -(b.width / 2 + 0.7)),
          ),
        };
        final scene =
            Scene(
                sky: _bg,
                fogNear: 150,
                fogFar: 200,
                ambient: 0xFF9098A0,
                sunDirection: Vector3(-0.5, -1, -0.45),
              )
              ..root.add(floor)
              ..root.add(c.root);
        if (personAt != null) {
          person.root
            ..position = personAt
            ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), yaw);
          scene.root.add(person.root);
        }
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
    File('$out/$file.png').writeAsBytesSync(png!.buffer.asUint8List());
  }
  person.dispose();
}

/// A cell of the aero sheets: its name, the car, the view, a note, and
/// whether its doors, bonnet and hatch stand open.
typedef AeroCell = (String, CarDesign, String, String, bool);

/// The sides and aero sheets (step 6): aero_parts.png and
/// aero_builds.png.
Future<void> _aeroSheets(String out) async {
  const only = String.fromEnvironment('ONLY');
  const cols = 6, cw = 360.0, ch = 270.0, label = 40.0, title = 34.0;
  const ps1 = RenderOptions(fog: false);
  final person = await buildFacet(keiDesign.toSpec(), look: FacetLook.ps1);
  final floor = Node(
    name: 'floor',
    mesh: planeMesh(200, 200, split: 20),
    material: Surface(color: _floor, lit: false, fogged: false),
    layer: -2,
  );
  const base = {
    'twoTone': 'mono',
    'paintFinish': 'solid',
    'trimStyle': 'plastic',
  };
  const teal = {'paint': 0xFF2BA8A4, 'accent': 0xFFF2D640};
  CarDesign asked(
    Map<String, String> parts, {
    Map<String, int> colors = teal,
    CarColorway? way,
    String body = 'hotHatch',
  }) {
    var d = CarDesign(parts: {'body': body, ...base});
    if (way != null) d = way.applyTo(d);
    return d.copyWith(
      parts: {...d.parts, ...parts},
      colors: {...d.colors, if (way == null) ...colors},
    );
  }

  CarDesign car(
    Map<String, String> parts, {
    Map<String, int> colors = teal,
    CarColorway? way,
    String body = 'hotHatch',
  }) => CarKit.repair(asked(parts, colors: colors, way: way, body: body));

  final stockTris = buildCarModel(car(const {})).triangleCount;
  List<AeroCell> slotRow(
    String slot,
    String view, [
    Map<String, String> more = const {},
  ]) => [
    for (final o in CarKit.slot(slot)!.options)
      (o.label, car({...more, slot: o.id}), view, o.note, false),
  ];
  final ways = CarKit.hatchColorways;
  CarColorway way(String name) => ways.firstWhere((w) => w.label == name);

  // The widest wheel each overfender takes (and what stock arches say
  // to it).
  const wide = {
    'tyreWidth': '195',
    'wheelSize': '14',
    'offset': 'out35',
    'rim': 'deepDish',
  };
  String fitNote(Map<String, String> parts) {
    final d = asked(parts);
    final p = CarKit.wheelFit(d);
    final w = CarKit.wheelsOf(d);
    final what =
        '${(w.width * 1000).round()} mm tyres, '
        '${(w.offset * 1000).round()} mm out';
    return p.isEmpty ? '$what: fits' : '$what: ${p.first.message}';
  }

  final builds = <(String, Map<String, String>, CarColorway)>[
    (
      'Time attack',
      {
        'bumperF': 'aero',
        'grille': 'intercooler',
        'engine': 'turboThree',
        'intercooler': 'front',
        'towHook': 'strap',
        'bumperR': 'diffuser',
        'exhaust': 'oval',
        'skirts': 'aero',
        'overfenders': 'riveted',
        'mirrors': 'aero',
        'bonnet': 'ventedRace',
        'wing': 'gtHigh',
        'aeroFinish': 'carbon',
        'ride': 'lowered',
        'rim': 'spoke5',
        'wheelSize': '14',
        'tyreWidth': '195',
        'offset': 'out35',
        'tyre': 'slick',
        'brakes': 'big',
      },
      way('Arcade Night'),
    ),
    (
      'Kei rally',
      {
        'bumperF': 'rally',
        'grille': 'mesh',
        'fogLamps': 'roundYellow',
        'towHook': 'strap',
        'headlights': 'roundTwin',
        'exhaust': 'singleRound',
        'skirts': 'stepBar',
        'bonnet': 'pins',
        'wing': 'roofLip',
        'roofRack': 'podRack',
        'rim': 'rally8',
      },
      way('Tricolour'),
    ),
    (
      'Off-road',
      {
        'bumperF': 'bullBar',
        'grille': 'mesh',
        'towHook': 'steel',
        'bumperR': 'towHitch',
        'exhaust': 'highExit',
        'skirts': 'rockSliders',
        'overfenders': 'offroad',
        'roofRack': 'basket',
        'snorkel': 'snorkel',
        'ride': 'lifted',
        'tyre': 'offroad',
        'tyreWidth': '185',
        'offset': 'out20',
      },
      way('Olive Tangerine'),
    ),
    (
      'Classic',
      {
        'bumperF': 'steelBar',
        'grille': 'chromeRetro',
        'headlights': 'roundSingle',
        'taillights': 'round',
        'exhaust': 'singleRound',
        'mirrors': 'fender',
        'wing': 'ducktail',
        'louvres': 'slats',
        'aeroFinish': 'black',
        'skirts': 'plain',
        'trimStyle': 'chrome',
        'rim': 'mesh',
      },
      way('Seafoam Coral'),
    ),
    (
      'Street',
      {
        'bumperF': 'lip',
        'grille': 'slats',
        'headlights': 'slant',
        'taillights': 'smoked',
        'bumperR': 'diffuser',
        'exhaust': 'twin',
        'skirts': 'plain',
        'overfenders': 'bubble',
        'mirrors': 'aero',
        'visors': 'smoke',
        'bonnet': 'scoop',
        'wing': 'roofLip',
        'ride': 'lowered',
        'rim': 'deepDish',
        'wheelSize': '14',
        'tyreWidth': '185',
        'offset': 'out20',
      },
      way('Midnight Cherry'),
    ),
    (
      'Drift',
      {
        'bumperF': 'aero',
        'grille': 'delete',
        'lightCovers': 'yellow',
        'exhaust': 'singleRound',
        'skirts': 'aero',
        'overfenders': 'riveted',
        'mirrors': 'aero',
        'bonnet': 'twinVents',
        'wing': 'swanNeck',
        'louvres': 'slats',
        'roofRack': 'lightBar',
        'aeroFinish': 'black',
        'ride': 'slammed',
        'camber': 'stance',
        'rim': 'split5',
        'wheelSize': '14',
        'tyreWidth': '185',
        'offset': 'out35',
        'tyre': 'stretched',
      },
      way('Grape Soda'),
    ),
  ];
  const greyAero = {
    'skirts': 'aero',
    'overfenders': 'riveted',
    'mirrors': 'aero',
    'visors': 'smoke',
    'bonnet': 'scoop',
    'wing': 'gtLow',
    'louvres': 'slats',
    'roofRack': 'podRack',
    'aeroFinish': 'black',
  };
  const greyAero2 = {
    'skirts': 'rockSliders',
    'overfenders': 'offroad',
    'mirrors': 'fender',
    'visors': 'smoke',
    'bonnet': 'twinVents',
    'wing': 'ducktail',
    'roofRack': 'basket',
    'snorkel': 'snorkel',
    'aeroFinish': 'carbon',
  };
  String swaps(String body, Map<String, String> parts) {
    final b = carBody(body)!;
    final no = [
      for (final e in parts.entries)
        if (CarKit.slot(e.key)!.option(e.value) case final o?)
          if (CarKit.fitProblem(o, b) case final why?) '${o.label}: $why',
    ];
    return no.isEmpty ? 'everything fits' : 'no ${no.join('; no ')}';
  }

  final sheets = <(String, String, List<(String, List<AeroCell>)>)>[
    (
      'aero_parts',
      'Car Creator, step 6: sides and aero, every option',
      [
        ('Side skirts', slotRow('skirts', 'sill')),
        (
          'Overfenders (they widen the arches: the wheel fit lets wider '
              'wheels and more offset)',
          [
            ...slotRow('overfenders', 'arch'),
            for (final o in Overfenders.values)
              (
                '${o.label}: 195 mm tyres, 35 mm out, as asked',
                asked({...wide, 'overfenders': o.name}),
                'archWide',
                fitNote({...wide, 'overfenders': o.name}),
                false,
              ),
            (
              'Riveted, carbon',
              car({'overfenders': 'riveted', 'aeroFinish': 'carbon'}),
              'arch',
              '',
              false,
            ),
            (
              'Riveted, rear arch',
              car({'overfenders': 'riveted', ...wide}),
              'archRear',
              '',
              false,
            ),
          ],
        ),
        (
          'Mirrors (the glass turned to the driver: right-hand drive, '
              'then left-hand drive)',
          [
            ...slotRow('mirrors', 'mirror'),
            for (final o in Mirrors.values)
              (
                '${o.label}, left-hand drive',
                car({'mirrors': o.name, 'drive': 'lhd'}),
                'mirrorTop',
                '',
                false,
              ),
          ],
        ),
        ('Window visors', slotRow('visors', 'visor')),
        (
          'Bonnet',
          [
            ...slotRow('bonnet', 'bonnet'),
            (
              'Vented race, carbon',
              car({'bonnet': 'ventedRace', 'aeroFinish': 'carbon'}),
              'bonnet',
              '',
              false,
            ),
          ],
        ),
        ('Wing', slotRow('wing', 'wing')),
        (
          'Wing, other finishes',
          [
            for (final (w, f) in [
              ('gtHigh', 'carbon'),
              ('swanNeck', 'carbon'),
              ('ducktail', 'black'),
              ('gtLow', 'black'),
            ])
              (
                '${Wing.values.byName(w).label}, $f',
                car({'wing': w, 'aeroFinish': f}),
                'wing',
                '',
                false,
              ),
          ],
        ),
        (
          'Rear window louvres',
          [
            ...slotRow('louvres', 'louvre'),
            (
              'Slats, black',
              car({'louvres': 'slats', 'aeroFinish': 'black'}),
              'louvre',
              '',
              false,
            ),
          ],
        ),
        ('Roof (lamps unlit)', slotRow('roofRack', 'roof')),
        ('Snorkel', slotRow('snorkel', 'snorkel')),
      ],
    ),
    (
      'aero_builds',
      'Car Creator, step 6: finished builds, open panels, grey boxes',
      [
        (
          'Builds beside a person',
          [
            for (final (name, parts, w) in builds)
              (name, car(parts, way: w), 'full', '', false),
          ],
        ),
        (
          'The same, from behind',
          [
            for (final (name, parts, w) in builds)
              (name, car(parts, way: w), 'fullRear', '', false),
          ],
        ),
        (
          'The same, from the side',
          [
            for (final (name, parts, w) in builds)
              (name, car(parts, way: w), 'side', '', false),
          ],
        ),
        (
          'Doors, bonnet and hatch open: what stands on a panel moves '
              'with it',
          [
            for (final (name, parts, w) in builds)
              (name, car(parts, way: w), 'open', '', true),
          ],
        ),
        (
          'Open, from behind',
          [
            for (final (name, parts, w) in builds)
              (name, car(parts, way: w), 'openRear', '', true),
          ],
        ),
        (
          'The grey boxes with aero parts (rough: parts stand on the '
              'box\'s faces; what a body has no room for is swapped by '
              'repair, and says why)',
          [
            for (final b in carBodies.skip(1))
              (
                b.label,
                car(b.id.hashCode.isEven ? greyAero : greyAero2, body: b.id),
                'grey',
                swaps(b.id, b.id.hashCode.isEven ? greyAero : greyAero2),
                false,
              ),
          ],
        ),
        (
          'The grey boxes, from behind',
          [
            for (final b in carBodies.skip(1))
              (
                b.label,
                car(b.id.hashCode.isEven ? greyAero : greyAero2, body: b.id),
                'greyRear',
                '',
                false,
              ),
          ],
        ),
      ],
    ),
  ];

  final renderer = Renderer();
  for (final (file, heading, sections) in sheets) {
    if (only.isNotEmpty && !file.endsWith(only)) continue;
    final rowH = label + ch;
    var h = 64.0;
    for (final (_, cells) in sections) {
      h += title + rowH * ((cells.length + cols - 1) ~/ cols);
    }
    const w = cw * cols;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(_bg),
    );
    _text(canvas, heading, 12, 10, size: 19);
    _text(
      canvas,
      'PS1 look, on the Hot Hatch (stock: $stockTris triangles). Every part is '
      'built from the body\'s mounts alone. Under each name: the whole '
      'car\'s triangles (and the change from stock).',
      12,
      38,
      size: 13,
    );
    var y = 64.0;
    for (final (name, cells) in sections) {
      _text(canvas, name, 12, y + 8, size: 15);
      y += title;
      for (final (i, (what, d, view, note, open)) in cells.indexed) {
        final x = (i % cols) * cw, top = y + (i ~/ cols) * rowH;
        final c = await instantiateCar(
          view == 'archWide' ? buildCarModelAsAsked(d) : buildCarModel(d),
        );
        if (open) c.pose = CarPose.allOpen;
        final m = c.model;
        final b = m.body;
        final lift = m.lift;
        final tris = m.triangleCount;
        final own = buildCarModel(car(const {}, body: d.body)).triangleCount;
        _text(canvas, what, x + 8, top + 3, size: 12);
        _text(
          canvas,
          '$tris tris (${tris - own >= 0 ? '+' : ''}${tris - own})'
          '${note.isEmpty ? '' : '. $note'}',
          x + 8,
          top + 20,
          size: 10,
          color: 0xFFDADADF,
          width: cw - 16,
        );
        final nx = b.length / 2, hw = b.width / 2;
        final (yaw, pitch, span, target, personAt) = switch (view) {
          'sill' => (0.5, -0.1, 2.0, Vector3(-0.1, 0.25 + lift, hw), null),
          'arch' => (0.45, -0.1, 1.15, Vector3(nx - 0.55, 0.36, hw), null),
          'archWide' => (0.8, -0.12, 1.15, Vector3(nx - 0.5, 0.36, hw), null),
          'archRear' => (-0.6, -0.1, 1.25, Vector3(-nx + 0.45, 0.36, hw), null),
          'mirror' => (
            0.75,
            -0.2,
            1.25,
            Vector3(nx - 0.75, 0.85 + lift, hw - 0.05),
            null,
          ),
          'mirrorTop' => (
            math.pi / 2,
            -0.55,
            2.0,
            Vector3(nx - 0.75, 0.85 + lift, 0),
            null,
          ),
          'visor' => (
            0.45,
            -0.12,
            1.15,
            Vector3(nx - 1.45, 1.05 + lift, hw - 0.1),
            null,
          ),
          'bonnet' => (
            math.pi / 2 - 0.55,
            -0.5,
            1.6,
            Vector3(nx - 0.4, 0.72 + lift, 0),
            null,
          ),
          'wing' => (
            -math.pi / 2 + 0.7,
            -0.2,
            1.7,
            Vector3(-nx + 0.3, 1.25 + lift, 0),
            null,
          ),
          'louvre' => (
            -math.pi / 2 + 0.5,
            -0.25,
            1.5,
            Vector3(-nx + 0.15, 1.05 + lift, 0),
            null,
          ),
          'roof' => (
            math.pi / 2 - 0.7,
            -0.3,
            2.3,
            Vector3(0, 1.3 + lift, 0),
            null,
          ),
          'snorkel' => (
            math.pi - 0.9,
            -0.2,
            1.6,
            Vector3(nx - 0.9, 1.0 + lift, -hw),
            null,
          ),
          'side' => (0.0, -0.04, 3.9, Vector3(0, 0.75, 0), null),
          'open' => (math.pi / 4, -0.24, 4.3, Vector3(0.1, 0.95, 0), null),
          'openRear' => (
            -math.pi / 2 - 0.75,
            -0.24,
            4.3,
            Vector3(-0.1, 0.95, 0),
            null,
          ),
          'grey' => (math.pi / 4, -0.24, 4.0, Vector3(0, 0.8, 0), null),
          'greyRear' => (
            -math.pi / 2 - 0.75,
            -0.24,
            4.0,
            Vector3(0, 0.8, 0),
            null,
          ),
          'fullRear' => (
            -math.pi / 2 - 0.75,
            -0.22,
            3.6,
            Vector3(-0.2, 0.8, 0.2),
            Vector3(-(b.length / 2 + 0.1), 0, b.width / 2 + 0.7),
          ),
          _ => (
            math.pi / 4,
            -0.22,
            3.6,
            Vector3(0.2, 0.8, -0.2),
            Vector3(b.length / 2 + 0.1, 0, -(b.width / 2 + 0.7)),
          ),
        };
        final scene =
            Scene(
                sky: _bg,
                fogNear: 150,
                fogFar: 200,
                ambient: 0xFF9098A0,
                sunDirection: Vector3(-0.5, -1, -0.45),
              )
              ..root.add(floor)
              ..root.add(c.root);
        if (personAt != null) {
          person.root
            ..position = personAt
            ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), yaw);
          scene.root.add(person.root);
        }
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
    File('$out/$file.png').writeAsBytesSync(png!.buffer.asUint8List());
  }
  person.dispose();
}
