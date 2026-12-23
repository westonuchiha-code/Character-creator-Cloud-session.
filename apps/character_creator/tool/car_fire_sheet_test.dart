// Review sheets of vfx_kit's fire rigs (fire_rig.dart) on the cars. Each
// car is its exported .glb read back by engine3d; each fire is a rig
// rebuilt from its data as a game would: every card a billboard with its
// pivot on a point of the car, hidden where the car's body is nearer
// than it; the rig's light a point light on the body; its glow pool laid
// on the ground; its scorch multiplied into the body's vertex colours.
// Every seat is read from the car's file (its nodes' bounds and its
// extras), nothing from the creator.
//
//   MODE=engine   an engine fire under the bonnet (or the engine's cover)
//   MODE=electrical  under the dash, and behind the grille
//   MODE=gas      a jet out of the side at the tank, and out of the back
//   MODE=wreck    the car wrecked and fully ablaze
//   MODE=all      all four
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/car_fire_sheet_test.dart --dart-define=OUT=/some/dir \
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

const _bg = 0xFF8C8C90, _floor = 0xFF5E5E64;
const _nightBg = 0xFF1A1C28, _nightFloor = 0xFF24252C;
const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _mode = String.fromEnvironment('MODE', defaultValue: 'all');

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
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 2000));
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
Node _floorOf(int colour) => Node(
  name: 'floor',
  mesh: planeMesh(60, 60, split: 30),
  material: Surface(color: colour, lit: false, fogged: false),
  layer: -1,
);
final _floorNode = _floorOf(_floor), _nightFloorNode = _floorOf(_nightFloor);

/// A box in the file's axes.
class _Box {
  _Box(this.min, this.max);
  final Vector3 min, max;
  Vector3 get mid => (min + max) * 0.5;
  double get w => max.x - min.x;
  double get h => max.y - min.y;
  double get l => max.z - min.z;
}

/// A car read from its file.
class _Read {
  _Read(this.body, this.root, this.sw, this.json);
  final CarBody body;
  final Node root;
  final CarGlbSwitches sw;
  final Map<String, Object?> json;

  Map get extras => json['extras'] as Map;

  /// The bounds of every node called one of [names] (shown or not), or
  /// null when the file has none.
  _Box? box(List<String> names) {
    Vector3? lo, hi;
    void walk(Node n, Matrix4 parent, bool inside) {
      final world = parent * n.local;
      final take = inside || names.contains(n.name);
      final p = n.mesh?.positions;
      if (take && p != null) {
        for (var i = 0; i + 2 < p.length; i += 3) {
          final v = world.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
          lo = lo == null
              ? v.clone()
              : (lo!..setValues(
                  math.min(lo!.x, v.x),
                  math.min(lo!.y, v.y),
                  math.min(lo!.z, v.z),
                ));
          hi = hi == null
              ? v.clone()
              : (hi!..setValues(
                  math.max(hi!.x, v.x),
                  math.max(hi!.y, v.y),
                  math.max(hi!.z, v.z),
                ));
        }
      }
      for (final c in n.children) {
        walk(c, world, take);
      }
    }

    walk(root, Matrix4.identity(), false);
    return lo == null ? null : _Box(lo!, hi!);
  }

  /// Every vertex of the nodes called one of [names], the file's axes.
  List<Vector3> points(List<String> names) {
    final out = <Vector3>[];
    void walk(Node n, Matrix4 parent, bool inside) {
      final world = parent * n.local;
      final take = inside || names.contains(n.name);
      final p = n.mesh?.positions;
      if (take && p != null) {
        for (var i = 0; i + 2 < p.length; i += 3) {
          out.add(world.transformed3(Vector3(p[i], p[i + 1], p[i + 2])));
        }
      }
      for (final c in n.children) {
        walk(c, world, take);
      }
    }

    walk(root, Matrix4.identity(), false);
    return out;
  }

  /// The whole car's bounds (extras `bounds`).
  _Box get bounds {
    Vector3 v(String k) {
      final l = ((extras['bounds'] as Map)[k] as List).cast<num>();
      return Vector3(l[0].toDouble(), l[1].toDouble(), l[2].toDouble());
    }

    return _Box(v('min'), v('max'));
  }

  /// What covers the engine (extras `bay.shownWhenOpen`), and the engine
  /// bay under it.
  _Box? get engineCover {
    final id = (extras['bay'] as Map?)?['shownWhenOpen'] as String?;
    return id == null ? null : box([id]);
  }

  _Box? get engineBay {
    final id = (extras['bay'] as Map?)?['node'] as String?;
    return id == null ? null : box([id]);
  }

  /// [wheel]'s hub (extras `tyres.wheels`).
  Vector3 hub(String wheel) {
    final t = extras['tyres'] as Map;
    final h = (((t['wheels'] as Map)[wheel] as Map)['hub'] as List).cast<num>();
    return Vector3(h[0].toDouble(), h[1].toDouble(), h[2].toDouble());
  }

  /// The front seats' hips, between them (extras `gameData.seats`).
  Vector3 get cabinMid {
    final seats = ((extras['gameData'] as Map)['seats'] as List).cast<Map>();
    final front = [
      for (final s in seats)
        if (s['row'] == 0) (s['hip'] as List).cast<num>(),
    ];
    var sum = Vector3.zero();
    for (final h in front) {
      sum += Vector3(h[0].toDouble(), h[1].toDouble(), h[2].toDouble());
    }
    return sum / front.length.toDouble();
  }
}

Future<_Read> _read(CarDesign d) async {
  final glb = exportCarGlb(buildCarModel(d));
  final root = (await loadGltfModel(glb, name: d.name)).node;
  _blend(root);
  final body = carBodies.firstWhere((b) => b.id == d.parts['body']);
  return _Read(body, root, CarGlbSwitches(root, glb), glbJson(glb)!);
}

/// A seat of a rig on a car: its middle and its axes in the file's
/// (fire_rig.dart's seat space: x along it, y out of it, z forward or
/// outward).
class _Seat {
  _Seat(this.origin, this.x, this.y, this.z, {this.width = 1, this.length = 1});
  final Vector3 origin, x, y, z;
  final double width, length;
  Vector3 at(double a, double b, double c) => origin + x * a + y * b + z * c;
  Vector3 turn(List<double> d) => x * d[0] + y * d[1] + z * d[2];
}

final _up = Vector3(0, 1, 0);

/// One card of a rig set on a car.
class _Fire {
  _Fire(
    this.fx,
    this.at, {
    this.scale = 1,
    this.dir,
    this.frame = 5,
    this.ground = false,
    this.tint = 0xFFFFFFFF,
  });
  final vfx.VfxEffect fx;
  final Vector3 at;
  final double scale;
  final Vector3? dir;
  final int frame;
  final bool ground;
  final int tint;
}

/// Everything a cell shows on its car.
class _Setup {
  final fires = <_Fire>[];
  final lights = <PointLight>[];

  /// Each a middle, a radius, a strength and a colour.
  final scorches = <(Vector3, double, double, int)>[];

  /// [rig] rebuilt on [seat] at flipbook frame [frame].
  void add(vfx.FireRig rig, _Seat seat, {int frame = 5}) {
    for (final c in rig.cards) {
      fires.add(
        _Fire(
          _effects[c.effect]!,
          seat.at(c.x, c.y, c.z),
          scale: c.scale,
          frame: frame + c.frame,
          dir: c.facing == vfx.FireFacing.axis ? seat.turn(c.dir!) : null,
          ground: c.facing == vfx.FireFacing.ground,
          tint: c.tint ?? 0xFFFFFFFF,
        ),
      );
    }
    final l = rig.light;
    lights.add(
      PointLight(
        position: seat.at(l.x, l.y, l.z),
        color: l.colour,
        range: l.range,
        intensity: l.intensity * l.flicker[frame % l.flicker.length],
      ),
    );
    if (rig.scorch case final s?) {
      scorches.add((seat.at(s.x, s.y, s.z), s.radius, s.strength, s.colour));
    }
  }
}

final _effects = {
  for (final fx in [...vfx.fireEffects, ...vfx.firePartEffects]) fx.name: fx,
};
final _frames = <String, List<vfx.FxImage>>{};
vfx.FxImage _frame(vfx.VfxEffect fx, int k) =>
    (_frames[fx.name] ??= vfx.renderFrames(fx))[k % fx.frames];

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
    const RenderOptions(fog: false),
    width: w,
    height: h,
  );
  scene.root.children.clear();
  final bytes = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  return bytes!.buffer.asUint8List();
}

/// Hides (or shows again) what is see-through in [n], so a picture of it
/// holds only what hides a fire behind it.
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

/// Burns [scorches] into [car]'s vertex colours (each vertex goes toward
/// itself times the scorch's colour, full at its middle, none at its
/// radius) and adds [lights] to them (the file's light is baked in its
/// vertex colours, so a game adds a fire's light there too: the light's
/// colour times its strength, falling off to its range, more on faces
/// turned to it); at [night] the baked daylight is dimmed first. Returns
/// the meshes as they were, to put back.
Map<Node, Mesh> _relight(
  Node car,
  List<(Vector3, double, double, int)> scorches,
  List<PointLight> lights,
  bool night,
) {
  final kept = <Node, Mesh>{};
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
        for (final l in lights) {
          final to = l.position - p;
          final d = to.length;
          final fall = (1 - d / l.range).clamp(0.0, 1.0);
          final facing = d < 1e-6 ? 1.0 : math.max(0.0, nrm.dot(to) / d);
          // (By day the sun drowns most of it.)
          final k =
              l.intensity *
              fall *
              fall *
              (0.35 + 0.65 * facing) *
              (night ? 0.7 : 0.16);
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
}) async {
  final burnt = _relight(car, setup.scorches, setup.lights, night);
  final cam = _camera(from, target, fov);
  final out = await _shot(
    [night ? _nightFloorNode : _floorNode, car],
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

  final order = [...setup.fires]
    ..sort((a, b) => project(b.at).$3.compareTo(project(a.at).$3));
  // (The glow pools first: they lie under everything.)
  for (final f in order.where((f) => f.ground)) {
    final img = _frame(f.fx, f.frame);
    final n = img.width;
    final half = f.fx.billboardMetres * f.scale / 2;
    // (By day the pool is all but drowned out: drawn at 0.4.)
    final day = night ? 1.0 : 0.4;
    final tr = (f.tint >> 16 & 0xFF) / 255 * day;
    final tg = (f.tint >> 8 & 0xFF) / 255 * day;
    final tb = (f.tint & 0xFF) / 255 * day;
    for (var yy = 0; yy < h; yy++) {
      for (var xx = 0; xx < w; xx++) {
        // (The ray through this pixel, down to the ground.)
        final d =
            back.transformed3(
              Vector3(
                (xx + 0.5 - w / 2) / focal,
                -(yy + 0.5 - h / 2) / focal,
                -1,
              ),
            ) -
            from;
        if (d.y >= -1e-6) continue;
        final t = -from.y / d.y;
        final gx = from.x + d.x * t - f.at.x, gz = from.z + d.z * t - f.at.z;
        if (gx.abs() >= half || gz.abs() >= half) continue;
        final o = (yy * w + xx) * 4;
        if (isCar(o)) continue;
        final s =
            (((gz / half + 1) / 2 * n).floor().clamp(0, n - 1) * n +
                ((gx / half + 1) / 2 * n).floor().clamp(0, n - 1)) *
            4;
        final a = img.rgba[s + 3] / 255;
        if (a == 0) continue;
        out[o] = math.min(255, out[o] + (img.rgba[s] * a * tr).round());
        out[o + 1] = math.min(
          255,
          out[o + 1] + (img.rgba[s + 1] * a * tg).round(),
        );
        out[o + 2] = math.min(
          255,
          out[o + 2] + (img.rgba[s + 2] * a * tb).round(),
        );
      }
    }
  }
  for (final f in order.where((f) => !f.ground)) {
    final (sx, sy, depth) = project(f.at);
    if (depth <= 0.3) continue;
    // (The car cut away up to the card: where that differs from the
    // whole car, the car is nearer than the card and hides it.)
    final behind = cuts[(depth * 25).round()] ??= await _shot(
      [car],
      _camera(from, target, fov, near: depth),
      w,
      h,
      night: night,
    );
    final img = _frame(f.fx, f.frame);
    final n = img.width;
    // Screen pixels a frame texel covers.
    final px = f.fx.billboardMetres * f.scale * focal / depth / n;
    var turn = 0.0, squash = 1.0;
    if (f.dir case final dir?) {
      final (ax, ay, _) = project(f.at + dir.normalized() * 0.5);
      turn =
          math.atan2(-(ay - sy), ax - sx) -
          (f.fx.aimDegrees ?? 90) * math.pi / 180;
      // (Turned about its aim, it shortens as it points at the camera.)
      final toCam = (from - f.at).normalized();
      final along = toCam.dot(dir.normalized());
      squash = math.max(0.12, math.sqrt(1 - along * along));
    }
    final ct = math.cos(turn), st = math.sin(turn);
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
        final u = (dx * ct + dy * st) / px + f.fx.pivotX * n;
        final v = f.fx.pivotY * n - (-dx * st + dy * ct) / px / squash;
        if (u < 0 || v < 0 || u >= n || v >= n) continue;
        final s = (v.floor() * n + u.floor()) * 4;
        final a = img.rgba[s + 3] / 255;
        if (a == 0) continue;
        final o = (yy * w + xx) * 4;
        var hidden = false;
        for (var k = 0; k < 3; k++) {
          if ((whole[o + k] - behind[o + k]).abs() > 10) hidden = true;
        }
        if (hidden) continue;
        for (var k = 0; k < 3; k++) {
          out[o + k] = (img.rgba[s + k] * a + out[o + k] * (1 - a)).round();
        }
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

/// [body] as a new car of it starts, painted (a different colourway on
/// each body).
CarDesign _design(String b) {
  final ways = CarKit.colorwaysFor(b);
  final i = carBodies.indexWhere((x) => x.id == b);
  return CarKit.repair(
    ways[i % ways.length].applyTo(
      CarKit.repair(CarDesign(name: b, parts: {'body': b})),
    ),
  );
}

/// A column of a sheet: its heading, what is on the car, where the
/// camera stands (a direction from the car; the file's nose is +Z, its
/// right side -X), and whether it is night.
typedef _Column = (
  String title,
  _Setup Function(_Read car) setup,
  Vector3 from,
  bool night,
);

// ---- The seats, all from the car's file ----

/// Whether the engine is shut in under the roof (a cab-over van): what
/// covers it lies under the node `roof`.
bool _engineUnderRoof(_Read r) {
  final c = r.engineCover ?? r.engineBay;
  final roof = r.box(['roof']);
  if (c == null || roof == null) return false;
  return c.mid.z > roof.min.z && c.mid.z < roof.max.z && c.max.y < roof.min.y;
}

/// The panel over the engine (the node extras.bay.shownWhenOpen names):
/// its middle, its slope from its back edge to its front edge.
_Seat _engineSeat(_Read r) {
  final id = (r.extras['bay'] as Map?)?['shownWhenOpen'] as String?;
  final c = r.engineCover ?? r.engineBay ?? r.bounds;
  final pts = id == null ? <Vector3>[] : r.points([id]);
  double edge(bool front) {
    final ys = [
      for (final p in pts)
        if (front ? p.z > c.max.z - c.l * 0.2 : p.z < c.min.z + c.l * 0.2) p.y,
    ]..sort();
    // (The panel's skin, not the lip folded under it.)
    return ys.isEmpty ? c.max.y : ys[(ys.length * 0.8).floor()];
  }

  final yf = edge(true), yb = edge(false);
  final fwd = Vector3(0, yf - yb, c.l * 0.8).normalized();
  final right = Vector3(1, 0, 0);
  return _Seat(
    Vector3(c.mid.x, (yf + yb) / 2, c.mid.z),
    right,
    fwd.cross(right).normalized(),
    fwd,
    width: c.w * 0.92,
    length: c.l * 0.92,
  );
}

/// The foot of the body on one side ([side] -1 right, 1 left) between
/// [z0] and [z1]: flames come up from under the car there.
_Seat _sillSeat(_Read r, int side, double z0, double z1) {
  final sill = r.box(['sill.right', 'sill.left']);
  final y = sill?.min.y ?? r.hub('front.right').y * 0.6;
  final b = r.bounds;
  return _Seat(
    Vector3(side < 0 ? b.min.x + 0.03 : b.max.x - 0.03, y, (z0 + z1) / 2),
    Vector3(0, 0, 1),
    _up,
    Vector3(side.toDouble(), 0, 0),
    width: (z1 - z0).abs(),
  );
}

/// Over the top of a tyre, in its arch (extras.tyres: hub and radius).
_Seat _archSeat(_Read r, String wheel) {
  final hub = r.hub(wheel);
  final t = ((r.extras['tyres'] as Map)['wheels'] as Map)[wheel] as Map;
  final radius = ((t['radius'] as Map)['good'] as num).toDouble();
  final side = hub.x < 0 ? -1.0 : 1.0;
  return _Seat(
    Vector3(hub.x + side * 0.1, hub.y + radius * 0.85, hub.z),
    Vector3(0, 0, 1),
    _up,
    Vector3(side, 0, 0),
    width: radius * 1.8,
  );
}

/// The sill of a window (a `glass.*` node): along its bottom edge,
/// outward from the cabin.
_Seat? _windowSeat(_Read r, String glass) {
  final g = r.box([glass]);
  if (g == null) return null;
  final b = r.bounds;
  if (g.w > g.l) {
    // (Across the car: the windscreen or the back window; its foot is
    // its outer end.)
    final out = g.mid.z > 0 ? 1.0 : -1.0;
    return _Seat(
      Vector3(
        g.mid.x,
        g.min.y + 0.03,
        out > 0 ? g.max.z - 0.05 : g.min.z + 0.05,
      ),
      Vector3(1, 0, 0),
      _up,
      Vector3(0, 0, out),
      width: g.w * 0.85,
      length: g.h,
    );
  }
  final out = g.mid.x > b.mid.x ? 1.0 : -1.0;
  return _Seat(
    Vector3(out > 0 ? g.max.x : g.min.x, g.min.y + 0.03, g.mid.z),
    Vector3(0, 0, 1),
    _up,
    Vector3(out, 0, 0),
    width: g.l * 0.85,
    length: g.h,
  );
}

const _windows = [
  'glass.windscreen',
  'glass.door.right',
  'glass.door.left',
  'glass.quarter.right',
  'glass.quarter.left',
  'glass.hatch',
];

_Seat _axes(Vector3 origin) =>
    _Seat(origin, Vector3(1, 0, 0), _up, Vector3(0, 0, 1));

/// The dash (its node), low down in the middle: where wiring burns.
_Seat _dashSeat(_Read r) {
  final d = r.box(['dash']) ?? r.bounds;
  return _axes(Vector3(d.mid.x, d.min.y + d.h * 0.35, d.mid.z));
}

/// The grille (its node): along its foot, outward.
_Seat _grilleSeat(_Read r) {
  final g = r.box(['grille']);
  final b = r.bounds;
  return _Seat(
    g == null
        ? Vector3(0, b.h * 0.3, b.max.z)
        : Vector3(g.mid.x, g.min.y, g.max.z),
    Vector3(1, 0, 0),
    _up,
    Vector3(0, 0, 1),
    width: g?.w ?? 0.6,
  );
}

/// A leak at the fuel tank (the node `chassis.tank`): at the edge of the
/// body on its right side pointing out, or at the back pointing back.
_Seat _tankSeat(_Read r, {required bool back}) {
  final t = r.box(['chassis.tank']) ?? r.bounds;
  final z = (back ? Vector3(0, 0.22, -1) : Vector3(-1, 0.22, 0)).normalized();
  final x = _up.cross(z).normalized();
  return _Seat(
    back
        ? Vector3(t.mid.x, t.mid.y, r.bounds.min.z + 0.06)
        : Vector3(r.bounds.min.x + 0.06, t.mid.y, t.mid.z),
    x,
    z.cross(x).normalized(),
    z,
  );
}

/// An engine fire of [size] on [r]: under its panel; shut in under a
/// roof, along the foot of the body either side of the engine instead.
void _engineFire(_Setup s, _Read r, String size, {int frame = 5}) {
  if (!_engineUnderRoof(r)) {
    final seat = _engineSeat(r);
    s.add(
      vfx.fireRigPanel('engine', size, width: seat.width, length: seat.length),
      seat,
      frame: frame,
    );
    return;
  }
  final c = r.engineCover ?? r.engineBay ?? r.bounds;
  for (final side in [-1, 1]) {
    final seat = _sillSeat(r, side, c.min.z - 0.15, c.max.z + 0.15);
    s.add(
      vfx.fireRigLine('engine', size, width: seat.width, depth: 0.4),
      seat,
      frame: frame + side,
    );
  }
}

Future<void> _sheet(
  String file,
  String title,
  String note,
  List<_Column> columns, {
  void Function(_Read car)? prepare,
  double lift = 1.25,
  double span = 5.2,
}) async {
  const cw = 440, ch = 380;
  const head = 84.0, label = 20.0, left = 96.0;
  final w = left + cw * columns.length, h = head + _bodies.length * ch;
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  c.drawRect(
    ui.Rect.fromLTWH(0, 0, w, h),
    ui.Paint()..color = const ui.Color(0xFF3A3A40),
  );
  _text(c, title, 12, 8, size: 18);
  _text(c, note, 12, 36);
  for (final (k, col) in columns.indexed) {
    _text(c, col.$1, left + k * cw + 8, head - label);
  }
  for (final (row, id) in _bodies.indexed) {
    final r = await _read(_design(id));
    prepare?.call(r);
    _text(c, r.body.label, 8, head + row * ch + ch / 2);
    for (final (k, col) in columns.indexed) {
      final aim = Vector3(0, lift, 0);
      final far = span / 2 / math.tan(7 * math.pi / 180);
      await _draw(
        c,
        r.root,
        col.$2(r),
        left + k * cw,
        head + row * ch.toDouble(),
        cw - 2,
        ch - 2,
        from: aim + col.$3.normalized() * far,
        target: aim,
        night: col.$4,
      );
    }
  }
  await _save(rec, w, h, file);
}

final _frontRight = Vector3(-1, 0.32, 1);
final _frontLow = Vector3(0.1, 0.05, 1);
final _side = Vector3(-1, 0.1, 0.05);
final _rearRight = Vector3(-1, 0.32, -1);
final _rearLow = Vector3(0.1, 0.06, -1);
final _high = Vector3(-0.7, 1.1, 0.8);

const _how =
    'Each fire is a rig (vfx_kit fire_rig.dart) rebuilt from its data: '
    'many small cards on points of the car, each hidden where the body is '
    'nearer; its light added to the body\'s vertex colours; a glow pool on '
    'the ground (at 0.4 by day); the body scorched in its vertex colours.';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    await _fonts();
  });
  bool on(String m) => _mode == 'all' || _mode == m;

  test('car fires: engine', skip: !on('engine'), () async {
    _Column col(
      String size,
      Vector3 from,
      String where, {
      bool night = false,
    }) => (
      '$size, $where${night ? ', night' : ''}',
      (r) => _Setup().._engine(r, size),
      from,
      night,
    );
    await _sheet(
      'car_fire_engine.png',
      'Engine fire on the cars',
      '$_how Seat: the panel the car\'s extras.bay.shownWhenOpen names '
          '(fireRigPanel, its width and length); engine shut in under a '
          'roof (van): the foot of the body either side (fireRigLine).',
      [
        col('smoulder', _frontRight, 'front right'),
        col('small', _frontRight, 'front right'),
        col('medium', _frontRight, 'front right'),
        col('medium', _frontLow, 'front on, low'),
        col('medium', _side, 'right side'),
        col('ablaze', _high, 'from above'),
        col('ablaze', _frontRight, 'front right', night: true),
      ],
    );
  });

  test('car fires: electrical', skip: !on('electrical'), () async {
    _Column dash(
      String size,
      Vector3 from,
      String where, {
      bool night = false,
    }) => (
      'dash: $size, $where${night ? ', night' : ''}',
      (r) => _Setup()..add(vfx.fireRigPoint('electrical', size), _dashSeat(r)),
      from,
      night,
    );
    _Column grille(String size, Vector3 from, String where) => (
      'grille: $size, $where',
      (r) {
        final seat = _grilleSeat(r);
        return _Setup()..add(
          vfx.fireRigLine('electrical', size, width: seat.width, depth: 0.25),
          seat,
        );
      },
      from,
      false,
    );
    await _sheet(
      'car_fire_electrical.png',
      'Electrical fire on the cars',
      '$_how Dash: fireRigPoint low in the node `dash`, seen through the '
          'glass. Grille: fireRigLine along the foot of the node `grille`.',
      [
        dash('smoulder', _frontRight, 'front right'),
        dash('small', _frontRight, 'front right'),
        dash('medium', _frontLow, 'front on, low'),
        dash('small', _frontRight, 'front right', night: true),
        grille('small', _frontRight, 'front right'),
        grille('medium', _frontLow, 'front on, low'),
        grille('medium', _side, 'right side'),
      ],
      lift: 0.9,
      span: 3.9,
    );
  });

  test('car fires: gas', skip: !on('gas'), () async {
    _Column jet(
      String size,
      bool back,
      Vector3 from,
      String where, {
      bool night = false,
    }) => (
      '$size, $where${night ? ', night' : ''}',
      (r) => _Setup()..add(vfx.fireRigJet(size), _tankSeat(r, back: back)),
      from,
      night,
    );
    await _sheet(
      'car_fire_gas.png',
      'Gas jet on the cars',
      '$_how Seat: at the tank (the node `chassis.tank`), pointing out of '
          'the right side or out of the back (fireRigJet: the jet card '
          'turned about its aim, balls of flame along it).',
      [
        jet('small', false, _rearRight, 'side leak, back right'),
        jet('medium', false, _rearRight, 'side leak, back right'),
        jet('medium', false, _side, 'side leak, pointing at the camera'),
        jet('medium', true, _side, 'back leak, right side'),
        jet('medium', true, _rearLow, 'back leak, pointing at the camera'),
        jet('ablaze', true, _rearRight, 'back leak, back right', night: true),
      ],
      lift: 0.8,
      span: 6,
    );
  });

  test('car fires: wreck', skip: !on('wreck'), () async {
    _Setup setup(_Read r) {
      final s = _Setup().._engine(r, 'ablaze', frame: 3);
      // (Out of every broken window, the cabin alight behind them.)
      for (final (i, g) in _windows.indexed) {
        final seat = _windowSeat(r, g);
        if (seat == null) continue;
        s.add(
          vfx.fireRigLine('wood', 'medium', width: seat.width, depth: 0.45),
          seat,
          frame: 2 + i * 3,
        );
      }
      // (The tyres burning in their arches.)
      for (final (i, w) in r.sw.tyreWheels.indexed) {
        final seat = _archSeat(r, w);
        s.add(
          vfx.fireRigLine('engine', 'small', width: seat.width, depth: 0.2),
          seat,
          frame: 7 + i * 5,
        );
      }
      // (The whole shell burnt.)
      final b = r.bounds;
      s.scorches.add((Vector3(0, b.h * 0.6, 0), b.l * 0.75, 0.8, 0xFF2A2522));
      return s;
    }

    _Column col(String where, Vector3 from, {bool night = false}) =>
        ('$where${night ? ', night' : ''}', setup, from, night);
    await _sheet(
      'car_fire_wreck.png',
      'A wreck fully ablaze',
      '$_how Every damage part wrecked, every tyre flat. Engine: '
          'fireRigPanel ablaze. Every window (the `glass.*` nodes): '
          'fireRigLine wood medium along its sill. Every wheel arch: '
          'fireRigLine engine small over the tyre.',
      [
        col('front right', _frontRight),
        col('front on, low', _frontLow),
        col('right side', _side),
        col('back right', _rearRight),
        col('from above', _high),
        col('front right', _frontRight, night: true),
      ],
      prepare: (r) {
        r.sw.damage = {
          for (final p in r.sw.damageParts) p: DamageStage.wrecked,
        };
        r.sw.tyres = {for (final w in r.sw.tyreWheels) w: TyreState.flat};
        r.sw.settleOnTyres();
      },
      lift: 1.5,
      span: 6.4,
    );
  });
}

extension on _Setup {
  void _engine(_Read r, String size, {int frame = 5}) =>
      _engineFire(this, r, size, frame: frame);
}
