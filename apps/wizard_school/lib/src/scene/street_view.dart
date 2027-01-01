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
  CarView._(
    this.root,
    this.height,
    this._wheels,
    this._lamps,
    this.driver,
    this._face,
  );

  /// The car and who drives it, both the creators' files.
  static Future<CarView> load(Uint8List bytes, Uint8List driver) async {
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
    final who = await loadGltfModel(driver, name: 'driver');
    final whose = GlbFile.parse(driver);
    _seat(glb, model, whose, who);
    return CarView._(
      Node(name: 'car', children: [model]),
      size[1].toDouble(),
      wheels,
      lamps,
      who.node,
      await Faces.load(whose, who.node),
    );
  }

  /// Sits [who] at the wheel as their file says for this car (the
  /// creators' EXPORTS.md, "Car seats"): there, in that pose, the seat
  /// moved for them.
  static void _seat(GlbFile car, Node model, GlbFile whose, GltfModel who) {
    final body = car.extras['body'];
    final (:id, :seat) = [
      for (var i = 0; i < car.nodes.length; i++)
        if (car.extrasOf(i) case {'attach': 'seat', 'driver': true} && final e)
          (id: e['seat']! as String, seat: e),
    ].single;
    final how = (whose.extras['carSeats']! as List).cast<Json>().firstWhere(
      (s) => s['body'] == body && s['seat'] == id,
    );
    Vector3 v(Object? o) {
      final l = (o! as List).cast<num>();
      return Vector3(l[0].toDouble(), l[1].toDouble(), l[2].toDouble());
    }

    final cushion = model.find(seat['cushion']! as String)!;
    final back = model.find(seat['back']! as String)!;
    final move = v(how['cushionMove']);
    cushion.position = cushion.position + move;
    back
      ..position = back.position + move
      ..rotation =
          Quaternion.axisAngle(
            v(seat['reclineAxis']),
            (how['backTurn']! as num).toDouble(),
          ) *
          back.rotation;
    model.add(who.node..position = v(how['root']));
    who.animations[how['clip']]!.apply(0);
    // (Held for good: bent once here, not again for every picture.)
    updateSkins(model);
    who.node.visit(Matrix4.identity(), (n, _) => n.skin = null);
  }

  final Node root;
  final double height;
  final List<(Node, bool, double)> _wheels;
  final List<(Node, String, num)> _lamps;

  /// Who is at the wheel.
  final Node driver;
  final Faces? _face;
  double _shown = 0;

  void show(StreetCar c, double time) {
    _face?.advance(math.max(0, time - _shown));
    _shown = time;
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

  /// Standing there, its nose [down] (radians).
  void put(double x, double y, double z, double facing, [double down = 0]) =>
      root
        ..position = Vector3(x, y, z)
        ..rotation = down == 0
            ? _turn(facing)
            : _turn(facing) * Quaternion.axisAngle(Vector3(1, 0, 0), down);
}

class CarrierView {
  CarrierView._(this.root, this._model, this._moves, this._faces, Node monitor)
    : _high = _highOf(monitor),
      _stack = [
        for (var i = 0; i < 2; i++)
          Node(
            name: 'monitor',
            children: [
              copyNode(monitor)
                ..position = Vector3.zero()
                ..rotation = Quaternion.identity(),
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

  /// How high one monitor is: the next stands on it.
  final double _high;

  static double _highOf(Node monitor) {
    var top = 0.0;
    monitor.visit(Matrix4.identity(), (n, w) {
      final p = n.mesh?.positions ?? const <double>[];
      for (var i = 0; i + 2 < p.length; i += 3) {
        top = math.max(
          top,
          w.transformed3(Vector3(p[i], p[i + 1], p[i + 2])).y,
        );
      }
    });
    return top - monitor.position.y;
  }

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
              _turn(l.facing) * Quaternion.axisAngle(Vector3(1, 0, 0), l.tip);
      }
      return;
    }
    final hands = _between('palm_L', 'palm_R');
    final lean =
        _turn(c.facing) * Quaternion.axisAngle(Vector3(0, 0, 1), -c.sways);
    final fx = math.sin(c.facing), fz = math.cos(c.facing);
    for (final (i, n) in _stack.indexed) {
      final up = _high * i;
      // (The upper one slides about on the lower.)
      final off = math.sin(c.sways) * (up + (i == 1 ? 0.25 : 0));
      n
        ..position = Vector3(
          hands.x + fx * 0.03 + fz * off,
          hands.y - 0.09 + up,
          hands.z + fz * 0.03 - fx * off,
        )
        ..rotation = lean;
    }
  }
}
