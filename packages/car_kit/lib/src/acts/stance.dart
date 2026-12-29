// Where every part of a car is for a pose: the whole car on the ground,
// its body on its springs, each wheel on the ground under it.
part of 'acts.dart';

/// How far a wheel hangs down out of its arch before it leaves the
/// ground with the body (metres).
const wheelDroop = 0.06;

/// How far off the ground the tail stays as the nose goes up (metres).
const _tailClear = 0.015;

/// A wheel's corner: what stands on the ground there.
class ActCorner {
  ActCorner._(this.wheel, this.hub, this.kingpin, this.axle, this.room);

  /// 'front.right', 'rear.left', 'front.centre'.
  final String wheel;

  /// Where its wheel's middle is on the car standing, and the point it
  /// is steered about (null: it is not).
  final Vector3 hub;
  final Vector3? kingpin;
  final Vector3 axle;

  /// How far it can rise into its arch (metres).
  final double room;
  bool get front => hub.x > 0;
}

/// A car as posed. Each place and turn is in the space of what it is
/// under: the whole car's in the ground's, the body's and the corners' in
/// the whole car's (nose +X, right +Z).
typedef Stance = ({
  Vector3 at,
  Quaternion turn,
  Vector3 bodyAt,
  Quaternion bodyTurn,
  List<({Vector3 at, Quaternion steer, double spin, double lift})> corners,
  Map<String, double> open,
});

/// Works out a [Stance] for each [Pose] of one car.
class CarStance implements ActCar {
  CarStance(this.model) {
    final wheels = [
      for (final p in model.pieces)
        if (p.wheel) p,
    ];
    final by = <String, List<CarPiece>>{};
    for (final p in wheels) {
      (by[cornerOf(p.name)!] ??= []).add(p);
    }
    for (final e in by.entries) {
      final p = e.value.first;
      corners.add(
        ActCorner._(
          e.key,
          p.position,
          p.kingpin,
          p.axle,
          wheelRoom(e.value, model.pieces).outer,
        ),
      );
    }
    final xs = [for (final c in corners) c.hub.x];
    xF = xs.reduce(math.max);
    _xR = xs.reduce(math.min);
    radius = corners.first.hub.y;
    _rR = corners.firstWhere((c) => c.hub.x == _xR).hub.y;
    _winks = model.movers.any((m) => m.id == lampWinkId(CarSide.left));
    _ids = {for (final m in model.movers) m.id};
  }
  final CarModel model;
  final corners = <ActCorner>[];
  @override
  late final double xF;
  late final double _xR, _rR;
  late final bool _winks;
  late final Set<String> _ids;
  @override
  late final double radius;

  /// The points of the car its effects start from (on its body, as it
  /// stands), by [Fx.on]. ('ground' is under its middle, off the body.)
  late final points = <String, Vector3>{
    'exhaust':
        model.mounts.all
            .whereType<PointMount>()
            .where((p) => p.kind == MountKind.exhaust)
            .firstOrNull
            ?.at ??
        Vector3(-model.body.length / 2, 0.25, -0.4),
    'nose': Vector3(model.body.length / 2, 0.5, 0),
    // (Over the seats: a pickup's cab is ahead of its middle.)
    'roof': Vector3(
      model.body.id == 'keiTruck' ? model.body.length * 0.22 : 0,
      model.body.height,
      0,
    ),
    'rearWheel': Vector3(_xR, 0.05, 0),
    'mid': Vector3(0, model.body.height * 0.5, 0),
    if (ScreenPane.of(model.pieces) case final pane?)
      'screen': pane.at(0, pane.tall / 2, 0.05),
    'lampLeft': _lamp(-1),
    'lampRight': _lamp(1),
  };

  /// The middle of its head lamps on one side ([side] -1 left, 1 right),
  /// just off the glass.
  Vector3 _lamp(double side) {
    final sum = Vector3.zero();
    var n = 0;
    for (final p in model.pieces) {
      if (p.lamp?.kind != LampKind.head || p.position.x < 0) continue;
      final ps = p.mesh.positions;
      for (var i = 0; i + 2 < ps.length; i += 3) {
        final v = p.position + Vector3(ps[i], ps[i + 1], ps[i + 2]);
        if (v.z * side <= 0) continue;
        sum.add(v);
        n++;
      }
    }
    final b = model.body;
    return n == 0
        ? Vector3(b.length / 2, 0.6, side * b.width * 0.32)
        : sum / n.toDouble() + Vector3(0.07, 0, 0);
  }

  /// The strands that hold it down (an act's [Pose.web]): each from a
  /// place on its body to a peg in the ground, both as it stands.
  late final strands = () {
    final x = model.body.length / 2, w = model.body.width / 2;
    final h = model.body.height;
    return <(Vector3, Vector3)>[
      (Vector3(x * 0.9, h * 0.45, w * 0.8), Vector3(x + 0.7, 0, w + 0.5)),
      (Vector3(x * 0.9, h * 0.45, -w * 0.8), Vector3(x + 0.6, 0, -w)),
      (Vector3(x * 0.3, h * 0.9, w * 0.7), Vector3(x * 0.6, 0, w + 0.9)),
      (Vector3(-x * 0.2, h * 0.95, w * 0.7), Vector3(-x * 0.1, 0, w + 1)),
      (Vector3(-x * 0.7, h * 0.6, w * 0.8), Vector3(-x - 0.3, 0, w + 0.7)),
      (Vector3(-x, h * 0.5, 0), Vector3(-x - 1.0, 0, 0.1)),
    ];
  }();

  /// The corner a piece at a wheel belongs to ('wheel.front.right',
  /// 'caliper.front.right', 'tyre.rear.left.flat'...), or null.
  static String? cornerOf(String name) {
    final p = name.split('.');
    return p.length >= 3 &&
            const {'wheel', 'tyre', 'caliper', 'fork', 'axle'}.contains(p[0])
        ? '${p[1]}.${p[2]}'
        : null;
  }

  /// The deepest a wheel has gone into its arch, against its room
  /// (metres; positive: room to spare).
  double spare = double.infinity;

  /// Every corner of the body behind its back wheels: what comes down as
  /// its nose goes up.
  late final _behind = [
    for (final p in model.pieces)
      if (!p.wheel && !p.unsprung && !p.ground && p.kingpin == null)
        for (var i = 0; i + 2 < p.mesh.positions.length; i += 3)
          if (p.mesh.positions[i] + p.position.x < _xR)
            p.position +
                Vector3(
                  p.mesh.positions[i],
                  p.mesh.positions[i + 1],
                  p.mesh.positions[i + 2],
                ),
  ];

  /// How far it can stand up on its back wheels (radians) with its body
  /// at [bodyAt], [bodyTurn] on its springs: until its tail (its bumper,
  /// its exhaust, a tow bar) is [_tailClear] off the ground.
  double standMost(Vector3 bodyAt, Quaternion bodyTurn) {
    final m = Matrix4.compose(bodyAt, bodyTurn, Vector3.all(1));
    final down = _rR - _tailClear;
    var most = math.pi / 2;
    for (final v in _behind) {
      final at = m.transformed3(v);
      final x = at.x - _xR, y = at.y - _rR;
      final far = math.sqrt(x * x + y * y);
      if (far <= down) continue;
      // (Round the hub, it comes down to [down] below it at this turn.)
      most = math.min(most, math.atan2(x, y) + math.acos(-down / far));
    }
    return math.max(0, most);
  }

  /// [act] at [t] seconds.
  Pose poseOf(Act act, double t) {
    final p = Pose();
    act.pose(p, t, this);
    return p;
  }

  Stance of(Pose p) {
    // The whole car: turned, and tipped about its middle so that its
    // lowest edge is on the ground.
    final body = model.body;
    var rot =
        Quaternion.axisAngle(Vector3(0, 1, 0), p.yaw) *
        Quaternion.axisAngle(Vector3(1, 0, 0), p.tip);
    final si = math.sin(p.tip).abs(), co = math.cos(p.tip).abs();
    final middle = body.width / 2 * si + body.height / 2 * co + p.y;
    var at =
        Vector3(p.x, middle, p.z) - _turn(rot, Vector3(0, body.height / 2, 0));
    // The body: up by the mean of the two axles, pitched by their
    // difference, about the middle of the wheelbase at hub height.
    final pitch = math.atan2(p.front - p.rear, xF - _xR);
    final q =
        Quaternion.axisAngle(Vector3(0, 0, 1), pitch) *
        Quaternion.axisAngle(Vector3(1, 0, 0), p.roll);
    final c = Vector3((xF + _xR) / 2, radius, 0);
    final up = Vector3(0, (p.front + p.rear) / 2, 0);
    double risen(ActCorner k) => (_turn(q, k.hub - c) + c + up - k.hub).y;
    // (Down on its stops: no wheel goes further into its arch than there
    // is room for, however low the act asks.)
    var over = 0.0;
    for (final k in corners) {
      over = math.max(over, -k.room - risen(k));
    }
    up.y += over;
    final bodyAt = c - _turn(q, c) + up;
    if (p.stand > 0) {
      // (About its back wheels' middles, so that they stay on the ground.)
      final nose = Quaternion.axisAngle(
        Vector3(0, 0, 1),
        math.min(p.stand, standMost(bodyAt, q)),
      );
      final hub = Vector3(_xR, _rR, 0);
      at += _turn(rot, hub - _turn(nose, hub));
      rot = rot * nose;
    }
    final out = <({Vector3 at, Quaternion steer, double spin, double lift})>[];
    for (final k in corners) {
      final rise = risen(k), lift = math.max(0.0, rise - wheelDroop);
      if (lift == 0) spare = math.min(spare, k.room + rise);
      var hub = k.hub.clone();
      var steer = Quaternion.identity();
      if (k.kingpin case final pin?) {
        final a = p.steer + (hub.z > 0 ? p.toe : -p.toe);
        final d = hub - pin;
        final co = math.cos(a), si = math.sin(a);
        hub = pin + Vector3(d.x * co + d.z * si, d.y, d.z * co - d.x * si);
        steer = Quaternion.axisAngle(Vector3(0, 1, 0), a);
      }
      out.add((
        at: hub + Vector3(0, lift, 0),
        steer: steer,
        spin: k.front ? p.spinF : p.spinR,
        lift: lift,
      ));
    }
    return (
      at: at,
      turn: rot,
      bodyAt: bodyAt,
      bodyTurn: q,
      corners: out,
      open: opened(p),
    );
  }

  /// What is open in [p]: each pop-up lamp on its own lid, the wipers
  /// where they are; only parts this car has.
  Map<String, double> opened(Pose p) {
    final open = {...p.open};
    if (_winks && p.lidL != null && p.lidR != null) {
      // (Lit, the lights hold both up: each is shut by its own part.)
      final most = p.lights.beam == Beam.off ? math.max(p.lidL!, p.lidR!) : 1.0;
      open[lampLidsId] = most;
      open[lampWinkId(CarSide.left)] = most - p.lidL!;
      open[lampWinkId(CarSide.right)] = most - p.lidR!;
    }
    if (p.wash case final a?) {
      for (final id in wiperIds) {
        open[id] = wipedAt(a);
      }
    }
    return {
      for (final e in open.entries)
        if (_ids.contains(e.key)) e.key: e.value.clamp(0.0, 1.0),
    };
  }
}
