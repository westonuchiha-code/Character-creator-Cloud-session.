/// Her as she is drawn: the Character Creator's exported file, playing
/// its moves for what [Hero] is doing, the wand in her hand.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart';
import '../feel/tuning.dart';
import '../sim/hero.dart';
import '../sim/spell.dart';
import '../sim/workings.dart';
import 'faces.dart';

class HeroView {
  HeroView._(
    this.root,
    this._moves,
    this._faces,
    Json extras,
    this.tuning,
    this._wand,
  ) : _hips = _find(root, 'hips')!,
      _hipsY = (extras['hipsY']! as num).toDouble(),
      _runs = _speedOf(extras, 'run'),
      _walks = _speedOf(extras, 'walk'),
      _pushes = _speedOf(extras, 'push') {
    final jump = ((extras['clips']! as Json)['jumpBig']! as Json)['jump']!;
    double at(String k) => ((jump as Json)[k]! as num).toDouble();
    _takeOff = at('takeOff');
    _apex = at('apex');
    _land = at('land');
    final blown =
        (((extras['clips']! as Json)['vapeCast']! as Json)['events']! as List)
                .first
            as Json;
    _blowAt = (blown['t']! as num).toDouble();
    final o = (blown['offset']! as List).cast<num>();
    _lips = Vector3(o[0].toDouble(), o[1].toDouble(), o[2].toDouble());
    _rises = at('height');
    final up = (extras['clips']! as Json)['ledgeJumpUp']! as Json;
    final grip = ((up['grip']! as Json)['at']! as List).cast<num>();
    final run = (extras['clips']! as Json)['ledgeJumpUpRun']! as Json;
    double onto(Json c) =>
        ((c['rootOffset']! as List).last as num).toDouble() - grip[2];
    _runFrom = ((run['next']! as Json)['at']! as num).toDouble();
    pullUp = PullUp(
      reach: grip[1].toDouble(),
      ahead: grip[2].toDouble(),
      time: (up['duration']! as num).toDouble(),
      onto: onto(up),
      ontoRun: onto(run),
    );
    _moves.play('idle');
  }

  /// Her pull-up as her moves have it: for [Hero.pullUp].
  late final PullUp pullUp;

  /// Where in the run she comes out of it.
  late final double _runFrom;
  final Node _wand;

  static Future<HeroView> load(
    Uint8List girl,
    Uint8List wand, {
    Tuning tuning = const Tuning(),
  }) async {
    final m = await loadGltfModel(girl, name: 'girl');
    for (final once in [
      'land', 'jumpBig', 'vapeCast', 'ledgeJumpUp', 'ledgeJumpUpRun', //
    ]) {
      m.animations[once]!.loop = false;
    }
    final w = await loadGltf(wand, name: 'wand');
    final glb = GlbFile.parse(girl);
    // (Made for one hand's size: the file says how much for hers.)
    final own = glb.extrasOf(glb.nodeNamed('grip_R')!)['gearScale']! as num;
    w.scale = w.scale * own.toDouble();
    _find(m.node, 'grip_R')!.add(w);
    return HeroView._(
      Node(name: 'hero', children: [m.node]),
      Animator(m.animations),
      await Faces.load(glb, m.node),
      glb.extras,
      tuning,
      w,
    );
  }

  final Node root;
  final Animator _moves;
  final Faces? _faces;
  final Tuning tuning;
  final Node _hips;
  final double _hipsY, _runs, _walks, _pushes;
  late final double _takeOff, _apex, _land, _rises, _blowAt;
  late final Vector3 _lips;
  late final Node _head = _find(root, 'head')!;

  /// Where her breath leaves her, and her mouth, in the world.
  Vector3 get lips => _onHead(_lips);

  /// (The breath starts 0.2 m before it, at her size.)
  Vector3 get mouth => _onHead(Vector3(_lips.x, _lips.y, _lips.z - 0.2));

  Vector3 _onHead(Vector3 p) {
    var at = Vector3.zero();
    root.visit(Matrix4.identity(), (n, world) {
      if (identical(n, _head)) at = world.transformed3(p);
    });
    return at;
  }

  String _doing = 'idle';
  double _in = 0, _stepped = 0, _falling = 0;
  int _landings = 0;

  static Node? _find(Node n, String name) {
    if (n.name == name) return n;
    for (final c in n.children) {
      if (_find(c, name) case final Node f) return f;
    }
    return null;
  }

  static double _speedOf(Json extras, String clip) =>
      (((extras['clips']! as Json)[clip]! as Json)['rootSpeed']! as num)
          .toDouble();

  /// Where her root was last drawn, and how far it was from the hang as she
  /// caught it.
  Vector3 _wasAt = Vector3.zero(), _from = Vector3.zero();

  void _play(String move, {double fade = 0.12, double from = 0, String? clip}) {
    if (_doing == move) return;
    _doing = move;
    _in = 0;
    _moves.play(
      clip ?? const {'rise': 'jumpBig', 'drop': 'jumpBig'}[move] ?? move,
      fade: fade,
      from: from,
    );
  }

  /// Shows [h], drawn at ([x], [y], [z]), [dt] seconds on.
  void pose(
    Hero h,
    double x,
    double y,
    double z,
    double dt, {
    CastStep cast = CastStep.none,
    bool pushing = false,
  }) {
    _in += dt;
    _faces?.advance(dt);
    // (Steps up are eased, not jerked.)
    _stepped = h.stepped * math.exp(-14 * dt);
    h.stepped = _stepped;
    root
      ..position = Vector3(x, y - _stepped, z)
      ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), h.facing)
      ..visible = h.state != HeroState.fallen;

    var rate = 1.0;
    var flying = false;
    switch (h.state) {
      case HeroState.rising:
        flying = true;
        _falling = 0;
        _play('rise', fade: 0.06, from: _takeOff);
        // (The clip's rise lasts as long as hers.)
        rate = (_apex - _takeOff) / (tuning.jumpSpeed / tuning.gravity);
        if (_moves.time + dt * rate > _apex) rate = 0;
      case HeroState.falling || HeroState.sliding:
        _falling += dt;
        if (_falling > 0.6) {
          _play('fall', fade: 0.25);
        } else {
          flying = true;
          if (_doing != 'rise') {
            _play('drop', fade: 0.12, from: _apex);
          }
          if (_moves.time + dt > _land - 0.12) rate = 0;
        }
      case HeroState.climbing:
        // (The move lifts her itself: her root hangs where she caught it,
        // and is put on the ledge as the move ends.)
        final c = h.climb!;
        _falling = 0;
        if (_doing != 'climb') {
          _from = Vector3(_wasAt.x - c.x, _wasAt.y - c.y, _wasAt.z - c.z);
        }
        _play(
          'climb',
          clip: c.run ? 'ledgeJumpUpRun' : 'ledgeJumpUp',
          // (No blend: the jump's own lift would come into it.)
          fade: 0,
        );
        final left = math.exp(-_in * 30);
        root.position = Vector3(c.x, c.y, c.z) + _from * left;
        rate = 0;
        _moves.update(c.time - _moves.time);
      case HeroState.ground || HeroState.fallen when _doing == 'climb':
        final run = h.speed > 1;
        _play(run ? 'run' : 'idle', fade: 0, from: run ? _runFrom : 0);
      case HeroState.ground || HeroState.fallen:
        _falling = 0;
        final v = h.speed;
        if (cast != CastStep.none) {
          // The clip's draw, quicker; held at its fullest; then the blow.
          _play('vapeCast', fade: 0.1, from: 0.45);
          const fullest = 0.12;
          if (cast == CastStep.blow) {
            rate = 1.6;
          } else {
            rate = (_blowAt - fullest - 0.45) / Caster.drawTime;
            if (_moves.time + dt * rate > _blowAt - fullest) rate = 0;
          }
        } else if (pushing) {
          _play('push');
          rate = Workings.pushSpeed / _pushes;
        } else if (h.landings != _landings && v < 1) {
          // (Standing: she takes the landing in her knees.)
          _play('land', fade: 0.05, from: h.landedAt > 9 ? 0.07 : 0.3);
        } else if (v > (_runs + _walks) / 2) {
          _play('run');
          rate = v / _runs;
        } else if (v > 0.2) {
          _play('walk');
          rate = v / _walks;
        } else if (_doing != 'land' || _in > 0.5) {
          _play('idle', fade: 0.18);
        }
    }
    _landings = h.landings;
    _moves.update(dt * rate);
    _wasAt = root.position.clone();
    // (Both hands on the edge: the wand is put away.)
    _wand.visible = h.state != HeroState.climbing;
    if (flying) {
      // (The clip lifts her itself: the game does that.)
      final u = ((_moves.time - _takeOff) / (_land - _takeOff)).clamp(0.0, 1.0);
      final p = _hips.position;
      _hips.position = Vector3(
        p.x,
        math.min(p.y - _rises * 4 * u * (1 - u), _hipsY * 1.25),
        p.z,
      );
    }
  }
}
