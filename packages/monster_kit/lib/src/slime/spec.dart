/// A slime's measurements, worked out once from its design: the body's
/// shape (rings round it from its foot to its top), the face on its
/// front, the tendrils, what floats inside it and what sits on top, all
/// as shares of its size, so every part fits every shape and size: a
/// pocket blob to a room-filling ooze, a puddle to a tower.
///
/// Body space: the root joint at the middle of its foot, on the ground,
/// +Z forward (its face), +Y up, its left +X.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../elements.dart';
import '../registry.dart';
import 'flesh.dart';
import 'maw.dart' show mixWeights;
import 'relics.dart';
import 'veins.dart';

double _se(double t, double n) => math
    .pow(math.max(0.0, 1 - math.pow(t.clamp(0.0, 1.0), n)), 1 / n)
    .toDouble();

/// What rounds off a pointed top (a share of the radius).
double _blunt(double t, double k) =>
    k * math.sqrt(1 - t.clamp(0.0, 1.0)) * math.pow(t.clamp(0.0, 1.0), 6);

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// A repeatable hash 0..1 of two whole numbers.
double slimeHash(int x, int y, [int seed = 0]) {
  var h = x * 374761393 + y * 668265263 + seed * 2147483647;
  h = (h ^ (h >> 13)) * 1274126177;
  h = h ^ (h >> 16);
  return (h & 0xFFFF) / 65535.0;
}

/// Smooth noise 0..1, wrapping round every [wrap] cells across x.
double _noise(double x, double y, int seed, int wrap) {
  final x0 = x.floor(), y0 = y.floor();
  final fx = x - x0, fy = y - y0;
  double s(double t) => t * t * (3 - 2 * t);
  int w(int v) => wrap <= 0 ? v : v % wrap;
  final a = slimeHash(w(x0), y0, seed), b = slimeHash(w(x0 + 1), y0, seed);
  final c = slimeHash(w(x0), y0 + 1, seed);
  final d = slimeHash(w(x0 + 1), y0 + 1, seed);
  final top = a + (b - a) * s(fx), bot = c + (d - c) * s(fx);
  return top + (bot - top) * s(fy);
}

/// One tendril (a pseudopod or tentacle): its three joints and tip at
/// rest (body space), how thick it is at each, the way out from the body
/// it leaves by, and the side joint it grows from.
class SlimeTendril {
  const SlimeTendril(this.points, this.radii, this.out, this.parent);
  final List<Vector3> points;
  final List<double> radii;
  final Vector3 out;
  final String parent;
}

/// One thing floating inside: what ('skull', 'bone', 'coin', 'sword',
/// 'nucleus', 'bubble'), where (body space), its size and its turn.
class SlimeThing {
  const SlimeThing(
    this.kind,
    this.at,
    this.size,
    this.turn, {
    this.stage = relicWhole,
    this.jaw = true,
  });
  final String kind;
  final Vector3 at;
  final double size;
  final Quaternion turn;

  /// Something swallowed: how far it is digested, and whether a skull has its
  /// lower jaw.
  final int stage;
  final bool jaw;

  /// Whether it is one of [relicPatches].
  bool get isRelic => relicPatches.containsKey(kind);
}

/// One eye: where (body space), the way it looks, its radius and which
/// picture it wears.
class SlimeEye {
  const SlimeEye(this.at, this.normal, this.radius, {this.second = false});
  final Vector3 at, normal;
  final double radius;

  /// The right one of a pair (its picture mirrored).
  final bool second;
}

class SlimeSpec {
  SlimeSpec._(this.design);
  final MonsterDesign design;

  /// What it is painted as over its own look ('none': its own).
  late final String material;
  late final String shape,
      surface,
      finish,
      base,
      eyeKind,
      mouth,
      top,
      tendrils,
      inside,
      veins;
  late final Map<String, int> colors;

  /// The size (metres): a dome of it is [u] x 0.78 tall.
  late final double u;

  /// Its height and its radius at the foot (metres, at rest).
  late final double height, radius;

  /// The cells its bumps are laid out on round it (a jelly's flutes fall
  /// on them).
  static const around = 24;

  /// Its outline, to cut it by: how high (0 its foot .. 1 its top), and how
  /// far out there (both in radii, no bumps).
  (double, double) outline(double t) =>
      (radius * _profile(t), rise(t) * height);

  /// How big its mouth is set.
  late final double mouthSize;

  /// Whether it is made out of stones (stone.dart).
  bool get stony => design.parts['elementSkin'] == 'rockMade';

  /// Whether it is a jelly cube: flat sides, a rounded edge, a top that
  /// dishes in.
  bool get isBlock => shape == 'block' || _plump;

  /// The rounded one: softer all over.
  bool get _plump => shape == 'squishy';

  /// Where a jelly cube's sides end and its rounded top edge starts, and
  /// where that ends and its dished top starts (shares up the body).
  double get blockEdge => _plump ? 0.7 : 0.86;
  static const blockTop = 0.94;

  /// How round its edge is (a share of its radius), and how far its top
  /// dishes in (a share of its height).
  double get blockRound => _plump ? 0.36 : 0.17;
  double get blockDish => _plump ? 0.035 : 0.05;

  /// How high the body is at [t], as a share of its height: [t] itself, but
  /// for a jelly cube, whose [t] runs on over its edge and in across its
  /// top.
  double rise(double t) {
    final x = t.clamp(0.0, 1.0);
    if (!isBlock || x <= blockEdge) return x;
    if (x <= blockTop) {
      final k = (x - blockEdge) / (blockTop - blockEdge);
      return blockEdge + (1 - blockEdge) * math.sin(k * math.pi / 2);
    }
    final k = (x - blockTop) / (1 - blockTop);
    return 1 - blockDish * _smooth(0, 1, k);
  }

  double _blockProfile(double t) {
    // (Its foot spreads; its sides bow out a little.)
    final foot = _plump ? 0.05 : 0.09, bow = _plump ? 0.07 : 0.035;
    double side(double x) =>
        1 + foot * math.exp(-x / 0.09) + bow * math.sin(math.pi * x);
    if (t <= blockEdge) return side(t);
    final r = side(blockEdge);
    if (t <= blockTop) {
      final k = (t - blockEdge) / (blockTop - blockEdge);
      return r - blockRound * (1 - math.cos(k * math.pi / 2));
    }
    return (r - blockRound) * (1 - (t - blockTop) / (1 - blockTop));
  }

  /// Its outline seen from above, at angle [a] (its runs of drips in it,
  /// no finer bumps).
  (double, double) plan(double a) {
    final r = _round(a) * (surface == 'drippy' ? 1 + bump(0.08, a) : 1);
    return (r * math.sin(a), r * math.cos(a));
  }

  /// The core joint's height, the crown's and the inside things'
  /// (shares of the height).
  static const coreT = 0.45, crownT = 0.9, insideT = 0.34;

  /// Where the face is (share of the height) and its scale.
  late final double faceT, faceU;
  late final double eyeScale, eyeGap;

  late final List<SlimeEye> eyes;

  /// The mouth: its middle on the surface, the way it faces, its width.
  late Vector3 mouthAt, mouthNormal;
  late double mouthWidth, mouthT;

  late final List<SlimeTendril> tendrilList;

  /// How much a flat body falls short of a height that shows (metres; a
  /// share of its width): what its moves heap up beside their share of
  /// its own height. Nothing on any but a puddle.
  double get heapRoom => math.max(0.0, 0.59 * radius - height);

  /// Whether its first tendril is long enough to lash with.
  bool get lashes => tendrils != 'none' && tendrils != 'nubs';
  late final List<SlimeThing> things;

  /// What it has swallowed, each floating by itself (on a joint of its own),
  /// and the bubbles that rise off them.
  List<SlimeThing> get relics => [
    for (final t in things)
      if (t.isRelic) t,
  ];
  static const relicJoints = [
    'thing1', 'thing2', 'thing3', 'thing4', 'thing5', 'thing6', //
  ];
  static const fizzJoints = ['fizz1', 'fizz2', 'fizz3'];

  /// Half how tall [t] stands as it floats (metres).
  double halfHeight(SlimeThing t) {
    var up = 0.0;
    for (final p in thingHull(t)) {
      up = math.max(up, (p.y - t.at.y).abs());
    }
    return up;
  }

  /// Where the bubbles of fizz [i] start (on something it digests) and how
  /// high they rise.
  (Vector3, double) fizz(int i) {
    final r = relics;
    final t = r[(i * 2) % r.length];
    final a = i * 2.4 + 0.6;
    final from =
        t.at +
        Vector3(math.sin(a), 0, math.cos(a)) *
            (t.size * (r.length > i * 2 ? 0.12 : 0.24));
    return (from, height * (isBlock ? 0.84 : 0.8));
  }

  /// How big its bubbles are (metres).
  double get fizzSize => 0.021 * math.min(height, radius * 2);

  /// The ring's shape: its radius share at [t] (of the foot's radius).
  late final double Function(double t) _profile;

  /// Its shape round (1 a circle) at angle [a] (0 its front).
  late final double Function(double a) _round;
  late final double _lumps;
  late final double _hK, _rK;

  factory SlimeSpec(MonsterDesign d) {
    final s = SlimeSpec._(MonsterKit.repair(d));
    s._build(MonsterKit.of('slime')!);
    return s;
  }

  void _build(MonsterType t) {
    final d = design;
    String p(String id) => t.slot(id)!.valueIn(d);
    double z(String id) => t.slider(id)!.valueIn(d);
    shape = p('shape');
    mouthSize = z('mouthSize');
    surface = p('surface');
    finish = p('finish');
    material = p('material');
    base = p('base');
    eyeKind = p('eyes');
    mouth = p('mouth');
    top = p('top');
    tendrils = p('tendrils');
    inside = p('inside');
    veins = p('veins');
    colors = {for (final c in t.channels) c.id: c.valueIn(d)};
    u = z('size');

    double square(double a, double n) {
      final c = math.cos(a).abs(), s = math.sin(a).abs();
      return 1 / math.pow(math.pow(c, n) + math.pow(s, n), 1 / n);
    }

    switch (shape) {
      case 'mound':
        _hK = 1.0;
        _rK = 0.78;
        _profile = (t) => _se(t, 1.25) + _blunt(t, 0.14);
        _round = (a) => 1;
      case 'puddle':
        _hK = 0.34;
        _rK = 1.0;
        _profile = (t) => _se(t, 1.8);
        _round = (a) => 1 + 0.06 * math.cos(3 * a + 0.7);
      case 'cube':
        _hK = 1.0;
        _rK = 0.5;
        _profile = (t) => _se(t, 7);
        _round = (a) => square(a, 7);
      case 'block' || 'squishy':
        _hK = 0.96;
        _rK = 0.5;
        _profile = (t) => _blockProfile(t.clamp(0.0, 1.0));
        _round = (a) => square(a, _plump ? 4.6 : 8);
      case 'pyramid':
        _hK = 1.0;
        _rK = 0.62;
        _profile = (t) =>
            math.pow(1 - t.clamp(0.0, 1.0), 0.9) * (1 + 0.2 * t * (1 - t)) +
            _blunt(t, 0.2);
        _round = (a) => square(a, 6);
      case 'jelly':
        _hK = 0.85;
        _rK = 0.55;
        _profile = (t) => (1 - 0.22 * t) * _se(t, 6);
        _round = (a) => 1 + 0.08 * math.cos(6 * a);
      case 'tower':
        _hK = 1.35;
        _rK = 0.42;
        _profile = (t) =>
            (0.78 + 0.32 * math.pow(1 - t, 3)) * _se(t, 3.2) / 1.1;
        _round = (a) => 1;
      case 'crest':
        _hK = 1.2;
        _rK = 0.58;
        _profile = (t) => _se(t, 2.4) * (1 - 0.3 * t);
        _round = (a) => 1;
      default: // dome
        _hK = 0.78;
        _rK = 0.6;
        _profile = (t) => _se(t, 2.1) * (1 + 0.1 * math.sin(math.pi * t));
        _round = (a) => 1;
    }
    _lumps = switch (surface) {
      'lumpy' => 0.09,
      'mossy' => 0.06,
      'honeycomb' => 0.045,
      'spiny' => 0.03,
      _ => 0.0,
    };
    height = u * _hK * z('height');
    radius = u * _rK * z('width');

    // The face.
    // (A puddle's face sits up on its top, where there is room for it.)
    // (And behind a mouth that lies there.)
    faceT = shape == 'puddle'
        ? math.max(0.7 + 0.22 * (z('face') - 0.35) / 0.55, mawLies ? 0.95 : 0.0)
        : (isBlock ? math.min(z('face'), 0.72) : z('face'));
    eyeScale = z('eyeSize');
    eyeGap = z('eyeGap');
    final frontR = radiusAt(faceT, 0);
    faceU = math.min(math.max(height, 0.6 * u) * 0.9, frontR * 1.6);
    final er = 0.12 * faceU * eyeScale;
    Vector3 onFront(double t, double arc) {
      final r = radiusAt(t, 0);
      return point(t, arc / math.max(r, 1e-6));
    }

    Vector3 normalAt(double t, double a) => normal(t, a);

    // (On a jelly cube's flat front it is straight across, clear of its
    // edges.)
    double angleOf(double t, double arc) {
      final r = math.max(radiusAt(t, 0), 1e-6);
      return isBlock ? math.atan(math.min(arc / r, 0.58)) : arc / r;
    }

    final eyesOut = <SlimeEye>[];
    void pairAt(double t, double arc, double r) {
      for (final side in [1.0, -1.0]) {
        final a = angleOf(t, arc) * side;
        eyesOut.add(SlimeEye(point(t, a), normalAt(t, a), r, second: side < 0));
      }
    }

    final gapArc = 0.3 * faceU * eyeGap;
    switch (eyeKind) {
      case 'none':
      case 'stalks':
        break;
      case 'cyclops' || 'bloodshot':
        eyesOut.add(SlimeEye(point(faceT, 0), normalAt(faceT, 0), er * 1.7));
      case 'beady':
        pairAt(faceT, gapArc * 0.85, er * 0.55);
      case 'many':
        // (Scattered over the front and top, every one a different size;
        // the same ones every time.)
        var n = 0;
        for (var q = 0; n < 11 && q < 60; q++) {
          final t = 0.3 + 0.62 * slimeHash(q, 1, 77);
          final a = (slimeHash(q, 2, 77) - 0.5) * 2.6;
          final r = er * (0.45 + 0.6 * slimeHash(q, 3, 77));
          final at = point(t, a);
          if (eyesOut.any((e) => (e.at - at).length < (e.radius + r) * 1.15)) {
            continue;
          }
          // (Clear of the mouth.)
          if (maw && a.abs() < 0.95 && t < faceT + 0.06) continue;
          if (mouth != 'none' &&
              (t - (faceT - 0.2)).abs() < 0.12 &&
              a.abs() < 0.7) {
            continue;
          }
          eyesOut.add(SlimeEye(at, normalAt(t, a), r, second: q.isOdd));
          n++;
        }
      default:
        pairAt(faceT, gapArc, er);
    }

    // The mouth, under the eyes.
    final mouthDrop = (oneEye ? 0.34 : 0.26) * faceU;
    mouthT = maw ? _mawHeight(er) : math.max(0.18, faceT - mouthDrop / height);
    mouthAt = onFront(mouthT, 0);
    mouthNormal = normalAt(mouthT, 0);
    final want =
        faceU *
        switch (mouth) {
          'small' => 0.16,
          'cat' => 0.3,
          'gape' => 0.4,
          'fanged' => 0.62,
          'maw' => 1.0,
          'frown' => 0.5,
          _ => 0.42,
        } *
        z('mouthSize');
    // (Small enough that, open wide, it stays clear of the ground.)
    final open = mouth == 'small' || mouth == 'gape' || mouth == 'fanged';
    final k = open ? mouthHalfShare + 0.45 * 1.2 : 0.2;
    if (maw) {
      _seatMaw(er, z('mouthSize'));
    } else {
      mouthWidth = math.min(want, (mouthT - 0.08) * height / k);
    }

    if (mouth != 'none' && eyeKind != 'many' && (!maw || oneEye)) {
      // (A pair of eyes leaves a big mouth its room as it is.)
      // (Under an eye, or a pair, as large as would come down over it: lower
      // and smaller, and in the end the eyes smaller too, until they are
      // clear.)
      bool met([double far = 1.4]) =>
          eyesOut.any((e) => mouthMeets(e.at, e.radius * far));
      // (How much room one needs: more where the top leans over furthest. A
      // line that is clear as it is, if only just, stays.)
      final crest = shape == 'crest';
      final room = crest
          ? (oneEye ? 2.4 : 2.0)
          : (maw || shape == 'pyramid' ? 1.8 : 1.4);
      final near = jawed || maw || crest ? 1.0 : 0.85;
      for (var i = 0; i < 60 && met(i == 0 ? near : room); i++) {
        if (maw && i < 24) {
          // (A big one is seated as its throat needs: it only gives a little.)
          mouthWidth *= 0.98;
        } else if (!maw && i < 36) {
          mouthWidth *= 0.97;
          mouthT = math.max(0.18, mouthT - 0.006);
          mouthAt = onFront(mouthT, 0);
          mouthNormal = normalAt(mouthT, 0);
          mouthWidth = math.min(mouthWidth, (mouthT - 0.08) * height / k);
        } else {
          for (final (j, e) in eyesOut.indexed) {
            eyesOut[j] = SlimeEye(
              e.at,
              e.normal,
              e.radius * 0.95,
              second: e.second,
            );
          }
        }
      }
    }
    if (eyeKind == 'many' && mouth != 'none') {
      // (One that the mouth would come over, as wide as it opens and as flat
      // as the body is pressed, sits elsewhere, as large as it was.)
      var q = 60;
      for (var i = 0; i < eyesOut.length; i++) {
        final e = eyesOut[i];
        if (!mouthMeets(e.at, e.radius * (maw ? 1.9 : 1.5))) continue;
        // (Where there is no room for it in front, further round; then
        // smaller.)
        bool sits(int q, double size, double wide, double far) {
          final t = 0.3 + 0.62 * slimeHash(q, 1, 77);
          final a = (slimeHash(q, 2, 77) - 0.5) * wide;
          final at = point(t, a);
          if (mouthMeets(at, size * far) ||
              _lightAt(at, size) ||
              eyesOut.any(
                (o) => o != e && (o.at - at).length < (o.radius + size) * 1.15,
              )) {
            return false;
          }
          eyesOut[i] = SlimeEye(at, normalAt(t, a), size, second: e.second);
          return true;
        }

        var found = false;
        for (; !found && q < 600; q++) {
          found = sits(q, e.radius, 2.6, 2.3);
        }
        for (var k = 0; !found && k < 1200; k++) {
          final size = e.radius * math.pow(0.85, k ~/ 300);
          found = sits(600 + k, size, 4.4, 1.9);
        }
      }
    }
    // (Small enough to stay off the ground when it melts flat.)
    eyes = [
      for (final e in eyesOut)
        SlimeEye(
          e.at,
          e.normal,
          math.max(
            e.radius * 0.4,
            math.min(e.radius, e.at.y * 0.4 - 0.01 * height),
          ),
          second: e.second,
        ),
    ];

    // Tendrils.
    final tl = z('tendrilLength');
    final out = <SlimeTendril>[];
    final kinds = <(double, double, double, double, double)>[
      // (angle, height share, rise, curl a segment, length in u)
      ...switch (tendrils) {
        'nubs' => [
          (math.pi / 2, 0.42, 0.3, 0.2, 0.2),
          (-math.pi / 2, 0.42, 0.3, 0.2, 0.2),
        ],
        'arms' => [
          (math.pi / 2, 0.45, 0.35, 0.3, 0.55),
          (-math.pi / 2, 0.45, 0.35, 0.3, 0.55),
        ],
        'tentacles' => [
          (0.75, 0.55, 2.4, 0.6, 0.75),
          (-0.75, 0.55, 2.4, 0.6, 0.75),
          (2.3, 0.5, 2.0, 0.65, 0.7),
          (-2.3, 0.5, 2.0, 0.65, 0.7),
        ],
        'many' => [
          (0.6, 0.5, 2.0, 0.6, 0.7),
          (-0.6, 0.5, 2.0, 0.6, 0.7),
          (1.65, 0.62, 3.0, 0.55, 0.8),
          (-1.65, 0.62, 3.0, 0.55, 0.8),
          (2.6, 0.45, 1.6, 0.7, 0.65),
          (-2.6, 0.45, 1.6, 0.7, 0.65),
        ],
        _ => const <(double, double, double, double, double)>[],
      },
    ];
    final thick = math.min(
      math.min(height, radius) * 0.16 + 0.02 * u,
      height * 0.1,
    );
    for (var i = 0; i < 6; i++) {
      // (Unused ones rest inside the body, so every slime has the same
      // skeleton.)
      final used = i < kinds.length;
      final (a, t0, rise, curl, len) = used
          ? kinds[i]
          : (i * math.pi / 3, 0.45, 0.5, 0.3, 0.1);
      // (High enough on a low body to stay off the ground as it squashes.)
      final t = math.min(0.8, math.max(t0, thick * 4 / height));
      final o = Vector3(math.sin(a), 0, math.cos(a));
      final root = used
          ? point(t, a) - normalAt(t, a) * (thick * 0.6)
          : centre(t) + Vector3(0, t * height, 0) + o * (radiusAt(t, a) * 0.2);
      final seg = (used ? len * tl * u : 0.05 * u) / 3;
      final pts = [root];
      var dir = (o + Vector3(0, rise, 0)).normalized();
      final side = o.cross(Vector3(0, 1, 0)).normalized();
      for (var k = 0; k < 3; k++) {
        pts.add(pts.last + dir * seg);
        // (Curling up and over toward the body.)
        dir = Quaternion.axisAngle(side, -curl).rotated(dir)..normalize();
      }
      final r0 = used ? thick * (tendrils == 'nubs' ? 1.15 : 1.0) : 0.0;
      // The nearest side joint holds it.
      final parent = sideNames[(((a / (math.pi / 2)).round() % 4) + 4) % 4];
      out.add(
        SlimeTendril(
          pts,
          tendrils == 'nubs' || tendrils == 'arms'
              ? [r0, r0 * 0.95, r0 * 0.9, r0 * 0.85]
              : [r0, r0 * 0.8, r0 * 0.58, r0 * 0.36],
          o,
          parent,
        ),
      );
    }
    tendrilList = out;

    // What floats inside: within the body at its middle, small enough to
    // stay inside when it melts flat.
    final inT = insideT;
    final inR = math.min(radiusAt(inT, 0), radiusAt(inT, math.pi / 2)) * 0.62;
    final inH = height * 0.15;
    final mid = insideAt;
    final things = <SlimeThing>[];
    Quaternion turn(double yaw, double pitch, double roll) =>
        Quaternion.axisAngle(Vector3(0, 1, 0), yaw) *
        Quaternion.axisAngle(Vector3(1, 0, 0), pitch) *
        Quaternion.axisAngle(Vector3(0, 0, 1), roll);
    final ts = z('insideSize');
    // (Lying flatter in a low body.)
    final flat = math.min(1.0, height / radius);
    void skull(Vector3 at, double yaw) => things.add(
      SlimeThing(
        'skull',
        at,
        math.min(inH * 1.2, inR * 0.6) * ts,
        turn(yaw, -0.15, 0.1),
      ),
    );
    void bones(int n) {
      for (var i = 0; i < n; i++) {
        final a = i * 2.1 + 0.4;
        things.add(
          SlimeThing(
            'bone',
            mid +
                Vector3(
                  math.sin(a) * inR * 0.35,
                  (slimeHash(i, 5, 3) - 0.6) * inH * 0.9,
                  math.cos(a) * inR * 0.3,
                ),
            math.min(inR * 1.1, height * 0.9) * ts,
            turn(a * 1.3, 0.25 * flat * (i.isEven ? 1 : -1), 0.15 * flat),
          ),
        );
      }
    }

    void coins(int n) {
      for (var i = 0; i < n; i++) {
        final a = i * 2.39996, rr = inR * 0.75 * math.sqrt((i + 0.5) / n);
        things.add(
          SlimeThing(
            'coin',
            mid +
                Vector3(
                  math.sin(a) * rr,
                  -inH * 0.75 + inH * 0.5 * slimeHash(i, 9, 4),
                  math.cos(a) * rr,
                ),
            math.min(inR * 0.27, inH * 1.4) * ts,
            turn(a, 0.5 * (slimeHash(i, 7, 4) - 0.5), 0.6 * slimeHash(i, 8, 4)),
          ),
        );
      }
    }

    void sword(double yaw) => things.add(
      SlimeThing(
        'sword',
        mid + Vector3(0, inH * 0.1, 0),
        inR * 2.3 * ts,
        turn(yaw, 0, math.atan2(inH * 1.2, inR * 1.6)),
      ),
    );

    // (Things from the other creators: where they float, as shares of the
    // room there; each one small enough, as it lies, to fit when it melts.)
    final eaten = p('digest'), withJaw = p('skullJaw') == 'on';
    void relic(
      int i,
      String kind,
      double x,
      double y,
      double z0,
      double size,
      (double, double, double) lie,
    ) {
      final r = math.min(radiusAt(y, 0), radiusAt(y, math.pi / 2)) * 0.92;
      final (yaw, pitch, roll) = lie;
      things.add(
        SlimeThing(
          kind,
          centre(y) + Vector3(x * r, y * height, z0 * r),
          size * ts * math.min(height, radius * 2),
          turn(yaw, pitch, roll),
          stage: switch (eaten) {
            'part' => relicPart,
            'most' => relicMost,
            'mixed' => const [
              relicPart, relicWhole, relicPart, relicPart, //
              relicWhole, relicMost,
            ][i],
            _ => relicWhole,
          },
          jaw: withJaw,
        ),
      );
    }

    switch (inside) {
      case 'bubbles':
        for (var i = 0; i < 9; i++) {
          final a = i * 2.39996;
          final rr = inR * 0.85 * math.sqrt((i + 0.5) / 9);
          things.add(
            SlimeThing(
              'bubble',
              mid +
                  Vector3(
                    math.sin(a) * rr,
                    (slimeHash(i, 2, 6) - 0.5) * 1.6 * inH,
                    math.cos(a) * rr,
                  ),
              math.min(inR, inH * 2.4) * (0.1 + 0.1 * slimeHash(i, 3, 6)) * ts,
              Quaternion.identity(),
            ),
          );
        }
      case 'nucleus':
        things.add(
          SlimeThing(
            'nucleus',
            mid + Vector3(0, inH * 0.3, 0),
            math.min(inR * 0.6, inH * 1.3) * ts,
            turn(0.3, 0.2, 0),
          ),
        );
      case 'bones':
        bones(4);
      case 'skull':
        skull(mid + Vector3(0, inH * 0.15, inR * 0.15), 0.35);
      case 'remains':
        skull(mid + Vector3(inR * 0.25, inH * 0.15, inR * 0.2), 0.5);
        bones(3);
      case 'coins':
        coins(14);
      case 'sword':
        sword(-0.35);
      case 'hoard':
        coins(10);
        sword(-0.5);
      case 'oldSkull':
        relic(0, 'oldSkull', -0.04, 0.46, 0.1, 0.44, (0.35, -0.1, 0.12));
      case 'armour':
        relic(0, 'helmet', 0.38, 0.66, 0.2, 0.42, (0.5, -0.2, 0.25));
        relic(1, 'breastplate', -0.3, 0.42, -0.05, 0.56, (0.3, 0.7, 0.25));
        relic(2, 'greave', 0.36, 0.26, -0.25, 0.5, (0.4, 1.3, 0.2));
      case 'arms':
        relic(0, 'shield', -0.16, 0.36, 0.0, 0.62, (0.4, 0.6, 0.12));
        relic(1, 'relicSword', 0.1, 0.62, 0.12, 1.1, (0.5, 0.2, 0.2));
      case 'meal':
        relic(0, 'oldSkull', 0.16, 0.6, 0.46, 0.4, (0.3, -0.15, 0.18));
        relic(1, 'helmet', -0.5, 0.7, -0.05, 0.4, (-0.6, -0.3, -0.35));
        relic(2, 'breastplate', -0.36, 0.3, 0.26, 0.5, (0.5, 0.75, 0.3));
        relic(3, 'shield', 0.45, 0.27, 0.0, 0.56, (0.7, 0.7, -0.2));
        relic(4, 'relicSword', 0.0, 0.47, -0.42, 1.1, (0.3, 0.3, 0.24));
        relic(5, 'greave', 0.5, 0.74, -0.32, 0.44, (0.9, 1.2, 0.3));
    }
    // (Each one shrunk, if it must be, until it is well inside.)
    final fitted = [
      for (final th in things)
        () {
          if (th.isRelic) return _seated(th);
          var size = th.size;
          for (var i = 0; i < 16; i++) {
            final t = SlimeThing(th.kind, th.at, size, th.turn);
            if (thingHull(t).every((p) => contains(p, 0.08))) return t;
            size *= 0.85;
          }
          return SlimeThing(th.kind, th.at, size, th.turn);
        }(),
    ];
    this.things = fitted;
    var floor = mid.y;
    for (final th in fitted) {
      if (th.isRelic) continue;
      for (final p in thingHull(th)) {
        floor = math.min(floor, p.y);
      }
    }
    insideDepth = math.max(0.0, floor - 0.03 * height);
  }

  /// [th] shrunk, and moved in, until it is well inside and low enough, as it
  /// lies, to stay inside when the body melts flat.
  SlimeThing _seated(SlimeThing th) {
    var size = th.size;
    var at = th.at;
    final mid = centre(at.y / height);
    for (var i = 0; i < 40; i++) {
      final t = SlimeThing(
        th.kind,
        at,
        size,
        th.turn, //
        stage: th.stage,
        jaw: th.jaw,
      );
      final low = halfHeight(t) > 0.21 * height;
      if (!low && thingHull(t).every((p) => contains(p, 0.17))) return t;
      if (low || i.isOdd) {
        size *= 0.94;
      } else {
        at = Vector3(
          mid.x + (at.x - mid.x) * 0.92,
          at.y, //
          mid.z + (at.z - mid.z) * 0.92,
        );
      }
    }
    return SlimeThing(
      th.kind,
      at,
      size,
      th.turn, //
      stage: th.stage,
      jaw: th.jaw,
    );
  }

  /// How far what floats inside may sink before it would touch its
  /// foot (metres).
  late final double insideDepth;

  /// Points round the outside of [th] (body space), to fit it inside.
  List<Vector3> thingHull(SlimeThing th) {
    final z = th.size;
    if (th.isRelic) {
      return [
        for (final v in Relic.of(th.kind).hull(th.jaw))
          th.at + th.turn.rotated(v * z),
      ];
    }
    final local = switch (th.kind) {
      'bone' => [
        for (final x in [-0.6, 0.6])
          for (final (y, w) in [
            (0.1, 0.0),
            (-0.1, 0.0),
            (0.0, 0.14),
            (0.0, -0.14),
          ])
            Vector3(x, y, w),
      ],
      'coin' => [
        for (var j = 0; j < 8; j++)
          for (final y in [-0.08, 0.08])
            Vector3(
              math.cos(j * math.pi / 4) * 0.5,
              y,
              math.sin(j * math.pi / 4) * 0.5,
            ),
      ],
      'sword' => [
        Vector3(0.5, 0, 0),
        Vector3(-0.5, 0, 0),
        Vector3(-0.12, 0, 0.14),
        Vector3(-0.12, 0, -0.14),
        Vector3(0.2, 0.08, 0),
        Vector3(0.2, -0.08, 0),
      ],
      _ => [
        for (final (x, y, w) in [
          (1.0, 0.0, 0.0), (-1.0, 0.0, 0.0), (0.0, 1.0, 0.0), //
          (0.0, -1.0, 0.0), (0.0, 0.0, 1.0), (0.0, 0.0, -1.0),
          (0.6, 0.6, 0.6), (-0.6, -0.6, 0.6), (0.6, -0.6, -0.6),
          (-0.6, 0.6, -0.6),
        ])
          Vector3(x, y, w),
      ],
    };
    return [for (final v in local) th.at + th.turn.rotated(v * z)];
  }

  /// The ring middle's offset at [t] (a crest leans over its front).
  Vector3 centre(double t) => shape == 'crest'
      ? Vector3(0, 0, 0.95 * radius * math.pow(t.clamp(0.0, 1.0), 2.4))
      : Vector3.zero();

  /// The bumps of its surface (a share of the radius) at [t], angle [a]:
  /// lumps, cells, drips, kept low round the face so the eyes sit well.
  double bump(double t, double a) {
    if (surface == 'smooth' || surface == 'bubbly') return 0;
    if (isFlesh) return -fleshDeep * _sunk(t, a);
    final x = (a / (2 * math.pi) + 0.5) * SlimeSpec.around;
    double v;
    if (surface == 'drippy') {
      // (Runs down the sides, wider at their feet.)
      v = 0;
      for (var i = 0; i < 7; i++) {
        final c = -math.pi + (i + 0.5) * 2 * math.pi / 7 + 0.2;
        var da = (a - c).abs();
        if (da > math.pi) da = 2 * math.pi - da;
        final run = 0.25 + 0.4 * slimeHash(i, 1, 12);
        v +=
            0.09 *
            math.exp(-math.pow(da / 0.14, 2)) *
            _smooth(run + 0.1, run - 0.15, t);
      }
      v -= 0.02;
    } else if (surface == 'honeycomb') {
      final cu = x / 2, cv = t * 7;
      final fu = cu - cu.floor() - 0.5, fv = cv - cv.floor() - 0.5;
      v = _lumps * (1 - 4 * (fu * fu + fv * fv)) - _lumps * 0.3;
    } else {
      v = _lumps * (_noise(x / 3, t * 5, 31, 8) - 0.5) * 2;
    }
    if (eyeKind == 'none' && mouth == 'none') return v;
    final face = math.exp(
      -math.pow(a / 0.75, 2) - math.pow((t - faceT + 0.1) / 0.28, 2),
    );
    return v * (1 - 0.85 * face);
  }

  /// Whether it has one big eye.
  bool get oneEye => eyeKind == 'cyclops' || eyeKind == 'bloodshot';

  /// Whether its skin is flesh: folds or muscles that run on over every edge
  /// of it (flesh.dart).
  bool get isFlesh =>
      surface == 'brain' || surface == 'meat' || surface == 'raw';

  /// How deep its folds are, or the fat between its muscles (a share of its
  /// radius): no deeper than a flat one has room for when it melts.
  double get fleshDeep => math.min(switch (surface) {
    'brain' => 0.1,
    'raw' => 0.06,
    _ => 0.045,
  }, 0.18 * height / radius);

  /// Rings further in across a flat top than a body's own last one (share up
  /// it): folds need cutting there too.
  List<double> get crownRings {
    final from = _profile(0.997);
    if (from < 0.3) return const [];
    return [
      for (final k in from > 0.5 ? const [0.66, 0.33] : const [0.5])
        () {
          var lo = 0.997, hi = 1.0;
          for (var i = 0; i < 40; i++) {
            final m = (lo + hi) / 2;
            _profile(m) > from * k ? lo = m : hi = m;
          }
          return (lo + hi) / 2;
        }(),
    ];
  }

  /// Whether its flat top has a picture of its own, laid flat: what runs round
  /// a slime would be drawn in to a point there.
  bool get hasCrown => isFlesh && relics.isEmpty;

  /// Where that starts (share up it): a block's from its edge in, a round
  /// one's from a third of the way out.
  late final double crownFrom = () {
    if (isBlock) return blockTop;
    var t = 1.0;
    while (t > 0.6 && _profile(t) < 0.36) {
      t -= 0.002;
    }
    return t;
  }();

  /// A place on its flat top in that picture (0..1 across it, its front at 1).
  (double, double) crownUv(double t, double a) {
    final r = _profile(t) / _profile(crownFrom) * _round(a) / 2.1;
    return (
      (0.5 + r * math.sin(a)).clamp(0.0, 1.0),
      (0.5 + r * math.cos(a)).clamp(0.0, 1.0),
    );
  }

  /// And back.
  (double, double) crownAt(double u, double v) {
    final x = (u - 0.5) * 2.1, z = (v - 0.5) * 2.1;
    final a = math.atan2(x, z);
    final want = math.sqrt(x * x + z * z) / _round(a) * _profile(crownFrom);
    var lo = 0.5, hi = 1.0;
    for (var i = 0; i < 30; i++) {
      final m = (lo + hi) / 2;
      _profile(m) > want ? lo = m : hi = m;
    }
    return ((lo + hi) / 2, a);
  }

  /// How far down a fleshy one's picture ([0] its top .. 1 its foot) [t] is,
  /// and back: by the way along its outline, so its top has its share.
  double skinV(double t) => 1 - _along(_skinTs, _skin, t.clamp(0.0, 1.0));

  double skinT(double v) => _along(_skin, _skinTs, 1 - v.clamp(0.0, 1.0));

  /// What [to] is where [from] (rising) is [x].
  static double _along(List<double> from, List<double> to, double x) {
    var lo = 0, hi = from.length - 1;
    while (hi - lo > 1) {
      final m = (lo + hi) ~/ 2;
      from[m] <= x ? lo = m : hi = m;
    }
    final f = (x - from[lo]) / math.max(1e-12, from[hi] - from[lo]);
    return to[lo] + (to[hi] - to[lo]) * f.clamp(0.0, 1.0);
  }

  // (Closer and closer by its top: all of a flat one is in its last share.)
  static final _skinTs = [
    for (var i = 0; i < 160; i++) i / 160 * 0.99,
    for (var i = 0; i <= 80; i++) 1 - 0.01 * math.pow(1 - i / 80, 4),
  ];
  late final List<double> _skin = [for (final f in _far) f / _far.last];

  /// How long its outline is from its foot to the middle of its top (metres).
  double get _skinLong => _far.last;
  late final List<double> _far = () {
    final far = [0.0];
    for (var i = 1; i < _skinTs.length; i++) {
      final (x0, y0) = outline(_skinTs[i - 1]);
      final (x1, y1) = outline(_skinTs[i]);
      far.add(
        far.last + math.sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0)),
      );
    }
    return far;
  }();

  /// Where its skin is at [t], angle [a], before its folds, for flesh.dart.
  Vector3 fleshAt(double t, double a) {
    final r = radius * _profile(t) * _round(a);
    return (centre(t) +
            Vector3(r * math.sin(a), rise(t) * height, r * math.cos(a))) /
        (0.5 * u);
  }

  /// The ways its skin runs at [t], angle [a]: round it and up it, at right
  /// angles (as [fleshAt] has it).
  (Vector3, Vector3) skinWays(double t, double a) {
    const e = 1e-3;
    final back = t > 1 - e;
    final low = back ? t - e : t;
    var up = fleshAt(low + e, a) - fleshAt(low, a);
    up = up.length < 1e-9 ? Vector3(0, 1, 0) : up.normalized();
    var round = fleshAt(low, a + e) - fleshAt(low, a - e);
    round -= up * round.dot(up);
    if (round.length < 1e-7) {
      round = Vector3(math.cos(a), 0, -math.sin(a));
      round -= up * round.dot(up);
    }
    return (round.normalized(), up);
  }

  /// Measured with no folds.
  var _level = false;

  /// How far in from its swells its flesh is there (0 on one .. 1 in the
  /// bottom of a groove): none round an eye, the lips and its foot.
  double _sunk(double t, double a) {
    if (_level) return 0;
    // (Kept: the same places are asked for over and over as it is cut, but
    // not before its mouth is set in it.)
    if (!maw || _mawSet) return _sunkAt[(t, a)] ??= _measured(t, a);
    return _measured(t, a);
  }

  final _sunkAt = <(double, double), double>{};

  double _measured(double t, double a) {
    final p = fleshAt(t, a);
    final v = switch (surface) {
      'brain' => 1 - brainFold(p),
      'raw' => 1 - rawBulge(p),
      _ =>
        1 -
            muscleSwell(() {
              final (e1, e2) = skinWays(t, a);
              return muscleOn(p, e1, e2).gap;
            }()),
    };
    var much = _smooth(0.0, 0.07, t);
    if (eyeKind != 'none' && eyeKind != 'stalks' && eyeKind != 'many') {
      final wide = oneEye ? 0.34 : 0.55;
      much *=
          1 -
          math.exp(-math.pow(a / wide, 4) - math.pow((t - faceT) / 0.15, 4));
    }
    if (mouth != 'none' && !maw) {
      much *=
          1 -
          math.exp(
            -math.pow(a / 0.5, 4) - math.pow((t - faceT + 0.25) / 0.15, 4),
          );
    }
    if (_mawSet) {
      final (x, y) = mawXY(t, a);
      if (a.abs() < 1.5) {
        much *= _smooth(1.0, 1.55, math.max(x.abs(), y.abs()));
      }
    }
    return v * much;
  }

  // A maw: a hole in its front, drawn round on its skin (maw.dart).

  /// Whether its mouth is one.
  bool get maw => mouth == 'maw';
  var _mawSet = false;

  /// Half its width and half its height as it rests, over its lips (metres).
  (double, double) get mawHalf =>
      (mouthWidth / 2, mawLies ? _liesHalf : mouthWidth * mouthHalfShare);

  /// Whether it lies open on top of a body too flat to have it in its front:
  /// wide and low, and measured along the skin.
  bool get mawLies => maw && shape == 'puddle';
  late final double _liesHalf;

  /// What its lips, its gums and its teeth are measured by: its width, or what
  /// that would be were it as round as the rest (metres).
  double get mawSize => mawLies ? _liesHalf / mouthHalfShare : mouthWidth;

  /// How deep its throat goes (a share of its width): less where something
  /// else is in there.
  double get mawDepth => mawLies
      // (Down into it, not out through its foot.)
      ? math.min(0.45, 0.8 * mouthT * height / mawSize)
      : math.min(inside == 'none' ? 0.62 : 0.34, radius * 0.95 / mouthWidth);

  /// How high up it a maw's middle is: where, open wide, it fits between the
  /// ground and the eyes.
  double _mawHeight(double er) {
    if (mawLies) return skinT(1 - 0.36);
    final (lo, hi) = _mawRoom(er);
    return lo + (hi - lo) * 0.69;
  }

  (double, double) _mawRoom(double er) {
    final open = eyeKind == 'none' || eyeKind == 'stalks' || eyeKind == 'many';
    final eye = (oneEye ? 1.7 : 1.0) * er / height;
    final hi = open ? (isBlock ? 0.84 : 0.78) : faceT - eye * 1.15;
    return (0.09, math.max(0.3, hi));
  }

  void _seatMaw(double er, double size) {
    if (mawLies) {
      final much = math.min(1.0, 0.55 + 0.45 * size);
      mouthWidth = 1.7 * radius * _profile(mouthT) * much;
      _liesHalf = 0.17 * _skinLong * much;
      _mawSet = true;
      return;
    }
    final (lo, hi) = _mawRoom(er);
    final room = (hi - lo) * height;
    final k = 2 * mouthHalfShare + jawShare * 1.2 + 0.06;
    final round = radiusAt(mouthT, 0) * (isBlock ? 1.5 : 1.35);
    mouthWidth =
        math.min(room / k, round) * math.min(1.0, 0.55 + 0.45 * size / 1.0);
    _mawSet = true;
  }

  /// The angle [x] metres across its front at the mouth's height.
  double mawAngle(double x) {
    final r = math.max(radius * _profile(mouthT), 1e-6);
    return isBlock ? math.atan(x / r) : x / r;
  }

  /// A place on its skin [x] metres across from the mouth's middle and [y] up.
  (double, double) mawAt(double x, double y) => (
    mawLies ? skinT(skinV(mouthT) - y / _skinLong) : mouthT + y / height,
    mawAngle(x),
  );

  /// A place on its skin in the mouth's own halves: 1 is its lips' edge.
  (double, double) mawXY(double t, double a) {
    final (hx, hy) = mawHalf;
    final r = math.max(radius * _profile(mouthT), 1e-6);
    final b = a.clamp(-1.5, 1.5);
    final up = mawLies
        ? (skinV(mouthT) - skinV(t)) * _skinLong
        : (t - mouthT) * height;
    return ((isBlock ? math.tan(b) : b) * r / hx, up / hy);
  }

  /// A mouth's corners: between an oval and a box.
  static const _mawSquare = 2.3;

  /// How high the mouth's edge is [x] across it (both in its halves).
  static double mawEdge(double x) => math
      .pow(
        math.max(0.0, 1 - math.pow(x.abs().clamp(0.0, 1.0), _mawSquare)),
        1 / _mawSquare,
      )
      .toDouble();

  /// [x], [y] on a box's edge drawn in to the mouth's.
  static (double, double) mawRound(double x, double y, [double much = 1]) {
    final r = math.max(x.abs(), y.abs());
    if (r < 1e-9) return (x, y);
    final e = math.pow(
      math.pow(x.abs(), _mawSquare) + math.pow(y.abs(), _mawSquare),
      1 / _mawSquare,
    );
    final k = math.pow(r / e, much).toDouble();
    return (x * k, y * k);
  }

  /// Where the body's own rings cross at [t], angle [a], drawn in round the
  /// mouth's edge (less, further from it).
  (double, double) mawBend(double t, double a) {
    if (a.abs() > 1.4) return (t, a);
    final (x, y) = mawXY(t, a);
    final r = math.max(x.abs(), y.abs());
    // (Where there is little room past it, only close by.)
    final far = mawLies ? 1.35 : 1.8;
    if (r >= far) return (t, a);
    final (x1, y1) = mawRound(x, y, 1 - _smooth(1.0, far, r));
    final (hx, hy) = mawHalf;
    return mawAt(x1 * hx, y1 * hy);
  }

  /// How the mouth's edge follows the skeleton at ([x], [y]) (in its halves):
  /// its upper lip its skin, its lower one the jaw.
  Map<String, double> mawWeights(double x, double y) {
    final (hx, hy) = mawHalf;
    final (t, a) = mawAt(x * hx, y * hy);
    return mixWeights(weightsAt(t, a), const {
      'jaw': 1.0,
    }, _smooth(0.12, -0.55, y));
  }

  /// Where an element's lights sit on it: the ways round and the heights.
  static const lightRows = [0.98, 1.62, 2.26, 2.9];
  static const lightUps = [0.86, 0.68, 0.5, 0.32, 0.15];
  double get lightSize =>
      0.075 * math.sqrt(radius * height) * (design.sizes['elementSize'] ?? 1.0);

  /// Whether an eye of [r] at [p] would take the place of one.
  bool _lightAt(Vector3 p, double r) =>
      elementSeatGroups(design).contains('light') &&
      lightRows.any(
        (a) => lightUps.any(
          (t) =>
              (point(t, a) - p).length < r * 1.1 + lightSize * 1.5 ||
              (point(t, -a) - p).length < r * 1.1 + lightSize * 1.5,
        ),
      );

  /// Whether its mouth, painted on, has a jaw that drops.
  bool get jawed => mouth == 'small' || mouth == 'gape' || mouth == 'fanged';

  /// How far in the skin lies behind a mouth painted on it, at [t], angle [a]:
  /// out of the way as it opens (metres).
  double behindMouth(double t, double a) {
    if (!jawed || a.abs() > 1.4) return 0;
    final y = (t - mouthT) * height / (mouthWidth * mouthHalfShare);
    final x = a * math.max(radiusAt(mouthT, 0), 1e-6) / (mouthWidth / 2);
    final e = math.sqrt(x * x + y * y);
    return 0.16 * mouthWidth * (1 - _smooth(0.55, 1.0, e));
  }

  /// Whether its mouth comes nearer than [r] to [p] (on its skin), from as wide
  /// open as it goes to pressed flat.
  bool mouthMeets(Vector3 p, double r) {
    final (hx, hy) = maw
        ? mawHalf
        : (mouthWidth / 2, mouthWidth * (jawed ? mouthHalfShare : 0.17));
    final drop = jawed || maw ? 1.2 * jawDrop : 0.0;
    // (A big one looked at as closely as a small one, to the edge of its lips.)
    final n = maw ? 9 : 4, lip = maw ? 1.2 : 1.0;
    for (var i = -n; i <= n; i++) {
      final q = i * i / (n * n);
      // (Its corners go out to the sides as it is pressed.)
      final x = 1.15 * i / n;
      final e = maw ? hy * lip * mawEdge(i / n) : hy * math.sqrt(1 - q);
      for (var j = 0; j <= 2 * n; j++) {
        // (A closed one is no more than its line.)
        final line = switch (mouth) {
          'smile' => 0.25 * q - 0.13,
          'frown' => 0.12 - 0.28 * q,
          'cat' => 0.06 - 0.16 * j / (2 * n),
          _ => null,
        };
        final y = line != null
            ? line * mouthWidth
            : e - (2 * e + drop) * j / (2 * n);
        final (t, a) = maw
            ? mawAt(x * hx, y)
            : (
                mouthT + y / height,
                x * hx / math.max(radiusAt(mouthT, 0), 1e-6),
              );
        final v = p - point(t.clamp(0.0, 1.0), a);
        // (Pressed flat, what is above it comes down to it.)
        if (v.y > 0) v.y *= _pressed;
        if (v.length < r) return true;
      }
    }
    return false;
  }

  static const _pressed = 0.42;

  /// How its skin follows the skeleton at [t], angle [a], its chin drawn down
  /// after the jaw.
  Map<String, double> skinWeights(double t, double a) {
    final own = weightsAt(t, a);
    if (jawed && a.abs() < 1.4) {
      // (Its lower half the jaw's, and the chin under it drawn down between
      // there and its foot; less past its corners.)
      final y = (t - mouthT) * height / (mouthWidth * mouthHalfShare);
      final x = a * math.max(radiusAt(mouthT, 0), 1e-6) / (mouthWidth / 2);
      final lip = mouthT - mouthWidth * mouthHalfShare / height;
      final down = y >= -1
          ? _smooth(0.1, -0.02, y)
          : ((t - 0.04) / (lip - 0.04)).clamp(0.0, 1.0);
      final much = down * (1 - _smooth(1.2, 2.3, x.abs()));
      return much <= 0 ? own : mixWeights(own, const {'jaw': 1.0}, much);
    }
    if (!maw || a.abs() > 1.4) return own;
    final (x, y) = mawXY(t, a);
    final edge = math.max(x.abs(), y.abs());
    if (y > 0.12 || edge > 3.5) return own;
    final (ex, ey) = mawRound(x / edge, y / edge);
    final (_, hy) = mawHalf;
    // (All of it at the lip, none at its foot.)
    final lip = mawLies ? mawAt(0, -hy).$1 : mouthT - hy / height;
    final down = y >= -1 ? 1.0 : _smooth(0.04, lip, t);
    final aside = 1 - _smooth(1.0, 2.1, x.abs());
    final much = _smooth(0.12, -0.55, ey) * down * aside;
    return ex.isNaN ? own : mixWeights(own, const {'jaw': 1.0}, much);
  }

  /// How far its skin swells out into the lips there (a share of its radius).
  double _pout(double t, double a) {
    if (!_mawSet || a.abs() > 1.4) return 0;
    final (x, y) = mawXY(t, a);
    final e = math
        .pow(
          math.pow(x.abs(), _mawSquare) + math.pow(y.abs(), _mawSquare),
          1 / _mawSquare,
        )
        .toDouble();
    return 0.05 * mouthWidth / radius * (1 - _smooth(0.95, 1.55, e));
  }

  /// Whether a place on it is part of its face (clear of what grows on it).
  bool onFace(double t, double a) {
    if (maw) {
      final (x, y) = mawXY(t, a);
      if (a.abs() < 1.4 && x.abs() < 1.3 && y < 1.3 && y > -2.2) return true;
      if (eyeKind == 'none') return false;
    }
    return (eyeKind != 'none' || mouth != 'none') &&
        a.abs() < 0.85 &&
        (t - faceT + 0.08).abs() < 0.3;
  }

  /// Its raised veins, and the places along them that swell as they beat.
  late final List<SlimeVein> veinList = slimeVeins(this);
  late final List<(double, double)> beats = beatPlaces(veinList);

  /// The body's radius at [t], angle [a] (0 its front, + to its left).
  double radiusAt(double t, double a) {
    // (Its foot rounds in under it.)
    final in0 = 1 - (t / 0.035).clamp(0.0, 1.0);
    final base = 0.9 + 0.1 * math.sqrt(1 - in0 * in0);
    return radius *
        _profile(t) *
        _round(a) *
        base *
        (1 + bump(t, a) + _pout(t, a));
  }

  /// The body's surface at [t] (share of the height), angle [a].
  Vector3 point(double t, double a) {
    final r = radiusAt(t, a);
    final at =
        centre(t) + Vector3(r * math.sin(a), rise(t) * height, r * math.cos(a));
    if (isFlesh) {
      // (Across its top, its folds are as deep down as they are in at its
      // sides; not under something that sits there.)
      final up = isBlock
          ? _smooth(blockEdge, blockTop, t)
          : _smooth(0.45, 1.0, t);
      final bed = top == 'none' ? 1.0 : 1 - _smooth(0.97, 0.995, t);
      if (up * bed > 0) at.y -= fleshDeep * radius * _sunk(t, a) * up * bed;
    }
    return at;
  }

  /// The way out of the body's surface at [t], angle [a].
  Vector3 normal(double t, double a) {
    const e = 1e-3;
    // (Flesh: of the body under its folds, so what sits there stands up.)
    _level = isFlesh;
    final da = point(t, a + e) - point(t, a - e);
    final dt = point(t + e, a) - point(t - e, a);
    _level = false;
    var n = da.cross(dt);
    if (n.length < 1e-12) {
      return Vector3(math.sin(a), 0.3, math.cos(a))..normalize();
    }
    n.normalize();
    // (A dished top faces up.)
    if (isBlock && t > blockTop || mawLies) return n.y < 0 ? -n : n;
    // (Outward: away from the ring's middle.)
    final mid = centre(t) + Vector3(0, rise(t) * height, 0);
    if (n.dot(point(t, a) - mid) < 0) n = -n;
    return n;
  }

  /// Where a seeded skin's seeds are (share up it, angle): staggered rows, as
  /// far apart up its sides as over its edge.
  late final List<(double, double)> seeds = () {
    const rows = 7, round = 13, n = 200;
    const from = 0.09;
    final to = isBlock ? 0.89 : 0.86;
    final far = [0.0];
    double at(int i) => from + (to - from) * i / n;
    for (var i = 1; i <= n; i++) {
      final (x0, y0) = outline(at(i - 1));
      final (x1, y1) = outline(at(i));
      far.add(
        far.last + math.sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0)),
      );
    }
    return [
      for (var r = 0; r < rows; r++)
        for (var i = 0; i < round; i++)
          (
            at(
              math.max(
                0,
                far.indexWhere(
                  (f) =>
                      f >=
                      far.last *
                          ((r + 0.12 * (slimeHash(i, r, 73) - 0.5)) /
                                  (rows - 1))
                              .clamp(0.0, 1.0),
                ),
              ),
            ),
            -math.pi +
                2 *
                    math.pi *
                    (i +
                        (r.isOdd ? 0.5 : 0) +
                        0.16 * (slimeHash(i, r, 74) - 0.5)) /
                    round,
          ),
    ];
  }();

  /// How high the body's top is over [p] (metres).
  double topOver(Vector3 p) {
    // (Up from [p] itself to where the skin comes in over it.)
    var a = (p.y / height).clamp(0.0, 0.98), b = 1.0;
    bool under(double t) {
      final c = centre(t), dx = p.x - c.x, dz = p.z - c.z;
      return math.sqrt(dx * dx + dz * dz) < radiusAt(t, math.atan2(dx, dz));
    }

    for (var i = 0; i < 20; i++) {
      final m = (a + b) / 2;
      under(m) ? a = m : b = m;
    }
    return rise(a) * height;
  }

  /// Where the line through [p] along [out] comes out of the body: looked for
  /// [reach] either side of [p].
  Vector3 seat(Vector3 p, Vector3 out, double reach) {
    var a = -reach, b = reach;
    if (contains(p + out * b) || !contains(p + out * a)) return p;
    for (var i = 0; i < 24; i++) {
      final m = (a + b) / 2;
      contains(p + out * m) ? a = m : b = m;
    }
    return p + out * b;
  }

  /// An open mouth's half height (a share of its width).
  double get mouthHalfShare => switch (mouth) {
    'small' => 0.36,
    'fanged' => 0.24,
    'maw' => 0.33,
    _ => 0.28,
  };

  /// How far the jaw drops when wide open (metres).
  double get jawDrop => (maw ? mawSize : mouthWidth) * jawShare;
  double get jawShare => mawLies ? 0.22 : (maw ? 0.32 : 0.45);

  /// Where the skin is that its jaw goes with (share up it): the mouth's
  /// middle, or the lower lip of one that lies open.
  late final double jawT = mawLies ? mawAt(0, -mawHalf.$2).$1 : mouthT;

  /// Joints at rest (body space).
  Vector3 get coreJoint => centre(coreT) + Vector3(0, coreT * height, 0);
  Vector3 get crownJoint => centre(crownT) + Vector3(0, crownT * height, 0);
  Vector3 get insideAt => centre(insideT) + Vector3(0, insideT * height, 0);

  /// The top of its body (where a topping sits) and the way up there.
  Vector3 get topAt => centre(1) + Vector3(0, rise(1) * height, 0);

  /// The four side joints (front, left, back, right) at the core's height
  /// on the surface, and the four rim joints round its foot.
  static const sideNames = ['sideF', 'sideL', 'sideB', 'sideR'];
  static const rimNames = ['rimF', 'rimL', 'rimB', 'rimR'];
  static const sideAngles = [0.0, math.pi / 2, math.pi, -math.pi / 2];

  Vector3 sideJoint(int i) => point(coreT, sideAngles[i]);
  Vector3 rimJoint(int i) => point(0, sideAngles[i]);

  /// How a point of the body at [t], angle [a] follows the skeleton:
  /// its foot the rims, its middle the sides, its top the crown, each
  /// shared between the two nearest ways round.
  Map<String, double> weightsAt(double t, double a) {
    final q = (a / (math.pi / 2));
    final i0 = q.floor();
    final f = q - i0;
    final w0 = math.pow(math.cos(f * math.pi / 2), 2).toDouble();
    final n0 = ((i0 % 4) + 4) % 4, n1 = (n0 + 1) % 4;
    final out = <String, double>{};
    void add(String k, double w) {
      if (w > 1e-5) out[k] = (out[k] ?? 0) + w;
    }

    final tc = t.clamp(0.0, 1.0);
    if (tc <= coreT) {
      final k = tc / coreT;
      add(rimNames[n0], (1 - k) * w0);
      add(rimNames[n1], (1 - k) * (1 - w0));
      add(sideNames[n0], k * w0);
      add(sideNames[n1], k * (1 - w0));
    } else {
      final k = _smooth(coreT, 1.0, tc);
      add(sideNames[n0], (1 - k) * w0);
      add(sideNames[n1], (1 - k) * (1 - w0));
      add('crown', k);
    }
    return out;
  }

  /// The weights of a point [p] (body space) on or near the surface.
  Map<String, double> weightsOf(Vector3 p) {
    final t = height <= 0 ? 0.0 : p.y / height;
    final c = centre(t);
    final a = math.atan2(p.x - c.x, p.z - c.z);
    return weightsAt(t, a);
  }

  /// Whether [p] (body space) is inside the body, [margin] (a share)
  /// within its surface.
  bool contains(Vector3 p, [double margin = 0.0]) {
    final t = p.y / height;
    if (t <= 0 || t >= (isBlock ? 0.92 : 1)) return false;
    final c = centre(t);
    final dx = p.x - c.x, dz = p.z - c.z;
    final a = math.atan2(dx, dz);
    return math.sqrt(dx * dx + dz * dz) < radiusAt(t, a) * (1 - margin);
  }
}
