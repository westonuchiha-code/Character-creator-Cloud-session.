/// What a gun clears: how far it turns and tilts with itself and its line
/// of fire off the car, what it runs into at rest, how far a lid with one
/// on it opens.
part of 'weapons_build.dart';

const _cell = 0.02, _cells = 256;

/// How far out the car comes, seen from above, from each side and from
/// the front: a point past any of them is clear of it.
class _Hull {
  /// A grid of cells over the whole car, [_cell] across (nothing on it is
  /// [_cell] * [_cells] long).
  static Float64List _grid() =>
      Float64List(_cells * _cells)
        ..fillRange(0, _cells * _cells, double.negativeInfinity);
  final _top = _grid(), _right = _grid(), _left = _grid(), _front = _grid();
  final _lo = Vector3.all(double.infinity);
  final _hi = Vector3.all(double.negativeInfinity);

  /// The cell of ([u], [v]): along the car or across it from its middle,
  /// up from the ground.
  static int _key(double u, double v, {double v0 = _cell * _cells / 2}) {
    final i = ((u + _cell * _cells / 2) / _cell).round();
    final j = ((v + v0) / _cell).round();
    if (i < 0 || j < 0 || i >= _cells || j >= _cells) return -1;
    return i * _cells + j;
  }

  void add(Iterable<CarPiece> pieces) {
    for (final p in pieces) {
      if (p.bay || p.ground || p.picture || p.cabin || p.engine) continue;
      final q = p.mesh.positions, ix = p.mesh.indices, o = p.position;
      for (var t = 0; t + 2 < ix.length; t += 3) {
        Vector3 v(int k) {
          final i = ix[t + k] * 3;
          return Vector3(q[i] + o.x, q[i + 1] + o.y, q[i + 2] + o.z);
        }

        final a = v(0), b = v(1), c = v(2);
        // (Points over the whole face, no further apart than a cell.)
        // (At least one step: a face can have no size at all.)
        final n = math.max(
          1,
          (math.max((b - a).length, math.max((c - a).length, (c - b).length)) /
                  (_cell * 0.8))
              .ceil(),
        );
        for (var i = 0; i <= n; i++) {
          for (var j = 0; j <= n - i; j++) {
            _point(a + (b - a) * (i / n) + (c - a) * (j / n));
          }
        }
      }
    }
  }

  void _point(Vector3 p) {
    void most(Float64List m, int k, double v) {
      if (k >= 0 && v > m[k]) m[k] = v;
    }

    most(_top, _key(p.x, p.z), p.y);
    most(p.z >= 0 ? _right : _left, _key(p.x, p.y, v0: 0), p.z.abs());
    most(_front, _key(p.z, p.y, v0: 0), p.x);
    Vector3.min(_lo, p, _lo);
    Vector3.max(_hi, p, _hi);
  }

  /// Whether ([x], [y], [z]) is outside the car, [by] off it.
  bool clear(double x, double y, double z, double by) {
    if (off(x, y, z)) return true;
    final a = _key(x, z);
    if (a < 0 || _top[a] + by < y) return true;
    final b = _key(x, y, v0: 0);
    if (b < 0 || (z >= 0 ? _right : _left)[b] + by < z.abs()) return true;
    final c = _key(z, y, v0: 0);
    return c < 0 || _front[c] + by < x;
  }

  /// Whether it is past the car's whole length, width or height.
  bool off(double x, double y, double z) =>
      x > _hi.x + 0.02 ||
      x < _lo.x - 0.02 ||
      y > _hi.y + 0.02 ||
      z > _hi.z + 0.02 ||
      z < _lo.z - 0.02;
}

List<Vector3> _points(CarPiece p, {bool middles = false}) {
  final q = p.mesh.positions, o = p.position;
  final out = <Vector3>[], seen = <int>{};
  void add(Vector3 v) {
    final k = Object.hash(
      (v.x * 100).round(),
      (v.y * 100).round(),
      (v.z * 100).round(),
    );
    if (seen.add(k)) out.add(v);
  }

  Vector3 at(int i) => Vector3(q[i * 3], q[i * 3 + 1], q[i * 3 + 2]) + o;
  for (var i = 0; i * 3 + 2 < q.length; i++) {
    add(at(i));
  }
  if (middles) {
    final ix = p.mesh.indices;
    for (var t = 0; t + 2 < ix.length; t += 3) {
      add((at(ix[t]) + at(ix[t + 1])) / 2.0);
      add((at(ix[t]) + at(ix[t + 2])) / 2.0);
    }
  }
  return out;
}

/// How far [w] turns and tilts with itself and its line of fire clear of
/// the car [m] as it is with everything shut (radians: yaw to the car's
/// left and pitch up positive; all zero: something is in its way at rest).
({(double, double) yaw, (double, double) pitch}) weaponLimits(
  CarModel m,
  MountedWeapon w,
) {
  final stem = '${w.id}.';
  final hull = _Hull()..add(m.undamaged.where((p) => !p.name.startsWith(stem)));
  final own = m.undamaged.where((p) => p.name.startsWith(stem));
  final turning = [
    for (final p in own)
      if (p.mover == '${w.id}.yaw') ..._points(p),
  ];
  final tilting = [
    for (final p in own)
      if (p.mover == '${w.id}.pitch' || p.mover == '${w.id}.spin')
        ..._points(p),
  ];
  final yawAt = w.pivots['yaw']!;
  final arm = w.pivots['pitch']! - yawAt;
  // (Everything from the pivot it turns round.)
  Float64List flat(Iterable<Vector3> of, Vector3 from) => Float64List.fromList([
    for (final p in of) ...[p.x - from.x, p.y - from.y, p.z - from.z],
  ]);
  final round = flat(turning, yawAt), up = flat(tilting, yawAt + arm);
  final shots = [for (final z in w.muzzles) (z.at - yawAt - arm, z.way)];

  // (What only turns is the same however it tilts.)
  final turned = <double, bool>{};
  bool clear(double yaw, double pitch) {
    final cy = math.cos(yaw), sy = math.sin(yaw);
    final cp = math.cos(pitch), sp = math.sin(pitch);
    final stands = turned[yaw] ??= () {
      for (var i = 0; i < round.length; i += 3) {
        final x = round[i], z = round[i + 2];
        if (!hull.clear(
          yawAt.x + x * cy + z * sy,
          yawAt.y + round[i + 1],
          yawAt.z + z * cy - x * sy,
          0.004,
        )) {
          return false;
        }
      }
      return true;
    }();
    if (!stands) return false;
    bool free(double x0, double y0, double z) {
      final x = x0 * cp - y0 * sp + arm.x, y = x0 * sp + y0 * cp + arm.y;
      return hull.clear(
        yawAt.x + x * cy + (z + arm.z) * sy,
        yawAt.y + y,
        yawAt.z + (z + arm.z) * cy - x * sy,
        0.004,
      );
    }

    for (var i = 0; i < up.length; i += 3) {
      if (!free(up[i], up[i + 1], up[i + 2])) return false;
    }
    for (final (at, way) in shots) {
      // (As far as the car could be: its length and more.)
      for (var d = 0.03; d < 4.2; d += 0.04) {
        if (!free(at.x + way.x * d, at.y + way.y * d, at.z + way.z * d)) {
          return false;
        }
      }
    }
    return true;
  }

  const deg = math.pi / 180;
  final known = <(double, double), bool>{};
  bool free(double yaw, double pitch) =>
      known[(yaw, pitch)] ??= clear(yaw * deg, pitch * deg);
  var yaws = (0.0, 0.0), pitches = (0.0, 0.0);
  if (free(0, 0)) {
    double reach(double way) {
      var out = 0.0;
      for (var a = 5.0; a <= 180; a += 5) {
        if (!free(way * a, 0)) break;
        out = a;
      }
      return out;
    }

    final left = reach(1), right = reach(-1);
    // (Tilted, it has to clear the car all along its turn: of the turns
    // it can make, the one that leaves it the most of both.)
    var best = -1.0;
    List<double> caps(double reach) => [
      reach,
      for (final c in const [120.0, 90.0, 60.0, 45.0, 30.0, 20.0, 10.0, 0.0])
        if (c < reach) c,
    ];
    for (final l in caps(left)) {
      for (final r in caps(right)) {
        final turns = [for (var a = -r; a < l; a += 10) a, l];
        double tilt(double way, double most) {
          var out = 0.0;
          for (var a = 5.0; a <= most; a += 5) {
            if (!turns.every((t) => free(t, way * a))) break;
            out = a;
          }
          return out;
        }

        // (Nothing it could tilt would make this one the most.)
        if ((l + r) * (20 + w.tiltUp) <= best) continue;
        final down = tilt(-1, 20), high = tilt(1, w.tiltUp);
        final room = (l + r) * (down + high);
        if (room <= best) continue;
        best = room;
        yaws = (-r * deg, l * deg);
        pitches = (-down * deg, high * deg);
      }
    }
  }
  return (yaw: yaws, pitch: pitches);
}

/// What of the car [m] the weapon [w] runs through at rest, by the pieces'
/// names; [open]: with everything on the car that opens open by so much
/// (0 to 1), and the weapon with it.
List<String> weaponInto(CarModel m, MountedWeapon w, {double open = 0}) {
  final stem = '${w.id}.';
  final byId = {for (final v in m.movers) v.id: v};
  CarPiece at(CarPiece p) {
    if (open == 0 || p.mover == null) return p;
    final q = Float32List.fromList(p.mesh.positions), o = p.position;
    for (var i = 0; i < q.length; i += 3) {
      var c = Vector3(q[i] + o.x, q[i + 1] + o.y, q[i + 2] + o.z);
      for (var v = byId[p.mover]; v != null; v = byId[v.on]) {
        final d = c - v.pivot, a = v.angle * open;
        c =
            v.pivot +
            d * math.cos(a) +
            v.axis.cross(d) * math.sin(a) +
            v.axis * (v.axis.dot(d) * (1 - math.cos(a))) +
            (v.slide ?? Vector3.zero()) * open;
      }
      q[i] = c.x;
      q[i + 1] = c.y;
      q[i + 2] = c.z;
    }
    return CarPiece(
      p.name,
      Mesh(
        positions: q,
        normals: p.mesh.normals,
        uvs: p.mesh.uvs,
        indices: p.mesh.indices,
      ),
      bay: p.bay,
      ground: p.ground,
      picture: p.picture,
    );
  }

  final own = [
    for (final p in m.undamaged)
      if (p.name.startsWith(stem)) at(p),
  ];
  final car = [
    for (final p in m.undamaged)
      if (!p.name.startsWith(stem)) at(p),
  ];
  List<double> box(CarPiece p) {
    final b = p.mesh.bounds, o = p.position;
    return [
      b[0] + o.x, b[1] + o.y, b[2] + o.z, //
      b[3] + o.x, b[4] + o.y, b[5] + o.z,
    ];
  }

  bool meets(List<double> a, List<double> b) =>
      a[0] < b[3] &&
      a[3] > b[0] &&
      a[1] < b[4] &&
      a[4] > b[1] &&
      a[2] < b[5] &&
      a[5] > b[2];
  Vector3 v(CarPiece p, int i) {
    final q = p.mesh.positions;
    return Vector3(q[i * 3], q[i * 3 + 1], q[i * 3 + 2]) + p.position;
  }

  /// Whether the line a to b goes through the face p q r.
  bool through(Vector3 a, Vector3 b, Vector3 p, Vector3 q, Vector3 r) {
    final d = b - a, e1 = q - p, e2 = r - p;
    final h = d.cross(e2), det = e1.dot(h);
    if (det.abs() < 1e-12) return false;
    final s = a - p, u = s.dot(h) / det;
    if (u < 0 || u > 1) return false;
    final c = s.cross(e1), w = d.dot(c) / det;
    if (w < 0 || u + w > 1) return false;
    final t = e2.dot(c) / det;
    return t > 0.001 && t < 0.999;
  }

  bool cuts(CarPiece a, CarPiece b) {
    final bb = box(b), ab = box(a);
    final ia = a.mesh.indices, ib = b.mesh.indices;
    bool near(Vector3 p, Vector3 q, List<double> o) => meets([
      math.min(p.x, q.x), math.min(p.y, q.y), math.min(p.z, q.z), //
      math.max(p.x, q.x) + 1e-9,
      math.max(p.y, q.y) + 1e-9,
      math.max(p.z, q.z) + 1e-9,
    ], o);
    final faces = [
      for (var t = 0; t + 2 < ib.length; t += 3)
        if (() {
          final p = v(b, ib[t]), q = v(b, ib[t + 1]), r = v(b, ib[t + 2]);
          return meets([
            math.min(p.x, math.min(q.x, r.x)) - 1e-9,
            math.min(p.y, math.min(q.y, r.y)) - 1e-9,
            math.min(p.z, math.min(q.z, r.z)) - 1e-9,
            math.max(p.x, math.max(q.x, r.x)) + 1e-9,
            math.max(p.y, math.max(q.y, r.y)) + 1e-9,
            math.max(p.z, math.max(q.z, r.z)) + 1e-9,
          ], ab);
        }())
          (v(b, ib[t]), v(b, ib[t + 1]), v(b, ib[t + 2])),
    ];
    if (faces.isEmpty) return false;
    for (var t = 0; t + 2 < ia.length; t += 3) {
      for (var k = 0; k < 3; k++) {
        final p = v(a, ia[t + k]), q = v(a, ia[t + (k + 1) % 3]);
        if (!near(p, q, bb)) continue;
        for (final (x, y, z) in faces) {
          if (through(p, q, x, y, z)) return true;
        }
      }
    }
    return false;
  }

  final out = <String>{};
  for (final b in car) {
    if (b.bay || b.ground || b.picture || b.mesh.vertexCount == 0) continue;
    final bb = box(b);
    for (final a in own) {
      if (!meets(box(a), bb)) continue;
      if (cuts(a, b) || cuts(b, a)) {
        out.add(b.name);
        break;
      }
    }
  }
  return out.toList();
}

/// The lid [v] opening only as far as the guns on it clear the rest of
/// the car (a gun by a windscreen would swing back into it).
CarMover _lidClear(
  CarMover v,
  List<_Rig> rigs,
  List<CarPiece> pieces,
  List<CarPiece> car,
) {
  if (v.id.startsWith('door') || v.slide != null || v.on != null) return v;
  final stems = [
    for (final r in rigs)
      if (r.on == v.id) '${r.id}.',
  ];
  if (stems.isEmpty) return v;
  final on = [
    for (final p in pieces)
      if (stems.any(p.name.startsWith)) ..._points(p, middles: true),
  ];
  final hull = _Hull()..add(car.where((p) => p.mover != v.id));
  bool clear(double a) {
    final c = math.cos(a), s = math.sin(a);
    return on.every((p) {
      final d = p - v.pivot;
      final q =
          v.pivot +
          d * c +
          v.axis.cross(d) * s +
          v.axis * (v.axis.dot(d) * (1 - c));
      return hull.clear(q.x, q.y, q.z, 0.02);
    });
  }

  var open = 0.0;
  for (var i = 1; i <= 40; i++) {
    if (!clear(v.angle * i / 40)) break;
    open = i / 40;
  }
  if (open == 1) return v;
  return CarMover(
    v.id,
    v.pivot,
    v.axis,
    v.angle * open,
    opensWith: v.opensWith,
  );
}
