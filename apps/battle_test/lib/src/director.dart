/// The battle camera, directed like the PS1-era fights: every moment of
/// a turn gets its own shot (close-ups of whoever acts and whoever is
/// hit, wide views, pans across the field, circles round it), each one a
/// smooth eased move, cut or blended to from the last, never the same
/// kind twice in a row and never a still view.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

/// Where the fighters are, read live each frame (they move).
abstract class FieldView {
  /// Root position (on the ground) of fighter [id].
  Vector3 positionOf(String id);

  /// How tall it stands (a bat: the top of its flight).
  double heightOf(String id);

  /// Its middle height (chest, or a monster's body).
  double middleOf(String id);

  /// How far its body reaches round its root (a big spider's legs).
  double reachOf(String id) => 0.35;

  /// The ids still standing, each side.
  List<String> get party;
  List<String> get enemies;
}

/// The kinds of shot.
enum ShotKind {
  /// The fight's opening: a big sweep round the whole field, coming down.
  establish,

  /// A slow circle round the field.
  orbit,

  /// High three-quarter view of the whole field, drifting.
  wide,

  /// From the side, low, the view swinging across the field.
  pan,

  /// Over the acting friend's shoulder at the enemies (the menu shot).
  command,

  /// Close on whoever acts, pushing in.
  actorClose,

  /// Alongside a fighter as it runs in.
  follow,

  /// Close on whoever is hit, low.
  impact,

  /// From behind the target, back at the one acting.
  reverse,

  /// Round the party, rising: the win.
  victory,

  /// Rising high over the fallen party: the loss.
  defeat,
}

/// The moments of a turn the camera picks a shot for.
enum Beat {
  /// A friend is choosing a command (or a target).
  menu,

  /// Someone starts to act.
  start,

  /// Running in to strike.
  travel,

  /// The hit lands (or a spell, or a heal).
  impact,

  /// After the action, before the next turn.
  after,

  /// A spell being charged.
  cast,

  /// The enemy's turn begins.
  enemyStart,
}

/// The shots that suit each beat.
const shotsFor = <Beat, List<ShotKind>>{
  Beat.menu: [ShotKind.command],
  Beat.start: [ShotKind.actorClose, ShotKind.reverse, ShotKind.wide],
  Beat.travel: [ShotKind.follow, ShotKind.pan, ShotKind.wide],
  Beat.impact: [ShotKind.impact, ShotKind.reverse, ShotKind.wide],
  Beat.after: [ShotKind.wide, ShotKind.orbit, ShotKind.pan],
  Beat.cast: [ShotKind.actorClose, ShotKind.orbit],
  Beat.enemyStart: [ShotKind.actorClose, ShotKind.pan, ShotKind.orbit],
};

/// Picks a shot for [beat]: any that suits it, but never [last] again
/// (when the beat has another), the first choice more often.
ShotKind pickShot(Beat beat, math.Random rng, ShotKind? last) {
  final all = shotsFor[beat]!;
  final options = all.length > 1 ? all.where((k) => k != last).toList() : all;
  // Weighted: the first suits the beat best.
  final weights = [for (var i = 0; i < options.length; i++) i == 0 ? 2.0 : 1.0];
  var roll = rng.nextDouble() * weights.reduce((a, b) => a + b);
  for (var i = 0; i < options.length; i++) {
    roll -= weights[i];
    if (roll <= 0) return options[i];
  }
  return options.last;
}

/// A camera place: where it is, what it looks at, how wide.
class CamPose {
  CamPose(this.eye, this.look, this.fov);
  final Vector3 eye, look;
  final double fov;

  CamPose lerp(CamPose o, double t) => CamPose(
    eye + (o.eye - eye) * t,
    look + (o.look - look) * t,
    fov + (o.fov - fov) * t,
  );
}

/// One shot: its [kind], who it is about, which side it comes from
/// ([side] ±1), and how long its move takes ([duration]; it holds the
/// end after that, drifting slightly).
class Shot {
  Shot(
    this.kind, {
    this.actor,
    this.target,
    this.side = 1,
    this.duration = 3,
    this.angle = 0,
  });
  final ShotKind kind;
  final String? actor, target;
  final double side, duration;

  /// A start angle (radians) for the circling shots.
  final double angle;

  @override
  String toString() => '${kind.name}(${actor ?? ''}->${target ?? ''})';
}

double easeInOut(double u) {
  final x = u.clamp(0.0, 1.0);
  return -(math.cos(math.pi * x) - 1) / 2;
}

double easeOut(double u) {
  final x = u.clamp(0.0, 1.0);
  return 1 - (1 - x) * (1 - x) * (1 - x);
}

final _up = Vector3(0, 1, 0);

Vector3 _flat(Vector3 v) {
  final f = Vector3(v.x, 0, v.z);
  return f.length2 < 1e-9 ? Vector3(0, 0, -1) : f.normalized();
}

/// Right of looking along [d] (flat).
Vector3 _right(Vector3 d) => Vector3(-d.z, 0, d.x);

Vector3 _rotY(Vector3 v, double a) {
  final c = math.cos(a), s = math.sin(a);
  return Vector3(v.x * c + v.z * s, v.y, -v.x * s + v.z * c);
}

/// Plays shots on a [Camera].
class Director extends CameraRig {
  Director(this.field, {int seed = 7}) : rng = math.Random(seed);

  final FieldView field;
  final math.Random rng;

  @override
  final camera = Camera(fov: 50, near: 0.2);

  Shot? _shot, _from;
  double _t = 0, _fromT = 0, _blend = 0, _blendLength = 0;

  /// Seconds the camera has run (for the slight drift).
  double _clock = 0;

  /// A shake (metres), dying away.
  double _shake = 0;

  Shot? get shot => _shot;

  /// The kinds shown, oldest first (for tests and variety).
  final history = <ShotKind>[];

  ShotKind? get lastKind => history.isEmpty ? null : history.last;

  /// Shows [s]: a cut, or a blend over [blend] seconds from the shot
  /// before.
  void show(Shot s, {double blend = 0}) {
    s = clearSide(s);
    _from = blend > 0 ? _shot : null;
    _fromT = _t;
    _blend = blend;
    _blendLength = blend;
    _shot = s;
    _t = 0;
    history.add(s.kind);
    if (history.length > 40) history.removeAt(0);
  }

  /// The shots that come from one side of their subject, and may be
  /// turned to the other side when something is in the way.
  static const sided = {
    ShotKind.actorClose,
    ShotKind.follow,
    ShotKind.impact,
    ShotKind.reverse,
  };

  /// [s], or the same shot from the other side when that side has less
  /// in the way (another fighter between the camera and its subject, or
  /// the camera inside someone).
  Shot clearSide(Shot s) {
    if (!sided.contains(s.kind)) return s;
    final other = Shot(
      s.kind,
      actor: s.actor,
      target: s.target,
      side: -s.side,
      duration: s.duration,
      angle: s.angle,
    );
    final a = blockage(s), b = blockage(other);
    return b < a - 0.05 ? other : s;
  }

  /// How much is in the way of [s] over its move (0: a clear view).
  double blockage(Shot s) {
    var sum = 0.0;
    final subjects = {s.actor, s.target};
    for (final t in [0.0, s.duration * 0.5, s.duration]) {
      final p = pose(s, t);
      final ray = p.look - p.eye;
      final len = ray.length;
      if (len < 1e-6) continue;
      final dir = ray / len;
      for (final id in [...field.party, ...field.enemies]) {
        final r = field.reachOf(id) + 0.25;
        final c = field.positionOf(id) + _up * field.middleOf(id);
        // The camera inside it.
        final inside = (p.eye - c)..y *= 0.6;
        if (inside.length < r + 0.2) sum += 2;
        if (subjects.contains(id)) continue;
        // Between the camera and what it looks at.
        final along = (c - p.eye).dot(dir);
        if (along <= 0 || along >= len) continue;
        final miss = (p.eye + dir * along - c).length;
        if (miss < r) sum += (1 - miss / r) * (1 + field.reachOf(id));
      }
    }
    return sum;
  }

  /// A shot of a kind picked for [beat] (see [pickShot]), about [actor]
  /// and [target], coming from a side picked at random.
  Shot shotFor(
    Beat beat, {
    String? actor,
    String? target,
    double duration = 3,
  }) {
    final kind = pickShot(beat, rng, lastKind);
    return Shot(
      kind,
      actor: actor,
      target: target,
      side: rng.nextBool() ? 1 : -1,
      duration: duration,
      angle: rng.nextDouble() * 2 * math.pi,
    );
  }

  /// Shows a shot for [beat]; blends when it suits (a pan or circle
  /// carries on from where the camera is), else cuts.
  Shot direct(
    Beat beat, {
    String? actor,
    String? target,
    double duration = 3,
    double? blend,
  }) {
    final s = shotFor(beat, actor: actor, target: target, duration: duration);
    final b =
        blend ??
        switch (s.kind) {
          ShotKind.command => 0.6,
          ShotKind.orbit || ShotKind.pan || ShotKind.wide => 0.5,
          _ => 0.0,
        };
    show(s, blend: b);
    return s;
  }

  /// A jolt: a heavy hit lands.
  void shake(double metres) => _shake = math.max(_shake, metres);

  @override
  void update(double dt) {
    _clock += dt;
    _t += dt;
    _fromT += dt;
    _blend = math.max(0, _blend - dt);
    _shake *= math.exp(-dt * 9);
    final s = _shot;
    if (s == null) return;
    var p = pose(s, _t);
    final f = _from;
    if (f != null && _blend > 0) {
      p = pose(f, _fromT).lerp(p, easeInOut(1 - _blend / _blendLength));
    }
    _apply(p);
  }

  void _apply(CamPose p) {
    var eye = p.eye;
    if (_shake > 0.002) {
      eye =
          eye +
          Vector3(
            math.sin(_clock * 61) * _shake,
            math.sin(_clock * 47 + 1) * _shake * 0.7,
            math.sin(_clock * 53 + 2) * _shake,
          );
    }
    final d = p.look - eye;
    camera
      ..position = eye
      ..fov = p.fov
      ..yaw = math.atan2(-d.x, -d.z)
      ..pitch = math.atan2(d.y, math.sqrt(d.x * d.x + d.z * d.z));
  }

  Vector3 _centre(List<String> ids) {
    if (ids.isEmpty) return Vector3.zero();
    final c = Vector3.zero();
    for (final id in ids) {
      c.add(field.positionOf(id));
    }
    return c / ids.length.toDouble();
  }

  Vector3 get _fieldCentre {
    final all = [...field.party, ...field.enemies];
    return all.isEmpty ? Vector3.zero() : _centre(all);
  }

  /// How far a camera keeps from [id]'s root (past its legs' tips).
  double _clear(String id) {
    final r = field.reachOf(id);
    return r < 0.5 ? r : r * 1.45;
  }

  /// The pose of shot [s], [t] seconds in.
  CamPose pose(Shot s, double t) {
    final u = t / s.duration;
    final e = easeInOut(u);
    // A breath of drift after the move ends, so no view is ever still.
    final drift = math.max(0.0, t - s.duration) * 0.04;
    final centre = _fieldCentre;
    final party = _centre(field.party);
    final enemies = _centre(field.enemies);
    final a = s.actor, tg = s.target;
    switch (s.kind) {
      case ShotKind.establish:
        final ang = s.angle + 2.4 * easeOut(u) + drift;
        final r = 15 - 6 * e, h = 8.5 - 6.2 * e;
        return CamPose(
          centre + _rotY(Vector3(0, 0, r), ang) + _up * h,
          centre + _up * (0.4 + 0.4 * e),
          44,
        );
      case ShotKind.orbit:
        final c = a != null && tg == null ? field.positionOf(a) : centre;
        final close = a != null && tg == null;
        final ang = s.angle + s.side * (0.9 * e + drift * 3);
        final r = close ? 4.2 : 9.0 - 0.8 * e;
        final h = close ? 1.6 : 3.4 - 1.0 * e;
        return CamPose(
          c + _rotY(Vector3(0, 0, r), ang) + _up * h,
          c + _up * (close ? field.middleOf(a) : 0.8),
          close ? 40 : 48,
        );
      case ShotKind.wide:
        final yaw = s.angle + s.side * (0.25 * e + drift);
        return CamPose(
          centre + _rotY(Vector3(0, 0, 12.5 - 1.2 * e), yaw) + _up * 8.2,
          centre + _up * 0.3,
          38,
        );
      case ShotKind.pan:
        // From one flank, low; the look swings from one side to the other.
        final across = _flat(enemies - party);
        final r = _right(across) * s.side;
        final from = s.side > 0 ? enemies : party;
        final to = s.side > 0 ? party : enemies;
        final eye = centre + r * 7.5 + _up * 1.3 + across * (-1.2 + 2.4 * e);
        final look = from + (to - from) * e + _up * 0.9;
        return CamPose(eye, look, 46);
      case ShotKind.command:
        final at = a == null ? party : field.positionOf(a);
        final aim = tg == null ? enemies : field.positionOf(tg);
        final dir = _flat(aim - at);
        final r = _right(dir);
        // Over the shoulder, the friend low and to one side of the frame,
        // the enemies big beyond (the refs' framing); it sways a little.
        final sway = math.sin(_clock * 0.35) * 0.25;
        final eye =
            at -
            dir * (3.4 - 0.35 * e) +
            r * (1.7 + sway) * s.side +
            _up * (2.0 + 0.12 * math.sin(_clock * 0.27));
        final look =
            at +
            (aim - at) * 0.62 +
            r * 0.4 * s.side +
            _up * (tg == null ? 0.8 : field.middleOf(tg) * 0.9);
        return CamPose(eye, look, 52);
      case ShotKind.actorClose:
        final who = a ?? field.party.first;
        final at = field.positionOf(who);
        final h = field.heightOf(who);
        final aim = tg != null
            ? field.positionOf(tg)
            : (field.party.contains(who) ? enemies : party);
        final face = _flat(aim - at);
        // In front, turned a little to one side; it pushes in.
        final dir = _rotY(face, 0.55 * s.side);
        final dist = _clear(who) + (1.3 + 0.9 * h) * (1.2 - 0.3 * e) + drift;
        final mid = field.middleOf(who);
        return CamPose(
          at + dir * dist + _up * (mid + 0.25 * h - 0.15 * e),
          at + _up * (mid + 0.15 * h),
          36 - 4 * e,
        );
      case ShotKind.follow:
        final who = a ?? field.party.first;
        final at = field.positionOf(who);
        final aim = tg == null ? enemies : field.positionOf(tg);
        final dir = _flat(aim - at);
        final r = _right(dir) * s.side;
        return CamPose(
          at +
              r * (3.6 + field.reachOf(who)) -
              dir * (1.4 - 0.6 * e) +
              _up * 1.2,
          at + dir * 1.6 + _up * 0.9,
          44,
        );
      case ShotKind.impact:
        final who = tg ?? field.enemies.first;
        final at = field.positionOf(who);
        final h = field.heightOf(who);
        final from = a == null ? at + Vector3(0, 0, 4) : field.positionOf(a);
        // Off to the side of the blow (clear of whoever struck it), low
        // and close, easing back out as the hit lands.
        final dir = _rotY(_flat(from - at), 1.25 * s.side);
        final dist = _clear(who) + (1.5 + 1.0 * h) * (0.9 + 0.3 * e);
        return CamPose(
          at + dir * dist + _up * (0.35 + 0.25 * h),
          at + _up * field.middleOf(who),
          38 + 6 * e,
        );
      case ShotKind.reverse:
        final who = a ?? field.party.first;
        final other =
            tg ??
            (field.party.contains(who) ? field.enemies : field.party).first;
        final at = field.positionOf(who), from = field.positionOf(other);
        final dir = _flat(from - at);
        final r = _right(dir) * s.side;
        final hb = field.heightOf(other);
        return CamPose(
          from +
              dir * (_clear(other) + 1.5 + 0.6 * hb + 0.6 * e) +
              r * (1.1 + field.reachOf(other) * 0.5) +
              _up * (1.1 + 0.8 * hb),
          at + (from - at) * 0.25 + _up * field.middleOf(who),
          42,
        );
      case ShotKind.victory:
        final ang = s.angle + 1.3 * easeOut(u) + drift * 2;
        final dir = _flat(enemies - party);
        final base = math.atan2(dir.x, dir.z);
        return CamPose(
          party +
              _rotY(Vector3(0, 0, 5.2 - 1.4 * e), base + ang * 0.6 - 0.3) +
              _up * (0.9 + 0.8 * e),
          party + _up * 1.0,
          40,
        );
      case ShotKind.defeat:
        return CamPose(
          party + _up * (3.5 + 7 * e) + _flat(enemies - party) * (2 + 3 * e),
          party + _up * 0.2,
          46,
        );
    }
  }

  // The fight drives the camera: no dragging or zooming it.
  @override
  void drag(double dx, double dy) {}

  @override
  void zoom(double factor) {}

  @override
  void move(double forward, double strafe, double dt) {}
}
