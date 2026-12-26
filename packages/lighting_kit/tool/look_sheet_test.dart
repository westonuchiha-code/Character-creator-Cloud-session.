// Review sheets for the lighting set, drawn with engine3d's renderer
// (the PS1 look, the default; LOOK=clean for the clean one):
//
//   looks_room.png       every look and shot set-up on a room
//   looks_area.png       ... on an outdoor area (at the look's time of day)
//   looks_character.png  ... on a character
//   looks_car.png        ... on a car
//   motion.png           the looks whose lights change, at six moments
//   fixtures.png         every light fixture at six moments
//   before_after.png     the same room, area, character and car with no
//                        look (as every creator draws them) and under
//                        Clear day
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/look_sheet_test.dart --dart-define=OUT=/some/dir
//   (SHEET=room,car... draws only those; ONLY=<look id> one look)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighting_kit/lighting_kit.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _sheets = String.fromEnvironment('SHEET');
const _only = String.fromEnvironment('ONLY');
const _clean = String.fromEnvironment('LOOK') == 'clean';
const _bg = 0xFF1C1E26;
const _cw = 400.0, _ch = 300.0, _label = 34.0;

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
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    'C:/Windows/Fonts/arial.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

Camera _aim(
  Vector3 target,
  double turn,
  double pitch,
  double dist,
  double fov,
) {
  // (A camera standing at [turn] round the target, as the looks count
  // turns: 180 is before it, on +z.)
  final from = fromDirection(turn, 0);
  final c = Camera(
    yaw: math.atan2(-from.x, -from.z) + math.pi,
    pitch: pitch,
    fov: fov,
    near: 0.05,
  );
  // (Whatever way the camera's yaw counts: stand off along its own
  // forward.)
  c.position = target - c.forward * dist;
  return c;
}

/// Something to light: its scene, the camera, what the look's lights
/// stand round, the place's own lamps, and its shadow's size.
class _Stage {
  _Stage(this.scene, this.camera, this.subject, {this.lamps = const []});
  final Scene scene;
  final Camera camera;
  final LightSubject subject;
  final List<PointLight> lamps;

  /// The thing a shadow goes under, and its size (width, height, depth,
  /// box).
  Node? thing;
  (double, double, double, bool)? size;

  /// The height of the ground the spotlights' pools lie on.
  double groundY = 0;
  double get cameraTurn => turnOf(camera.position, subject.center);
}

final _renderer = GpuRenderer();
late final ui.Image _blots;

Node _ground(int colour) => Node(
  name: 'floor',
  mesh: planeMesh(40, 40, split: 80),
  material: Surface(color: colour),
  layer: -1,
);

Future<_Stage> _characterStage() async {
  final who = await buildFacet(junoDesign.toSpec(), lit: true);
  final scene = Scene(
    sky: 0xFF8CC8F0,
    ambient: 0xFF6A6C74,
    sunDirection: Vector3(-0.3, -1, -0.5),
    sunColor: 0xFFE8E2D6,
    fogNear: 30,
    fogFar: 90,
  );
  scene.root
    ..add(_ground(0xFF8A8C84))
    ..add(who.root);
  final h = who.model.spec.height;
  final subject = LightSubject.standing(
    Vector3.zero(),
    width: 0.6,
    height: h,
    depth: 0.4,
  );
  final cam = _aim(Vector3(0, h * 0.56, 0), 158, -0.08, 3.3, 34);
  return _Stage(scene, cam, subject)
    ..thing = who.root
    ..size = (0.6, h, 0.4, false);
}

Future<_Stage> _carStage() async {
  final way = CarKit.hatchColorways.first;
  final design = CarKit.repair(
    way.applyTo(const CarDesign(parts: {'body': 'hotHatch'})),
  );
  final car = await instantiateCar(buildCarModel(design), lit: true);
  final b = car.model.body;
  final scene = Scene(
    sky: 0xFF8CC8F0,
    ambient: 0xFF6A6C74,
    sunDirection: Vector3(-0.3, -1, -0.5),
    sunColor: 0xFFE8E2D6,
    fogNear: 30,
    fogFar: 90,
  );
  // (The cars' own space runs nose to +x: turned to face +z, as every
  // export does.)
  final holder = Node(name: 'car')
    ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), -math.pi / 2)
    ..add(car.root);
  scene.root
    ..add(_ground(0xFF55585C))
    ..add(holder);
  final subject = LightSubject.standing(
    Vector3.zero(),
    width: b.width,
    height: b.height,
    depth: b.length,
  );
  final cam = _aim(Vector3(0, b.height * 0.45, 0), 140, -0.2, 6.0, 34);
  // (The shadow under the holder, in the export's frame: width across,
  // depth nose to tail.)
  return _Stage(scene, cam, subject)
    ..thing = holder
    ..size = (b.width, b.height, b.length, true);
}

Future<_Stage> _roomStage() async {
  final d = garageHangoutShowcase;
  final view = await instantiateRoom(buildRoomModel(d));
  final target = Vector3(0, 0.9, 0);
  final cam = _aim(target, 150, -0.42, math.max(d.widthM, d.depthM) * 1.55, 40);
  view.cutaway(cam.forward);
  final (near, far) = roomFogRange(d);
  final scene = Scene(
    sky: 0xFF2A3550,
    ambient: roomAmbient,
    sunDirection: roomSunDirection,
    sunColor: roomSunColour,
    fogNear: near,
    fogFar: far,
  )..root.add(view.root);
  view.light(scene);
  return _Stage(scene, cam, LightSubject(target, 1.1), lamps: [...view.lights]);
}

final _areaStages = <String, _Stage>{};

/// The outdoor area at the time of day [time] (built once a time).
Future<_Stage> _areaStage(String time) async {
  if (_areaStages[time] case final s?) return s;
  final t = DayTime.values.byName(time);
  final d = withTimeOfDay(townEdgeSample, t);
  final view = await instantiateRoom(buildRoomModel(d));
  final (x, z, turn) = _areaView;
  final (cx, cz) = d.cellCentre(x, z);
  final target = Vector3(cx, 1.2, cz);
  final cam = _aim(target, turn, -0.13, 13, 55);
  final (near, far) = roomFogRange(d);
  final scene = Scene(fogNear: near, fogFar: far)..root.add(view.root);
  roomSkyOn(scene, d);
  scene.sunDirection = roomSunDirection.clone();
  view.light(scene);
  return _areaStages[time] = _Stage(
    scene,
    cam,
    LightSubject(target, 1.6),
    lamps: [...view.lights],
  );
}

/// Where the area's camera looks (cell x, z) and the turn it stands at.
const _areaView = (
  int.fromEnvironment('AX', defaultValue: 60),
  int.fromEnvironment('AZ', defaultValue: 60),
  String.fromEnvironment('AT') == '' ? 200.0 : 0.0 + int.fromEnvironment('AT'),
);

/// [stage] under [look] (null: as it is) at [t] seconds, as a picture.
Future<ui.Image> _shot(
  _Stage stage,
  LightingLook? look, {
  double t = 0.05,
  LightFixture? fixture,
  int w = 0,
  int h = 0,
}) async {
  LightRig? rig;
  Node? shadow;
  if (look != null) {
    rig = applyLook(
      stage.scene,
      look,
      subject: stage.subject,
      cameraTurn: stage.cameraTurn,
      time: t,
    );
    rig.adoptLamps(stage.lamps);
    rig.addPools(stage.scene.root, groundY: stage.groundY);
    rig.update(t);
    final size = stage.size;
    if (size != null) {
      final place = shadowPlace(
        look,
        width: size.$1,
        height: size.$2,
        depth: size.$3,
        box: size.$4,
        frameTurn: look.frame == LookFrame.camera ? stage.cameraTurn - 180 : 0,
      );
      if (place != null) {
        shadow = shadowNode(_blots, place);
        stage.scene.root.add(shadow);
      }
    }
  }
  if (fixture != null) {
    rig = placeFixture(
      stage.scene,
      fixture,
      // (Before the character, facing it; the ones that hang, overhead.)
      at:
          stage.subject.center +
          Vector3(
            0,
            fixture.lights.any((l) => l.aim.$2 < -0.5)
                ? stage.subject.radius * 2.2
                : -stage.subject.radius * 0.4,
            fixture.lights.any((l) => l.aim.$2 < -0.5)
                ? stage.subject.radius * 0.5
                : stage.subject.radius * 1.9,
          ),
      turn: 180,
      time: t,
      into: rig,
    );
    rig.addPools(stage.scene.root, groundY: stage.groundY);
  }
  final o = _clean ? RenderOptions.clean : const RenderOptions();
  final raw = await _renderer.renderImage(
    stage.scene,
    stage.camera,
    o,
    width: w == 0 ? _cw.round() - 2 : w,
    height: h == 0 ? (_ch - _label).round() - 2 : h,
  );
  rig?.remove();
  if (shadow != null) stage.scene.root.children.remove(shadow);
  final grade = look?.grade;
  if (grade == null) return raw;
  // (The look's grade on the finished picture.)
  final rec = ui.PictureRecorder();
  final rect = ui.Rect.fromLTWH(
    0,
    0,
    raw.width.toDouble(),
    raw.height.toDouble(),
  );
  paintGraded(ui.Canvas(rec), raw, rect, grade);
  final pic = rec.endRecording();
  final out = await pic.toImage(raw.width, raw.height);
  pic.dispose();
  raw.dispose();
  return out;
}

Future<void> _save(ui.Picture pic, int w, int h, String name) async {
  final img = await pic.toImage(w, h);
  final png = (await img.toByteData(format: ui.ImageByteFormat.png))!;
  File('$_out/$name').writeAsBytesSync(png.buffer.asUint8List());
  img.dispose();
  pic.dispose();
  // ignore: avoid_print
  print('wrote $_out/$name');
}

bool _wanted(String sheet) =>
    _sheets.isEmpty || _sheets.split(',').contains(sheet);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final all = [
    for (final l in [...lightingLooks, ...lightingShots])
      if (_only.isEmpty || _only.split(',').contains(l.id)) l,
  ];
  setUpAll(() async {
    await GpuRenderer.prepare();
    await _fonts();
    Directory(_out).createSync(recursive: true);
    _blots = await shadowImage();
  });

  /// A sheet of every look on one kind of thing.
  Future<void> looksSheet(
    String name,
    String title,
    Future<_Stage> Function(LightingLook) stage,
  ) async {
    const cols = 6;
    final rows = (all.length + cols - 1) ~/ cols;
    const head = 58.0;
    final w = _cw * cols, h = head + _ch * rows;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(_bg),
    );
    _text(canvas, title, 12, 8, size: 20);
    _text(
      canvas,
      'The same $name under every look, then every shot set-up (set out '
      'round the camera). ${_clean ? 'Clean look' : 'PS1 look'}. Lights '
      'that change are shown at one moment (motion.png has them moving).',
      12,
      34,
      size: 12,
      color: 0xFFB8BAC4,
      width: w - 24,
    );
    for (final (i, look) in all.indexed) {
      final x = (i % cols) * _cw, y = head + (i ~/ cols) * _ch;
      final img = await _shot(await stage(look), look);
      canvas.drawImage(img, ui.Offset(x + 1, y + _label), ui.Paint());
      _text(
        canvas,
        '${look.label}${look.group == 'shot' ? '  (shot)' : ''}',
        x + 6,
        y + 2,
        size: 13,
      );
      _text(canvas, look.id, x + 6, y + 18, size: 10, color: 0xFF9A9CA8);
    }
    await _save(rec.endRecording(), w.round(), h.round(), 'looks_$name.png');
  }

  test('looks on a character', () async {
    if (!_wanted('character')) return;
    final stage = await _characterStage();
    await looksSheet(
      'character',
      'Lighting set: a character',
      (_) async => stage,
    );
  }, timeout: Timeout.none);

  test('looks on a car', () async {
    if (!_wanted('car')) return;
    final stage = await _carStage();
    await looksSheet('car', 'Lighting set: a car', (_) async => stage);
  }, timeout: Timeout.none);

  test('looks on a room', () async {
    if (!_wanted('room')) return;
    final stage = await _roomStage();
    await looksSheet('room', 'Lighting set: a room', (_) async => stage);
  }, timeout: Timeout.none);

  test('looks on an outdoor area', () async {
    if (!_wanted('area')) return;
    await looksSheet(
      'area',
      'Lighting set: an outdoor area (each look on its time of day\'s '
          'file: dawn, day, dusk or night)',
      (look) => _areaStage(look.time),
    );
  }, timeout: Timeout.none);

  /// Rows of six moments.
  Future<void> strips(
    String file,
    String title,
    String note,
    List<(String, String, Future<ui.Image> Function(double t))> rows,
    List<double> times,
  ) async {
    const head = 58.0, side = 190.0;
    final w = side + _cw * times.length,
        h = head + (_ch - _label) * rows.length;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(_bg),
    );
    _text(canvas, title, 12, 8, size: 20);
    _text(canvas, note, 12, 34, size: 12, color: 0xFFB8BAC4, width: w - 24);
    for (final (r, (name, about, shot)) in rows.indexed) {
      final y = head + r * (_ch - _label);
      _text(canvas, name, 8, y + 6, size: 14, width: side - 14);
      _text(
        canvas,
        about,
        8,
        y + 44,
        size: 10.5,
        color: 0xFFB8BAC4,
        width: side - 14,
      );
      for (final (i, t) in times.indexed) {
        final img = await shot(t);
        canvas.drawImage(img, ui.Offset(side + i * _cw + 1, y), ui.Paint());
        _text(
          canvas,
          '${t.toStringAsFixed(2)} s',
          side + i * _cw + 6,
          y + 4,
          size: 10,
          color: 0xFFE0E0E8,
        );
      }
    }
    await _save(rec.endRecording(), w.round(), h.round(), file);
  }

  test('looks whose lights change', () async {
    if (!_wanted('motion')) return;
    final stage = await _characterStage();
    bool moves(LightingLook l) =>
        l.sun.anim != null ||
        l.more.any((m) => m.anim != null) ||
        l.lights.any((m) => m.anim != null || m.spin != 0);
    await strips(
      'motion.png',
      'Lighting set: the looks whose lights change, at six moments',
      'Fire flickers, a television jumps, police lights take turns, club '
          'spots change colour, lightning flashes, a beacon sweeps round. '
          'The same sums every run (EXPORTS.md gives them).',
      [
        for (final l in all.where(moves))
          (l.label, l.about, (t) => _shot(stage, l, t: t)),
      ],
      const [0.0, 0.07, 0.19, 0.33, 0.52, 0.81],
    );
  }, timeout: Timeout.none);

  test('fixtures', () async {
    if (!_wanted('fixtures')) return;
    final stage = await _characterStage();
    // (A dark night to see them by.)
    const dark = LightingLook(
      id: 'dark',
      label: 'dark',
      about: '',
      sky: LookSky(top: 0xFF080A14, horizon: 0xFF10131F),
      fog: LookFog(0xFF0C0E18),
      ambient: 0xFF1A1C28,
      sun: FarLight(turn: 300, height: 50, colour: 0xFF20263C),
      shadow: LookShadow(strength: 0.3, soft: 0.8, stretch: 0),
    );
    await strips(
      'fixtures.png',
      'Lighting set: the light fixtures, at six moments',
      'Each stands by the character on a dark night (the ones that hang, '
          'overhead). Only the light: the fire, the set or the bar itself '
          'is the place\'s or the car\'s own model.',
      [
        for (final f in lightFixtures)
          (f.label, f.about, (t) => _shot(stage, dark, t: t, fixture: f)),
      ],
      const [0.0, 0.07, 0.19, 0.33, 0.52, 0.81],
    );
  }, timeout: Timeout.none);

  test('before and after: nothing changes without a look', () async {
    if (!_wanted('before')) return;
    final stages = [
      ('room', await _roomStage()),
      ('outdoor area', await _areaStage('day')),
      ('character', await _characterStage()),
      ('car', await _carStage()),
    ];
    const head = 58.0;
    final w = _cw * 4, h = head + _ch * 2;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(_bg),
    );
    _text(canvas, 'Lighting set: before and after', 12, 8, size: 20);
    _text(
      canvas,
      'Top: no look, as the creators have always drawn them. Bottom: the '
      'same after a look was put on and taken off again (pixel for pixel '
      'the same: the test checks it).',
      12,
      34,
      size: 12,
      color: 0xFFB8BAC4,
      width: w - 24,
    );
    for (final (i, (name, stage)) in stages.indexed) {
      final before = await _shot(stage, null);
      // (A look on and off again.)
      (await _shot(stage, neonNight)).dispose();
      final after = await _shot(stage, null);
      final a = (await before.toByteData())!.buffer.asUint8List();
      final b = (await after.toByteData())!.buffer.asUint8List();
      expect(b, a, reason: '$name: as it was');
      for (final (r, img) in [before, after].indexed) {
        final x = i * _cw, y = head + r * _ch;
        canvas.drawImage(img, ui.Offset(x + 1, y + _label), ui.Paint());
        _text(
          canvas,
          '$name: ${r == 0 ? 'no look' : 'after a look came off'}',
          x + 6,
          y + 8,
          size: 13,
        );
      }
    }
    await _save(rec.endRecording(), w.round(), h.round(), 'before_after.png');
  }, timeout: Timeout.none);
}
