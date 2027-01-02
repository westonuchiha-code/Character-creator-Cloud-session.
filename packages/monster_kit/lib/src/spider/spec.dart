/// A spider design turned into sizes and shapes: everything the rig, the
/// builder and the painter need, in metres. Every part is placed from the
/// body it sits on (eyes on the front section's surface, legs round its
/// rim, the fan on the abdomen's back), so it fits every body shape and
/// every leg count.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../mesher.dart';
import '../registry.dart';

/// A rounded body section along its own Z (front +Z): its outline is a
/// superellipse ([e]: 2 round, higher boxier) whose width and height
/// follow the profiles [wp] and [hp] along it (s from -1, the back, to 1,
/// the front), its underside [bottom] as deep as its top, turned by
/// [pitch] (radians; its back up) about X, round [centre].
class Lofted implements SectionShape {
  Lofted({
    required this.centre,
    required this.length,
    required this.width,
    required this.height,
    required this.wp,
    required this.hp,
    this.e = 2,
    this.bottom = 0.6,
    this.pitch = 0,
  });
  final Vector3 centre;
  final double length, width, height, e, bottom, pitch;
  final double Function(double s) wp, hp;

  static double _pow(double v, double p) =>
      v == 0 ? 0 : v.sign * math.pow(v.abs(), p).toDouble();

  /// The surface at [s] along (-1 back .. 1 front) and [a] round (0 the
  /// top, pi/2 its left: +X).
  @override
  Vector3 point(double s, double a) {
    final z = s * length / 2;
    final w = width / 2 * wp(s);
    final ca = math.cos(a), sa = math.sin(a);
    final h = (ca >= 0 ? height / 2 : height / 2 * bottom) * hp(s);
    final x = w * _pow(sa, 2 / e);
    final y = h * _pow(ca, 2 / e);
    final cp = math.cos(pitch), sp = math.sin(pitch);
    return Vector3(x, y * cp - z * sp, y * sp + z * cp) + centre;
  }

  /// The way out of the surface there.
  Vector3 normal(double s, double a) {
    const d = 1e-3;
    final s0 = (s - d).clamp(-0.999, 0.999), s1 = (s + d).clamp(-0.999, 0.999);
    final ds = point(s1, a) - point(s0, a);
    final da = point(s, a + d) - point(s, a - d);
    final n = ds.cross(da);
    if (n.length < 1e-12) {
      final out = point(s, a) - centre;
      return out.length < 1e-12 ? Vector3(0, 1, 0) : out.normalized();
    }
    n.normalize();
    // (Outward: away from the middle line.)
    final mid = point(s, a) - point(s, a + math.pi);
    return n.dot(mid) < 0 ? -n : n;
  }

  /// Its lowest point (sampled).
  double get lowest {
    var lo = double.infinity;
    for (var i = -10; i <= 10; i++) {
      for (var k = 0; k < 16; k++) {
        lo = math.min(lo, point(i / 10.5, k * math.pi / 8).y);
      }
    }
    return lo;
  }
}

double _round(double s, double a) =>
    math.pow(math.max(0.0, 1 - math.pow(s.abs(), a)), 1 / a).toDouble();

/// One leg: pair [pair] (0 at the front), on [side] (1 its left, +X; -1
/// its right), from [hip] (on the front section, body space) in three
/// lengths (thigh, shin, foot) and radii at their joints and tip.
class LegSpec {
  LegSpec({
    required this.pair,
    required this.side,
    required this.hip,
    required this.lengths,
    required this.radius,
    required this.restYaw,
    required this.footTilt,
    required this.reach,
    this.feeler = false,
    this.toeLift = 0,
  });
  final int pair, side;
  final Vector3 hip;

  /// Thigh, shin, foot (metres).
  final List<double> lengths;

  /// Its thickness at the hip (the rest taper from it).
  final double radius;

  /// How far round from straight ahead its foot rests (radians).
  final double restYaw;

  /// How far the foot leans out from upright (radians).
  final double footTilt;

  /// How far the ankle stands from the hip at rest, as a share of thigh
  /// and shin together.
  final double reach;

  /// Held up in front as a feeler, never stood on.
  final bool feeler;

  /// How high the foot's end stands (a blunt foot's own thickness).
  final double toeLift;

  String get suffix => '${side > 0 ? 'L' : 'R'}${pair + 1}';
  double get total => lengths[0] + lengths[1] + lengths[2];
}

/// An eye: a dome at [at] (body space) looking along [normal].
class EyeSpec {
  EyeSpec(this.at, this.normal, this.radius);
  final Vector3 at, normal;
  final double radius;
}

/// Everything about one spider, in metres, body space: origin at the
/// body joint (the front section's middle), +Z forward, +X its left, +Y
/// up. The body joint stands [height] above the ground at rest.
class SpiderSpec {
  SpiderSpec._(this.design);
  final MonsterDesign design;

  late final String carapaceKind,
      carapaceMark,
      waist,
      abdomenKind,
      pattern,
      hair,
      legType,
      frontLegs,
      stance,
      legMarks,
      eyeKind,
      eyeLook,
      jawKind,
      palpKind,
      finish;
  late final bool fan, clearLegs;

  /// The unit every size is in (a 1 m spider: 1/2.2).
  late final double u;
  late final Lofted carapace;

  /// Where the abdomen hangs (body space), and its shape in its own space
  /// (origin there).
  late final Vector3 abdomenJoint;
  late final Lofted abdomen;
  late final double waistLength;
  late final List<LegSpec> legs;
  late final double height;
  late final List<EyeSpec> eyes;

  /// The eye turret ('tower'): its foot, top and radius (body space).
  late final (Vector3, Vector3, double)? turret;

  /// Jaws: where each hangs from (body space; [jawLeft] for its left),
  /// how long and thick.
  late final Vector3 jawLeft;
  late final double jawLength, jawRadius;

  /// Feelers (null: none): where the left one starts, its two lengths.
  late final Vector3? palpLeft;
  late final double palpLength, palpTipLength, palpRadius;

  /// The fan's hinge (abdomen space) and its radius.
  late final Vector3 fanHinge;
  late final double fanRadius;
  late final Map<String, int> colors;
  late final double sizeLength;

  int get pairs => legs.length ~/ 2;

  /// A jaw's path from where it hangs, in jaw lengths (x toward its
  /// side), and its thickness there in jaw radii.
  List<(double, double, double, double)> get jawShape => switch (jawKind) {
    'stout' => const [
      (0.0, 0.0, 0.0, 1.0),
      (0.08, -0.5, 0.45, 1.05),
      (0.0, -0.85, 0.55, 0.6),
      (-0.12, -1.0, 0.45, 0.15),
    ],
    'long' => const [
      (0.0, 0.0, 0.0, 1.0),
      (0.05, -0.25, 0.55, 0.8),
      (0.04, -0.4, 1.0, 0.6),
      (-0.12, -0.5, 1.12, 0.2),
    ],
    'tusks' => const [
      (0.0, 0.0, 0.0, 1.0),
      (0.06, -0.45, 0.4, 0.9),
      (0.0, -0.85, 0.45, 0.6),
      (-0.1, -1.05, 0.15, 0.12),
    ],
    'crushers' => const [
      (0.0, 0.0, 0.0, 1.0),
      (0.12, -0.15, 0.45, 1.0),
      (0.1, -0.2, 0.85, 0.75),
      (-0.14, -0.22, 1.05, 0.2),
    ],
    _ => const [
      (0.0, 0.0, 0.0, 1.0),
      (0.05, -0.55, 0.35, 0.8),
      (-0.06, -0.95, 0.45, 0.22),
    ],
  };

  factory SpiderSpec(MonsterDesign d) {
    final rd = MonsterKit.repair(d);
    final s = SpiderSpec._(rd);
    s._build(MonsterKit.of('spider')!);
    return s;
  }

  void _build(MonsterType t) {
    final d = design;
    String p(String id) => t.slot(id)!.valueIn(d);
    double z(String id) => t.slider(id)!.valueIn(d);
    carapaceKind = p('carapace');
    carapaceMark = p('carapaceMark');
    waist = p('waist');
    abdomenKind = p('abdomen');
    pattern = p('pattern');
    fan = p('fan') == 'fan';
    hair = p('hair');
    legType = p('legType');
    frontLegs = p('frontLegs');
    stance = p('stance');
    legMarks = p('legMarks');
    clearLegs = p('legFinish') == 'glass';
    eyeKind = p('eyes');
    eyeLook = p('eyeLook');
    jawKind = p('jaws');
    palpKind = p('palps');
    finish = p('finish');
    colors = {for (final c in t.channels) c.id: c.valueIn(d)};
    sizeLength = z('size');
    u = sizeLength / 2.2;

    // The front section.
    final ck = z('carapace');
    final (cl, cw, ch, ce) = switch (carapaceKind) {
      'box' => (0.85, 0.82, 0.62, 3.2),
      'broad' => (1.0, 1.04, 0.42, 2.2),
      'narrow' => (1.02, 0.6, 0.44, 2.0),
      'bead' => (0.62, 0.56, 0.46, 2.0),
      'wedge' => (0.9, 0.96, 0.3, 2.6),
      _ => (0.92, 0.82, 0.54, 2.0),
    };
    carapace = Lofted(
      centre: Vector3.zero(),
      length: cl * u * ck,
      width: cw * u * ck,
      height: ch * u * ck,
      e: ce,
      bottom: 0.55,
      wp: switch (carapaceKind) {
        'box' => (s) => _round(s, s > 0 ? 4 : 2.2),
        'broad' => (s) => _round(s, 2.2) * (1 - 0.22 * math.max(0, s)),
        'wedge' => (s) => _round(s, 2.4) * (1 - 0.12 * s),
        _ => (s) => _round(s, 2.2),
      },
      hp: switch (carapaceKind) {
        'box' => (s) => _round(s, s > 0 ? 4 : 2) * (s > 0 ? 1 : 1 - 0.3 * -s),
        'narrow' => (s) => _round(s, 2) * (1 - 0.15 * s),
        _ => (s) => _round(s, 2.2),
      },
    );

    // The abdomen, behind a short or long waist.
    final ak = z('abdomen');
    final (al, aw, ah, ae, pitch) = switch (abdomenKind) {
      'ball' => (1.05, 1.02, 0.98, 2.0, 0.12),
      'long' => (1.9, 0.62, 0.6, 2.6, 0.05),
      'shield' => (1.3, 1.18, 0.62, 2.2, 0.1),
      'teardrop' => (1.3, 0.95, 0.9, 2.0, 0.28),
      'flat' => (1.12, 0.86, 0.6, 2.0, 0.04),
      'tiny' => (0.32, 0.24, 0.24, 2.0, 0.0),
      _ => (1.28, 0.88, 0.8, 2.0, 0.14),
    };
    waistLength = (waist == 'long' ? 0.28 : 0.05) * u;
    final abLength = al * u * ak;
    abdomenJoint =
        carapace.point(-0.97, math.pi * 0.08) - Vector3(0, 0, 0.01 * u);
    abdomen = Lofted(
      centre: Vector3(0, ah * u * ak * 0.06, -(waistLength + abLength / 2)),
      length: abLength,
      width: aw * u * ak,
      height: ah * u * ak,
      e: ae,
      bottom: 0.85,
      pitch: pitch,
      wp: switch (abdomenKind) {
        'egg' => (s) => _round(s, 2) * (1 - 0.16 * s),
        'long' => (s) => _round(s, 2.8),
        'shield' =>
          (s) =>
              _round(s, 2.2) *
              (1 - 0.24 * s) *
              (s < -0.55 ? 1 - (-s - 0.55) : 1),
        'teardrop' => (s) => s > 0 ? _round(s, 2) : _round(s, 1.4),
        _ => (s) => _round(s, 2),
      },
      hp: switch (abdomenKind) {
        'egg' => (s) => _round(s, 2) * (1 - 0.1 * s),
        'long' => (s) => _round(s, 2.6),
        'teardrop' => (s) => s > 0 ? _round(s, 2) : _round(s, 1.5),
        _ => (s) => _round(s, 2),
      },
    );

    // Legs.
    final n = int.parse(p('legCount')) ~/ 2;
    final (lenK, thickK, ratios) = switch (legType) {
      'stilts' => (1.65, 0.42, const [0.4, 0.42, 0.18]),
      'furry' => (0.9, 1.6, const [0.37, 0.37, 0.26]),
      'spiny' => (1.05, 0.8, const [0.36, 0.38, 0.26]),
      'knobbed' => (1.3, 0.6, const [0.36, 0.38, 0.26]),
      'hooked' => (1.15, 0.72, const [0.35, 0.37, 0.28]),
      'paddle' => (0.95, 0.85, const [0.36, 0.36, 0.28]),
      'stout' => (0.8, 1.4, const [0.37, 0.37, 0.26]),
      _ => (1.0, 0.7, const [0.36, 0.38, 0.26]),
    };
    final base = u * 2.1 * z('legLength') * lenK;
    final thick = u * 0.055 * z('legThickness') * thickK;
    final (yaw0, yaw1, tilt, reach, hFactor) = switch (stance) {
      'sideways' => (58.0, 128.0, 0.95, 0.86, 0.2),
      'low' => (30.0, 155.0, 0.95, 0.9, 0.16),
      'tall' => (36.0, 144.0, 0.3, 0.6, 0.4),
      _ => (34.0, 148.0, 0.6, 0.78, 0.28),
    };
    final list = <LegSpec>[];
    for (var i = 0; i < n; i++) {
      final f = n == 1 ? 0.5 : i / (n - 1);
      var m = 1 - 0.2 * math.sin(math.pi * f) - 0.05 * f;
      var r = thick;
      final front = i == 0;
      if (front) {
        switch (frontLegs) {
          case 'long':
            m *= 1.38;
          case 'heavy':
            m *= 0.92;
            r *= 1.6;
          case 'feelers':
            m *= 1.2;
            r *= 0.6;
        }
      }
      final total = base * m;
      for (final side in const [1, -1]) {
        final along = 0.55 - 1.1 * f;
        final hip = carapace.point(along, side * (math.pi / 2 + 0.42));
        // (A little in, so the thigh's top lies on the rim.)
        hip.x -= side * r * 0.4;
        list.add(
          LegSpec(
            pair: i,
            side: side,
            hip: hip,
            lengths: [for (final k in ratios) total * k],
            radius: r,
            restYaw: (yaw0 + (yaw1 - yaw0) * f) * math.pi / 180,
            footTilt: tilt,
            reach: reach,
            feeler: front && frontLegs == 'feelers' && n > 1,
            toeLift: switch (legType) {
              'furry' || 'stout' => r * 0.4,
              'paddle' => r * 0.25,
              _ => r * 0.08,
            },
          ),
        );
      }
    }
    legs = list;

    // The body's height: the shortest standing leg's share, never so low
    // that the front section or the abdomen touches the ground.
    var shortest = double.infinity;
    for (final l in legs) {
      if (!l.feeler) shortest = math.min(shortest, l.total);
    }
    final h = shortest * hFactor;
    final under = -carapace.lowest + 0.12 * u;
    final abUnder = -(abdomen.lowest + abdomenJoint.y) + 0.08 * u;
    final stand = math.max(h, math.max(under, abUnder));

    // Eyes, on the front section's surface.
    final cwid = carapace.width;
    EyeSpec eye(double s, double a, double k) {
      final n = carapace.normal(s, a);
      final at = carapace.point(s, a);
      return EyeSpec(at, n, cwid * k);
    }

    List<EyeSpec> pair(double s, double a, double k) => [
      eye(s, a, k),
      eye(s, -a, k),
    ];
    (Vector3, Vector3, double)? tower;
    final eyes = <EyeSpec>[];
    switch (eyeKind) {
      case 'jumper':
        eyes
          ..addAll(pair(0.93, 0.62, 0.17))
          ..addAll(pair(0.86, 1.3, 0.075))
          ..addAll(pair(0.5, 0.9, 0.06))
          ..addAll(pair(0.2, 0.85, 0.05));
      case 'crab':
        for (var k = 0; k < 8; k++) {
          final a = -1.15 + 2.3 * k / 7;
          eyes.add(eye(0.8 - 0.06 * (a.abs()), a, 0.055));
        }
      case 'six':
        eyes
          ..addAll(pair(0.9, 0.38, 0.075))
          ..addAll(pair(0.8, 1.0, 0.07))
          ..addAll(pair(0.68, 0.42, 0.07));
      case 'tower':
        final foot = carapace.point(0.45, 0);
        final top = foot + Vector3(0, carapace.height * 0.45, 0.02 * u);
        final rad = cwid * 0.12;
        tower = (foot - Vector3(0, carapace.height * 0.08, 0), top, rad);
        for (var k = 0; k < 4; k++) {
          final a = math.pi / 4 + k * math.pi / 2;
          final n = Vector3(math.sin(a), 0.25, math.cos(a))..normalize();
          eyes.add(
            EyeSpec(
              top - Vector3(0, rad * 0.9, 0) + Vector3(n.x, 0, n.z) * rad,
              n,
              rad * 0.45,
            ),
          );
        }
      case 'twoBig':
        eyes.addAll(pair(0.92, 0.6, 0.22));
      case 'cluster':
        for (var row = 0; row < 3; row++) {
          for (var k = 0; k < 4; k++) {
            final a = (-0.75 + 1.5 * k / 3) * (1 - row * 0.12);
            final jig = ((k * 7 + row * 3) % 5 - 2) * 0.012;
            eyes.add(eye(0.9 - row * 0.085 + jig, a, 0.05 + 0.006 * (k % 2)));
          }
        }
      default:
        eyes
          ..addAll(pair(0.9, 0.22, 0.065))
          ..addAll(pair(0.88, 0.62, 0.06))
          ..addAll(pair(0.78, 0.34, 0.06))
          ..addAll(pair(0.74, 0.92, 0.065));
    }
    this.eyes = eyes;
    turret = tower;

    // Jaws hang from the front's lower edge.
    final jk = z('jaws');
    jawLeft = carapace.point(0.9, 2.45);
    final (jl, jr) = switch (jawKind) {
      'stout' => (0.3, 0.075),
      'long' => (0.55, 0.04),
      'tusks' => (0.5, 0.065),
      'crushers' => (0.62, 0.085),
      'beak' => (0.45, 0.07),
      _ => (0.22, 0.045),
    };
    jawLength = jl * u * jk * math.sqrt(ck);
    jawRadius = jr * u * jk * math.sqrt(ck);
    // (Never so close to the middle that the two run into each other.)
    jawLeft.x = math.max(jawLeft.x, jawRadius * 1.25);

    // Feelers, beside the jaws.
    palpLeft = palpKind == 'none' ? null : carapace.point(0.88, 2.25);
    final (pl, pt, pr) = switch (palpKind) {
      'clubs' => (0.24, 0.16, 0.055),
      'long' => (0.46, 0.42, 0.042),
      _ => (0.27, 0.2, 0.042),
    };
    palpLength = pl * u * math.sqrt(ck);
    palpTipLength = pt * u * math.sqrt(ck);
    palpRadius = pr * u * math.sqrt(ck);

    // The fan folds down onto the abdomen's back, its hinge near the
    // front of it.
    fanHinge = abdomen.point(0.55, 0) - Vector3(0, abdomen.height * 0.02, 0);
    fanRadius = math.min(abdomen.width * 0.72, abdomen.length * 0.7);

    // High enough that hanging jaws and feelers clear the ground too.
    var low = 0.0;
    if (jawKind == 'beak') {
      low = math.min(
        low,
        carapace.point(0.92, math.pi).y - 0.35 * jawLength - jawRadius,
      );
    } else {
      for (final (_, y, _, r) in jawShape) {
        low = math.min(low, jawLeft.y + y * jawLength - r * jawRadius);
      }
    }
    final palp = palpLeft;
    if (palp != null) {
      final d1 = Vector3(0.22, palpKind == 'long' ? -0.75 : -0.55, 0.8)
        ..normalize();
      final knee = palp + d1 * palpLength;
      final d2 = (d1 + Vector3(0, palpKind == 'long' ? -0.5 : -0.2, 0.2))
        ..normalize();
      final end =
          knee +
          d2 * (palpTipLength + (palpKind == 'clubs' ? palpRadius * 3.2 : 0));
      low = math.min(low, end.y - palpRadius * (palpKind == 'clubs' ? 2.3 : 1));
    }
    height = math.max(stand, -low + 0.04 * u);
  }

  /// The leg [suffix] names ('L1' its left front leg).
  LegSpec leg(String suffix) => legs.firstWhere((l) => l.suffix == suffix);
}
