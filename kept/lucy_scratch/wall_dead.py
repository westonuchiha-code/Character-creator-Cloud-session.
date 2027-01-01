p='lib/src/dark_woods.dart'
s=open(p).read()
a=s.index("/// A wood of dark pines along [p]")
b=s.index("// ------------------------------------------------------------- tall grass")
new=r'''/// The wood behind a wall's front trees, a section: (how far back, how
/// high, how much of its ragged top it takes).
const _dwWood = <(double, double, double)>[
  (1.5, -0.8, 0),
  (1.45, 0.5, 0),
  (1.75, 3.2, 0.2),
  (2.1, 5.6, 0.7),
  (3.0, 6.6, 1.0),
  (3.7, 4.0, 0.3),
  (3.7, -0.8, 0),
];

/// A wood of dark pines along [p] (see [LiningPoint]), its trees about
/// [height] m, its ends closed or not: 8 m of it straight is the
/// catalogue's ntdPineWall. In front, pines of every size at their own
/// distances from the line, boughs from near the ground; between their
/// trunks the wood's dark; over it the crowns of the trees behind, row
/// behind row, each its own height: the sky shows only between tops.
void _dwPineWall(
  ShapeKit k,
  List<LiningPoint> p, {
  double height = 15,
  bool capStart = true,
  bool capEnd = true,
  int seed = 0,
}) {
  final s = height / 15;
  final n = NtKit(k);
  final a0 = p.first.arc, a1 = p.last.arc;
  // (The trees of a row: one every [gap] m from [first], each numbered
  // along the whole run, so the same tree stands either side of a seam.)
  void row(double first, double gap, void Function(int m, double arc) tree) {
    for (var m = ((a0 - first) / gap - 1e-6).ceil(); ; m++) {
      final arc = first + m * gap;
      if (arc >= a1 - 1e-6) break;
      tree(m, arc);
    }
  }

  // (Where a tree [deep] behind the line at [arc] stands, moved [slip]
  // along it; and the way to the road from there.)
  (double, double, double, double, double) stand(
    double arc,
    double deep,
    double slip,
  ) {
    final (x, y0, z, bx, bz, y1) = _flAt(p, arc);
    final l = math.max(1e-6, math.sqrt(bx * bx + bz * bz));
    return (
      x + bx * deep - bz / l * slip,
      y0 + (y1 - y0) * deep / 3.7,
      z + bz * deep + bx / l * slip,
      -bx / l,
      -bz / l,
    );
  }

  row(0.9, 2.1, (m, arc) {
    double h(int i) => _flHash(m, seed * 7 + i);
    final deep = 0.3 + 0.75 * h(1);
    final (x, y, z, fx, fz) = stand(arc, deep, 0.8 * h(2) - 0.4);
    _dwPineAt(
      n,
      x,
      z,
      y,
      height * (0.6 + 0.42 * h(3)),
      seed + m * 7 + 3,
      reach: (1.8 + 0.6 * h(4)) * s,
      low: 0.45 + 0.5 * h(5),
      whorls: 12,
      most: 5,
      bare: 0.3,
      snags: 2,
      dead: h(6) < 0.22,
      sides: 4,
      fx: fx,
      fz: fz,
      front: deep + 0.7,
    );
  });
  row(0.35, 1.7, (m, arc) {
    double h(int i) => _flHash(m, seed * 7 + 20 + i);
    final deep = 1.9 + 0.7 * h(1);
    final (x, y, z, fx, fz) = stand(arc, deep, 0.6 * h(2) - 0.3);
    final tall = height * (0.86 + 0.32 * h(3));
    _dwPineAt(
      n,
      x,
      z,
      y,
      tall,
      seed + m * 11 + 5,
      reach: (1.9 + 0.5 * h(4)) * s,
      low: tall * (0.24 + 0.1 * h(5)),
      whorls: 8,
      most: 4,
      snags: 0,
      sides: 3,
      root: 0,
      fx: fx,
      fz: fz,
      front: deep + 0.5,
      bigFrom: 9,
    );
  });
  // (The last row: tops only, dark, standing out of the wood's mass.)
  row(0.6, 1.3, (m, arc) {
    double h(int i) => _flHash(m, seed * 7 + 40 + i);
    final (x, y, z, _, _) = stand(arc, 3.0 + 0.4 * h(1), 0.5 * h(2) - 0.25);
    final tall = height * (0.78 + 0.5 * h(3));
    NtRing tier(double u, double r, {double turn = 0}) => NtRing(
      y + tall * u,
      r * 1.25 * s,
      _dwShade,
      cx: x,
      cz: z,
      turn: turn,
      rough: 0.2,
      lift: 0.3,
      tex: 'nt_needle',
    );
    n.skin(
      [
        tier(0.3, 0.7),
        tier(0.42, 1.0, turn: 0.5),
        tier(0.5, 0.42),
        tier(0.55, 0.78, turn: 0.5),
        tier(0.68, 0.3),
        tier(0.72, 0.55, turn: 0.5),
        tier(0.86, 0.14),
        tier(1, 0),
      ],
      4,
      seed: seed + m * 13 + 1,
      m: 1.0,
    );
  });
  n.done();

  // The wood behind them, one dark mass, its top ragged and never seen
  // but between crowns.
  Vector3 at(int j, int r) {
    final q = p[j];
    final (d0, y, rag) = _dwWood[r];
    // (A run's own ends: the wood falls away over its last 2 m.)
    final end = math.min(capStart ? j : 9, capEnd ? p.length - 1 - j : 9);
    final fall = end == 0 ? 0.4 : (end == 1 ? 0.75 : 1.0);
    final d = 1.45 + (d0 - 1.45) * fall;
    final top = rag * (3.4 * _flHash(q.i, 31 + seed * 13) - 0.8);
    return Vector3(
      q.x + q.bx * d,
      q.y0 + (q.y1 - q.y0) * d0 / 3.7 + (y < 0 ? y : (y + top) * s * fall),
      q.z + q.bz * d,
    );
  }

  final rows = _dwWood.length;
  final wood = AgGeo();
  for (var r = 0; r + 1 < rows; r++) {
    Vector3 out(int j) {
      final b = Vector3(p[j].bx, 0, p[j].bz);
      return r < 3
          ? (Vector3(0, 0.3, 0) - b)
          : r == 3
          ? (Vector3(0, 1, 0) - b * 0.4)
          : b + Vector3(0, r == 4 ? 0.8 : 0, 0);
    }

    wood.tris.addAll(_flBand(p, at, r, r + 1, out).tris);
  }
  if (capStart) wood.tris.addAll(_flCap(p, at, rows, 0, -1).tris);
  if (capEnd) wood.tris.addAll(_flCap(p, at, rows, p.length - 1, 1).tris);
  _frNature(k, wood, Matrix4.identity(), _dwShade, 'nt_needle');
}

// ------------------------------------------------------------- dead trees

/// A dead limb from [from] off along [dir], [len] long and [r] thick at
/// its foot, crooked ([kink]) and drawn [curl] as it goes, down to a
/// point; branches off it, and twigs off those ([depth] 0, 1, 2).
void _dwGrow(
  NtKit n,
  _DwRand q,
  Vector3 from,
  Vector3 dir,
  double len,
  double r,
  int depth, {
  Vector3? curl,
  double kink = 0.42,
  int kids = 2,
}) {
  final segs = depth == 0 ? 4 : (depth == 1 ? 3 : 2);
  final pts = [from], radii = [r], ways = <Vector3>[];
  var d = dir.normalized();
  for (var i = 1; i <= segs; i++) {
    final bend = Vector3(q.of(-1, 1), q.of(-0.7, 0.7), q.of(-1, 1)) * kink;
    d = (d + bend + (curl ?? Vector3.zero()) * (1.6 / segs)).normalized();
    ways.add(d);
    pts.add(pts.last + d * (len / segs * q.of(0.8, 1.2)));
    radii.add(i == segs ? 0 : r * (1 - 0.72 * i / segs));
  }
  _dwLimb(
    n,
    pts,
    radii,
    depth == 0 ? 5 : 3,
    depth == 1 ? _dwDeadDark : _dwDead,
  );
  if (depth >= 2) return;
  for (var c = 0; c < kids; c++) {
    final at = 1 + (c + depth) % (segs - 1);
    // (Off to one side of its limb and a little up, never back along it.)
    final w = ways[at];
    final ref = w.y.abs() > 0.9 ? Vector3(1, 0, 0) : Vector3(0, 1, 0);
    final u = w.cross(ref)..normalize();
    final v = u.cross(w)..normalize();
    final a = q.of(0, 6.28);
    final off =
        w * q.of(0.5, 0.9) +
        (u * math.cos(a) + v * math.sin(a)) * q.of(0.7, 1.1) +
        Vector3(0, 0.25, 0);
    _dwGrow(
      n,
      q,
      pts[at],
      off,
      len * q.of(0.42, 0.6),
      radii[at] * 0.62,
      depth + 1,
      curl: curl == null ? null : curl * 0.5,
      kink: kink * 1.15,
      kids: depth == 0 ? 2 : 1,
    );
  }
}

/// Dead tree [kind] (0 a claw, 1 forked, 2 leaning).
void _dwDeadTree(ShapeKit k, int kind) {
  final n = NtKit(k);
  final q = _DwRand(71 + kind * 13);
  // (The trunk: thick at the foot and fluted where the roots run in,
  // wandering as it climbs to where it [fork]s, [offX] off its foot.)
  final (r0, fork, offX) = const [
    (0.36, 2.0, 0.15),
    (0.32, 2.7, -0.2),
    (0.3, 2.9, 1.35),
  ][kind];
  (double, double) mid(double y) {
    final u = (y / fork).clamp(0.0, 1.0);
    return (
      offX * math.pow(u, 1.4) + 0.1 * math.sin(u * 5 + kind),
      0.09 * math.sin(u * 4 + 1.7 * kind),
    );
  }

  NtRing ring(double y, double r, int c, {double lobe = 0, double turn = 0}) {
    final (cx, cz) = mid(y);
    return NtRing(
      y,
      r,
      c,
      rz: r * 0.86,
      cx: cx,
      cz: cz,
      turn: turn,
      rough: 0.12,
      lobes: lobe > 0 ? 5 : 0,
      lobe: lobe,
      tex: 'nt_bark',
    );
  }

  final neck = r0 * 0.62;
  n.skin(
    [
      ring(-0.8, r0 * 1.2, _dwDeadDark),
      ring(0, r0 * 1.5, _dwDeadDark, lobe: 0.22),
      ring(0.3, r0 * 1.08, _dwDead, lobe: 0.1),
      ring(fork * 0.35, r0 * 0.86, _dwDeadDark, turn: 0.5),
      ring(fork * 0.68, r0 * 0.8, _dwDead),
      ring(fork * 0.9, neck * 1.25, _dwDeadDark, turn: 0.5),
      ring(fork, neck * 1.05, _dwDead),
    ],
    7,
    seed: 5 + kind,
    apex: fork + neck * 0.5,
    m: 0.7,
  );
  // (Its roots: out of the foot, over the ground and into it.)
  final roots = kind == 2 ? 4 : 5;
  for (var i = 0; i < roots; i++) {
    final a = (i + q.of(-0.2, 0.2)) * 2 * math.pi / roots + kind;
    final d = Vector3(math.cos(a), 0, math.sin(a));
    final side = Vector3(-d.z, 0, d.x) * q.of(-0.2, 0.2);
    final far = q.of(0.75, 1.05);
    _dwLimb(
      n,
      [
        d * (r0 * 0.7) + Vector3(0, 0.5, 0),
        d * (r0 + 0.25) + Vector3(0, 0.17, 0),
        d * (r0 + far * 0.62) + side + Vector3(0, 0.06, 0),
        d * (r0 + far) + side * 2 + Vector3(0, -0.3, 0),
      ],
      [r0 * 0.44, r0 * 0.34, r0 * 0.24, r0 * 0.1],
      4,
      i.isEven ? _dwDead : _dwDeadDark,
    );
  }
  final (cx, cz) = mid(fork);
  final top = Vector3(cx, fork - 0.15, cz);
  switch (kind) {
    case 0:
      // (A claw: limbs out and up like fingers, their ends hooking in.)
      for (var i = 0; i < 5; i++) {
        final a = i * 2 * math.pi / 5 + q.of(-0.25, 0.25) + 0.4;
        final out = Vector3(math.cos(a), 0, math.sin(a));
        _dwGrow(
          n,
          q,
          top,
          out + Vector3(0, 0.45, 0),
          q.of(3.6, 4.7),
          neck * 0.72,
          0,
          curl: Vector3(0, 0.95, 0) - out * 0.62,
          kink: 0.3,
        );
      }
    case 1:
      // (Forked: two great limbs apart, a lesser one between.)
      for (final (a, tilt, len) in const [
        (0.3, 0.5, 5.0),
        (3.5, 0.62, 4.4),
        (1.9, 1.0, 2.6),
      ]) {
        _dwGrow(
          n,
          q,
          top,
          Vector3(math.cos(a) * tilt, 1, math.sin(a) * tilt),
          len,
          neck * (len > 3 ? 0.9 : 0.6),
          0,
          curl: Vector3(0, 0.25, 0),
          kink: 0.46,
          kids: len > 3 ? 3 : 2,
        );
      }
    default:
      // (Leaning: its limbs reach on the way it leans and up off its
      // back; one broken short.)
      for (final (dx, dy, dz, len) in const [
        (1.0, 0.55, 0.1, 3.0),
        (0.5, 1.0, -0.5, 2.5),
        (0.2, 0.9, 0.7, 2.2),
        (-0.8, 0.5, 0.2, 1.1),
      ]) {
        _dwGrow(
          n,
          q,
          top,
          Vector3(dx, dy, dz),
          len,
          neck * 0.8,
          0,
          curl: Vector3(0.1, 0.3, 0),
          kink: 0.48,
          kids: len > 2 ? 3 : 1,
        );
      }
  }
  n.done();
}

'''
s=s[:a]+new+s[b:]
s=s.replace("const _dwNeedleLight = 0xFF43523F;","const _dwNeedleLight = 0xFF43523F, _dwShade = 0xFF141B18;")
s=s.replace("  'ntdPineWall': _dwPineSlots,","""  'ntdPineWall': [
    ColourSlot('body', [_dwNeedle, _dwNeedleDark, _dwNeedleLight, _dwShade]),
    ColourSlot('trim', [_dwBark, _dwBarkDark]),
  ],""")
# ---- grass blades: fewer, wider; a thinning rim past the sides
a=s.index("  // The grass: clumps all over with no order to them")
b=s.index("  n.done();\n}\n\n// ------------------------------------------------------------- registry")
grass=r'''  // The grass: clumps all over with no order to them, each a fan of
  // tall blades from one root leaning out their own ways, short dark
  // ones about their feet; some bent over, some dry. Past each side it
  // goes on a little way, further here than there, in lower and thinner
  // tufts: a field's own edge breaks up, and where another patch stands
  // those are lost in its grass.
  void clump(double x, double z, double high, int count, double thin) {
    final turn = q.of(0, 6.28);
    final dry = q.next() < 0.14;
    for (var b = 0; b < count; b++) {
      final a = turn + b * 2.4 + q.of(-0.5, 0.5);
      final way = Vector3(math.cos(a), 0, math.sin(a));
      final face = a + math.pi / 2 + q.of(-0.9, 0.9);
      final short = count > 3 && b == count - 1;
      final tall = short ? high * q.of(0.45, 0.62) : high * q.of(0.78, 1.0);
      final wide = (short ? q.of(0.1, 0.14) : q.of(0.06, 0.095)) * thin;
      final across = Vector3(math.cos(face), 0, math.sin(face)) * wide;
      final foot = Vector3(x, 0, z) + way * q.of(0.02, 0.14);
      final lean = (b == 0 ? q.of(0, 0.08) : q.of(0.12, 0.42)) * tall;
      final pick = q.next();
      final c = short
          ? _dwBladeDark
          : dry && pick < 0.7 || pick > 0.95
          ? _dwBladeDry
          : pick < 0.3
          ? _dwBladeDark
          : _dwBlade;
      if (!short && thin == 1 && q.next() < 0.1) {
        final knee = foot + way * (lean * 0.7) + Vector3(0, tall * 0.84, 0);
        blade(
          foot,
          knee + way * q.of(0.2, 0.36) + Vector3(0, q.of(-0.2, -0.02), 0),
          across,
          c,
          knee: knee,
        );
      } else {
        blade(foot, foot + way * lean + Vector3(0, tall, 0), across, c);
      }
    }
  }

  // (Spread evenly, then each moved its own way: no gaps, no rows.)
  const across = 8;
  for (var i = 0; i < across; i++) {
    for (var j = 0; j < across; j++) {
      clump(
        -half + size * (i + q.of(0.0, 1.0)) / across,
        -half + size * (j + q.of(0.0, 1.0)) / across,
        q.of(0.8, 1.1),
        5,
        1,
      );
    }
  }
  for (var e = 0; e < 4; e++) {
    for (var t = 0; t < 7; t++) {
      final along = -half + size * (t + q.of(0.0, 1.0)) / 7;
      final past = q.of(0.03, 0.2) + (q.next() < 0.3 ? q.of(0.1, 0.3) : 0);
      final out = half + past;
      final (x, z) = switch (e) {
        0 => (out, along),
        1 => (-out, along),
        2 => (along, out),
        _ => (along, -out),
      };
      clump(x, z, 0.72 - 1.0 * past + q.of(-0.08, 0.08), 3, 0.75);
    }
  }
'''
s=s[:a]+grass+s[b:]
open(p,'w').write(s)
