import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'body.dart';
import 'mesh.dart';
import 'spec.dart';

/// Where trousers meet shoes. The renderer sorts triangles and has no
/// depth buffer, so a hem that passes through a shoe shows as shards of
/// one poking out of the other, worst when the ankle bends. Here the
/// cloth is laid over the shoe instead: a point of a trouser leg that
/// would be inside the shoe moves out round it (a hem wrapping the heel)
/// or up onto it (the break over the instep, the cloth above it stacking
/// up), and what lies on the shoe moves with the foot.

/// The left shoe of a character as it is built (its solid form).
class ShoeForm {
  ShoeForm._(this._p, this._dark, this._samples, this._top);

  static final _made = Expando<ShoeForm>();

  /// The shoe [s] wears.
  factory ShoeForm.of(FacetSpec s) => _made[s] ??= ShoeForm._build(s);

  factory ShoeForm._build(FacetSpec s) {
    final b = FacetBuilder(Tex.page.toDouble());
    buildShoeShape(b, s, 1);
    final m = b.build().mesh;
    final p = Float32List(m.indices.length * 3);
    final dark = <bool>[];
    final samples = <Vector3>[];
    for (var t = 0; t + 2 < m.indices.length; t += 3) {
      final q = <Vector3>[];
      var flat = true;
      for (var k = 0; k < 3; k++) {
        final i = m.indices[t + k];
        p
          ..[(t + k) * 3] = m.positions[i * 3]
          ..[(t + k) * 3 + 1] = m.positions[i * 3 + 1]
          ..[(t + k) * 3 + 2] = m.positions[i * 3 + 2];
        q.add(
          Vector3(
            m.positions[i * 3],
            m.positions[i * 3 + 1],
            m.positions[i * 3 + 2],
          ),
        );
        // (The inside of a collar is one dark texel.)
        final i0 = m.indices[t];
        flat =
            flat &&
            (m.uvs[i * 2] - m.uvs[i0 * 2]).abs() < 1e-9 &&
            (m.uvs[i * 2 + 1] - m.uvs[i0 * 2 + 1]).abs() < 1e-9;
      }
      dark.add(flat);
      // Points over the triangle, about a centimetre apart.
      final n = math.max(
        1,
        (math.max((q[1] - q[0]).length, (q[2] - q[0]).length) / 0.012).ceil(),
      );
      for (var i = 0; i <= n; i++) {
        for (var j = 0; i + j <= n; j++) {
          samples.add(q[0] + (q[1] - q[0]) * (i / n) + (q[2] - q[0]) * (j / n));
        }
      }
    }
    return ShoeForm._(p, dark, samples, s.shoeH);
  }

  final Float32List _p;
  final List<bool> _dark;
  final List<Vector3> _samples;
  final double _top;

  Vector3 _at(int corner) =>
      Vector3(_p[corner * 3], _p[corner * 3 + 1], _p[corner * 3 + 2]);

  /// Where the ray from [o] along [d] meets each triangle: (how far,
  /// which triangle).
  Iterable<(double, int)> _hits(Vector3 o, Vector3 d) sync* {
    for (var t = 0; t < _dark.length; t++) {
      final a = _at(t * 3), e1 = _at(t * 3 + 1) - a, e2 = _at(t * 3 + 2) - a;
      final h = d.cross(e2);
      final det = e1.dot(h);
      if (det.abs() < 1e-12) continue;
      final s = o - a;
      final u = s.dot(h) / det;
      if (u < -1e-6 || u > 1 + 1e-6) continue;
      final q = s.cross(e1);
      final v = d.dot(q) / det;
      if (v < -1e-6 || u + v > 1 + 1e-6) continue;
      yield (e2.dot(q) / det, t);
    }
  }

  /// Whether [v] is within the shoe's opening seen from above (a leg
  /// going into its collar, at any height).
  bool inOpening(Vector3 v) {
    for (final (_, t) in _hits(Vector3(v.x, -1, v.z), Vector3(0, 1, 0))) {
      if (_dark[t] && _at(t * 3).y >= _top - 0.002) return true;
    }
    return false;
  }

  /// Whether [v] is in the opening or close round it ([axisX]: where the
  /// ankle is): of a ring that fills the collar.
  bool fills(Vector3 v, double axisX) =>
      inOpening(v) ||
      inOpening(Vector3(axisX + (v.x - axisX) * 0.75, v.y, v.z * 0.75));

  /// How far the shoe goes on over [v]: the distance up to its surface,
  /// or null if nothing of it is above.
  double? above(Vector3 v) {
    double? best;
    for (final (d, _) in _hits(v, Vector3(0, 1, 0))) {
      if (d > 1e-6 && (best == null || d < best)) best = d;
    }
    return best;
  }

  /// The height of the shoe's top over the place of [v] (seen from
  /// above), or null beside it.
  double? topAt(Vector3 v) {
    double? best;
    for (final (d, _) in _hits(Vector3(v.x, -1, v.z), Vector3(0, 1, 0))) {
      if (best == null || d - 1 > best) best = d - 1;
    }
    return best;
  }

  /// The edge of the shoe's opening, round its middle: (which way, how
  /// high). Empty: a shoe without a collar.
  late final List<(double, double)> _rim = () {
    final edge = [
      for (var t = 0; t < _dark.length; t++)
        if (_dark[t] && _at(t * 3).y >= _top - 0.002)
          for (var k = 0; k < 3; k++) _at(t * 3 + k),
    ];
    final c = Vector3.zero();
    for (final p in edge) {
      c.add(p / edge.length.toDouble());
    }
    _middle = c;
    return [for (final p in edge) (math.atan2(p.x - c.x, p.z - c.z), p.y)]
      ..sort((a, b) => a.$1.compareTo(b.$1));
  }();
  Vector3 _middle = Vector3.zero();

  /// The highest the rim of the shoe's collar is, or null without one.
  double? get rimTop =>
      _rim.isEmpty ? null : _rim.map((r) => r.$2).reduce(math.max);

  /// How high the rim of the shoe's collar is on the side of [v] (a tongue
  /// stands higher than its sides), or null without one.
  double? rimAt(Vector3 v) {
    if (_rim.isEmpty) return null;
    final a = math.atan2(v.x - _middle.x, v.z - _middle.z);
    final after = _rim.indexWhere((r) => r.$1 >= a);
    final (a0, h0) = after > 0 ? _rim[after - 1] : _rim.last;
    final (a1, h1) = after < 0 ? _rim.first : _rim[after];
    final span = (a1 - a0) % (2 * math.pi);
    if (span < 1e-9) return h1;
    return h0 + (h1 - h0) * ((a - a0) % (2 * math.pi)) / span;
  }

  /// How far the shoe goes on from [v] along [dir] (level, a unit long),
  /// or null if nothing of it is that way.
  double? beyond(Vector3 v, Vector3 dir) {
    double? best;
    for (final (d, _) in _hits(v, dir)) {
      if (d > 1e-6 && (best == null || d > best)) best = d;
    }
    return best;
  }

  /// The shoe's box: its lowest, furthest back and innermost corner and
  /// its highest, furthest forward and outermost (rest pose, the left
  /// shoe; +Z its toe).
  (Vector3, Vector3) get box {
    final lo = Vector3.all(double.infinity);
    final hi = Vector3.all(-double.infinity);
    for (final q in _samples) {
      Vector3.min(lo, q, lo);
      Vector3.max(hi, q, hi);
    }
    return (lo, hi);
  }

  /// The distance from [v] to the shoe's surface.
  double distance(Vector3 v) {
    var best = double.infinity;
    for (final q in _samples) {
      final d = (q - v).length2;
      if (d < best) best = d;
    }
    return math.sqrt(best);
  }
}

/// How far a point may move sideways out of a shoe (more than this and
/// it goes up onto the shoe instead), and how far off it then stays.
const _reach = 0.034, _clear = 0.005;

/// How much a ring's points follow the foot before it counts as lying on
/// the shoe (and is drawn over it).
const hemOnShoe = 0.3;

/// How far in front of where it is a hem on a shoe is sorted (metres, for
/// a head 0.265 high): it wins over the shoe it lies on, and loses to
/// what is well in front of it (the toe, the other foot).
const hemBias = 0.05;

/// How much the rim of a low shoe's collar goes with the shin instead of
/// the foot, and of a tall one's (a high-top, a boot: its shaft is laced
/// round the shin).
const _lowGive = 0.5, _tallGive = 0.92;

/// How much of a shoe's collar at the height [y], and of the leg in it,
/// goes with the shin instead of the foot: none at the ankle, most at the
/// rim. A tall collar gives nearly all the way and soon above the ankle:
/// swung with the foot, a rim that high would carry the shin with it, a
/// second knee half way down the leg. Above the rim the leg is out of the
/// shoe and soon all the shin's.
double collarGiveAt(FacetSpec s, double y) {
  final high = math.max(0.02, s.shoeH - s.ankleY);
  final up = ((y - s.ankleY) / high).clamp(0.0, 1.0);
  final t = ((high / (s.kneeY - s.ankleY) - 0.12) / 0.2).clamp(0.0, 1.0);
  final tall = t * t * (3 - 2 * t);
  final soon = 1 - (1 - up) * (1 - up);
  final give = _lowGive * up * (1 - tall) + _tallGive * soon * tall;
  final out = ((y - s.shoeH) / (collarOut * high)).clamp(0.0, 1.0);
  return give + (1 - give) * out * out * (3 - 2 * out);
}

/// The widest ring that still goes into a collar (a cuff, a sock), as a
/// part of half the foot's width; wider is a hem.
const narrowLeg = 0.93;

/// Where a trouser leg's cloth lies on the foot instead of the shin: no
/// higher up the leg than this (1: the knee, 2: the ankle).
const drapeFrom = 1.4;

/// Where a wide hem counts as the end of full-length trousers (1: the
/// knee, 2: the ankle): from here down it comes onto the shoe.
const shortHemFrom = 1.7;

/// How far a wide hem may hang over its shoe and still be brought down
/// onto it, as a part of the shin (knee to ankle).
const shortHemDrop = 0.3;

/// A wide trouser hem that ends above the shoe (cut to the ankle of a
/// low shoe and worn with a higher or chunkier one) shows the air under
/// it: its points over the shoe come down onto the shoe's top (a break
/// over the instep), those beside it down as far as those did. Capri
/// and other short legs end too high up to count; a cuff or a narrow
/// leg goes into the collar instead.
void _lowerShortHem(
  FacetSpec s,
  ShoeForm form,
  List<double> ts,
  List<List<Vector3>> rings,
  double Function(int) across,
) {
  // The hem: the widest of the last rings (the one just after it, if
  // narrower, is its inside and goes with it).
  var last = 0;
  for (var i = 0; i < rings.length; i++) {
    if (ts[i] >= ts[last]) last = i;
  }
  var hem = last;
  final ends = <int>[];
  for (var i = 0; i < rings.length; i++) {
    if (ts[last] - ts[i] > 0.05) continue;
    ends.add(i);
    if (across(i) > across(hem)) hem = i;
  }
  if (ts[hem] < shortHemFrom) return;
  if (math.sqrt(across(hem)) / 2 <= narrowLeg * s.footW / 2) return;
  final most = shortHemDrop * (s.kneeY - s.ankleY);
  final r = rings[hem];
  final was = [for (final v in r) v.clone()];
  final drops = <double>[];
  final over = List.filled(r.length, false);
  for (var k = 0; k < r.length; k++) {
    final top = form.topAt(r[k]);
    if (top == null) continue;
    over[k] = true;
    final d = r[k].y - (top + _clear);
    if (d <= 0 || d > most) continue;
    drops.add(d);
    r[k] = Vector3(r[k].x, top + _clear, r[k].z);
  }
  if (drops.isEmpty) return;
  final mean = drops.reduce((a, b) => a + b) / drops.length;
  for (var k = 0; k < r.length; k++) {
    if (over[k]) continue;
    final y = math.max(r[k].y - mean, s.soleH * 0.5);
    r[k] = Vector3(r[k].x, math.min(r[k].y, y), r[k].z);
  }
  // Its inside comes down with it.
  for (final i in ends) {
    if (i == hem) continue;
    for (var k = 0; k < r.length; k++) {
      rings[i][k] = rings[i][k] + Vector3(0, r[k].y - was[k].y, 0);
    }
  }
}

/// The widest the end of a leg deep in a shaft is, as a part of half the
/// foot's width: a thicker one came out through the shoe's sides under
/// the shaft's waist (a kid's thick shin, standing or kneeling).
const _footInShaft = 0.47;

/// How far up the shin (1: the knee, 2: the ankle) a shoe reaches for a
/// leg to be drawn in inside it: to the thick of the shin.
const _tallShaft = 1.5;

/// The end of the body's own leg (bare, or in tights) deep inside a tall
/// shaft, out of sight: drawn in to fit the foot ([_footInShaft]).
void _drawInFoot(FacetSpec s, List<double> ts, List<List<Vector3>> rings) {
  if (!s.bareShin) return;
  final top = 2 - (s.shoeH - s.ankleY) / (s.kneeY - s.ankleY);
  if (top > _tallShaft) return;
  final deep = (s.soleH + s.shoeH) / 2;
  final most = _footInShaft * s.footW / 2;
  for (final (i, ring) in rings.indexed) {
    if (ts[i] < drapeFrom || ring.any((p) => p.y > deep)) continue;
    final wide = (ring[0] - ring[ring.length ~/ 2]).length / 2;
    if (wide <= most) continue;
    final c = ring.reduce((a, b) => a + b) / ring.length.toDouble();
    for (var k = 0; k < ring.length; k++) {
      ring[k] = c + (ring[k] - c) * (most / wide);
    }
  }
}

/// Lays the rings of a left leg of [s] (their points, at [ts] along the
/// leg) over its shoe, moving the points that would be inside it. Gives
/// how much each point follows the foot (0..1; the rest the shin).
/// [inCollar], if given, is filled with whether each ring goes into the
/// shoe's collar (a cuff, a sock, a skinny leg in a boot): those stay
/// inside the shoe and are not drawn over it.
List<List<double>> drapeOverShoe(
  FacetSpec s,
  List<double> ts,
  List<List<Vector3>> rings, {
  List<bool>? inCollar,
}) {
  final shares = [for (final r in rings) List.filled(r.length, 0.0)];
  if (rings.isEmpty) return shares;
  final form = ShoeForm.of(s);
  final n = rings.first.length;
  final axisX = s.footX;
  final was = [
    for (final r in rings) [for (final p in r) p.clone()],
  ];
  final tucked = [for (final r in rings) List.filled(r.length, false)];
  final lifted = [for (final r in rings) List.filled(r.length, false)];
  final collar = List.filled(rings.length, false);
  // The inside of a hem (a narrower ring at the same place) goes with
  // the hem, whatever it does.
  double across(int i) => (rings[i][0] - rings[i][n ~/ 2]).length2;
  for (var i = 0; i < rings.length; i++) {
    for (final j in [i - 1, i + 1]) {
      if (j < 0 || j >= rings.length || (ts[i] - ts[j]).abs() > 0.03) continue;
      if (across(i) < across(j)) tucked[i].fillRange(0, n, true);
    }
  }
  _lowerShortHem(s, form, ts, rings, across);
  _drawInFoot(s, ts, rings);
  for (var i = 0; i < rings.length; i++) {
    if (ts[i] < drapeFrom) continue;
    // (Into the collar, or filling it: a sock, a cuff, a narrow leg. All
    // of the ring, and no wider than a cuff: a wide hem that would only
    // just go into a big collar lies on the shoe instead. The body's own
    // leg, however thick, is in a shaft built round it.)
    if ((math.sqrt(across(i)) / 2 <= narrowLeg * s.footW / 2 ||
            (s.bareShin && rings[i].every((v) => v.y < s.shoeH))) &&
        rings[i].every((v) => form.fills(v, axisX))) {
      tucked[i].fillRange(0, n, true);
      collar[i] = true;
    }
    for (var k = 0; k < n; k++) {
      final v = rings[i][k];
      if (tucked[i][k]) continue;
      final up = form.above(v);
      if (up == null) continue;
      final out = Vector3(v.x - axisX, 0, v.z);
      if (out.length < 1e-6) continue;
      final dir = out.normalized();
      final side = form.beyond(v, dir);
      // (Nothing of the shoe further out: under an overhang, not in it.)
      if (side == null) continue;
      // Round the heel and the sides a hem goes out; over the instep
      // and the toe, up onto the shoe (its top, not a seam inside it).
      if (side + _clear <= _reach && v.z <= 0.03) {
        rings[i][k] = v + dir * (side + _clear);
      } else {
        rings[i][k] = Vector3(v.x, (form.topAt(v) ?? v.y + up) + _clear, v.z);
        lifted[i][k] = true;
      }
    }
  }
  for (var i = 0; i < rings.length; i++) {
    for (final j in [i - 1, i + 1]) {
      if (j < 0 || j >= rings.length || (ts[i] - ts[j]).abs() > 0.03) continue;
      for (var k = 0; k < n; k++) {
        if (!tucked[i][k] || tucked[j][k]) continue;
        rings[i][k] = was[i][k] + (rings[j][k] - was[j][k]);
      }
    }
  }
  // Cloth pushed up stacks: what is above it keeps part of its distance.
  for (var k = 0; k < n; k++) {
    for (var i = rings.length - 1; i > 0; i--) {
      if (ts[i - 1] < drapeFrom) break;
      final gap = was[i - 1][k].y - was[i][k].y;
      if (gap <= 0) continue;
      final least = rings[i][k].y + gap * 0.4;
      if (rings[i - 1][k].y < least) {
        final p = rings[i - 1][k];
        rings[i - 1][k] = Vector3(p.x, least, p.z);
      }
    }
  }
  for (var i = 0; i < rings.length; i++) {
    if (ts[i] < drapeFrom) continue;
    for (var k = 0; k < n; k++) {
      if (tucked[i][k]) continue;
      final d = form.distance(rings[i][k]);
      final f = ((d - 0.012) / 0.06).clamp(0.0, 1.0);
      shares[i][k] = 0.8 * (1 - f * f * (3 - 2 * f));
    }
  }
  for (var i = 0; i < rings.length; i++) {
    for (final j in [i - 1, i + 1]) {
      if (j < 0 || j >= rings.length || (ts[i] - ts[j]).abs() > 0.03) continue;
      for (var k = 0; k < n; k++) {
        if (tucked[i][k] && !tucked[j][k]) shares[i][k] = shares[j][k];
      }
    }
  }
  // A leg inside the collar bends with it: the collar goes with the foot
  // but for what it gives with the shin (`buildShoe`), and the leg in it
  // the same at each height, so a foot bent at the ankle does not drive
  // the collar's front through the cuff (or the cuff out through the
  // collar's back).
  for (var i = 0; i < rings.length; i++) {
    if (!collar[i]) continue;
    for (var k = 0; k < n; k++) {
      shares[i][k] = 1 - collarGiveAt(s, rings[i][k].y);
    }
  }
  if (inCollar != null) {
    inCollar
      ..clear()
      ..addAll(collar);
  }
  return shares;
}
