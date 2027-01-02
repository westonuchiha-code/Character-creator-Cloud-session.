/// Plays an attack look (the creators' effects/attack_looks.json: what the
/// attacker does, what flies across, what happens on the other) with the
/// two monsters there are, whatever their size and whichever clips and
/// points they have.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart' show Json;
import 'effects_view.dart';
import 'monster_view.dart';

/// The looks' file.
const attackLooksPath = 'effects/attack_looks.json';

class _Step {
  _Step(this.j, this.at);
  final Json j;
  final double at;
  Effect? playing;

  /// How far out of a body towards the camera it is drawn.
  Vector3? out;
  bool begun = false, over = false;

  double get seconds => (j['seconds']! as num).toDouble();
  double get travel => (j['travel'] as num?)?.toDouble() ?? 0;
}

class AttackLookPlayer {
  AttackLookPlayer(
    Json look, {
    required this.attacker,
    required this.target,
    required this.effects,
    required this.camera,
    this.hits = 1,
    this.lands = true,
    this.hit,
    this.shake,
  }) : _look = look {
    final m = attacker;
    _home = Vector3(m.x, m.y, m.z);
    _there = Vector3(target.x, target.y, target.z);
    clip = m.can([...(look['clips']! as List).cast<String>(), 'attack']);
    final c = m.clips[clip]!;
    final move = look['move'] as Json?;
    double of(Json j, String k) => (j[k]! as num).toDouble();
    _kind = move?['kind'] as String?;
    final act = of(look, 'actAt');
    // When its clip can begin at the soonest, and how long the clip takes
    // to get to its moment: a little faster if it has to, and the rest of
    // the look that much later.
    final soonest = _kind == 'run' ? of(move!, 'arrive') : 0.0;
    final needs = c.loops ? 0.0 : c.lands ?? c.lasts * 0.5;
    final room = act - soonest;
    pace = needs > room ? math.min(1.6, needs / math.max(0.05, room)) : 1;
    _late = math.max(0, needs / pace - room);
    _clipAt = act + _late - needs / pace;
    _needs = needs / pace;
    final gap = (look['hitGap'] as num?)?.toDouble() ?? 0;
    final more = (hits - 1) * gap;
    _strike = of(look, 'strikeAt');
    _hits = [for (var k = 0; k < hits; k++) _strike + _late + k * gap];
    seconds = of(look, 'seconds') + _late + more;
    if (move != null) {
      _go = of(move, 'go') + (_kind == 'run' ? 0 : _late);
      _arrive = of(move, 'arrive') + (_kind == 'run' ? 0 : _late);
      _leave = of(move, 'leave') + _late + more;
      _back = of(move, 'back') + _late + more;
      // As near as its reach and the other's size allow.
      final far = (_there - _home).length;
      final reach = c.reach > 0 ? c.reach * 0.8 : m.size[2] * 0.5;
      _near = (1 - (reach + target.size[2] * 0.25) / math.max(0.1, far)).clamp(
        0.0,
        0.92,
      );
    }
    _lift = [
      for (final k in (look['lift'] as List?) ?? const [])
        ((k as List)[0] as num, k[1] as num),
    ];
    if (look['gone'] case final List g) {
      _gone = ((g[0] as num) + _late, (g[1] as num) + _late + more);
    }
    staysGone = look['staysGone'] == true;
    for (final s in (look['steps']! as List).cast<Json>()) {
      if (s['lands'] == true && !lands) continue;
      final at = of(s, 'at');
      if (s['eachHit'] == true) {
        for (var k = 0; k < hits; k++) {
          _steps.add(_Step(s, at + _late + k * gap));
        }
      } else {
        _steps.add(_Step(s, at + _late + (at > _strike ? more : 0)));
      }
    }
  }

  final Json _look;
  final MonsterView attacker, target;
  final EffectsView effects;
  final Camera camera;

  /// How often it hits, and whether it lands at all.
  final int hits;
  final bool lands;

  /// Hit [k] lands now.
  final void Function(int k)? hit;

  /// The picture shakes this hard, 0 to 1.
  final void Function(double by)? shake;

  /// The attacker's clip, and how fast it is played.
  late final String clip;
  late final double pace;
  late final double seconds;

  /// The attacker is not to be seen after it, until its next.
  late final bool staysGone;

  /// `side`, `target` or `attacker`: which way to look at it.
  String get view => _look['view']! as String;

  /// What the target plays if it is not hurt by it (the first it has).
  List<String> get targetClips =>
      ((_look['targetClips'] as List?) ?? const []).cast<String>();

  late final Vector3 _home, _there;
  late final double _late, _clipAt, _strike;
  late final List<double> _hits;
  String? _kind;
  double _go = 0, _arrive = 0, _leave = 0, _back = 0, _near = 0;
  late final List<(num, num)> _lift;
  (double, double)? _gone;
  final _steps = <_Step>[];
  var _hit = 0, _again = 1;

  /// How long the clip takes to get to its moment, as it is played.
  late final double _needs;
  var _doing = '';
  var _hidden = false;
  double _was = -1;

  double get _gap => (_there - _home).length;

  /// How big a monster counts as, for what is shown on it: the mean of
  /// its height and its greater width, with soft limits (the smallest are
  /// not covered, the biggest not drowned).
  static double measure(MonsterView m) {
    final v = 0.5 * m.size[1] + 0.5 * math.max(m.size[0].toDouble(), m.size[2]);
    if (v < 0.9) return 0.45 + 0.5 * v;
    if (v > 2.4) return 2.4 + 0.5 * (v - 2.4);
    return v;
  }

  void _play(String what, {double fade = 0.08}) {
    if (_doing == what) return;
    _doing = what;
    attacker.play(what, fade: fade);
  }

  /// Everything as it is [t] seconds in.
  void at(double t) {
    final m = attacker;
    // Where the attacker is.
    var k = 0.0, up = 0.0;
    if (_kind != null) {
      double ease(double v) => v * v * (3 - 2 * v);
      if (t >= _back) {
        k = 0;
      } else if (t >= _leave) {
        k = 1 - ease((t - _leave) / (_back - _leave));
      } else if (t >= _arrive) {
        k = 1;
      } else if (t >= _go) {
        final s = (t - _go) / (_arrive - _go);
        k = _kind == 'dash' ? s * s : ease(s);
        if (_kind == 'leap') up = math.sin(s * math.pi) * (0.5 + _gap * 0.22);
      }
    }
    up += _lifted(t - _late) * m.size[1];
    final to = _home + (_there - _home) * (_near * k);
    m
      ..x = to.x
      ..y = _home.y + (_there.y - _home.y) * (_near * k) + up
      ..z = to.z;
    // What it plays.
    if (t >= _clipAt && _was < _clipAt) {
      _play(clip);
    } else if (_kind == 'run' && t >= _go && t < _arrive) {
      _play('run');
    } else if (_kind != null && t >= _leave && _was < _leave) {
      _play('battleIdle');
    }
    final gone = _gone != null && t >= _gone!.$1 && t < _gone!.$2;
    hide(gone || (staysGone && t >= (_gone?.$1 ?? seconds)));
    // A further hit: its clip over again, in time to land with it.
    if (_again < _hits.length &&
        t >= math.max(_hits[_again - 1] + 0.05, _hits[_again] - _needs)) {
      _again++;
      if (!m.clips[clip]!.loops) {
        _doing = '';
        _play(clip, fade: 0.04);
      }
    }
    while (_hit < _hits.length && t >= _hits[_hit]) {
      hit?.call(_hit++);
    }
    for (final s in _steps) {
      if (s.over) continue;
      if (!s.begun && t >= s.at) _begin(s);
      if (s.begun) _move(s, t);
    }
    _was = t;
  }

  /// The attacker drawn or not (what clings to it with it).
  void hide(bool gone) {
    if (gone == _hidden) return;
    _hidden = gone;
    // (All but nothing: a size of none cannot be drawn with.)
    attacker.root.scale = Vector3.all(gone ? 0.001 : 1);
    if (gone) {
      attacker.letGo();
    } else {
      attacker.cling(effects);
    }
  }

  /// Done, or broken off: nothing of it goes on.
  void end() {
    for (final s in _steps) {
      if (s.begun && !s.over && s.j['loop'] == true) s.playing?.stop();
      s.over = true;
    }
    if (!staysGone) hide(false);
  }

  /// How high the look lifts it, in its own heights.
  double _lifted(double t) {
    if (_lift.isEmpty || t <= _lift.first.$1) {
      return _lift.isEmpty ? 0 : _lift.first.$2.toDouble();
    }
    for (var i = 1; i < _lift.length; i++) {
      final (t0, v0) = _lift[i - 1];
      final (t1, v1) = _lift[i];
      if (t <= t1) return v0 + (v1 - v0) * (t - t0) / (t1 - t0);
    }
    return _lift.last.$2.toDouble();
  }

  /// The place [id], brought out of the body it is in towards the
  /// camera: what is aimed at it ends in front of it, not inside.
  Vector3 _front(String id) {
    final (m, at) = _place(id);
    if (m == null || id.endsWith('feet')) return at;
    final to = camera.position - at, out = m.size[2] * 0.45;
    return to.length > out * 1.5 ? at + to.normalized() * out : at;
  }

  (MonsterView?, Vector3) _place(String id) {
    final m = id.startsWith('attacker')
        ? attacker
        : id.startsWith('target')
        ? target
        : null;
    if (m == null) {
      final mid = (_home + _there) * 0.5;
      return (null, Vector3(mid.x, mid.y + 0.02, mid.z));
    }
    // (The ground under one that has left it is where it stood.)
    final ground = identical(m, attacker) ? _home.y : _there.y;
    return (
      m,
      switch (id.substring(id.indexOf('.') + 1)) {
        'mouth' => m.where('mouth'),
        'feet' => Vector3(m.x, ground + 0.02, m.z),
        'head' => m.where('head_top'),
        _ => m.middle,
      },
    );
  }

  Vector3 _where(_Step s, double t) {
    final j = s.j;
    final (m, from) = _place(j['from']! as String);
    var at = from;
    if (j['to'] case final String to) {
      final along = (j['along']! as List).cast<num>();
      final k = s.travel > 0 ? ((t - s.at) / s.travel).clamp(0.0, 1.0) : 0.0;
      final f = along[0] + (along[1] - along[0]) * k;
      final way = _place(to).$2 - from;
      final arc = (j['arc'] as num?)?.toDouble() ?? 0;
      at = from + way * f + Vector3(0, arc * way.length * 4 * f * (1 - f), 0);
    }
    final up = (j['up'] as num?)?.toDouble() ?? 0;
    return at + Vector3(0, up * (m == null ? _gap : measure(m)), 0);
  }

  void _begin(_Step s) {
    s.begun = true;
    final j = s.j;
    if (j['shake'] case final num by) shake?.call(by.toDouble());
    final name = j['effect']! as String;
    if (!effects.has(name)) {
      s.over = true;
      return;
    }
    final (m, _) = _place(j['from']! as String);
    var wide = (j['size']! as num).toDouble();
    wide *= switch (j['sizeOf']) {
      'gap' => _gap,
      'metres' => 1.0,
      _ => m == null ? _gap : measure(m),
    };
    var at = _where(s, s.at);
    Vector3? way;
    double? lie;
    if (j['flat'] == true) {
      lie = math.atan2(-(_there.z - _home.z), _there.x - _home.x);
    } else if (j['aimed'] == true) {
      final to = j['to'] as String?;
      final line = to == null
          ? target.middle - attacker.middle
          : _front(to) - _place(j['from']! as String).$2;
      if (line.length > 0.01) way = line.normalized();
    } else if (m != null && (j['from']! as String).endsWith('feet') == false) {
      // A card on a body: towards the camera, out of the body, and as big
      // as it would be in the middle of it.
      final out = m.size[2] * 0.4, to = camera.position - at;
      if (to.length > out * 1.5) {
        s.out = to.normalized() * out;
        wide *= 1 - out / to.length;
      }
    }
    final tint = int.parse((j['tint']! as String).substring(1), radix: 16);
    final loop = j['loop'] == true;
    s.playing = effects.play(
      name,
      at + (s.out ?? Vector3.zero()),
      wide: wide,
      way: way,
      lie: lie,
      tint: tint,
      // (A one-shot holds its last picture for what is left of its time.)
      held: loop ? 0 : math.max(0, s.seconds - effects.lasts(name)),
    );
  }

  void _move(_Step s, double t) {
    final e = s.playing;
    if (e == null) return;
    if (t >= s.at + s.seconds) {
      if (s.j['loop'] == true) e.stop();
      s.over = true;
      return;
    }
    if (s.travel > 0) e.at = _where(s, t) + (s.out ?? Vector3.zero());
  }
}
