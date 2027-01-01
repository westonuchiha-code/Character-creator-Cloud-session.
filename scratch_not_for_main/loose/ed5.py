import re
p='lib/src/building_build.dart'; s=open(p).read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(a,s.count(a)); s=s.replace(a,b)
r("""  /// Splits each triangle's sides at the corners in [cells] (filed by""","""  /// Adds [from]'s faces but what lies in [gaps]: doorways, each from x
  /// ([_DoorGap.x0]) to x and from its back ([_DoorGap.back]) forward,
  /// over the floor. What is left keeps its picture as it was.
  void addPast(_BMesh from, List<_DoorGap> gaps) {
    final p = from._p, nn = from._n, uv = from._uv;
    var left = [
      for (var t = 0; t + 2 < from._i.length; t += 3)
        [
          for (final v in from._i.sublist(t, t + 3))
            [
              p[v * 3],
              p[v * 3 + 1],
              p[v * 3 + 2],
              nn[v * 3],
              nn[v * 3 + 1],
              nn[v * 3 + 2],
              uv[v * 2],
              uv[v * 2 + 1],
            ],
        ],
    ];
    // (The two parts of a convex face either side of [axis] = [at].)
    (List<List<double>>, List<List<double>>) split(
      List<List<double>> f,
      int axis,
      double at,
    ) {
      final under = <List<double>>[], over = <List<double>>[];
      for (var k = 0; k < f.length; k++) {
        final a = f[k], b = f[(k + 1) % f.length];
        final da = a[axis] - at, db = b[axis] - at;
        if (da <= 1e-7) under.add(a);
        if (da >= -1e-7) over.add(a);
        if (da.abs() > 1e-7 && db.abs() > 1e-7 && da * db < 0) {
          final t = da / (da - db);
          final m = [for (var i = 0; i < 8; i++) a[i] + (b[i] - a[i]) * t];
          under.add(m);
          over.add(m);
        }
      }
      bool flat(List<List<double>> g) =>
          g.length < 3 || g.every((v) => (v[axis] - at).abs() < 1e-6);
      return (flat(under) ? const [] : under, flat(over) ? const [] : over);
    }

    for (final g in gaps) {
      final next = <List<List<double>>>[];
      for (final f in left) {
        bool out(int axis, double at, int side) =>
            f.every((v) => (v[axis] - at) * side >= -1e-7);
        if (out(0, g.x0, -1) ||
            out(0, g.x1, 1) ||
            out(2, g.back, -1) ||
            out(1, _DoorGap.floor, -1)) {
          next.add(f);
          continue;
        }
        var (keep, rest) = split(f, 0, g.x0);
        next.add(keep);
        (rest, keep) = split(rest, 0, g.x1);
        next.add(keep);
        (keep, rest) = split(rest, 2, g.back);
        next.add(keep);
        (keep, _) = split(rest, 1, _DoorGap.floor);
        next.add(keep);
      }
      left = [
        for (final f in next)
          if (f.length > 2) f,
      ];
    }
    for (final f in left) {
      final ix = [
        for (final v in f)
          _v(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]), v[6], v[7]),
      ];
      for (var k = 1; k + 1 < ix.length; k++) {
        _i.addAll([ix[0], ix[k], ix[k + 1]]);
      }
    }
  }

  /// Splits each triangle's sides at the corners in [cells] (filed by""")
r("""/// A quad of a surface left open.""","""/// A doorway through something that runs along a building's foot
/// ([_BMesh.addPast]): from [x0] to [x1], from [back] forward.
class _DoorGap {
  const _DoorGap(this.x0, this.x1, this.back);
  final double x0, x1, back;

  /// Just under the floor: what runs along the foot stays below it.
  static const floor = -0.01;

  /// How far the gap goes past the opening itself, either side and behind
  /// its door, so no two faces share a plane.
  static const past = 0.02;
}

/// A quad of a surface left open.""")
# plinth
r("""        if (rounded) {
          ledge(0.04, foot, 0.25, concrete);
        } else {
          concrete.box(x0 - 0.04, foot, zb - 0.04, x1 + 0.04, 0.25, zf + 0.04);
        }
""","""        final band = _BMesh(concrete.metres);
        if (rounded) {
          ledge(0.04, foot, 0.25, band);
        } else {
          band.box(x0 - 0.04, foot, zb - 0.04, x1 + 0.04, 0.25, zf + 0.04);
        }
        doorGaps.addAll([
          for (final o in front)
            if (o.v0 < 0.25)
              if (_doorDepth(o.kind) case final deep?)
                _DoorGap(
                  x0 + o.u0 - _DoorGap.past,
                  x0 + o.u1 + _DoorGap.past,
                  zf - deep - _DoorGap.past,
                ),
          // (In the clock tower's foot, out in front.)
          if (p.clockTower && p.entrance)
            _DoorGap(
              p.entrySpan.$1 - _DoorGap.past,
              p.entrySpan.$2 + _DoorGap.past,
              p.entryFront - p.entryDepth - _DoorGap.past,
            ),
        ]);
        footBand(band, doorGaps, zf, 0.04, 0.25);
""")
r("""  final doors = buildingDoors(b);
  var height = top;
""","""  // A band of concrete along a building's foot ([band]), stopping at each
  // doorway in [gaps]: its ends there closed from the front wall at [zf]
  // out to its face ([proud]), up to its top [up].
  void footBand(
    _BMesh band,
    List<_DoorGap> gaps,
    double zf,
    double proud,
    double up,
  ) {
    concrete.addPast(band, gaps);
    const y = _DoorGap.floor;
    final z = zf + proud;
    for (final g in gaps) {
      if (g.back > z) continue;
      for (final (x, side) in [(g.x0, 1.0), (g.x1, -1.0)]) {
        concrete.face([
          V(x, y, zf),
          V(x, y, z),
          V(x, up, z),
          V(x, up, zf),
        ], V(side, 0, 0));
      }
      concrete.face([
        V(g.x0, y, zf),
        V(g.x1, y, zf),
        V(g.x1, y, z),
        V(g.x0, y, z),
      ], V(0, 1, 0));
    }
  }

  // How far in from the wall the floor is open behind a ground-floor
  // opening of [kind]: its door's set-back, an entry or a service bay all
  // of it; null: not one to go in by.
  double? _doorDepth(String kind) => switch (kind) {
    'door' || 'glassdoor' => 0.14,
    'garage' => 0.18,
    'bay' => math.min(6.5, dz - 2.0),
    'entry' => p.entryDepth,
    _ => null,
  };

  final doors = buildingDoors(b);
  var height = top;
""")
s=s.replace("_doorDepth(","doorDepth(")
# where the wall front list lives: declare gaps per ground floor
r("""        final band = _BMesh(concrete.metres);
        if (rounded) {""","""        final band = _BMesh(concrete.metres);
        final doorGaps = <_DoorGap>[];
        if (rounded) {""")
# timber foot rail
r("""      strip(0, va, len, va, 0.16);
      strip(0, vb, len, vb, 0.16);
""","""      // (Its foot rail stops at each door.)
      var a0 = 0.0;
      for (final q in ops) {
        if (q.v0 > va || doorDepth(q.kind) == null) continue;
        strip(a0, va, q.u0, va, 0.16);
        a0 = q.u1;
      }
      strip(a0, va, len, va, 0.16);
      strip(0, vb, len, vb, 0.16);
""")
# arch hut
r("""    concrete.box(
      -rx - 0.06,
      foot,
      -dz / 2 - 0.06,
      rx + 0.06,
      0.15,
      dz / 2 + 0.06,
    );
""","""    final band = _BMesh(concrete.metres)
      ..box(-rx - 0.06, foot, -dz / 2 - 0.06, rx + 0.06, 0.15, dz / 2 + 0.06);
    footBand(
      band,
      [
        for (final o in doors)
          _DoorGap(
            o.x - o.width / 2 - _DoorGap.past,
            o.x + o.width / 2 + _DoorGap.past,
            dz / 2 - 0.14 - _DoorGap.past,
          ),
      ],
      dz / 2,
      0.06,
      0.15,
    );
""")
# dome ring
i=s.index("    // (A ring of ground round its foot.)"); j=s.index("    if (half) {\n      wall.face([",i)
ring=s[i:j]
ring=ring.replace("    final ring = (rx + 0.4) / rx;\n","    final ring = (rx + 0.4) / rx;\n    final ground = _BMesh(concrete.metres);\n").replace("pick: (_, _) => concrete","pick: (_, _) => ground")
ring+="""    // (Not across the way in under its porch: it ends inside its sides.)
    concrete.addPast(ground, [
      if (door != null)
        _DoorGap(
          -door.width / 2 - _DoorGap.past,
          door.width / 2 + _DoorGap.past,
          p.porchFront - 0.25 - _DoorGap.past,
        ),
    ]);
"""
s=s[:i]+ring+s[j:]
# containers' bottom rail
r("""          trim.box(x0, y1 - 0.16, za, x1, y1, zc);
          trim.box(x0, ya, za, x1, ya + 0.14, zc);
""","""          trim.box(x0, y1 - 0.16, za, x1, y1, zc);
          final rail = _BMesh(trim.metres)
            ..box(x0, ya, za, x1, ya + 0.14, zc);
          // (Not across a way in that is walked or driven through.)
          trim.addPast(rail, [
            if (f == 0 && za > zb + 1)
              for (final o in front)
                if (o.kind == 'entry' || o.kind == 'bay')
                  _DoorGap(x0 + o.u0, x0 + o.u1, zf - 1),
          ]);
""")
open(p,'w').write(s)
p='test/door_floor_test.dart'; s=open(p).read()
r("          final deep = own.ground == GroundFloor.entrance\n","          final deep = p.entrance\n")
r("              : own.ground == GroundFloor.bays && o.key != 'door' && open\n","              : o.key.startsWith('bay') && open\n")
r("            if (high > 0.02) {","""            // (Outside walkways: a kerb of paving along the front. A
            // container's bottom rail: under a door of its own steel.)
            final own0 = p.walkways
                ? 0.12
                : own.form == BuildingForm.containers && !p.entrance && !open
                ? 0.14
                : 0.0;
            if (high > own0 + 0.02) {""")
r("            if (s['door'] != null) continue;","            if (s['door'] != null || s['steps'] == true) continue;")
r("""  double high = 0.0;""","""  double high = 0.0;""",0) if False else None
open(p,'w').write(s)
