part of 'build.dart';

// A race track's floating stretches (sky_tracks.dart) as meshes: a deck
// with its rim, sides and underside in one of four looks, its kerbs and
// edge lines, a lit line along each edge, and what holds it up with the
// clouds round it. Cut only as fine as its bends, dips and banks need
// (up to [_skyStep] metres a length), so a long run is light.

/// The see-through deck's material: coloured by its corners.
const trackClearMaterial = 'trackclear';

/// How engine3d draws it, and how much a game without such a material
/// covers what is behind it (the .glb's plain alpha).
const trackClear = Clear(tint: 0.72, cover: 0.3, edge: 0.3, shine: 0.5);
const trackClearAlpha = 0.62;

/// The longest length a floating deck is cut in (metres), and how far
/// its surface and its sides may lie off the track's own line.
const _skyStep = 4.0, _skyFlat = 0.006, _skySide = 0.07;

/// How high over a floating deck what is laid on it lies.
const _skyOver = 0.02;

/// The colours of what holds a stretch up.
const _skMast = 0xFFD6DAE0, _skRope = 0xFF5A5E68, _skFoot = 0xFFC4BEB2;

/// Picture [name] of a floating deck in two colours: a finish of its own
/// (material `track:<name>_<colours>`), dusted by [snow].
(String, RoomFinish) _skyPicture(
  String name,
  int a,
  int b,
  double snow,
  double metres,
  int Function(double x, double y) paint,
) {
  String hex(int c) => (c & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
  final id = 'track:${name}_${hex(a)}_${hex(b)}';
  const n = 256;
  return (
    id,
    RoomFinish(
      id,
      name,
      const {FinishUse.floor},
      a,
      (_) {},
      metres: metres,
      size: n,
      source: () {
        final px = Uint32List(n * n);
        final r = math.Random(name.length * 977 + 5);
        // (A fine grain, a little cloudy.)
        final fine = [for (var i = 0; i < n * n; i++) r.nextDouble() - 0.5];
        for (var y = 0; y < n; y++) {
          for (var x = 0; x < n; x++) {
            var c = paint((x + 0.5) / n, (y + 0.5) / n);
            final g =
                fine[y * n + x] +
                fine[(y ~/ 6 % 42) * n + x ~/ 6 % 42] +
                fine[(y ~/ 2) * n + x ~/ 2 + 128] * 0.6;
            c = shade(c, 1 + g * 0.07);
            if (snow > 0) {
              // (Dusted: in drifts, more where the grain is high.)
              final drift =
                  math.sin(
                    x * math.pi * 6 / n + math.cos(y * math.pi * 4 / n),
                  ) *
                  math.cos(y * math.pi * 8 / n + 1.3);
              final k = (snow * 1.25 - 0.35 + drift * 0.3 + g * 0.08).clamp(
                0.0,
                0.92,
              );
              c = mixColor(c, 0xFFEEF3FA, k);
            }
            px[y * n + x] = to15(c);
          }
        }
        return px;
      },
    ),
  );
}

/// How far ([x], [y]) (0-1, repeating) is from ([cx], [cy]).
double _wrapDist(double x, double y, double cx, double cy) {
  double w(double v) => (v - v.roundToDouble()).abs();
  final dx = w(x - cx), dy = w(y - cy);
  return math.sqrt(dx * dx + dy * dy);
}

/// The painted deck from above, 8 m a side, the way on up the picture's
/// y: a big arrow, dots trailing off behind it, a few splashes.
int _paintedTop(double x, double y, int a, int b) {
  final dark = mixColor(a, 0xFF101018, 0.55);
  final u = (x - 0.5).abs();
  // (How far on from the arrow's back edge this is: a point ahead.)
  final v = (y + u * 0.9) % 1.0;
  const from = 0.52, to = 0.86;
  if (u < 0.43) {
    if (v > from && v < to) return b;
    if (v > from - 0.022 && v < to + 0.022) return dark;
    if (v > to + 0.05 && v < to + 0.075) return 0xFFF0ECE2;
    // (Halftone: dots growing towards the arrow.)
    if (v < from - 0.03) {
      const c = 1 / 16;
      final gx = (x / c - 0.5).round() * c + c / 2;
      final row = (v / c).floor();
      final dx = (x - gx).abs() - (row.isOdd ? c / 2 : 0), dy = v % c - c / 2;
      final r = c * 0.62 * (v / from);
      if (dx * dx + dy * dy < r * r) return mixColor(a, b, 0.72);
    }
  } else if (u < 0.455) {
    return dark;
  }
  for (final (cx, cy, r) in const [
    (0.03, 0.2, 0.022),
    (0.97, 0.55, 0.03),
    (0.05, 0.78, 0.014),
    (0.94, 0.86, 0.012),
    (0.98, 0.1, 0.016),
  ]) {
    if (_wrapDist(x, y, cx, cy) < r) return b;
  }
  return a;
}

/// The painted deck's side and underside: drips running down from its
/// rim (y 0), then big slanting bars with a dark line, 8 m along by 4.
int _paintedSide(double x, double y, int a, int b) {
  final dark = mixColor(a, 0xFF101018, 0.55);
  // (The drips: a wavy edge with long runs in it.)
  var drip = 0.07 + 0.02 * math.sin(x * math.pi * 10);
  for (final (cx, half, long) in const [
    (0.06, 0.013, 0.26),
    (0.17, 0.009, 0.17),
    (0.29, 0.016, 0.33),
    (0.38, 0.008, 0.15),
    (0.52, 0.014, 0.24),
    (0.63, 0.01, 0.36),
    (0.77, 0.015, 0.2),
    (0.9, 0.01, 0.29),
  ]) {
    final d = (x - cx).abs() / half;
    if (d < 1) {
      drip = math.max(drip, long - half * 2 * (1 - math.sqrt(1 - d * d)));
    }
  }
  if (y < drip) return b;
  if (y < drip + 0.018) return dark;
  if (y < 0.42) return a;
  final k = (x * 4 + y * 1.0) % 1.0;
  if (k < 0.34) return mixColor(a, b, 0.62);
  if (k < 0.4 || k > 0.96) return dark;
  return a;
}

/// The rounded panels from above: smooth plates with sunk seams, a row
/// of long pills down the middle, 8 m a side (two plates along it).
int _capsuleTop(double x, double y, int a, int b) {
  final seam = mixColor(a, 0xFF585048, 0.42);
  final py = (y * 2) % 1.0;
  // (A plate: 4 m along, its corners rounded, seams at each side.)
  double plate(double w0, double w1) {
    const r = 0.05;
    final cx = (w0 + w1) / 2, hx = (w1 - w0) / 2 - 0.007;
    final qx = (x - cx).abs() - hx + r, qy = ((py - 0.5).abs() - 0.485) / 2 + r;
    return math.min(math.max(qx, qy), 0.0) +
        math.sqrt(
          math.pow(math.max(qx, 0.0), 2) + math.pow(math.max(qy, 0.0), 2),
        ) -
        r;
  }

  final p = x < 0.27
      ? plate(-0.03, 0.27)
      : x > 0.73
      ? plate(0.73, 1.03)
      : plate(0.27, 0.73);
  if (p > 0) return seam;
  if (p > -0.008) return mixColor(a, 0xFFFFFFFF, 0.5);
  // (The pill down the middle.)
  final qy = math.max(0.0, (py - 0.5).abs() * 0.5 - 0.11);
  final pill = math.sqrt(math.pow(x - 0.5, 2) + qy * qy);
  if (pill < 0.03) return b;
  if (pill < 0.037) return seam;
  // (A small round cap in each side plate's corner.)
  for (final cx in const [0.235, 0.765]) {
    final d = math.sqrt(math.pow(x - cx, 2) + math.pow((py - 0.1) / 2, 2));
    if (d < 0.009) return seam;
  }
  return a;
}

/// [l]'s floating stretches as parts of its node.
List<RoomPart> _skyTrackParts(
  RoomDesign d,
  TrackLine l,
  Map<String, RoomFinish> finishes,
) {
  final t = l.track, id = t.id, sky = t.sky, look = sky.look;
  final up = Vector3(0, 1, 0);
  final ca = sky.deckColour, cb = sky.secondColour;
  final snow = d.snowy ? d.snow : 0.0;
  final night = outdoorNight(d);
  final meshes = <String, _TrackMesh>{};
  _TrackMesh mesh(String m) =>
      meshes[m] ??= _TrackMesh(coloured: !m.startsWith('ground:'));
  String finish((String, RoomFinish) f) {
    finishes[f.$1] ??= f.$2;
    return f.$1;
  }

  String paint(int c) {
    final m = streetPaintMaterial(c);
    finishes[m] ??= streetPaint(c);
    return m;
  }

  Vector3 at(TrackSample q, double o, [double down = 0]) {
    final (x, y, z) = q.at(o);
    return Vector3(x, y - down, z);
  }

  // What each part of the deck is made of.
  final String top, side;
  final double topM, sideM;
  switch (look) {
    case TrackSkyLook.plastic:
      top = side = trackClearMaterial;
      topM = sideM = 1;
    case TrackSkyLook.painted:
      topM = 8;
      sideM = 8;
      top = finish(
        _skyPicture(
          'painted',
          ca,
          cb,
          snow,
          topM,
          (x, y) => _paintedTop(x, y, ca, cb), //
        ),
      );
      side = finish(
        _skyPicture(
          'drips',
          ca,
          cb,
          0,
          sideM,
          (x, y) => _paintedSide(x, y, ca, cb), //
        ),
      );
    case TrackSkyLook.capsule:
      topM = 8;
      sideM = 1;
      top = finish(
        _skyPicture(
          'panels',
          ca,
          cb,
          snow,
          topM,
          (x, y) => _capsuleTop(x, y, ca, cb), //
        ),
      );
      side = 'tex:worn';
    case TrackSkyLook.plain:
      top = groundMaterial(d, t.surface);
      final f = _groundOr(d, t.surface);
      finishes[top] ??= f;
      topM = f.metres;
      side = 'tex:np_concrete';
      sideM = 1.5;
  }

  final samples = l.samples, n = samples.length;
  double rimOf(int piece, bool right) =>
      l.sideAt(piece, right: right).solid ? trackShoulder : skyRim;
  double rim(TrackSample q, bool right) => rimOf(q.piece, right);

  // Its section from the middle of its underside out to its right rim:
  // (how far out of the way to the rim, metres past it, metres down).
  final hull = switch (look) {
    TrackSkyLook.plastic => const [(1.0, 0.0, 0.34)],
    TrackSkyLook.painted => const [(0.4, 0.0, 0.95), (1.0, 0.0, 0.5)],
    TrackSkyLook.capsule => const [
      (0.42, 0.0, 0.95),
      (0.8, 0.0, 0.76),
      (1.0, 0.1, 0.4),
    ],
    TrackSkyLook.plain => const [
      (0.45, 0.0, 1.05),
      (0.8, 0.0, 0.5),
      (1.0, 0.0, 0.36),
    ],
  };

  // ------------------------------------------- the lengths it is cut in
  bool even(int from, int to) {
    final a = samples[from], b = samples[to];
    if (b.s - a.s > _skyStep + 0.01) return false;
    for (var k = from + 1; k < to; k++) {
      final q = samples[k];
      final f = (q.s - a.s) / math.max(1e-9, b.s - a.s);
      for (final sgn in const [-1.0, 1.0]) {
        Vector3 e(TrackSample q) => at(q, sgn * q.width / 2);
        final p = e(a) * (1 - f) + e(b) * f, w = e(q);
        if ((p.y - w.y).abs() > _skyFlat) return false;
        if (math.sqrt(math.pow(p.x - w.x, 2) + math.pow(p.z - w.z, 2)) >
            _skySide) {
          return false;
        }
      }
    }
    return true;
  }

  final cutsS = <(TrackSample, TrackSample, int)>[];
  var i = 0;
  while (i + 1 < n) {
    final a = samples[i], b = samples[i + 1];
    if (!b.float || a.gap || b.gap) {
      i++;
      continue;
    }
    var j = i + 1;
    while (j + 1 < n &&
        samples[j + 1].piece == b.piece &&
        !samples[j + 1].gap &&
        even(i, j + 1)) {
      j++;
    }
    cutsS.add((a, samples[j], b.piece));
    i = j;
  }
  if (cutsS.isEmpty) return const [];

  // -------------------------------------------------------- the deck
  final inner = trackKerbWidth;
  final widest = samples.fold(0.0, (w, q) => math.max(w, q.width));
  final strips = math.max(1, ((widest - 2 * inner) / 3.6).ceil());
  // (A see-through deck's panels: the second colour every third one.)
  int panel(double s) => (s / 8).floor() % 3 == 2 ? cb : ca;
  for (final (a, b, piece) in cutsS) {
    final p = t.pieces[piece];
    final kerbs = p.kind == TrackPieceKind.curve && t.kerbs != TrackKerbs.none;
    final lines = t.lines && !kerbs;
    // (Across: from its left rim to its right.)
    final marks = <double Function(TrackSample)>[
      (q) => -q.width / 2 - rimOf(piece, false),
      (q) => -q.width / 2,
      if (lines) (q) => -q.width / 2 + trackLineIn,
      if (lines) (q) => -q.width / 2 + trackLineIn + trackLineWidth,
      if (kerbs) (q) => -q.width / 2 + inner,
      for (var k = 1; k < strips; k++)
        (q) => (-0.5 + k / strips) * (q.width - 2 * inner),
      if (kerbs) (q) => q.width / 2 - inner,
      if (lines) (q) => q.width / 2 - trackLineIn - trackLineWidth,
      if (lines) (q) => q.width / 2 - trackLineIn,
      (q) => q.width / 2,
      (q) => q.width / 2 + rimOf(piece, true),
    ];
    final last = marks.length - 2;
    for (var k = 0; k <= last; k++) {
      final o0a = marks[k](a), o1a = marks[k + 1](a);
      final o0b = marks[k](b), o1b = marks[k + 1](b);
      final isKerb = kerbs && (k == 1 || k == last - 1);
      final isLine = lines && (k == 2 || k == last - 2);
      if (isKerb) {
        // (Its two colours, a metre each.)
        final cuts = [
          a.s,
          for (var s = a.s.floor() + 1.0; s < b.s - 1e-6; s++)
            if (s > a.s + 1e-6) s,
          b.s,
        ];
        for (var c = 0; c + 1 < cuts.length; c++) {
          Vector3 on(double s, double oa, double ob) {
            final f = (s - a.s) / (b.s - a.s);
            return at(a, oa) * (1 - f) + at(b, ob) * f;
          }

          final colour = ((cuts[c] + cuts[c + 1]) / 2).floor().isEven
              ? t.kerbs.colour
              : t.kerbs.second;
          mesh(paint(colour)).quad(
            on(cuts[c], o0a, o0b),
            on(cuts[c], o1a, o1b),
            on(cuts[c + 1], o1a, o1b),
            on(cuts[c + 1], o0a, o0b),
            0xFFFFFFFF,
            facing: up,
            uvOf: (p) => (p.x / 2, p.z / 2),
          );
        }
        continue;
      }
      if (isLine) {
        mesh(paint(_tkWhite)).quad(
          at(a, o0a),
          at(a, o1a),
          at(b, o1b),
          at(b, o0b),
          0xFFFFFFFF,
          facing: up,
          uvOf: (p) => (p.x / 2, p.z / 2),
        );
        continue;
      }
      final edge = k == 0 || k == last;
      final m = mesh(
        edge && look != TrackSkyLook.plain
            ? (look == TrackSkyLook.plastic ? 'tex:worn' : side)
            : top,
      );
      final colour = switch (look) {
        TrackSkyLook.plastic => edge ? cb : panel((a.s + b.s) / 2),
        TrackSkyLook.capsule when edge => cb,
        _ => 0xFFFFFFFF,
      };
      (double, double) uv(TrackSample q, double o) => switch (look) {
        TrackSkyLook.painted when edge => (q.s / sideM, 0.03),
        TrackSkyLook.painted ||
        TrackSkyLook.capsule when !edge => (o / topM + 0.5, q.s / topM),
        _ => (o, q.s),
      };
      if (look == TrackSkyLook.plain) {
        m.quad(
          at(a, o0a),
          at(a, o1a),
          at(b, o1b),
          at(b, o0b),
          0xFFFFFFFF,
          facing: up,
          uvOf: (p) => (p.x / topM, p.z / topM), //
        );
      } else {
        m.quad(
          at(a, o0a),
          at(a, o1a),
          at(b, o1b),
          at(b, o0b),
          colour,
          facing: up,
          uvs: [uv(a, o0a), uv(a, o1a), uv(b, o1b), uv(b, o0b)], //
        );
      }
    }

    // The sides and the underside.
    final ring = <(double Function(TrackSample q), double)>[
      ((q) => q.width / 2 + rimOf(piece, true), 0.0),
      for (final (f, past, down) in hull.reversed)
        ((q) => (q.width / 2 + rimOf(piece, true)) * f + past, down),
      for (final (f, past, down) in hull)
        ((q) => -(q.width / 2 + rimOf(piece, false)) * f - past, down),
      ((q) => -q.width / 2 - rimOf(piece, false), 0.0),
    ];
    // (Its height under the surface's plane where that is below its rim:
    // straight down from the surface over it.)
    Vector3 under(TrackSample q, int k) {
      final (f, down) = ring[k];
      final o = f(q), e = o.sign * (q.width / 2 + rimOf(piece, o > 0));
      return at(q, o.abs() > e.abs() ? e : o, down) +
          _acrossOf(q) * (o.abs() > e.abs() ? o - e : 0);
    }

    final middle = Vector3(
      (a.x + b.x) / 2,
      (a.y(0) + b.y(0)) / 2 - look.depth * 0.4,
      (a.z + b.z) / 2,
    );
    final faces = ring.length - 1;
    for (var k = 0; k < faces; k++) {
      final p0 = under(a, k), p1 = under(a, k + 1);
      final q0 = under(b, k), q1 = under(b, k + 1);
      final mid = (p0 + p1 + q0 + q1) * 0.25;
      final bottom = k == faces ~/ 2;
      final outer = k == 0 || k == faces - 1;
      // (How far round the section from its rim: the drips run down it.)
      final fromRim = math.min(k, faces - 1 - k);
      var v0 = 0.0;
      for (var j = 0; j < fromRim; j++) {
        v0 += (under(a, j) - under(a, j + 1)).length;
      }
      final v1 = v0 + (p0 - p1).length;
      final right = k < faces / 2;
      final va = right ? v0 : v1, vb = right ? v1 : v0;
      final m = mesh(side);
      final colour = switch (look) {
        TrackSkyLook.plastic => panel((a.s + b.s) / 2),
        TrackSkyLook.painted => 0xFFFFFFFF,
        TrackSkyLook.capsule =>
          outer
              ? cb
              : bottom
              ? cb
              : ca,
        TrackSkyLook.plain =>
          outer
              ? ca
              : bottom
              ? shade(cb, 0.94)
              : cb,
      };
      final sv = look == TrackSkyLook.painted ? 4.0 : sideM;
      m.quad(
        p0,
        p1,
        q1,
        q0,
        colour,
        facing: mid - middle,
        uvs: [
          (a.s / sideM, va / sv), (a.s / sideM, vb / sv),
          (b.s / sideM, vb / sv), (b.s / sideM, va / sv), //
        ],
      );
    }
  }

  // Its ends' faces: at a jump's lip and landing, where it takes off
  // from and comes to the ground, an open track's ends.
  void cap(TrackSample q, int piece, Vector3 facing) {
    final pts = <Vector3>[
      at(q, q.width / 2 + rimOf(piece, true)),
      for (final (f, _, down) in hull.reversed)
        at(q, (q.width / 2 + rimOf(piece, true)) * f, down),
      for (final (f, _, down) in hull)
        at(q, -(q.width / 2 + rimOf(piece, false)) * f, down),
      at(q, -q.width / 2 - rimOf(piece, false)),
    ];
    final m = mesh(look == TrackSkyLook.plastic ? 'tex:worn' : side);
    final c = look == TrackSkyLook.painted
        ? 0xFFFFFFFF
        : look == TrackSkyLook.capsule
        ? ca
        : cb;
    // (Across it in bands, each pair of corners at one height.)
    for (var k = 0; k + 1 < pts.length ~/ 2; k++) {
      m.quad(
        pts[k],
        pts[k + 1],
        pts[pts.length - 2 - k],
        pts[pts.length - 1 - k],
        c,
        facing: facing,
        metres: 2, //
      );
    }
  }

  for (final (k, (a, b, piece)) in cutsS.indexed) {
    final prev = k > 0 ? cutsS[k - 1].$2 : (l.joined ? cutsS.last.$2 : null);
    final next = k + 1 < cutsS.length
        ? cutsS[k + 1].$1
        : (l.joined ? cutsS.first.$1 : null);
    bool meets(TrackSample? p, TrackSample q) =>
        p != null &&
        (p.x - q.x).abs() < 0.05 &&
        (p.z - q.z).abs() < 0.05 &&
        (p.base - q.base).abs() < 0.05;
    if (!meets(prev, a)) cap(a, piece, -Vector3(a.fx, 0, a.fz));
    if (!meets(next, b)) cap(b, piece, Vector3(b.fx, 0, b.fz));
  }

  // ---------------------------------------- what each look has besides
  final (from, to) = (cutsS.first.$1.s, cutsS.last.$2.s);
  final solid = mesh('tex:worn');
  Vector3 forward(TrackSample q) => Vector3(q.fx, 0, q.fz);
  if (look == TrackSkyLook.plastic) {
    // (Solid ribs across under the slab, and a spine along it.)
    for (var s = (from / 4).ceil() * 4.0; s < to; s += 4) {
      final q = l.sampleAt(s);
      if (!q.float || q.gap) continue;
      final r = at(q, q.width / 2 + rim(q, true) - 0.05, 0.42);
      final w = at(q, -q.width / 2 - rim(q, false) + 0.05, 0.42);
      final across = r - w;
      final f = forward(q);
      final half = across.length / 2;
      final x = across / (half * 2);
      solid.box(
        (r + w) * 0.5,
        x,
        f.cross(x).normalized()..scale(-1),
        f,
        Vector3(half, 0.09, 0.11),
        cb,
        metres: 1,
        bottom: true, //
      );
    }
    for (final (a, b, _) in cutsS) {
      final p0 = at(a, 0, 0.34), p1 = at(b, 0, 0.34);
      final x = _acrossOf(a) * 0.2, y = _acrossOf(b) * 0.2;
      final dn = Vector3(0, -0.3, 0);
      final low0 = p0 + dn, low1 = p1 + dn;
      solid
        ..quad(
          p0 + x,
          p1 + y,
          low1 + y * 0.6,
          low0 + x * 0.6,
          cb,
          facing: _acrossOf(a),
          metres: 1,
        )
        ..quad(
          p0 - x,
          p1 - y,
          low1 - y * 0.6,
          low0 - x * 0.6,
          cb,
          facing: -_acrossOf(a),
          metres: 1,
        )
        ..quad(
          low0 + x * 0.6,
          low1 + y * 0.6,
          low1 - y * 0.6,
          low0 - x * 0.6,
          cb,
          facing: -up,
          metres: 1,
        );
    }
  } else if (look == TrackSkyLook.capsule) {
    // (Round pods under it, each with a lit ring.)
    for (var s = (from / 14).ceil() * 14.0; s < to; s += 14) {
      final q = l.sampleAt(s);
      if (!q.float || q.gap || q.base - q.land < 4) continue;
      _skyPod(
        solid,
        mesh('glow'),
        at(q, 0, look.depth),
        cb,
        ca,
        sky.edgeColour,
      );
    }
  }

  // ------------------------------------------------- the lit edges
  final halo = _TrackMesh();
  final edge = sky.lights ? mesh('glow') : solid;
  // (By day a bright line, at night the same line against the dark with
  // its glow round it.)
  final strength = haloByDay * 0.5 + (0.75 - haloByDay * 0.5) * night;
  // (Over the deck it reaches farther and stronger: it lights the way.)
  int glow(double k, [int? of]) {
    int ch(int s) => (((of ?? sky.edgeColour) >> s & 255) * k * strength)
        .round()
        .clamp(0, 255);
    return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
  }

  for (final (a, b, piece) in cutsS) {
    for (final right in const [false, true]) {
      final sgn = right ? 1.0 : -1.0;
      final r = rimOf(piece, right);
      const hs = 0.1;
      Vector3 c(TrackSample q) =>
          at(q, sgn * (q.width / 2 + r), 0.1) + _acrossOf(q) * (sgn * hs);
      final ca0 = c(a), cb0 = c(b);
      List<Vector3> square(Vector3 m, TrackSample q) {
        final x = _acrossOf(q) * (sgn * hs);
        return [
          m - x + up * hs,
          m + x + up * hs * 0.6,
          m + x - up * hs * 0.6,
          m - x - up * hs,
        ];
      }

      final sa = square(ca0, a), sb = square(cb0, b);
      final out = _acrossOf(a) * sgn;
      for (final (k, facing) in [(0, up), (1, out), (2, -up)]) {
        edge.quad(
          sa[k],
          sa[k + 1],
          sb[k + 1],
          sb[k],
          sky.edgeColour,
          facing: facing, //
        );
      }
      if (!sky.lights) continue;
      // Its glow: over the deck beside it, and out from it.
      final bright = glow(0.5);
      // (See-through plastic carries the light along inside it: it glows
      // in its own colours, right across.)
      final plastic = look == TrackSkyLook.plastic;
      final own = plastic ? panel((a.s + b.s) / 2) : null;
      final spill = glow(plastic ? 0.7 : 0.62, own);
      final low = glow(plastic ? 0.4 : 0.16, own);
      void fan(
        Vector3 a0,
        Vector3 a1,
        Vector3 b0,
        Vector3 b1,
        Vector3 facing, {
        int? near,
        int far = 0xFF000000,
      }) {
        halo.quadShaded(a0, a1, b1, b0, near ?? bright, far, facing);
      }

      Vector3 lit(TrackSample q, double inward) =>
          at(q, sgn * (q.width / 2 + r - inward), -0.03);
      fan(
        lit(a, 0),
        lit(a, 1.4),
        lit(b, 0),
        lit(b, 1.4),
        up,
        near: spill,
        far: low,
      );
      double reach(TrackSample q) => plastic ? q.width / 2 + r : 4;
      fan(
        lit(a, 1.4),
        lit(a, reach(a)),
        lit(b, 1.4),
        lit(b, reach(b)),
        up,
        near: low,
        far: plastic ? glow(0.24, own) : 0xFF000000,
      );
      fan(ca0, ca0 + up * 0.75, cb0, cb0 + up * 0.75, out);
      fan(ca0, ca0 - up * 0.75, cb0, cb0 - up * 0.75, out);
    }
  }

  // ------------------------------------- snow lying along its rims
  final drift = _TrackMesh();
  if (snow > 0.05) {
    for (final (a, b, piece) in cutsS) {
      for (final right in const [false, true]) {
        final sgn = right ? 1.0 : -1.0, r = rimOf(piece, right);
        double wide(double s) =>
            (0.35 + 0.8 * snow) * (1 + 0.35 * math.sin(s * 0.9 + sgn));
        Vector3 p(TrackSample q, double inward, double h) =>
            at(q, sgn * (q.width / 2 + r - inward), -h);
        final h = 0.05 + 0.1 * snow;
        final wa = wide(a.s), wb = wide(b.s);
        drift
          ..quad(
            p(a, 0, h),
            p(a, wa * 0.55, h),
            p(b, wb * 0.55, h),
            p(b, 0, h),
            0xFFF2F6FC,
            facing: up,
          )
          ..quad(
            p(a, wa * 0.55, h),
            p(a, wa, 0.004),
            p(b, wb, 0.004),
            p(b, wb * 0.55, h),
            0xFFDCE6F4,
            facing: up,
          )
          ..quad(
            p(a, 0, h),
            p(b, 0, h),
            p(b, 0, 0),
            p(a, 0, 0),
            0xFFE4ECF8,
            facing: _acrossOf(a) * sgn,
          );
      }
    }
  }

  // ------------------------------------------ what holds it up, clouds
  final hold = _TrackMesh(), clouds = _TrackMesh();
  final skyLook = SkyLook.of(d);
  final masts = <SkySupport>[];
  for (final s in skySupports(l)) {
    switch (s.kind) {
      case 'pylon':
        _skyPylon(hold, s, l.sampleAt(s.s), look, cb);
      case 'balloon':
        // (A plain deck's are not its greys.)
        look == TrackSkyLook.plain
            ? _skyBalloon(hold, s, l, 0xFFF2E6D0, 0xFFD8503C)
            : _skyBalloon(hold, s, l, ca, cb);
      case 'mast':
        masts.add(s);
      case 'cloud':
        _skyCloud(clouds, s, skyLook);
    }
  }
  for (final s in masts) {
    _skyMast(hold, s, l, cb);
  }
  // (The gantry's legs stand past the rim: a bracket under each.)
  final (start, _) = trackStartFinish(l);
  if (t.gantry && l.sampleAt(start).float) {
    final q = l.sampleAt(start);
    for (final (x, y, z) in trackGantryLegs(l)) {
      final foot = Vector3(x, y, z);
      final inward = Vector3(q.x - x, 0, q.z - z).normalized();
      solid.box(
        foot + inward * 0.55 - up * 0.14,
        inward,
        up,
        forward(q),
        Vector3(0.95, 0.13, 0.42),
        cb,
        bottom: true,
        metres: 1, //
      );
    }
  }

  // ------------------------------------------------------- the parts
  final kids = <RoomPart>[];
  void part(
    String name,
    _TrackMesh m,
    String material,
    String what, [
    Map<String, Object?> more = const {},
  ]) {
    if (m.isEmpty) return;
    kids.add(
      RoomPart(
        'track_${id}_$name',
        mesh: m.build(),
        material: material,
        extras: {'track': id, 'trackPart': what, 'floats': true, ...more},
      ),
    );
  }

  for (final e in meshes.entries) {
    final m = e.key;
    if (m.startsWith('street:')) {
      part('sky_paint_${m.replaceAll(':', '_')}', e.value, m, 'paint', {
        'inRoad': true,
      });
    } else if (m == 'glow') {
      part('sky_lights', e.value, m, 'edgeLights');
    } else if (m == top) {
      part('sky_surface_${m.replaceAll(':', '_')}', e.value, m, 'surface');
    } else {
      part('sky_deck_${m.replaceAll(':', '_')}', e.value, m, 'deck');
    }
  }
  part('sky_glow', halo, haloMaterial, 'edgeGlow');
  part('sky_snow', drift, 'objects', 'snow');
  part('sky_supports', hold, 'tex:worn', 'supports');
  part('sky_clouds', clouds, skyMaterial, 'clouds');
  return kids;
}

/// The way to the right at [q] (level).
Vector3 _acrossOf(TrackSample q) {
  final (x, z) = q.right;
  return Vector3(x, 0, z);
}

/// A round thing: rings of [sides] corners up from [foot], each (radius,
/// height, colour of the band over it; [stripes]: every other face the
/// second), its top closed by a point.
void _skyTurned(
  _TrackMesh m,
  Vector3 foot,
  List<(double, double, int)> rings,
  int sides, {
  int? stripes,
}) {
  Vector3 at((double, double, int) r, int k) {
    final a = k * 2 * math.pi / sides;
    return foot + Vector3(math.cos(a) * r.$1, r.$2, math.sin(a) * r.$1);
  }

  for (var i = 0; i + 1 < rings.length; i++) {
    final (lo, hi) = (rings[i], rings[i + 1]);
    for (var k = 0; k < sides; k++) {
      final a = at(lo, k), b = at(lo, k + 1);
      final c = at(hi, k + 1), e = at(hi, k);
      final mid = (a + b + c + e) * 0.25 - foot;
      final out = Vector3(mid.x, 0, mid.z);
      final slope = (hi.$1 - lo.$1);
      final facing =
          out.normalized() * (hi.$2 - lo.$2).abs() +
          Vector3(0, -slope * (hi.$2 - lo.$2).sign, 0);
      m.quad(
        a,
        b,
        c,
        e,
        stripes != null && k.isOdd ? stripes : lo.$3,
        facing: facing.length2 < 1e-9 ? Vector3(0, 1, 0) : facing,
        metres: 1, //
      );
    }
  }
}

/// A thin pylon under the deck: a tapered round column on a foot, two
/// arms out to the deck near its top.
void _skyPylon(
  _TrackMesh m,
  SkySupport s,
  TrackSample q,
  TrackSkyLook look,
  int colour,
) {
  final foot = Vector3(s.at.$1, s.at.$2, s.at.$3);
  final h = s.top - s.at.$2;
  final c = mixColor(colour, 0xFFE6E0D4, 0.45);
  final low = (0.34 + h * 0.004).clamp(0.34, 0.6);
  _skyTurned(m, foot, [
    (low + 0.45, -0.4, _skFoot),
    (low + 0.4, 0.3, _skFoot),
    (low, 0.42, c),
    (0.3, h, c),
  ], 8);
  // (Its arms: from the column out to the deck's sides.)
  final across = _acrossOf(q), up = Vector3(0, 1, 0);
  final f = Vector3(q.fx, 0, q.fz);
  if (h < 5) return;
  for (final sgn in const [-1.0, 1.0]) {
    final from = foot + up * (h - 2.6);
    // (To where the underside is, a third of the way out.)
    final o = sgn * q.width * 0.3;
    final to = Vector3(
      q.x + across.x * o,
      q.y(o) - look.depth * 0.85,
      q.z + across.z * o,
    );
    _skyBar(m, from, to, f, 0.13, colour);
  }
}

/// A square bar from [a] to [b], [half] its half thickness, a side of
/// it along [f].
void _skyBar(
  _TrackMesh m,
  Vector3 a,
  Vector3 b,
  Vector3 f,
  double half,
  int colour,
) {
  final way = b - a, len = way.length;
  if (len < 0.05) return;
  final y = way / len;
  var x = y.cross(f);
  if (x.length2 < 1e-6) x = y.cross(Vector3(0, 0, 1));
  x.normalize();
  final z = x.cross(y)..normalize();
  for (final (n, u) in [(x, z), (-x, z), (z, x), (-z, x)]) {
    final o = n * half, w = u * half;
    m.quad(
      a + o - w,
      a + o + w,
      b + o + w,
      b + o - w,
      colour,
      facing: n,
      metres: 1,
    );
  }
}

/// A rope from [a] to [b]: a flat three-sided cord.
void _skyRope(_TrackMesh m, Vector3 a, Vector3 b, double r, int colour) {
  final way = (b - a).normalized();
  final x = way.cross(way.y.abs() > 0.9 ? Vector3(1, 0, 0) : Vector3(0, 1, 0))
    ..normalize();
  final z = x.cross(way);
  Vector3 p(int k) {
    final t = k * 2 * math.pi / 3;
    return x * (math.cos(t) * r) + z * (math.sin(t) * r);
  }

  for (var k = 0; k < 3; k++) {
    m.quad(
      a + p(k),
      a + p(k + 1),
      b + p(k + 1),
      b + p(k),
      colour,
      facing: p(k) + p(k + 1),
      metres: 1,
    );
  }
}

/// A balloon beside the deck: striped gores in the deck's two colours, a
/// knot, and two ropes down to the rim.
void _skyBalloon(_TrackMesh m, SkySupport s, TrackLine l, int a, int b) {
  final mid = Vector3(s.at.$1, s.at.$2, s.at.$3);
  final r = s.size;
  final foot = mid - Vector3(0, r * 1.25, 0);
  // (Pear shaped: widest over its middle.)
  _skyTurned(
    m,
    foot,
    [
      (0.16, -0.18, b),
      (0.07, 0.0, a),
      (r * 0.5, r * 0.42, a),
      (r * 0.9, r * 0.98, a),
      (r, r * 1.45, a),
      (r * 0.86, r * 1.92, a),
      (r * 0.5, r * 2.24, a),
      (0.0, r * 2.36, a),
    ],
    10,
    stripes: b,
  );
  for (final along in const [-2.4, 2.4]) {
    final q = l.sampleAt(
      l.joined ? s.s + along : (s.s + along).clamp(0.0, l.length),
    );
    if (q.gap || !q.float) continue;
    final solid = l.sideAt(q.piece, right: s.side > 0).solid;
    final (x, y, z) = q.at(
      s.side * (q.width / 2 + (solid ? trackShoulder : skyRim)),
    );
    _skyRope(m, foot, Vector3(x, y - 0.05, z), 0.035, _skRope);
  }
}

/// A mast beside the deck from the land to over it, its cables fanning
/// down to the rim either way, and a bar under the deck to its fellow.
void _skyMast(_TrackMesh m, SkySupport s, TrackLine l, int colour) {
  final foot = Vector3(s.at.$1, s.at.$2, s.at.$3);
  final h = s.top - s.at.$2;
  final low = (0.3 + h * 0.003).clamp(0.3, 0.5);
  _skyTurned(m, foot, [
    (low + 0.4, -0.4, _skFoot),
    (low + 0.35, 0.3, _skFoot),
    (low, 0.42, _skMast),
    (0.22, h - 1.1, colour),
    (0.2, h - 0.1, colour),
    (0.0, h + 0.1, colour),
  ], 6);
  final head = foot + Vector3(0, h - 0.6, 0);
  for (final along in const [-15.0, -9.5, -4.5, 4.5, 9.5, 15.0]) {
    var at = s.s + along;
    if (!l.joined && (at < 0 || at > l.length)) continue;
    if (l.joined) at = (at + l.length) % l.length;
    final q = l.sampleAt(at);
    if (q.gap || !q.float || q.hold > 0) continue;
    final solid = l.sideAt(q.piece, right: s.side > 0).solid;
    final (x, y, z) = q.at(
      s.side * (q.width / 2 + (solid ? trackShoulder : skyRim)),
    );
    // (Never across the road: round a tight bend one is left out.)
    final to = Vector3(x, y - 0.05, z);
    final way = Vector3(head.x - x, 0, head.z - z);
    if (way.dot(_acrossOf(q)) * s.side < -0.2) continue;
    _skyRope(m, head, to, 0.045, _skRope);
  }
  if (s.side < 0) return;
  // (The bar across under the deck, from mast to mast.)
  final q = l.sampleAt(s.s);
  final under = q.y(0) - l.track.sky.look.depth - 0.22;
  final fellow = Vector3(2 * q.x - foot.x, 0, 2 * q.z - foot.z);
  _skyBar(
    m,
    Vector3(foot.x, under, foot.z),
    Vector3(fellow.x, under, fellow.z),
    Vector3(q.fx, 0, q.fz),
    0.2,
    colour,
  );
}

/// A pod under a rounded deck at [at]: a round body, a lit ring, a cap.
void _skyPod(
  _TrackMesh m,
  _TrackMesh glow,
  Vector3 at,
  int body,
  int cap,
  int light,
) {
  _skyTurned(m, at - Vector3(0, 0.78, 0), [
    (0.0, -0.1, cap),
    (0.62, 0.0, cap),
    (0.86, 0.2, cap),
  ], 10);
  _skyTurned(glow, at - Vector3(0, 0.78, 0), [
    (0.93, 0.2, light),
    (0.93, 0.36, light),
  ], 10);
  _skyTurned(m, at - Vector3(0, 0.78, 0), [
    (1.02, 0.36, body),
    (1.1, 0.6, body),
    (0.8, 0.82, body),
  ], 10);
}

/// A puff of cloud: a few soft lumps, pale on top, the sky's own colours
/// at that time of day.
void _skyCloud(_TrackMesh m, SkySupport s, SkyLook look) {
  final rnd = math.Random((s.s * 100).round());
  final way = Vector3(s.forward.$1, 0, s.forward.$2);
  final across = Vector3(-way.z, 0, way.x);
  final mid = Vector3(s.at.$1, s.at.$2, s.at.$3);
  final lumps = [
    (0.0, 0.0, 0.0, 0.72),
    (0.78, 0.1, -0.12, 0.5),
    (-0.74, -0.14, -0.1, 0.54),
    (0.2, -0.5, -0.16, 0.44),
  ];
  for (final (x, z, y, r) in lumps) {
    final rr = r * s.size * (0.9 + rnd.nextDouble() * 0.2);
    m.lump(
      mid +
          way * (x * s.size) +
          across * (z * s.size) +
          Vector3(0, y * s.size, 0),
      Vector3(rr, rr * 0.72, rr),
      (ny) => mixColor(
        look.cloudBase,
        look.cloudTop,
        (ny * 0.75 + 0.6).clamp(0.0, 1.0),
      ),
    );
  }
}
