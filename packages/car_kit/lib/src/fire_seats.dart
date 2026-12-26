/// Where fires sit on a car (its .glb's `extras.fire`, EXPORTS.md, Cars:
/// Fire seats): named seats in vfx_kit's fire-rig seat space, each read
/// from the finished file itself (its nodes' bounds and its extras), so
/// a game lays a fire rig (vfx_kit fire_rig.dart) on a car without
/// working out where its bonnet, dash, tank or windows are.
///
/// A seat: its middle (`origin`) and its axes (`x` along it to the
/// right, `y` out of it, `z` forward along a panel or outward from an
/// opening), all in the file's axes (nose +Z, right side -X, metres),
/// and its size (`width` along x, `length` along z) to build the rig at.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Vector3;

/// The file's node tree as written: each node's name, translation,
/// mesh positions (the file's axes) and children.
class FireSeatTree {
  FireSeatTree(
    this.names,
    this.translations,
    this.positions,
    this.children,
    this.roots,
  );
  final List<String> names;
  final List<List<double>?> translations;
  final List<Float32List?> positions;
  final List<List<int>> children;
  final List<int> roots;

  void _walk(List<String> of, void Function(Vector3 v) take) {
    void walk(int i, Vector3 parent, bool inside) {
      final t = translations[i];
      final at = t == null ? parent : parent + Vector3(t[0], t[1], t[2]);
      final mine = inside || of.contains(names[i]);
      final p = positions[i];
      if (mine && p != null) {
        for (var k = 0; k + 2 < p.length; k += 3) {
          take(Vector3(p[k] + at.x, p[k + 1] + at.y, p[k + 2] + at.z));
        }
      }
      for (final c in children[i]) {
        walk(c, at, mine);
      }
    }

    for (final r in roots) {
      walk(r, Vector3.zero(), false);
    }
  }

  /// The bounds of every node called one of [of] (shown or not, with
  /// everything under it), or null when the file has none.
  (Vector3, Vector3)? box(List<String> of) {
    Vector3? lo, hi;
    _walk(of, (v) {
      if (lo == null) {
        lo = v.clone();
        hi = v.clone();
        return;
      }
      lo!.setValues(
        math.min(lo!.x, v.x),
        math.min(lo!.y, v.y),
        math.min(lo!.z, v.z),
      );
      hi!.setValues(
        math.max(hi!.x, v.x),
        math.max(hi!.y, v.y),
        math.max(hi!.z, v.z),
      );
    });
    return lo == null ? null : (lo!, hi!);
  }

  /// Every vertex of the nodes called one of [of].
  List<Vector3> points(List<String> of) {
    final out = <Vector3>[];
    _walk(of, out.add);
    return out;
  }
}

class _Box {
  _Box(this.min, this.max);
  final Vector3 min, max;
  Vector3 get mid => (min + max) * 0.5;
  double get w => max.x - min.x;
  double get h => max.y - min.y;
  double get l => max.z - min.z;
}

/// The windows a fire can come out of (`glass.*` nodes), in order.
const carFireWindows = [
  'glass.windscreen',
  'glass.door.right',
  'glass.door.left',
  'glass.quarter.right',
  'glass.quarter.left',
  'glass.hatch',
];

/// How deep each line seat's space runs behind its opening (m): what to
/// build its `fireRigLine` at (`depth`).
const carFireDepths = {
  'engineEscape': 0.4,
  'front': 0.25,
  'window': 0.45,
  'arch': 0.2,
};

final _up = Vector3(0, 1, 0);

// (Not rounded: the seats are exactly where the review sheets found them,
// so a fire laid from the file is the one approved, pixel for pixel.)
double _r(double v) => v;
List<double> _v(Vector3 v) => [_r(v.x), _r(v.y), _r(v.z)];

Map<String, Object?> _seat(
  String rig,
  Vector3 origin,
  Vector3 x,
  Vector3 y,
  Vector3 z, {
  double? width,
  double? length,
  double? depth,
  Map<String, Object?> more = const {},
}) => {
  'rig': rig,
  'origin': _v(origin),
  'x': _v(x),
  'y': _v(y),
  'z': _v(z),
  if (width != null) 'width': _r(width),
  if (length != null) 'length': _r(length),
  'depth': ?depth,
  ...more,
};

/// The fire seats of a car file: [tree] its nodes, [extras] its extras
/// (`bounds`, `bay`, `tyres`, `gameData`, `cabin`), as written.
Map<String, Object?> carFireSeats(
  FireSeatTree tree,
  Map<String, Object?> extras,
) {
  _Box? box(List<String> names) => switch (tree.box(names)) {
    (final lo, final hi) => _Box(lo, hi),
    null => null,
  };
  Vector3 v3(Object? l) {
    final n = (l as List).cast<num>();
    return Vector3(n[0].toDouble(), n[1].toDouble(), n[2].toDouble());
  }

  final bounds = extras['bounds'] as Map;
  final b = _Box(v3(bounds['min']), v3(bounds['max']));
  final coverId = (extras['bay'] as Map?)?['shownWhenOpen'] as String?;
  final bayId = (extras['bay'] as Map?)?['node'] as String?;
  final cover = coverId == null ? null : box([coverId]);
  final bay = bayId == null ? null : box([bayId]);
  final wheels = ((extras['tyres'] as Map)['wheels'] as Map)
      .cast<String, Map>();

  // ---- the engine: the panel over it (its middle, sloped from its back
  // edge to its front edge).
  final c = cover ?? bay ?? b;
  final pts = coverId == null ? <Vector3>[] : tree.points([coverId]);
  double edge(bool front) {
    final ys = [
      for (final p in pts)
        if (front ? p.z > c.max.z - c.l * 0.2 : p.z < c.min.z + c.l * 0.2) p.y,
    ]..sort();
    // (The panel's skin, not the lip folded under it.)
    return ys.isEmpty ? c.max.y : ys[(ys.length * 0.8).floor()];
  }

  final yf = edge(true), yb = edge(false);
  final fwd = Vector3(0, yf - yb, c.l * 0.8).normalized();
  final right = Vector3(1, 0, 0);
  // Shut in under the roof (a cab-over van): what covers it lies under
  // the node `roof`.
  final roof = box(['roof']);
  final covered = cover ?? bay;
  final underRoof =
      covered != null &&
      roof != null &&
      covered.mid.z > roof.min.z &&
      covered.mid.z < roof.max.z &&
      covered.max.y < roof.min.y;
  // (Then it escapes along the foot of the body either side of it.)
  Map<String, Object?> sill(int side, double z0, double z1) {
    final s = box(['sill.right', 'sill.left']);
    final y =
        s?.min.y ??
        v3((wheels['front.right'] ?? wheels.values.first)['hub']).y * 0.6;
    return _seat(
      'line',
      Vector3(side < 0 ? b.min.x + 0.03 : b.max.x - 0.03, y, (z0 + z1) / 2),
      Vector3(0, 0, 1),
      _up,
      Vector3(side.toDouble(), 0, 0),
      width: (z1 - z0).abs(),
      depth: carFireDepths['engineEscape'],
      more: {'side': side < 0 ? 'right' : 'left'},
    );
  }

  final engine = _seat(
    'panel',
    Vector3(c.mid.x, (yf + yb) / 2, c.mid.z),
    right,
    fwd.cross(right).normalized(),
    fwd,
    width: c.w * 0.92,
    length: c.l * 0.92,
    more: {
      'underRoof': underRoof,
      if (underRoof)
        'escape': [
          for (final side in [-1, 1])
            sill(side, c.min.z - 0.15, c.max.z + 0.15),
        ],
    },
  );

  // ---- the dash, low down in the middle: where wiring burns.
  final d = box(['dash']) ?? b;
  final dash = _seat(
    'point',
    Vector3(d.mid.x, d.min.y + d.h * 0.35, d.mid.z),
    Vector3(1, 0, 0),
    _up,
    Vector3(0, 0, 1),
  );

  // ---- the front: along the foot of the grille, outward.
  final g = box(['grille']);
  final front = _seat(
    'line',
    g == null
        ? Vector3(0, b.h * 0.3, b.max.z)
        : Vector3(g.mid.x, g.min.y, g.max.z),
    Vector3(1, 0, 0),
    _up,
    Vector3(0, 0, 1),
    width: g?.w ?? 0.6,
    depth: carFireDepths['front'],
  );

  // ---- the tank: a leak at the edge of the body on its right side
  // pointing out, or at the back pointing back (a little up).
  Map<String, Object?> tank({required bool back}) {
    final t = box(['chassis.tank']) ?? b;
    final z = (back ? Vector3(0, 0.22, -1) : Vector3(-1, 0.22, 0)).normalized();
    final x = _up.cross(z).normalized();
    return _seat(
      'jet',
      back
          ? Vector3(t.mid.x, t.mid.y, b.min.z + 0.06)
          : Vector3(b.min.x + 0.06, t.mid.y, t.mid.z),
      x,
      z.cross(x).normalized(),
      z,
      more: {'dir': _v(z)},
    );
  }

  // ---- the cabin floor, between the front seats' hips.
  final seats = ((extras['gameData'] as Map)['seats'] as List).cast<Map>();
  final hips = [
    for (final s in seats)
      if (s['row'] == 0) v3(s['hip']),
  ];
  var mid = Vector3.zero();
  for (final h in hips) {
    mid += h;
  }
  if (hips.isNotEmpty) mid = mid / hips.length.toDouble();
  final cabin = extras['cabin'] as Map;
  final floor = _seat(
    'point',
    Vector3(mid.x, (cabin['floorY'] as num).toDouble(), mid.z),
    Vector3(1, 0, 0),
    _up,
    Vector3(0, 0, 1),
    width: (cabin['sideHalfWidth'] as num).toDouble() * 2,
  );

  // ---- each window (a `glass.*` node): along its bottom edge, outward
  // from the cabin.
  Map<String, Object?>? window(String glass) {
    final g = box([glass]);
    if (g == null) return null;
    if (g.w > g.l) {
      // (Across the car: the windscreen or the back window; its foot is
      // its outer end.)
      final out = g.mid.z > 0 ? 1.0 : -1.0;
      return _seat(
        'line',
        Vector3(
          g.mid.x,
          g.min.y + 0.03,
          out > 0 ? g.max.z - 0.05 : g.min.z + 0.05,
        ),
        Vector3(1, 0, 0),
        _up,
        Vector3(0, 0, out),
        width: g.w * 0.85,
        length: g.h,
        depth: carFireDepths['window'],
      );
    }
    final out = g.mid.x > b.mid.x ? 1.0 : -1.0;
    return _seat(
      'line',
      Vector3(out > 0 ? g.max.x : g.min.x, g.min.y + 0.03, g.mid.z),
      Vector3(0, 0, 1),
      _up,
      Vector3(out, 0, 0),
      width: g.l * 0.85,
      length: g.h,
      depth: carFireDepths['window'],
    );
  }

  // ---- each wheel arch: over the top of its tyre.
  Map<String, Object?> arch(String wheel) {
    final hub = v3(wheels[wheel]!['hub']);
    final radius = ((wheels[wheel]!['radius'] as Map)['good'] as num)
        .toDouble();
    final side = hub.x < 0 ? -1.0 : 1.0;
    return _seat(
      'line',
      Vector3(hub.x + side * 0.1, hub.y + radius * 0.85, hub.z),
      Vector3(0, 0, 1),
      _up,
      Vector3(side, 0, 0),
      width: radius * 1.8,
      depth: carFireDepths['arch'],
    );
  }

  return {
    'space':
        'each seat: origin, and axes x (along it, to the right), y (out '
        'of it, up) and z (forward along a panel, outward from an '
        'opening), in the file\'s axes; a vfx_kit fire rig\'s card at '
        '(a, b, c) stands at origin + x*a + y*b + z*c',
    'rigs':
        'rig names the fire-rig family to build: panel (fireRigPanel at '
        'width, length), line (fireRigLine at width, depth), point '
        '(fireRigPoint), jet (fireRigJet, pointing along dir = z)',
    'seats': {
      'engine': engine,
      'dash': dash,
      'front': front,
      'tankSide': tank(back: false),
      'tankBack': tank(back: true),
      'cabinFloor': floor,
      'windows': {for (final w in carFireWindows) w: ?window(w)},
      'arches': {for (final w in wheels.keys) w: arch(w)},
    },
  };
}
