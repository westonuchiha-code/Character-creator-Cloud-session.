/// Her as she is drawn: the Character Creator's exported file, playing
/// its moves for what [Hero] is doing, the wand in her hand.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart';
import '../feel/tuning.dart';
import '../sim/hero.dart';
import '../sim/moving.dart';
import '../sim/spell.dart';
import '../sim/workings.dart';
import '../sim/tumble.dart';
import 'faces.dart';
import 'tumble_view.dart';

/// A jump of hers: when in its clip she leaves the ground, is highest and
/// comes down, and how high it lifts her.
class _Jump {
  _Jump(this.clip, this.takeOff, this.apex, this.land, this.height);
  final String clip;
  final double takeOff, apex, land, height;
}

class HeroView {
  HeroView._(
    this.root,
    this._moves,
    this._faces,
    Json extras,
    this.tuning,
    this._wand,
    Json mouth,
  ) : _hips = _find(root, 'hips')!,
      _hipsY = (extras['hipsY']! as num).toDouble(),
      _runs = _speedOf(extras, 'run'),
      _walks = _speedOf(extras, 'walk'),
      _pushes = _speedOf(extras, 'push') {
    final blown =
        (((extras['clips']! as Json)['vapeCast']! as Json)['events']! as List)
                .first
            as Json;
    _blowAt = (blown['t']! as num).toDouble();
    final o = (blown['offset']! as List).cast<num>();
    _lips = Vector3(o[0].toDouble(), o[1].toDouble(), o[2].toDouble());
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
    final about =
        ((extras['clips']! as Json)[_longJump]! as Json)['jump']! as Json;
    double at(String k) => (about[k]! as num).toDouble();
    _long = _Jump(
      _longJump,
      at('takeOff'),
      at('apex'),
      at('land'),
      at('height'),
    );
    _hop = _measured('jump');
    _jump = _hop;
    // How far before her root her hands are as she pushes.
    _moves.play('push', fade: 0);
    var hands = 0.0;
    const step = 1 / 30;
    for (var t = 0.0; t < _moves.clips['push']!.duration; t += step) {
      _moves.update(t == 0 ? 0 : step);
      root.visit(Matrix4.identity(), (n, w) {
        if (n.name == 'fingertip_L' ||
            n.name == 'fingertip_R' ||
            n.name == 'palm_L' ||
            n.name == 'palm_R') {
          hands = math.max(hands, w.transformed3(Vector3.zero()).z);
        }
      });
    }
    _handsAt = hands + 0.02;
    // (Her file says how big things in her mouth are, and with which face.)
    _gear = (mouth['gearScale']! as num).toDouble();
    _bitesFace = mouth['face']! as String;
    if (_moves.clips.containsKey(fallClip)) {
      _tumble = TumbleView(
        _moves,
        root,
        _hips,
        fall: tuning.fallShown,
        fallRate: tuning.fallRate,
        upRate: tuning.getUpRate,
      );
    }
    _moves.play('idle', fade: 0);
    _afterJump =
        (((extras['clips']! as Json)[_longJump]! as Json)['next']!
                as Json)['at']!
            as num;
  }

  /// Where in the run she is as she lands out of the running jump.
  late final num _afterJump;

  /// A small knock, on her feet (the creators have no stumble in a run:
  /// their battle flinch, from its recoil on).
  static const _flinch = 'hit';
  int _stumbles = 0;

  late final double _gear;
  late final String _bitesFace;

  static const _longJump = 'longJump@vape';

  /// Knocked down and up again (null: her file has no such moves).
  TumbleView? _tumble;
  TumbleMoves get tumbles => _tumble?.moves ?? const TumbleMoves();

  /// Whether she has her wand out.
  bool wandOut = true;

  late final Node _bites = _find(root, 'mouth')!;

  /// Puts [thing] between her lips, as its own file says ([inMouth]).
  void bite(Node thing, Json inMouth) {
    final at = (inMouth['position']! as List).cast<num>();
    final q = (inMouth['rotation']! as List).cast<num>();
    thing
      ..position = Vector3(at[0] * _gear, at[1] * _gear, at[2] * _gear)
      ..rotation = Quaternion(
        q[0].toDouble(),
        q[1].toDouble(),
        q[2].toDouble(),
        q[3].toDouble(),
      )
      ..scale = Vector3.all(_gear);
    _bites.add(thing);
    _faces?.held = _bitesFace;
  }

  /// Out of her mouth, where it is in the world and as big.
  void letGo(Node thing) {
    late Matrix4 at;
    root.visit(Matrix4.identity(), (n, world) {
      if (identical(n, thing)) at = world.clone();
    });
    _bites.children.remove(thing);
    at.decompose(thing.position, thing.rotation, thing.scale);
    _faces?.held = null;
  }

  /// Out of the run, and from standing; and the one she is in.
  late final _Jump _long, _hop;
  late _Jump _jump;
  late final double _handsAt;

  /// A jump the file gives no times for: read off her hips.
  _Jump _measured(String clip) {
    _moves.play(clip, fade: 0);
    final high = <double>[];
    const step = 1 / 60;
    for (var t = 0.0; t < _moves.clips[clip]!.duration; t += step) {
      _moves.update(t == 0 ? 0 : step);
      high.add(_hips.position.y);
    }
    final top = high.reduce(math.max), rest = high.first;
    final apex = high.indexOf(top);
    var off = apex, down = apex;
    while (off > 0 && high[off - 1] > rest + 0.01) {
      off--;
    }
    while (down < high.length - 1 && high[down + 1] > rest + 0.01) {
      down++;
    }
    return _Jump(clip, off * step, apex * step, down * step, top - rest);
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
      'land', 'jump', _longJump, 'vapeCast', 'ledgeJumpUp', 'ledgeJumpUpRun', //
    ]) {
      m.animations[once]!.loop = false;
    }
    m.animations[_flinch]?.loop = false;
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
      glb.extrasOf(glb.nodeNamed('mouth')!),
    );
  }

  final Node root;
  final Animator _moves;
  final Faces? _faces;
  final Tuning tuning;
  final Node _hips;
  final double _hipsY, _runs, _walks, _pushes;
  late final double _blowAt;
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
      clip ?? (move == 'rise' || move == 'drop' ? _jump.clip : move),
      fade: fade,
      from: from,
    );
  }

  double _leant = 0;
  Vector3 _leanWay = Vector3.zero();

  /// Her palms on the face of the crate, not in it: she is drawn that much
  /// further back.
  void _lean(Hero h, MovingBox? b, double dt) {
    var to = 0.0;
    if (b != null) {
      final dx = b.x - h.x, dz = b.z - h.z;
      final alongX = dx.abs() / b.halfX > dz.abs() / b.halfZ;
      _leanWay = alongX ? Vector3(dx.sign, 0, 0) : Vector3(0, 0, dz.sign);
      final gap = alongX ? dx.abs() - b.halfX : dz.abs() - b.halfZ;
      to = math.max(0, _handsAt - gap);
    }
    _leant += (to - _leant) * (1 - math.exp(-(b == null ? 10 : 25) * dt));
    root.position = root.position - _leanWay * _leant;
  }

  /// Shows [h], drawn at ([x], [y], [z]), [dt] seconds on.
  void pose(
    Hero h,
    double x,
    double y,
    double z,
    double dt, {
    CastStep cast = CastStep.none,
    MovingBox? pushed,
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
        if (_doing != 'rise') _jump = h.speed > 2.5 ? _long : _hop;
        _play('rise', fade: 0.08, from: _jump.takeOff);
        // (The clip's rise lasts as long as hers.)
        rate =
            (_jump.apex - _jump.takeOff) / (tuning.jumpSpeed / tuning.gravity);
        if (_moves.time + dt * rate > _jump.apex) rate = 0;
      case HeroState.falling || HeroState.sliding:
        _falling += dt;
        if (_falling > 0.6) {
          _play('fall', fade: 0.25);
        } else {
          flying = true;
          if (_doing != 'rise' && _doing != 'drop') {
            _jump = h.speed > 2.5 ? _long : _hop;
            _play('drop', fade: 0.12, from: _jump.apex);
          }
          if (_moves.time + dt > _jump.land - 0.12) rate = 0;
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
      case HeroState.down:
        _falling = 0;
        _doing = 'down';
        _tumble?.pose(h.tumble!, x, y - _stepped, z, dt);
        rate = 0;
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
        } else if (pushed != null) {
          _play('push');
          rate = Workings.pushSpeed / _pushes;
        } else if (h.stumbling > 0 && _moves.clips.containsKey(_flinch)) {
          if (h.stumbles != _stumbles) _doing = '';
          _play(_flinch, fade: 0.05, from: 0.04);
          rate = 1.4;
        } else if (h.landings != _landings && v < 1) {
          // (Standing: she takes the landing in her knees.)
          _play('land', fade: 0.05, from: h.landedAt > 9 ? 0.07 : 0.3);
        } else if (v > (_runs + _walks) / 2) {
          // (Out of the running jump: the foot it lands on.)
          final lands = _doing == 'rise' || _doing == 'drop';
          _play(
            'run',
            fade: lands ? 0.09 : 0.12,
            from: lands && _jump == _long ? _afterJump.toDouble() : 0,
          );
          rate = v / _runs;
        } else if (v > 0.2) {
          _play('walk');
          rate = v / _walks;
        } else if (_doing != 'land' || _in > 0.5) {
          _play('idle', fade: 0.18);
        }
    }
    _landings = h.landings;
    _stumbles = h.stumbles;
    if (h.state != HeroState.down) {
      _tumble?.over();
      _moves.update(dt * rate);
    }
    _wasAt = root.position.clone();
    // (Both hands on the edge: the wand is put away.)
    _wand.visible =
        wandOut &&
        h.state != HeroState.climbing &&
        h.state != HeroState.down &&
        pushed == null;
    _lean(h, pushed, dt);
    if (flying) {
      // (The clip lifts her itself: the game does that.)
      final j = _jump;
      final u = ((_moves.time - j.takeOff) / (j.land - j.takeOff)).clamp(
        0.0,
        1.0,
      );
      final p = _hips.position;
      _hips.position = Vector3(
        p.x,
        math.min(p.y - j.height * 4 * u * (1 - u), _hipsY * 1.25),
        p.z,
      );
    }
  }
}
