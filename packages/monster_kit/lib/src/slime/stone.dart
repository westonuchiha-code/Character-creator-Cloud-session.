/// A slime made out of stones: its shape broken into big chunks of rock that
/// fit each other, each whole and on a joint of its own, a dark heart behind
/// the cracks. It moves as a heap of stones does: a move tells every stone
/// where to go, and they get there with weight, shoving and grinding on each
/// other and on the ground, none of them through another ([StoneHeap]).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../elements.dart';
import '../mesher.dart';
import '../model.dart';
import '../rock.dart';
import '../rock_body.dart';
import 'moves.dart';
import 'paint.dart';
import 'rig.dart';
import 'spec.dart';

part 'stone_parts.dart';

/// Its picture's page, in texels (its own in one corner).
const _texels = 256.0;

/// One chunk of it: its stones (the first is the chunk, the rest grow on it:
/// teeth), where its joint is, and whether it is the heart.
class SlimeStone {
  SlimeStone(
    this.joint,
    this.stone,
    this.at, {
    this.heart = false,
    this.limb,
    this.path = const [],
    this.loose = false,
  });
  final String joint;
  Stone stone;
  final Vector3 at;
  final bool heart;

  /// What stands on it: teeth, horns, splinters. [snowy]: those that are
  /// white.
  final grown = <Stone>[], snowy = <Stone>[];

  /// The room what is set in it takes (crystals, cubes), as stones.
  final studs = <Stone>[];

  /// The room of each eye that is set in it, as a stone: the rest keep off
  /// that too.
  final sight = <Stone>[];

  /// How far into each of those another may come and not be in the eye.
  final spare = <double>[];

  /// Corners of all else that goes with it (its lights, its crystals as they
  /// are laid): kept out of the ground.
  final hung = <Vector3>[];

  /// Which tendril it is of, which joint of that it goes with, and which
  /// chunk that grows from.
  final (int, int, int)? limb;

  /// The joints of that tendril, where its stones turn.
  final List<Vector3> path;

  /// Whether it only lies round the foot.
  final bool loose;

  /// All of it that stands in the way of the rest.
  List<Stone> get solid => [stone, ...grown, ...studs];
}

/// See [StoneHeap.mouth].
typedef StoneMouth = ({
  double y,
  double wide,
  double gap,
  double back,
  double front,
});

/// The stones of a slime.
class StoneHeap {
  StoneHeap(
    this.spec, {
    this.plain = 0,
    this.wanted = const [],
    this.most = 9,
  }) {
    _cut();
  }
  final SlimeSpec spec;
  late final SlimeRig _rig = SlimeRig(spec);

  /// The crystals, geodes and cubes it is to have, where they would be on its
  /// skin; and where those set in its stones are.
  final List<RockSeat> wanted;
  final seats = <RockSeat>[];

  /// How many of its stones are broken open on those at most.
  final int most;

  /// What there was no room for on it (the slot), and why.
  final missing = <String, String>{};

  /// How much plainer each is cut.
  final int plain;
  final chunks = <SlimeStone>[];

  /// Its eyes: which chunk, where, which way, how big.
  final eyes = <(int, Vector3, Vector3, double, bool)>[];

  /// Its mouth, a break right through it that its top hinges up from at the
  /// back: how high, half how wide, how far its upper lip stands off it, how
  /// far in it goes and how far out (null: none).
  StoneMouth? mouth;

  /// The break itself: the same for what is over it and under it.
  late final Vector3 _split = Vector3(0.05, 1, -0.06)..normalize();
  bool _over(Vector3 p) => _split.dot(p - Vector3(0, mouth!.y, 0)) > 0;
  late final Rubble _rub = Rubble(23, plain: plain);

  /// How wide a crack stands between two stones.
  late final double crack = 0.011 * math.min(spec.height, spec.radius * 2);

  List<SlimeStone> get outer => [
    for (final c in chunks)
      if (!c.heart) c,
  ];

  bool get _cube => const {'cube', 'block', 'squishy'}.contains(spec.shape);

  // ---------------------------------------------------------------- cutting
  void _cut() {
    final s = spec, h = s.height;
    final r = math.Random(71);
    double rnd(num a, num b) => a + (b - a) * r.nextDouble();
    final mid = s.centre(0.45) + Vector3(0, 0.45 * h, 0);

    if (s.mouth != 'none') {
      final open = s.jawed || s.maw;
      final y = (_cube ? 0.36 : (h < 0.5 * s.radius ? 0.5 : 0.42)) * h;
      final front = s.point(y / h, 0).z;
      final big = s.maw ? 0.8 : (s.mouth == 'small' ? 0.3 : 0.56);
      mouth = (
        y: y,
        wide:
            (big * s.mouthSize).clamp(0.2, 0.85) *
            s.radiusAt(y / h, math.pi / 2),
        gap: h * (s.maw ? 0.15 : (open ? 0.115 : 0.035)),
        back: front * (s.maw ? 0.05 : 0.25),
        front: front,
      );
    }

    // Where the stones sit, and how much each pushes the others off.
    final sites = <(Vector3, double)>[];
    if (_cube) {
      final e = _extent();
      // (Three a side, none of them even, big ones beside small.)
      for (var x = -1; x <= 1; x++) {
        for (var y = -1; y <= 1; y++) {
          for (var z = -1; z <= 1; z++) {
            if (x == 0 && y == 0 && z == 0) continue;
            sites.add((
              Vector3(
                e.x * (x * 0.64 + rnd(-0.17, 0.17)),
                h * (0.5 + y * 0.32 + rnd(-0.085, 0.085)),
                e.z * (z * 0.64 + rnd(-0.17, 0.17)),
              ),
              rnd(-1, 1) * 0.055 * e.x * e.x,
            ));
          }
        }
      }
      // (And smaller ones wedged in between, along its edges.)
      for (var k = 0; k < 7; k++) {
        final a = rnd(-math.pi, math.pi), x = math.sin(a), z = math.cos(a);
        final m = math.max(x.abs(), z.abs());
        sites.add((
          Vector3(
            e.x * 0.9 * x / m,
            h * ((k.isEven ? 0.34 : 0.66) + rnd(-0.03, 0.03)),
            e.z * 0.9 * z / m,
          ),
          -0.02 * e.x * e.x,
        ));
      }
      sites.insert(0, (Vector3(0, h * 0.5, 0), 0));
    } else {
      // (As far apart as they go, in the body under its skin.)
      final n = h < 0.5 * s.radius ? 20 : 25;
      final wish = <Vector3>[];
      for (var i = 0; i < 900; i++) {
        final t = math.pow(rnd(0, 1), 1.1).toDouble() * 0.95 + 0.03;
        final a = rnd(-math.pi, math.pi);
        final c = s.centre(t) + Vector3(0, math.min(t, 0.8) * h, 0);
        wish.add(c + (s.point(t, a) - c) * 0.66);
      }
      final heart = s.centre(0.35) + Vector3(0, 0.35 * h, 0);
      sites.add((heart, 0));
      while (sites.length <= n) {
        Vector3? best;
        var far = -1.0;
        for (final w in wish) {
          var d = double.infinity;
          for (final (p, _) in sites) {
            d = math.min(d, (p - w).length);
          }
          // (Not quite the furthest: uneven.)
          d *= rnd(0.72, 1);
          if (d > far) (best, far) = (w, d);
        }
        sites.add((best!, 0));
      }
    }

    final mo = mouth;
    if (mo != null) {
      // (None sits across the break.)
      for (final (i, (p, w)) in sites.indexed) {
        if (i == 0) continue;
        final d = _split.dot(p - Vector3(0, mo.y, 0)), least = 0.07 * h;
        if (d.abs() < least) {
          sites[i] = (p + _split * ((d < 0 ? -least : least) - d), w);
        }
      }
    }

    // Each, and what bounds it. (A crack is narrower the further in it goes:
    // along one with sides that run level, light would show right through.)
    final double size = 4 * math.max<double>(h, s.radius * 2);
    final made = <(Stone, bool)>[];
    for (var i = 0; i < sites.length; i++) {
      final (p, w) = sites[i];
      final proud = rnd(-0.03, 0.022) * math.min(h, s.radius);
      final cuts = <Cut>[
        for (final (j, (q, v)) in sites.indexed)
          if (i != j)
            ...() {
              final way = q - p, l = way.length;
              final n = way / l;
              final d = n.dot((p + q) / 2) + (w - v) / (2 * l);
              // (From the middle of its foot: none opens downward.)
              final foot = s.centre(0);
              final m = (p + q) / 2 - foot, out = m - n * n.dot(m);
              final reach = math.min(h, 2 * s.radius) / 2;
              if (i == 0 || j == 0 || out.length < 0.2 * reach) {
                return [Cut(n, d - crack / 2, inner: true)];
              }
              final o = out.normalized();
              final to = (n + o * (0.49 * crack / (0.24 * reach))).normalized();
              // (As wide as ever where it opens.)
              final skin = _skin(m).fold(s.radius * 2, (far, c) {
                final k = c.n.dot(o);
                return k < 0.2 ? far : math.min(far, (c.d - c.n.dot(foot)) / k);
              });
              final at = foot + o * math.max(skin, o.dot(m) + 0.1 * reach);
              final on = at + n * (d - crack / 2 - n.dot(at));
              return [
                Cut(to, to.dot(on), inner: true),
                Cut(n, d - crack * 0.01, inner: true),
              ];
            }(),
        for (final c in _skin(p))
          () {
            // (No two broken quite the same way.)
            final n =
                (c.n +
                        (c.n.y < -0.9
                            ? Vector3.zero()
                            : Vector3(
                                rnd(-0.075, 0.075),
                                rnd(-0.075, 0.075),
                                rnd(-0.075, 0.075),
                              )))
                    .normalized();
            final on = p + c.n * (c.d - c.n.dot(p));
            return Cut(n, n.dot(on) + (c.n.y < -0.9 ? 0 : proud));
          }(),
        if (mo != null && i > 0) ..._lips(p, mo),
      ];
      final stone = cutStone(mid, size, cuts);
      if (stone == null) continue;
      made.add((i == 0 ? stone : _chipped(stone, mid, size, rnd), i == 0));
    }

    var n = 0;
    for (final (q, isHeart) in made) {
      chunks.add(SlimeStone('stone${++n}', q, _middle(q), heart: isHeart));
    }
    if (mo != null && (s.maw || s.mouth == 'fanged')) _teeth(mo);
    _seatEyes();
    if (spec.eyeKind == 'stalks') _stalks();
    _grow(wanted);
    for (final (i, at, n, r, _) in eyes) {
      // (A little room round it, as far as the next stones leave it that:
      // where they press on each other they are never off to the last hair.)
      Stone? ball;
      var spare = 0.0;
      for (final more in const [0.12, 0.08, 0.04, 0.0]) {
        ball = cutStone(at + n * (0.4 * r), 8 * r, [
          ...hullOf([
            ...eyeRoom(at, n, r, spare: 1.06 + more),
            for (final p in eyeRoom(at, n, r, spare: 1 + more))
              p + n * (more * r),
          ], allRound),
        ]);
        spare = more * r;
        if (ball != null && _clear(ball, chunks[i])) break;
      }
      if (ball == null) continue;
      chunks[i].sight.add(ball);
      chunks[i].spare.add(spare + 0.03 * r);
    }
  }

  /// What the break of its mouth cuts off a stone that sits at [p].
  List<Cut> _lips(Vector3 p, StoneMouth mo) {
    final at = Vector3(0, mo.y, 0), over = _over(p), way = over ? -1.0 : 1.0;
    return [
      Cut(_split * way, _split.dot(at) * way - crack / 2),
      // (Broken away further toward the front: its lips.)
      if (p.x.abs() < mo.wide && p.z > mo.back)
        () {
          final up = mo.gap * (over ? 1 : -0.6);
          final a = Vector3(0, mo.y - _split.z / _split.y * mo.back, mo.back);
          final b = Vector3(0, mo.y + up, mo.front);
          final n = Vector3(1, 0, 0).cross(b - a)..normalize();
          if (n.y * way < 0) n.negate();
          return Cut(n, n.dot(a));
        }(),
    ];
  }

  /// Splinters of stone along both its lips, each between two across from it.
  void _teeth(StoneMouth mo) {
    final n = spec.maw ? 6 : 4, step = 2 * mo.wide * 0.86 / n;
    for (final over in [true, false]) {
      for (var k = 0; k < (over ? n : n - 1); k++) {
        final x0 = (k - (over ? n - 1 : n - 2) / 2) * step;
        final r = step * (over ? 0.25 : 0.2);
        final root = _root(mo, x0, step, r, over);
        if (root == null) continue;
        final (c, on) = root;
        if ((on.y - mo.y).abs() < 0.1 * mo.gap) continue;
        final long = mo.gap * (0.8 + 0.3 * slimeHash(k, 3, 5));
        final tip = Vector3(
          on.x,
          mo.y + (over ? -0.3 : 0.55) * long,
          on.z + 0.12 * r,
        );
        // (As long as goes in clear of every other stone.)
        for (var far = 1.0; far > 0.4; far -= 0.15) {
          final made = _rub.shard(
            on,
            on + (tip - on) * far,
            r * math.sqrt(far),
            back: 0.6,
            sides: 4,
          );
          if (_clear(made, c)) {
            c.grown.add(made);
            break;
          }
        }
      }
    }
  }

  /// Whether [s], to grow on [own], is clear of every other stone.
  bool _clear(Stone s, SlimeStone own) => chunks.every((o) {
    if (identical(o, own)) return true;
    for (final q in o.solid) {
      for (final (f, _) in s.faces) {
        for (var k = 0; k < f.length; k++) {
          for (final t in const [0.0, 0.25, 0.5, 0.75]) {
            final p = f[k] + (f[(k + 1) % f.length] - f[k]) * t;
            if (q.out(p) < 0.004 * spec.height) return false;
          }
        }
      }
      for (final p in q.corners) {
        if (s.out(p) < 0) return false;
      }
    }
    return true;
  });

  /// Where on a lip (the upper: [over]) a tooth [r] thick near [x0] has its
  /// whole root in one stone.
  (SlimeStone, Vector3)? _root(
    StoneMouth mo,
    double x0,
    double step,
    double r,
    bool over,
  ) {
    final up = Vector3(0, over ? 1 : -1, 0), far = 4 * spec.height;
    for (final dx in const [0.0, 0.1, -0.1, 0.2, -0.2]) {
      for (final z in const [0.9, 0.82, 0.74, 0.66]) {
        final from = Vector3(x0 + dx * step, mo.y, mo.front * z);
        for (final c in outer) {
          if (_over(c.at) != over) continue;
          final gone = c.stone.leaves(from + up * far, -up);
          if (gone == null || gone > far) continue;
          final on = from + up * (far - gone);
          if ([
            for (final (a, b) in const [(1, 0), (-1, 0), (0, 1), (0, -1)])
              on + up * (r * 0.9) + Vector3(a * r, 0, b * r),
          ].every(c.stone.holds)) {
            return (c, on);
          }
        }
      }
    }
    return null;
  }

  /// Each eye on a flat of one stone with room for the whole of it, as near
  /// where it would be as there is, a ledge of stone over it.
  void _seatEyes() {
    final s = spec;
    for (final e in s.eyes) {
      (double, int, Vector3, Vector3, double)? best;
      for (final (i, c) in chunks.indexed) {
        if (c.heart || mouth != null && !_over(c.at)) continue;
        for (final (f, cut) in c.stone.faces) {
          if (cut.inner || cut.n.dot(e.normal) < 0.55) continue;
          for (var r = e.radius; r > e.radius * 0.45; r *= 0.9) {
            final at = _inside(f, cut.n, e.at, r * 1.12);
            if (at == null) continue;
            if (eyes.any((o) => (o.$2 - at).length < (o.$4 + r) * 1.3)) {
              continue;
            }
            // (Not where the next stone leans in over it.)
            final room = eyeRoom(at, cut.n, r, spare: 1.2);
            if (chunks.any(
              (o) =>
                  !identical(o, c) &&
                  room.any((p) => o.stone.out(p) < 0.02 * r),
            )) {
              continue;
            }
            // (Nor over a fang, its root under it, but where there is no
            // other place: that fang is left out then.)
            final fang = chunks.any(
              (o) => o.grown.any((q) => StoneParts.inEye(q, at, cut.n, r)),
            );
            // (A pair of them level.)
            final level = s.eyes.length == 2 && eyes.length == 1
                ? (at.y - eyes.first.$2.y).abs()
                : 0.0;
            // (Nor behind one that stands out before it, if it need not be.)
            final lane = StoneParts.lane(at, cut.n, r);
            final hid = lane.where(
              (p) => chunks.any((o) => !identical(o, c) && o.stone.holds(p)),
            );
            final cost =
                (at - e.at).length +
                3.0 * (e.radius - r) +
                1.5 * level +
                (hid.isEmpty ? 0 : 0.2 * s.radius) +
                (fang ? 6 * s.radius : 0) +
                6 * s.radius * hid.length / lane.length;
            if (best == null || cost < best.$1) best = (cost, i, at, cut.n, r);
            if (!fang) break;
          }
        }
      }
      if (best == null) {
        missing['eyes'] = StoneParts._noRoom;
        continue;
      }
      final (_, i, at, n, r) = best;
      for (final c in chunks) {
        c.grown.removeWhere((q) => StoneParts.inEye(q, at, n, r));
      }
      eyes.add((i, at, n, r, e.second));
    }
    if (s.eyeKind == 'many') return;
    // (Their ledges when all of them are there: none leans into the next.)
    for (final (i, at, n, r, _) in eyes) {
      var up = Vector3(0, 1, 0) - n * n.y;
      if (up.length < 0.1) up = Vector3(0, 0, -1);
      up.normalize();
      // (Lower toward the middle: a frown.)
      final lean = at.x.abs() < 0.1 * s.radius
          ? 0.0
          : at.x.sign * (s.eyeKind == 'angry' ? 0.45 : 0.22);
      final x = (up.cross(n) + up * lean).normalized(), y = n.cross(x);
      // (Over the ball, never in it: broken off along it, leaning out.)
      final over = (up * 0.88 + n * 0.47).normalized();
      // (As big as goes in, or further out.)
      for (var k = 1.0, done = false; !done && k > 0.5; k *= 0.85) {
        for (final (out, low) in const [
          (0.3, 1.32),
          (0.5, 1.22),
          (0.7, 1.12),
          (0.85, 1.05),
        ]) {
          final lump = _rub.chunk(
            at + up * (r * low) + n * (r * out),
            x * (r * 1.3 * k),
            y * (r * 0.42 * k),
            n * (r * math.max(0.55, 0.8 - 0.2 * out)),
            cuts: 9,
          );
          // (Broken off along the cracks round its own stone.)
          // (And a little higher, where that would dip into the eye.)
          Stone? ledge;
          for (final high in const [1.08, 1.13, 1.18]) {
            ledge = cutStone(_middle(lump), r * 6, [
              for (final (_, c) in lump.faces) c,
              Cut(-over, -over.dot(at) - r * high),
              for (final c in chunks[i].stone.cuts)
                if (c.inner) Cut(c.n, c.d - 0.3 * crack),
            ]);
            if (ledge == null || !StoneParts.inEye(ledge, at, n, r)) {
              break;
            }
          }
          if (ledge == null) continue;
          if (_clear(ledge, chunks[i]) &&
              eyes.every(
                (o) =>
                    !StoneParts.inEye(ledge!, o.$2, o.$3, o.$4) &&
                    StoneParts.lane(
                      o.$2,
                      o.$3,
                      o.$4,
                    ).every((p) => ledge!.out(p) > 0),
              )) {
            chunks[i].grown.add(ledge);
            done = true;
            break;
          }
        }
      }
    }
  }

  /// The place in the flat [f] (square to [n]) nearest [p] that is [r] from
  /// all its edges, or null.
  static Vector3? _inside(List<Vector3> f, Vector3 n, Vector3 p, double r) {
    final mid = f.reduce((a, b) => a + b) / f.length.toDouble();
    final edges = <Cut>[];
    for (var k = 0; k < f.length; k++) {
      final a = f[k], d = f[(k + 1) % f.length] - a;
      if (d.length2 < 1e-12) continue;
      final out = d.cross(n)..normalize();
      if (out.dot(mid - a) > 0) out.negate();
      edges.add(Cut(out, out.dot(a) - r));
    }
    final at = p - n * n.dot(p - mid);
    for (var k = 0; k < 60; k++) {
      var worst = 0.0;
      for (final e in edges) {
        final d = e.n.dot(at) - e.d;
        if (d > 0) at.sub(e.n * d);
        worst = math.max(worst, d);
      }
      if (worst < 1e-5) return at;
    }
    return null;
  }

  /// Half how wide, and how deep, a cube is.
  Vector3 _extent() {
    var x = 0.0, z = 0.0;
    for (var k = 0; k < 60; k++) {
      final p = spec.point(0.5, k * math.pi / 12);
      x = math.max(x, p.x.abs());
      z = math.max(z, p.z.abs());
    }
    return Vector3(x, spec.height, z);
  }

  /// The flat faces the body has near [p].
  List<Cut> _skin(Vector3 p) {
    final s = spec, h = s.height;
    if (_cube) {
      final e = _extent();
      final round = s.shape == 'block' ? 0.0 : 1.0;
      return [
        for (final double w in const [1.0, -1.0]) ...[
          Cut(Vector3(w, 0, 0), e.x),
          Cut(Vector3(0, 0, w), e.z),
        ],
        Cut(Vector3(0, 1, 0), h),
        Cut(Vector3(0, -1, 0), 0),
        if (round > 0)
          for (final w in const [1.0, -1.0])
            for (final v in const [1.0, -1.0]) ...[
              () {
                final n = Vector3(w, 0, v)..normalize();
                return Cut(n, (e.x + e.z) / math.sqrt2 * 0.86);
              }(),
              () {
                final n = v > 0 ? Vector3(w, 1, 0) : Vector3(0, 1, w);
                n.normalize();
                return Cut(
                  n,
                  n.dot(
                        Vector3(e.x, h, e.z)..multiply(
                          Vector3(w * (v > 0 ? 1 : 0), 1, v > 0 ? 0 : w),
                        ),
                      ) -
                      0.16 * e.x,
                );
              }(),
            ],
      ];
    }
    final t = (p.y / h).clamp(0.02, 0.97);
    final c = s.centre(t);
    final a = math.atan2(p.x - c.x, p.z - c.z);
    return [
      for (final (dt, da) in const [
        (0.0, 0.0), (0.0, 0.42), (0.0, -0.42), (0.16, 0.0), (-0.16, 0.0), //
        (0.3, 0.3), (-0.3, -0.3),
      ])
        () {
          final q = (t + dt).clamp(0.05, 0.985);
          final n = s.normal(q, a + da), on = s.point(q, a + da);
          return Cut(n, n.dot(on));
        }(),
      // (And none runs out past the whole of it, to a spike.)
      ..._bounds,
      Cut(Vector3(0, -1, 0), 0),
    ];
  }

  /// What holds all of its shape in, its top broken off flat.
  late final List<Cut> _bounds = hullOf(
    [
      for (var i = 0; i <= 12; i++)
        for (var k = 0; k < 16; k++) spec.point(0.97 * i / 12, k * math.pi / 8),
    ],
    [
      Vector3(0.1, 1, 0.14).normalized(),
      for (final (y, n) in const [(0.9, 5), (0.35, 7)])
        for (var k = 0; k < n; k++)
          Vector3(
            math.sin(k * 2 * math.pi / n + y),
            y,
            math.cos(k * 2 * math.pi / n + y),
          ).normalized(),
    ],
  );

  static Vector3 _middle(Stone q) {
    final c = q.corners.toList();
    return c.reduce((a, b) => a + b) / c.length.toDouble();
  }

  /// [q] with its furthest corners broken off.
  Stone _chipped(
    Stone q,
    Vector3 about,
    double size,
    double Function(num, num) rnd,
  ) {
    var out = q;
    for (var k = plain ~/ 2; k < 4; k++) {
      final m = _middle(out);
      final tips = <Vector3>[];
      for (final c in out.corners) {
        if (!tips.any((t) => (t - c).length < 1e-6 * size)) tips.add(c);
      }
      // (A sharp one: the one furthest out, give or take.)
      final reach = tips.fold<double>(0, (d, c) => math.max(d, (c - m).length));
      final wild = {for (final c in tips) c: (c - m).length * rnd(0.72, 1)};
      tips.sort((a, b) => wild[b]!.compareTo(wild[a]!));
      final tip = tips.first;
      final n =
          ((tip - m).normalized() +
                  Vector3(rnd(-0.3, 0.3), rnd(-0.3, 0.3), rnd(-0.3, 0.3)))
              .normalized();
      final cut = Cut(n, n.dot(tip) - reach * rnd(0.09, 0.26));
      final made = cutStone(about, size, [
        for (final (_, c) in out.faces) c,
        cut,
      ]);
      if (made != null) out = made;
    }
    return out;
  }

  // ----------------------------------------------------------------- moving
  /// [mv]'s pose, [t] seconds in: the slimes' own, but for what stone does
  /// its own way.
  SlimePose _pose(SlimeRig rig, SlimeMove mv, double t, double length) {
    final p = mv.pose(rig, t, length), k = t / length, w = 2 * math.pi * k;
    if (mv.id == 'threat') {
      // (Reared up and back, its stones apart and its mouth wide, grinding.)
      return SlimePose(
        squash: -0.3 - 0.07 * math.sin(w),
        swell: 0.06 + 0.04 * math.sin(w),
        pitch: -0.2 + 0.05 * math.sin(w),
        twist: 0.05 * math.sin(w),
        tilt: p.tilt * 0.5,
        jaw: 0.95 + 0.2 * math.sin(w),
        wobble: 0.02,
        wobblePhase: w * 3,
        // (Spread out, clear of its own stones as those open out.)
        tendrilLift:
            0.3 -
            0.65 * (spec.height / (0.9 * spec.radius) - 0.5).clamp(0.0, 1.0) +
            0.1 * math.sin(w) +
            _raised,
        tendrilSway: p.tendrilSway,
        tendrilWave: p.tendrilWave,
        tendrilPhase: p.tendrilPhase,
        tendrilReach: p.tendrilReach,
      );
    }
    if (mv.id == 'attack') {
      // (Heaved up over what is in front of it, mouth open, and down on it
      // with all its weight; it shudders apart and draws together.)
      final down = _ramp(k, 0.1, 0.16) * (1 - _ramp(k, 0.14, 0.24));
      final up = _ramp(k, 0.12, 0.33) * (1 - _ramp(k, 0.36, 0.45));
      final hit = _ramp(k, 0.38, 0.45) * (1 - _ramp(k, 0.62, 0.95));
      return SlimePose(
        offset: Vector3(0, 0, (0.45 * hit - 0.15 * up) * spec.radius),
        squash: 0.12 * down - 0.42 * up + 0.5 * hit,
        pitch: -0.55 * up + 0.5 * hit,
        nod: -0.15 * up + 0.3 * hit,
        jaw: 1.15 * up + 0.1,
        tendrilLift: p.tendrilLift,
        tendrilReach: p.tendrilReach,
      );
    }
    return p;
  }

  /// Where a move's pose [p] wants chunk [i]: its middle, and its turn (the
  /// body's own space; [t] seconds in).
  (Vector3, Quaternion) _wish(int i, SlimePose p, double w) {
    final s = spec, h = s.height, rr = s.radius;
    final c = chunks[i].at, heart = chunks[i].heart;
    if (chunks[i].limb != null) {
      final (x, q) = _wish(_before(i), p, w);
      return _limbAt(i, p, x, q);
    }
    final v = (c.y / h).clamp(0.0, 1.0);
    final x = c.x / rr, z = c.z / rr;
    final rn = math.min(1.3, math.sqrt(x * x + z * z));
    double own(int k) => slimeHash(i, k, 91) * 2 - 1;
    final sq = p.squash.clamp(-0.45, 0.7);
    final up = math.max(0.0, -sq), down = math.max(0.0, sq);
    // (A flat one's slabs have less to lift.)
    final flat = (h / (0.9 * rr)).clamp(0.3, 1.0);
    final open = (up + 0.9 * p.swell + 0.4 * p.neck) * flat;

    if (chunks[i].loose) {
      // (It stays on the ground, pushed out as the foot spreads.)
      final k = 1 + 0.12 * open + 0.45 * down;
      return (Vector3(c.x * k, c.y, c.z * k), Quaternion.identity());
    }

    // (Opened out: every row off the one under it, and out to the sides, the
    // higher the more. Pressed down: they slide out over each other.)
    final wide =
        1 + open * (0.12 + 0.5 * v) + down * (0.4 + 0.5 * v) - 0.3 * p.neck * v;
    final tall = 1 + 1.0 * up + 0.7 * p.swell - 0.3 * down;
    // (What is over its mouth rises off that, not off the ground: its top
    // stays borne by the stones at its back.)
    final mo = mouth;
    final from = mo == null || tall < 1 ? 0.0 : math.min(mo.y, c.y);
    final to = Vector3(
      c.x * wide,
      from + (c.y - from) * (heart ? math.min(1, tall) : tall),
      c.z * wide,
    );
    final room = s.heapRoom;
    to.y += room * (p.heap * 0.5 * v + p.lump * 0.5 * math.max(0, z));
    // Leaning, its foot where it is.
    final lean = v * (0.55 + 0.45 * v);
    to
      ..x += h * lean * 0.8 * (p.roll + 0.6 * p.tilt)
      ..z += h * lean * 0.8 * (p.pitch + 0.6 * p.nod);
    to.z += rr * p.reach * math.max(0.0, z) * (1 - (v - 0.45).abs());
    to
      ..y += p.neck * 0.5 * h * v * v
      ..x += p.wave * 0.5 * h * v * v;
    // (Shifting on each other all the time, each at its own pace.)
    final jig = p.jiggle;
    to
      ..x +=
          rr * x * (-jig) * 0.5 + 0.004 * h * own(1) * math.sin(w + own(2) * 3)
      ..z += rr * z * jig * 0.5 + 0.004 * h * own(3) * math.sin(w + own(4) * 3)
      ..y += 0.006 * h * v * (1 + math.sin(w + own(5) * 3));
    final gape = mo == null || heart || !_over(c)
        ? 0.0
        : -(spec.maw ? 0.55 : 0.46) * p.jaw.clamp(0.0, 1.2) * flat;
    final lid = Quaternion.axisAngle(Vector3(1, 0, 0), gape);
    if (gape != 0) {
      final pin = Vector3(0, mo!.y * math.min(1, tall), -0.95 * mo.front);
      to.setFrom(pin + _by(lid, to - pin));
      // (Its weight, on the stones under it.)
      to.y -= 0.09 * h * p.jaw.clamp(0.0, 1.0);
    }
    if (heart) return (to, Quaternion.axisAngle(Vector3(0, 1, 0), p.twist * v));

    final turn = Quaternion.axisAngle(Vector3(0, 1, 0), p.twist * v * 1.1);
    // (Its mouth open, they hold together more: its top goes up as one.)
    final free = mo == null ? 1.0 : 1 - 0.85 * p.jaw.clamp(0.0, 1.0);
    final tipOut = (open * 0.75 * free + down * 0.25) * (0.15 + v) * rn;
    final over = Vector3(z, 0, -x);
    var q = Quaternion.identity();
    if (over.length > 0.05) {
      q = Quaternion.axisAngle(over.normalized(), tipOut) * q;
    }
    final rough = Vector3(own(6), own(7), own(8));
    if (rough.length > 0.01) {
      q =
          Quaternion.axisAngle(
            rough.normalized(),
            (open * 0.5 * (0.3 + 0.7 * free) + down * 0.3) * own(9) +
                0.012 * math.sin(w + own(10) * 3),
          ) *
          q;
    }
    q =
        Quaternion.axisAngle(Vector3(1, 0, 0), v * 0.5 * (p.pitch + p.nod)) *
        Quaternion.axisAngle(Vector3(0, 0, 1), -v * 0.5 * (p.roll + p.tilt)) *
        q;
    final at = _by(turn, to);
    return (at, turn * lid * q);
  }

  /// Which chunks stand on the ground.
  late final _grounded = [
    for (final c in chunks)
      c.stone.corners.any(
        (p) => p.y < 0.03 * math.min(spec.height, spec.radius * 2),
      ),
  ];

  /// What each chunk rests on: (it, the one that bears it, how far off it
  /// may come), from the ground up: on one, and up against one more, so it
  /// lies there and is not stood on a corner. What is over its mouth is
  /// borne by the stones at its back.
  late final List<(int, int, double)> _rests = () {
    final n = chunks.length, h = math.min(spec.height, spec.radius * 2);
    double off(Stone a, Stone b) => b.faces.fold(
      double.negativeInfinity,
      (d, f) => math.max(
        d,
        a.corners.fold(
          double.infinity,
          (m, p) => math.min(m, f.$2.n.dot(p) - f.$2.d),
        ),
      ),
    );
    final mo = mouth;
    final apart = [
      for (final a in chunks)
        [
          for (final b in chunks)
            identical(a, b)
                ? 0.0
                : math.max(off(a.stone, b.stone), off(b.stone, a.stone)),
        ],
    ];
    final cost = List.filled(n, double.infinity), on = List.filled(n, -1);
    final done = <int>{}, out = <(int, int, double)>[];
    for (var i = 0; i < n; i++) {
      // (A tendril's stones bear nothing.)
      if (chunks[i].limb != null) {
        done.add(i);
      } else if (_grounded[i]) {
        cost[i] = 0;
      }
    }
    while (done.length < n) {
      var i = -1;
      for (var k = 0; k < n; k++) {
        if (!done.contains(k) && (i < 0 || cost[k] < cost[i])) i = k;
      }
      done.add(i);
      if (on[i] >= 0) {
        out.add((i, on[i], crack));
        // (Of those borne already, on its side of the mouth.)
        int? other;
        for (final k in done) {
          if (k == i || k == on[i] || apart[i][k] > 3 * crack) continue;
          if (chunks[k].limb != null) continue;
          if (mo != null && _over(chunks[i].at) != _over(chunks[k].at)) {
            continue;
          }
          if (other == null || cost[k] < cost[other]) other = k;
        }
        if (other != null) out.add((i, other, 0.03 * h));
      }
      for (var k = 0; k < n; k++) {
        if (done.contains(k)) continue;
        final d = chunks[k].at - chunks[i].at;
        var more = d.length + 3 * math.max(0.0, -d.y) + 6 * apart[i][k];
        if (apart[i][k] > 3 * crack) more += 50 * h;
        // (Not across the open mouth.)
        if (mo != null &&
            _over(chunks[i].at) != _over(chunks[k].at) &&
            chunks[k].at.z > -0.3 * mo.front) {
          more += 10 * h;
        }
        if (cost[i] + more < cost[k]) {
          cost[k] = cost[i] + more;
          on[k] = i;
        }
      }
    }
    // (Each of those goes on the one before it, the first on its own stone.)
    for (final (i, c) in chunks.indexed) {
      if (c.limb != null) out.add((i, _before(i), 0.3 * crack));
    }
    return out;
  }();

  /// How much higher than usual its tendrils are held, opened out.
  double _raised = 0;

  /// Whether its tendrils are held off each other as they move ([_knots]), and
  /// how far each leans for that, by which it is ([_leanOff]).
  late final bool _tangled = _knots();
  final _aside = <int, Quaternion>{};

  /// How many rounds what bears a stone goes on drawing it back, as they are
  /// kept off each other between a move's keys: the last are for that alone.
  int _drawn = 5;

  /// Every chunk's place and turn (in the world) at each of a move's [keys]
  /// keys. (Where a stone opens out into a tendril and has it off the one it
  /// turns on, that is held higher or lower.)
  List<List<(Vector3, Quaternion)>> walk(
    SlimeRig rig,
    SlimeMove mv,
    int keys,
  ) => _walks[mv.id] ??= _best(rig, mv, keys);
  final _walks = <String, List<List<(Vector3, Quaternion)>>>{};

  /// How many keys [mv] has, but for its first.
  int _keys(SlimeMove mv) => (mv.duration(spec) * monsterClipFps).ceil();

  /// Those that start from the battle idle and go back to it.
  static const _fromReady = {
    'bodySlam', 'lash', 'splash', 'swellUp', 'callBlobs', //
  };

  List<List<(Vector3, Quaternion)>> _best(
    SlimeRig rig,
    SlimeMove mv,
    int keys,
  ) {
    _raised = 0;
    final sims = <(int, double, bool), _Fall>{};
    if (mv.id != 'threat') {
      // (Where two are left well into each other: what keeps them off shared
      // out between the keys by how near each is, then in finer steps. And
      // last, its tendrils leant off each other.)
      List<List<(Vector3, Quaternion)>>? best;
      var least = double.infinity;
      for (final (steps, shared, lean) in [
        const (4, false, false),
        const (4, true, false),
        const (6, true, false),
        const (9, true, false),
        const (12, true, false),
        if (!_tangled && _tendrils.length > 1) const (4, true, true),
      ]) {
        final (out, wrong) = _walk(
          rig,
          mv,
          keys,
          sims,
          least,
          steps: steps,
          shared: shared,
          lean: lean,
        );
        if (wrong < least) (best, least) = (out, wrong);
        if (wrong == 0) break;
      }
      return best!;
    }
    final limbs = chunks.any((c) => c.limb != null);
    List<List<(Vector3, Quaternion)>>? best;
    var least = double.infinity;
    for (final (up, drawn) in [
      const (0.0, 5),
      if (limbs)
        for (final up in const [0.5, -0.5, 0.25, -0.25, 0.8]) (up, 5),
      const (0.0, 0),
      const (0.0, 14),
    ]) {
      _raised = up;
      _drawn = drawn;
      final (out, wrong) = _walk(rig, mv, keys, sims, least);
      if (wrong < least) (best, least) = (out, wrong);
      if (wrong == 0) break;
    }
    _raised = 0;
    _drawn = 5;
    return best!;
  }

  /// How often in [out] a stone hangs on nothing, or is well into another.
  double _wrong(
    List<List<(Vector3, Quaternion)>> out,
    List<_Body> bodies,
    List<_Touch> touches,
    double least,
  ) {
    final h = math.min(spec.height, 2 * spec.radius);
    var n = 0.0;
    for (var f = 0; f < 2 * out.length - 1; f++) {
      for (final (i, b) in bodies.indexed) {
        final (x0, q0) = out[f ~/ 2][i];
        final (x1, q1) = out[(f + 1) ~/ 2][i];
        b
          ..start(
            (x0 + x1) * 0.5,
            f.isEven ? q0 : _part(q1 * q0.conjugated(), 0.5) * q0,
          )
          ..moves += 1;
      }
      final near = _close(touches);
      final held = <_Body>{
        for (final b in bodies)
          if (b.sunk(-0.02 * h)) b,
      };
      var more = true;
      while (more && held.length < bodies.length) {
        more = false;
        for (final t in near) {
          final on = held.contains(t.a);
          if (on == held.contains(t.b)) continue;
          if (t.own != t.a.parts.first || t.other != t.b.parts.first) continue;
          if (t.closest(0.026 * h).$1 > 0.026 * h) continue;
          held.add(on ? t.b : t.a);
          more = true;
        }
      }
      n += bodies.length - held.length;
      for (final b in bodies) {
        if (b.sunk(0.005 * h)) n++;
      }
      for (final t in near) {
        if (t.part() > 0.02 * h) n++;
      }
      if (n >= least) return n;
    }
    return n;
  }

  /// One walk through it, and how much is wrong with it (no further than that
  /// it is no better than [least]). Its stones fall the same way each time they
  /// do so in the same steps: [sims] keeps that.
  (List<List<(Vector3, Quaternion)>>, double) _walk(
    SlimeRig rig,
    SlimeMove mv,
    int keys,
    Map<(int, double, bool), _Fall> sims,
    double least, {
    int steps = 4,
    bool shared = false,
    bool lean = false,
  }) {
    final s = spec, length = mv.duration(s);
    final ko = mv.id == 'ko';
    // (Where each stone stands, ready: one that starts from there starts on
    // just that, and ends on it.)
    List<(Vector3, Quaternion)>? ready;
    if (_fromReady.contains(mv.id)) {
      final idle = slimeMove('battleIdle')!;
      ready = walk(rig, idle, _keys(idle) + 1).first;
    }
    final dt = length / ((keys - 1) * steps);
    final fell = sims[(steps, _raised, lean)];
    final bodies =
        fell?.bodies ??
        [
          for (final c in chunks)
            _Body(
              c,
              0.06 * math.min(s.height, 2 * s.radius),
              eyes.fold(double.infinity, (m, e) => math.min(m, 0.4 * e.$4)),
            ),
        ];
    final touches =
        fell?.touches ??
        [
          for (final a in bodies)
            for (final b in bodies)
              if (!identical(a, b))
                for (final p in a.parts)
                  for (final q in b.parts) _Touch(a, p, b, q),
        ];
    final rests = [
      // (Only where it opens out and stays open: all else keeps together.)
      if (mv.id == 'threat')
        for (final (i, on, slack) in _rests)
          (
            bodies[i],
            slack,
            _Touch(
              bodies[i],
              bodies[i].parts.first,
              bodies[on],
              bodies[on].parts.first,
            ),
            _Touch(
              bodies[on],
              bodies[on].parts.first,
              bodies[i],
              bodies[i].parts.first,
            ),
          ),
    ];
    for (final (i, on, _)
        in rests.isEmpty ? const <(int, int, double)>[] : _rests) {
      bodies[i].slow |=
          chunks[i].limb != null ||
          mouth != null && _over(chunks[i].at) != _over(chunks[on].at);
    }
    for (final (i, c) in chunks.indexed) {
      if (c.limb == null) continue;
      final at = c.path[c.limb!.$2];
      bodies[i].pins = (at - c.at, at - chunks[_before(i)].at);
    }
    SlimePose pose(double t) => _pose(rig, mv, t, length);
    // (A leap takes all of it up at once, and down.)
    double high(double t) =>
        mv.lift?.call(s, (mv.loop ? t % length : t) / length) ?? 0;
    Vector3 leap(double t) {
      if (mv.lift == null) return Vector3.zero();
      final to = pose(mv.loop ? t % length : t).offset;
      return Vector3(to.x, high(t), to.z);
    }

    var was = leap(0);
    // (They come after what they are told by this long: told that much sooner,
    // a blow lands on its cue. It is no matter in a loop that stays down.)
    final ahead = mv.loop && mv.lift == null ? 0.0 : _Body.late;
    // (What it weighs: the top comes after the foot.)
    (Vector3, Quaternion) raw(int i, double t) {
      final of = chunks[i].limb?.$3 ?? i;
      final lag = 0.05 * (chunks[of].at.y / s.height) - ahead;
      var at = t - lag;
      if (mv.loop) {
        at = at % length;
      } else {
        at = at.clamp(0.0, length);
      }
      final p = pose(at);
      // (A leap takes them all along as it goes.)
      final gone = mv.lift == null ? p.offset : (leap(t)..y = p.offset.y);
      final turns = math.max(1, (length / 1.6).round());
      final (to, q) = _wish(i, p, 2 * math.pi * turns * at / length);
      final yaw = Quaternion.axisAngle(Vector3(0, 1, 0), p.yaw);
      if (chunks[i].loose) {
        return (_by(yaw, to) + Vector3(gone.x, 0, gone.z), yaw * q);
      }
      // (Opened out, those it stands on stay down and bear the rest.)
      if (mv.id == 'threat' && _grounded[i] && chunks[i].limb == null) {
        final c = chunks[i];
        to.y -= math.max(
          0,
          c.stone.corners.fold<double>(
            double.infinity,
            (m, p) => math.min(m, to.y + _by(q, p - c.at).y),
          ),
        );
      }
      return (_by(yaw, to) + gone, yaw * q);
    }

    // (However tall it draws itself up, it stands on the ground.)
    var then = -1.0, over = 0.0;
    double clear(double t) {
      if (t == then) return over;
      var low = double.infinity;
      for (final (i, c) in chunks.indexed) {
        if (!_grounded[i] || c.limb != null || c.loose) continue;
        final (x, q) = raw(i, t);
        for (final p in c.stone.corners) {
          low = math.min(low, x.y + _by(q, p - c.at).y);
        }
      }
      then = t;
      over = low.isFinite ? math.max(0.0, low) : 0.0;
      return over;
    }

    (Vector3, Quaternion) wish(int i, double t) {
      final (x, q) = raw(i, t);
      if (!chunks[i].loose) x.y += high(t) - clear(t);
      return (x, q);
    }

    _aside.clear();
    final tangled = lean || _tangled;
    void put(double t) {
      if (tangled) {
        _leanOff(
          _pose(rig, mv, mv.loop ? t % length : t, length),
          (i) => wish(i, t),
        );
      }
      for (final (i, b) in bodies.indexed) {
        final (x, q) = wish(i, t);
        b.start(x, q);
      }
    }

    void step(double t) {
      // (Knocked out, nothing holds them up any more.)
      final hold = ko ? 1 - _ramp(t, 0.1 * length, 0.2 * length) : 1.0;
      final now = leap(t), by = now - was;
      was = now;
      if (by.length2 > 0) {
        for (final (i, b) in bodies.indexed) {
          b.carry(chunks[i].loose ? Vector3(by.x, 0, by.z) : by);
        }
      }
      SlimePose told() =>
          pose(mv.loop ? (t + ahead) % length : math.min(length, t + ahead));
      if (tangled) {
        _leanOff(told(), (i) => (bodies[i].x.clone(), bodies[i].q.clone()));
      }
      for (final (i, b) in bodies.indexed) {
        // (A tendril's go with the stone it grows from, wherever that is.)
        final limb = chunks[i].limb;
        final (x, q) = limb == null
            ? wish(i, t)
            : _limbAt(
                i,
                told(),
                bodies[_before(i)].x.clone(),
                bodies[_before(i)].q.clone(),
              );
        b.pull(x, q, hold, dt, ko && t > 0.1 * length);
      }
      _settle(bodies, touches, dt, rests: hold > 0.98 ? rests : const []);
    }

    List<(Vector3, Quaternion)> now() => [
      for (final b in bodies) (b.x.clone(), b.q.clone()),
    ];
    final out = <List<(Vector3, Quaternion)>>[];
    if (fell == null) {
      put(0);
      // (Let go of from where it stands; a loop goes round once first.)
      if (mv.loop) {
        for (var k = 0; k < (keys - 1) * steps; k++) {
          step((k + 1) * dt);
        }
      } else if (ready != null) {
        for (final (i, b) in bodies.indexed) {
          b.start(ready[i].$1, ready[i].$2);
        }
      } else {
        for (var k = 0; k < 40; k++) {
          step(0);
        }
      }
      out.add(now());
      for (var k = 1; k < keys; k++) {
        for (var j = 1; j <= steps; j++) {
          step(((k - 1) * steps + j) * dt);
        }
        out.add(now());
      }
      sims[(steps, _raised, lean)] = _Fall(
        bodies,
        touches,
        [
          for (final at in out) [...at],
        ],
        [for (final b in bodies) b._x.clone()],
      );
    } else {
      out.addAll([
        for (final at in fell.out) [...at],
      ]);
      for (final (i, b) in bodies.indexed) {
        b._x = fell.was[i].clone();
      }
    }
    if (mv.loop || ready != null) {
      // (What is left of a difference between its ends, shared out: over a
      // loop's whole round, over the last of a move as it comes to rest.)
      final ends = ready ?? [...out.first];
      final from = ready == null ? 0 : (keys - 1) * 3 ~/ 5;
      final had = [
        for (final at in out) [...at],
      ];
      for (var i = 0; i < chunks.length; i++) {
        // (A tendril's stones as they stand to the one each goes on.)
        final up = chunks[i].limb == null ? null : _before(i);
        (Vector3, Quaternion) own(List<(Vector3, Quaternion)> at) {
          final (x, q) = at[i];
          if (up == null) return (x, q);
          final (ux, uq) = at[up];
          return (_by(uq.conjugated(), x - ux), uq.conjugated() * q);
        }

        final (x0, a) = own(ends);
        final (x1, b) = own(had.last);
        final d = x0 - x1, turn = a * b.conjugated();
        for (var k = from + 1; k < keys; k++) {
          final even = (k - from) / (keys - 1 - from);
          final share = ready == null ? even : _ramp(even, 0, 1);
          final (x, q) = own(had[k]);
          final at = x + d * share;
          final to = k == keys - 1 ? a.clone() : _part(turn, share) * q;
          if (up == null) {
            out[k][i] = (at, to);
          } else {
            final (ux, uq) = out[k][up];
            out[k][i] = (ux + _by(uq, at), uq * to);
          }
        }
      }
      if (ready != null) out.last = [...ready];
    }
    _between(
      out,
      bodies,
      touches,
      rests: rests,
      loop: mv.loop,
      shared: shared,
      held: ready != null,
    );
    // (Kept off each other they may have come up a little: all set down.)
    for (var k = 0; k < keys && !ko; k++) {
      final t = mv.loop && k == keys - 1 ? 0.0 : k / (keys - 1) * length;
      var low = double.infinity;
      for (final (i, b) in bodies.indexed) {
        if (chunks[i].loose) continue;
        b.start(out[k][i].$1, out[k][i].$2);
        low = math.min(low, b.lowest);
      }
      final by = low - high(t) - 0.004 * s.u;
      if (by <= 0) continue;
      for (final (i, (x, q)) in [...out[k]].indexed) {
        if (!chunks[i].loose) out[k][i] = (x - Vector3(0, by, 0), q);
      }
    }
    return (
      out,
      mv.id == 'threat'
          ? _wrong(out, bodies, touches, least)
          : _pressed(out, bodies, touches, least),
    );
  }

  /// How deep the deepest in [out] is in another or in the ground, at the
  /// keys and between them (none that is hardly in it at all).
  double _pressed(
    List<List<(Vector3, Quaternion)>> out,
    List<_Body> bodies,
    List<_Touch> touches,
    double least,
  ) {
    final h = math.min(spec.height, 2 * spec.radius);
    var most = 0.0;
    for (var k = 0; k + 1 < out.length; k++) {
      for (final part in [
        ..._shares,
        if (k + 2 == out.length) 1.0,
        // (One that turns fast may be in another for less than that.)
        0.06, 0.12, 0.38, 0.62, 0.88, 0.94, //
      ]) {
        final between = part != 1 && !_shares.contains(part);
        for (final (i, b) in bodies.indexed) {
          final (x0, q0) = out[k][i];
          final (x1, q1) = out[k + 1][i];
          b
            ..start(
              x0 + (x1 - x0) * part,
              part == 0 ? q0 : _part(q1 * q0.conjugated(), part) * q0,
            )
            ..moves += 1;
        }
        for (final b in bodies) {
          if (!between && b.sunk(0.005 * h)) most = math.max(most, 0.02);
        }
        if (most >= math.max(least, 0.018)) return most;
        final near = _close(touches);
        for (final t in near) {
          // (Looked at only: each is put back as it was.)
          final (ax, aq) = (t.a.x.clone(), t.a.q.clone());
          final (bx, bq) = (t.b.x.clone(), t.b.q.clone());
          final eye = t.own.eye ?? t.other.eye;
          // (As deep as it is before any of it is pushed out.)
          if (eye == null) {
            final d = t.part(look: true) / h;
            if (d > 0.022) most = math.max(most, d);
          }
          if (between) continue;
          final d = t.part();
          if (d == 0) continue;
          t.a
            ..start(ax, aq)
            ..moves += 1;
          t.b
            ..start(bx, bq)
            ..moves += 1;
          most = math.max(
            most,
            eye == null
                ? d / h
                : d > eye
                ? 0.02 + d / h
                : 0,
          );
        }
      }
    }
    return most < 0.018 ? 0 : most;
  }

  /// A game goes straight from one key to the next: what would pass through
  /// another on that way (two that turn about each other as they fall) is
  /// kept off it at the keys to both sides of it.
  void _between(
    List<List<(Vector3, Quaternion)>> out,
    List<_Body> bodies,
    List<_Touch> touches, {
    required List<(_Body, double, _Touch, _Touch)> rests,
    required bool loop,
    required bool shared,
    required bool held,
  }) {
    final enough = 0.004 * math.min(spec.height, 2 * spec.radius);
    final last = out.length - 1;
    // (A tendril's thin end goes in and out again between two looks.)
    final plainer = chunks.every((c) => c.limb == null);
    // (Which stretches still want a look: what is moved moves its neighbours'.)
    var look = {for (var k = 0; k < last; k++) k};
    for (var round = 0; round < 14 && look.isNotEmpty; round++) {
      final next = <int>{};
      for (final k in look) {
        for (final part in [
          ...round == 0 && plainer ? _shares : _closer,
          // (And as it ends.)
          if (!loop && !held && k == last - 1 && round > 0) 1.0,
        ]) {
          // (The keys themselves too, once they have been moved.)
          if (part == 0 && round == 0 && rests.isEmpty) continue;
          for (final (i, b) in bodies.indexed) {
            final (x0, q0) = out[k][i];
            final (x1, q1) = out[k + 1][i];
            final turn = q1 * q0.conjugated();
            b
              ..start(
                x0 + (x1 - x0) * part,
                part == 0 ? q0 : _part(turn, part) * q0,
              )
              ..moves += 1;
          }
          final from = [for (final b in bodies) (b.x.clone(), b.q.clone())];
          var near = _close(touches);
          var any = false;
          var deep = 0.0;
          for (var n = 0; n < 16 || n < 64 && deep > 3 * enough; n++) {
            // (Kept off one thing it is not to come off what bears it.)
            deep = part == 0 && round < _drawn ? _draw(rests, n, enough) : 0.0;
            if (n % 8 == 7) near = _close(touches);
            final stuck = n > 20 && n % 12 == 0;
            for (final t in near) {
              final d = t.part();
              deep = math.max(deep, d);
              // (An eye is small: what is in it at all is too much.)
              final eye = t.own.eye ?? t.other.eye;
              if (eye != null && d > eye) deep = math.max(deep, 1.5 * enough);
              if (stuck && d > 2 * enough) t.ease();
            }
            var low = false;
            for (final b in bodies) {
              low |= b.sunk(0.003 * spec.height);
            }
            if (deep < enough && !low) break;
            any = true;
            for (final b in bodies) {
              b.ground(0.002 * spec.u);
            }
          }
          if (!any) continue;
          for (final (i, b) in bodies.indexed) {
            final (x, q) = from[i];
            final by = b.x - x, turn = b.q * q.conjugated();
            if (by.length2 < 1e-14 && _way(turn).length2 < 1e-12) continue;
            for (final at in {if (part < 1) k, if (part > 0) k + 1}) {
              // (Its ends are where another move leaves off.)
              if (held && (at == 0 || at == last)) continue;
              final (ax, aq) = out[at][i];
              // (By how near it is to where they met.)
              final own = at == k ? 1 - part : part;
              final k2 = own / (part * part + (1 - part) * (1 - part));
              out[at][i] = shared
                  ? (ax + by * k2, (_part(turn, k2) * aq)..normalize())
                  : (ax + by, (turn * aq)..normalize());
              if (loop && (at == 0 || at == last)) {
                out[last - at][i] = out[at][i];
                next.addAll([0, last - 1]);
              }
            }
          }
          next.addAll([
            for (final j in [k - 1, k, k + 1])
              if (j >= 0 && j < last) j,
          ]);
        }
      }
      look = next;
    }
  }

  static const _shares = [0.5, 0.25, 0.75, 0.0];
  static const _closer = [0.5, 0.25, 0.75, 0.12, 0.38, 0.62, 0.88, 0.0];

  static Quaternion _part(Quaternion q, double share) {
    final w = _way(q);
    final a = w.length;
    return a < 1e-9
        ? Quaternion.identity()
        : Quaternion.axisAngle(w / a, a * share);
  }

  /// Each on what it [rests] on, if it has come off it, a [k]th time: how far
  /// off the furthest was.
  double _draw(
    List<(_Body, double, _Touch, _Touch)> rests,
    int k,
    double enough,
  ) {
    var deep = 0.0;
    // (Drawn in first, a little at a time, then only kept apart: what is
    // in the way is not shoved off.)
    // (A tendril's, and what bears all that is over its mouth, take longer.)
    for (final (b, slack, above, under) in rests) {
      if (k >= 14) continue;
      final (gap, way) = above.apart();
      final (back, other) = under.apart();
      var far = math.max(gap, back);
      var to = gap > back ? way : -other;
      if (far <= slack * 1.5) {
        // (Corner to corner they may be further off than any face of them.)
        final most = slack * 1.5;
        final (d1, n1) = above.closest(most);
        final (d2, n2) = d1 > most ? under.closest(most) : (d1, n1);
        if (math.min(d1, d2) > most) {
          far = math.min(d1, d2);
          to = d1 < d2 ? n1 : -n2;
        }
      }
      // (A tendril's goes back to where it turns on the one before it.)
      if (b.pins case (final own, final on)) {
        final o = above.b;
        final off = o.x + _by(o.q, on) - b.x - _by(b.q, own);
        if (off.length > 0.5 * crack) to = -off.normalized();
      }
      if (far <= slack * (k < 6 || b.slow ? 1.1 : 1.4)) continue;
      // (Carried over, not thrown: it gains no speed by it.)
      final over = to * math.max((slack - far) * 0.5, -0.006 * spec.height);
      b.x += over;
      b._x += over;
      b.moves++;
      deep = math.max(deep, math.min(far - slack, enough * 1.5));
    }
    return deep;
  }

  /// One step's shoving: none through another, none into the ground, and
  /// each on what it [rests] on (the two ways to look at where they meet).
  void _settle(
    List<_Body> all,
    List<_Touch> touches,
    double dt, {
    List<(_Body, double, _Touch, _Touch)> rests = const [],
  }) {
    var near = _close(touches);
    // (Until they only touch.)
    final enough = 0.0025 * math.min(spec.height, 2 * spec.radius);
    // (A few times as often for the odd knot that will not part.)
    var deep = 0.0;
    for (var k = 0; k < 24 || k < 72 && deep > 3 * enough; k++) {
      deep = _draw(rests, k, enough);
      if (k % 8 == 7) near = _close(touches);
      for (final t in near) {
        deep = math.max(deep, t.part());
      }
      for (final b in all) {
        b.ground(0.002 * spec.u);
      }
      if (deep < enough) break;
    }
    for (final b in all) {
      b.moved(dt);
    }
  }

  // --------------------------------------------------------------- building
  /// Its pieces, each on its joint.
  List<MonsterPiece> pieces(SlimeRig rig) {
    final u = spec.u, h = spec.height;
    final near = 0.03 * math.min(h, spec.radius * 2);
    return [
      for (final c in chunks)
        () {
          final m = Mesher(c.at, texels: _texels);
          for (final q in [c.stone, ...c.grown]) {
            _rub.lay(
              m,
              q,
              unit: math.min(h, spec.radius * 2) * 0.9,
              // (Dark down the cracks.)
              touching: (p) {
                var far = double.infinity;
                for (final o in chunks) {
                  if (identical(o, c)) continue;
                  far = math.min(far, o.stone.out(p));
                }
                return (c.heart ? 0.4 : 0.6) *
                    (1 - (far / near).clamp(0.0, 1.0));
              },
              sun: 0.78,
              wears: c.snowy.contains(q) ? SlimeTex.snow : null,
              worn: (p) =>
                  // (The same rock inside, a little less light on it.)
                  (c.heart ? 0.82 : 0.8 + 0.2 * p.y / h) *
                  (!identical(q, c.stone)
                      ? 1.1
                      : c.heart
                      ? 0.5 + 0.5 * _throat(p)
                      : _throat(p)),
            );
          }
          for (final (i, at, n, r, second) in eyes) {
            if (!identical(chunks[i], c)) continue;
            eyeDome(m, at, n, r, second ? SlimeTex.eye2 : SlimeTex.eye);
          }
          return MonsterPiece(c.joint, c.joint, m.build());
        }(),
    ].where((p) => p.mesh.triangleCount > 0 && u > 0).toList();
  }

  /// How much light gets into its mouth, at [p].
  double _throat(Vector3 p) {
    final mo = mouth;
    if (mo == null || p.z <= 0 || p.x.abs() > mo.wide * 1.2) return 1;
    if ((p.y - mo.y).abs() > mo.gap * 1.1) return 1;
    final deep = (mo.front * 0.97 - p.z) / (mo.front - mo.back);
    return 1 - 0.6 * (deep * 1.6).clamp(0.0, 1.0);
  }

  /// Its skeleton's joints: [rig]'s, and one a stone.
  List<MonsterJoint> joints(SlimeRig rig) => [
    for (final j in rig.joints) MonsterJoint(j, rig.parent[j], rig.bind[j]!),
    for (final c in chunks) MonsterJoint(c.joint, 'body', c.at),
  ];

  /// Which stone carries each of [rig]'s joints.
  late final _carries = <String, int>{};
  int _carrier(SlimeRig rig, String j) => _carries[j] ??= () {
    if (const {'core', 'inside'}.contains(j)) return 0;
    final p = rig.bind[j]!;
    var best = 0, far = double.infinity;
    for (final (i, c) in chunks.indexed) {
      if (RegExp(r'^tendril(\d)([abc])$').firstMatch(j) case final m?) {
        // (A tendril's goes with its own stone.)
        if (c.limb case (final n, final k, _)
            when n == int.parse(m[1]!) - 1 && k <= 'abc'.indexOf(m[2]!)) {
          best = i;
          far = double.negativeInfinity;
        }
      }
      if (c.heart || c.limb != null || c.loose) continue;
      final d = c.stone.out(p);
      if (d < far) (best, far) = (i, d);
    }
    return best;
  }();

  /// [mv] as a clip.
  MonsterClip bake(SlimeRig rig, SlimeMove mv) {
    final s = spec, duration = mv.duration(s);
    final n = _keys(mv);
    final heaps = walk(rig, mv, n + 1);
    final all = joints(rig);
    final times = Float32List(n + 1);
    final rot = {for (final j in all) j.name: Float32List((n + 1) * 4)};
    final moved = <String, Float32List>{};
    final place = Float32List((n + 1) * 3);
    final prev = <String, Quaternion>{};
    for (var i = 0; i <= n; i++) {
      final t = math.min(duration, i * duration / n);
      times[i] = t;
      final at = mv.loop && i == n ? 0.0 : t;
      final pose = _pose(rig, mv, at, duration);
      final (_, turns) = rig.local(pose);
      final root = Vector3(
        pose.offset.x,
        mv.lift?.call(s, at / duration) ?? 0,
        pose.offset.z,
      );
      final spin = Quaternion.axisAngle(Vector3(0, 1, 0), pose.yaw);
      final world = <String, (Vector3, Quaternion)>{'body': (root, spin)};
      void key(String j, Vector3 x, Quaternion q0) {
        final q = q0.normalized();
        final p = prev[j];
        if (p != null && p.x * q.x + p.y * q.y + p.z * q.z + p.w * q.w < 0) {
          q.setValues(-q.x, -q.y, -q.z, -q.w);
        }
        prev[j] = q;
        rot[j]!.setAll(i * 4, [q.x, q.y, q.z, q.w]);
        (j == 'body'
                ? place
                : moved.putIfAbsent(j, () => Float32List((n + 1) * 3)))
            .setAll(i * 3, [x.x, x.y, x.z]);
      }

      /// [j]'s keys for it to be at [x], turned [q] (world).
      void to(String j, String up, Vector3 x, Quaternion q) {
        world[j] = (x, q);
        final (ux, uq) = world[up]!;
        final back = uq.conjugated();
        key(j, _by(back, x - ux), back * q);
      }

      key('body', root, spin);
      for (final (k, c) in chunks.indexed) {
        to(c.joint, 'body', heaps[i][k].$1, heaps[i][k].$2);
      }
      for (final j in rig.joints) {
        final up = rig.parent[j];
        if (up == null) continue;
        final own = turns[j] ?? Quaternion.identity();
        final limb = RegExp(r'^tendril\d[bc]$').hasMatch(j);
        final eye = SlimeRig.eyeJoints.contains(j) && s.eyeKind != 'stalks';
        final held = chunks[_carrier(rig, j)].limb != null;
        if (limb && !held) {
          final (ux, uq) = world[up]!;
          final x = ux + _by(uq, rig.bind[j]! - rig.bind[up]!);
          to(j, up, x, uq * own);
          continue;
        }
        final c = _carrier(rig, j);
        final (x, q) = heaps[i][c];
        to(
          j,
          up,
          x + _by(q, rig.bind[j]! - chunks[c].at),
          !held && (eye || j.startsWith('tendril')) ? q * own : q.clone(),
        );
      }
    }
    final (speed, offset) = slimeRoot(s, mv.id);
    return MonsterClip(
      id: mv.id,
      label: mv.label,
      duration: duration,
      loop: mv.loop,
      group: mv.group,
      times: times,
      rotations: rot,
      rootPlace: place,
      places: moved,
      scales: const {},
      events: [
        for (final (k, what, where) in mv.events) (k * duration, what, where),
      ],
      rootSpeed: speed,
      rootOffset: offset,
    );
  }
}

/// [v] turned as [q]'s matrix turns it ([Quaternion.rotated] goes the other
/// way).
Vector3 _by(Quaternion q, Vector3 v) => q.conjugated().rotated(v);

double _ramp(double x, double a, double b) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// A turn as the way it turns about, as long as it turns (radians).
Vector3 _way(Quaternion q0) {
  final q = q0.w < 0 ? Quaternion(-q0.x, -q0.y, -q0.z, -q0.w) : q0;
  final v = Vector3(q.x, q.y, q.z), l = v.length;
  return l < 1e-9 ? v * 2.0 : v * (2 * math.atan2(l, q.w) / l);
}

/// Those of [all] that are close enough to touch.
List<_Touch> _close(List<_Touch> all) {
  final out = <_Touch>[];
  for (var i = 0; i < all.length;) {
    // (Of two bodies well apart no part is looked at.)
    final a = all[i].a, b = all[i].b;
    final x = a.x.x - b.x.x, y = a.x.y - b.x.y, z = a.x.z - b.x.z;
    final reach = a.span + b.span;
    final off = x * x + y * y + z * z > reach * reach;
    for (; i < all.length; i++) {
      final t = all[i];
      if (!identical(t.a, a) || !identical(t.b, b)) break;
      if (!off && t.near) out.add(t);
    }
  }
  return out;
}

/// How a heap fell, before it was kept apart between its keys: its stones,
/// where they were at each key, and where each was a step before the end.
class _Fall {
  _Fall(this.bodies, this.touches, this.out, this.was);
  final List<_Body> bodies;
  final List<_Touch> touches;
  final List<List<(Vector3, Quaternion)>> out;
  final List<Vector3> was;
}

/// A stone that moves: whole, with weight.
class _Body {
  /// [fine]: how close together the places it may touch at are, and [eye]:
  /// how close where it is an eye that it touches, for that not to come
  /// between two of them.
  _Body(SlimeStone c, double fine, double eye)
    : heart = c.heart,
      lies = c.loose {
    Float64List flat(List<Vector3> of) => Float64List.fromList([
      for (final p in of) ...[p.x, p.y, p.z],
    ]);
    var all = <Vector3>[];
    for (final q in [...c.solid, ...c.sight]) {
      final corners = <Vector3>[], ends = <Vector3>[], close = <Vector3>[];
      for (final (f, _) in q.faces) {
        corners.add(f.reduce((a, b) => a + b) / f.length.toDouble() - c.at);
        for (var k = 0; k < f.length; k++) {
          final a = f[k] - c.at, b = f[(k + 1) % f.length] - c.at;
          if (!ends.any((q) => (q - a).length2 < 1e-12)) ends.add(a);
          final m = ((b - a).length / eye).ceil().clamp(1, 200);
          // (Each edge is of two faces: once is enough.)
          if (a.x < b.x || a.x == b.x && a.y < b.y) {
            for (var j = 1; j < m; j++) {
              close.add(a + (b - a) * (j / m));
            }
          }
          final n = ((b - a).length / fine).ceil().clamp(1, 16);
          for (var j = 0; j < n; j++) {
            final p = a + (b - a) * (j / n);
            if (!corners.any((q) => (q - p).length2 < 1e-12)) corners.add(p);
          }
        }
      }
      parts.add(
        _Part(
          flat(ends),
          flat(corners),
          flat([...ends, ...close]),
          Float64List.fromList([
            for (final (_, k) in q.faces) ...[
              k.n.x,
              k.n.y,
              k.n.z,
              k.d - k.n.dot(c.at),
            ],
          ]),
        ),
      );
      final of = parts.length - 1 - c.solid.length;
      if (of >= 0) parts.last.eye = c.spare[of];
      // (What stands on it weighs next to nothing.)
      if (parts.length == 1) all = corners;
    }
    tips = Float64List.fromList([
      for (final p in parts) ...p.tips,
      ...flat([for (final p in c.hung) p - c.at]),
    ]);
    for (var i = 0; i < tips.length; i += 3) {
      reach = math.max(
        reach,
        Vector3(tips[i], tips[i + 1], tips[i + 2]).length,
      );
    }
    // (As heavy as it is big, near enough a ball to turn.)
    var mean = 0.0;
    for (final p in all) {
      mean += p.length / all.length;
    }
    light = 1 / math.pow(mean, 3).toDouble();
    spins = light / (0.4 * mean * mean);
  }
  final bool heart;

  /// Whether it lies flat on the ground: nothing is pushed out under it.
  final bool lies;

  /// Whether it is long in coming to rest on what bears it.
  var slow = false;

  /// Where a tendril's stone turns, from its middle and from the middle of
  /// the one it turns on.
  (Vector3, Vector3)? pins;

  /// All its corners.
  late final Float64List tips;

  /// The chunk, and each stone that stands on it.
  final parts = <_Part>[];
  double reach = 0;

  /// How far from its middle any part of it may be near another (and a little).
  late final double span = parts.fold(
    0.0,
    (m, p) => math.max(m, 1.03 * (p.middle.length + p.reach)),
  );

  /// One over its weight, and over how hard it is to turn.
  late final double light, spins;
  Vector3 x = Vector3.zero(), v = Vector3.zero(), w = Vector3.zero();
  Quaternion q = Quaternion.identity();
  Vector3 _x = Vector3.zero();
  Quaternion _q = Quaternion.identity();

  /// Its turn as a matrix, row by row; how often it has been moved.
  final r = Float64List(9);
  int moves = 0;
  var _stale = true;

  void start(Vector3 at, Quaternion turn) {
    x = at.clone();
    q = turn.clone();
    v.setZero();
    w.setZero();
    _stale = true;
  }

  void turned() {
    if (!_stale) return;
    _stale = false;
    final a = q.x, b = q.y, c = q.z, d = q.w;
    r
      ..[0] = 1 - 2 * (b * b + c * c)
      ..[1] = 2 * (a * b - c * d)
      ..[2] = 2 * (a * c + b * d)
      ..[3] = 2 * (a * b + c * d)
      ..[4] = 1 - 2 * (a * a + c * c)
      ..[5] = 2 * (b * c - a * d)
      ..[6] = 2 * (a * c - b * d)
      ..[7] = 2 * (b * c + a * d)
      ..[8] = 1 - 2 * (a * a + b * b);
  }

  static const fast = 21.0, die = 0.85;

  /// How long after what it is told it gets there.
  static const late = 2 * die / fast;

  /// A step on: pulled toward [to], [turn] as hard as [hold], falling where
  /// it is not held.
  void pull(Vector3 to, Quaternion turn, double hold, double dt, bool loose) {
    final k = fast * fast * hold, c = 2 * die * fast * hold;
    v += ((to - x) * k - v * c) * dt;
    w += (_way(turn * q.conjugated()) * k - w * c) * dt;
    if (loose) v.y -= 9.8 * (1 - hold) * dt;
    _x = x.clone();
    _q = q.clone();
    x += v * dt;
    moves++;
    _spin(w * dt);
  }

  /// Taken along [by] with all the rest: it gains no speed by it.
  void carry(Vector3 by) {
    x += by;
    moves++;
  }

  void _spin(Vector3 by) {
    final a = by.length;
    if (a < 1e-12) return;
    q = (Quaternion.axisAngle(by / a, a) * q)..normalize();
    _stale = true;
  }

  /// How easily it gives along [n] when pushed at [at] (from its middle).
  double gives(Vector3 at, Vector3 n) => light + at.cross(n).length2 * spins;

  void nudge(Vector3 at, Vector3 push) {
    x += push * light;
    _spin(at.cross(push) * spins);
    moves++;
  }

  /// Whether any corner of it is more than [by] in the ground.
  bool sunk(double by) {
    if (x.y - reach > -by) return false;
    turned();
    for (var i = 0; i < tips.length; i += 3) {
      final y = r[3] * tips[i] + r[4] * tips[i + 1] + r[5] * tips[i + 2];
      if (x.y + y < -by) return true;
    }
    return false;
  }

  /// How high its lowest corner is.
  double get lowest {
    turned();
    var low = double.infinity;
    for (var i = 0; i < tips.length; i += 3) {
      low = math.min(
        low,
        r[3] * tips[i] + r[4] * tips[i + 1] + r[5] * tips[i + 2],
      );
    }
    return x.y + low;
  }

  /// Kept on the ground at [floor], and from sliding on it.
  void ground(double floor) {
    if (x.y - reach > floor) return;
    turned();
    for (var i = 0; i < tips.length; i += 3) {
      final y = r[3] * tips[i] + r[4] * tips[i + 1] + r[5] * tips[i + 2];
      final deep = floor - x.y - y;
      if (deep <= 0) continue;
      final p = Vector3(
        r[0] * tips[i] + r[1] * tips[i + 1] + r[2] * tips[i + 2],
        y,
        r[6] * tips[i] + r[7] * tips[i + 1] + r[8] * tips[i + 2],
      );
      final up = Vector3(0, 1, 0);
      nudge(p, up * (deep / gives(p, up)));
      final slip = (x - _x)..y = 0;
      final l = slip.length;
      if (l > 1e-9) x -= slip * math.min(1.0, 0.5 * deep / l);
      turned();
    }
  }

  void moved(double dt) {
    v = (x - _x) / dt;
    w = _way(q * _q.conjugated()) / dt;
    // (Stone on stone: it rubs, and is soon still.)
    v *= 0.995;
    w *= 0.985;
    // (Heavy: it rolls over, it never whirls.)
    final fast = w.length;
    if (fast > 4.5) w *= 4.5 / fast;
  }
}

/// One stone of a [_Body]: its corners, the places it may touch at, its faces
/// (four numbers each), its middle and how far it reaches from that.
class _Part {
  _Part(this.tips, this.pts, this.close, this.faces) {
    final n = tips.length ~/ 3;
    for (var i = 0; i < tips.length; i += 3) {
      middle.add(Vector3(tips[i], tips[i + 1], tips[i + 2]) / n.toDouble());
    }
    for (var i = 0; i < tips.length; i += 3) {
      reach = math.max(
        reach,
        (Vector3(tips[i], tips[i + 1], tips[i + 2]) - middle).length,
      );
    }
  }
  final Float64List tips, pts, close, faces;
  final middle = Vector3.zero();
  double reach = 0;

  /// The room of an eye: how far another may come into it.
  double? eye;

  /// Its middle in the world, and how often its body had been moved then.
  double x = 0, y = 0, z = 0;
  int _at = -1;
  void place(_Body b) {
    if (_at == b.moves) return;
    _at = b.moves;
    b.turned();
    final r = b.r, m = middle;
    x = b.x.x + r[0] * m.x + r[1] * m.y + r[2] * m.z;
    y = b.x.y + r[3] * m.x + r[4] * m.y + r[5] * m.z;
    z = b.x.z + r[6] * m.x + r[7] * m.y + r[8] * m.z;
  }
}

/// Where a stone ([own]) of [a] may come into one ([other]) of [b].
class _Touch {
  _Touch(this.a, this.own, this.b, this.other)
    : faces = other.faces,
      reach = (own.reach + other.reach) * 1.02;
  final _Body a, b;
  final _Part own, other;
  final Float64List faces;
  final double reach;

  /// Whether they are close enough to touch at all.
  bool get near {
    own.place(a);
    other.place(b);
    final x = own.x - other.x, y = own.y - other.y, z = own.z - other.z;
    return x * x + y * y + z * z < reach * reach;
  }

  /// The face of it that last had all of [a] in front of it, and how often
  /// both had been moved then.
  int _between = 0, _last = 0, _am = -1, _bm = -1;

  /// [a]'s turn as [b] sees it, row by row, and its middle.
  final _m = Float64List(9), _t = Float64List(3);

  int _la = -1, _lb = -1;
  void _look() {
    if (_la == a.moves && _lb == b.moves) return;
    _la = a.moves;
    _lb = b.moves;
    a.turned();
    b.turned();
    final p = a.r, o = b.r;
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < 3; j++) {
        _m[i * 3 + j] = o[i] * p[j] + o[3 + i] * p[3 + j] + o[6 + i] * p[6 + j];
      }
    }
    final x = a.x.x - b.x.x, y = a.x.y - b.x.y, z = a.x.z - b.x.z;
    for (var i = 0; i < 3; i++) {
      _t[i] = o[i] * x + o[3 + i] * y + o[6 + i] * z;
    }
  }

  /// Whether all of [a] is in front of the face at [q].
  bool _clear(int q) {
    final nx = faces[q], ny = faces[q + 1], nz = faces[q + 2];
    final x = _m[0] * nx + _m[3] * ny + _m[6] * nz;
    final y = _m[1] * nx + _m[4] * ny + _m[7] * nz;
    final z = _m[2] * nx + _m[5] * ny + _m[8] * nz;
    final d = faces[q + 3] - _t[0] * nx - _t[1] * ny - _t[2] * nz;
    final c = own.tips;
    for (var i = 0; i < c.length; i += 3) {
      if (c[i] * x + c[i + 1] * y + c[i + 2] * z < d) return false;
    }
    return true;
  }

  int _behindAt = 0, _nearest = 0, _apartBy = 0;

  /// Whether all of [other] is in front of [own]'s face at [q].
  bool _behind(int q) {
    final f = own.faces, c = other.tips;
    final nx = f[q], ny = f[q + 1], nz = f[q + 2];
    final x = _m[0] * nx + _m[1] * ny + _m[2] * nz;
    final y = _m[3] * nx + _m[4] * ny + _m[5] * nz;
    final z = _m[6] * nx + _m[7] * ny + _m[8] * nz;
    final d = f[q + 3] + _t[0] * x + _t[1] * y + _t[2] * z;
    for (var i = 0; i < c.length; i += 3) {
      if (c[i] * x + c[i + 1] * y + c[i + 2] * z < d) return false;
    }
    return true;
  }

  /// How far all of [a] is out in front of one face of it, the one it is
  /// furthest from, and the way that faces (less than nothing: of none).
  (double, Vector3) apart() {
    _look();
    final c = own.tips;
    var far = double.negativeInfinity, by = 0;
    // (The one it was last time first: few others are looked at for long. Of
    // two as far it is still the first of them.)
    final first = _apartBy;
    for (var n = -4; n < faces.length; n += 4) {
      if (n == first) continue;
      final q = n < 0 ? first : n, tie = n >= 0 && n < first;
      final nx = faces[q], ny = faces[q + 1], nz = faces[q + 2];
      final x = _m[0] * nx + _m[3] * ny + _m[6] * nz;
      final y = _m[1] * nx + _m[4] * ny + _m[7] * nz;
      final z = _m[2] * nx + _m[5] * ny + _m[8] * nz;
      final d = faces[q + 3] - _t[0] * nx - _t[1] * ny - _t[2] * nz;
      var least = double.infinity;
      for (var i = 0; i < c.length; i += 3) {
        final l = c[i] * x + c[i + 1] * y + c[i + 2] * z;
        if (l < least) {
          least = l;
          if (least - d < far) break;
        }
      }
      if (least - d > far || tie && least - d == far && q < by) {
        (far, by) = (least - d, q);
      }
    }
    _apartBy = by;
    final o = b.r, nx = faces[by], ny = faces[by + 1], nz = faces[by + 2];
    return (
      far,
      Vector3(
        o[0] * nx + o[1] * ny + o[2] * nz,
        o[3] * nx + o[4] * ny + o[5] * nz,
        o[6] * nx + o[7] * ny + o[8] * nz,
      ),
    );
  }

  /// How near any place of [own] comes to the faces of [other], and the way
  /// the one it is before faces.
  /// [near]: once any is as near as that it is as good as touching, and this
  /// is no more than how near that one is.
  (double, Vector3) closest([double near = double.negativeInfinity]) {
    _look();
    final pts = own.pts;
    var least = double.infinity;
    var at = 0;
    // (The one that was near last time first: it mostly still is.)
    final first = _nearest;
    for (var n = -3; n < pts.length; n += 3) {
      if (n < 0 && near == double.negativeInfinity) continue;
      final i = n < 0 ? first : n;
      final px = pts[i], py = pts[i + 1], pz = pts[i + 2];
      final x = _m[0] * px + _m[1] * py + _m[2] * pz + _t[0];
      final y = _m[3] * px + _m[4] * py + _m[5] * pz + _t[1];
      final z = _m[6] * px + _m[7] * py + _m[8] * pz + _t[2];
      var far = double.negativeInfinity;
      var by = 0;
      for (var q = 0; q < faces.length && far < least; q += 4) {
        final d =
            faces[q] * x + faces[q + 1] * y + faces[q + 2] * z - faces[q + 3];
        if (d > far) (far, by) = (d, q);
      }
      if (far < least) {
        (least, at) = (far, by);
        if (least <= near) {
          _nearest = i;
          break;
        }
      }
    }
    final o = b.r, nx = faces[at], ny = faces[at + 1], nz = faces[at + 2];
    return (
      least,
      Vector3(
        o[0] * nx + o[1] * ny + o[2] * nz,
        o[3] * nx + o[4] * ny + o[5] * nz,
        o[6] * nx + o[7] * ny + o[8] * nz,
      ),
    );
  }

  /// The two eased off each other whole, the shortest way there is: one thin
  /// enough to come out both sides of the other is pushed both ways at once by
  /// its corners, and stays.
  void ease() {
    final (gap, way) = apart();
    if (gap >= 0 || way.y < -0.5 && b.x.y < a.x.y) return;
    final all = a.light + b.light;
    a.x += way * (-gap * a.light / all);
    b.x -= way * (-gap * b.light / all);
    a.moves++;
    b.moves++;
  }

  /// What of [a] is in it pushed out, and [b] off [a]: how deep the deepest
  /// was.
  ///
  /// [look]: only looked at, none of it pushed.
  double part({bool look = false}) {
    if (_am == a.moves && _bm == b.moves) return 0;
    _look();
    var parted = _clear(_between);
    for (var q = 0; !parted && q < faces.length; q += 4) {
      if (_clear(q)) {
        _between = q;
        parted = true;
      }
    }
    // (Or a face of its own may have all of the other in front of it.)
    parted = parted || _behind(_behindAt);
    for (var q = 0; !parted && q < own.faces.length; q += 4) {
      if (_behind(q)) {
        _behindAt = q;
        parted = true;
      }
    }
    var deep = 0.0;
    if (!parted) {
      final pts = other.eye == null ? own.pts : own.close, mid = other.middle;
      final round = other.reach * other.reach;
      // (That face and that middle as [a] has them: most are seen to be out of
      // it at a glance, the close ones looked at properly.)
      var ax = 0.0, ay = 0.0, az = 0.0, ad = 0.0;
      var cx = 0.0, cy = 0.0, cz = 0.0, seen = -1;
      final sure = round * 1.000001;
      for (var i = 0; i < pts.length; i += 3) {
        final px = pts[i], py = pts[i + 1], pz = pts[i + 2];
        if (seen != _last) {
          seen = _last;
          final nx = faces[seen], ny = faces[seen + 1], nz = faces[seen + 2];
          ax = _m[0] * nx + _m[3] * ny + _m[6] * nz;
          ay = _m[1] * nx + _m[4] * ny + _m[7] * nz;
          az = _m[2] * nx + _m[5] * ny + _m[8] * nz;
          ad = faces[seen + 3] - _t[0] * nx - _t[1] * ny - _t[2] * nz + 1e-9;
          final x = mid.x - _t[0], y = mid.y - _t[1], z = mid.z - _t[2];
          cx = _m[0] * x + _m[3] * y + _m[6] * z;
          cy = _m[1] * x + _m[4] * y + _m[7] * z;
          cz = _m[2] * x + _m[5] * y + _m[8] * z;
        }
        if (px * ax + py * ay + pz * az > ad) continue;
        final gx = px - cx, gy = py - cy, gz = pz - cz;
        if (gx * gx + gy * gy + gz * gz > sure) continue;
        final x = _m[0] * px + _m[1] * py + _m[2] * pz + _t[0];
        final y = _m[3] * px + _m[4] * py + _m[5] * pz + _t[1];
        final z = _m[6] * px + _m[7] * py + _m[8] * pz + _t[2];
        // (Most are well out of it: seen soonest from its middle, or from the
        // face that the last one was outside.)
        final mx = x - mid.x, my = y - mid.y, mz = z - mid.z;
        if (mx * mx + my * my + mz * mz >= round) continue;
        if (faces[_last] * x +
                faces[_last + 1] * y +
                faces[_last + 2] * z -
                faces[_last + 3] >=
            0) {
          continue;
        }
        var worst = double.negativeInfinity;
        var by = 0;
        for (var q = 0; q < faces.length; q += 4) {
          final d =
              faces[q] * x + faces[q + 1] * y + faces[q + 2] * z - faces[q + 3];
          if (d > worst) {
            worst = d;
            by = q;
            if (d >= 0) {
              _last = q;
              break;
            }
          }
        }
        if (worst >= 0) continue;
        if (b.lies && faces[by + 1] < -0.3) {
          worst = double.negativeInfinity;
          for (var q = 0; q < faces.length; q += 4) {
            if (faces[q + 1] < -0.3) continue;
            final d =
                faces[q] * x +
                faces[q + 1] * y +
                faces[q + 2] * z -
                faces[q + 3];
            if (d > worst) (worst, by) = (d, q);
          }
        }
        deep = math.max(deep, -worst);
        if (look) continue;
        final o = b.r;
        Vector3 out(double x, double y, double z) => Vector3(
          o[0] * x + o[1] * y + o[2] * z,
          o[3] * x + o[4] * y + o[5] * z,
          o[6] * x + o[7] * y + o[8] * z,
        );
        final way = out(faces[by], faces[by + 1], faces[by + 2]);
        final rb = out(x, y, z), ra = rb - (a.x - b.x);
        final push =
            way * (-worst * 0.85 / (a.gives(ra, way) + b.gives(rb, way)));
        a.nudge(ra, push);
        b.nudge(rb, -push);
        _look();
        seen = -1;
      }
    }
    if (deep == 0) {
      _am = a.moves;
      _bm = b.moves;
    }
    return deep;
  }
}
