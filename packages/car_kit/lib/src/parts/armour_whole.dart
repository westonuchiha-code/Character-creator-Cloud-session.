part of 'armour_build.dart';

// Whole doors, bonnets and bumpers of riveted plate: the panel's own
// outside, edge to edge, in metal (the paint under it is taken off the
// car), with bands, big rivets and what the panel needs on it.

extension _Whole on _Armour {
  /// The outside of [p] (its painted faces, those [out] takes) in plate,
  /// and what is left of the piece (null: nothing).
  (Mesh, CarPiece?) _outside(
    CarPiece p,
    bool Function(Vector3 n) out, {
    Tex tile = _plateTile,
  }) {
    const painted = [
      Atlas.sideR,
      Atlas.sideL,
      Atlas.top,
      Atlas.front,
      Atlas.back,
    ];
    final m = p.mesh;
    final mine = <int>[], rest = <int>[];
    for (var t = 0; t < m.triangleCount; t++) {
      var u = 0.0, v = 0.0;
      final n = Vector3.zero();
      for (var k = 0; k < 3; k++) {
        final i = m.indices[t * 3 + k];
        u += m.uvs[i * 2] * pageTexels / 3;
        v += m.uvs[i * 2 + 1] * pageTexels / 3;
        n.add(
          Vector3(m.normals[i * 3], m.normals[i * 3 + 1], m.normals[i * 3 + 2]),
        );
      }
      final on = painted.any(
        (r) => u >= r.x && u <= r.x + r.w && v >= r.y && v <= r.y + r.h,
      );
      (on && out(n.normalized()) ? mine : rest).add(t);
    }
    final skin = _only(m, mine);
    // One sheet of metal over it all, each way it faces.
    final b = skin.bounds;
    for (var i = 0; i < skin.vertexCount; i++) {
      final x = skin.normals[i * 3].abs(), y = skin.normals[i * 3 + 1].abs();
      final z = skin.normals[i * 3 + 2].abs();
      final (a, c) = y > x && y > z
          ? (2, 0)
          : x > z
          ? (2, 1)
          : (0, 1);
      double texel(int axis, double room) {
        final long = math.max(0.01, b[axis + 3] - b[axis]);
        return (skin.positions[i * 3 + axis] - b[axis]) *
                math.min(60, (room - 1) / long) +
            0.5;
      }

      skin.uvs[i * 2] = (tile.x + texel(a, tile.w)) / _page;
      skin.uvs[i * 2 + 1] = (tile.y + tile.h - texel(c, tile.h)) / _page;
    }
    return (
      _moved(skin, p.position),
      rest.isEmpty ? null : p.withMesh(_only(m, rest)),
    );
  }

  /// The triangles [t] of [m], as a mesh of their own.
  static Mesh _only(Mesh m, List<int> t) {
    final n = t.length * 3;
    final p = Float32List(n * 3), nn = Float32List(n * 3);
    final uv = Float32List(n * 2), c = Uint32List(n);
    for (var k = 0; k < n; k++) {
      final i = m.indices[t[k ~/ 3] * 3 + k % 3];
      for (var a = 0; a < 3; a++) {
        p[k * 3 + a] = m.positions[i * 3 + a];
        nn[k * 3 + a] = m.normals[i * 3 + a];
      }
      uv[k * 2] = m.uvs[i * 2];
      uv[k * 2 + 1] = m.uvs[i * 2 + 1];
      c[k] = m.colors?[i] ?? 0xFFFFFFFF;
    }
    final o = m.sortOffsets;
    return Mesh(
      positions: p,
      normals: nn,
      uvs: uv,
      indices: Uint32List.fromList([for (var i = 0; i < n; i++) i]),
      colors: c,
      sortOffsets: o == null
          ? null
          : Float32List.fromList([
              for (final x in t) ...o.sublist(x * 3, x * 3 + 3),
            ]),
    );
  }

  static Mesh _moved(Mesh m, Vector3 by) {
    for (var i = 0; i < m.vertexCount; i++) {
      m.positions[i * 3] += by.x;
      m.positions[i * 3 + 1] += by.y;
      m.positions[i * 3 + 2] += by.z;
    }
    return m;
  }

  static Mesh _joined(List<Mesh> all) {
    final idx = <int>[];
    var at = 0;
    for (final m in all) {
      idx.addAll([for (final i in m.indices) i + at]);
      at += m.vertexCount;
    }
    return Mesh(
      positions: Float32List.fromList([for (final m in all) ...m.positions]),
      normals: Float32List.fromList([for (final m in all) ...m.normals]),
      uvs: Float32List.fromList([for (final m in all) ...m.uvs]),
      indices: Uint32List.fromList(idx),
      colors: Uint32List.fromList([
        for (final m in all)
          ...m.colors ?? List.filled(m.vertexCount, 0xFFFFFFFF),
      ]),
      sortOffsets: Float32List.fromList([
        for (final m in all)
          ...m.sortOffsets ?? List.filled(m.triangleCount * 3, 0.0),
      ]),
    );
  }

  /// A rivet with a big domed head: a ring, then its crown.
  void _bigRivet(Facets f, Vector3 c, Vector3 n, [double r = 0.022]) {
    if (_heads.any((h) => (h - c).length < r * 2.2)) return;
    _heads.add(c);
    final s = (n.y.abs() > 0.8 ? Vector3(1, 0, 0) : Vector3(0, 1, 0))
        .cross(n)
        .normalized();
    final t = n.cross(s).normalized();
    Vector3 at(int i, double r, double h) {
      final a = i * math.pi / 3;
      return c + s * (r * math.cos(a)) + t * (r * math.sin(a)) + n * h;
    }

    for (var i = 0; i < 6; i++) {
      final way = (at(i, 1, 0) + at(i + 1, 1, 0)) / 2.0 - c;
      f
        ..face(
          [
            at(i, r, 0),
            at(i + 1, r, 0),
            at(i + 1, r * 0.72, r * 0.6),
            at(i, r * 0.72, r * 0.6),
          ],
          _boss,
          toward: way + n,
        )
        ..face(
          [
            at(i, r * 0.72, r * 0.6),
            at(i + 1, r * 0.72, r * 0.6),
            c + n * (r * 0.8),
          ],
          _boss,
          toward: n,
        );
    }
  }

  /// Big rivets along the middle of the band [s] ([up]: a band that
  /// stands), about [gap] apart.
  void _studded(Facets f, _Sheet s, {bool up = false, double gap = 0.15}) {
    final v0 = s.vs.first, v1 = s.vs.last;
    if (up) {
      final n = math.max(1, ((v1 - v0) / gap).round());
      for (var i = 0; i < n; i++) {
        final v = v0 + (v1 - v0) * (i + 0.5) / n;
        final (a, b) = s.spanAt(v);
        if (b - a < 0.05) continue;
        if (s.pointAt((a + b) / 2, v) case (final p, final n)?) {
          _bigRivet(f, p, n);
        }
      }
      return;
    }
    final v = (v0 + v1) / 2;
    final (a, b) = s.spanAt(v);
    final n = math.max(2, ((b - a) / gap).round());
    for (var i = 0; i < n; i++) {
      final u = a + (b - a) * (i + 0.5) / n;
      if (s.pointAt(u, v) case (final p, final n)?) _bigRivet(f, p, n);
    }
  }

  void _wholeDoor(CarPiece door) {
    final b = door.mesh.bounds;
    final k = b[2] + b[5] + 2 * door.position.z >= 0 ? 1.0 : -1.0;
    final (skin, left) = _outside(door, (n) => n.z * k > 0.12);
    replaced[door] = left;
    final (panel, top, handleY) = _doorPanel(door, k);
    final f = Facets(page: _page)..sortBy = Vector3(0, 0, k * 0.03);
    final low = panel.v0 + 0.03;
    const thick = 0.018;
    final bands = <_Sheet>[
      panel.sheet(low, low + 0.085, inset: 0.022, thick: thick),
      panel.sheet(handleY - 0.05, top, inset: 0.022, thick: thick),
    ];
    final v0 = low + 0.085 + 0.004, v1 = handleY - 0.05 - 0.004;
    final mids = <(double, double)>[];
    if (v1 - v0 > 0.24) {
      final m = (v0 + v1) / 2;
      bands.add(panel.sheet(m - 0.04, m + 0.04, inset: 0.022, thick: thick));
      mids.addAll([(v0, m - 0.044), (m + 0.044, v1)]);
    } else {
      mids.add((v0, v1));
    }
    for (final s in bands) {
      s.build(f, _other);
      _studded(f, s);
    }
    for (final (a, b) in mids) {
      if (b - a < 0.05) continue;
      for (final end in [0, 1]) {
        final s = panel.sheet(
          a,
          b,
          inset: 0.022,
          thick: thick,
          within: (p, q) => end == 0
              ? (p, math.min(q, p + 0.075))
              : (math.max(p, q - 0.075), q),
        );
        s.build(f, _other);
        _studded(f, s, up: true, gap: 0.13);
      }
    }
    _lever(f, panel, bands[1], handleY, k);
    add('armour.whole.${door.name}', _joined([skin, f.build()]), door.mover);
  }

  /// A door's lever on the band [on]: a bar on two feet, at the door's
  /// back where its handle was.
  void _lever(Facets f, _Panel panel, _Sheet on, double v, double k) {
    final (a, b) = on.spanAt(v);
    final u0 = a + 0.035, u1 = math.min(b - 0.03, a + 0.19);
    _leverAt(
      f,
      panel,
      u0,
      u1,
      v,
      math.max(on.topAt(u0, v) ?? 0, on.topAt(u1, v) ?? 0),
    );
  }

  void _leverAt(
    Facets f,
    _Panel panel,
    double u0,
    double u1,
    double v,
    double h,
  ) {
    const t = 0.024;
    for (final u in [u0 + t, u1 - t]) {
      f.bar(
        panel.at(u, v, h + 0.0005),
        panel.at(u, v, h + 0.028),
        t * 0.8,
        _trim,
        open: 'both',
      );
    }
    f.bar(
      panel.at(u0, v, h + 0.028 + t / 2 + 0.0005),
      panel.at(u1, v, h + 0.028 + t / 2 + 0.0005),
      t,
      _trim,
    );
  }

  void _wholeBonnet() {
    final (:under, :panel, :lid, :f) = _bonnetPanel(0.03);
    if (under == null || panel == null) return;
    final (skin, left) = _outside(under, (n) => lid ? n.y > 0.1 : n.x > 0.1);
    replaced[under] = left;
    final v0 = panel.v0 + 0.03, v1 = panel.v1 - (lid ? 0.05 : 0.03);
    final wide = lid && v1 - v0 < 0.35 ? 0.055 : 0.075;
    const thick = 0.018;
    for (final (a, b) in [(v0, v0 + wide), (v1 - wide, v1)]) {
      final s = panel.sheet(a, b, inset: 0.03, thick: thick);
      s.build(f, _other);
      _studded(f, s);
    }
    final a = v0 + wide + 0.004, b = v1 - wide - 0.004;
    for (final end in [0, 1]) {
      final s = panel.sheet(
        a,
        b,
        inset: 0.03,
        thick: thick,
        within: (p, q) =>
            end == 0 ? (p, math.min(q, p + 0.08)) : (math.max(p, q - 0.08), q),
      );
      if (!s.clear(s.us.first.first, s.us.first.last, a, b)) continue;
      s.build(f, _other);
      _studded(f, s, up: true);
    }
    // A bolted hatch in its middle, over a spine (a nose's: only above
    // its grille).
    for (final w in const [0.26, 0.2, 0.14]) {
      final h0 = lid ? a + (b - a) * 0.14 : (a + b) / 2 + 0.03;
      final h1 = lid ? b - (b - a) * 0.14 : b - 0.01;
      if (h1 - h0 < 0.08) break;
      final s = panel.sheet(
        h0,
        h1,
        inset: 0.03,
        from: -w,
        till: w,
        thick: 0.04,
      );
      if (!s.clear(-w, w, h0, h1)) continue;
      s.build(f, _plate);
      _rivets(f, s);
      break;
    }
    add(
      'armour.whole.bonnet',
      _joined([skin, f.build()]),
      lid ? under.mover : null,
    );
  }

  /// The bumper at the front ([way] 1) or the back (-1): all of it in
  /// plate, a riveted girder across it (none behind a ram). Returns its
  /// number plate stood on the girder (null: it stays).
  CarPiece? _wholeBumper(double way) {
    final end = way > 0 ? 'front' : 'rear';
    final skins = <Mesh>[];
    var w = 0.0, y0 = double.infinity, y1 = -double.infinity;
    for (final p in [...shell, ...kit]) {
      if (p.name != 'bumper.$end' && !p.name.startsWith('bumper.$end.')) {
        continue;
      }
      if (p.lamp != null || p.glass || p.room != null || p.mover != null) {
        continue;
      }
      final b = p.mesh.bounds, o = p.position;
      w = math.max(w, b[5] + o.z);
      y0 = math.min(y0, b[1] + o.y);
      y1 = math.max(y1, b[4] + o.y);
      final (skin, left) = _outside(p, (_) => true);
      if (skin.vertexCount == 0) continue;
      skins.add(skin);
      replaced[p] = left;
    }
    if (w == 0 || skins.isEmpty) return null;
    final f = Facets(page: _page)..sortBy = Vector3(way * 0.04, 0, 0);
    final moved = way > 0 && a.ram != RamArmour.none
        ? null
        : a.bumpers == BumperArmour.riveted
        ? _girder(f, way, w, y0, y1)
        : _remadeBumper(f, way, w, y0, y1);
    add('armour.whole.bumper.$end', _joined([...skins, f.build()]), null);
    return moved;
  }

  /// The way round the bumper, before everything there (null: no room).
  _Rail? _railOf(double way, double w, double y0, double y1) {
    final plate = shell
        .where((p) => p.name == (way > 0 ? 'plate.front' : 'plate.rear'))
        .firstOrNull;
    final near = [
      for (final p in all)
        if (p != plate && !p.extra) p,
    ];
    final probe = ShellProbe(near, 0, way, fitted: true);
    // Where across the bumper it is clear of every lamp: the highest
    // room there is.
    final busy = <(double, double)>[
      for (final p in all)
        if (p.lamp != null &&
            (p.position.x + p.mesh.bounds[way > 0 ? 3 : 0]) * way >
                lines.length / 2 - 0.35)
          (
            p.position.y + p.mesh.bounds[1] - 0.012,
            p.position.y + p.mesh.bounds[4] + 0.012,
          ),
    ];
    var hi = y1 - 0.012;
    var tall = math.min(0.15, y1 - y0 - 0.03);
    bool free(double a, double b) => !busy.any((l) => l.$1 < b && l.$2 > a);
    while (!free(hi - tall, hi) && hi - tall > y0 + 0.01) {
      hi -= 0.01;
    }
    while (!free(hi - tall, hi) && tall > 0.06) {
      tall -= 0.01;
      hi = y1 - 0.012;
      while (!free(hi - tall, hi) && hi - tall > y0 + 0.01) {
        hi -= 0.01;
      }
    }
    if (!free(hi - tall, hi)) return null;
    final lo = hi - tall;
    // Its line across the car, before everything there: the hull of what
    // it passes, then back round the corners.
    final pts = <(double, double)>[];
    for (var i = 0; i <= 24; i++) {
      final z = (w - 0.004) * (i / 12 - 1);
      double? x;
      for (var j = 0; j <= 5; j++) {
        final v = probe.at(lo + (hi - lo) * j / 5, z);
        if (v != null) x = math.max(x ?? -9, v * way);
      }
      if (x != null) pts.add((z, x));
    }
    if (pts.length < 3) return null;
    final hull = <(double, double)>[];
    for (final p in pts) {
      while (hull.length > 1) {
        final a = hull[hull.length - 2], b = hull.last;
        if ((b.$1 - a.$1) * (p.$2 - a.$2) - (b.$2 - a.$2) * (p.$1 - a.$1) < 0) {
          break;
        }
        hull.removeLast();
      }
      hull.add(p);
    }
    // (Fewer folds: a point nearly on the line of its neighbours goes.)
    for (var i = hull.length - 2; i > 0; i--) {
      final a = hull[i - 1], b = hull[i], c = hull[i + 1];
      final t = (b.$1 - a.$1) / (c.$1 - a.$1);
      if (b.$2 - (a.$2 + (c.$2 - a.$2) * t) < 0.006) hull.removeAt(i);
    }
    final line = <Vector3>[
      Vector3(way * (hull.first.$2 - 0.11), 0, hull.first.$1 - 0.012),
      for (final (z, x) in hull)
        Vector3(
          way * x,
          0,
          z +
              (z == hull.first.$1
                  ? -0.012
                  : z == hull.last.$1
                  ? 0.012
                  : 0),
        ),
      Vector3(way * (hull.last.$2 - 0.11), 0, hull.last.$1 + 0.012),
    ];
    // Out of it at each point (mitred).
    final outs = <Vector3>[];
    for (var i = 0; i < line.length; i++) {
      Vector3 side(int i) {
        final d = line[i + 1] - line[i];
        return Vector3(d.z, 0, -d.x)..normalize();
      }

      final a = side(math.max(0, i - 1));
      final b = side(math.min(line.length - 2, i));
      final n = (a + b).normalized();
      final o = n / math.max(0.6, n.dot(a));
      outs.add(way > 0 ? o : -o);
    }
    return _Rail(way, w, lo, hi, line, outs, plate);
  }

  CarPiece? _girder(Facets f, double way, double w, double y0, double y1) {
    final rail = _railOf(way, w, y0, y1);
    if (rail == null) return null;
    final _Rail(:lo, :hi, :line, :outs, :at, :on) = rail;
    final tall = hi - lo;
    // Two flanges and the web between them.
    const web = 0.02, flange = 0.05;
    final lip = math.min(0.03, tall * 0.24);
    for (var i = 0; i + 1 < line.length; i++) {
      final n = outs[i] + outs[i + 1];
      void strip(
        double ya,
        double da,
        double yb,
        double db,
        Fitted c,
        Vector3 t,
      ) => f.quad(
        at(i, ya, da),
        at(i + 1, ya, da),
        at(i + 1, yb, db),
        at(i, yb, db),
        c,
        toward: t,
        slab: 0.22,
      );
      final up = Vector3(0, 1, 0);
      strip(lo, 0, lo, flange, _other, -up);
      strip(lo, flange, lo + lip, flange, _trim, n);
      strip(lo + lip, flange, lo + lip, web, _other, up);
      strip(lo + lip, web, hi - lip, web, _plate, n);
      strip(hi - lip, web, hi - lip, flange, _other, -up);
      strip(hi - lip, flange, hi, flange, _trim, n);
      strip(hi, flange, hi, 0, _other, up);
    }
    for (final i in [0, line.length - 1]) {
      final back = Vector3(-way, 0, 0);
      f.face(
        [at(i, lo, 0), at(i, lo, flange), at(i, hi, flange), at(i, hi, 0)],
        _other,
        toward: back,
      );
    }
    // Big rivets along the web; two blocks upright on it, clear of the
    // plate.
    final ym = (lo + hi) / 2;
    if (tall - lip * 2 > 0.05) {
      for (var z = -w + 0.06; z < w - 0.05; z += (w * 2 - 0.12) / 10) {
        if ((z.abs() - 0.42).abs() < 0.07) continue;
        _bigRivet(
          f,
          on(z, ym, web),
          Vector3(way, 0, 0),
          math.min(0.022, (tall - lip * 2) * 0.32),
        );
      }
    }
    f.sortBy = Vector3(way * 0.05, 0, 0);
    for (final z in [-0.42, 0.42]) {
      if (z.abs() + 0.05 > w) continue;
      final a = on(z - 0.04, 0, flange), b = on(z + 0.04, 0, flange);
      final x = math.max(a.x * way, b.x * way);
      final yb = lo - 0.012, yt = hi + 0.012;
      List<Vector3> ring(double d, double g) => [
        Vector3(way * (x + d), yb + g, z - 0.045 + g),
        Vector3(way * (x + d), yb + g, z + 0.045 - g),
        Vector3(way * (x + d), yt - g, z + 0.045 - g),
        Vector3(way * (x + d), yt - g, z - 0.045 + g),
      ];
      f.loft([ring(0.004, 0), ring(0.028, 0), ring(0.045, 0.014)], _plate);
    }
    return _plateOn(rail, flange);
  }

  /// The number plate stood on [rail], what is on it [flange] deep (null:
  /// it stays where it is).
  CarPiece? _plateOn(_Rail rail, double flange) {
    final _Rail(:way, :lo, :hi, :plate, :on) = rail;
    final ym = (lo + hi) / 2;
    if (plate == null) return null;
    final b = plate.mesh.bounds, o = plate.position;
    if (b[1] + o.y > hi || b[4] + o.y < lo) return null;
    final face = way * (way > 0 ? b[3] + o.x : b[0] + o.x);
    var x = -9.0;
    for (var i = 0; i <= 4; i++) {
      x = math.max(x, on(-0.17 + 0.085 * i, ym, flange).x * way);
    }
    if (face > x + 0.004) return null;
    return _standing(
      plate,
      way,
      Vector3(way * (x + 0.006 - face), 0, 0),
      'bumper.${way > 0 ? 'front' : 'rear'}',
    );
  }
}

/// A bumper's girder's way across the car: its line's points, which way
/// is out at each, its foot and its top.
class _Rail {
  _Rail(this.way, this.w, this.lo, this.hi, this.line, this.outs, this.plate);
  final double way, w, lo, hi;
  final List<Vector3> line, outs;
  final CarPiece? plate;

  Vector3 at(int i, double y, double d) =>
      line[i] + outs[i] * (d + 0.006) + Vector3(0, y, 0);

  /// The point [z] across the car, [y] up, [d] out.
  Vector3 on(double z, double y, double d) {
    for (var i = 1; i + 2 < line.length; i++) {
      final a = line[i], b = line[i + 1];
      if (z < a.z - 1e-9 || z > b.z + 1e-9) continue;
      final t = (z - a.z) / math.max(1e-6, b.z - a.z);
      return at(i, y, d) + (at(i + 1, y, d) - at(i, y, d)) * t;
    }
    return at(1, y, d);
  }

  /// A bar all along it: its outline from its foot to its top (how far
  /// up, 0 to 1, and how far out), each length in its own metal.
  void run(Facets f, List<(double, double)> line0, List<Fitted> covers) {
    double y(double t) => lo + (hi - lo) * t;
    for (var k = 0; k + 1 < line0.length; k++) {
      final (ta, da) = line0[k];
      final (tb, db) = line0[k + 1];
      for (var i = 0; i + 1 < line.length; i++) {
        f.quad(
          at(i, y(ta), da),
          at(i + 1, y(ta), da),
          at(i + 1, y(tb), db),
          at(i, y(tb), db),
          covers[k % covers.length],
          toward:
              (outs[i] + outs[i + 1]) * (y(tb) - y(ta)) +
              Vector3(0, (da - db) * 2, 0),
          slab: 0.3,
        );
      }
      for (final i in [0, line.length - 1]) {
        f.face(
          [
            at(i, y(ta), 0),
            at(i, y(ta), da),
            at(i, y(tb), db),
            at(i, y(tb), 0),
          ],
          _other,
          toward: Vector3(-way, 0, 0),
        );
      }
    }
  }
}
