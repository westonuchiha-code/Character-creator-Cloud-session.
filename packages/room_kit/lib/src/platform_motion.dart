/// How a moving platform moves: its kind and numbers ([PlatformMotion],
/// a room's .glb carries them as `extras.motion`), and where it is at any
/// moment ([platformAt]). Plain Dart, nothing else needed: a Dart game
/// can use this file as it is; EXPORTS.md ("Moving platforms") writes
/// the same sums out for any other engine.
///
/// Metres and seconds. Everything is measured from where the platform
/// rests (the middle of its top), in its own object's space: +y up, +z
/// the way the object faces.
library;

import 'dart:math' as math;

/// A place or a step: across, up, along (metres).
typedef PlatformPoint = (double, double, double);

/// The ways a platform moves.
enum PlatformKind {
  glide('Glide', 'To a point and back, waiting at each end'),
  circle('Circle', 'Round and round a middle'),
  ride('Ride', 'Goes when someone stands on it, back when they step off'),
  sink('Sink', 'Sinks while stood on, comes up again when left'),
  crumble('Crumble', 'Shakes when stood on, falls, and comes back later'),
  spring('Spring', 'Throws whoever steps on it up'),
  swing('Swing', 'Hung on two chains, swinging'),
  blink('Blink', 'There, then gone, round and round, with a flicker first'),
  path('Path', 'Round a loop of points'),
  crush('Crush', 'Waits up high, shakes, slams down, winds back up'),
  turn('Turn', 'Turns round and round, its rider carried with it'),
  drop('Drop', 'A bridge hung up out of the way, let down by a lever');

  const PlatformKind(this.label, this.about);
  final String label, about;

  static PlatformKind? named(Object? v) {
    for (final k in values) {
      if (k.name == v) return k;
    }
    return null;
  }

  /// Whether it goes by its own clock (so [PlatformMotion.phase] puts
  /// several out of step).
  bool get clock => switch (this) {
    glide || circle || swing || blink || path || crush || turn => true,
    _ => false,
  };

  /// What sets it off: `clock`, `rider` (someone standing on it) or
  /// `switch` (its state set to `on`).
  String get starts => clock
      ? 'clock'
      : this == drop
      ? 'switch'
      : 'rider';
}

double _r(double v) => (v * 10000).round() / 10000;
double _num(Object? v, double or) => v is num && v.isFinite ? v.toDouble() : or;

/// How one platform moves: its [kind] and the numbers that kind uses
/// (the others are at their defaults and not written out).
///
/// The defaults are the owner's Rat Quest's, whose hero is 1.1 tall, made
/// half as big again for people 1.7 tall; the times are the same.
class PlatformMotion {
  const PlatformMotion({
    this.kind = PlatformKind.glide,
    this.to = const (3, 0, 0),
    this.speed = 3,
    this.pause = 1.5,
    this.radius = 1.5,
    this.depth = 3.75,
    this.hold = 2,
    this.back = 1.5,
    this.launch = 4,
    this.arc = 0.6,
    this.period = 3.2,
    this.hang = 2,
    this.path = const [(3, 0, 0), (3, 1, -3), (0, 1, -3)],
    this.rise = 2.5,
    this.about = const (0, 0, 0),
    this.spin = 0.7854,
    this.stops = 0,
    this.phase = 0,
    this.on = true,
  });

  /// A [kind] with that kind's own defaults.
  factory PlatformMotion.of(PlatformKind kind) => switch (kind) {
    PlatformKind.glide => const PlatformMotion(),
    PlatformKind.circle => const PlatformMotion(kind: PlatformKind.circle),
    PlatformKind.ride => const PlatformMotion(
      kind: PlatformKind.ride,
      pause: 1,
    ),
    PlatformKind.sink => const PlatformMotion(
      kind: PlatformKind.sink,
      speed: 1.8,
    ),
    PlatformKind.crumble => const PlatformMotion(
      kind: PlatformKind.crumble,
      hold: 0.7,
      back: 3,
      depth: 9,
    ),
    PlatformKind.spring => const PlatformMotion(kind: PlatformKind.spring),
    PlatformKind.swing => const PlatformMotion(kind: PlatformKind.swing),
    PlatformKind.blink => const PlatformMotion(kind: PlatformKind.blink),
    PlatformKind.path => const PlatformMotion(kind: PlatformKind.path),
    PlatformKind.crush => const PlatformMotion(
      kind: PlatformKind.crush,
      hold: 1.6,
      pause: 0.8,
      depth: 4.5,
      speed: 2.25,
    ),
    PlatformKind.turn => const PlatformMotion(
      kind: PlatformKind.turn,
      pause: 1,
    ),
    PlatformKind.drop => const PlatformMotion(
      kind: PlatformKind.drop,
      on: false,
    ),
  };

  final PlatformKind kind;

  /// glide, ride: the far end.
  final PlatformPoint to;

  /// glide, circle, ride, sink, path: metres a second along its way;
  /// crush: winding back up.
  final double speed;

  /// glide: seconds waiting at each end; ride: seconds after it is left
  /// before it goes back; crush: seconds sitting down; turn: seconds at each stop.
  final double pause;

  /// circle: metres.
  final double radius;

  /// sink, crush: how far down; crumble: how far it falls before it is
  /// gone.
  final double depth;

  /// blink: seconds there; crumble: seconds shaking before it falls;
  /// crush: seconds waiting up.
  final double hold;

  /// blink, crumble: seconds gone.
  final double back;

  /// spring: how high it throws (metres; the game's own gravity makes
  /// the speed of it: `sqrt(2 * gravity * launch)`).
  final double launch;

  /// swing: radians each way, seconds there and back, and the chains'
  /// length.
  final double arc, period, hang;

  /// path: the points after where it rests; from the last it goes back
  /// to there.
  final List<PlatformPoint> path;

  /// drop: how far up it hangs.
  final double rise;

  /// turn: the upright axis it turns about, from its middle (its height
  /// is not used); radians a second (above 0: to the left, seen from
  /// above); and how many times it stops in a whole turn, [pause]
  /// seconds each (0: it never does).
  final PlatformPoint about;
  final double spin;
  final int stops;

  /// How far round its loop it starts, 0 to 1 (clock kinds).
  final double phase;

  /// Whether it works from the start (its object's state `on`).
  final bool on;

  /// Fixed: metres a second a second a crumbling one and a crusher fall
  /// at, seconds of warning, how far it shakes (metres each way), seconds
  /// before a spring throws again, seconds a bridge takes to come down
  /// and to be wound up again.
  static const crumbleFall = 30.0, crushFall = 45.0;
  static const blinkWarn = 0.6, crushWarn = 0.5;
  static const shakeBy = 0.06, springRest = 0.35;
  static const dropTime = 0.55, windTime = 3.0;

  /// The least and most of each number.
  static const minSpeed = 0.25, maxSpeed = 8.0;
  static const minTime = 0.1, maxTime = 20.0;
  static const maxReach = 40.0, minArc = 0.1, maxArc = 1.2;
  static const minPeriod = 1.0, maxPeriod = 12.0;
  static const minHang = 0.5, maxHang = 12.0, maxLaunch = 12.0;
  static const maxPoints = 8, maxSpin = 3.2, maxStops = 24;

  PlatformMotion copyWith({
    PlatformPoint? to,
    double? speed,
    double? pause,
    double? radius,
    double? depth,
    double? hold,
    double? back,
    double? launch,
    double? arc,
    double? period,
    double? hang,
    List<PlatformPoint>? path,
    double? rise,
    PlatformPoint? about,
    double? spin,
    int? stops,
    double? phase,
    bool? on,
  }) => PlatformMotion(
    kind: kind,
    to: to ?? this.to,
    speed: speed ?? this.speed,
    pause: pause ?? this.pause,
    radius: radius ?? this.radius,
    depth: depth ?? this.depth,
    hold: hold ?? this.hold,
    back: back ?? this.back,
    launch: launch ?? this.launch,
    arc: arc ?? this.arc,
    period: period ?? this.period,
    hang: hang ?? this.hang,
    path: path ?? this.path,
    rise: rise ?? this.rise,
    about: about ?? this.about,
    spin: spin ?? this.spin,
    stops: stops ?? this.stops,
    phase: phase ?? this.phase,
    on: on ?? this.on,
  );

  /// The same with its way [k] as long (its times and speeds as they
  /// are). One that turns goes all the way round or not at all.
  PlatformMotion scaled(double k) {
    PlatformPoint p(PlatformPoint a) =>
        (_r(a.$1 * k), _r(a.$2 * k), _r(a.$3 * k));
    return switch (kind) {
      PlatformKind.glide || PlatformKind.ride => copyWith(to: p(to)),
      PlatformKind.circle => copyWith(radius: _r(radius * k)),
      PlatformKind.sink ||
      PlatformKind.crumble ||
      PlatformKind.crush => copyWith(depth: _r(depth * k)),
      PlatformKind.swing => copyWith(arc: _r(arc * k)),
      PlatformKind.path => copyWith(path: [for (final a in path) p(a)]),
      PlatformKind.drop => copyWith(rise: _r(rise * k)),
      PlatformKind.turn => k < 1 ? copyWith(spin: 0) : this,
      PlatformKind.spring || PlatformKind.blink => this,
    };
  }

  /// Every number in its range and to a tenth of a millimetre, as a file
  /// holds it.
  PlatformMotion tidied() {
    double reach(double v) => _r(v.clamp(0.0, maxReach));
    double time(double v) => _r(v.clamp(0.0, maxTime));
    PlatformPoint p(PlatformPoint a) => (
      _r(a.$1.clamp(-maxReach, maxReach)),
      _r(a.$2.clamp(-maxReach, maxReach)),
      _r(a.$3.clamp(-maxReach, maxReach)),
    );
    return copyWith(
      to: p(to),
      speed: _r(speed.clamp(minSpeed, maxSpeed)),
      pause: time(pause),
      radius: reach(radius),
      depth: reach(depth),
      hold: _r(hold.clamp(minTime, maxTime)),
      back: _r(back.clamp(minTime, maxTime)),
      launch: _r(launch.clamp(0.0, maxLaunch)),
      arc: _r(arc.clamp(0.0, maxArc)),
      period: _r(period.clamp(minPeriod, maxPeriod)),
      hang: _r(hang.clamp(minHang, maxHang)),
      path: [for (final a in path.take(maxPoints)) p(a)],
      rise: reach(rise),
      about: p((about.$1, 0, about.$3)),
      spin: _r(spin.clamp(-maxSpin, maxSpin)),
      stops: stops.clamp(0, maxStops),
      phase: _r(((phase % 1) + 1) % 1),
    );
  }

  /// Seconds a whole round takes (0: it has none, it waits for a rider or
  /// a switch).
  double get loop => switch (kind) {
    PlatformKind.glide => 2 * (_length(to) / speed + pause),
    PlatformKind.circle => 2 * math.pi * radius / speed,
    PlatformKind.path => pathLength / speed,
    PlatformKind.swing => period,
    PlatformKind.blink => hold + back,
    PlatformKind.turn =>
      spin == 0 ? 0 : 2 * math.pi / spin.abs() + stops * pause,
    PlatformKind.crush =>
      hold + math.sqrt(2 * depth / crushFall) + pause + depth / speed,
    _ => 0,
  };

  /// path: metres all the way round.
  double get pathLength {
    var sum = 0.0;
    for (final (a, b) in _legs) {
      sum += _between(a, b);
    }
    return sum;
  }

  List<(PlatformPoint, PlatformPoint)> get _legs {
    final all = [const (0.0, 0.0, 0.0), ...path];
    return [
      for (var i = 0; i < all.length; i++) (all[i], all[(i + 1) % all.length]),
    ];
  }

  /// The way it goes, as points from where it rests, close enough
  /// together to draw (one point: it stays where it is). Joined up, but
  /// for a [closed] one's last to its first.
  List<PlatformPoint> get way => switch (kind) {
    PlatformKind.glide || PlatformKind.ride => [const (0, 0, 0), to],
    PlatformKind.circle => [
      for (var i = 0; i < 32; i++) _circleAt(i / 32 * 2 * math.pi),
    ],
    PlatformKind.sink ||
    PlatformKind.crumble ||
    PlatformKind.crush => [const (0, 0, 0), (0, -depth, 0)],
    PlatformKind.swing => [for (var i = -8; i <= 8; i++) _swingAt(arc * i / 8)],
    PlatformKind.path => [const (0, 0, 0), ...path],
    PlatformKind.drop => [(0, rise, 0), const (0, 0, 0)],
    PlatformKind.turn =>
      _length(about) < 1e-9 || spin == 0
          ? const [(0, 0, 0)]
          : [for (var i = 0; i < 32; i++) turnedBy(i / 16 * math.pi)],
    PlatformKind.spring || PlatformKind.blink => const [(0, 0, 0)],
  };

  /// Whether [way] ends where it began.
  bool get closed =>
      kind == PlatformKind.circle ||
      kind == PlatformKind.path ||
      (kind == PlatformKind.turn && way.length > 1);

  /// turn: where its middle is, turned by [a] radians.
  PlatformPoint turnedBy(double a) {
    final (x, _, z) = _spun(about, a);
    return (about.$1 - x, 0, about.$3 - z);
  }

  PlatformPoint _circleAt(double a) =>
      (radius * math.cos(a), 0, -radius * math.sin(a));
  PlatformPoint _swingAt(double a) =>
      (hang * math.sin(a), hang * (1 - math.cos(a)), 0);

  Map<String, Object?> toJson() {
    List<double> p(PlatformPoint a) => [a.$1, a.$2, a.$3];
    return {
      'kind': kind.name,
      'starts': kind.starts,
      'on': on,
      ...switch (kind) {
        PlatformKind.glide => {'to': p(to), 'speed': speed, 'pause': pause},
        PlatformKind.circle => {'radius': radius, 'speed': speed},
        PlatformKind.ride => {'to': p(to), 'speed': speed, 'pause': pause},
        PlatformKind.sink => {'depth': depth, 'speed': speed},
        PlatformKind.crumble => {
          'hold': hold,
          'back': back,
          'depth': depth,
          'fall': crumbleFall,
        },
        PlatformKind.spring => {'launch': launch, 'again': springRest},
        PlatformKind.swing => {'arc': arc, 'period': period, 'hang': hang},
        PlatformKind.blink => {'hold': hold, 'back': back},
        PlatformKind.path => {
          'path': [for (final a in path) p(a)],
          'speed': speed,
        },
        PlatformKind.crush => {
          'hold': hold,
          'depth': depth,
          'fall': crushFall,
          'pause': pause,
          'speed': speed,
        },
        PlatformKind.turn => {
          'about': p(about),
          'spin': spin,
          'stops': stops,
          'pause': pause,
        },
        PlatformKind.drop => {'rise': rise, 'time': dropTime, 'wind': windTime},
      },
      if (kind.clock) ...{'phase': phase, 'loop': _r(loop)},
      // (What tells a player it is about to go.)
      ...switch (kind) {
        PlatformKind.blink => {
          'warning': {'look': 'flicker', 'seconds': blinkWarn},
        },
        PlatformKind.crumble => {
          'warning': {'look': 'shake', 'seconds': hold, 'by': shakeBy},
        },
        PlatformKind.crush => {
          'warning': {'look': 'shake', 'seconds': crushWarn, 'by': shakeBy},
        },
        _ => const <String, Object?>{},
      },
    };
  }

  /// Reads a platform's motion back (null: not one).
  static PlatformMotion? fromJson(Object? j) {
    if (j is! Map) return null;
    final kind = PlatformKind.named(j['kind']);
    if (kind == null) return null;
    final d = PlatformMotion.of(kind);
    PlatformPoint? p(Object? v) => v is List && v.length == 3
        ? (_num(v[0], 0), _num(v[1], 0), _num(v[2], 0))
        : null;
    return d
        .copyWith(
          to: p(j['to']),
          speed: _num(j['speed'], d.speed),
          pause: _num(j['pause'], d.pause),
          radius: _num(j['radius'], d.radius),
          depth: _num(j['depth'], d.depth),
          hold: _num(j['hold'], d.hold),
          back: _num(j['back'], d.back),
          launch: _num(j['launch'], d.launch),
          arc: _num(j['arc'], d.arc),
          period: _num(j['period'], d.period),
          hang: _num(j['hang'], d.hang),
          rise: _num(j['rise'], d.rise),
          about: p(j['about']),
          spin: _num(j['spin'], d.spin),
          stops: _num(j['stops'], 0).round(),
          phase: _num(j['phase'], d.phase),
          path: j['path'] is List
              ? [for (final a in j['path'] as List) ?p(a)]
              : null,
          on: j['on'] is bool ? j['on'] as bool : null,
        )
        .tidied();
  }

  @override
  bool operator ==(Object other) =>
      other is PlatformMotion && '${other.toJson()}' == '${toJson()}';

  @override
  int get hashCode => '${toJson()}'.hashCode;
}

double _length(PlatformPoint a) =>
    math.sqrt(a.$1 * a.$1 + a.$2 * a.$2 + a.$3 * a.$3);
double _between(PlatformPoint a, PlatformPoint b) =>
    _length((b.$1 - a.$1, b.$2 - a.$2, b.$3 - a.$3));
PlatformPoint _mix(PlatformPoint a, PlatformPoint b, double k) => (
  a.$1 + (b.$1 - a.$1) * k,
  a.$2 + (b.$2 - a.$2) * k,
  a.$3 + (b.$3 - a.$3) * k,
);

/// [p] turned [a] radians about +y.
PlatformPoint _spun(PlatformPoint p, double a) {
  final c = math.cos(a), s = math.sin(a);
  return (p.$1 * c + p.$3 * s, p.$2, -p.$1 * s + p.$3 * c);
}

/// Slow at both ends, 0 to 1.
double _smooth(double f) => f * f * (3 - 2 * f);

/// What one platform remembers from one moment to the next: a game keeps
/// one for each, new when its room is loaded.
class PlatformState {
  PlatformState(PlatformMotion motion) : on = motion.on;

  /// Whether it works: its object's state `on`. A lever, a plate or any
  /// other link sets it. Off, it stands still where it is (a bridge is
  /// wound back up).
  bool on;

  /// Seconds it has worked.
  double time = 0;

  /// ride, drop: how far along (0 to 1). ride: seconds since it was left.
  double along = 0, off = 0;

  /// sink: how deep it is.
  double down = 0;

  /// crumble: 0 still, 1 shaking, 2 falling, 3 gone; and for how long.
  /// drop: how long it has lain.
  int stage = 0;
  double stageTime = 0;

  /// spring: seconds until it can throw again, and how squashed it is.
  double rest = 0, squash = 0;

  /// Where it was the moment before (null: this is its first).
  PlatformPoint? last;
  double lastTurn = 0;
}

/// Where a platform is and what it does this moment.
class PlatformNow {
  const PlatformNow(
    this.offset, {
    this.moved = const (0, 0, 0),
    this.solid = true,
    this.shown = true,
    this.shake = const (0, 0),
    this.squash = 0,
    this.launch = 0,
    this.falling = false,
    this.chain = 0,
    this.turn = 0,
    this.turned = 0,
  });

  /// From where it rests.
  final PlatformPoint offset;

  /// How far it went since the moment before: whoever stands on it goes
  /// as far.
  final PlatformPoint moved;

  /// Whether anyone can stand on it or bump into it, and whether it is
  /// drawn.
  final bool solid, shown;

  /// How far its picture is shaken aside (x, z; its solid box stays), and
  /// how far a spring is squashed down (0 to 1).
  final (double, double) shake;
  final double squash;

  /// A spring threw its rider this moment: how high (0: it did not).
  final double launch;

  /// Falling: a crusher or a bridge comes down on what is under it.
  final bool falling;

  /// swing: its chains' turn about z, radians.
  final double chain;

  /// turn: how far it is turned about +y (radians), and how far since the
  /// moment before: whoever stands on it turns as far ([carry]).
  final double turn, turned;

  /// Where someone standing at [at] the moment before (from where the
  /// platform rests, in its object's space) is carried to.
  PlatformPoint carry(PlatformPoint at) {
    final was = (
      offset.$1 - moved.$1,
      offset.$2 - moved.$2,
      offset.$3 - moved.$3,
    );
    final (x, y, z) = _spun((
      at.$1 - was.$1,
      at.$2 - was.$2,
      at.$3 - was.$3,
    ), turned);
    return (offset.$1 + x, offset.$2 + y, offset.$3 + z);
  }
}

/// Moves a platform on by [dt] seconds. [ridden]: whether someone stood
/// on it as the moment began. [state] is its own, changed here; a [dt] of
/// 0 says where it is now.
PlatformNow platformAt(
  PlatformMotion motion,
  PlatformState state,
  double dt,
  bool ridden,
) {
  final m = motion, s = state;
  if (s.on) s.time += dt;
  final t = s.time;
  // (Seconds into its loop, its phase added.)
  final loop = m.loop;
  final at = loop > 1e-9 ? ((t / loop + m.phase) % 1) * loop : 0.0;
  var offset = const (0.0, 0.0, 0.0);
  var solid = true, shown = true, falling = false;
  var shake = (0.0, 0.0);
  var launch = 0.0, chain = 0.0, turn = 0.0;
  // (A shiver [by] metres each way.)
  (double, double) shiver(double by) =>
      (by * math.sin(t * 67), by * math.cos(t * 51));

  switch (m.kind) {
    case PlatformKind.glide:
      final go = _length(m.to) / m.speed;
      if (go > 1e-9) {
        // (Waiting, going, waiting, coming back.)
        final f = at < m.pause
            ? 0.0
            : at < m.pause + go
            ? (at - m.pause) / go
            : at < 2 * m.pause + go
            ? 1.0
            : 1 - (at - 2 * m.pause - go) / go;
        offset = _mix(offset, m.to, _smooth(f.clamp(0.0, 1.0)));
      }
    case PlatformKind.circle:
      if (m.radius > 0) offset = m._circleAt(at / loop * 2 * math.pi);
    case PlatformKind.ride:
      final len = _length(m.to);
      if (s.on && len > 1e-9) {
        final step = dt * m.speed / len;
        if (ridden) {
          s.off = 0;
          s.along = math.min(1, s.along + step);
        } else {
          s.off += dt;
          if (s.off > m.pause) s.along = math.max(0, s.along - step);
        }
      }
      offset = _mix(offset, m.to, _smooth(s.along));
    case PlatformKind.sink:
      if (s.on) {
        s.down = ridden
            ? math.min(m.depth, s.down + m.speed * dt)
            : math.max(0, s.down - 0.6 * m.speed * dt);
      }
      offset = (0, -s.down, 0);
    case PlatformKind.crumble:
      if (s.on) {
        s.stageTime += dt;
        if (s.stage == 0 && ridden) {
          s
            ..stage = 1
            ..stageTime = 0;
        } else if (s.stage == 1 && s.stageTime >= m.hold) {
          s
            ..stage = 2
            ..stageTime = 0;
        } else if (s.stage == 2 &&
            0.5 * PlatformMotion.crumbleFall * s.stageTime * s.stageTime >=
                m.depth) {
          s
            ..stage = 3
            ..stageTime = 0;
        } else if (s.stage == 3 && s.stageTime >= m.back) {
          s
            ..stage = 0
            ..stageTime = 0;
        }
      }
      if (s.stage == 1) {
        // (Harder as it is about to go.)
        final k = (s.stageTime / m.hold).clamp(0.0, 1.0);
        shake = shiver(PlatformMotion.shakeBy * (0.4 + 0.6 * k));
      }
      if (s.stage == 2) {
        final y = 0.5 * PlatformMotion.crumbleFall * s.stageTime * s.stageTime;
        offset = (0, -math.min(m.depth, y), 0);
        falling = true;
      }
      solid = s.stage < 2;
      shown = s.stage < 3;
    case PlatformKind.spring:
      if (s.on) {
        s.rest = math.max(0, s.rest - dt);
        s.squash = math.max(0, s.squash - 6 * dt);
        if (ridden && s.rest == 0) {
          launch = m.launch;
          s
            ..rest = PlatformMotion.springRest
            ..squash = 1;
        }
      }
    case PlatformKind.swing:
      chain = m.arc * math.sin(2 * math.pi * at / m.period);
      offset = m._swingAt(chain);
    case PlatformKind.blink:
      solid = at < m.hold;
      // (Its last moment there: drawn and not, seven times a second.)
      final going = solid && at > m.hold - PlatformMotion.blinkWarn;
      shown = solid && !(going && (at * 14).floor().isOdd);
    case PlatformKind.path:
      var d = at * m.speed;
      final legs = m._legs;
      for (final (i, (a, b)) in legs.indexed) {
        final len = _between(a, b);
        if (d <= len || i == legs.length - 1) {
          offset = len > 1e-9 ? _mix(a, b, (d / len).clamp(0.0, 1.0)) : a;
          break;
        }
        d -= len;
      }
    case PlatformKind.crush:
      const g = PlatformMotion.crushFall;
      final fall = math.sqrt(2 * m.depth / g);
      final a = at - m.hold, b = a - fall, c = b - m.pause;
      final double down;
      if (a < 0) {
        down = 0;
        if (-a < PlatformMotion.crushWarn && s.on) {
          shake = shiver(PlatformMotion.shakeBy);
        }
      } else if (b < 0) {
        down = math.min(m.depth, 0.5 * g * a * a);
        falling = true;
      } else if (c < 0) {
        down = m.depth;
      } else {
        down = math.max(0, m.depth - m.speed * c);
      }
      offset = (0, -down, 0);
    case PlatformKind.turn:
      if (loop > 1e-9) {
        if (m.stops == 0) {
          turn = m.spin * at;
        } else {
          // (Waiting, then on to its next stop.)
          final go = 2 * math.pi / m.stops / m.spin.abs(), one = go + m.pause;
          final i = (at / one).floor();
          final f = ((at - i * one - m.pause) / go).clamp(0.0, 1.0);
          turn = m.spin.sign * 2 * math.pi / m.stops * (i + _smooth(f));
        }
        offset = m.turnedBy(turn);
      }
    case PlatformKind.drop:
      s.along = s.on
          ? math.min(1, s.along + dt / PlatformMotion.dropTime)
          : math.max(0, s.along - dt / PlatformMotion.windTime);
      falling = s.on && s.along < 1;
      solid = !falling;
      // (Faster as it comes down, evenly wound up again.)
      final up = 1 - (s.on ? s.along * s.along : s.along);
      offset = (0, m.rise * up, 0);
  }
  final first = s.last == null, l = s.last ?? offset;
  // (The short way: past a whole turn it starts again from 0.)
  var turned = first ? 0.0 : (turn - s.lastTurn) % (2 * math.pi);
  if (turned > math.pi) turned -= 2 * math.pi;
  s
    ..last = offset
    ..lastTurn = turn;
  return PlatformNow(
    offset,
    moved: (offset.$1 - l.$1, offset.$2 - l.$2, offset.$3 - l.$3),
    solid: solid,
    shown: shown,
    shake: shake,
    squash: s.squash,
    launch: launch,
    falling: falling,
    chain: chain,
    turn: turn,
    turned: turned,
  );
}
