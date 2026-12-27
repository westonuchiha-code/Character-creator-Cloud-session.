// Review sheets of vfx_kit's wreck and racing effects (racing.dart) on
// the cars. Each car is its exported .glb read back by engine3d; each
// effect is a rig (racing_rig.dart) rebuilt from its data as a game
// would: every card a billboard with its pivot on a point of the car,
// hidden where the car's body is nearer; its light added to the body's
// vertex colours; what it leaves along the car's path (its `trails`)
// dropped behind the car as if it had driven there.
//
// Seats: every effect stands where the car's file says, its
// `extras.racing.seats` (the panel, the exhaust tips, the road under the
// engine, each tyre's patch, the dragging edges, the wreck's middle) and
// its `extras.racing.breakOff` pieces' impact seats; the windows are its
// `extras.fire.seats`. MODE=seats lays them on all nine bodies, and
// MODE=breakoff throws the pieces a wreck tears off.
//
//   MODE=smoke   damage smoke: steam, oil smoke, black smoke
//   MODE=drift   tyre smoke, burnouts, scrape sparks
//   MODE=boost   boost and nitro flames, backfires
//   MODE=spray   dirt, gravel, grass, water, shallows, snow
//   MODE=debris  glass, plastic, metal, sparks
//   MODE=wreck   the explosion through time, and round it
//   MODE=loops   frames of the loops on one car
//   MODE=seats   the effects at the file's seats on all nine bodies
//   MODE=breakoff  a wreck throwing its pieces, on several bodies
//   MODE=all     all of them
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/racing_fx_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=MODE=all
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vfx_kit/vfx_kit.dart' as vfx;

const _bg = 0xFF8C8C90, _asphalt = 0xFF5E5E64;
const _nightBg = 0xFF1A1C28;
const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _mode = String.fromEnvironment('MODE', defaultValue: 'all');

/// The grounds the sprays are shown on.
const _grounds = {
  'dirt': 0xFF8E6E4A,
  'gravel': 0xFF7E7A74,
  'grass': 0xFF54803C,
  'water': 0xFF4E8494,
  'snow': 0xFFD4DCE6,
};

/// The bodies shown (a low one, the cab-over truck and van, the open
/// one, the tall one).
const _bodies = ['hotHatch', 'keiTruck', 'keiVan', 'roadster', 'kei4x4'];

void _text(ui.Canvas c, String s, double x, double y, {double size = 12}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 3000));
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

/// The blended materials of a read-back file drawn see-through, sorted as
/// the creator sorts a car's.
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

final _renderer = GpuRenderer();
final _floors = <int, Node>{};
Node _floorOf(int colour) => _floors[colour] ??= Node(
  name: 'floor',
  mesh: planeMesh(120, 120, split: 30),
  material: Surface(color: colour, lit: false, fogged: false),
  layer: -1,
);

Vector3 _v(Object? l) {
  final n = (l as List).cast<num>();
  return Vector3(n[0].toDouble(), n[1].toDouble(), n[2].toDouble());
}

/// A seat of a rig on a car: its middle and its axes (the rigs' seat
/// space: x along it, y up, z forward, out of it, or the way things are
/// thrown).
class _Seat {
  _Seat(this.origin, this.x, this.y, this.z, {this.width = 1, this.length = 1});

  /// A seat as the car's file holds it (its `fire.seats`, its
  /// `racing.seats`).
  factory _Seat.of(Map j) => _Seat(
    _v(j['origin']),
    _v(j['x']),
    _v(j['y']),
    _v(j['z']),
    width: (j['width'] as num?)?.toDouble() ?? 1,
    length: (j['length'] as num?)?.toDouble() ?? 1,
  );

  final Vector3 origin, x, y, z;
  final double width, length;
  Vector3 at(double a, double b, double c) => origin + x * a + y * b + z * c;
  Vector3 turn(List<double> d) => x * d[0] + y * d[1] + z * d[2];
}

/// A car read from its file.
class _Read {
  _Read(this.body, this.root, this.sw, this.json);
  final CarBody body;
  final Node root;
  final CarGlbSwitches sw;
  final Map<String, Object?> json;

  Map get extras => json['extras'] as Map;
  Vector3 get lo => _v((extras['bounds'] as Map)['min']);
  Vector3 get hi => _v((extras['bounds'] as Map)['max']);
  double get height => hi.y - lo.y;
  double get length => hi.z - lo.z;
  double get width => hi.x - lo.x;

  /// Its fire seats (extras `fire.seats`).
  Map get seats => (extras['fire'] as Map)['seats'] as Map;

  /// Its racing seats (extras `racing.seats`).
  Map get racing => (extras['racing'] as Map)['seats'] as Map;

  /// The pieces it throws in a wreck (extras `racing.breakOff.pieces`).
  List<Map> get pieces =>
      (((extras['racing'] as Map)['breakOff'] as Map)['pieces'] as List)
          .cast<Map>();

  /// The panel smoke rises off: the bonnet; a car with its engine shut
  /// in under the roof breathes out of its grille (`racing.seats.panel`).
  _Seat get panel => _Seat.of(racing['panel'] as Map);

  /// The road under the engine (`racing.seats.under`).
  _Seat get under => _Seat.of(racing['under'] as Map);

  /// A tyre's patch on the road (`racing.seats.tyre`).
  _Seat tyre(String wheel) => _Seat.of((racing['tyre'] as Map)[wheel] as Map);

  List<String> get rearWheels => [
    for (final w in sw.tyreWheels)
      if (w.startsWith('rear')) w,
  ];
  List<String> get frontWheels => [
    for (final w in sw.tyreWheels)
      if (w.startsWith('front')) w,
  ];

  /// The exhaust's (first) tip, pointing out of it
  /// (`racing.seats.pipe.tips`).
  _Seat get pipe =>
      _Seat.of(((racing['pipe'] as Map)['tips'] as List).first as Map);

  /// The road under a dragging edge: the front lip, or the back valance
  /// (`racing.seats.scrape`).
  _Seat scrape({required bool front}) => _Seat.of(
    (racing['scrape'] as Map)[front ? 'frontLip' : 'rearValance'] as Map,
  );

  /// The ground under the car's middle, z to its nose
  /// (`racing.seats.wreck`).
  _Seat get wreck => _Seat.of(racing['wreck'] as Map);

  /// Where the piece [id] tears off (its `impact` seat).
  _Seat impact(String id) =>
      _Seat.of(pieces.firstWhere((p) => p['id'] == id)['impact'] as Map);
}

final _reads = <String, _Read>{};

/// [body] as a new car of it starts, painted (a different colourway on
/// each body); [wrecked]: every damage part wrecked, every tyre flat.
Future<_Read> _read(String b, {bool wrecked = false}) async {
  final key = '$b$wrecked';
  if (_reads[key] case final r?) return r;
  final ways = CarKit.colorwaysFor(b);
  final i = carBodies.indexWhere((x) => x.id == b);
  final d = CarKit.repair(
    ways[i % ways.length].applyTo(
      CarKit.repair(CarDesign(name: b, parts: {'body': b})),
    ),
  );
  final glb = exportCarGlb(buildCarModel(d));
  final root = (await loadGltfModel(glb, name: d.name)).node;
  _blend(root);
  final body = carBodies.firstWhere((x) => x.id == d.parts['body']);
  final r = _Read(body, root, CarGlbSwitches(root, glb), glbJson(glb)!);
  if (wrecked) {
    r.sw.damage = {for (final p in r.sw.damageParts) p: DamageStage.wrecked};
    r.sw.tyres = {for (final w in r.sw.tyreWheels) w: TyreState.flat};
    r.sw.settleOnTyres();
  }
  return _reads[key] = r;
}

enum _Face { upright, axis, side, end, ground }

/// One flipbook frame set in the world.
class _Card {
  _Card(
    this.fx,
    this.at,
    this.frame, {
    this.scale = 1,
    this.face = _Face.upright,
    this.dir,
    this.right,
    this.top,
    this.tint = 0xFFFFFFFF,
    this.opacity = 1,
    this.glowDay = 1,
    this.glowNight = 1,
    this.mirror = false,
  });
  final vfx.VfxEffect fx;
  final Vector3 at;
  final int frame;
  final double scale;
  final _Face face;

  /// The way an axis or end card points.
  final Vector3? dir;

  /// A ground card's frame axes on the ground.
  final Vector3? right, top;
  final int tint;
  final double opacity;

  /// A glow pool's strength by day and at night (its rig's).
  final double glowDay, glowNight;

  /// Drawn left to right.
  final bool mirror;
}

/// Everything a cell shows on its car.
class _Setup {
  final cards = <_Card>[];
  final lights = <PointLight>[];
  final lightStrengths = <(double, double)>[];
  final scorches = <(Vector3, double, double, int)>[];

  void _light(
    vfx.FireLight l,
    _Seat seat,
    double flick,
    vfx.FireStrength day,
    vfx.FireStrength night,
  ) {
    if (flick <= 0) return;
    lights.add(
      PointLight(
        position: seat.at(l.x, l.y, l.z),
        color: l.colour,
        range: l.range,
        intensity: l.intensity * flick,
      ),
    );
    lightStrengths.add((day.light, night.light));
  }

  /// [rig] rebuilt on [seat], [t] seconds after it started.
  void add(vfx.RacingRig rig, _Seat seat, {double t = 0.3}) {
    for (final c in rig.cards) {
      final fx = _effects[c.effect]!;
      final local = t - c.delay;
      if (local < 0) continue;
      var k = (local * fx.fps).floor();
      if (fx.loop) {
        k = (k + c.frame) % fx.frames;
      } else if (k >= fx.frames) {
        continue;
      }
      final glow = c.effect == 'fire_part_glow';
      cards.add(
        _Card(
          fx,
          seat.at(c.x, c.y, c.z),
          k,
          scale: c.scale,
          face: _Face.values.byName(c.facing.name),
          dir: c.dir == null ? null : seat.turn(c.dir!),
          right: seat.x,
          top: seat.z,
          tint: c.tint ?? 0xFFFFFFFF,
          opacity:
              c.opacity *
              (c.fadeIn > 0 ? (local / c.fadeIn).clamp(0.0, 1.0) : 1.0),
          glowDay: glow ? rig.day.glow : 1,
          glowNight: glow ? rig.night.glow : 1,
        ),
      );
    }
    if (rig.light case final l?) {
      final i = (t * l.fps).floor();
      final f = rig.duration == null
          ? l.flicker[i % l.flicker.length]
          : i < l.flicker.length
          ? l.flicker[i]
          : (rig.handOver == null ? 0.0 : l.flicker.last);
      _light(l, seat, f, rig.day, rig.night);
    }
    if (rig.scorch case final s? when t > 0.1) {
      scorches.add((seat.at(s.x, s.y, s.z), s.radius, s.strength, s.colour));
    }
  }

  /// What [rig] leaves along the path of a car doing [speed] m/s, as it
  /// is now: one clump for each drop it has made, each as old as the
  /// car has taken to get from there. [curve]: the path bends (a
  /// drift), metres to the side at ten metres back.
  void trail(
    vfx.RacingRig rig,
    _Seat seat, {
    double speed = 9,
    double curve = 0,
    double t = 0.3,
  }) {
    final across = Vector3(1, 0, 0);
    final rnd = math.Random(rig.name.length + (seat.origin.x * 100).round());
    for (final tr in rig.trails) {
      final fx = _effects[tr.effect]!;
      // (The drops are a fixed way apart on the road: the car is
      // somewhere between two.)
      final lead = (t * speed) % tr.every;
      for (var d = lead + 0.01; ; d += tr.every) {
        final k = (d / speed * fx.fps).floor();
        if (k >= fx.frames) break;
        final back = d + tr.z;
        cards.add(
          _Card(
            fx,
            seat.at(tr.x, tr.y, 0) +
                seat.z * (back + (rnd.nextDouble() - 0.5) * 2 * tr.jitter) +
                across *
                    (curve * back * back / 100 +
                        (rnd.nextDouble() - 0.5) * 2 * tr.jitter),
            k,
            scale: tr.scale * (0.85 + 0.3 * rnd.nextDouble()),
            mirror: rnd.nextBool(),
            face: tr.ground ? _Face.ground : _Face.upright,
            right: seat.x,
            top: seat.z,
          ),
        );
      }
    }
  }

  /// A fire rig (fire_rig.dart) on [seat], at [opacity].
  void fire(vfx.FireRig rig, _Seat seat, {int frame = 5, double opacity = 1}) {
    for (final c in rig.cards) {
      final fx = _effects[c.effect]!;
      cards.add(
        _Card(
          fx,
          seat.at(c.x, c.y, c.z),
          (frame + c.frame) % fx.frames,
          scale: c.scale,
          face: _Face.values.byName(c.facing.name),
          dir: c.dir == null ? null : seat.turn(c.dir!),
          right: seat.x,
          top: seat.z,
          tint: c.tint ?? 0xFFFFFFFF,
          opacity: opacity,
          glowDay: rig.day.glow,
          glowNight: rig.night.glow,
        ),
      );
    }
    _light(
      rig.light,
      seat,
      rig.light.flicker[frame % rig.light.flicker.length] * opacity,
      rig.day,
      rig.night,
    );
  }
}

final _racing = {for (final fx in vfx.racingEffects) fx.name};
final _effects = {
  for (final fx in [
    ...vfx.fireEffects,
    ...vfx.firePartEffects,
    ...vfx.racingEffects,
  ])
    fx.name: fx,
};
final _frames = <String, List<vfx.FxImage>>{};
vfx.FxImage _frame(vfx.VfxEffect fx, int k) =>
    (_frames[fx.name] ??= vfx.renderFrames(
      fx,
      size: _racing.contains(fx.name) ? vfx.racingFrame(fx) : 64,
      room: true,
    ))[k % fx.frames];

Camera _camera(Vector3 from, Vector3 target, double fov, {double near = 0.2}) {
  final dd = target - from;
  return Camera(
    yaw: math.atan2(-dd.x, -dd.z),
    pitch: math.asin(dd.y / dd.length),
    fov: fov,
    near: near,
  )..position = from;
}

Future<Uint8List> _shot(
  List<Node> nodes,
  Camera cam,
  int w,
  int h, {
  List<PointLight> lights = const [],
  bool night = false,
}) async {
  final scene = Scene(
    sky: night ? _nightBg : _bg,
    fogNear: 150,
    fogFar: 200,
    ambient: night ? 0xFF3A4058 : 0xFF9098A0,
    sunDirection: Vector3(-0.5, -1, -0.45),
    sunColor: night ? 0xFF303648 : 0xFFE8E0D0,
    lights: [...lights],
  );
  for (final n in nodes) {
    scene.root.add(n);
  }
  final img = await _renderer.renderImage(
    scene,
    cam,
    const RenderOptions(fog: false, drawDistance: 220),
    width: w,
    height: h,
  );
  scene.root.children.clear();
  final bytes = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  return bytes!.buffer.asUint8List();
}

/// Hides (or shows again) what is see-through in [n], so a picture of it
/// holds only what hides a card behind it.
void _solidOnly(Node n, bool on, Map<Node, Object?> kept) {
  bool clear(Surface? s) => s?.clear != null;
  if (on) {
    final parts = n.parts;
    if (parts != null && parts.any((p) => clear(p.$3))) {
      kept[n] = (parts, n.visible);
      n.parts = [
        for (final p in parts)
          if (!clear(p.$3)) p,
      ];
      if (n.parts!.isEmpty) n.visible = false;
    } else if (clear(n.material)) {
      kept[n] = (null, n.visible);
      n.visible = false;
    }
  } else if (kept[n] case (
    final List<(int, int, Surface)>? parts,
    final bool vis,
  )) {
    if (parts != null) n.parts = parts;
    n.visible = vis;
  }
  for (final c in n.children) {
    _solidOnly(c, on, kept);
  }
}

/// Burns [scorches] into [car]'s vertex colours and adds [lights] to
/// them (as car_fire_sheet_test.dart does: the file's light is baked in
/// its vertex colours, so a game adds an effect's light there too); at
/// [night] the baked daylight is dimmed first. Returns the meshes as
/// they were, to put back.
Map<Node, Mesh> _relight(
  Node car,
  List<(Vector3, double, double, int)> scorches,
  List<PointLight> lights,
  List<(double, double)> strengths,
  bool night,
) {
  final kept = <Node, Mesh>{};
  if (scorches.isEmpty && lights.isEmpty && !night) return kept;
  void walk(Node n, Matrix4 parent) {
    final world = parent * n.local;
    final m = n.mesh;
    if (m != null) {
      final count = m.positions.length ~/ 3;
      final colors = Uint32List(count);
      for (var i = 0; i < count; i++) {
        final p = world.transformed3(
          Vector3(
            m.positions[i * 3],
            m.positions[i * 3 + 1],
            m.positions[i * 3 + 2],
          ),
        );
        final nrm = world.rotated3(
          Vector3(m.normals[i * 3], m.normals[i * 3 + 1], m.normals[i * 3 + 2]),
        )..normalize();
        final c = m.colors?[i] ?? 0xFFFFFFFF;
        final rgb = [
          (c >> 16 & 0xFF) / 255,
          (c >> 8 & 0xFF) / 255,
          (c & 0xFF) / 255,
        ];
        if (night) {
          rgb[0] *= 0.3;
          rgb[1] *= 0.33;
          rgb[2] *= 0.46;
        }
        for (final (at, radius, strength, colour) in scorches) {
          final k = strength * (1 - (p - at).length / radius).clamp(0.0, 1.0);
          for (var j = 0; j < 3; j++) {
            final t = (colour >> (16 - 8 * j) & 0xFF) / 255;
            rgb[j] += (rgb[j] * t - rgb[j]) * k;
          }
        }
        for (final (li, l) in lights.indexed) {
          final to = l.position - p;
          final d = to.length;
          final fall = (1 - d / l.range).clamp(0.0, 1.0);
          final facing = d < 1e-6 ? 1.0 : math.max(0.0, nrm.dot(to) / d);
          final (day, dark) = strengths[li];
          final k =
              l.intensity *
              fall *
              fall *
              (0.35 + 0.65 * facing) *
              (night ? dark : day);
          for (var j = 0; j < 3; j++) {
            rgb[j] += (l.color >> (16 - 8 * j) & 0xFF) / 255 * k;
          }
        }
        int ch(int j) => (rgb[j] * 255).round().clamp(0, 255) << (16 - 8 * j);
        colors[i] = (c & 0xFF000000) | ch(0) | ch(1) | ch(2);
      }
      kept[n] = m;
      n.mesh = Mesh(
        positions: m.positions,
        normals: m.normals,
        uvs: m.uvs,
        indices: m.indices,
        colors: colors,
        sortOffsets: m.sortOffsets,
      );
    }
    for (final c in n.children) {
      walk(c, world);
    }
  }

  walk(car, Matrix4.identity());
  return kept;
}

/// [car] with [setup] on it drawn into the cell at ([x], [y]), looking
/// from [from] at [target].
Future<void> _draw(
  ui.Canvas canvas,
  Node car,
  _Setup setup,
  double x,
  double y,
  int w,
  int h, {
  required Vector3 from,
  required Vector3 target,
  double fov = 14,
  bool night = false,
  int floor = _asphalt,
}) async {
  final burnt = _relight(
    car,
    setup.scorches,
    setup.lights,
    setup.lightStrengths,
    night,
  );
  final cam = _camera(from, target, fov);
  int dark(int c) => night
      ? 0xFF000000 |
            ((c >> 16 & 0xFF) * 0.36).round() << 16 |
            ((c >> 8 & 0xFF) * 0.38).round() << 8 |
            ((c & 0xFF) * 0.46).round()
      : c;
  final out = await _shot(
    [_floorOf(dark(floor)), car],
    cam,
    w,
    h,
    lights: setup.lights,
    night: night,
  );
  final view = cam.view;
  final back = Matrix4.inverted(view);
  final focal = h / 2 / math.tan(fov * math.pi / 360);
  // (Screen place and depth of a point.)
  (double, double, double) project(Vector3 p) {
    final c = view.transformed3(p.clone());
    return (w / 2 + c.x / -c.z * focal, h / 2 - c.y / -c.z * focal, -c.z);
  }

  // The car alone, nothing see-through: what can hide a card.
  final kept = <Node, Object?>{};
  _solidOnly(car, true, kept);
  final whole = await _shot([car], cam, w, h, night: night);
  final cuts = <int, Uint8List>{};
  bool isCar(int o) {
    for (var k = 0; k < 3; k++) {
      if ((whole[o + k] - whole[k]).abs() > 6) return true;
    }
    return false;
  }

  void put(int o, vfx.FxImage img, int s, _Card f, double fade) {
    final a = img.rgba[s + 3] / 255 * fade;
    if (a <= 0) return;
    final add = f.fx.blend == vfx.BlendMode.additive;
    for (var k = 0; k < 3; k++) {
      final c = img.rgba[s + k] * ((f.tint >> (16 - 8 * k) & 0xFF) / 255);
      out[o + k] = add
          ? math.min(255, out[o + k] + (c * a).round())
          : (c * a + out[o + k] * (1 - a)).round();
    }
  }

  final order = [...setup.cards]
    ..sort((a, b) => project(b.at).$3.compareTo(project(a.at).$3));
  // A card that does not turn to the camera: a picture standing (or
  // lying) in the world, its frame's right along [right], its top along
  // [up]. Each pixel's ray is met with its plane.
  Future<void> quad(_Card f, Vector3 at, Vector3 right, Vector3 up) async {
    final img = _frame(f.fx, f.frame);
    final n = img.width;
    final size = f.fx.frameMetres * f.scale;
    final ground = f.face == _Face.ground;
    final fade = f.opacity * (night ? f.glowNight : f.glowDay);
    final normal = right.cross(up).normalized();
    final toPlane = (at - from).dot(normal);
    // (Its corners on the screen: the pixels it can cover.)
    var x0 = w.toDouble(), x1 = 0.0, y0 = h.toDouble(), y1 = 0.0;
    var whole_ = false;
    for (final (cu, cv) in const [
      (0.0, 0.0),
      (1.0, 0.0),
      (0.0, 1.0),
      (1.0, 1.0),
    ]) {
      final p =
          at +
          right * ((cu - f.fx.framePivotX) * size) +
          up * ((f.fx.framePivotY - cv) * size);
      final (px, py, pz) = project(p);
      if (pz < 0.3) whole_ = true;
      x0 = math.min(x0, px);
      x1 = math.max(x1, px);
      y0 = math.min(y0, py);
      y1 = math.max(y1, py);
    }
    if (whole_) {
      x0 = 0;
      y0 = 0;
      x1 = w.toDouble();
      y1 = h.toDouble();
    }
    for (var yy = math.max(0, y0.floor()); yy < math.min(h, y1.ceil()); yy++) {
      for (
        var xx = math.max(0, x0.floor());
        xx < math.min(w, x1.ceil());
        xx++
      ) {
        final d =
            back.transformed3(
              Vector3(
                (xx + 0.5 - w / 2) / focal,
                -(yy + 0.5 - h / 2) / focal,
                -1,
              ),
            ) -
            from;
        final dn = d.dot(normal);
        if (dn.abs() < 1e-6) continue;
        final t = toPlane / dn;
        if (t <= 0.3) continue;
        final g = from + d * t - at;
        var u = g.dot(right) / size;
        if (f.mirror) u = -u;
        u += f.fx.framePivotX;
        final v = f.fx.framePivotY - g.dot(up) / size;
        if (u < 0 || v < 0 || u >= 1 || v >= 1) continue;
        final sI = ((v * n).floor() * n + (u * n).floor()) * 4;
        if (img.rgba[sI + 3] == 0) continue;
        final o = (yy * w + xx) * 4;
        if (ground) {
          if (isCar(o)) continue;
        } else {
          // (Hidden where the car is nearer than this point of it.)
          final bin = (t * 5).round();
          final behind = cuts[-bin - 1] ??= await _shot(
            [car],
            _camera(from, target, fov, near: math.max(0.3, bin / 5)),
            w,
            h,
            night: night,
          );
          var hidden = false;
          for (var k = 0; k < 3; k++) {
            if ((whole[o + k] - behind[o + k]).abs() > 10) hidden = true;
          }
          if (hidden) continue;
        }
        put(o, img, sI, f, fade);
      }
    }
  }

  // (What lies on the ground first: it is under everything.)
  for (final f in order.where((f) => f.face == _Face.ground)) {
    await quad(
      f,
      Vector3(f.at.x, 0, f.at.z),
      f.right!.normalized(),
      f.top!.normalized(),
    );
  }
  for (final f in order.where((f) => f.face != _Face.ground)) {
    if (f.face == _Face.side) {
      // (Standing along its aim, its top up; the picture is drawn going
      // left, so its right is against the aim.)
      final dir = f.dir!.normalized();
      final across = dir.cross(Vector3(0, 1, 0)).normalized();
      await quad(f, f.at, dir * -1.0, across.cross(dir).normalized());
      continue;
    }
    final (sx, sy, depth) = project(f.at);
    if (depth <= 0.3) continue;
    var fade = f.opacity;
    final flat = (f.at - from)..y = 0;
    if (f.face == _Face.end) {
      // (All of it from behind or ahead, none from the side.)
      final dir = f.dir!.clone()..y = 0;
      final c = flat.normalized().dot(dir.normalized());
      fade *= c * c;
    }
    if (fade < 0.02) continue;
    // (The car cut away up to the card: where that differs from the
    // whole car, the car is nearer than the card and hides it.)
    final behind = cuts[(depth * 12).round()] ??= await _shot(
      [car],
      _camera(from, target, fov, near: depth),
      w,
      h,
      night: night,
    );
    final img = _frame(f.fx, f.frame);
    final n = img.width;
    // Screen pixels a frame texel covers.
    final px = f.fx.frameMetres * f.scale * focal / depth / n;
    var turn = 0.0, squash = 1.0;
    if (f.face == _Face.axis) {
      final dir = f.dir!.normalized();
      final (ax, ay, _) = project(f.at + dir * 0.5);
      turn =
          math.atan2(-(ay - sy), ax - sx) -
          (f.fx.aimDegrees ?? 90) * math.pi / 180;
      // (Turned about its aim, it shortens as it points at the camera.)
      final toCam = (from - f.at).normalized();
      final along = toCam.dot(dir);
      squash = math.max(0.12, math.sqrt(1 - along * along));
    }
    // (An aimed picture turned more than a quarter turn would stand on
    // its head: mirror it across its aim instead.)
    final mirror = math.cos(turn) < 0;
    final ct = math.cos(turn), st = math.sin(turn);
    final aim = (f.fx.aimDegrees ?? 90) * math.pi / 180;
    final ca = math.cos(aim), sa = math.sin(aim);
    final reach = n * px * 1.5;
    for (
      var yy = math.max(0, (sy - reach).floor());
      yy < math.min(h, (sy + reach).ceil());
      yy++
    ) {
      for (
        var xx = math.max(0, (sx - reach).floor());
        xx < math.min(w, (sx + reach).ceil());
        xx++
      ) {
        // (Back through the turn, into the frame: y up from the pivot.)
        final dx = xx + 0.5 - sx, dy = -(yy + 0.5 - sy);
        var fx = dx * ct + dy * st, fy = -dx * st + dy * ct;
        if (f.mirror && f.face != _Face.axis) fx = -fx;
        if (f.face == _Face.axis) {
          // Along the aim and across it; shortened along it, mirrored
          // across it.
          var al = fx * ca + fy * sa, ac = -fx * sa + fy * ca;
          al /= squash;
          if (mirror) ac = -ac;
          fx = al * ca - ac * sa;
          fy = al * sa + ac * ca;
        }
        final u = fx / px + f.fx.framePivotX * n;
        final v = f.fx.framePivotY * n - fy / px;
        if (u < 0 || v < 0 || u >= n || v >= n) continue;
        final s = (v.floor() * n + u.floor()) * 4;
        if (img.rgba[s + 3] == 0) continue;
        final o = (yy * w + xx) * 4;
        var hidden = false;
        for (var k = 0; k < 3; k++) {
          if ((whole[o + k] - behind[o + k]).abs() > 10) hidden = true;
        }
        if (hidden) continue;
        put(o, img, s, f, fade);
      }
    }
  }
  _solidOnly(car, false, kept);
  for (final e in burnt.entries) {
    e.key.mesh = e.value;
  }
  final buf = await ui.ImmutableBuffer.fromUint8List(out);
  final desc = ui.ImageDescriptor.raw(
    buf,
    width: w,
    height: h,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final frame = await (await desc.instantiateCodec()).getNextFrame();
  canvas.drawImage(frame.image, ui.Offset(x, y), ui.Paint());
}

Future<void> _save(ui.PictureRecorder rec, double w, double h, String n) async {
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory(_out).createSync(recursive: true);
  File('$_out/$n').writeAsBytesSync(png!.buffer.asUint8List());
}

/// A column of a sheet: its heading, what is on the car, where the
/// camera stands (a direction from what it looks at; the file's nose is
/// +Z, its right side -X), and how the picture is framed.
class _Col {
  _Col(
    this.title,
    this.setup,
    this.from, {
    this.night = false,
    this.floor = _asphalt,
    this.span = 5.2,
    this.lift = 0.9,
    this.back = 0,
    this.wrecked = false,
  });
  final String title;
  final _Setup Function(_Read car) setup;
  final Vector3 from;
  final bool night, wrecked;
  final int floor;

  /// Metres the picture is across, and where it looks: [lift] up and
  /// [back] behind the car's middle.
  final double span, lift, back;
}

Future<void> _sheet(
  String file,
  String title,
  String note,
  List<_Col> columns, {
  List<String> bodies = _bodies,
  int cw = 440,
  int ch = 380,
}) async {
  const head = 84.0, label = 20.0, left = 96.0;
  final w = left + cw * columns.length, h = head + bodies.length * ch;
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  c.drawRect(
    ui.Rect.fromLTWH(0, 0, w, h),
    ui.Paint()..color = const ui.Color(0xFF3A3A40),
  );
  _text(c, title, 12, 8, size: 18);
  _text(c, note, 12, 36);
  for (final (k, col) in columns.indexed) {
    _text(c, col.title, left + k * cw + 8, head - label);
  }
  for (final (row, id) in bodies.indexed) {
    for (final (k, col) in columns.indexed) {
      final r = await _read(id, wrecked: col.wrecked);
      if (k == 0) _text(c, r.body.label, 8, head + row * ch + ch / 2);
      final aim = Vector3(0, col.lift, -col.back);
      final far = col.span / 2 / math.tan(7 * math.pi / 180);
      await _draw(
        c,
        r.root,
        col.setup(r),
        left + k * cw,
        head + row * ch.toDouble(),
        cw - 2,
        ch - 2,
        from: aim + col.from.normalized() * far,
        target: aim,
        night: col.night,
        floor: col.floor,
      );
    }
  }
  await _save(rec, w, h, file);
}

final _frontRight = Vector3(-1, 0.32, 1);
final _frontLow = Vector3(0.1, 0.05, 1);
final _side = Vector3(-1, 0.1, 0.05);
final _rearRight = Vector3(-1, 0.32, -1);
final _high = Vector3(-0.7, 1.1, 0.8);

/// Behind and above, as a racing game follows a car.
final _chase = Vector3(0.1, 0.42, -1);

/// The same, a little to one side (a car sliding).
final _chaseOff = Vector3(-0.5, 0.5, -1);

const _how =
    'Each effect is a rig (vfx_kit racing_rig.dart) rebuilt from its '
    'data: several cards at depth, each hidden where the body is nearer; '
    'aimed ones turned about their aim, with an end-on view that takes '
    'over from behind; lights added to the body\'s vertex colours.';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    await _fonts();
  });
  bool on(String m) => _mode == 'all' || _mode == m;

  test('racing effects: damage smoke', skip: !on('smoke'), () async {
    _Setup smoke(
      _Read r,
      String kind,
      String strength,
      String where, {
      bool moving = false,
    }) {
      final seat = switch (where) {
        'pipe' => r.pipe,
        'under' => r.under,
        _ => r.panel,
      };
      return _Setup()..add(
        vfx.damageSmokeRig(
          kind,
          strength,
          where: where,
          width: seat.width,
          length: seat.length,
          moving: moving,
        ),
        seat,
      );
    }

    await _sheet(
      'racing_smoke.png',
      'Damage smoke on the cars',
      '$_how Steam from the bonnet\'s front edge, oil smoke from under '
          'the car and out of the exhaust, black smoke off the bonnet; '
          'moving: blown back as a stream, with clumps down it.',
      [
        _Col(
          'steam light, bonnet, front right',
          (r) => smoke(r, 'steam', 'light', 'panel'),
          _frontRight,
          lift: 1.2,
        ),
        _Col(
          'steam heavy, bonnet, front right',
          (r) => smoke(r, 'steam', 'heavy', 'panel'),
          _frontRight,
          lift: 1.4,
          span: 6,
        ),
        _Col(
          'steam medium, moving, right side',
          (r) => smoke(r, 'steam', 'medium', 'panel', moving: true),
          _side,
          lift: 1.2,
          span: 6,
        ),
        _Col(
          'oil smoke medium, under the car, right side',
          (r) => smoke(r, 'oil_smoke', 'medium', 'under'),
          _side,
          lift: 1.0,
        ),
        _Col(
          'oil smoke heavy, exhaust, back right',
          (r) => smoke(r, 'oil_smoke', 'heavy', 'pipe'),
          _rearRight,
          lift: 0.8,
          span: 6.5,
          back: 0.8,
        ),
        _Col(
          'black smoke medium, bonnet, front on',
          (r) => smoke(r, 'black_smoke', 'medium', 'panel'),
          _frontLow,
          lift: 1.5,
          span: 6,
        ),
        _Col(
          'black smoke heavy, bonnet, from above',
          (r) => smoke(r, 'black_smoke', 'heavy', 'panel'),
          _high,
          lift: 1.6,
          span: 7,
        ),
        _Col(
          'black smoke heavy, moving, chase',
          (r) => smoke(r, 'black_smoke', 'heavy', 'panel', moving: true),
          _chase,
          lift: 1.4,
          span: 7,
        ),
      ],
    );
  });

  test('racing effects: drift', skip: !on('drift'), () async {
    _Setup tyres(
      _Read r,
      vfx.RacingRig rig, {
      bool trail = false,
      double curve = 0,
    }) {
      final s = _Setup();
      for (final (i, w) in r.rearWheels.indexed) {
        s.add(rig, r.tyre(w), t: 0.3 + i * 0.2);
        if (trail) s.trail(rig, r.tyre(w), curve: curve, t: 0.3 + i * 0.04);
      }
      return s;
    }

    _Setup scrape(_Read r, String strength, {required bool front}) {
      final seat = r.scrape(front: front);
      return _Setup()
        ..add(vfx.scrapeSparksRig(strength, width: seat.width), seat);
    }

    await _sheet(
      'racing_drift.png',
      'Tyre smoke and scrape sparks on the cars',
      '$_how Tyre smoke at the back tyres\' patches on the road; the '
          'trail is the rig\'s `trails` (trail_smoke dropped along the '
          'path, each clump as old as the car is past it). Scrape sparks '
          'under the front lip or the back valance.',
      [
        _Col(
          'tyre smoke light, right side',
          (r) => tyres(r, vfx.tyreSmokeRig('light')),
          _side,
          back: 0.8,
        ),
        _Col(
          'tyre smoke medium + its trail, back right',
          (r) => tyres(r, vfx.tyreSmokeRig('medium'), trail: true, curve: 3),
          _rearRight,
          span: 9,
          back: 2.5,
        ),
        _Col(
          'tyre smoke heavy + its trail (a drift), chase',
          (r) => tyres(r, vfx.tyreSmokeRig('heavy'), trail: true, curve: 5),
          _chaseOff,
          span: 9,
          back: 1.8,
          lift: 0.8,
        ),
        _Col(
          'burnout, standing, back right',
          (r) => tyres(r, vfx.burnoutRig()),
          _rearRight,
          span: 7,
          back: 1,
          lift: 1.2,
        ),
        _Col(
          'burnout, standing, chase',
          (r) => tyres(r, vfx.burnoutRig()),
          _chase,
          span: 7,
          back: 1,
          lift: 1.2,
        ),
        _Col(
          'scrape sparks light, front lip, right side',
          (r) => scrape(r, 'light', front: true),
          _side,
          lift: 0.6,
          span: 4.6,
        ),
        _Col(
          'scrape sparks medium, back valance, back right',
          (r) => scrape(r, 'medium', front: false),
          _rearRight,
          lift: 0.6,
          back: 0.8,
        ),
        _Col(
          'scrape sparks heavy, back valance, chase, night',
          (r) => scrape(r, 'heavy', front: false),
          _chase,
          night: true,
          lift: 0.7,
          back: 1,
          span: 5.6,
        ),
        _Col(
          'scrape sparks heavy, front lip, right side, night',
          (r) => scrape(r, 'heavy', front: true),
          _side,
          night: true,
          lift: 0.6,
          span: 4.6,
        ),
      ],
      cw: 400,
      ch: 340,
    );
  });

  test('racing effects: boost', skip: !on('boost'), () async {
    _Col flame(
      String kind,
      String strength,
      Vector3 from,
      String where, {
      bool night = false,
    }) => _Col(
      '$kind $strength, $where${night ? ', night' : ''}',
      (r) => _Setup()..add(vfx.boostFlameRig(kind, strength), r.pipe),
      from,
      night: night,
      lift: 0.7,
      back: 1.2,
      span: 5.4,
    );
    _Col pop(String size, Vector3 from, String where, double t) => _Col(
      'backfire $size, $where, ${t.toStringAsFixed(2)} s',
      (r) => _Setup()..add(vfx.backfireRig(size), r.pipe, t: t),
      from,
      lift: 0.7,
      back: 1.2,
      span: 5.4,
    );
    await _sheet(
      'racing_boost.png',
      'Boost and nitro flames, backfires on the cars',
      '$_how Seat: the exhaust\'s tip (the file\'s racing.seats.pipe). The '
          'jet turned about its aim, rings of fire down it for the view '
          'from behind, its glow on the road and its light.',
      [
        flame('boost', 'light', _side, 'right side'),
        flame('boost', 'medium', _rearRight, 'back right'),
        flame('boost', 'heavy', _chase, 'chase'),
        flame('boost', 'heavy', _rearRight, 'back right', night: true),
        flame('nitro', 'medium', _side, 'right side'),
        flame('nitro', 'heavy', _chase, 'chase'),
        flame('nitro', 'heavy', _rearRight, 'back right', night: true),
        pop('large', _side, 'right side', 0.05),
        pop('large', _chase, 'chase', 0.09),
      ],
      cw: 400,
      ch: 340,
    );
  });

  test('racing effects: spray', skip: !on('spray'), () async {
    _Setup wheels(_Read r, vfx.RacingRig Function(double scale) rig) {
      final s = _Setup();
      for (final (i, w) in r.rearWheels.indexed) {
        s.add(rig(1), r.tyre(w), t: 0.3 + i * 0.2);
        s.trail(rig(1), r.tyre(w), t: 0.3 + i * 0.04);
      }
      // (The front wheels throw less: they only roll.)
      for (final (i, w) in r.frontWheels.indexed) {
        s.add(rig(0.6), r.tyre(w), t: 0.5 + i * 0.2);
      }
      return s;
    }

    _Col col(String ground, Vector3 from, String where, {double span = 7}) =>
        _Col(
          '$ground, $where',
          (r) => wheels(
            r,
            (s) => ground == 'shallows'
                ? vfx.shallowsRig(scale: s)
                : vfx.sprayRig(ground, scale: s),
          ),
          from,
          floor: _grounds[ground == 'shallows' ? 'water' : ground]!,
          span: span,
          back: span * 0.22,
          lift: 0.9,
        );
    await _sheet(
      'racing_spray.png',
      'Spray off the wheels on the cars',
      '$_how At each tyre\'s patch on the ground (the back wheels full, '
          'the front ones at 0.6): the tail from the side, the fan from '
          'behind; and what the rig leaves along the path (its `trails`: '
          'dust, mist, a wake on the water).',
      [
        col('dirt', _side, 'right side'),
        col('dirt', _chase, 'chase', span: 9),
        col('gravel', _rearRight, 'back right'),
        col('grass', _chase, 'chase'),
        col('water', _side, 'right side'),
        col('shallows', _chase, 'chase', span: 9),
        col('shallows', _rearRight, 'back right', span: 9),
        col('snow', _chase, 'chase', span: 8),
      ],
      cw: 420,
      ch: 360,
    );
  });

  test('racing effects: debris', skip: !on('debris'), () async {
    // (Where a part is struck: a side window, the front corner.)
    _Seat window(_Read r) {
      final windows = r.seats['windows'] as Map;
      final side = [
        for (final w in windows.values.cast<Map>())
          if (_v(w['z']).x < -0.5) w,
      ];
      final s = _Seat.of(
        side.isEmpty ? windows.values.first as Map : side.first,
      );
      return _Seat(s.origin + Vector3(0, 0.15, 0), s.x, s.y, s.z);
    }

    // (A piece's impact seat: the front bumper for plastic, the front
    // right door for metal.)
    _Seat corner(_Read r, String kind) => kind == 'plastic'
        ? r.impact('bumper.front')
        : r.impact(
            r.pieces
                .map((p) => p['id'] as String)
                .firstWhere(
                  (id) => id == 'door.right' || id == 'door.front.right',
                ),
          );
    _Col col(String kind, double t, {bool night = false}) => _Col(
      '$kind, ${t.toStringAsFixed(2)} s${night ? ', night' : ''}',
      (r) => _Setup()
        ..add(
          vfx.debrisRig(kind),
          kind == 'glass' ? window(r) : corner(r, kind),
          t: t,
        ),
      kind == 'glass' ? _rearRight : _frontRight,
      night: night,
      lift: 1.0,
      span: 5.6,
    );
    await _sheet(
      'racing_debris.png',
      'Debris on the cars',
      '$_how The bits that fly when a part breaks (the parts themselves '
          'fly in MODE=breakoff): glass out of a side window, plastic at the '
          'front bumper\'s impact seat, metal at the front right door\'s. Plastic is pale as authored: a game '
          'tints it the part\'s colour.',
      [
        col('glass', 0.08),
        col('glass', 0.3),
        col('plastic', 0.08),
        col('plastic', 0.3),
        col('metal', 0.05),
        col('metal', 0.25),
        col('metal', 0.05, night: true),
      ],
    );
  });

  test('racing effects: wreck', skip: !on('wreck'), () async {
    _Setup setup(_Read r, double t) {
      final rig = vfx.wreckExplosionRig(
        length: r.length,
        width: r.width,
        height: r.height,
      );
      final s = _Setup()..add(rig, r.wreck, t: t);
      // The hand-over: the wreck's fire, as car_fire_sheet_test.dart's
      // wreck lays it out, faded in.
      final at = (rig.handOver!['at'] as num).toDouble();
      final fade = (rig.handOver!['fade'] as num).toDouble();
      final k = ((t - at) / fade).clamp(0.0, 1.0);
      if (k > 0) {
        final frame = (t * 16).floor();
        final engine = r.seats['engine'] as Map;
        if (engine['underRoof'] != true) {
          final seat = _Seat.of(engine);
          s.fire(
            vfx.fireRigPanel(
              'engine',
              'ablaze',
              width: seat.width,
              length: seat.length,
            ),
            seat,
            frame: frame,
            opacity: k,
          );
        }
        final windows = r.seats['windows'] as Map;
        for (final (i, g) in carFireWindows.indexed) {
          final j = windows[g] as Map?;
          if (j == null) continue;
          final seat = _Seat.of(j);
          s.fire(
            vfx.fireRigLine(
              'wood',
              'medium',
              width: seat.width,
              depth: (j['depth'] as num).toDouble(),
            ),
            seat,
            frame: frame + i * 3,
            opacity: k,
          );
        }
      }
      return s;
    }

    _Col col(
      double t,
      Vector3 from,
      String where, {
      bool night = false,
      double span = 11,
    }) => _Col(
      '${t.toStringAsFixed(2)} s, $where${night ? ', night' : ''}',
      (r) => setup(r, t),
      from,
      night: night,
      wrecked: t > 0.1,
      span: span,
      lift: 2.3,
    );
    await _sheet(
      'racing_wreck_time.png',
      'A car blowing up, through time',
      '$_how wreckExplosionRig: flash, fireballs one after another, the '
          'shockwave and dust on the ground, burning bits, the smoke '
          'column coming in; from 1 s the wreck\'s fire (the fire rigs) '
          'fades in under it.',
      [
        for (final t in const [0.04, 0.14, 0.3, 0.55, 0.9, 1.4, 2.4])
          col(t, _frontRight, 'front right'),
      ],
      cw: 420,
      ch: 400,
    );
    await _sheet(
      'racing_wreck_views.png',
      'A car blowing up, round it',
      '$_how The same explosion from the side, behind, above, and at '
          'night.',
      [
        col(0.14, _side, 'right side'),
        col(0.3, _side, 'right side'),
        col(0.3, _chase, 'chase'),
        col(0.55, _high, 'from above', span: 13),
        col(0.14, _frontRight, 'front right', night: true),
        col(0.55, _frontRight, 'front right', night: true),
      ],
      cw: 420,
      ch: 400,
    );
  });

  test('racing effects: loops', skip: !on('loops'), () async {
    // One effect a row (each on its own body), six frames of its loop.
    final rows = <(String, String, _Setup Function(_Read, double), _Col)>[
      (
        'hotHatch',
        'steam heavy',
        (r, t) => _Setup()
          ..add(
            vfx.damageSmokeRig(
              'steam',
              'heavy',
              width: r.panel.width,
              length: r.panel.length,
            ),
            r.panel,
            t: t,
          ),
        _Col('', (r) => _Setup(), _frontRight, lift: 1.4, span: 6),
      ),
      (
        'keiTruck',
        'black smoke heavy',
        (r, t) => _Setup()
          ..add(
            vfx.damageSmokeRig(
              'black_smoke',
              'heavy',
              width: r.panel.width,
              length: r.panel.length,
            ),
            r.panel,
            t: t,
          ),
        _Col('', (r) => _Setup(), _frontRight, lift: 1.6, span: 7),
      ),
      (
        'roadster',
        'tyre smoke heavy + trail',
        (r, t) {
          final s = _Setup();
          for (final w in r.rearWheels) {
            s.add(vfx.tyreSmokeRig('heavy'), r.tyre(w), t: t);
            s.trail(vfx.tyreSmokeRig('heavy'), r.tyre(w), curve: 5, t: t);
          }
          return s;
        },
        _Col('', (r) => _Setup(), _chaseOff, span: 10, back: 3.2, lift: 1),
      ),
      (
        'hotHatch',
        'scrape sparks heavy',
        (r, t) => _Setup()
          ..add(
            vfx.scrapeSparksRig('heavy', width: r.scrape(front: false).width),
            r.scrape(front: false),
            t: t,
          ),
        _Col(
          '',
          (r) => _Setup(),
          _rearRight,
          lift: 0.6,
          back: 0.8,
          night: true,
        ),
      ),
      (
        'roadster',
        'nitro heavy',
        (r, t) =>
            _Setup()..add(vfx.boostFlameRig('nitro', 'heavy'), r.pipe, t: t),
        _Col('', (r) => _Setup(), _rearRight, lift: 0.7, back: 1.2, span: 5.4),
      ),
      (
        'kei4x4',
        'dirt spray + trail',
        (r, t) {
          final s = _Setup();
          for (final w in r.rearWheels) {
            s.add(vfx.sprayRig('dirt'), r.tyre(w), t: t);
            s.trail(vfx.sprayRig('dirt'), r.tyre(w), t: t);
          }
          return s;
        },
        _Col('', (r) => _Setup(), _chase, span: 9, back: 2, floor: 0xFF8E6E4A),
      ),
      (
        'keiVan',
        'shallows + wake',
        (r, t) {
          final s = _Setup();
          for (final w in r.rearWheels) {
            s.add(vfx.shallowsRig(), r.tyre(w), t: t);
            s.trail(vfx.shallowsRig(), r.tyre(w), t: t);
          }
          return s;
        },
        _Col(
          '',
          (r) => _Setup(),
          _rearRight,
          span: 9,
          back: 2,
          floor: 0xFF4E8494,
        ),
      ),
    ];
    const cw = 400, ch = 340, shown = 6;
    const head = 84.0, left = 150.0;
    final w = left + cw * shown, h = head + rows.length * ch;
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    c.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    _text(c, 'Frames of the loops', 12, 8, size: 18);
    _text(c, '$_how Six moments 1/8 s apart.', 12, 36);
    for (final (row, (id, name, setup, col)) in rows.indexed) {
      final r = await _read(id);
      _text(c, name, 8, head + row * ch + ch / 2);
      for (var k = 0; k < shown; k++) {
        final aim = Vector3(0, col.lift, -col.back);
        final far = col.span / 2 / math.tan(7 * math.pi / 180);
        await _draw(
          c,
          r.root,
          setup(r, 0.3 + k / 8),
          left + k * cw,
          head + row * ch.toDouble(),
          cw - 2,
          ch - 2,
          from: aim + col.from.normalized() * far,
          target: aim,
          night: col.night,
          floor: col.floor,
        );
      }
    }
    await _save(rec, w, h, 'racing_loops.png');
  });

  test(
    'racing effects: at the file\'s seats, every body',
    skip: !on('seats'),
    () async {
      final all = [for (final b in carBodies) b.id];
      await _sheet(
        'racing_seats.png',
        'The racing effects at each car file\'s own seats, all nine bodies',
        '$_how Every seat read from the car\'s .glb (extras.racing.seats): '
            'the panel (a cab-over\'s grille), every exhaust tip, the road '
            'under the engine, each tyre\'s patch, the front lip, the back '
            'valance and both sills.',
        [
          _Col(
            'steam medium, panel, front right',
            (r) => _Setup()
              ..add(
                vfx.damageSmokeRig(
                  'steam',
                  'medium',
                  width: r.panel.width,
                  length: r.panel.length,
                ),
                r.panel,
              ),
            _frontRight,
            lift: 1.2,
          ),
          _Col(
            'oil smoke medium, under, right side',
            (r) => _Setup()
              ..add(
                vfx.damageSmokeRig(
                  'oil_smoke',
                  'medium',
                  where: 'under',
                  width: r.under.width,
                ),
                r.under,
              ),
            _side,
            lift: 1.0,
          ),
          _Col(
            'boost heavy, every tip, back right',
            (r) {
              final s = _Setup();
              for (final t in (r.racing['pipe'] as Map)['tips'] as List) {
                s.add(vfx.boostFlameRig('boost', 'heavy'), _Seat.of(t as Map));
              }
              return s;
            },
            _rearRight,
            lift: 0.7,
            back: 1.2,
            span: 5.4,
          ),
          _Col(
            'tyre smoke medium, every tyre\'s patch, chase',
            (r) {
              final s = _Setup();
              for (final (i, w) in r.sw.tyreWheels.indexed) {
                final seat = r.tyre(w);
                s.add(
                  vfx.tyreSmokeRig('medium', tyreWidth: seat.width),
                  seat,
                  t: 0.3 + i * 0.15,
                );
              }
              return s;
            },
            _chaseOff,
            span: 8,
            back: 1.5,
            lift: 0.9,
          ),
          _Col(
            'scrape sparks: lip light, valance heavy, sills medium, night',
            (r) {
              final s = _Setup();
              final edges = (r.racing['scrape'] as Map).cast<String, Map>();
              for (final (k, strength) in const [
                ('frontLip', 'light'),
                ('rearValance', 'heavy'),
                ('sill.right', 'medium'),
                ('sill.left', 'medium'),
              ]) {
                final seat = _Seat.of(edges[k]!);
                s.add(vfx.scrapeSparksRig(strength, width: seat.width), seat);
              }
              return s;
            },
            _rearRight,
            lift: 0.6,
            back: 0.3,
            span: 6,
            night: true,
          ),
        ],
        bodies: all,
        cw: 400,
        ch: 320,
      );
    },
  );

  test(
    'racing effects: a wreck throwing its pieces',
    skip: !on('breakoff'),
    () async {
      // Each piece of the file's breakOff list thrown as a game might: its
      // nodes taken off together, flung along `out` (lighter pieces
      // faster) from (order - 1) * 0.04 s, spinning, falling, stopped by
      // the road; the debris rig at its impact seat as it goes.
      Map<Node, (Vector3, Quaternion)> fling(_Read r, double t) {
        final kept = <Node, (Vector3, Quaternion)>{};
        final byName = <String, Node>{};
        final parentAt = <Node, Vector3>{};
        void walk(Node n, Vector3 at) {
          for (final c in n.children) {
            byName.putIfAbsent(c.name, () => c);
            parentAt[c] = at.clone();
            walk(c, at + c.position);
          }
        }

        walk(r.root, r.root.position);
        for (final p in r.pieces) {
          final t0 = ((p['order'] as int) - 1) * 0.04;
          final dt = t - t0;
          if (dt <= 0) continue;
          final kg = (p['massKg'] as num).toDouble();
          final speed = (11 / math.sqrt(math.max(kg, 1) / 4)).clamp(3.0, 12.0);
          final c = _v(p['centre']), size = _v(p['size']), out = _v(p['out']);
          var d = out * (speed * dt) + Vector3(0, -4.9 * dt * dt, 0);
          // (The road stops it.)
          final floor = math.min(size.x, math.min(size.y, size.z)) / 2;
          if (c.y + d.y < floor) d = Vector3(d.x, floor - c.y, d.z);
          final wheel = (p['id'] as String).startsWith('wheel.');
          final axis = wheel
              ? Vector3(1, 0, 0)
              : out.cross(Vector3(0, 1, 0)).normalized();
          final spin = Quaternion.axisAngle(
            axis,
            dt * (wheel ? 14 : 9) / math.sqrt(math.max(kg, 1) / 4),
          );
          for (final name in (p['nodes'] as List).cast<String>()) {
            final n = byName[name];
            if (n == null) continue;
            kept[n] = (n.position.clone(), Quaternion.copy(n.rotation));
            final pa = parentAt[n]!;
            final world = pa + n.position;
            n.position = c + spin.rotated(world - c) + d - pa;
            n.rotation = spin * n.rotation;
          }
        }
        return kept;
      }

      _Setup debris(_Read r, double t) {
        final s = _Setup();
        for (final p in r.pieces) {
          final dt = t - ((p['order'] as int) - 1) * 0.04;
          if (dt <= 0 || dt > 1) continue;
          s.add(
            vfx.debrisRig(p['debris'] as String),
            _Seat.of(p['impact'] as Map),
            t: dt,
          );
        }
        return s;
      }

      const bodies = ['hotHatch', 'keiTruck', 'microVan', 'roadster', 'kei4x4'];
      const times = [0.0, 0.12, 0.25, 0.45, 0.75];
      const cw = 420, ch = 360, head = 84.0, left = 110.0;
      final cols = times.length + 1;
      final w = left + cw * cols, h = head + bodies.length * ch;
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      c.drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(0xFF3A3A40),
      );
      _text(
        c,
        'A wreck throwing its pieces (extras.racing.breakOff)',
        12,
        8,
        size: 18,
      );
      _text(
        c,
        'Every part wrecked, every tyre flat, read from the .glb; each piece '
        '(mirrors, lamps, bumpers, bonnet, boot, doors, wheels) its own nodes, '
        'thrown along its `out` by its mass, in its `order`, its debris rig at '
        'its impact seat. Last column: the same at 0.25 s with the explosion.',
        12,
        36,
      );
      for (final (k, t) in times.indexed) {
        _text(
          c,
          '${t.toStringAsFixed(2)} s, front right',
          left + k * cw + 8,
          head - 20,
        );
      }
      _text(
        c,
        '0.25 s with the explosion',
        left + times.length * cw + 8,
        head - 20,
      );
      for (final (row, id) in bodies.indexed) {
        final r = await _read(id, wrecked: true);
        _text(c, r.body.label, 8, head + row * ch + ch / 2);
        for (var k = 0; k < cols; k++) {
          final boom = k == times.length;
          final t = boom ? 0.25 : times[k];
          final kept = fling(r, t);
          final s = debris(r, t);
          if (boom) {
            s.add(
              vfx.wreckExplosionRig(
                length: r.length,
                width: r.width,
                height: r.height,
              ),
              r.wreck,
              t: t,
            );
          }
          final aim = Vector3(0, 1.1, 0);
          final far = 10 / 2 / math.tan(7 * math.pi / 180);
          await _draw(
            c,
            r.root,
            s,
            left + k * cw,
            head + row * ch.toDouble(),
            cw - 2,
            ch - 2,
            from: aim + _frontRight.normalized() * far,
            target: aim,
          );
          for (final e in kept.entries) {
            e.key
              ..position = e.value.$1
              ..rotation = e.value.$2;
          }
        }
      }
      await _save(rec, w, h, 'racing_breakoff.png');
    },
  );
}
