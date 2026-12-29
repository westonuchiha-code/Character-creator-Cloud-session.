part of 'build.dart';

// Road tunnels built (road_tunnel.dart): the road in them, its lines and
// kerbs, the lining round it, its lamps and its mouths. A tunnel has its
// own light (daylight only near its mouths, its lamps the rest of the
// way), worked out here into its colours: its materials (`tunnel:<finish>`)
// are drawn as they are, by the Creator and in the export.

/// The materials that have their light in their colours already.
bool ownLit(String material) => material.startsWith('tunnel:');

const _tnPanel = 0xFFFFF8EA, _tnWall = 0xFFD8D2C8, _tnRoof = 0xFFB4AEA6;
const _tnFace = 0xFFF0EBE0, _tnCope = 0xFFFFFCF4, _tnBand = 0xFFF2B636;
const _tnRock = [0xFFF6E8D4, 0xFFDCCCB8, 0xFFFFF0DA];
const _tnBox = 0xFF3C3E44;

/// How many flats a tunnel's arch is turned in (its lining's, its
/// mouth's wall's and its collar's the same, so they meet).
const _tnArch = 14;

/// The light in one tunnel.
class _TunnelLit {
  _TunnelLit(RoomDesign d, StreetNet net, int i, this.a, this.b)
    : lamps = tunnelLamps(net, i, a, b),
      colour = net.streets[i].tunnel.light.colour {
    final (amb, sun) = outdoorLight(d);
    double ch(int c, int s) => (c >> s & 255) / 255;
    final own = [
      for (final s in const [16, 8, 0]) ch(amb, s) + 0.55 * ch(sun, s),
    ];
    // (Half its own colour, half plain: blue light over the amber lamps'
    // would go green between them.)
    final grey = (own[0] + own[1] + own[2]) / 3;
    day = [
      for (final (k, v) in own.indexed)
        (v + grey * const [1.08, 0.98, 0.94][k]) / 2,
    ];
    for (final l in lamps) {
      final (x, z, fx, fz) = net.frameAt(i, l.s);
      at.add(
        Vector3(
          x - fz * l.o,
          streetSurfaceAt(d, net, i, l.s, l.o) + l.y - 0.1,
          z + fx * l.o,
        ),
      );
    }
  }
  final double a, b;
  final List<({double s, double o, double y})> lamps;
  final int colour;
  late final List<double> day;
  final at = <Vector3>[];

  /// [c] as lit at [p], [s] metres along the street, facing [n].
  int shade(int c, Vector3 p, Vector3 n, double s) {
    // (Daylight falls off over the first fifteen metres.)
    final m = math.min(s - a, b - s);
    final f = (1 - m / 15).clamp(0.0, 1.0);
    final sky = f * f;
    var lamp = 0.3;
    for (var k = 0; k < at.length; k++) {
      if ((lamps[k].s - s).abs() > 16) continue;
      final to = at[k] - p;
      final far = to.length;
      final face = far < 0.05 ? 1.0 : math.max(0.0, n.dot(to) / far);
      lamp += (0.2 + 0.8 * face) * 0.95 / (1 + far * far / 26);
    }
    int ch(int sh, int k) {
      final own = (colour >> sh & 255) / 255;
      // (A lamp's colour washes the walls, it does not paint them.)
      final tone = 0.35 + 0.65 * own;
      final v = (c >> sh & 255) * (day[k] * sky + lamp * tone);
      return v.round().clamp(0, 255);
    }

    return 0xFF000000 | ch(16, 0) << 16 | ch(8, 1) << 8 | ch(0, 2);
  }
}

/// [net]'s tunnels as parts in [parts]: each its road
/// (`street_tunnel_<street>_<n>_<finish>`, extras `street: surface` or
/// `paint` as any road's), its lining (`..._lining`), lamps (`..._lamps`)
/// and mouths (`..._mouth_start`, `..._mouth_end`).
void _tunnelParts(
  RoomDesign d,
  StreetNet net,
  Map<String, RoomFinish> finishes,
  List<RoomPart> parts, [
  RoomRegion? only,
]) {
  for (var k = 0; k < net.streets.length; k++) {
    for (final (ti, (a, b)) in net.tunnels(k).indexed) {
      _tunnel(d, net, k, ti, a, b, finishes, parts, only);
    }
  }
  if (net.hasTunnels) {
    for (final e in tunnelMouthsOf(d, net)) {
      if (only != null && !only.holds(e.x, e.z, e.left + e.right + 8)) {
        continue;
      }
      _tunnelMouth(d, net, e, finishes, parts);
    }
  }
}

void _tunnel(
  RoomDesign d,
  StreetNet net,
  int k,
  int ti,
  double a,
  double b,
  Map<String, RoomFinish> finishes,
  List<RoomPart> parts, [
  RoomRegion? only,
]) {
  final st = net.streets[k];
  final lit = _TunnelLit(d, net, k, a, b);
  final meshes = <String, _TrackMesh>{};
  final repeat = <String, double>{};
  _TrackMesh meshFor(String id, RoomFinish f) {
    final m = 'tunnel:$id';
    finishes[m] ??= f;
    repeat[m] = f.metres;
    return meshes[m] ??= _TrackMesh();
  }

  _TrackMesh ground(String id) => meshFor(id, _groundOr(d, id));
  // (Its lining, slab and ledges: concrete, apart from a concrete road.)
  final concrete = _groundOr(d, 'phConcrete');
  final (roadId, walkId, kerbId, centreColour, lineColour) = streetFinishes(
    st.style,
  );
  double top(double s) => streetSurfaceAt(d, net, k, s);
  double level(double x, double z) {
    final sp = net.spot(k, x, z);
    return top(sp.s) + net.tilt(k, sp.s, sp.o);
  }

  // (Whether all of it at s is off away from what is built.)
  final reach = net.maxHalf(k) + st.walk + 8;
  bool far(double s) {
    if (only == null) return false;
    final (x, z, _, _) = net.frameAt(k, s);
    return !only.holds(x, z, reach);
  }

  final facets = _Facets(level, -d.widthM / 2, -d.depthM / 2);
  final facing = _bankNormal(net, k);
  final up = Vector3(0, 1, 0);
  _Pt at(double s, double o) {
    final (x, z, fx, fz) = net.frameAt(k, s);
    return (x - fz * o, z + fx * o);
  }

  // (A flat piece of road, pavement or line, cut to the facets, each
  // corner lit where it is.)
  void lay(_TrackMesh mesh, List<_Pt> poly, double lift, double m) {
    for (final q in facets.cut(poly)) {
      final ix = [
        for (final (x, z) in q)
          () {
            final n = facing?.call(x, z) ?? up;
            final p = Vector3(x, facets.at(x, z) + lift, z);
            final c = lit.shade(0xFFFFFFFF, p, n, net.spot(k, x, z).s);
            return mesh._v(p, n, x / m, z / m, c);
          }(),
      ];
      for (var j = 1; j + 1 < ix.length; j++) {
        mesh._face(ix[0], ix[j], ix[j + 1], up);
      }
    }
  }

  final n = math.max(2, (b - a).ceil());
  final walk = st.walk > 0;
  final kerb = walk ? math.max(st.kerb, 0.0) : tunnelLedgeHigh;
  List<double> cuts(double s) {
    final sc = net.sectionAt(k, s);
    final m = net.lanesAt(k, s).median / 2;
    final t = tunnelSection(net, k, s);
    return [-t.left, -sc.left, sc.divide - m, sc.divide + m, sc.right, t.right];
  }

  final road = ground(roadId), roadM = repeat['tunnel:$roadId']!;
  for (var j = 0; j < n; j++) {
    final s0 = a + (b - a) * j / n, s1 = a + (b - a) * (j + 1) / n;
    if (far(s0)) continue;
    final c0 = cuts(s0), c1 = cuts(s1);
    bool wide(int lo, int hi) =>
        c0[hi] - c0[lo] > 0.01 || c1[hi] - c1[lo] > 0.01;
    List<_Pt> quad(int lo, int hi, [double e0 = 0, double e1 = 0]) => [
      at(s0 - e0, c0[lo]),
      at(s1 + e1, c1[lo]),
      at(s1 + e1, c1[hi]),
      at(s0 - e0, c0[hi]),
    ];
    // (Its road laps 12 cm onto the road outside, and each metre of it a
    // hair onto the next: no daylight in the joints.)
    final lap0 = j == 0 && a > 0.05 ? 0.12 : 0.003;
    final lap1 = j == n - 1 && b < net.length(k) - 0.05 ? 0.12 : 0.003;
    for (final (lo, hi) in const [(1, 2), (3, 4)]) {
      if (!wide(lo, hi)) continue;
      final q = quad(lo, hi, lap0, lap1);
      _paintRoad(
        net,
        k,
        const [],
        q,
        (q[0].$1 + q[2].$1) / 2,
        (q[0].$2 + q[2].$2) / 2,
        centreColour,
        lineColour,
        (poly) => lay(road, poly, 0, roadM),
        (poly, colour) => lay(
          meshFor(
            streetPaintMaterial(colour).split(':').last,
            streetPaint(colour),
          ),
          poly,
          0,
          2,
        ),
        alone: true,
      );
    }
    // The walkways (or the ledges) and the median, their kerbs' faces.
    final (_, _, fx, fz) = net.frameAt(k, (s0 + s1) / 2);
    for (final (lo, hi, faces) in const [
      (0, 1, [1]),
      (2, 3, [2, 3]),
      (4, 5, [4]),
    ]) {
      if (!wide(lo, hi)) continue;
      final id = lo == 2 ? kerbId : (walk ? walkId : 'lining');
      final m = id == 'lining' ? meshFor(id, concrete) : ground(id);
      final lift = lo == 2 ? math.max(st.kerb, 0.0) : kerb;
      lay(m, quad(lo, hi), lift, repeat['tunnel:$id']!);
      if (lift <= 0) continue;
      final km = walk || lo == 2 ? ground(kerbId) : meshFor('lining', concrete);
      for (final e in faces) {
        // (Facing the road: right at the left walkway's edge and the
        // median's right edge, left at the others.)
        final side = (e == 1 || e == 3) ? 1.0 : -1.0;
        final out = Vector3(-fz * side, 0, fx * side);
        final pa = at(s0, c0[e]), pb = at(s1, c1[e]);
        for (final (p, q) in facets.cutLine(pa, pb)) {
          final yp = facets.at(p.$1, p.$2), yq = facets.at(q.$1, q.$2);
          km._lit(
            [
              Vector3(p.$1, yp - 0.02, p.$2),
              Vector3(q.$1, yq - 0.02, q.$2),
              Vector3(q.$1, yq + lift, q.$2),
              Vector3(p.$1, yp + lift, p.$2),
            ],
            out,
            0xFFFFFFFF,
            lit,
            (s0 + s1) / 2,
            (v) => ((v.x + v.z) / 1.5, -v.y / 1.5),
          );
        }
      }
    }
  }

  // Under the road, the same again: where two lengths of it meet a hair
  // apart on the screen, road shows and not daylight.
  final slab = _TrackMesh();
  final lining = meshFor('lining', concrete);
  for (var j = 0; j < n; j++) {
    final s0 = a + (b - a) * j / n, s1 = a + (b - a) * (j + 1) / n;
    if (far(s0)) continue;
    final t0 = tunnelSection(net, k, s0), t1 = tunnelSection(net, k, s1);
    Vector3 p(double s, double o) {
      final (x, z) = at(s, o);
      return Vector3(x, top(s) + net.tilt(k, s, o) - 0.12, z);
    }

    slab._lit(
      [p(s0, -t0.left), p(s1, -t1.left), p(s1, t1.right), p(s0, t0.right)],
      up,
      0xFFFFFFFF,
      lit,
      (s0 + s1) / 2,
      (v) => (v.x / roadM, v.z / roadM),
    );
  }
  // The ends of the walkways and the median at its mouths.
  final (ma, mb) = tunnelMouths(d, net, k, a, b);
  for (final (on, s, way) in [(ma, a, -1.0), (mb, b, 1.0)]) {
    if (!on || far(s)) continue;
    final c = cuts(s);
    final (_, _, fx, fz) = net.frameAt(k, s);
    for (final (lo, hi) in const [(0, 1), (2, 3), (4, 5)]) {
      final lift = lo == 2 ? math.max(st.kerb, 0.0) : kerb;
      if (c[hi] - c[lo] < 0.01 || lift <= 0) continue;
      Vector3 p(double o, double y) {
        final (x, z) = at(s, o);
        return Vector3(x, top(s) + net.tilt(k, s, o) + y, z);
      }

      (walk || lo == 2 ? ground(kerbId) : lining)._lit(
        [p(c[lo], -0.6), p(c[hi], -0.6), p(c[hi], lift), p(c[lo], lift)],
        Vector3(fx * way, 0, fz * way),
        0xFFFFFFFF,
        lit,
        s,
        (v) => ((v.x + v.z) / 1.5, -v.y / 1.5),
      );
    }
  }

  // The lining: up each wall (a band of light panels as high as a van,
  // a stripe of the lamps' colour over it, concrete above) and over the
  // arch.
  List<(double, double, int)> ring(double s) {
    final t = tunnelSection(net, k, s);
    // (Across, height over the road, the colour from here to the next.)
    final out = <(double, double, int)>[
      (-t.left, kerb - 0.05, _tnPanel),
      (-t.left, 2.1, lit.colour),
      (-t.left, 2.26, _tnWall),
      (-t.left, tunnelWall, _tnRoof),
    ];
    const m = _tnArch;
    for (var j = 1; j < m; j++) {
      final q = -math.cos(j / m * math.pi);
      out.add((
        t.mid + q * t.half,
        tunnelWall + t.rise * math.sin(j / m * math.pi),
        _tnRoof,
      ));
    }
    return out..addAll([
      (t.right, tunnelWall, _tnWall),
      (t.right, 2.26, lit.colour),
      (t.right, 2.1, _tnPanel),
      (t.right, kerb - 0.05, _tnPanel),
    ]);
  }

  final rings = math.max(2, ((b - a) / 1.5).ceil());
  (List<Vector3>, List<Vector3>, List<double>, double) lineAt(double s) {
    final (x, z, fx, fz) = net.frameAt(k, s);
    final t = tunnelSection(net, k, s);
    final pts = <Vector3>[], ns = <Vector3>[], around = <double>[];
    var g = 0.0;
    double? po, py;
    for (final (o, y, _) in ring(s)) {
      if (po != null) {
        g += math.sqrt((o - po) * (o - po) + (y - py!) * (y - py));
      }
      (po, py) = (o, y);
      pts.add(Vector3(x - fz * o, top(s) + net.tilt(k, s, o) + y, z + fx * o));
      around.add(g);
      // (Facing in: level off a wall, round to down under the crown.)
      final q = (o - t.mid) / t.half;
      final h = y <= tunnelWall ? 0.0 : (y - tunnelWall) / t.rise;
      final inO = y <= tunnelWall ? -q.sign : -q / t.half;
      final inY = -h / t.rise * (y <= tunnelWall ? 0 : 1);
      ns.add(Vector3(-fz * inO, inY, fx * inO)..normalize());
    }
    return (pts, ns, around, s);
  }

  final colours = [for (final (_, _, c) in ring(a)) c];
  (List<Vector3>, List<Vector3>, List<double>, double)? before;
  for (var j = 1; j <= rings; j++) {
    final from = a + (b - a) * (j - 1) / rings;
    if (far(from)) {
      before = null;
      continue;
    }
    final last = before ?? lineAt(j == 1 ? a : from);
    final here = before = lineAt(a + (b - a) * j / rings);
    for (var q = 0; q + 1 < colours.length; q++) {
      final corners = [
        for (final (l, w) in [
          (last, q),
          (here, q),
          (here, q + 1),
          (last, q + 1),
        ])
          () {
            final p = l.$1[w], nn = l.$2[w];
            return lining._v(
              p,
              nn,
              (l.$4 - a) / 2,
              l.$3[w] / 2,
              lit.shade(colours[q], p, nn, l.$4),
            );
          }(),
      ];
      final face = last.$2[q] + last.$2[q + 1];
      lining._face(corners[0], corners[1], corners[2], face);
      lining._face(corners[0], corners[2], corners[3], face);
    }
  }

  final id = '${st.id}_$ti';
  final lamps = _TrackMesh(), boxes = _TrackMesh();
  for (final (j, l) in lit.lamps.indexed) {
    if (far(l.s)) continue;
    final p = lit.at[j];
    final (_, _, fx, fz) = net.frameAt(k, l.s);
    final climb = (top(l.s + 0.2) - top(l.s - 0.2)) / 0.4;
    final along = Vector3(fx, climb, fz)..normalize();
    final across = Vector3(-fz, 0, fx);
    final lift = across.cross(along)..normalize();
    if (lift.y < 0) lift.negate();
    boxes.box(
      p + lift * 0.13,
      across,
      lift,
      along,
      Vector3(0.3, 0.1, tunnelLampLong / 2 + 0.08),
      _tnBox,
    );
    lamps.quad(
      p + across * 0.22 + along * (tunnelLampLong / 2) + lift * 0.02,
      p - across * 0.22 + along * (tunnelLampLong / 2) + lift * 0.02,
      p - across * 0.22 - along * (tunnelLampLong / 2) + lift * 0.02,
      p + across * 0.22 - along * (tunnelLampLong / 2) + lift * 0.02,
      _tnGlow(lit.colour),
      facing: -up,
    );
  }
  for (final e in meshes.entries) {
    if (e.value.isEmpty) continue;
    final finish = e.key.split(':').last;
    final paint = finish.startsWith('paint');
    parts.add(
      RoomPart(
        'street_tunnel_${id}_$finish',
        mesh: e.value.build(),
        material: e.key,
        extras: {
          'street': paint
              ? 'paint'
              : finish == 'lining'
              ? 'tunnel'
              : 'surface',
          if (paint) 'inRoad': true,
          'tunnel': id,
        },
      ),
    );
  }
  parts
    ..add(
      RoomPart(
        'street_tunnel_${id}_under',
        mesh: slab.build(),
        material: 'tunnel:$roadId',
        extras: {'street': 'tunnel', 'tunnel': id},
      ),
    )
    ..add(
      RoomPart(
        'street_tunnel_${id}_lampboxes',
        mesh: boxes.build(),
        material: 'tunnel:lining',
        extras: {'street': 'tunnel', 'tunnel': id},
      ),
    )
    ..add(
      RoomPart(
        'street_tunnel_${id}_lamps',
        mesh: lamps.build(),
        material: 'glow',
        extras: {'street': 'tunnelLamps', 'tunnel': id},
      ),
    );
}

/// A lamp's own face: its colour, nearly white.
int _tnGlow(int c) {
  int ch(int s) => ((c >> s & 255) * 0.45 + 255 * 0.55).round();
  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

extension on _TrackMesh {
  /// Triangle [a] [b] [c], turned to face [n].
  void _face(int a, int b, int c, Vector3 n) {
    Vector3 p(int i) => Vector3(_p[i * 3], _p[i * 3 + 1], _p[i * 3 + 2]);
    final pa = p(a), pb = p(b), pc = p(c);
    if (!_hasArea(pa.x, pa.y, pa.z, pb.x, pb.y, pb.z, pc.x, pc.y, pc.z)) {
      return;
    }
    final up = (pb - pa).cross(pc - pa).dot(n) >= 0;
    _i.addAll(up ? [a, b, c] : [a, c, b]);
  }

  /// The four-sided face [q] facing [n], each corner lit where it is.
  void _lit(
    List<Vector3> q,
    Vector3 n,
    int colour,
    _TunnelLit lit,
    double s,
    (double, double) Function(Vector3 p) uv,
  ) {
    final ix = [
      for (final p in q)
        () {
          final (u, v) = uv(p);
          return _v(p, n, u, v, lit.shade(colour, p, n, s));
        }(),
    ];
    _face(ix[0], ix[1], ix[2], n);
    _face(ix[0], ix[2], ix[3], n);
  }
}

/// Mouth [e]'s wall: from the ground its road comes in by up to a
/// little over the hill behind it, the tunnel's arch cut in it; concrete
/// with a coping and a painted band round the arch, or cut rock with a
/// concrete collar.
void _tunnelMouth(
  RoomDesign d,
  StreetNet net,
  TunnelEnd e,
  Map<String, RoomFinish> finishes,
  List<RoomPart> parts,
) {
  final st = net.streets[e.street];
  final rock = st.tunnel.mouth == TunnelMouth.rock;
  final t = tunnelSection(net, e.street, e.s);
  final up = Vector3(0, 1, 0);
  final out = Vector3(-e.wx, 0, -e.wz);
  double road(double o) =>
      streetSurfaceAt(d, net, e.street, e.s, o.clamp(-t.left, t.right));
  Vector3 at(double o, double p, double y) {
    final (x, z) = e.at(o, p);
    return Vector3(x, y, z);
  }

  // (Across: close together over the arch, where it turns.)
  final os = <double>{
    for (var j = 0; j <= _tnArch; j++)
      t.mid - t.half * math.cos(j / _tnArch * math.pi),
  };
  for (var o = t.right; o < e.right; o += 0.75) {
    os.add(o);
  }
  for (var o = -t.left; o > -e.left; o -= 0.75) {
    os.add(o);
  }
  final across = [...os, -e.left, e.right]..sort();
  final ground = [for (final o in across) tunnelStep(d, e, o)];
  final crown = tunnelWall + t.rise;
  final wallTop = [
    for (final (j, o) in across.indexed)
      () {
        final (front, back) = ground[j];
        var y = math.max(front, back) + 0.35;
        // (Never less than a good lintel over the arch.)
        if ((o - t.mid).abs() < t.half + 0.7) {
          y = math.max(y, road(o) + crown + 0.9);
        }
        return y;
      }(),
  ];
  double foot(int j) => ground[j].$1 - 0.5;

  final wall = _TrackMesh(), trim = _TrackMesh(), band = _TrackMesh();
  final strip = _TrackMesh();
  (double, double) uvFace(Vector3 q) =>
      ((q.x * -e.fz + q.z * e.fx) / 1.5, -q.y / 1.5);
  (double, double) uvTop(Vector3 q) => (q.x / 1.5, q.z / 1.5);
  // How far cut rock stands out of its wall there (0 round the arch).
  double bulge(double o, double y) {
    if (!rock) return 0;
    final h = y - road(o);
    final inside = math.max(
      (o - t.mid).abs() - t.half,
      h - tunnelRoofAt(t, o.clamp(-t.left, t.right)),
    );
    final f = ((inside - 0.4) / 1.2).clamp(0.0, 1.0);
    final a = _terrainNoise(o / 1.7 + 40, y / 1.1 + 9, 611);
    final b = _terrainNoise(o / 0.6 + 7, y / 2.4 + 3, 271);
    return f * (0.15 + 0.65 * a + 0.25 * b);
  }

  // (Rock in blocks up it, the same courses all the way across, so each
  // meets the next; concrete in two lifts. One joint is where the arch
  // springs, so the wall beside it shares its corner.)
  final low = rock ? 4 : 1;
  final high = rock
      ? [
          for (final (j, o) in across.indexed)
            math.max(1, ((wallTop[j] - road(o) - tunnelWall) / 0.95).ceil()),
        ].reduce(math.max)
      : 1;
  double level(int j, int r) {
    final o = across[j], f = foot(j), y = wallTop[j];
    final spring = road(o) + tunnelWall;
    final m = (o - t.mid).abs() < t.half + 0.05
        ? spring
        : math.min(spring, f + (y - f) * 0.7);
    return r <= low ? f + (m - f) * r / low : m + (y - m) * (r - low) / high;
  }

  for (var j = 0; j + 1 < across.length; j++) {
    final o0 = across[j], o1 = across[j + 1], m = (o0 + o1) / 2;
    if (o1 - o0 < 1e-6) continue;
    final open = m > -t.left && m < t.right;
    final t0 = wallTop[j], t1 = wallTop[j + 1];
    for (var r = 0; r < low + high; r++) {
      Vector3 p(int q, int k) {
        final o = across[q];
        var y = level(q, k);
        if (open) y = math.max(y, road(o) + tunnelRoofAt(t, o));
        return at(o, -bulge(o, y), y);
      }

      final a0 = p(j, r), a1 = p(j + 1, r);
      final b0 = p(j, r + 1), b1 = p(j + 1, r + 1);
      if (b0.y - a0.y < 1e-3 && b1.y - a1.y < 1e-3) continue;
      wall.quad(
        a0,
        a1,
        b1,
        b0,
        rock ? _tnRock[(_terrainHash(j, r, 97) * 3).floor() % 3] : _tnFace,
        facing: out,
        uvOf: uvFace,
      );
    }
    // Its top, back over the step in the land, and its back.
    final lip0 = rock ? -bulge(o0, t0) : -0.16;
    final lip1 = rock ? -bulge(o1, t1) : -0.16;
    final deep = tunnelMouthDeep;
    trim.quad(
      at(o0, lip0, t0),
      at(o1, lip1, t1),
      at(o1, deep, t1),
      at(o0, deep, t0),
      rock ? _tnRock[j % 3] : _tnCope,
      facing: up,
      uvOf: uvTop,
    );
    trim.quad(
      at(o0, deep, ground[j].$2 - 0.4),
      at(o1, deep, ground[j + 1].$2 - 0.4),
      at(o1, deep, t1),
      at(o0, deep, t0),
      rock ? _tnRock[j % 3] : _tnFace,
      facing: -out,
      uvOf: uvFace,
    );
    if (!rock) {
      // (The coping: a course proud of the wall along its top.)
      trim.quad(
        at(o0, lip0, t0 - 0.38),
        at(o1, lip1, t1 - 0.38),
        at(o1, lip1, t1),
        at(o0, lip0, t0),
        _tnCope,
        facing: out,
        uvOf: uvFace,
      );
      trim.quad(
        at(o0, 0, t0 - 0.38),
        at(o1, 0, t1 - 0.38),
        at(o1, lip1, t1 - 0.38),
        at(o0, lip0, t0 - 0.38),
        _tnWall,
        facing: -up,
        uvOf: uvTop,
      );
    }
  }
  // The wall's two ends.
  for (final (j, sg) in [(0, -1.0), (across.length - 1, 1.0)]) {
    final o = across[j];
    trim.quad(
      at(o, 0, foot(j)),
      at(o, tunnelMouthDeep, foot(j)),
      at(o, tunnelMouthDeep, wallTop[j]),
      at(o, 0, wallTop[j]),
      rock ? _tnRock[0] : _tnFace,
      facing: Vector3(-e.fz * sg, 0, e.fx * sg),
      uvOf: (q) => ((q.x * e.fx + q.z * e.fz) / 1.5, -q.y / 1.5),
    );
  }
  // Round the arch: a collar standing out of the wall, a painted band on
  // a concrete one.
  final ring = <(double, double, double, double)>[
    // (Across and up at the arch, and the way out from it.)
    (-t.left, -0.3, -1, 0),
    (-t.left, tunnelWall, -1, 0),
    for (var j = 1; j < _tnArch; j++)
      () {
        final c = -math.cos(j / _tnArch * math.pi),
            s = math.sin(j / _tnArch * math.pi);
        final nx = c / t.half, ny = s / t.rise;
        final l = math.sqrt(nx * nx + ny * ny);
        return (t.mid + c * t.half, tunnelWall + s * t.rise, nx / l, ny / l);
      }(),
    (t.right, tunnelWall, 1, 0),
    (t.right, -0.3, 1, 0),
  ];
  final proud = rock ? 0.7 : 0.14, wide = rock ? 0.55 : 0.5;
  for (var j = 0; j + 1 < ring.length; j++) {
    final (oa, ya, na, ma) = ring[j];
    final (ob, yb, nb, mb) = ring[j + 1];
    Vector3 p(double o, double y, double p) =>
        at(o, p, road(o.clamp(-t.left, t.right)) + y);
    final ia = p(oa, ya, -proud), ib = p(ob, yb, -proud);
    final xa = p(oa + na * wide, ya + ma * wide, -proud);
    final xb = p(ob + nb * wide, yb + mb * wide, -proud);
    (rock ? trim : band).quad(
      ia,
      ib,
      xb,
      xa,
      rock ? _tnCope : _tnBand,
      facing: out,
      uvOf: uvFace,
    );
    if (!rock) {
      // (A lit line round the arch in the lamps' colour.)
      Vector3 q(double o, double y, double n, double m, double w) =>
          p(o + n * w, y + m * w, -proud - 0.02);
      strip.quad(
        q(oa, ya, na, ma, 0.06),
        q(ob, yb, nb, mb, 0.06),
        q(ob, yb, nb, mb, 0.16),
        q(oa, ya, na, ma, 0.16),
        _tnGlow(st.tunnel.light.colour),
        facing: out,
      );
    }
    // (Its inner and outer sides.)
    final way = Vector3(-e.fz * (na + nb), ma + mb, e.fx * (na + nb));
    trim
      ..quad(
        ia,
        ib,
        p(ob, yb, 0),
        p(oa, ya, 0),
        _tnWall,
        facing: -way,
        uvOf: uvFace,
      )
      ..quad(
        xa,
        xb,
        p(ob + nb * wide, yb + mb * wide, 0),
        p(oa + na * wide, ya + ma * wide, 0),
        _tnFace,
        facing: way,
        uvOf: uvFace,
      );
  }
  finishes['phConcrete'] ??= _groundOr(d, 'phConcrete');
  final id = '${st.id}_${e.tunnel}';
  final name = 'street_tunnel_${id}_mouth_${e.inward > 0 ? 'start' : 'end'}';
  final extras = {'street': 'tunnelMouth', 'tunnel': id};
  parts
    ..add(
      RoomPart(
        name,
        mesh: wall.build(),
        material: rock ? 'tex:nt_rock' : 'phConcrete',
        extras: extras,
      ),
    )
    ..add(
      RoomPart(
        '${name}_trim',
        mesh: trim.build(),
        material: rock ? 'tex:nt_rock' : 'phConcrete',
        extras: extras,
      ),
    );
  if (!strip.isEmpty) {
    parts.add(
      RoomPart(
        '${name}_light',
        mesh: strip.build(),
        material: 'glow',
        extras: {'street': 'tunnelLamps', 'tunnel': id},
      ),
    );
  }
  if (!band.isEmpty) {
    parts.add(
      RoomPart(
        '${name}_band',
        mesh: band.build(),
        material: 'phConcrete',
        extras: extras,
      ),
    );
  }
}
