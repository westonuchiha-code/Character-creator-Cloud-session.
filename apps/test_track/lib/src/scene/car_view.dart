/// An exported car as it is drawn: its body on its springs, each wheel
/// at its hub (up and down, steered, rolling), its brake and reverse
/// lamps, and its shadow on the ground. Read in the background once
/// ([prepareCar]).
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import '../exports/car_export.dart';
import '../exports/glb.dart';
import '../sim/car_body.dart';
import '../sim/car_spec.dart';
import '../sim/ground.dart';
import '../sim/vec.dart';
import 'loaded_model.dart';
import 'prepared.dart';
import 'tyre_smoke.dart' show TyreSeat;

/// What the background makes of a car's file.
class PreparedCar {
  PreparedCar(this.spec, this.model, this.brakeLevel, this.tyreSeats);
  final CarSpec spec;
  final PreparedModel model;

  /// How bright a brake lamp is, of its lit picture (`lampLevels.full`).
  final double brakeLevel;

  /// Where each tyre's smoke stands.
  final List<TyreSeat> tyreSeats;
}

/// The furthest a wheel is drawn up from where it stands, metres: what
/// every car's arches (and the Kei Truck's bed) have room for.
const _highest = 0.105;

const _body = 'body', _wheel = 'wheel ', _hub = 'hub ';
const _lamps = ['tail', 'reverse'];

/// Reads a car's file (a background job: [job] is its id and bytes).
/// Throws a [FormatException] when it is not a car.
Future<PreparedCar> prepareCar((String id, Uint8List bytes) job) async {
  final (id, bytes) = job;
  final glb = GlbFile.parse(bytes);
  final spec = carSpecOf(id, glb);
  final wheelOf = {
    for (final (i, w) in spec.wheels.indexed)
      if (glb.nodeNamed(w.node) case final int n) n: i,
  };
  // A brake or reverse lamp's lit twin is its own group: shown in its
  // place while it is lit.
  final lit = <int, String>{}, unlit = <int, String>{};
  for (var i = 0; i < glb.nodes.length; i++) {
    final e = glb.extrasOf(i);
    if (!_lamps.contains(e['lamp']) || e['litNode'] == null) continue;
    if (glb.hidden(i)) continue;
    final twin = glb.nodeNamed(e['litNode']! as String);
    if (twin == null) continue;
    unlit[i] = 'unlit ${e['lamp']}';
    lit[twin] = 'lit ${e['lamp']}';
  }
  final parent = <int, int>{};
  for (var i = 0; i < glb.nodes.length; i++) {
    for (final c in glb.childrenOf(i)) {
      parent[c] = i;
    }
  }

  Placing? place(int node, bool hidden) {
    if (lit[node] case final String g) return (group: g, origin: null);
    if (hidden) return null;
    if (unlit[node] case final String g) return (group: g, origin: null);
    for (int? up = node; up != null; up = parent[up]) {
      if (wheelOf[up] case final int w) {
        return (group: '$_wheel$w', origin: up);
      }
      if (glb.extrasOf(up)['steer'] == true) {
        // A calliper: it goes with the nearest wheel, but does not roll.
        final (x, _, z) = glb.positionOf(up);
        var best = 0;
        var bestD = double.infinity;
        for (final e in wheelOf.entries) {
          final (wx, _, wz) = glb.positionOf(e.key);
          final d = (wx - x) * (wx - x) + (wz - z) * (wz - z);
          if (d < bestD) {
            bestD = d;
            best = e.key;
          }
        }
        return (group: '$_hub${wheelOf[best]}', origin: best);
      }
    }
    return (group: _body, origin: null);
  }

  final model = await prepareModel(glb, bytes, place: place);
  final levels = glb.extras['lampLevels'];
  final full = levels is Json ? levels['full'] : null;
  return PreparedCar(spec, model, full is num ? full.toDouble() : 1, [
    for (final s in tyreSeatsOf(glb, spec)) TyreSeat(s.origin, s.out, s.back),
  ]);
}

Vector3 _v(Vec3 v) => Vector3(v.x, v.y, v.z);
Quaternion _q(Quat q) => Quaternion(q.x, q.y, q.z, q.w);

class CarView {
  CarView._(this.spec, this._model, this._shadowPicture, this.tyreSeats);

  static Future<CarView> build(PreparedCar p) async {
    final model = await LoadedModel.from(p.model);
    final view = CarView._(p.spec, model, await _shadowTexture(), p.tyreSeats);
    final byGroup = <String, Node>{};
    for (final (:mesh, :node) in model.nodes) {
      final g = mesh.group;
      final into = byGroup[g] ??= Node(name: g);
      into.add(node);
      if (g.startsWith('lit ') && p.brakeLevel < 1) {
        final s = (p.brakeLevel * 255).round();
        node.material!.color = 0xFF000000 | s << 16 | s << 8 | s;
      }
    }
    for (final e in byGroup.entries) {
      if (e.key.startsWith(_wheel)) {
        view._wheels[int.parse(e.key.substring(_wheel.length))] = e.value;
      } else if (e.key.startsWith(_hub)) {
        view._hubs[int.parse(e.key.substring(_hub.length))] = e.value;
      }
      view.root.add(e.value);
    }
    for (final l in _lamps) {
      view._lit[l] = byGroup['lit $l'];
      view._unlit[l] = byGroup['unlit $l'];
    }
    view.lamps(brake: false, reverse: false);
    view._makeShadow();
    return view;
  }

  final CarSpec spec;

  /// Each wheel's seat for its smoke.
  final List<TyreSeat> tyreSeats;
  final LoadedModel _model;
  final ui.Image _shadowPicture;

  /// The car, and its shadow on the ground beside it.
  final Node root = Node(name: 'car');
  late final Node shadow;

  final _wheels = <int, Node>{}, _hubs = <int, Node>{};
  final _lit = <String, Node?>{}, _unlit = <String, Node?>{};
  final _hit = GroundHit();

  int get triangles =>
      _model.nodes.fold(0, (n, m) => n + m.mesh.mesh.triangleCount);

  int _light = 0xFFFFFFFF;
  final _own = Map<Surface, int>.identity();

  /// Stands the car in an area's light: its colours multiplied by
  /// [multiply] (ARGB; EXPORTS.md, Light on added things: `onThings`).
  /// What shines is left as it is (lit lamps), and glass keeps its
  /// colour.
  void light(int multiply) {
    if (multiply == _light) return;
    _light = multiply;
    for (final (mesh: _, :node) in _model.nodes) {
      final s = node.material;
      if (s == null || s.clear != null || s.name.endsWith(' lit')) continue;
      final own = _own[s] ??= s.color;
      int part(int shift) =>
          ((own >> shift) & 255) * ((multiply >> shift) & 255) ~/ 255 << shift;
      s.color = (own & 0xFF000000) | part(16) | part(8) | part(0);
    }
  }

  /// The light it is in now (what [light] was last told).
  int get lightNow => _light;

  /// Which wheels have a node (all of them, or the export is short).
  int get wheelNodes => _wheels.length;

  void lamps({required bool brake, required bool reverse}) {
    for (final (name, on) in [('tail', brake), ('reverse', reverse)]) {
      _lit[name]?.visible = on;
      _unlit[name]?.visible = !on;
    }
  }

  bool lampLit(String name) => _lit[name]?.visible ?? false;

  /// Puts everything where [car] is, [alpha] of the way through its last
  /// step, over [ground].
  void pose(CarBody car, double alpha, DriveGround ground) {
    final (at, turned) = car.drawn(alpha);
    root
      ..position = _v(at)
      ..rotation = _q(turned);
    for (final (i, w) in car.wheels.indexed) {
      final steer = Quat.axisAngle(Vec3.unitY, w.steer);
      // (On a hard landing the tyre sinks a finger into the ground
      // rather than up through the Kei Truck's bed.)
      final hub = _v(w.hub)..y = math.min(w.hub.y, w.spec.hub.y + _highest);
      _hubs[i]
        ?..position = hub
        ..rotation = _q(steer);
      // (Back by the part of the step not drawn yet.)
      final roll = w.rotation - w.spin * car.tuning.step * (1 - alpha);
      _wheels[i]
        ?..position = hub
        ..rotation = _q(steer * Quat.axisAngle(Vec3.unitX, roll));
    }
    final pedal = car.reversing ? car.controls.throttle : car.controls.brake;
    lamps(brake: pedal > 0.05, reverse: car.reversing);
    _poseShadow(at, turned, ground);
  }

  // -------------------------------------------------------------- shadow

  void _makeShadow() {
    final w = spec.width / 2 + 0.22, l = spec.length / 2 + 0.22;
    shadow = Node(
      name: 'shadow',
      depthBias: 0.05,
      material: Surface(
        color: 0xFF000000,
        texture: _shadowPicture,
        lit: false,
        doubleSided: true,
        clear: const Clear(tint: 0, cover: 0.62, edge: 0, shine: 0),
        name: 'car shadow',
      ),
      mesh: Mesh(
        positions: Float32List.fromList([
          -w,
          0,
          -l,
          w,
          0,
          -l,
          w,
          0,
          l,
          -w,
          0,
          l,
        ]),
        normals: Float32List.fromList([0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1, 0]),
        uvs: Float32List.fromList([
          0.01, 0.01, 0.99, 0.01, 0.99, 0.99, 0.01, 0.99, //
        ]),
        indices: Uint32List.fromList([0, 2, 1, 0, 3, 2]),
      ),
    );
  }

  /// The shadow lies on the ground straight under the car, tilted as the
  /// ground is there, smaller and so softer-looking the higher it flies.
  void _poseShadow(Vec3 at, Quat turned, DriveGround ground) {
    final under = ground.surfaceBelow(at.x, at.z, at.y + 0.5, _hit);
    shadow.visible = under;
    if (!under) return;
    // The ground under its nose and tail and its two sides, so it lies
    // over a crest or a kerb instead of cutting into it.
    final y0 = _hit.y;
    var n = Vec3(_hit.nx, _hit.ny, _hit.nz);
    final yaw = turned.yaw;
    final f = Vec3(math.sin(yaw), 0, math.cos(yaw));
    double? height(double along) {
      final x = at.x + f.x * along, z = at.z + f.z * along;
      if (!ground.surfaceBelow(x, z, at.y + 0.7, _hit)) return null;
      return (_hit.y - y0).abs() > 1 ? null : _hit.y;
    }

    final h = spec.length * 0.4;
    final a = height(h), b = height(-h);
    var y = y0;
    if (a != null && b != null) {
      final along = Vec3(f.x * 2 * h, a - b, f.z * 2 * h).normalized();
      n = along.cross(n.cross(along)).normalized();
      y = math.max(y0, (a + b) / 2);
    }
    final high = math.max(0.0, at.y - y);
    shadow
      ..position = Vector3(at.x, y + 0.015, at.z)
      ..rotation = _q(Quat.fromUpForward(n, f))
      ..scale = Vector3.all(1 / (1 + high * 0.12));
  }

  /// A soft dark patch, a rounded oblong: painted once.
  static Future<ui.Image> _shadowTexture() {
    const w = 32, h = 64;
    final px = Uint32List(w * h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final dx = math.max(0.0, ((x + 0.5) / w * 2 - 1).abs() - 0.45) / 0.55;
        final dy = math.max(0.0, ((y + 0.5) / h * 2 - 1).abs() - 0.7) / 0.3;
        final d = (1 - math.sqrt(dx * dx + dy * dy)).clamp(0.0, 1.0);
        px[y * w + x] = (d * d * (3 - 2 * d) * 255).round() << 24;
      }
    }
    return imageFromArgb(px, w, h);
  }

  void dispose() {
    _model.dispose();
    releaseImage(_shadowPicture);
  }
}
