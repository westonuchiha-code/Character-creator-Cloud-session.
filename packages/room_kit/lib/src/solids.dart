/// Simple collision shapes for a game: what stands in the way of a car
/// or a walker, as a few upright convex blocks instead of the drawn
/// meshes' thousands of triangles (EXPORTS.md, Solids).
///
/// Each building and each object standing in a room has them in its
/// node's extras (`solids`), in that node's own space, so they go where
/// the node goes. A building's come from the plan its walls are built by
/// ([buildingSolids]); an object's from the blocks it is modelled in
/// ([objectSolids]): blocks that together nearly fill one upright shape
/// are one solid, those with room between them (a gate's posts, a lamp's
/// pole and the arm high over the road) stay apart. Where that would shut
/// a way through or under a thing (an arch, a tunnel: solid_air.dart), it
/// is cut into more blocks that leave the way open.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Vector3;

import 'buildings.dart';
import 'catalogue.dart';
import 'solid_air.dart';
import 'street_objects.dart' show rampSpecOf;

/// An upright block: a convex [outline] seen from above ((x, z) metres,
/// in order round it) from [bottom] up to [top].
class Solid {
  const Solid(
    this.outline,
    this.bottom,
    this.top, {
    this.door,
    this.steps = false,
  });

  /// A box between two corners.
  Solid.box(
    double x0,
    double z0,
    double x1,
    double z1,
    this.bottom,
    this.top, {
    this.door,
    this.steps = false,
  }) : outline = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)];

  final List<(double, double)> outline;
  final double bottom, top;

  /// There only while this door (its key) is shut.
  final String? door;

  /// Steps a walker goes up (by the drawn mesh); a car is stopped.
  final bool steps;

  double get area => _area(outline);
  double get volume => area * (top - bottom);

  Map<String, Object?> toJson() => {
    'outline': [
      for (final (x, z) in outline) [_r(x), _r(z)],
    ],
    'bottom': _r(bottom),
    'top': _r(top),
    'door': ?door,
    if (steps) 'steps': true,
  };
}

double _r(double v) => (v * 1000).round() / 1000 + 0.0;

double _area(List<(double, double)> p) {
  var a = 0.0;
  for (var i = 0; i < p.length; i++) {
    final (x0, z0) = p[i];
    final (x1, z1) = p[(i + 1) % p.length];
    a += x0 * z1 - x1 * z0;
  }
  return a.abs() / 2;
}

/// The convex outline round [points] (none along a straight side).
List<(double, double)> convexOutline(Iterable<(double, double)> points) {
  final p = points.toSet().toList()
    ..sort(
      (a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2),
    );
  if (p.length < 3) return p;
  double turn((double, double) o, (double, double) a, (double, double) b) =>
      (a.$1 - o.$1) * (b.$2 - o.$2) - (a.$2 - o.$2) * (b.$1 - o.$1);
  List<(double, double)> half(Iterable<(double, double)> pts) {
    final h = <(double, double)>[];
    for (final q in pts) {
      while (h.length >= 2 && turn(h[h.length - 2], h.last, q) <= 1e-7) {
        h.removeLast();
      }
      h.add(q);
    }
    return h..removeLast();
  }

  return [...half(p), ...half(p.reversed)];
}

/// [outline] with at most [most] corners: those whose leaving out changes
/// it least go first, each side moved out so nothing sticks through.
List<(double, double)> _fewer(List<(double, double)> outline, int most) {
  var p = outline;
  while (p.length > most) {
    // (The side that, taken away and its neighbours run on till they
    // meet, adds the least.)
    List<(double, double)>? best;
    var least = double.infinity;
    for (var i = 0; i < p.length; i++) {
      final n = p.length;
      final a = p[(i - 1 + n) % n], b = p[i];
      final c = p[(i + 1) % n], d = p[(i + 2) % n];
      final ux = b.$1 - a.$1, uz = b.$2 - a.$2;
      final vx = c.$1 - d.$1, vz = c.$2 - d.$2;
      final k = ux * vz - uz * vx;
      if (k.abs() < 1e-9) continue;
      final t = ((d.$1 - b.$1) * vz - (d.$2 - b.$2) * vx) / k;
      if (t < 0) continue;
      final m = (b.$1 + ux * t, b.$2 + uz * t);
      final added = _area([b, m, c]);
      if (added >= least) continue;
      least = added;
      best = [
        for (var j = 0; j < n; j++)
          if (j == i) m else if (j != (i + 1) % n) p[j],
      ];
    }
    if (best == null) break;
    p = best;
  }
  return p;
}

/// [outline] with at most [most] corners, none moved: those that stand
/// out the least left out.
List<(double, double)> _inside(List<(double, double)> outline, int most) {
  final p = [...outline];
  while (p.length > most) {
    var at = 0;
    var least = double.infinity;
    for (var i = 0; i < p.length; i++) {
      final a = _area([
        p[(i - 1 + p.length) % p.length],
        p[i],
        p[(i + 1) % p.length],
      ]);
      if (a < least) (at, least) = (i, a);
    }
    p.removeAt(at);
  }
  return p;
}

// ------------------------------------------------------------- objects

/// The most solids an object has, and the most corners each.
const maxObjectSolids = 8, maxSolidCorners = 8;

/// The most of one with a way through or under it, and each one's corners.
const maxOpenSolids = 24, maxOpenCorners = 16;

/// The lowest thing that is in the way (metres): a mat, a manhole cover,
/// a fallen leaf is driven and walked over.
const solidLeast = 0.06;

final _objects = Expando<List<Solid>>();

/// [t]'s solids in its own space, its feet at 0 (none: a covering, a
/// thing on the ceiling, one too flat to stop anything, and a ramp, which
/// is driven on: its jump data and its mesh say how). As it stands when
/// placed: its first state, shut. What goes about with someone on it (a
/// moving platform, its chains: [solidsMove]) is not among them, or it
/// would be left standing where it was: [movingSolids] has those.
List<Solid> objectSolids(RoomObjectType t) =>
    _objects[t] ??= _objectSolids(t, null);

/// Whether a moving part has its solids on its own node: one that
/// `carries` whoever stands on it, and what `swings` with it.
bool solidsMove(Movable? m) =>
    m?.info['carries'] == true || m?.info['swings'] == true;

/// The solids of [t]'s moving part [group] ([solidsMove]), measured from
/// its node.
List<Solid> movingSolids(RoomObjectType t, String group) =>
    (_moving[t] ??= {})[group] ??= _objectSolids(t, group);
final _moving = Expando<Map<String, List<Solid>>>();

/// The upright solid of a platform [w] by [d], [thick] deep, measured from
/// the middle of its top; [round]: the cylinder in that box.
Solid platformSolid(double w, double thick, double d, {bool round = false}) =>
    round
    ? Solid(
        [
          for (var i = 0; i < 16; i++)
            (
              w / 2 * math.cos(i * math.pi / 8),
              d / 2 * math.sin(i * math.pi / 8),
            ),
        ],
        -thick,
        0,
      )
    : Solid.box(-w / 2, -d / 2, w / 2, d / 2, -thick, 0);

/// Grass and reeds: someone walks into them and through, a car drives
/// over them (`walkThrough` on their node).
const walkThroughObjects = {
  'ntGrassTuft', 'ntGrassTall', 'ntGrassPatch', 'ntReeds', //
  'ntdGrassKnee', 'ntdGrassKnee2', 'ntdGrassDeep', 'ntdGrassDeep2',
  'ntdGrassHead', 'ntdGrassHead2',
  'ntdCattails', 'ntdCattailBank', 'ntdReedClump',
};

/// Pines whose boughs hang to the ground: only their wood is in the way.
const _lowBoughs = {'ntdPineTall', 'ntdPineBroad', 'ntdPineLean'};

List<Solid> _objectSolids(RoomObjectType t, String? group) {
  if (walkThroughObjects.contains(t.id)) return const [];
  if (t.cover || t.mount == RoomMount.ceiling || rampSpecOf(t.id) != null) {
    return const [];
  }
  final start = t.tags.startValue;
  final blocks = <Solid>[];
  final faces = <(List<AirFace>, bool)>[];
  final k = t.shape();
  final from = group == null
      ? Vector3.zero()
      : k.moving[group]?.pivot ?? Vector3.zero();
  for (final p in k.parts) {
    if (group == null ? solidsMove(k.moving[p.group]) : p.group != group) {
      continue;
    }
    if (p.inStates case final s? when !s.contains(start)) continue;
    // (Low boughs of needles give way: the trunk stands.)
    if (p.tex == 'nt_needle' && _lowBoughs.contains(t.id)) continue;
    if (p.inLooks case final l? when !l.contains(0)) continue;
    final m = p.mesh.positions, e = p.transform.storage;
    final at = [
      for (var i = 0; i < m.length; i += 3)
        (
          e[0] * m[i] + e[4] * m[i + 1] + e[8] * m[i + 2] + e[12] - from.x,
          e[1] * m[i] + e[5] * m[i + 1] + e[9] * m[i + 2] + e[13] - from.y,
          e[2] * m[i] + e[6] * m[i + 1] + e[10] * m[i + 2] + e[14] - from.z,
        ),
    ];
    final tall =
        at.fold(-1e9, (h, v) => math.max(h, v.$2)) -
        at.fold(1e9, (h, v) => math.min(h, v.$2));
    final ix = p.mesh.indices, whole = p.half != null || tall < 0.8;
    faces.add((
      [
        for (var t = 0; t + 2 < ix.length; t += 3)
          _outward([at[ix[t]], at[ix[t + 1]], at[ix[t + 2]]], () {
            final n = p.mesh.normals, k = ix[t] * 3;
            return (
              e[0] * n[k] + e[4] * n[k + 1] + e[8] * n[k + 2],
              e[1] * n[k] + e[5] * n[k + 1] + e[9] * n[k + 2],
              e[2] * n[k] + e[6] * n[k + 1] + e[10] * n[k + 2],
            );
          }()),
      ],
      !whole,
    ));
    if (whole) {
      _block(at, blocks);
    } else {
      _layers(at, p.mesh.indices, blocks);
    }
  }
  // (A moving part: its own few shapes, about its own node.)
  if (group != null) return joinSolids(blocks, moves: true);
  // (Nothing but flat sheets: a sticker or a mural on a wall.)
  if (blocks.every((s) => s is _Sheet)) return const [];
  final solids = joinSolids(blocks);
  // (Do they shut a way through or under it? Then in smaller blocks, and
  // none joined to another across it.)
  final air = SolidAir([for (final (f, _) in faces) ...f]);
  // (More than a physics engine wants, a fairground ride's struts: open
  // for fewer kinds of body.)
  final all = t.tags.ride != null ? 1 : airBodies.length;
  for (var bodies = all; bodies > 0; bodies--) {
    if (!solids.any(
      (s) => air.blockedBy(
        s.outline,
        s.bottom,
        s.top,
        middles: true,
        bodies: bodies,
      ),
    )) {
      return solids;
    }
    final open = _openSolids(
      faces,
      (s) => air.blockedBy(s.outline, s.bottom, s.top, bodies: bodies),
    );
    if (open.length <= maxOpenSolids) return open;
  }
  return solids;
}

/// A flat upright sheet's solid.
class _Sheet extends Solid {
  const _Sheet(super.outline, super.bottom, super.top);
}

/// Triangle [f] the way round that makes it look the way of [n].
AirFace _outward(AirFace f, (double, double, double) n) {
  final [a, b, c] = f;
  final ux = b.$1 - a.$1, uy = b.$2 - a.$2, uz = b.$3 - a.$3;
  final vx = c.$1 - a.$1, vy = c.$2 - a.$2, vz = c.$3 - a.$3;
  final way =
      (uy * vz - uz * vy) * n.$1 +
      (uz * vx - ux * vz) * n.$2 +
      (ux * vy - uy * vx) * n.$3;
  return way < 0 ? [a, c, b] : f;
}

/// The solids of a thing with a way through or under it: none that [shuts]
/// it. [faces]: each part's, and whether it is taken in layers.
List<Solid> _openSolids(
  List<(List<AirFace>, bool)> faces,
  bool Function(Solid) shuts,
) {
  final open = <Solid>[];
  for (final (f, tall) in faces) {
    if (!tall) {
      _split(f, shuts, open);
      continue;
    }
    // (Half a metre at a time, as above.)
    final lo = f.fold(1e9, (v, t) => t.fold(v, (v, p) => math.min(v, p.$2)));
    final hi = f.fold(-1e9, (v, t) => t.fold(v, (v, p) => math.max(v, p.$2)));
    for (var k = (lo / 0.5).floor(); k * 0.5 < hi; k++) {
      final layer = [
        for (final t in f)
          if (clipFace(t, 1, k * 0.5, (k + 1) * 0.5) case final g
              when g.isNotEmpty)
            g,
      ];
      for (final piece in _pieces(layer)) {
        _split(piece, shuts, open);
      }
    }
  }
  final all = [for (final (f, _) in faces) ...f];
  return [for (final s in joinSolids(open, shuts: shuts)) _backed(s, all)];
}

/// [s], or, where it is a thin sheet at a car's height drawn on one side
/// only, the face of something (a tunnel's lining, a wall), thicker behind
/// its face: up to half a metre, or to what is drawn there. A fast car
/// would be through a centimetre between two steps of a game's physics.
Solid _backed(Solid s, List<AirFace> faces) {
  if (s.bottom > 1.5 || s.top < 0.5) return s;
  final o = s.outline;
  var (ux, uz, long) = (0.0, 0.0, 0.0);
  for (final (i, (ax, az)) in o.indexed) {
    final (bx, bz) = o[(i + 1) % o.length];
    final l = math.sqrt(math.pow(bx - ax, 2) + math.pow(bz - az, 2));
    if (l > long) (ux, uz, long) = ((bx - ax) / l, (bz - az) / l, l);
  }
  if (long < 0.5) return s;
  // (Along it, and across it: which way its faces look.)
  double along(double x, double z) => x * ux + z * uz;
  double across(double x, double z) => x * uz - z * ux;
  final a = [for (final (x, z) in o) along(x, z)];
  final c = [for (final (x, z) in o) across(x, z)];
  final a0 = a.reduce(math.min), a1 = a.reduce(math.max);
  final c0 = c.reduce(math.min), c1 = c.reduce(math.max);
  if (c1 - c0 > 0.25) return s;
  (double, double, double) turned((double, double, double) p) =>
      (along(p.$1, p.$3), p.$2, across(p.$1, p.$3));
  final near = [
    for (final f in faces)
      if (clipFace(
            clipFace([for (final p in f) turned(p)], 0, a0, a1),
            1,
            s.bottom,
            s.top,
          )
          case final g when g.length >= 3)
        g,
  ];
  // (How much of [f] looks across: its area seen from there, signed.)
  double facing(AirFace f) {
    var v = 0.0;
    for (var i = 1; i + 1 < f.length; i++) {
      final (ax, ay, _) = f[0];
      final (bx, by, _) = f[i];
      final (cx, cy, _) = f[i + 1];
      v += ((bx - ax) * (cy - ay) - (by - ay) * (cx - ax)) / 2;
    }
    return v;
  }

  var one = 0.0, both = 0.0;
  for (final f in near) {
    final own = clipFace(f, 2, c0 - 0.02, c1 + 0.02);
    if (own.length < 3) continue;
    final v = facing(own);
    one += v;
    both += v.abs();
  }
  if (both < 1e-6 || one.abs() < 0.8 * both) return s;
  // (Turned axes are mirrored: a face looks the other way.)
  final side = one > 0 ? 1.0 : -1.0;
  var deep = double.infinity;
  for (final f in near) {
    if (facing(f).abs() < 1e-4) continue;
    for (final (_, _, z) in f) {
      final d = side > 0 ? z - c1 : c0 - z;
      if (d > 0.02) deep = math.min(deep, d);
    }
  }
  if (deep == double.infinity) return s;
  deep = math.min(deep, 0.5);
  final dx = uz * deep * side, dz = -ux * deep * side;
  return Solid(
    _fewer(
      convexOutline([...o, for (final (x, z) in o) (_r(x + dx), _r(z + dz))]),
      maxSolidCorners,
    ),
    s.bottom,
    s.top,
  );
}

/// [faces] in the loose pieces they make: those that share a corner are
/// one.
List<List<AirFace>> _pieces(List<AirFace> faces) {
  final up = <(double, double, double), (double, double, double)>{};
  (double, double, double) root((double, double, double) p) {
    var q = p;
    while ((up[q] ?? q) != q) {
      q = up[q]!;
    }
    return up[p] = q;
  }

  (double, double, double) key((double, double, double) p) =>
      (_r(p.$1), _r(p.$2), _r(p.$3));
  for (final f in faces) {
    final a = root(key(f.first));
    for (final p in f) {
      up[root(key(p))] = a;
    }
  }
  final out = <(double, double, double), List<AirFace>>{};
  for (final f in faces) {
    (out[root(key(f.first))] ??= []).add(f);
  }
  return [...out.values];
}

/// The upright shapes round [faces] added to [blocks]: one, or where it
/// [shuts] a way through, those of the parts it is best cut into.
void _split(
  List<AirFace> faces,
  bool Function(Solid) shuts,
  List<Solid> blocks, [
  int deep = 0,
]) {
  Solid? round(List<AirFace> of) {
    final one = <Solid>[];
    _block([for (final f in of) ...f], one);
    return one.firstOrNull;
  }

  final all = round(faces);
  if (all == null) return;
  if (deep >= 12 || !shuts(all)) {
    blocks.add(all);
    return;
  }
  final lo = [1e9, 1e9, 1e9], hi = [-1e9, -1e9, -1e9];
  for (final f in faces) {
    for (final (x, y, z) in f) {
      for (final (k, v) in [x, y, z].indexed) {
        lo[k] = math.min(lo[k], v);
        hi[k] = math.max(hi[k], v);
      }
    }
  }
  List<List<AirFace>>? best;
  var least = double.infinity;
  for (var k = 0; k < 3; k++) {
    if (hi[k] - lo[k] < 0.15) continue;
    for (var c = 1; c < 8; c++) {
      final at = lo[k] + (hi[k] - lo[k]) * c / 8;
      final two = [
        for (final (a, b) in [(lo[k] - 1, at), (at, hi[k] + 1)])
          [
            for (final f in faces)
              if (clipFace(f, k, a, b) case final g when g.isNotEmpty) g,
          ],
      ];
      final size = two.fold(0.0, (v, h) => v + (round(h)?.volume ?? 0));
      if (size < least - 1e-9) (best, least) = (two, size);
    }
  }
  if (best == null) {
    blocks.add(all);
    return;
  }
  for (final h in best) {
    _split(h, shuts, blocks, deep + 1);
  }
}

/// The upright shape round [at] ((x, height, z) each) added to [blocks].
/// An upright sheet (a fence's mesh), from above a line, is a centimetre
/// thick.
void _block(Iterable<(double, double, double)> at, List<Solid> blocks) {
  var lo = double.infinity, hi = double.negativeInfinity;
  for (final (_, y, _) in at) {
    lo = math.min(lo, y);
    hi = math.max(hi, y);
  }
  final o = convexOutline([for (final (x, _, z) in at) (_r(x), _r(z))]);
  if (o.length >= 3) blocks.add(Solid(o, lo, hi));
  if (o.length != 2 || hi - lo < 0.001) return;
  final (ax, az) = o[0];
  final (bx, bz) = o[1];
  final long = math.sqrt(math.pow(bx - ax, 2) + math.pow(bz - az, 2));
  final x = (bz - az) / long * 0.005, z = (ax - bx) / long * 0.005;
  blocks.add(
    _Sheet(
      convexOutline([
        (ax - x, az - z),
        (bx - x, bz - z),
        (bx + x, bz + z),
        (ax + x, az + z),
      ]),
      lo,
      hi,
    ),
  );
}

/// A tall mesh of any shape (its corners [at], its triangles [ix]) added
/// to [blocks] half a metre of its height at a time, each of its loose
/// pieces on its own: a tree's trunk is not as wide as its crown.
void _layers(
  List<(double, double, double)> at,
  List<int> ix,
  List<Solid> blocks,
) {
  // (Its loose pieces: corners in one place are one.)
  final first = <(double, double, double), int>{};
  final up = [
    for (final (i, (x, y, z)) in at.indexed)
      first.putIfAbsent((_r(x), _r(y), _r(z)), () => i),
  ];
  int root(int i) {
    while (up[i] != i) {
      i = up[i] = up[up[i]];
    }
    return i;
  }

  for (var t = 0; t < ix.length; t += 3) {
    final a = root(ix[t]);
    up[root(ix[t + 1])] = a;
    up[root(ix[t + 2])] = a;
  }
  const step = 0.5;
  final layers = <(int, int), List<(double, double, double)>>{};
  for (var t = 0; t < ix.length; t += 3) {
    final c = [at[ix[t]], at[ix[t + 1]], at[ix[t + 2]]];
    final lo = math.min(c[0].$2, math.min(c[1].$2, c[2].$2));
    final hi = math.max(c[0].$2, math.max(c[1].$2, c[2].$2));
    final piece = root(ix[t]);
    for (var k = (lo / step).floor(); k * step < hi || k * step <= lo; k++) {
      final y0 = k * step, y1 = y0 + step;
      final into = layers.putIfAbsent((piece, k), () => []);
      for (var i = 0; i < 3; i++) {
        final a = c[i], b = c[(i + 1) % 3];
        if (a.$2 >= y0 && a.$2 <= y1) into.add(a);
        for (final y in [y0, y1]) {
          if ((a.$2 < y) == (b.$2 < y)) continue;
          final f = (y - a.$2) / (b.$2 - a.$2);
          into.add((a.$1 + (b.$1 - a.$1) * f, y, a.$3 + (b.$3 - a.$3) * f));
        }
      }
    }
  }
  for (final l in layers.values) {
    if (l.length >= 3) _block(l, blocks);
  }
}

/// [blocks] as at most [most] solids: two are joined while the upright
/// shape round both is little more than the two themselves; past [most],
/// those that lose the least. Never two whose joined shape [shuts] a way
/// through (so there may be more than [most]). [moves]: of a moving part,
/// whose heights are from its own node (nothing is too low to be in the
/// way).
List<Solid> joinSolids(
  List<Solid> blocks, {
  int most = maxObjectSolids,
  bool moves = false,
  bool Function(Solid)? shuts,
}) {
  bool keeps(Solid r) => shuts == null || !shuts(r);
  Solid round(Solid a, Solid b) => Solid(
    convexOutline([...a.outline, ...b.outline]),
    math.min(a.bottom, b.bottom),
    math.max(a.top, b.top),
  );
  // (What joining two fills that neither did; a thin sheet counts as
  // 2 cm thick, so sheets of one box join.)
  double thick(Solid s) =>
      math.max(s.area, 0.0004) * math.max(0.02, s.top - s.bottom);
  double waste(Solid a, Solid b, Solid r) =>
      r.volume - math.max(math.max(thick(a), thick(b)), thick(a) + thick(b));
  bool near(Solid a, Solid b, Solid r) =>
      waste(a, b, r) <= 0.15 * r.volume + 0.002;

  final out = <Solid>[];
  for (final b in [...blocks]..sort((a, b) => b.volume.compareTo(a.volume))) {
    var at = -1;
    Solid? into;
    var least = double.infinity;
    for (final (i, s) in out.indexed) {
      final r = round(s, b);
      final w = waste(s, b, r);
      if (near(s, b, r) && w < least && keeps(r)) {
        (at, into, least) = (i, r, w);
      }
    }
    if (into == null) {
      out.add(b);
    } else {
      out[at] = into;
    }
  }
  // (Hundreds, a fairground ride's: its smallest into what they fit best,
  // till there are few enough to weigh each against each.)
  final alone = <Solid>[];
  while (out.length > 48) {
    var small = 0;
    for (var i = 1; i < out.length; i++) {
      if (out[i].volume < out[small].volume) small = i;
    }
    final s = out.removeAt(small);
    var at = 0;
    Solid? into;
    var least = double.infinity;
    for (final (i, o) in out.indexed) {
      final r = round(o, s);
      final w = waste(o, s, r);
      if (w < least && keeps(r)) (at, into, least) = (i, r, w);
    }
    if (into == null) {
      alone.add(s);
    } else {
      out[at] = into;
    }
  }
  out.addAll(alone);
  // (Joined ones may now join each other.)
  final kept = <(Solid, Solid), (Solid, double)>{};
  while (true) {
    var best = (-1, -1);
    Solid? into;
    var least = double.infinity;
    for (var i = 0; i < out.length; i++) {
      for (var j = i + 1; j < out.length; j++) {
        final (r, w) = kept[(out[i], out[j])] ??= () {
          final r = round(out[i], out[j]);
          return (r, keeps(r) ? waste(out[i], out[j], r) : double.infinity);
        }();
        if (w < least && (out.length > most || near(out[i], out[j], r))) {
          (best, into, least) = ((i, j), r, w);
        }
      }
    }
    if (into == null) break;
    out
      ..removeAt(best.$2)
      ..[best.$1] = into;
  }
  return [
    for (final s in out)
      if ((s.top > solidLeast || moves) && s.area > 1e-5)
        // (A sheet with no thickness: a centimetre, for a physics engine.)
        Solid(
          () {
            final o = s.outline;
            for (var n = maxSolidCorners; n < o.length; n++) {
              final few = _fewer(o, n);
              if (keeps(Solid(few, s.bottom, s.top))) {
                return _inside(few, maxOpenCorners);
              }
            }
            return _inside(o, maxOpenCorners);
          }(),
          math.min(s.bottom, s.top - 0.01),
          s.top,
        ),
  ];
}

// ----------------------------------------------------------- buildings

/// The solids of one piece of a building ([b], its [prefix] on its door
/// keys), in its own space, its ground floor at 0 and its walls down to
/// [foot]: its walls floor by floor, a service bay's open floor inside
/// them, a compound's walls round its yard with the gate open or shut, a
/// dome in rings. Its roof over the walls, awnings and other trim are not
/// in them.
///
/// [drops]: how far under its floor the ground outside each back and side
/// door is (its step's height).
List<Solid> buildingSolids(
  AreaBuilding b,
  double foot, {
  String prefix = '',
  Map<String, double> drops = const {},
}) {
  final p = BuildingPlan(b);
  final out = <Solid>[];
  // Back and side doors: a box out from door [o]'s wall ([o0] to [o1]).
  Solid at(
    BuildingDoor o,
    double a0,
    double o0,
    double a1,
    double o1,
    double y0,
    double y1, {
    String? door,
    bool steps = false,
  }) {
    final (x0, z0) = o.side.place(a0, o0);
    final (x1, z1) = o.side.place(a1, o1);
    return Solid.box(
      o.x + math.min(x0, x1),
      o.z + math.min(z0, z1),
      o.x + math.max(x0, x1),
      o.z + math.max(z0, z1),
      y0,
      y1,
      door: door,
      steps: steps,
    );
  }

  for (final o in p.otherDoors) {
    final drop = drops[o.key] ?? p.lift;
    final st = doorStep(drop);
    final half = o.width / 2 + (p.porchOn(o.side) ? 0.35 : 0.3);
    if (p.porchOn(o.side)) {
      out.add(at(o, -half, -1.5, half, 0, foot, 2.65));
    }
    if (st.rises == 0) continue;
    final deep = math.min(foot, -drop - 0.15);
    out.add(at(o, -half, 0, half, st.slab, deep, 0));
    if (st.rises > 1) {
      out.add(
        at(
          o,
          -half,
          st.slab,
          half,
          st.reach,
          deep,
          -drop / st.rises,
          steps: true,
        ),
      );
    }
  }
  List<(double, double)> arc(double cx, double cz, double rx, double rz) => [
    for (var k = 0; k < 12; k++)
      (
        cx + rx * math.cos(k * math.pi / 6),
        cz + rz * math.sin(k * math.pi / 6),
      ),
  ];
  // A round piece's porch, from its front back to [zb].
  void porch(double zb) {
    final door = buildingDoors(b).firstOrNull;
    if (door == null || door.side != DoorSide.front) return;
    if (b.form == BuildingForm.arch) return;
    final a = door.width / 2 + 0.35;
    out.add(Solid.box(-a, zb, a, p.porchFront, foot, 2.65));
  }

  switch (b.form) {
    case BuildingForm.box || BuildingForm.containers || BuildingForm.rounded:
      if (p.deck) {
        // (Its steps at its left end; its railings.)
        final z0 = p.front, z1 = p.dz / 2, x1 = p.w / 2;
        final x0 = -p.w / 2 + 1.4;
        out
          ..add(Solid.box(x0, z0, x1, z1, foot, 0))
          ..add(Solid.box(x0 - 1.4, z1 - 1.3, x0, z1, foot, -0.19, steps: true))
          ..add(Solid.box(x0, z1 - 0.11, x1, z1, 0, 1))
          ..add(Solid.box(x1 - 0.11, z0, x1, z1, 0, 1))
          ..add(Solid.box(x0 - 0.05, z0, x0 + 0.05, z1 - 1.3, 0, 1));
      }
      if (b.roofStairs &&
          b.form == BuildingForm.box &&
          b.roof == BuildingRoof.flat) {
        // (Up its right side, from the front back to a landing.)
        final n = (p.wallTop / 0.2).ceil();
        final z1 = p.front - 0.2, x = p.w / 2;
        final run = math.min(0.3, (p.front + p.dz / 2 - 1.2) / n);
        out
          ..add(
            Solid.box(x, z1 - n * run, x + 1, z1, foot, p.wallTop, steps: true),
          )
          ..add(
            Solid.box(
              x,
              z1 - n * run - 0.9,
              x + 1,
              z1 - n * run,
              foot,
              p.wallTop,
            ),
          );
      }
      if (b.fireEscape &&
          b.floors >= 3 &&
          !p.stairs &&
          b.form == BuildingForm.box) {
        // (Over the pavement: its landings and flights.)
        final (_, x1, zb, zf) = p.body(1);
        final mz = (zb + zf) / 2, half = math.min(1.7, (zf - zb) / 2 - 0.4);
        out.add(
          Solid.box(
            x1,
            mz - half,
            x1 + 1.1,
            mz + half,
            b.storey - 0.06,
            (b.floors - 1) * b.storey + 1,
          ),
        );
      }
      if (b.form == BuildingForm.rounded) {
        final (x0, x1, _, _) = p.body(0);
        final r = p.corner, zb = -p.dz / 2;
        Solid round(List<double> xs, double y0, double y1) => Solid(
          convexOutline([
            for (final x in xs)
              for (final z in [zb + r, p.front - r]) ...arc(x, z, r, r),
          ]),
          y0,
          y1,
        );
        if (!p.entrance) {
          out.add(round([x0, x1], foot, p.wallTop));
          break;
        }
        // (A school's: its entries open between its two round ends.)
        for (final (x, side) in [(x0, -1.0), (x1, 1.0)]) {
          out.add(
            Solid(
              convexOutline([
                for (final z in [zb + r, p.front - r])
                  for (final (ax, az) in arc(x, z, r, r))
                    (side < 0 ? math.min(ax, x) : math.max(ax, x), az),
              ]),
              foot,
              b.storey,
            ),
          );
        }
        out.addAll(_entranceSolids(b, p, foot, prefix));
        if (b.floors > 1) out.add(round([x0, x1], b.storey, p.wallTop));
        break;
      }
      final bays = b.ground == GroundFloor.bays
          ? p.serviceBays.$2
          : const <double>[];
      var from = 0;
      if (bays.isNotEmpty) {
        // (Its bays are open floor behind their doors, a wall between
        // each two.)
        final (x0, x1, zb, zf) = p.body(0);
        final deep = zf - (math.min(6.5, p.dz - 2.0) - 0.18);
        const half = BuildingPlan.bayWidth / 2;
        final h = BuildingPlan.bayHeight(b.storey);
        final first = x0 + bays.first - half, last = x0 + bays.last + half;
        out
          ..add(Solid.box(x0, zb, x1, deep, foot, b.storey))
          ..add(Solid.box(x0, deep, first, zf, foot, b.storey))
          ..add(Solid.box(last, deep, x1, zf, foot, b.storey))
          ..add(Solid.box(first, deep, last, zf, h, b.storey));
        for (final (k, m) in bays.indexed) {
          final l = x0 + m - half, r = x0 + m + half;
          if (k > 0) {
            out.add(Solid.box(x0 + bays[k - 1] + half, deep, l, zf, foot, h));
          }
          out.add(
            Solid.box(l, zf - 0.2, r, zf, 0, h, door: '${prefix}bay_${k + 1}'),
          );
        }
        from = 1;
      }
      if (p.entrance) {
        out.addAll(_entranceSolids(b, p, foot, prefix));
        from = 1;
      }
      if (p.clockTower) {
        // (Out from the front, over the entrance if it has one, and up
        // over the roof.)
        final (a, c) = p.tower;
        final zf = p.front, zo = zf + BuildingPlan.towerOut;
        out
          ..add(
            Solid.box(a, zf, c, zo, p.entrance ? b.storey : foot, p.wallTop),
          )
          ..add(
            Solid.box(
              a,
              zf - 4.6,
              c,
              zo,
              p.wallTop,
              p.wallTop + BuildingPlan.towerUp,
            ),
          );
      }
      for (final (xa, za, xb, zb) in p.fenceRuns) {
        if (xb - xa + zb - za < 0.5) continue;
        out.add(
          Solid.box(
            xa - 0.04,
            za - 0.04,
            xb + 0.04,
            zb + 0.04,
            p.wallTop,
            p.wallTop + BuildingPlan.fenceHeight,
          ),
        );
      }
      while (from < b.floors) {
        final body = p.body(from);
        var to = from + 1;
        while (to < b.floors && p.body(to) == body) {
          to++;
        }
        final (x0, x1, zb, zf) = body;
        out.add(
          Solid.box(
            x0,
            zb,
            x1,
            zf,
            from == 0 ? foot : from * b.storey,
            to * b.storey,
          ),
        );
        from = to;
      }
      if (p.walkways) {
        final (_, x1, _, zw) = p.body(1);
        final z0 = math.min(zw, p.body(0).$4);
        if (p.front - z0 > 0.05) {
          out.add(
            Solid.box(-p.w / 2, z0, p.w / 2, p.front, foot, 0.12, steps: true),
          );
        }
        for (var f = 1; f < b.floors; f++) {
          final y = f * b.storey;
          out
            ..add(Solid.box(-p.w / 2, zw, p.w / 2, p.front, y - 0.22, y))
            ..add(
              Solid.box(-p.w / 2, p.front - 0.1, p.w / 2, p.front, y, y + 1.05),
            );
        }
        for (final x in [-p.w / 2, p.w / 2 - 0.3]) {
          out.add(
            Solid.box(x, p.front - 0.35, x + 0.3, p.front - 0.05, 0, p.wallTop),
          );
        }
        if (p.stairs) {
          // (Its flights, from the walkway back to the landing.)
          final long = ((b.storey / 2) / 0.19).ceil() * 0.28 + 1.1;
          out.add(
            Solid.box(
              x1 + 0.05,
              zw - long,
              p.w / 2 - 0.05,
              zw,
              0,
              (b.floors - 1) * b.storey,
              steps: true,
            ),
          );
        }
      }
    case BuildingForm.arch:
      // (Half an ellipse, in four layers.)
      final (rx, ry) = p.arch;
      for (var k = 0; k < 4; k++) {
        final w = rx * math.sqrt(1 - k * k / 16);
        out.add(
          Solid.box(
            -w,
            -p.dz / 2,
            w,
            p.dz / 2,
            k == 0 ? foot : ry * k / 4,
            ry * (k + 1) / 4,
          ),
        );
      }
    case BuildingForm.dome || BuildingForm.halfDome || BuildingForm.cone:
      final (rx, rz, mz, h) = p.dome;
      for (var k = 0; k < 4; k++) {
        final f = b.form == BuildingForm.cone
            ? 1 - k / 4
            : math.sqrt(1 - k * k / 16);
        final ring = b.form == BuildingForm.halfDome
            ? convexOutline([
                for (var j = 0; j <= 8; j++)
                  (
                    rx * f * math.cos(j * math.pi / 8),
                    mz + rz * f * math.sin(j * math.pi / 8),
                  ),
              ])
            : arc(0, mz, rx * f, rz * f);
        out.add(Solid(ring, k == 0 ? foot : h * k / 4, h * (k + 1) / 4));
      }
      porch(mz + rz * 0.8);
    case BuildingForm.tower:
      final r = p.towerRadius;
      out.add(Solid(arc(0, 0, r, r), foot, p.wallTop));
      porch(r * 0.8);
    case BuildingForm.walled:
      const t = BuildingPlan.wallThick;
      final h = p.wallTop.clamp(2.0, 12.0);
      final hw = p.w / 2, hd = p.dz / 2, g = p.gate / 2;
      final top = h + (b.clutter ? 0.6 : 0.1), over = math.min(h - 0.3, 3.4);
      final gates = {for (final o in p.otherDoors) o.side: o};
      // (Its back and sides, each round a gate of its own if it has one.)
      if (gates[DoorSide.back] case final o?) {
        final g = o.width / 2;
        out
          ..add(Solid.box(-hw, -hd, -g, -hd + t, foot, top))
          ..add(Solid.box(g, -hd, hw, -hd + t, foot, top));
      } else {
        out.add(Solid.box(-hw, -hd, hw, -hd + t, foot, top));
      }
      for (final (side, x0, x1) in [
        (DoorSide.left, -hw, -hw + t),
        (DoorSide.right, hw - t, hw),
      ]) {
        if (gates[side] case final o?) {
          final g = o.width / 2;
          out
            ..add(Solid.box(x0, -hd + t, x1, -g, foot, top))
            ..add(Solid.box(x0, g, x1, hd, foot, top));
        } else {
          out.add(Solid.box(x0, -hd + t, x1, hd, foot, top));
        }
      }
      for (final o in gates.values) {
        final g = o.width / 2;
        out.add(at(o, -g, -t, g, 0, over - 0.25, h + 0.1));
        if (b.shutter == ShutterState.closed) {
          out.add(at(o, -g, -t, g, 0, 0, over - 0.25));
        } else if (b.shutter == ShutterState.open) {
          for (final a in [-g, g]) {
            out.add(at(o, a - 0.05, -t - g, a + 0.05, -t, 0, over - 0.25));
          }
        }
      }
      out
        ..add(Solid.box(-hw + t, hd - t, -g, hd, foot, top))
        ..add(Solid.box(g, hd - t, hw - t, hd, foot, top))
        ..add(Solid.box(-g, hd - t, g, hd, over - 0.25, h + 0.1));
      if (b.shutter == ShutterState.closed) {
        out.add(Solid.box(-g, hd - t, g, hd, 0, over - 0.25));
      } else if (b.shutter == ShutterState.open) {
        for (final (x0, x1) in [(-g - 0.05, -g + 0.05), (g - 0.05, g + 0.05)]) {
          out.add(Solid.box(x0, hd - t - g, x1, hd - t, 0, over - 0.25));
        }
      }
      if (b.corners) {
        final r = p.towerR;
        for (final (x, z) in p.towers) {
          out.add(Solid(arc(x, z, r, r), foot, h + 1.4));
        }
      }
  }
  return out;
}

/// A school entrance's ground floor ([GroundFloor.entrance]): the walls
/// round the open entry behind its doors, a shut leaf's space for each
/// pair (`door`: there only while that door is shut), the porch's slab and
/// step, its posts and its canopy overhead.
List<Solid> _entranceSolids(
  AreaBuilding b,
  BuildingPlan p,
  double foot,
  String prefix,
) {
  final (x0, x1, zb, zf) = p.body(0);
  final (e0, e1) = p.entrySpan;
  final z = p.entryFront, back = z - p.entryDepth, h = p.entryHeight;
  const half = BuildingPlan.pairWidth / 2, post = BuildingPlan.pairPost;
  final (a, c) = p.clockTower ? p.tower : (e0, e1);
  final mids = [for (final (_, x) in p.entryPairs) x]..sort();
  final (pa, pc) = p.porchSide;
  final z1 = z + BuildingPlan.porchDepth;
  final canopy = math.min(BuildingPlan.canopyHeight, b.storey - 0.4);
  // (Its back and side pairs: their entries cut out of the walls too.)
  final open = [
    for (final o in p.otherDoors)
      if (o.depth > 0) (o, BuildingPlan.otherEntry(o)),
  ];
  Iterable<Solid> round(double x0, double z0, double x1, double z1) {
    var left = [(x0, z0, x1, z1)];
    for (final (_, (a0, b0, a1, b1)) in open) {
      left = [
        for (final (u0, v0, u1, v1) in left)
          if (a0 >= u1 || a1 <= u0 || b0 >= v1 || b1 <= v0)
            (u0, v0, u1, v1)
          else
            for (final r in [
              (u0, v0, u1, b0),
              (u0, b1, u1, v1),
              (u0, math.max(v0, b0), a0, math.min(v1, b1)),
              (a1, math.max(v0, b0), u1, math.min(v1, b1)),
            ])
              if (r.$3 - r.$1 > 1e-6 && r.$4 - r.$2 > 1e-6) r,
      ];
    }
    return [
      for (final (u0, v0, u1, v1) in left)
        Solid.box(u0, v0, u1, v1, foot, b.storey),
    ];
  }

  return [
    ...round(x0, zb, x1, back),
    ...round(x0, back, e0, zf),
    ...round(e1, back, x1, zf),
    for (final (o, (a0, b0, a1, b1)) in open) ...[
      Solid.box(a0, b0, a1, b1, h, b.storey),
      Solid.box(a0, b0, a1, b1, foot, 0),
      () {
        final (u0, v0) = o.side.place(-half, -0.14);
        final (u1, v1) = o.side.place(half, -0.06);
        return Solid.box(
          o.x + math.min(u0, u1),
          o.z + math.min(v0, v1),
          o.x + math.max(u0, u1),
          o.z + math.max(v0, v1),
          0,
          h,
          door: '$prefix${o.key}',
        );
      }(),
    ],
    if (p.clockTower) ...[
      Solid.box(a, zf, e0, z, foot, b.storey),
      Solid.box(e1, zf, c, z, foot, b.storey),
    ],
    Solid.box(e0, back, e1, z, h, b.storey),
    // (The entry's floor.)
    Solid.box(e0, back, e1, z, foot, 0),
    for (final m in mids.skip(1))
      Solid.box(m - half - post, z - 0.2, m - half, z - 0.02, 0, h),
    for (final (key, x) in p.entryPairs)
      Solid.box(
        x - half,
        z - 0.14,
        x + half,
        z - 0.06,
        0,
        h,
        door: '$prefix$key',
      ),
    if (p.porch) ...[
      Solid.box(pa, z, pc, z1, foot, 0),
      Solid.box(
        pa,
        z1,
        pc,
        z1 + BuildingPlan.porchStep,
        foot,
        -BuildingPlan.porchHeight / 2,
        steps: true,
      ),
      for (final x in [pa + 0.1, pc - 0.42])
        Solid.box(x, z1 - 0.5, x + 0.32, z1 - 0.18, 0, canopy),
    ],
    Solid.box(
      pa - 0.29,
      z,
      pc + 0.29,
      (p.porch ? z1 + 0.1 : z + 1.5) + 0.04,
      canopy,
      canopy + 0.26,
    ),
  ];
}
