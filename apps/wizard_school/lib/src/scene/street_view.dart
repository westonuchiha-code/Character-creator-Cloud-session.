/// The cars, the dogs, the cat and the man with the monitors, as the
/// creators' files draw them.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart';
import '../sim/street_life.dart';
import '../sim/traffic.dart';
import '../sim/tumble.dart';
import 'coins_view.dart' show copyNode;
import 'faces.dart';
import 'tumble_view.dart';

Quaternion _turn(double a) => Quaternion.axisAngle(Vector3(0, 1, 0), a);

class CarView {
  CarView._(this.root, this.height, this._wheels, this._lamps);

  static Future<CarView> load(Uint8List bytes) async {
    final glb = GlbFile.parse(bytes);
    final model = await loadGltf(bytes, name: 'car');
    final wheels = <(Node, bool, double)>[];
    final lamps = <(Node, String, num)>[];
    for (var i = 0; i < glb.nodes.length; i++) {
      final e = glb.extrasOf(i);
      final n = model.find(glb.nameOf(i));
      if (n == null) continue;
      if (e['wheel'] == true) {
        wheels.add((n, e['steer'] == true, (e['radius']! as num).toDouble()));
      }
      if (e['litNode'] case final String lit) {
        final l = model.find(lit);
        if (l != null) lamps.add((l, e['lamp']! as String, e['side']! as num));
      }
    }
    final size = (glb.extras['size']! as List).cast<num>();
    return CarView._(
      Node(name: 'car', children: [model]),
      size[1].toDouble(),
      wheels,
      lamps,
    );
  }

  final Node root;
  final double height;
  final List<(Node, bool, double)> _wheels;
  final List<(Node, String, num)> _lamps;

  void show(StreetCar c, double time) {
    root
      ..position = Vector3(c.box.x, c.box.y, c.box.z)
      ..rotation = _turn(c.facing);
    for (final (n, steers, radius) in _wheels) {
      final roll = Quaternion.axisAngle(
        Vector3(1, 0, 0),
        c.rolled / radius % (2 * math.pi),
      );
      n.rotation = steers ? _turn(c.steer) * roll : roll;
    }
    final blinks = time % 0.7 < 0.35;
    for (final (n, lamp, side) in _lamps) {
      n.visible = switch (lamp) {
        'head' => !c.waiting || c.goesIn != null,
        'tail' => c.braking || c.goesIn != null,
        // (Out of the drive it goes to the right.)
        'indicator' => c.signals && side > 0 && blinks,
        _ => false,
      };
    }
  }
}

class AnimalView {
  AnimalView._(this.root, this._moves, this._events);

  static Future<AnimalView> load(
    Uint8List bytes, {
    List<String> once = const [],
  }) async {
    final m = await loadGltfModel(bytes, name: 'animal');
    for (final c in once) {
      m.animations[c]!.loop = false;
    }
    final clips = GlbFile.parse(bytes).extras['clips']! as Json;
    return AnimalView._(
      Node(name: 'animal', children: [m.node]),
      Animator(m.animations)..play('idle'),
      {
        for (final MapEntry(key: k, value: c) in clips.entries)
          k: [
            for (final e in ((c! as Json)['events'] as List?) ?? const [])
              ((e as Json)['time']! as num).toDouble(),
          ],
      },
    );
  }

  final Node root;
  final Animator _moves;
  final Map<String, List<double>> _events;
  String _doing = 'idle';

  /// Plays [move]; [cue] at the moments its file marks (a bark).
  void advance(
    double dt,
    String move, {
    double fade = 0.18,
    double from = 0,
    double rate = 1,
    void Function()? cue,
  }) {
    if (move != _doing) _moves.play(_doing = move, fade: fade, from: from);
    final was = _moves.time;
    _moves.update(dt * rate);
    if (cue == null) return;
    final whole = _moves.clips[move]!.duration;
    for (final t in _events[move]!) {
      if (((was - t) / whole).floor() != ((_moves.time - t) / whole).floor()) {
        cue();
      }
    }
  }

  /// How much bigger than its file it is shown.
  void grow(double k) => root.scale = Vector3.all(k);

  /// Standing there, its nose [down] (radians).
  void put(double x, double y, double z, double facing, [double down = 0]) =>
      root
        ..position = Vector3(x, y, z)
        ..rotation = down == 0
            ? _turn(facing)
            : _turn(facing) * Quaternion.axisAngle(Vector3(1, 0, 0), down);
}

/// How much bigger than its own size a monitor is shown, and how high and
/// deep it then is.
const _monitorScale = 1.65, _monitorHigh = 0.27 * _monitorScale;

/// How far each is turned from the way he goes: both screens to his left,
/// where she comes from, the upper one put down in a hurry.
const _monitorTurns = [1.25, 0.8];

class CarrierView {
  CarrierView._(this.root, this._model, this._moves, this._faces, Node monitor)
    : _stack = [
        for (var i = 0; i < 2; i++)
          Node(
            name: 'monitor',
            children: [
              copyNode(monitor)
                ..position = Vector3.zero()
                ..rotation = Quaternion.identity()
                ..scale = Vector3.all(_monitorScale),
            ],
          ),
      ] {
    _stack.forEach(root.add);
  }

  static Future<CarrierView> load(Uint8List bytes, Node monitor) async {
    final m = await loadGltfModel(bytes, name: 'carrier');
    return CarrierView._(
      Node(name: 'carrying', children: [m.node]),
      m.node,
      Animator(m.animations)..play('boxIdle'),
      await Faces.load(GlbFile.parse(bytes), m.node),
      monitor,
    );
  }

  final Node root, _model;
  final Animator _moves;
  final Faces? _faces;
  final List<Node> _stack;
  late final _tumble = TumbleView(_moves, _model, _model.find('hips')!);
  TumbleMoves get tumbles => _tumble.moves;
  String _doing = '';

  void _play(String move) {
    if (move != _doing) _moves.play(_doing = move, fade: 0.25);
  }

  Vector3 _between(String a, String b) {
    final at = <Vector3>[];
    _model.visit(Matrix4.identity(), (n, w) {
      if (n.name == a || n.name == b) at.add(w.transformed3(Vector3.zero()));
    });
    return (at.first + at.last) * 0.5;
  }

  void show(Carrier c, double dt) {
    _faces?.advance(dt);
    if (c.fall case final Tumble t) {
      _doing = '';
      _tumble.pose(t, c.x, c.y, c.z, dt);
    } else {
      _tumble.over();
      _play(
        c.upset
            ? 'emoFrustration'
            : c.walks
            ? 'boxWalk'
            : 'boxIdle',
      );
      _model
        ..position = Vector3(c.x, c.y, c.z)
        ..rotation = _turn(c.facing);
      _moves.update(dt * (c.walks ? Carrier.speed / 0.75 : 1));
    }
    if (c.loose.isNotEmpty) {
      for (final (i, l) in c.loose.indexed) {
        // (Tipping over its front edge, it lies on its screen.)
        _stack[i]
          ..position = Vector3(l.x, l.y + 0.2 * math.sin(l.tip), l.z)
          ..rotation =
              _turn(l.facing + _monitorTurns[i]) *
              Quaternion.axisAngle(Vector3(1, 0, 0), l.tip);
      }
      return;
    }
    final hands = _between('palm_L', 'palm_R');
    final lean =
        _turn(c.facing) * Quaternion.axisAngle(Vector3(0, 0, 1), -c.sways);
    final fx = math.sin(c.facing), fz = math.cos(c.facing);
    for (final (i, n) in _stack.indexed) {
      final up = _monitorHigh * i;
      // (The upper one slides about on the lower.)
      final off = math.sin(c.sways) * (up + (i == 1 ? 0.25 : 0));
      n
        ..position = Vector3(
          hands.x + fx * 0.06 + fz * off,
          hands.y - 0.09 + up,
          hands.z + fz * 0.06 - fx * off,
        )
        ..rotation = lean * _turn(_monitorTurns[i]);
    }
  }
}
