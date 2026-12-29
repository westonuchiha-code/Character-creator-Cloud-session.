// Every plain item holds together: each of its parts touches, or all but
// touches, what it belongs to, in every colourway, and an open-ended part
// (a cuff, a cord, a band: a tube with no end faces) has its open rim
// against what it goes round, since looking into a rim that stands clear
// shows the background through the item.
//
// Left out: what is packed inside a clear case or a clear liquid (it is
// seen through the case, not through a gap), the clear case's own cut-outs,
// and the kinds in [_heaps] (several things lying together) and [_seen].
// It cannot tell a part that touches at one spot and gapes elsewhere: that
// still takes a look at the sheet.
//
// PARTS_ONLY=<kind> (an environment variable) checks only that one.
import 'dart:io';
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

/// The furthest apart two parts may stand and still count as touching:
/// a layer set 2 mm off its surface (docs/MODEL_RULES.md), and a hair.
const _touch = 0.0022;

/// Kinds that are several separate things on the ground.
const _heaps = {
  'bolts': 'a handful of screws and bolts',
  'coinPouch': 'coins spilled beside the pouch',
  'buckshot': 'nine loose balls',
  'brassPile': 'spent cases swept up',
  'hullPile': 'spent shells swept up',
  'bulletPile': 'loose bullets',
  'roundPile': 'loose rounds',
};

/// Kinds looked at on the sheet and found whole, with what is reported:
/// both are the Room Creator's own models.
const _seen = {
  'cassettePlayer': 'the tape stands in its bay, behind the window',
  'handheldGame': "the corner bumpers' open backs face the body",
};

typedef _Tri = (Vector3, Vector3, Vector3);

class _Part {
  final tris = <_Tri>[];

  /// The middle of each open edge, and the triangle it is an edge of.
  final rim = <(Vector3, _Tri)>[];
  var clear = false;
  final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);

  void add(_Tri t) {
    tris.add(t);
    for (final p in [t.$1, t.$2, t.$3]) {
      for (var a = 0; a < 3; a++) {
        lo[a] = math.min(lo[a], p[a]);
        hi[a] = math.max(hi[a], p[a]);
      }
    }
  }

  @override
  String toString() {
    String mm(Vector3 v) =>
        [for (var a = 0; a < 3; a++) (v[a] * 1000).round()].join(',');
    return '${tris.length} triangles from ${mm(lo)} to ${mm(hi)} mm';
  }
}

/// The parts of [m]: triangles joined by shared corners.
List<_Part> _partsOf(ItemModel m) {
  final all = <_Tri>[];
  final see = <bool>[];
  for (final q in m.pieces) {
    final g = q.mesh, r = q.rotation ?? Quaternion.identity();
    final at = Matrix4.compose(q.position, r, Vector3.all(1));
    Vector3 p(int i) => at.transformed3(
      Vector3(
        g.positions[i * 3],
        g.positions[i * 3 + 1],
        g.positions[i * 3 + 2],
      ),
    );
    for (var i = 0; i < g.indices.length; i += 3) {
      see.add(
        m.clearBody != null && q.surf == Surf.body || q.surf == Surf.liquid,
      );
      all.add((p(g.indices[i]), p(g.indices[i + 1]), p(g.indices[i + 2])));
    }
  }
  final ids = <(int, int, int), int>{};
  final root = <int>[];
  int id(Vector3 p) => ids.putIfAbsent(
    ((p.x * 1e5).round(), (p.y * 1e5).round(), (p.z * 1e5).round()),
    () {
      root.add(root.length);
      return root.length - 1;
    },
  );
  int find(int i) {
    while (root[i] != i) {
      i = root[i] = root[root[i]];
    }
    return i;
  }

  final corners = [for (final t in all) (id(t.$1), id(t.$2), id(t.$3))];
  final edges = <(int, int), int>{};
  for (final (a, b, c) in corners) {
    root[find(a)] = find(b);
    root[find(b)] = find(c);
    for (final (i, j) in [(a, b), (b, c), (c, a)]) {
      if (i != j) edges.update((i, j), (n) => n + 1, ifAbsent: () => 1);
    }
  }
  final parts = <int, _Part>{};
  for (final (k, t) in all.indexed) {
    final (a, b, c) = corners[k];
    final part = parts.putIfAbsent(find(a), _Part.new)..add(t);
    if (see[k]) part.clear = true;
    // (An edge with no triangle on its other side is a rim.)
    for (final (i, j, p, q) in [
      (a, b, t.$1, t.$2),
      (b, c, t.$2, t.$3),
      (c, a, t.$3, t.$1),
    ]) {
      if (i != j && !edges.containsKey((j, i))) part.rim.add(((p + q) / 2, t));
    }
  }
  return parts.values.toList();
}

double _toTri(Vector3 p, _Tri t) {
  final (a, b, c) = t;
  double seg(Vector3 u, Vector3 v) {
    final d = v - u, l = d.dot(d);
    final k = l < 1e-18 ? 0.0 : ((p - u).dot(d) / l).clamp(0.0, 1.0);
    return (p - (u + d * k)).length;
  }

  final n = (b - a).cross(c - a), l = n.length;
  if (l > 1e-14) {
    n.scale(1 / l);
    final q = p - n * (p - a).dot(n);
    if ((b - a).cross(q - a).dot(n) >= 0 &&
        (c - b).cross(q - b).dot(n) >= 0 &&
        (a - c).cross(q - c).dot(n) >= 0) {
      return (p - a).dot(n).abs();
    }
  }
  return math.min(seg(a, b), math.min(seg(b, c), seg(c, a)));
}

bool _near(Vector3 p, _Part q) {
  for (var a = 0; a < 3; a++) {
    if (p[a] < q.lo[a] - _touch || p[a] > q.hi[a] + _touch) return false;
  }
  return q.tris.any((t) => _toTri(p, t) <= _touch);
}

/// Whether [a] and [b] touch (points along [a]'s edges on [b], or [b]'s
/// on [a]).
bool _meet(_Part a, _Part b) {
  for (var k = 0; k < 3; k++) {
    if (a.lo[k] > b.hi[k] + _touch || b.lo[k] > a.hi[k] + _touch) return false;
  }
  bool on(_Part p, _Part q) {
    for (final (x, y, z) in p.tris) {
      for (final (u, v) in [(x, y), (y, z), (z, x)]) {
        for (var i = 0; i < 6; i++) {
          if (_near(u + (v - u) * (i / 6), q)) return true;
        }
      }
    }
    return false;
  }

  return on(a, b) || on(b, a);
}

/// What is loose in [m]: parts that touch nothing the rest stands on, and
/// open rims standing clear.
List<String> looseIn(ItemModel m) {
  final parts = _partsOf(m), out = <String>[];
  final joined = {0};
  final next = [0];
  while (next.isNotEmpty) {
    final i = next.removeLast();
    for (var j = 0; j < parts.length; j++) {
      if (!joined.contains(j) && _meet(parts[i], parts[j])) {
        joined.add(j);
        next.add(j);
      }
    }
  }
  // (Inside a clear part: its box within that part's.)
  bool cased(_Part p) => parts.any(
    (q) =>
        q.clear &&
        !identical(p, q) &&
        [0, 1, 2].every(
          (a) => p.lo[a] >= q.lo[a] - _touch && p.hi[a] <= q.hi[a] + _touch,
        ),
  );
  for (final (i, p) in parts.indexed) {
    if (cased(p)) continue;
    if (!joined.contains(i)) out.add('loose: $p');
    if (p.clear) continue;
    // (Shut by another part, or by its own next face where the two are
    // cut unalike along the edge.)
    final clear = [
      for (final (r, own) in p.rim)
        if (!parts.any(
          (q) => identical(p, q)
              ? q.tris.any((t) => !identical(t, own) && _toTri(r, t) <= 5e-5)
              : _near(r, q),
        ))
          r,
    ];
    if (clear.isNotEmpty) {
      out.add('open rim (${clear.length} of ${p.rim.length} edges): $p');
    }
  }
  return out;
}

void main() {
  test("every plain item's parts hold together, in every colourway", () {
    final only = Platform.environment['PARTS_ONLY'];
    expect(
      const bool.hasEnvironment('PARTS_ONLY'),
      isFalse,
      reason: 'PARTS_ONLY goes before "flutter test", not in --dart-define',
    );
    if (only != null) expect(plainKind(only), isNotNull);
    final bad = <String>[];
    for (final k in plainKinds) {
      if (only != null && k.id != only) continue;
      if (_heaps.containsKey(k.id)) continue;
      if (_seen.containsKey(k.id) && only == null) continue;
      for (final w in k.ways) {
        final m = buildItemModel(
          ItemKit.repair(
            GameItemDesign(
              name: k.id,
              family: k.family,
              parts: {
                '${k.family}Kind': k.id,
                '${k.family}Way': '${k.id}.${w.id}',
              },
            ),
          ),
        );
        for (final l in looseIn(m)) {
          bad.add('${k.id} ${w.id}: $l');
        }
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });
}
