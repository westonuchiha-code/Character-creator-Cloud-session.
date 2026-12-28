// Car mood GIFs (an experiment, to find the feel): a car acting a mood
// with nothing but what a car has: its body on its springs, its wheels,
// its lamps, its doors and lids, its exhaust.
//   happy.gif, attack.gif, hurt.gif, poisoned.gif, asleep.gif,
//   knocked_out.gif   one car each, 480 x 360, 20 frames a second, looping
//   strip_<mood>.png  every few frames side by side, to read the acting
//
// What is only here, not in the cars:
// - the body moving on its springs: the car's pieces that are not wheels
//   are put under one node, raised, pitched and rolled; each wheel stays
//   on the ground until the body has risen past its travel, then hangs
//   from it. How deep each wheel goes into its arch is checked against
//   car_kit's wheelRoom and printed;
// - each front wheel turned on its own (toe in, toe out);
// - the whole car tipped over as one piece (the knock-out);
// - the ground shadow, the lamps' glow (a soft disc over each lit lamp
//   that faces the camera) and the sleeper's bubble, all drawn flat;
// - the smoke, sparks, bubbles and stars are vfx_kit's flipbooks, drawn
//   as cards at their place in the scene.
// The light baked into the car's colours is not baked again as the body
// moves (it is right for a car standing level).
//
// Run: flutter test tool/car_moods_gif_test.dart
//        --enable-impeller --enable-flutter-gpu --dart-define=OUT=<dir>
//      (ACTS=happy,asleep to choose; STRIPS=<dir> for the strips.)
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/acts/acts.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:skid_kit/skid_kit.dart' as skid;
import 'package:vfx_kit/vfx_kit.dart' as vfx;

part 'car_moods_glass.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _strips = String.fromEnvironment('STRIPS', defaultValue: '');
const _acts = String.fromEnvironment('ACTS', defaultValue: '');
const _fps = actRate;
const _w = 480, _h = 360;
const _floor = 0xFF7E7C8A, _line = 0xFF6E6C7A;
const _key = 0xFFFF00FF;
const _look = RenderOptions(lowRes: 0, wobble: false, fog: false);
const _fov = 14.0;

// ---------------------------------------------------------------- timing

// ------------------------------------------------------------------- rig

/// An effect that lies on the ground ([vfx.VfxEffect.flat]): its picture
/// laid down round [at], in perspective.
void _drawFlat(
  ui.Canvas canvas,
  Fx f,
  ui.Image card,
  Vector3 at,
  (double, double, double) Function(Vector3) project,
) {
  const n = 12;
  final side = f.fx.frameMetres * f.scale;
  final on = <ui.Offset>[], of = <ui.Offset>[];
  for (var j = 0; j <= n; j++) {
    for (var i = 0; i <= n; i++) {
      final (x, y, _) = project(
        at +
            Vector3(
              (i / n - f.fx.framePivotX) * side,
              0,
              (j / n - f.fx.framePivotY) * side,
            ),
      );
      on.add(ui.Offset(x, y));
      of.add(ui.Offset(i / n * card.width, j / n * card.height));
    }
  }
  canvas.drawVertices(
    ui.Vertices(
      ui.VertexMode.triangles,
      on,
      textureCoordinates: of,
      indices: [
        for (var j = 0; j < n; j++)
          for (var i = 0; i < n; i++)
            for (final (a, b) in const [
              (0, 0),
              (1, 0),
              (1, 1),
              (0, 0),
              (1, 1),
              (0, 1),
            ])
              (j + b) * (n + 1) + i + a,
      ],
    ),
    ui.BlendMode.srcOver,
    ui.Paint()
      ..shader = ui.ImageShader(
        card,
        ui.TileMode.clamp,
        ui.TileMode.clamp,
        Matrix4.identity().storage,
        filterQuality: ui.FilterQuality.none,
      )
      ..blendMode = f.fx.blend == vfx.BlendMode.additive
          ? ui.BlendMode.plus
          : ui.BlendMode.srcOver
      ..colorFilter = ui.ColorFilter.mode(
        ui.Color(f.tint),
        ui.BlendMode.modulate,
      ),
  );
}

Mesh _flat(List<(double, double)> pts, {double y = 0}) {
  // A fan round the middle of [pts] (x, z), facing up.
  final n = pts.length;
  final pos = Float32List((n + 1) * 3), nor = Float32List((n + 1) * 3);
  final ix = Uint32List(n * 3);
  var mx = 0.0, mz = 0.0;
  for (final (x, z) in pts) {
    mx += x / n;
    mz += z / n;
  }
  pos[0] = mx;
  pos[2] = mz;
  for (var i = 0; i <= n; i++) {
    nor[i * 3 + 1] = 1;
    pos[i * 3 + 1] = y;
  }
  for (var i = 0; i < n; i++) {
    pos[(i + 1) * 3] = pts[i].$1;
    pos[(i + 1) * 3 + 2] = pts[i].$2;
    ix[i * 3] = 0;
    ix[i * 3 + 1] = 1 + (i + 1) % n;
    ix[i * 3 + 2] = 1 + i;
  }
  return Mesh(
    positions: pos,
    normals: nor,
    uvs: Float32List((n + 1) * 2),
    indices: ix,
  );
}

/// [v] turned by [q], the way a node with that rotation turns its
/// children.
Vector3 _turn(Quaternion q, Vector3 v) => q.asRotationMatrix().transformed(v);

int _mix(int a, int b, double k) {
  int ch(int s) =>
      (((a >> s) & 0xFF) + (((b >> s) & 0xFF) - ((a >> s) & 0xFF)) * k).round();
  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// A car set up to act: its body under one node on its springs, its
/// wheels on the ground.
class Rig {
  Rig(this.car) {
    final m = car.model;
    final byName = <String, Node>{};
    final parentOf = <Node, Node>{};
    void walk(Node n) {
      byName[n.name] = n;
      for (final c in n.children) {
        parentOf[c] = n;
        walk(c);
      }
    }

    walk(car.root);
    // (What stands on the ground: the wheels and what turns or stays
    // with them. Everything else is the body.)
    final grounded = <Node>{};
    final wheelPieces = <CarPiece>[];
    for (final p in m.pieces) {
      final n = byName[p.name];
      if (n == null) continue;
      if (p.wheel || p.unsprung || p.kingpin != null || p.ground) {
        grounded.add(n);
        if (!p.ground) _corners.add(_Corner(p, n, stance));
        if (p.wheel) wheelPieces.add(p);
      }
    }
    final hubs = [for (final p in wheelPieces) p.position];
    xF = hubs.map((h) => h.x).reduce(math.max);
    xR = hubs.map((h) => h.x).reduce(math.min);
    track = hubs.map((h) => h.z.abs()).reduce(math.max) * 2;
    final parent =
        car.root.children.length == 1 &&
            car.root.children.first.name == 'car.lean'
        ? car.root.children.first
        : car.root;
    for (final n in [...parent.children]) {
      if (grounded.contains(n)) continue;
      parent.children.remove(n);
      sprung.add(n);
    }
    parent.add(sprung);
    room = [for (final c in stance.corners) c.room].reduce(math.min);
    // Points of the car the effects start from.
    final b = m.body;
    for (final MapEntry(key: name, value: at) in stance.points.entries) {
      points[name] = sprung.add(Node(name: 'point.$name', position: at));
    }
    for (final p in m.pieces) {
      final l = p.lamp, n = byName[p.name];
      if (l == null || n == null || p.mesh.positions.isEmpty) continue;
      if (!const {
        LampKind.head,
        LampKind.high,
        LampKind.indicator,
        LampKind.tail,
        LampKind.reverse,
        LampKind.fog,
      }.contains(l.kind)) {
        continue;
      }
      final ps = p.mesh.positions;
      final mid = Vector3.zero();
      for (var i = 0; i + 2 < ps.length; i += 3) {
        mid.add(Vector3(ps[i], ps[i + 1], ps[i + 2]));
      }
      mid.scale(3 / ps.length);
      lamps.add((
        l,
        n.add(Node(name: 'point.${p.name}', position: mid)),
        p.position.x + mid.x > 0,
      ));
    }
    // Each side's pop-up lamp pieces.
    for (final p in m.pieces) {
      final n = byName[p.name];
      if (n == null || !(p.mover?.startsWith('wink.') ?? false)) continue;
      _lids.add((n, p.mover == lampWinkId(CarSide.right)));
    }
    // Its eyes, from the nose: the middle of each side's head lamps.
    for (final z in const [-1.0, 1.0]) {
      final sum = Vector3.zero();
      var n = 0;
      for (final p in m.pieces) {
        if (p.lamp?.kind != LampKind.head || p.position.x < 0) continue;
        final ps = p.mesh.positions;
        for (var i = 0; i + 2 < ps.length; i += 3) {
          final v = p.position + Vector3(ps[i], ps[i + 1], ps[i + 2]);
          if (v.z * z <= 0) continue;
          sum.add(v);
          n++;
        }
      }
      eyes[z] = n == 0
          ? Vector3(0, 0.1, z * b.width * 0.32)
          : sum / n.toDouble() - Vector3(b.length / 2, 0.5, 0);
    }
    stage.add(car.root);
    // The shadow on the ground under it.
    List<(double, double)> blob(double k) => [
      for (var i = 0; i < 28; i++)
        () {
          final a = i / 28 * 2 * math.pi;
          final c = math.cos(a), s = math.sin(a);
          double sq(double v) => v.sign * math.pow(v.abs(), 0.55);
          return (
            sq(c) * b.length / 2 * 1.0 * k,
            sq(s) * b.width / 2 * 1.04 * k,
          );
        }(),
    ];
    for (final (i, k) in [1.1, 0.98, 0.84].indexed) {
      shadow.add(
        Node(
          name: 'shadow.$i',
          mesh: _flat(blob(k), y: 0.002 + i * 0.001),
          material: Surface(
            color: _mix(_floor, 0xFF1C1C26, 0.28 + i * 0.2),
            lit: false,
            fogged: false,
            doubleSided: true,
          ),
          layer: -1,
        ),
      );
    }
  }

  final Car car;

  /// The pop-up lamps' one lid, and each piece on it: where it is on the
  /// lid, and whether it is the right one's.
  final _lids = <(Node, bool)>[];

  /// How the whole car is turned on the ground, as posed.
  Quaternion turned = Quaternion.identity();

  /// The ground under its middle, as posed.
  Vector3 where = Vector3.zero();

  /// Each lamp that shines: what it is, a point at its middle, and
  /// whether it faces forward.
  final lamps = <(CarLamp, Node, bool)>[];
  final stage = Node(name: 'stage');
  final sprung = Node(name: 'sprung');
  final shadow = Node(name: 'shadow');
  final points = <String, Node>{};
  final eyes = <double, Vector3>{};
  late final screen = _Screen(car.model);

  /// Where its parts are for a pose.
  late final stance = CarStance(car.model);
  final _corners = <_Corner>[];
  late final double xF, xR, track, room;

  void apply(Pose p) {
    final now = stance.of(p);
    turned = Quaternion.axisAngle(Vector3(0, 1, 0), p.yaw);
    where = Vector3(p.x, 0, p.z);
    stage
      ..position = now.at
      ..rotation = now.turn;
    sprung
      ..position = now.bodyAt
      ..rotation = now.bodyTurn;
    shadow
      ..position = where
      ..rotation = turned;
    final body = car.model.body;
    final si = math.sin(p.tip).abs(), co = math.cos(p.tip).abs();
    final high = math.max(0.0, (p.front + p.rear) / 2) + p.y;
    final double small = 1 - math.min(0.2, high * 0.3);
    shadow.scale = Vector3(
      small,
      1,
      small * (body.width * co + body.height * si) / body.width,
    );
    for (final cn in _corners) {
      final c = now.corners[cn.at];
      cn.node
        ..position =
            c.at + _turn(c.steer, cn.piece.position - stance.corners[cn.at].hub)
        ..rotation = cn.piece.wheel
            ? c.steer * Quaternion.axisAngle(cn.piece.axle, c.spin)
            : c.steer;
    }
    car.pose = CarPose(now.open, p.lights);
    // (Its blush: the fog lamps' own lenses, lit pink.)
    for (final (lamp, point, _) in lamps) {
      if (lamp.kind != LampKind.fog) continue;
      final lens = _lensOf(point);
      final own = _lenses[lens] ??= lens.material!;
      if (p.blush <= 0) {
        lens.material = p.lights.fogs ? lens.material : own;
        continue;
      }
      lens.material = Surface(
        color: _mix(0xFFFFFFFF, 0xFFFF5C94, p.blush.clamp(0.0, 1.0)),
        texture: own.texture,
        lit: false,
      );
    }
  }

  Node _lensOf(Node point) {
    late Node lens;
    car.root.visit(Matrix4.identity(), (n, _) {
      if (n.children.contains(point)) lens = n;
    });
    return lens;
  }

  /// The fog lamps' lenses as they are unlit.
  final _lenses = <Node, Surface>{};

  /// Where the point [name] of the car is in the scene, as posed.
  Vector3 at(String name, [Vector3? off]) {
    if (name == 'ground') {
      // (Under the car's middle, whichever way up it is.)
      return where + _turn(turned, off ?? Vector3.zero());
    }
    var out = Vector3.zero();
    final want = points[name]!;
    stage.visit(Matrix4.identity(), (n, world) {
      if (identical(n, want)) {
        out = world.transformed3(Vector3.zero());
      }
    });
    if (off != null) {
      // (Offsets are along the car as it stands on the ground.)
      out += _turn(turned, off);
    }
    return out;
  }
}

extension on Node {
  /// How far up the lid is that this lamp's point is on (1: on none).
  double parentLid(Rig rig, Pose p) {
    for (final (n, isRight) in rig._lids) {
      if (identical(n, this) || n.children.contains(this)) {
        return (isRight ? p.lidR : p.lidL) ?? 1;
      }
    }
    return 1;
  }
}

class _Corner {
  _Corner(this.piece, this.node, CarStance s)
    : at = s.corners.indexWhere(
        (c) => c.wheel == CarStance.cornerOf(piece.name),
      );
  final CarPiece piece;
  final Node node;

  /// Its corner in the stance.
  final int at;
}

final _all = <Act>[...feelingActs, ...battleActs];

// --------------------------------------------------------------- drawing

final _renderer = GpuRenderer();

Node _ground() {
  final n = Node(name: 'ground');
  n.add(
    Node(
      name: 'floor',
      mesh: planeMesh(60, 60, split: 30),
      material: Surface(color: _floor, lit: false, fogged: false),
      layer: -3,
    ),
  );
  // Seams a metre and a half apart: the car's travel reads against them.
  final seam = Surface(
    color: _line,
    lit: false,
    fogged: false,
    doubleSided: true,
  );
  for (var i = -8; i <= 8; i++) {
    final a = i * 1.5 + 0.75;
    for (final across in [false, true]) {
      const half = 0.012, far = 14.0;
      n.add(
        Node(
          name: 'seam',
          mesh: _flat([
            across ? (-far, a - half) : (a - half, -far),
            across ? (far, a - half) : (a + half, -far),
            across ? (far, a + half) : (a + half, far),
            across ? (-far, a + half) : (a - half, far),
          ], y: 0.001),
          material: seam,
          layer: -2,
        ),
      );
    }
  }
  return n;
}

final _groundNode = _ground();

Future<Uint8List> _shot(
  List<Node> nodes,
  Camera cam, {
  int sky = _floor,
}) async {
  final scene = Scene(
    sky: sky,
    fogNear: 150,
    fogFar: 200,
    ambient: 0xFF9098A0,
    sunDirection: Vector3(-0.5, -1, -0.45),
  );
  for (final n in nodes) {
    scene.root.add(n);
  }
  final image = await _renderer.renderImage(
    scene,
    cam,
    _look,
    width: _w,
    height: _h,
  );
  scene.root.children.clear();
  return (await image.toByteData())!.buffer.asUint8List();
}

final _cards = <(String, int), ui.Image>{};
final _books = <String, List<vfx.FxImage>>{};

/// Frame [k] of [fx] as a picture (premultiplied, as the canvas wants).
Future<ui.Image> _card(vfx.VfxEffect fx, int k) async {
  if (_cards[(fx.name, k)] case final c?) return c;
  final f = (_books[fx.name] ??= vfx.renderFrames(fx, size: 96, room: true))[k];
  final px = Uint32List(f.width * f.height);
  for (var i = 0; i < px.length; i++) {
    final a = f.rgba[i * 4 + 3];
    int pm(int c) => (c * a + 127) ~/ 255;
    px[i] =
        a << 24 |
        pm(f.rgba[i * 4]) << 16 |
        pm(f.rgba[i * 4 + 1]) << 8 |
        pm(f.rgba[i * 4 + 2]);
  }
  return _cards[(fx.name, k)] = await imageFromArgb(px, f.width, f.height);
}

final _emotes = <(String, int), ui.Image>{};

/// The emote [name], as far up as [k] (0..1) says.
Future<ui.Image> _emote(String name, double k) async {
  final frame = k > 0.9
      ? 3
      : k > 0.55
      ? 1
      : 0;
  if (_emotes[(name, frame)] case final c?) return c;
  const n = vfx.emoteSize;
  final sheet = vfx.emoteSheet(vfx.emoteSprite(name));
  final px = Uint32List(n * n);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final i = (y * sheet.width + frame * n + x) * 4, a = sheet.rgba[i + 3];
      int pm(int c) => (c * a + 127) ~/ 255;
      px[y * n + x] =
          a << 24 |
          pm(sheet.rgba[i]) << 16 |
          pm(sheet.rgba[i + 1]) << 8 |
          pm(sheet.rgba[i + 2]);
    }
  }
  return _emotes[(name, frame)] = await imageFromArgb(px, n, n);
}

Future<ui.Image> _toImage(Uint8List rgba) async {
  final px = Uint32List(_w * _h);
  for (var i = 0; i < px.length; i++) {
    final a = rgba[i * 4 + 3];
    int pm(int c) => (c * a + 127) ~/ 255;
    px[i] =
        a << 24 |
        pm(rgba[i * 4]) << 16 |
        pm(rgba[i * 4 + 1]) << 8 |
        pm(rgba[i * 4 + 2]);
  }
  return imageFromArgb(px, _w, _h);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    Directory(_out).createSync(recursive: true);
    if (_strips.isNotEmpty) Directory(_strips).createSync(recursive: true);
  });

  test('car mood GIFs', () async {
    final want = _acts.isEmpty ? null : _acts.split(',');
    final rigs = <String, Rig>{};
    for (final act in _all) {
      if (want != null && !want.contains(act.name)) continue;
      final rig = rigs['${act.body} ${act.parts}'] ??= Rig(
        await instantiateCar(
          buildCarModel(
            CarKit.repair(
              CarDesign(
                name: act.body,
                parts: {'body': act.body, ...act.parts},
                colors: {'paint': act.paint},
              ),
            ),
          ),
        ),
      );
      rig.stance.spare = double.infinity;
      final b = rig.car.model.body;
      final cam = CarShot(
        act.target ?? Vector3(0, b.height * 0.5 + 0.02, 0),
        act.span,
        act.pitch,
        act.yaw,
      ).camera(fov: _fov);
      final view = cam.view;
      final focal = _h / 2 / math.tan(_fov * math.pi / 360);
      (double, double, double) project(Vector3 p) {
        final c = view.transformed3(p.clone());
        return (_w / 2 + c.x / -c.z * focal, _h / 2 - c.y / -c.z * focal, -c.z);
      }

      final frames = (act.seconds * _fps).round();
      final loops = act.dissolve == 0;
      Pose poseAt(double t) {
        final p = Pose();
        act.pose(p, t, rig.stance);
        return p;
      }

      // Where each effect starts: the car's point as it is then.
      final starts = <Fx, Vector3>{};
      for (final f in act.fx) {
        rig.apply(poseAt(f.at));
        starts[f] = rig.at(f.on, f.off);
      }
      final pictures = <Uint8List>[];
      for (var k = 0; k < frames; k++) {
        final t = k / _fps;
        final pose = poseAt(t);
        rig.apply(pose);
        final base = await _shot([
          _groundNode,
          if (pose.marks > 0)
            await _marks(rig, poseAt, pose.marksFrom, t, pose.marks),
          rig.shadow,
          rig.stage,
        ], cam);
        // The cards showing now, far ones first.
        final showing = <(Fx, ui.Image, Vector3)>[];
        for (final f in act.fx) {
          var age = t - f.at;
          // (One with an end has gone out by the time the act comes round.)
          if (loops && age < 0 && f.until.isInfinite) age += act.seconds;
          if (age < 0 || t > f.until) continue;
          final n = (age * f.fx.fps * f.rate).floor();
          if (!f.fx.loop && n >= f.fx.frames) continue;
          final at = f.stay
              ? rig.at(f.on, f.off)
              : starts[f]! + (f.drift ?? Vector3.zero()) * age;
          showing.add((f, await _card(f.fx, n % f.fx.frames), at));
        }
        showing.sort((a, b) => project(b.$3).$3.compareTo(project(a.$3).$3));
        ui.Image? mask;
        // (Hidden by the car: what lies on the ground, wherever the car is
        // over it, and what stands on the ground beyond it.)
        bool hidden((Fx, ui.Image, Vector3) s) {
          final f = s.$1;
          if (f.behind || f.fx.flat) return true;
          final off = f.off;
          return f.on == 'ground' &&
              f.stay &&
              off != null &&
              off.x * off.x + off.z * off.z > 1 &&
              project(s.$3).$3 > project(rig.at('ground')).$3;
        }

        if (showing.any(hidden) || pose.grey > 0 || pose.tintK > 0) {
          // (The car alone on a colour no car has: where it is, it hides
          // what is behind it.)
          final alone = await _shot([rig.stage], cam, sky: _key);
          final m = Uint8List(alone.length);
          for (var i = 0; i < alone.length; i += 4) {
            final isKey =
                alone[i] > 240 && alone[i + 1] < 16 && alone[i + 2] > 240;
            m[i + 3] = isKey ? 0 : 255;
          }
          mask = await _toImage(m);
          // (Its colour: drained, then laid over.)
          for (var i = 0; i < m.length; i += 4) {
            if (m[i + 3] == 0) continue;
            final l = 0.3 * base[i] + 0.59 * base[i + 1] + 0.11 * base[i + 2];
            for (final (c, shift) in const [(0, 16), (1, 8), (2, 0)]) {
              final v = base[i + c] + (l - base[i + c]) * pose.grey;
              final over = ((pose.tint >> shift) & 0xFF) * (0.45 + l / 340);
              base[i + c] = (v + (over - v) * pose.tintK).round().clamp(0, 255);
            }
          }
        }
        final rec = ui.PictureRecorder();
        final canvas = ui.Canvas(rec);
        final whole = ui.Rect.fromLTWH(0, 0, _w.toDouble(), _h.toDouble());
        canvas.drawImage(await _toImage(base), ui.Offset.zero, ui.Paint());
        void draw((Fx, ui.Image, Vector3) s) {
          final (f, card, at) = s;
          if (f.fx.flat) return _drawFlat(canvas, f, card, at, project);
          final (sx, sy, depth) = project(at);
          final side = f.fx.frameMetres * f.scale * focal / depth;
          final dst = ui.Rect.fromLTWH(
            sx - f.fx.framePivotX * side,
            sy - f.fx.framePivotY * side,
            side,
            side,
          );
          canvas.save();
          if (f.behind && f.on == 'ground') {
            // (The ground hides what of it would be under it.)
            canvas.clipRect(
              ui.Rect.fromLTRB(
                0,
                0,
                _w.toDouble(),
                project(Vector3(at.x, 0, at.z)).$2,
              ),
            );
          }
          if (f.aim case final aim?) {
            final (tx, ty, _) = project(at + _turn(rig.turned, aim) * 0.3);
            canvas
              ..translate(sx, sy)
              ..rotate(
                math.atan2(ty - sy, tx - sx) +
                    (f.fx.aimDegrees ?? 0) * math.pi / 180,
              )
              ..translate(-sx, -sy);
          }
          canvas.drawImageRect(
            card,
            ui.Rect.fromLTWH(
              0,
              0,
              card.width.toDouble(),
              card.height.toDouble(),
            ),
            dst,
            ui.Paint()
              ..filterQuality = ui.FilterQuality.none
              ..blendMode = f.fx.blend == vfx.BlendMode.additive
                  ? ui.BlendMode.plus
                  : ui.BlendMode.srcOver
              ..colorFilter = ui.ColorFilter.mode(
                ui.Color(f.tint),
                ui.BlendMode.modulate,
              ),
          );
          canvas.restore();
        }

        if (mask != null) {
          canvas.saveLayer(whole, ui.Paint());
          showing.where(hidden).forEach(draw);
          canvas.drawImage(
            mask,
            ui.Offset.zero,
            ui.Paint()..blendMode = ui.BlendMode.dstOut,
          );
          canvas.restore();
        }
        // What is behind its glass, and what is on it.
        if (showing.any((s) => s.$1.inside)) {
          _inside(canvas, await rig.glassMask(cam), () {
            showing.where((s) => s.$1.inside).forEach(draw);
          });
        }
        if (pose.wash case final a?) {
          _inside(canvas, await rig.glassMask(cam, screenOnly: true), () {
            _drawWater(canvas, rig, project, a);
          });
          _drawJets(canvas, rig, project, a);
        }
        showing.where((s) => !hidden(s) && !s.$1.inside).forEach(draw);
        if (pose.flameArrows case final a?) {
          _drawFlameArrows(canvas, rig, project, a);
        }
        // The lamps' glow: what makes them read as eyes. Only those
        // that face the camera.
        final worlds = <Node, Vector3>{};
        rig.stage.visit(Matrix4.identity(), (n, world) {
          if (n.name.startsWith('point.light')) {
            worlds[n] = world.transformed3(Vector3.zero());
          }
        });
        for (final (lamp, node, forward) in rig.lamps) {
          final rosy = lamp.kind == LampKind.fog && pose.blush > 0;
          final level = rosy ? LampLevel.full : pose.lights.level(lamp);
          if (level == LampLevel.off) continue;
          if (lamp.kind == LampKind.tail && level != LampLevel.full) continue;
          final lid = node.parentLid(rig, pose);
          if (lid < 0.12) continue;
          final at = worlds[node];
          if (at == null) continue;
          final facing = _turn(
            rig.stage.rotation,
            Vector3(forward ? 1 : -1, 0, 0),
          );
          final to = (cam.position - at)..normalize();
          if (facing.dot(to) < 0.25) continue;
          final (gx, gy, depth) = project(at);
          final k = rosy ? pose.blush.clamp(0.0, 1.0) : 1.0;
          final (size, colour) = switch (lamp.kind) {
            LampKind.fog when rosy => (0.42, 0xFFFF3C80),
            LampKind.head => (level == LampLevel.full ? 0.36 : 0.2, 0xFFFFF6D8),
            LampKind.high => (0.3, 0xFFFFFFFF),
            LampKind.indicator => (0.2, 0xFFFFA820),
            LampKind.tail => (0.2, 0xFFFF3020),
            LampKind.fog => (0.16, 0xFFFFE8A0),
            _ => (0.14, 0xFFFFFFFF),
          };
          final pr = size * (0.55 + 0.45 * lid) * focal / depth;
          final c = ui.Offset(gx, gy);
          canvas.drawCircle(
            c,
            pr,
            ui.Paint()
              ..blendMode = ui.BlendMode.plus
              ..shader = ui.Gradient.radial(
                c,
                pr,
                [
                  ui.Color(colour).withValues(alpha: (rosy ? 0.4 : 0.85) * k),
                  ui.Color(colour).withValues(alpha: 0.28 * k),
                  ui.Color(colour).withValues(alpha: 0),
                ],
                [0, 0.35, 1],
              ),
          );
        }
        if (pose.bubble > 0.005) {
          // The sleeper's bubble: out of one side of its nose, clear of
          // the car, so that it is seen against the ground.
          final r = pose.bubble;
          final nostril = Vector3(-0.02, -0.1, 0.36);
          final (nx, ny, _) = project(rig.at('nose', nostril));
          final (bx, by, depth) = project(
            rig.at(
              'nose',
              nostril + Vector3(0.62, 0.42, 0.66).normalized() * (r + 0.03),
            ),
          );
          final pr = r * focal / depth;
          final wob = 1 + 0.035 * math.sin(t * 9);
          final c = ui.Offset(bx, by);
          final oval = ui.Rect.fromCenter(
            center: c,
            width: pr * 2 * wob,
            height: pr * 2 / wob,
          );
          canvas.drawLine(
            ui.Offset(nx, ny),
            c,
            ui.Paint()
              ..strokeWidth = 2.4
              ..color = const ui.Color(0xD0A8DCFF),
          );
          canvas.drawOval(
            oval,
            ui.Paint()
              ..shader = ui.Gradient.radial(
                c,
                pr * 1.05,
                const [
                  ui.Color(0x309CD8FF),
                  ui.Color(0x669CD8FF),
                  ui.Color(0xD078C4FF),
                ],
                const [0, 0.7, 1],
              ),
          );
          canvas.drawOval(
            oval,
            ui.Paint()
              ..style = ui.PaintingStyle.stroke
              ..strokeWidth = 1.4
              ..color = const ui.Color(0xF0E4F6FF),
          );
          canvas.drawOval(
            ui.Rect.fromCenter(
              center: ui.Offset(bx - pr * 0.4, by - pr * 0.42),
              width: pr * 0.5,
              height: pr * 0.3,
            ),
            ui.Paint()..color = const ui.Color(0xF0FFFFFF),
          );
        }
        final size = rig.car.model.body;
        for (final z in const [-1.0, 1.0]) {
          final eye = rig.eyes[z]!;
          // Tears: drops one after another, down its face or thrown up.
          if (pose.tears > 0) {
            final n = (2 + 6 * pose.tears).round();
            for (var i = 0; i < n; i++) {
              // (Each falls four times in the act, so that it loops.)
              final u = (t / 4.0 * (pose.fountain ? 5 : 4) + i / n) % 1.0;
              final out = pose.fountain
                  ? Vector3(
                      0.05 + 0.35 * u,
                      0.1 + 1.5 * u - 2.4 * u * u,
                      z * 0.8 * u,
                    )
                  : Vector3(0.07, 0.04 - 0.55 * u * u, z * 0.05 * u);
              final (dx, dy, depth) = project(rig.at('nose', eye + out));
              final pr =
                  (pose.fountain ? 0.075 : 0.045 + 0.02 * pose.tears) *
                  focal /
                  depth;
              final path = ui.Path()
                ..moveTo(dx, dy - pr * 2.1)
                ..quadraticBezierTo(dx + pr * 1.3, dy, dx, dy + pr)
                ..quadraticBezierTo(dx - pr * 1.3, dy, dx, dy - pr * 2.1);
              canvas
                ..drawPath(path, ui.Paint()..color = const ui.Color(0xFF58B4FF))
                ..drawPath(
                  path,
                  ui.Paint()
                    ..style = ui.PaintingStyle.stroke
                    ..strokeWidth = 1.2
                    ..color = const ui.Color(0xFFE4F6FF),
                );
            }
          }
        }
        if (pose.web > 0) {
          // Strands from its edges down to pegs that do not move.
          final x = size.length / 2, w = size.width / 2, h = size.height;
          for (final (i, (from, to)) in [
            (Vector3(x * 0.9, h * 0.45, w * 0.8), Vector3(x + 0.7, 0, w + 0.5)),
            (Vector3(x * 0.9, h * 0.45, -w * 0.8), Vector3(x + 0.6, 0, -w)),
            (Vector3(x * 0.3, h * 0.9, w * 0.7), Vector3(x * 0.6, 0, w + 0.9)),
            (Vector3(-x * 0.2, h * 0.95, w * 0.7), Vector3(-x * 0.1, 0, w + 1)),
            (
              Vector3(-x * 0.7, h * 0.6, w * 0.8),
              Vector3(-x - 0.3, 0, w + 0.7),
            ),
            (Vector3(-x, h * 0.5, 0), Vector3(-x - 1.0, 0, 0.1)),
          ].indexed) {
            final (ax, ay, _) = project(
              rig.at('mid', from - Vector3(0, h * 0.5, 0)),
            );
            final (bx, by, _) = project(to);
            for (final (off, wide) in const [
              (0.0, 3.0),
              (7.0, 1.6),
              (-6.0, 1.6),
            ]) {
              canvas.drawPath(
                ui.Path()
                  ..moveTo(ax + off * 0.4, ay)
                  ..quadraticBezierTo(
                    (ax + bx) / 2,
                    (ay + by) / 2 + 12 + i % 3 * 4,
                    bx + off,
                    by,
                  ),
                ui.Paint()
                  ..style = ui.PaintingStyle.stroke
                  ..strokeWidth = wide
                  ..color = const ui.Color(0xE8F4F4FF),
              );
            }
          }
        }
        if (pose.emote != null && pose.emoteK > 0.05) {
          final card = await _emote(pose.emote!, pose.emoteK);
          final (ex, ey, _) = project(rig.at('roof', Vector3(0, 0.12, 0)));
          const side = 96.0, n = vfx.emoteSize;
          final left = ex - vfx.emoteAnchorX * side / n;
          final top = math.max(2.0, ey - vfx.emoteAnchorY * side / n);
          canvas.drawImageRect(
            card,
            const ui.Rect.fromLTWH(0, 0, 24, 24),
            ui.Rect.fromLTWH(
              left.roundToDouble(),
              top.roundToDouble(),
              side,
              side,
            ),
            ui.Paint()..filterQuality = ui.FilterQuality.none,
          );
        }
        if (pose.flash > 0) {
          canvas.drawRect(
            whole,
            ui.Paint()
              ..color = ui.Color.fromARGB(
                (pose.flash.clamp(0.0, 1.0) * 255).round(),
                255,
                255,
                255,
              ),
          );
        }
        final frame = await rec.endRecording().toImage(_w, _h);
        pictures.add((await frame.toByteData())!.buffer.asUint8List());
      }
      // An act that does not end where it began fades into its start.
      for (var i = 0; i < act.dissolve; i++) {
        final k = (i + 1) / (act.dissolve + 1);
        final a = pictures[frames - act.dissolve + i], z = pictures.first;
        for (var j = 0; j < a.length; j++) {
          a[j] = (a[j] + (z[j] - a[j]) * k).round();
        }
      }
      img.Image? anim;
      for (final px in pictures) {
        final im = img.Image.fromBytes(
          width: _w,
          height: _h,
          bytes: px.buffer,
          numChannels: 4,
        )..frameDuration = (1000 / _fps).round();
        if (anim == null) {
          anim = im;
        } else {
          anim.addFrame(im);
        }
      }
      final gif = img.encodeGif(
        anim!,
        // (Every pixel looked at: a small thing keeps its own colour.)
        samplingFactor: 1,
        dither: img.DitherKernel.none,
      );
      File('$_out/${act.name}.gif').writeAsBytesSync(gif);
      // ignore: avoid_print
      print(
        'wrote $_out/${act.name}.gif (${gif.length ~/ 1024} KB, $frames '
        'frames; ${b.label}: arch room ${rig.room.toStringAsFixed(3)} m, '
        'least to spare ${rig.stance.spare.toStringAsFixed(3)} m)',
      );
      if (_strips.isNotEmpty) {
        // Every [step]th frame, half size, in rows of eight.
        final step = math.max(1, (frames / 32).ceil());
        final picks = [for (var k = 0; k < frames; k += step) k];
        const cols = 8;
        final sw = _w ~/ 2, sh = _h ~/ 2;
        final sheet = img.Image(
          width: sw * cols,
          height: sh * (picks.length / cols).ceil(),
        );
        for (final (i, k) in picks.indexed) {
          final small = img.copyResize(
            img.Image.fromBytes(
              width: _w,
              height: _h,
              bytes: pictures[k].buffer,
              numChannels: 4,
            ),
            width: sw,
            height: sh,
            interpolation: img.Interpolation.average,
          );
          img.compositeImage(
            sheet,
            small,
            dstX: (i % cols) * sw,
            dstY: (i ~/ cols) * sh,
          );
        }
        File('$_strips/strip_${act.name}.png')
            .writeAsBytesSync(img.encodePng(sheet));
      }
    }
  }, timeout: const Timeout(Duration(minutes: 60)));
}
