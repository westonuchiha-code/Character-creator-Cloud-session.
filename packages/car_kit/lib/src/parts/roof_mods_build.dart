part of 'extras_build.dart';

/// What stands on the roof for show (extras.dart): horn fins, a spike
/// crown, a mirror ball, air horns, a rack of coloured horns; flags and
/// whips on poles; a load lashed on two bars (a pod, luggage, a kayak,
/// a surfboard); a peak or a lit sign over the windscreen. All of it
/// stands on the roof as built, sized to it.

/// The texture of what is not the car's own paint, chrome or rubber
/// (the .glb's image `room:car_roof_show`): its tiles below, painted
/// here (our own, no words).
const roofShowTexture = 'car_roof_show';
const _rsPage = 64.0;
const _rsRubber = Tex(0, 4, 4, 4);
const _rsWhite = Tex(12, 4, 4, 4), _rsBand = Tex(16, 4, 4, 4);
const _rsStrap = Tex(20, 4, 4, 4), _rsRed = Tex(24, 4, 4, 4);
const _rsYellow = Tex(28, 4, 4, 4);
const _rsLeather = Tex(0, 8, 32, 24), _rsHide = Tex(12, 13, 8, 6);
const _rsMirror = Tex(32, 0, 32, 32);
const _rsCanvas = Tex(0, 32, 32, 16), _rsBoard = Tex(32, 32, 32, 16);
const _rsKayak = Tex(0, 48, 32, 16);
const _rsChecker = Tex(32, 48, 16, 16), _rsBolt = Tex(48, 48, 16, 16);

/// The horns' colours, one after the other.
const _hornColours = [
  0xFFE23B3B, 0xFFF08A2C, 0xFFF2D23A, 0xFF4CB85C, //
  0xFF3C8CE0, 0xFF7A4CC8, 0xFFE86AA8, 0xFFF4F0E6,
];

int _rsRgb(int r, int g, int b) =>
    0xFF000000 | r.clamp(0, 255) << 16 | g.clamp(0, 255) << 8 | b.clamp(0, 255);

int _rsHash(int x, int y) {
  var h = (x * 73856093) ^ (y * 19349663);
  h = (h ^ (h >> 13)) * 1274126177;
  return (h >> 16) & 255;
}

Uint32List _paintRoofShow() {
  final px = Uint32List(64 * 64);
  void fill(Tex t, int Function(int x, int y) c) {
    for (var y = 0; y < t.h; y++) {
      for (var x = 0; x < t.w; x++) {
        px[(t.y.toInt() + y) * 64 + t.x.toInt() + x] = c(x, y);
      }
    }
  }

  int plain(int c, int x, int y, [int n = 10]) {
    final k = _rsHash(x, y) % n - n ~/ 2;
    return _rsRgb((c >> 16 & 255) + k, (c >> 8 & 255) + k, (c & 255) + k);
  }

  // The horns' lacquer, a shine along each.
  for (final (i, c) in _hornColours.indexed) {
    fill(Tex(i * 4.0, 0, 4, 4), (x, y) => plain(c, x, y, 6));
  }
  fill(_rsRubber, (x, y) => plain(0xFF222326, x, y, 8));
  fill(_rsWhite, (x, y) => plain(0xFFECECE6, x, y, 6));
  fill(_rsBand, (x, y) => plain(0xFF3A3C42, x, y, 6));
  fill(_rsStrap, (x, y) => plain(x.isEven ? 0xFF2A2420 : 0xFF3A322C, x, y, 4));
  fill(_rsRed, (x, y) => plain(0xFFD8342C, x, y, 6));
  fill(_rsYellow, (x, y) => plain(0xFFF0C828, x, y, 6));
  // A suitcase: tan leather, darker at its edges, two straps across,
  // their buckles, a stitched seam.
  fill(_rsLeather, (x, y) {
    final edge = x < 2 || x > 29 || y < 2 || y > 21;
    final strap = (x > 7 && x < 11) || (x > 20 && x < 24);
    if (strap) {
      if (y > 9 && y < 13) return _rsRgb(214, 190, 96);
      return plain(0xFF4A3020, x, y, 8);
    }
    final seam = (y == 3 || y == 20) && x.isEven && !edge;
    if (seam) return _rsRgb(220, 196, 150);
    final v = _rsHash(x ~/ 2, y ~/ 2) % 16 - 8 - (edge ? 34 : 0);
    return _rsRgb(146 + v, 92 + v, 50 + v);
  });
  // A mirror ball: small square mirrors, each its own grey; some catch
  // the light, a few a colour.
  fill(_rsMirror, (x, y) {
    if (x % 4 == 3 || y % 4 == 3) return _rsRgb(70, 74, 84);
    final h = _rsHash(x ~/ 4 + 3, y ~/ 4 + 7);
    if (h > 236) return _rsRgb(255, 255, 255);
    if (h > 222) return _rsRgb(255, 190, 228);
    if (h > 208) return _rsRgb(170, 226, 255);
    if (h > 196) return _rsRgb(255, 240, 170);
    final v = 150 + h % 80;
    return _rsRgb(v, v + 4, v + 12);
  });
  // A duffel's canvas: olive, woven, a darker band.
  fill(_rsCanvas, (x, y) {
    final v = ((x + y).isEven ? 0 : -14) + _rsHash(x, y) % 8;
    if (y > 5 && y < 9) return _rsRgb(60 + v, 62 + v, 40 + v);
    return _rsRgb(112 + v, 118 + v, 70 + v);
  });
  // A surfboard: cream, three stripes down its length.
  fill(_rsBoard, (x, y) {
    final v = _rsHash(x, y) % 6;
    if (y == 7 || y == 8) return _rsRgb(226 + v, 70 + v, 60);
    if (y == 5 || y == 10) return _rsRgb(40 + v, 150 + v, 190 + v);
    return _rsRgb(238 + v, 230 + v, 204 + v);
  });
  // A kayak's hull: orange, a pale keel line, scuffs.
  fill(_rsKayak, (x, y) {
    final v = _rsHash(x, y) % 10 - 5;
    if (y == 7 || y == 8) return _rsRgb(250 + v, 214 + v, 150 + v);
    if (_rsHash(x ~/ 3, y) > 244) return _rsRgb(240 + v, 170 + v, 110 + v);
    return _rsRgb(236 + v, 112 + v, 34 + v);
  });
  // The flags: a chequered one, and a yellow bolt on violet.
  fill(_rsChecker, (x, y) {
    final on = (x ~/ 4 + y ~/ 4).isEven;
    final v = _rsHash(x, y) % 8;
    return on ? _rsRgb(26 + v, 26 + v, 30 + v) : _rsRgb(236 + v, 236 + v, 230);
  });
  const bolt = [
    '................',
    '.........###....',
    '........###.....',
    '.......###......',
    '......###.......',
    '.....#######....',
    '....########....',
    '........###.....',
    '.......###......',
    '......###.......',
    '.....###........',
    '....###.........',
    '....##..........',
    '....#...........',
    '................',
    '................',
  ];
  fill(_rsBolt, (x, y) {
    final v = _rsHash(x, y) % 8;
    if (bolt[y][x] == '#') return _rsRgb(246 + v, 214 + v, 48);
    if (x == 0 || x == 15 || y == 0 || y == 15) return _rsRgb(246, 214, 48);
    return _rsRgb(96 + v, 52 + v, 150 + v);
  });
  return px;
}

void _registerRoofShow() => roomTextures.putIfAbsent(
  roofShowTexture,
  () => RoomTexture.made(roofShowTexture, 64, 64, _paintRoofShow),
);

/// [lit] (the interior parts' lit page) with the sign's words glowing:
/// its letters amber, their board dark (a lit sign over the
/// windscreen).
void litVisorSign(Uint32List lit) {
  for (var y = 0; y < signTile.h.toInt(); y++) {
    for (var x = 0; x < signTile.w.toInt(); x++) {
      final i = (signTile.y.toInt() + y) * pageTexels + signTile.x.toInt() + x;
      // (The letters are the tile's cream.)
      lit[i] = lit[i] == 0xFFFFF3D0 ? 0xFFFFB42E : 0xFF160C06;
    }
  }
}

/// The roof as built: where it runs, how wide, how high.
class _Roof {
  _Roof(this.mount, this.edge, this.top);
  final PanelMount mount;

  /// Its right edge, front to back.
  final List<Vector3> edge;
  final ShellProbe top;
  double get xf => edge.first.x;
  double get xr => edge.last.x;
  double get len => xf - xr;
  double get mid => (xf + xr) / 2;

  Vector3 _edgeAt(double x) {
    if (x >= xf) return edge.first;
    if (x <= xr) return edge.last;
    for (var i = 0; i + 1 < edge.length; i++) {
      final a = edge[i], b = edge[i + 1];
      if (x <= a.x && x >= b.x) {
        final t = (a.x - b.x).abs() < 1e-9 ? 0.0 : (a.x - x) / (a.x - b.x);
        return a + (b - a) * t;
      }
    }
    return edge.last;
  }

  /// Half its width at [x].
  double half(double x) => _edgeAt(x).z;

  /// Its narrowest half between [x0] and [x1].
  double halfOver(double x0, double x1) {
    var h = math.min(half(x0), half(x1));
    for (final p in edge) {
      if (p.x > math.min(x0, x1) && p.x < math.max(x0, x1)) {
        h = math.min(h, p.z);
      }
    }
    return h;
  }

  /// Its skin's height at ([x], [z]).
  double y(double x, double z) {
    final h = half(x);
    final zz = z.clamp(-h, h).toDouble();
    return top.at(x.clamp(xr, xf).toDouble(), zz) ??
        _edgeAt(x).y + mount.crownAt(zz);
  }

  /// The highest of it under the span from [x0] to [x1], [z0] to [z1].
  double over(double x0, double x1, double z0, double z1) {
    var best = -double.infinity;
    for (var i = 0; i <= 4; i++) {
      for (var j = 0; j <= 4; j++) {
        best = math.max(
          best,
          y(x0 + (x1 - x0) * i / 4, z0 + (z1 - z0) * j / 4),
        );
      }
    }
    return best;
  }
}

extension _RoofMods on _Extras {
  _Roof? _roofOf() {
    final mount = m.find(MountKind.roof);
    if (mount is! PanelMount) return null;
    final edge = [
      for (final p in mount.outline)
        if (p.z > 0) p,
    ]..sort((p, q) => q.x.compareTo(p.x));
    if (edge.length < 2 || edge.first.x - edge.last.x < 0.2) return null;
    return _Roof(mount, edge, _top);
  }

  Facets _rs() => Facets(page: _rsPage);

  void _room(String name, Facets f) {
    if (f.isEmpty) return;
    _registerRoofShow();
    out.add(
      CarPiece(name, f.build(), room: 'tex:$roofShowTexture', extra: true),
    );
  }

  void roofMods() {
    final r = _roofOf();
    if (r != null) {
      switch (e.roofShow) {
        case RoofShow.none:
          break;
        case RoofShow.hornFins:
          _hornFins(r);
        case RoofShow.spikeCrown:
          _spikeCrown(r);
        case RoofShow.mirrorBall:
          _mirrorBall(r);
        case RoofShow.airHorns:
          _airHorns(r);
        case RoofShow.hornRack:
          _hornRack(r);
        case RoofShow.rollCage:
          _rollCage(r);
      }
      switch (e.roofPoles) {
        case RoofPoles.none:
          break;
        case RoofPoles.flags:
          _flags(r);
        case RoofPoles.whips:
          _whips(r);
        case RoofPoles.radio:
          _radio(r);
      }
      if (e.roofLoad != RoofLoad.none) _roofLoad(r);
    }
    if (e.sunVisor != SunVisor.none) _sunVisor();
  }

  // --- Fins and spikes -----------------------------------------------------------

  /// A fin standing along the roof at [z] (on the side [k]) from [x0],
  /// its low end, to [x1], where it stands [h] high and is swept
  /// [sweep] on past its foot.
  void _roofFin(
    Facets f,
    _Roof r,
    double x0,
    double x1,
    double z,
    double h,
    double sweep,
    double k,
    Cover cover,
  ) {
    const n = 4;
    final dir = x1 > x0 ? 1.0 : -1.0;
    final bo = <Vector3>[], to = <Vector3>[];
    final ti = <Vector3>[], bi = <Vector3>[];
    for (var i = 0; i <= n; i++) {
      final t = i / n;
      final x = x0 + (x1 - x0) * t;
      final tb = 0.06 - 0.02 * t;
      final yo = r.y(x, z + k * tb / 2) + flushGap;
      final yi = r.y(x, z - k * tb / 2) + flushGap;
      final ht = h * math.pow(t, 1.6);
      final xt = x + dir * sweep * t * t;
      final zt = z - k * 0.035 * t;
      final yt = math.max(yo, yi) + ht;
      bo.add(Vector3(x, yo, z + k * tb / 2));
      bi.add(Vector3(x, yi, z - k * tb / 2));
      to.add(i == 0 ? bo.last : Vector3(xt, yt, zt + k * 0.007));
      ti.add(i == 0 ? bi.last : Vector3(xt, yt, zt - k * 0.007));
    }
    for (var i = 0; i < n; i++) {
      final j = i + 1;
      f.face([bo[i], bo[j], to[j], to[i]], cover, toward: Vector3(0, 0.2, k));
      f.face([bi[i], bi[j], ti[j], ti[i]], cover, toward: Vector3(0, 0.2, -k));
      f.face([to[i], to[j], ti[j], ti[i]], cover, toward: Vector3(-dir, 1, 0));
    }
    f.face([bo[n], to[n], ti[n], bi[n]], cover, toward: Vector3(dir, 0, 0));
  }

  void _hornFins(_Roof r) {
    final f = _facets();
    for (final k in [1.0, -1.0]) {
      // Tall ones swept back off the roof's back corners, shorter
      // horns reaching forward over the windscreen's.
      final back = math.min(0.5, r.len * 0.46);
      final zr = k * (r.halfOver(r.xr, r.xr + back) - 0.07);
      _roofFin(f, r, r.xr + back, r.xr + 0.02, zr, 0.26, 0.13, k, skin.plain);
      final fore = math.min(0.32, r.len * 0.3);
      final zf = k * (r.halfOver(r.xf - fore, r.xf) - 0.07);
      _roofFin(f, r, r.xf - fore, r.xf - 0.03, zf, 0.15, 0.07, k, skin.plain);
    }
    _add('roof.fins', f, paint: true);
  }

  void _spikeCrown(_Roof r) {
    final f = _facets(), horns = _facets();
    // A row of spikes down each edge, a row of blades down the middle,
    // and two horns curling up over the windscreen.
    final n = (r.len / 0.2).round().clamp(3, 7);
    final step = (r.len - 0.3) / (n - 1);
    for (var i = 0; i < n; i++) {
      final x = r.xr + 0.06 + step * i;
      for (final k in [1.0, -1.0]) {
        final z = k * (r.half(x) - 0.06);
        final h = i.isEven ? 0.2 : 0.13;
        // (Its foot level on the roof's highest point under it, then
        // leaning: a foot that leans from the start dips into the
        // roof.)
        final foot = Vector3(
          x,
          r.over(x - 0.04, x + 0.04, z - 0.04, z + 0.04) + flushGap,
          z,
        );
        f.loft(
          _tube(
            [
              foot,
              foot + Vector3(0, 0.022, 0),
              foot + Vector3(-0.05, h, k * 0.045),
            ],
            [0.04, 0.036, 0.0015],
            4,
          ),
          skin.plain,
          open: 'first',
        );
      }
      if (i + 1 < n) {
        final xm = x + step / 2;
        final y = r.y(xm, 0) + flushGap;
        final tip = Vector3(xm - 0.07, y + (i.isEven ? 0.16 : 0.22), 0);
        final back = xm - math.min(0.06, step * 0.4);
        final fore = xm + math.min(0.07, step * 0.4);
        for (final k in [1.0, -1.0]) {
          f.face(
            [
              Vector3(fore, r.y(fore, 0) + flushGap, 0),
              Vector3(back, r.y(back, 0) + flushGap, k * 0.022),
              tip,
            ],
            skin.plain,
            toward: Vector3(0, 0.2, k),
          );
        }
        f.face(
          [
            Vector3(back, r.y(back, 0) + flushGap, 0.022),
            Vector3(back, r.y(back, 0) + flushGap, -0.022),
            tip,
          ],
          skin.plain,
          toward: Vector3(-1, 0, 0),
        );
      }
    }
    for (final k in [1.0, -1.0]) {
      final x = r.xf - 0.1;
      final z = k * math.max(0.1, r.half(x) * 0.52);
      final o = Vector3(
        x,
        r.over(x - 0.04, x + 0.04, z - 0.04, z + 0.04) + flushGap,
        z,
      );
      horns.loft(
        _tube(
          [
            o,
            o + Vector3(0.0, 0.025, 0.0),
            o + Vector3(0.0, 0.09, k * 0.05),
            o + Vector3(0.02, 0.18, k * 0.085),
            o + Vector3(0.07, 0.26, k * 0.08),
            o + Vector3(0.13, 0.31, k * 0.05),
          ],
          const [0.04, 0.04, 0.036, 0.027, 0.015, 0.002],
          5,
        ),
        _chrome,
        open: 'first',
      );
    }
    _add('roof.crown', f, paint: true);
    _add('roof.crown.horns', horns);
  }

  // --- An outside roll cage ------------------------------------------------------

  void _rollCage(_Roof r) {
    final f = _facets();
    const rad = 0.019, off = 0.05;
    void tube(List<Vector3> path) => f.loft(
      _tube(path, [for (final _ in path) rad], 5),
      _trim,
      open: 'both',
    );
    Vector3 corner(double x, double k) {
      final z = k * (r.half(x) - 0.035);
      return Vector3(x, r.over(x - 0.03, x + 0.03, z - 0.03, z + 0.03), z);
    }

    final xs = [r.xf - 0.06, r.mid, r.xr + 0.06];
    final tops = <double>[];
    for (final x in xs) {
      final h = r.half(x) - 0.035;
      tops.add(r.over(x - 0.03, x + 0.03, -h, h) + off);
    }
    for (final (i, x) in xs.indexed) {
      final h = r.half(x) - 0.035;
      // A hoop across, level over the roof's crown, a foot under each
      // end.
      tube([Vector3(x, tops[i], -h), Vector3(x, tops[i], h)]);
      for (final k in [1.0, -1.0]) {
        final c = corner(x, k);
        tube([
          Vector3(x, c.y + flushGap, k * h),
          Vector3(x, tops[i] - rad - flushGap, k * h),
        ]);
      }
    }
    // A rail along each edge, hoop to hoop.
    for (final k in [1.0, -1.0]) {
      for (var i = 0; i + 1 < xs.length; i++) {
        final a = xs[i], b = xs[i + 1];
        tube([
          Vector3(a - rad - flushGap, tops[i], k * (r.half(a) - 0.035)),
          Vector3(b + rad + flushGap, tops[i + 1], k * (r.half(b) - 0.035)),
        ]);
      }
    }
    _add('roof.cage', f);
    // A stay from the front hoop down each windscreen pillar (a piece
    // of its own: it stays on the pillar when the cage is knocked
    // about).
    final g = _facets();
    void stay(List<Vector3> path) => g.loft(
      _tube(path, [for (final _ in path) rad], 5),
      _trim,
      open: 'both',
    );
    final screen = _piece('glass.windscreen');
    if (screen != null) {
      final pts = _points(screen);
      for (final k in [1.0, -1.0]) {
        final side = [
          for (final p in pts)
            if (p.z * k > 0.05) p,
        ];
        if (side.length < 2) continue;
        final top = side.reduce((a, b) => a.y >= b.y ? a : b);
        final foot = side.reduce(
          (a, b) => a.y < b.y - 1e-6 || (a.y < b.y + 1e-6 && a.z * k > b.z * k)
              ? a
              : b,
        );
        final out = Vector3(0.035, 0.035, k * 0.045);
        final h = r.half(xs.first) - 0.035;
        stay([
          Vector3(xs.first + rad + flushGap, tops.first, k * h),
          top + out,
          foot + out,
        ]);
      }
    }
    if (!g.isEmpty) _add('roof.cage.stays', g);
  }

  // --- A mirror ball -------------------------------------------------------------

  void _mirrorBall(_Roof r) {
    const rad = 0.16;
    final x = r.mid, y0 = r.y(x, 0) + flushGap;
    final post = _facets();
    post.loft(
      _tube(
        [Vector3(x, y0, 0), Vector3(x, y0 + 0.012, 0)],
        const [0.06, 0.05],
        6,
      ),
      _black,
      open: 'first',
    );
    post.loft(
      _tube(
        [Vector3(x, y0 + 0.012, 0), Vector3(x, y0 + 0.075, 0)],
        const [0.014, 0.014],
        5,
      ),
      _chrome,
      open: 'both',
    );
    _add('roof.ball.post', post);
    final c = Vector3(x, y0 + 0.07 + rad, 0);
    final ball = _rs();
    const lat = [-90.0, -52.0, -18.0, 18.0, 52.0, 90.0];
    ball.loft([
      for (final a in lat)
        [
          for (var s = 0; s < 8; s++)
            c +
                Vector3(
                  math.max(0.002, rad * math.cos(a * math.pi / 180)) *
                      math.cos(s * math.pi / 4),
                  rad * math.sin(a * math.pi / 180),
                  math.max(0.002, rad * math.cos(a * math.pi / 180)) *
                      math.sin(s * math.pi / 4),
                ),
        ],
    ], const Fitted(_rsMirror, density: 150));
    _room('roof.ball', ball);
  }

  // --- Horns ---------------------------------------------------------------------

  /// A trumpet from [from] along [dir], [len] long, its bell [bell]
  /// wide.
  void _trumpet(
    Facets f,
    Vector3 from,
    Vector3 dir,
    double len,
    double bell,
    Cover cover,
    Cover mouth,
  ) {
    f.loft(
      _tube(
        [
          from,
          from + dir * (len * 0.62),
          from + dir * (len * 0.88),
          from + dir * len,
        ],
        [bell * 0.3, bell * 0.34, bell * 0.58, bell],
        6,
      ),
      cover,
      cap: mouth,
      open: 'first',
    );
  }

  void _airHorns(_Roof r) {
    // A row of five across the roof's front, on a bar, each longer than
    // the last.
    final f = _facets();
    final run = math.min(0.5, r.len * 0.55);
    final half = math.min(0.26, r.halfOver(r.xf - run, r.xf) - 0.1);
    final xb = r.xf - run;
    final y = r.over(xb - 0.03, r.xf, -half, half) + flushGap + 0.062;
    for (var i = 0; i < 5; i++) {
      final z = half * (i - 2) / 2;
      _trumpet(
        f,
        Vector3(xb, y, z),
        Vector3(1, 0, 0),
        run * (0.6 + 0.09 * i),
        0.052,
        _chrome,
        _black,
      );
    }
    f.box(
      Vector3(xb - 0.025, y - 0.02, -half - 0.03),
      Vector3(xb + 0.02, y + 0.02, half + 0.03),
      _chrome,
    );
    for (final k in [1.0, -1.0]) {
      final z = k * (half + 0.01);
      final foot = r.y(xb, z) + flushGap;
      f.box(
        Vector3(xb - 0.015, foot, z - 0.012),
        Vector3(xb + 0.01, y - 0.02 - flushGap, z + 0.012),
        _black,
        skip: const {'+y', '-y'},
      );
    }
    _add('roof.horns', f);
  }

  void _hornRack(_Roof r) {
    // A frame across the roof's back, a row of coloured horns in it
    // pointing back, long and short.
    final x = r.xr + math.min(0.16, r.len * 0.2);
    final half = r.halfOver(r.xr, x + 0.05) - 0.07;
    final frame = _facets(), horns = _rs();
    final yb = r.over(x - 0.03, x + 0.03, -half, half) + flushGap;
    final n = (2 * half / 0.085).floor().clamp(4, 8);
    for (final k in [1.0, -1.0]) {
      final z = k * half;
      frame.box(
        Vector3(x - 0.014, r.y(x, z) + flushGap, z - 0.014),
        Vector3(x + 0.014, yb + 0.17, z + 0.014),
        _chrome,
        skip: const {'-y'},
      );
    }
    for (final dy in [0.05, 0.156]) {
      frame.box(
        Vector3(x - 0.012, yb + dy - 0.012, -half + 0.014 + flushGap),
        Vector3(x + 0.012, yb + dy + 0.012, half - 0.014 - flushGap),
        _chrome,
        skip: const {'-z', '+z'},
      );
    }
    for (var i = 0; i < n; i++) {
      final z = (half - 0.06) * (2 * i / (n - 1) - 1);
      final c = Tex(4.0 * (i % _hornColours.length), 0, 4, 4);
      _trumpet(
        horns,
        Vector3(x + 0.02, yb + 0.103, z),
        Vector3(-1, 0.06, 0).normalized(),
        i.isEven ? 0.36 : 0.26,
        0.038,
        Fitted(c),
        const Fitted(_rsRubber),
      );
    }
    _add('roof.hornRack', frame);
    _room('roof.hornRack.horns', horns);
  }

  // --- Poles ---------------------------------------------------------------------

  /// Where a pole stands: a back corner of the roof.
  Vector3 _poleFoot(_Roof r, double k) {
    final x = r.xr + 0.05;
    final z = k * (r.halfOver(r.xr, r.xr + 0.1) - 0.045);
    return Vector3(x, r.y(x, z) + flushGap, z);
  }

  void _flags(_Roof r) {
    final poles = _facets(), cloth = _rs();
    for (final k in [1.0, -1.0]) {
      final foot = _poleFoot(r, k);
      final tip = foot + Vector3(-0.1, 0.95, 0);
      poles.loft(
        _tube([foot, foot + Vector3(0, 0.03, 0)], const [0.02, 0.016], 5),
        _black,
        open: 'first',
      );
      poles.loft(
        _tube([foot + Vector3(0, 0.03, 0), tip], const [0.012, 0.009], 4),
        _chrome,
        open: 'first',
      );
      // The flag flies back off the pole's top, in four lengths, a wave
      // along it; both its faces.
      final dir = (tip - foot).normalized();
      const w = 0.36, h = 0.24, seg = 4;
      final tile = k > 0 ? _rsChecker : _rsBolt;
      Vector3 at(int i, double v) {
        final wave = i == 0 ? 0.0 : 0.022 * math.sin(i * 1.9 + (k > 0 ? 0 : 1));
        return tip -
            dir * (0.01 + h * v) +
            Vector3(-0.008 - w * i / seg, -0.012 * i * i / seg, wave);
      }

      for (var i = 0; i < seg; i++) {
        final quad = [at(i, 0), at(i + 1, 0), at(i + 1, 1), at(i, 1)];
        final u0 = i / seg, u1 = (i + 1) / seg;
        for (final side in [1.0, -1.0]) {
          cloth.face(
            quad,
            Mapped((p) {
              final q = quad.indexWhere((c) => (c - p).length < 1e-6);
              final u = q == 0 || q == 3 ? u0 : u1;
              final v = q < 2 ? 0.0 : 1.0;
              return tile.at(side > 0 ? u : 1 - u, v);
            }),
            toward: Vector3(0, 0, side),
          );
        }
      }
    }
    _add('roof.poles', poles);
    _room('roof.poles.flags', cloth);
  }

  void _whips(_Roof r) {
    final f = _facets(), tips = _rs();
    for (final k in [1.0, -1.0]) {
      final foot = _poleFoot(r, k);
      // A sprung foot, the whip bending back to its tip, a ball on it.
      f.loft(
        _tube([foot, foot + Vector3(0, 0.05, 0)], const [0.017, 0.013], 5),
        _black,
        open: 'first',
      );
      const length = 1.35, parts = 5;
      final path = [
        for (var i = 0; i <= parts; i++)
          foot +
              Vector3(
                -0.34 * (i / parts) * (i / parts),
                0.05 + length * i / parts,
                0,
              ),
      ];
      f.loft(
        _tube(path, [
          for (var i = 0; i <= parts; i++) 0.011 - 0.006 * i / parts,
        ], 4),
        _chrome,
        open: 'first',
      );
      final tip = path.last;
      tips.box(
        tip - Vector3.all(0.024),
        tip + Vector3.all(0.024),
        Fitted(k > 0 ? _rsRed : _rsYellow),
      );
    }
    _add('roof.poles', f);
    _room('roof.poles.tips', tips);
  }

  void _radio(_Roof r) {
    // Three masts down the middle of the roof's back half: a tall one
    // with a coil, a short stub, a long thin one.
    final f = _facets();
    final span = math.min(0.5, r.len * 0.45);
    const set = [(0.0, 0.85, true), (0.5, 0.3, false), (1.0, 0.6, true)];
    for (final (t, h, coil) in set) {
      final x = r.xr + 0.07 + span * t;
      final foot = Vector3(x, r.y(x, 0) + flushGap, 0);
      f.loft(
        _tube([foot, foot + Vector3(0, 0.025, 0)], const [0.022, 0.016], 5),
        _black,
        open: 'first',
      );
      final lean = Vector3(-0.12 * h, h, 0);
      f.loft(
        _tube(
          [foot + Vector3(0, 0.025, 0), foot + lean],
          const [0.01, 0.006],
          4,
        ),
        _chrome,
        open: 'first',
      );
      if (coil) {
        final a = foot + lean * 0.32, b = foot + lean * 0.42;
        f.loft(_tube([a, b], const [0.02, 0.02], 5), _black);
      }
    }
    _add('roof.poles', f);
  }

  // --- A load on two bars --------------------------------------------------------

  void _roofLoad(_Roof r) {
    final bars = _facets(), load = _rs();
    // Two bars across the roof, each on two feet, level with each
    // other.
    final reach = math.min(0.36, r.len * 0.3);
    final xs = [r.mid + reach, r.mid - reach];
    final half = r.halfOver(xs[1] - 0.03, xs[0] + 0.03) - 0.035;
    var top = 0.0;
    for (final x in xs) {
      top = math.max(top, r.over(x - 0.02, x + 0.02, -half, half));
    }
    final yb = top + flushGap + 0.04;
    // (Only what shows of each bar: its ends, either side of the
    // load lying on it.)
    final w = math.min(0.3, half - 0.04);
    final (double, double) under = switch (e.roofLoad) {
      RoofLoad.none => (0, 0),
      RoofLoad.pod => (
        -math.min(0.36, half - 0.02),
        math.min(0.36, half - 0.02),
      ),
      RoofLoad.luggage => (-w - 0.02, w * 0.3 + 0.22),
      RoofLoad.kayak => (-0.314, 0.314),
      RoofLoad.surfboard => (-0.284, 0.284),
      RoofLoad.tentBox => (
        -math.min(0.5, half + 0.06),
        math.min(0.5, half + 0.06),
      ),
      RoofLoad.boards => (-0.19, 0.19),
    };
    for (final x in xs) {
      for (final (z0, z1, k) in [
        (-half - 0.02, under.$1 - 0.004, -1.0),
        (under.$2 + 0.004, half + 0.02, 1.0),
      ]) {
        if (z1 - z0 < 0.01) {
          // (A load wider than the roof: the bar's end is under it, a
          // pad on its foot.)
          final z = k * (half - 0.02);
          bars.box(
            Vector3(x - 0.018, yb, z - 0.022),
            Vector3(x + 0.018, yb + 0.022, z + 0.022),
            _black,
            skip: const {'+y', '-y'},
          );
          continue;
        }
        bars.box(
          Vector3(x - 0.018, yb, z0),
          Vector3(x + 0.018, yb + 0.022, z1),
          _black,
        );
      }
      for (final k in [1.0, -1.0]) {
        final z = k * (half - 0.02);
        bars.box(
          Vector3(x - 0.016, r.y(x, z) + flushGap, z - 0.02),
          Vector3(x + 0.016, yb - flushGap, z + 0.02),
          _black,
          skip: const {'+y', '-y'},
        );
      }
    }
    _add('roof.load.bars', bars);
    final y = yb + 0.022 + flushGap;
    const strap = Fitted(_rsStrap);
    void straps(double h, double w, {double z = 0}) {
      for (final x in xs) {
        load.box(
          Vector3(x - 0.014, y, z - w - 0.004),
          Vector3(x + 0.014, y + h + 0.004, z + w + 0.004),
          strap,
          // (A band over the load: its ends are open, the load runs
          // through.)
          skip: const {'-y', '-x', '+x'},
        );
      }
    }

    switch (e.roofLoad) {
      case RoofLoad.none:
        break;
      case RoofLoad.pod:
        // A long box, rounded, drawn down to its nose; a dark band
        // round its waist.
        final len = math.max(2 * reach + 0.3, math.min(1.5, r.len + 0.3));
        final w = math.min(0.36, half - 0.02);
        const h = 0.27;
        final x0 = r.mid - len * 0.52, x1 = r.mid + len * 0.48;
        List<Vector3> ring(double x, double s, double lift) => [
          for (final (a, b) in const [
            (-1.0, 0.0), (-0.86, 0.5), (-0.6, 1.0), (0.6, 1.0), //
            (0.86, 0.5), (1.0, 0.0),
          ])
            Vector3(x, y + lift + h * s * b, w * s * a),
        ];
        final st = [
          (x0, 0.55, 0.05),
          (x0 + len * 0.1, 0.9, 0.012),
          (x0 + len * 0.4, 1.0, 0.0),
          (x1 - len * 0.25, 0.9, 0.0),
          (x1 - len * 0.06, 0.6, 0.02),
          (x1, 0.25, 0.06),
        ];
        final rings = [for (final (x, s, l) in st) ring(x, s, l)];
        for (var i = 0; i + 1 < rings.length; i++) {
          final a = rings[i], b = rings[i + 1];
          for (var q = 0; q + 1 < a.length; q++) {
            final c = (a[q] + a[q + 1] + b[q] + b[q + 1]) / 4.0;
            load.face(
              [a[q], b[q], b[q + 1], a[q + 1]],
              Fitted(q == 0 || q == 4 ? _rsBand : _rsWhite),
              toward: Vector3(0, c.y - y - h * 0.3, c.z),
            );
          }
        }
        load.face(
          rings.first,
          const Fitted(_rsWhite),
          toward: Vector3(-1, 0, 0),
        );
        load.face(rings.last, const Fitted(_rsWhite), toward: Vector3(1, 0, 0));
      case RoofLoad.luggage:
        // A big case lying flat, a smaller one on it, a duffel beside
        // them; strapped down.
        final l = math.max(reach + 0.14, 0.34);
        load.box(
          Vector3(r.mid - l, y, -w - 0.02),
          Vector3(r.mid + l, y + 0.2, w * 0.3),
          const Fitted(_rsHide),
          skip: const {'-y'},
          covers: const {'+y': Whole(_rsLeather)},
        );
        load.box(
          Vector3(r.mid - l * 0.62, y + 0.2 + flushGap, -w + 0.01),
          Vector3(r.mid + l * 0.45, y + 0.33, w * 0.16),
          const Fitted(_rsHide),
          skip: const {'-y'},
          covers: const {'+y': Whole(_rsLeather)},
        );
        final zc = w * 0.3 + 0.115;
        load.loft([
          for (final (dx, s) in const [
            (-1.0, 0.45), (-0.86, 1.0), (0.86, 1.0), (1.0, 0.45), //
          ])
            [
              for (var q = 0; q < 6; q++)
                Vector3(
                  r.mid + l * 0.92 * dx,
                  y + 0.105 + 0.1 * s * math.sin((q + 0.5) * math.pi / 3),
                  zc + 0.105 * s * math.cos((q + 0.5) * math.pi / 3),
                ),
            ],
        ], const Fitted(_rsCanvas, density: 60));
      case RoofLoad.tentBox:
        // A roof tent folded away: a canvas skirt under a hard lid that
        // overhangs it, strapped shut.
        final l = math.max(reach + 0.16, math.min(0.64, r.len * 0.5 + 0.1));
        final wt = math.min(0.5, half + 0.06) - 0.014;
        load.box(
          Vector3(r.mid - l, y, -wt),
          Vector3(r.mid + l, y + 0.075, wt),
          const Fitted(_rsCanvas, density: 60),
          skip: const {'+y'},
        );
        load.box(
          Vector3(r.mid - l - 0.012, y + 0.075, -wt - 0.012),
          Vector3(r.mid + l + 0.012, y + 0.19, wt + 0.012),
          const Fitted(_rsRubber),
          covers: const {'+y': Fitted(_rsBand)},
        );
        straps(0.19, wt + 0.014);
      case RoofLoad.boards:
        // Two traction boards, one on the other, ribbed across.
        const lb = 0.56, wb = 0.165;
        for (final (i, tile) in const [_rsRed, _rsYellow].indexed) {
          final y0 = y + i * (0.034 + flushGap), dx = i * 0.05;
          load.box(
            Vector3(r.mid - lb + dx, y0, -wb),
            Vector3(r.mid + lb + dx, y0 + 0.034, wb),
            Fitted(tile),
            skip: i == 0 ? const {'+y'} : const {'-y'},
          );
        }
        for (var q = 0; q < 6; q++) {
          final x = r.mid + 0.05 - lb + 0.1 + (2 * lb - 0.2) * q / 5;
          // (Not under a strap.)
          if (xs.any((b) => (x - b).abs() < 0.04)) continue;
          load.box(
            Vector3(x - 0.02, y + 0.071 + flushGap, -wb + 0.02),
            Vector3(x + 0.02, y + 0.083, wb - 0.02),
            const Fitted(_rsYellow),
            skip: const {'-y'},
          );
        }
        straps(0.074, wb + 0.006);
      case RoofLoad.kayak:
        // Its hull up, pointed at both ends, lashed across both bars.
        const len = 2.3, w = 0.3, h = 0.24;
        final rings = [
          for (final t in const [0.0, 0.08, 0.25, 0.5, 0.75, 0.92, 1.0])
            () {
              final s = math.sqrt(math.max(0.0, 1 - math.pow(2 * t - 1, 2)));
              final ww = math.max(0.006, w * s), hh = math.max(0.03, h * s);
              final x = r.mid - len / 2 + len * t;
              return [
                for (final (a, b) in const [
                  (-1.0, 0.0), (-0.8, 0.62), (0.0, 1.0), (0.8, 0.62), //
                  (1.0, 0.0),
                ])
                  Vector3(x, y + hh * b, ww * a),
              ];
            }(),
        ];
        for (var i = 0; i + 1 < rings.length; i++) {
          final a = rings[i], b = rings[i + 1];
          for (var q = 0; q + 1 < a.length; q++) {
            final c = (a[q] + a[q + 1] + b[q] + b[q + 1]) / 4.0;
            load.face(
              [a[q], b[q], b[q + 1], a[q + 1]],
              const Fitted(_rsKayak, turn: true),
              toward: Vector3(0, c.y - y - 0.02, c.z),
            );
          }
        }
        // (Its deck, underneath.)
        for (var i = 0; i + 1 < rings.length; i++) {
          final a = rings[i], b = rings[i + 1];
          load.face(
            [a.first, b.first, b.last, a.last],
            const Fitted(_rsKayak, turn: true),
            toward: Vector3(0, -1, 0),
          );
        }
        straps(0.245, 0.31);
      case RoofLoad.surfboard:
        // A board, its fin up and forward; a second, shorter, on it.
        for (final (lift, len, w, z) in const [
          (0.0, 1.95, 0.25, -0.02),
          (0.062, 1.7, 0.23, 0.03),
        ]) {
          final x0 = r.mid - len / 2 - (lift > 0 ? 0.05 : 0);
          final rings = [
            for (final (t, s) in const [
              (0.0, 0.12), (0.1, 0.62), (0.35, 1.0), (0.7, 0.92), //
              (0.92, 0.5), (1.0, 0.06),
            ])
              [
                Vector3(x0 + len * t, y + lift + 0.026, z - w * s),
                Vector3(x0 + len * t, y + lift + 0.052, z),
                Vector3(x0 + len * t, y + lift + 0.026, z + w * s),
                Vector3(x0 + len * t, y + lift, z),
              ],
          ];
          load.loft(rings, const Fitted(_rsBoard, turn: true, density: 16));
          // (Its fin: up, near the front end.)
          final xf = x0 + len * 0.9;
          for (final side in [1.0, -1.0]) {
            load.face(
              [
                Vector3(xf, y + lift + 0.05, z),
                Vector3(xf - 0.13, y + lift + 0.05, z),
                Vector3(xf - 0.15, y + lift + 0.15, z),
              ],
              const Fitted(_rsBand),
              toward: Vector3(0, 0, side),
            );
          }
        }
        straps(0.116, 0.28);
    }
    _room('roof.load', load);
  }

  // --- Over the windscreen -------------------------------------------------------

  void _sunVisor() {
    final screen = _piece('glass.windscreen');
    if (screen == null) return;
    final pts = _points(screen);
    final top = pts.map((p) => p.y).reduce(math.max);
    final high = [
      for (final p in pts)
        if (p.y > top - 0.04) p,
    ];
    if (high.length < 2) return;
    final half = high.map((p) => p.z.abs()).reduce(math.max);
    final hw = half - 0.015;
    if (hw < 0.2) return;
    // The windscreen's top edge at z, and the way the glass leans.
    final low = pts.map((p) => p.y).reduce(math.min);
    final foot = pts.where((p) => p.y < low + 0.04).toList();
    final fx = foot.map((p) => p.x).reduce((a, b) => a + b) / foot.length;
    Vector3 edge(double z) {
      Vector3? best;
      for (final p in high) {
        if (best == null || (p.z - z).abs() < (best.z - z).abs()) best = p;
      }
      return Vector3(best!.x, top, z);
    }

    final mid = edge(0);
    final lean = Vector3(fx - mid.x, low - top, 0).normalized();
    final outN = Vector3(-lean.y, lean.x, 0);
    final lit = e.sunVisor == SunVisor.litSign;
    final f = _facets();
    const n = 4;
    if (!lit) {
      // A peak: from the glass's top edge out and a little down, over
      // the top of the screen.
      final b = <Vector3>[], t = <Vector3>[], u = <Vector3>[];
      for (var i = 0; i <= n; i++) {
        final z = hw * (2 * i / n - 1);
        final o = edge(z) + outN * (flushGap + 0.004);
        // (Shorter at its ends.)
        final reach = 0.21 - 0.05 * math.pow(2 * i / n - 1, 2);
        b.add(o - lean * 0.012);
        t.add(o + Vector3(reach, -0.055, 0) + outN * 0.02);
        u.add(o + Vector3(reach - 0.004, -0.085, 0) + outN * 0.02);
      }
      for (var i = 0; i < n; i++) {
        final j = i + 1;
        f.face([b[i], b[j], t[j], t[i]], skin.plain, toward: _up);
        f.face([b[i], b[j], u[j], u[i]], _black, toward: -_up);
        f.face([t[i], t[j], u[j], u[i]], _trim, toward: Vector3(1, 0, 0));
      }
      f.face([b[0], t[0], u[0]], skin.plain, toward: Vector3(0, 0, -1));
      f.face([b[n], t[n], u[n]], skin.plain, toward: Vector3(0, 0, 1));
      _add('visor.sun', f, paint: true);
      return;
    }
    // A sign box lying on the glass's top: its face the words, lit.
    final w = hw - 0.03;
    const h = 0.1, deep = 0.035;
    final o0 = mid + outN * (flushGap + 0.002) + lean * 0.012;
    Vector3 at(double u, double v, double d) =>
        o0 + lean * (h * v) + outN * d + Vector3(0, 0, w * u);
    final c = [
      for (final (u, v) in const [
        (-1.0, 0.0), (1.0, 0.0), (1.0, 1.0), (-1.0, 1.0), //
      ])
        (at(u, v, 0), at(u, v, deep)),
    ];
    for (var i = 0; i < 4; i++) {
      final j = (i + 1) % 4;
      final mdl = (c[i].$1 + c[j].$1) / 2.0 - at(0, 0.5, 0);
      f.face([c[i].$1, c[j].$1, c[j].$2, c[i].$2], _black, toward: mdl);
    }
    _add('visor.sign', f);
    final words = Facets(page: pageTexels.toDouble());
    words.face(
      [
        // (Read from the front: its left is the car's right.)
        at(1, 0, deep),
        at(-1, 0, deep),
        at(-1, 1, deep),
        at(1, 1, deep),
      ],
      const Whole(signTile),
      toward: outN,
      lamp: true,
    );
    out.add(
      CarPiece('light.sign.visor', words.build(), engine: true, extra: true),
    );
  }
}
