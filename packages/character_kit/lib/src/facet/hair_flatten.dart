/// Hair flattened under a ceiling: tall hair (spikes, a quiff, big hair)
/// pressed down against a car's roof lining, as real hair would be: what
/// stands over the scalp is squashed down towards it and bent back, by
/// as much as the ceiling over it needs; the head, face and ears, and
/// hair lower than the top of the scalp, stay as they are. Works on a
/// [FacetCharacter]'s own copy of its hair (its skin's bind corners), so
/// it can be undone ([unflattenHair]).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'character.dart' show FacetCharacter;
import 'mesh.dart' show FJ, FacetMesh;

/// The hair's corners before it was flattened, per skin.
final _before = Expando<Float32List>('hair before flattening');

/// How far back the hair bends for every metre it is pressed down.
const hairBend = 0.6;

/// How thick flattened hair stays over the scalp (metres): planned for
/// ([flatHair]), and at the very least where the ceiling asks for it.
const flatHair = 0.005, flatHairLeast = 0.002;

Iterable<Node> _skins(FacetCharacter who, Set<String> parts) sync* {
  final stack = [who.root];
  while (stack.isNotEmpty) {
    final n = stack.removeLast();
    if (n.skin != null && parts.contains(n.name.replaceFirst('skin:', ''))) {
      yield n;
    }
    stack.addAll(n.children);
  }
}

/// A part's corners (x, y, z each, standing), joints and weights.
typedef _Part = ({Float32List p, Uint16List j, Float32List w});

_Part _ofSkin(Skin s) => (p: s.bindPositions, j: s.jointIndices, w: s.weights);

/// How much of corner [v] of [s] moves with the head (0 to 1).
double _onHead(_Part s, int v) {
  var head = 0.0;
  for (var k = 0; k < 4; k++) {
    if (s.j[v * 4 + k] == FJ.head) head += s.w[v * 4 + k];
  }
  return head;
}

/// Flattens [who]'s hair under [ceiling]: the highest it may reach
/// (y, in the character's own standing space: metres up from the feet)
/// at each z (ahead). Hair already under it is left alone. Where walls
/// are given, hair is kept in front of [back] (the least z it may reach
/// at each height y) and between [sides] (the least and most x): what
/// pokes past them is pressed in towards the head, flat against them.
/// Returns whether any was flattened. Undoes an earlier flattening
/// first.
bool flattenHair(
  FacetCharacter who,
  double Function(double z) ceiling, {
  double Function(double y)? back,
  (double, double)? sides,
}) {
  unflattenHair(who);
  final hair = _skins(who, const {'hair'}).map((n) => n.skin!).toList();
  final before = [for (final s in hair) Float32List.fromList(s.bindPositions)];
  final done = _flatten(
    [
      for (final n in _skins(who, const {'head', 'skull'})) _ofSkin(n.skin!),
    ],
    [for (final s in hair) _ofSkin(s)],
    ceiling,
    back,
    sides,
  );
  if (done) {
    for (final (k, s) in hair.indexed) {
      _before[s] = before[k];
    }
  }
  return done;
}

/// [parts]' hair (the 'hair' part's corners, standing) flattened as
/// [flattenHair] flattens a character's: a copy, or null where none of
/// it needs to be. For exports (`exportFacetGlb`'s hair variants).
Float32List? flattenedHair(
  Map<String, FacetMesh> parts,
  double Function(double z) ceiling, {
  double Function(double y)? back,
  (double, double)? sides,
}) {
  final h = parts['hair'];
  if (h == null) return null;
  final copy = Float32List.fromList(h.mesh.positions);
  _Part of(FacetMesh m) => (p: m.mesh.positions, j: m.joints, w: m.weights);
  final done = _flatten(
    [
      for (final k in const ['head', 'skull'])
        if (parts[k] case final m?) of(m),
    ],
    [(p: copy, j: h.joints, w: h.weights)],
    ceiling,
    back,
    sides,
  );
  return done ? copy : null;
}

bool _flatten(
  List<_Part> head,
  List<_Part> hair,
  double Function(double z) ceiling,
  double Function(double y)? back,
  (double, double)? sides,
) {
  bool inside(double x, double y, double z) =>
      y <= ceiling(z) + 1e-6 &&
      (back == null || z >= back(y) - 1e-6) &&
      (sides == null || (x >= sides.$1 - 1e-6 && x <= sides.$2 + 1e-6));
  // The scalp seen from the side: its top in 1 cm steps along z. Hair
  // is pressed down onto it, never into it.
  const step = 0.01;
  final scalp = <int, double>{};
  final skull = <double>[];
  for (final s in head) {
    final p = s.p;
    for (var v = 0; v < p.length ~/ 3; v++) {
      if (_onHead(s, v) < 0.5) continue;
      final k = (p[v * 3 + 2] / step).round();
      scalp[k] = math.max(scalp[k] ?? double.negativeInfinity, p[v * 3 + 1]);
      skull.addAll([p[v * 3], p[v * 3 + 1], p[v * 3 + 2]]);
    }
  }
  if (scalp.isEmpty) return false;
  final low = scalp.values.reduce(math.min);
  final first = scalp.keys.reduce(math.min), last = scalp.keys.reduce(math.max);
  double scalpAt(double z) {
    // (Hair standing out past the back or the front of the head is
    // pressed towards the scalp's edge there, not down the neck.)
    final k = (z / step).round().clamp(first + 1, last - 1);
    return math.max(
      scalp[k - 1] ?? low,
      math.max(scalp[k] ?? low, scalp[k + 1] ?? low),
    );
  }

  // How tall it stands, and whether any of it is over the ceiling.
  var top = double.negativeInfinity, over = false, out = false;
  for (final s in hair) {
    final p = s.p;
    for (var v = 0; v < p.length ~/ 3; v++) {
      if (_onHead(s, v) == 0) continue;
      top = math.max(top, p[v * 3 + 1]);
      if (p[v * 3 + 1] > ceiling(p[v * 3 + 2])) over = true;
      if (!inside(p[v * 3], p[v * 3 + 1], p[v * 3 + 2])) out = true;
    }
  }
  if (!out) return false;
  if (over) _pressDown(hair, ceiling, back, scalpAt, top);
  _pressIn(hair, inside, skull);
  return true;
}

/// The roof: hair over [ceiling] squashed down towards the scalp and
/// bent back (not past [back]).
void _pressDown(
  List<_Part> hair,
  double Function(double z) ceiling,
  double Function(double y)? back,
  double Function(double z) scalpAt,
  double top,
) {
  for (final s in hair) {
    final p = s.p;
    for (var v = 0; v < p.length ~/ 3; v++) {
      final w = _onHead(s, v);
      final y = p[v * 3 + 1], z = p[v * 3 + 2];
      final base = scalpAt(z);
      if (w == 0 || y <= base || top <= base) continue;
      // Squashed towards the scalp under it by as much as the ceiling
      // needs (the same share for all of the hair at one place, so its
      // shape keeps), and bent back by as much as it went down, where
      // the ceiling behind lets it (else less, else straight down).
      (double, double) press(double bend) {
        var y1 = y, z1 = z;
        for (var i = 0; i < 3; i++) {
          final room = math.max(flatHairLeast, ceiling(z1) - base);
          y1 = base + (y - base) * math.min(1.0, room / (top - base));
          z1 = z - (y - y1) * bend;
        }
        return (y1, z1);
      }

      var (y1, z1) = press(0);
      for (final bend in const [hairBend, hairBend / 2]) {
        final (yb, zb) = press(bend);
        if (yb <= ceiling(zb) + 1e-6 && (back == null || zb >= back(yb))) {
          (y1, z1) = (yb, zb);
          break;
        }
      }
      p[v * 3 + 1] = y + (y1 - y) * w;
      p[v * 3 + 2] = z + (z1 - z) * w;
    }
  }
}

/// The walls (and what the roof left): hair still out pressed in
/// towards the middle of the head, flat against what it met, never
/// closer to the head than the scalp under it.
void _pressIn(
  List<_Part> hair,
  bool Function(double x, double y, double z) inside,
  List<double> skull,
) {
  if (skull.isEmpty) return;
  // The middle of the head.
  var lo = [9.0, 9.0, 9.0], hi = [-9.0, -9.0, -9.0];
  for (var i = 0; i < skull.length; i++) {
    lo[i % 3] = math.min(lo[i % 3], skull[i]);
    hi[i % 3] = math.max(hi[i % 3], skull[i]);
  }
  final m = [for (var k = 0; k < 3; k++) (lo[k] + hi[k]) / 2];
  // How far the scalp reaches from the middle towards (dx, dy, dz).
  double scalpReach(double dx, double dy, double dz) {
    var r = 0.0;
    for (var i = 0; i < skull.length; i += 3) {
      final ax = skull[i] - m[0], ay = skull[i + 1] - m[1];
      final az = skull[i + 2] - m[2];
      final along = ax * dx + ay * dy + az * dz;
      final d2 = ax * ax + ay * ay + az * az;
      if (along > 0 && along * along >= 0.95 * d2) r = math.max(r, along);
    }
    return r;
  }

  for (final s in hair) {
    final p = s.p;
    for (var v = 0; v < p.length ~/ 3; v++) {
      final w = _onHead(s, v);
      final x = p[v * 3], y = p[v * 3 + 1], z = p[v * 3 + 2];
      if (w == 0 || inside(x, y, z)) continue;
      final ox = x - m[0], oy = y - m[1], oz = z - m[2];
      final len = math.sqrt(ox * ox + oy * oy + oz * oz);
      if (len < 1e-6) continue;
      final least = math.min(
        1.0,
        (scalpReach(ox / len, oy / len, oz / len) + flatHairLeast) / len,
      );
      // The furthest out it stays in.
      var a = least, b = 1.0;
      for (var i = 0; i < 20; i++) {
        final t = (a + b) / 2;
        if (inside(m[0] + ox * t, m[1] + oy * t, m[2] + oz * t)) {
          a = t;
        } else {
          b = t;
        }
      }
      // (All the way, however little of it moves with the head.)
      p[v * 3] = m[0] + ox * a;
      p[v * 3 + 1] = m[1] + oy * a;
      p[v * 3 + 2] = m[2] + oz * a;
    }
  }
}

/// Puts [who]'s hair back as it was before [flattenHair].
void unflattenHair(FacetCharacter who) {
  for (final n in _skins(who, const {'hair'})) {
    final s = n.skin!, was = _before[s];
    if (was == null) continue;
    s.bindPositions.setAll(0, was);
    _before[s] = null;
  }
}
