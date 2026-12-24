/// The taxi and patrol parts, built and painted: each stands on the
/// roof's flat middle, read from the body's roof mount alone (its right
/// edge's line, front to back), level on feet cut to the roof's slope, so
/// one builder serves every body. A sign's and a beacon's lenses are
/// lamps (`light.sign`, `light.beacon.<side>`, `light.beacon`); their
/// stand, feet and speaker are `roof.sign`.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/cabin_page.dart';
import '../paint/page.dart';
import '../paint/tiles.dart';
import 'interior.dart' show frontRow;
import 'service.dart';

final _black = Fitted(Atlas.well), _chrome = Fitted(Atlas.chrome);
final _trim = Fitted(Atlas.trim);
const _ribbed = Fitted(Atlas.pedal);
const _lens = Fitted(Atlas.signPlain);
final _up = Vector3(0, 1, 0);

/// The roof as a part stands on it: its right edge's line, and its
/// skin's rise from there to its middle.
class _Roof {
  _Roof(this.mount)
    : edge = [
        for (final p in mount.outline)
          if (p.z > 0) p,
      ]..sort((p, q) => q.x.compareTo(p.x)) {
    half = edge.map((p) => p.z).reduce(math.min);
  }
  final PanelMount mount;
  final List<Vector3> edge;
  late final double half;
  double get xf => edge.first.x;
  double get xr => edge.last.x;

  /// The roof's height at [x], [z] from its middle.
  double at(double x, double z) => y(x) + mount.crownAt(z);

  /// The roof's height at [x], along its edge.
  double y(double x) {
    for (var i = 0; i + 1 < edge.length; i++) {
      final p = edge[i], q = edge[i + 1];
      if ((x >= q.x || i + 2 == edge.length) && p.x - q.x > 1e-9) {
        return q.y + (p.y - q.y) * ((x - q.x) / (p.x - q.x));
      }
    }
    return edge.last.y;
  }

  /// The roof's highest point from [x0] to [x1], no nearer its middle
  /// than [z] (0: its middle's).
  double top(double x0, double x1, [double z = 0]) {
    var t = math.max(y(x0), y(x1));
    for (final p in edge) {
      if (p.x > x0 && p.x < x1) t = math.max(t, p.y);
    }
    return t + mount.crownAt(z);
  }

  /// Where a part [along] long stands: as near [want] as the roof is
  /// near level under it (its ends within [tilt] of each other), looking
  /// back from there, and never past the roof's ends.
  double station(double want, double along, {double tilt = 0.012}) {
    final lo = xr + along / 2 + 0.03, hi = xf - along / 2 - 0.05;
    if (hi <= lo) return (xf + xr) / 2;
    final from = want.clamp(lo, hi);
    for (var x = from; x >= lo; x -= 0.01) {
      if ((y(x + along / 2) - y(x - along / 2)).abs() <= tilt) return x;
    }
    return from;
  }
}

/// The parts [s] on a body with the mounts [m]: their pieces, in car
/// space (empty: the body has no roof for them).
List<CarPiece> buildService(ServiceSpec s, CarMounts m) {
  if (s.roof == RoofSign.none || fitRoofSign(m) != null) return const [];
  final roof = _Roof(m.find(MountKind.roof) as PanelMount);
  final b = _Service(roof, m);
  switch (s.roof) {
    case RoofSign.none:
      break;
    case RoofSign.taxiLantern:
      b.lantern();
    case RoofSign.taxiGlobe:
      b.globe();
    case RoofSign.patrolBar:
      b.bar(0);
    case RoofSign.patrolVee:
      b.bar(0.1);
    case RoofSign.beacon:
      b.beacon();
  }
  return b.finish();
}

class _Service {
  _Service(this.roof, this.m);
  final _Roof roof;
  final CarMounts m;
  final _facets = <String, Facets>{};

  Facets f(String name) =>
      _facets[name] ??= Facets(page: pageTexels.toDouble());

  Facets get stand => f('roof.sign');

  List<CarPiece> finish() => [
    for (final e in _facets.entries)
      if (!e.value.isEmpty)
        CarPiece(e.key, _soft(e.key, e.value.build()), extra: true),
  ];

  /// A lens's mesh with its baked light lifted half way to full: lit, it
  /// glows nearly evenly; unlit, its shape still reads.
  Mesh _soft(String name, Mesh mesh) {
    if (!name.startsWith('light.')) return mesh;
    final c = mesh.colors!;
    for (var i = 0; i < c.length; i++) {
      final s = ((c[i] & 255) + 255 * 2) ~/ 3;
      c[i] = 0xFF000000 | s << 16 | s << 8 | s;
    }
    return mesh;
  }

  /// The driver's head, along the car.
  double get _driverX => m.cabin.driverSeat.hip.x - 0.08;

  /// A foot under ([x], [z]), [hx] by [hz] half, up to [top]: its
  /// underside cut to the roof's slope along the car and across it, a
  /// gap over it. [cap]: its top is
  /// seen.
  void foot(
    double x,
    double z,
    double hx,
    double hz,
    double top, {
    Cover? cover,
    bool cap = false,
  }) {
    final c = cover ?? _black;
    // (The roof under a corner; a foot over the roof's middle stands
    // level across, on the roof's ridge.)
    double under(double a, double b) =>
        roof.at(x + a, z.abs() < hz ? 0 : z + b) + flushGap;
    Vector3 v(double a, double yy, double b) => Vector3(x + a, yy, z + b);
    Vector3 low(double a, double b) => v(a, under(a, b), b);
    final s = stand;
    s.face(
      [v(hx, top, hz), v(hx, top, -hz), low(hx, -hz), low(hx, hz)],
      c,
      toward: Vector3(1, 0, 0),
    );
    s.face(
      [v(-hx, top, -hz), v(-hx, top, hz), low(-hx, hz), low(-hx, -hz)],
      c,
      toward: Vector3(-1, 0, 0),
    );
    for (final k in [1.0, -1.0]) {
      s.face(
        [
          v(-hx, top, k * hz),
          v(hx, top, k * hz),
          low(hx, k * hz),
          low(-hx, k * hz),
        ],
        c,
        toward: Vector3(0, 0, k),
      );
    }
    if (cap) {
      s.face(
        [v(-hx, top, -hz), v(hx, top, -hz), v(hx, top, hz), v(-hx, top, hz)],
        c,
        toward: _up,
      );
    }
  }

  /// A ring of [n] sides round the upright line through ([x], [z]), at
  /// the height [y].
  List<Vector3> _ring(double x, double z, double r, double y, int n) => [
    for (var i = 0; i < n; i++)
      Vector3(
        x + r * math.cos((i + 0.5) * 2 * math.pi / n),
        y,
        z + r * math.sin((i + 0.5) * 2 * math.pi / n),
      ),
  ];

  // --- A taxi's lantern ---------------------------------------------------

  /// A wide lantern across the roof at its front: a tapered box with
  /// bevelled ends on a black tray, its mark on its front and its back.
  void lantern() {
    const h = 0.118, d0 = 0.064, d1 = 0.042, bevel = 0.05;
    final w = math.min(0.4, 2 * roof.half - 0.04) / 2;
    final x = roof.station(roof.xf - 0.17, 0.18);
    // The tray: level, over the roof's highest point under it.
    final yb = roof.top(x - 0.08, x + 0.08) + flushGap + 0.014;
    const tray = 0.016;
    for (final k in [1.0, -1.0]) {
      foot(x, k * (w - 0.06), 0.05, 0.028, yb - flushGap);
    }
    stand.box(
      Vector3(x - d0 - 0.014, yb, -w - 0.012),
      Vector3(x + d0 + 0.014, yb + tray, w + 0.012),
      _black,
      skip: const {'-y'},
    );
    final y0 = yb + tray + flushGap;
    // Its section at [z], drawn in toward its middle by [k].
    List<Vector3> ring(double z, double k) {
      const cy = h * 0.42;
      Vector3 p(double a, double b) =>
          Vector3(x + a * k, y0 + cy + (b - cy) * k, z);
      return [p(-d0, 0), p(d0, 0), p(d1, h), p(-d1, h)];
    }

    final lamp = f('light.sign');
    final zs = [-w, -w + bevel, w - bevel, w];
    final rings = [
      ring(zs[0], 0.66),
      ring(zs[1], 1),
      ring(zs[2], 1),
      ring(zs[3], 0.66),
    ];
    final mid = Vector3(x, y0 + h / 2, 0);
    for (var i = 0; i + 1 < rings.length; i++) {
      final a = rings[i], c = rings[i + 1];
      final face = i == 1;
      // Front (+x), top, back (-x); the underside is on the tray.
      // (A face's first edge is its top, left to right from outside.)
      lamp.face(
        [c[2], a[2], a[1], c[1]],
        face ? const Whole(Atlas.sign) : _lens,
        toward: Vector3(1, 0, 0),
      );
      lamp.face(
        [a[3], c[3], c[0], a[0]],
        face ? const Whole(Atlas.sign) : _lens,
        toward: Vector3(-1, 0, 0),
      );
      lamp.face([a[3], a[2], c[2], c[3]], _lens, toward: _up);
    }
    lamp.face(rings.first, _lens, toward: rings.first[0] - mid);
    lamp.face(rings.last, _lens, toward: rings.last[0] - mid);
  }

  // --- A taxi's globe -----------------------------------------------------

  /// A round lamp on a collar at the roof's front, a band round its
  /// middle.
  void globe() {
    const n = 8;
    final x = roof.station(roof.xf - 0.17, 0.14);
    final yb = roof.top(x - 0.065, x + 0.065) + flushGap + 0.012;
    foot(x, 0, 0.065, 0.065, yb, cap: true);
    final y0 = yb + flushGap;
    stand.loft(
      [_ring(x, 0, 0.05, y0, n), _ring(x, 0, 0.05, y0 + 0.022, n)],
      _chrome,
      open: 'both',
    );
    final y1 = y0 + 0.022 + flushGap;
    final lamp = f('light.sign');
    List<Vector3> r(double rad, double dy) => _ring(x, 0, rad, y1 + dy, n);
    lamp.loft([r(0.056, 0), r(0.092, 0.045)], _lens, open: 'both');
    lamp.loft(
      [r(0.092, 0.045), r(0.092, 0.092)],
      const Whole(Atlas.signBand),
      open: 'both',
    );
    lamp.loft(
      [r(0.092, 0.092), r(0.07, 0.135), r(0.03, 0.158)],
      _lens,
      open: 'first',
    );
  }

  // --- A patrol car's light bar -------------------------------------------

  /// Two long lenses and a siren speaker between them on a rail, raised
  /// on two legs over the driver. [sweep]: how far back the lenses' ends
  /// stand (0: a straight bar).
  void bar(double sweep) {
    // As wide as the roof between the doors' windows (its flat middle
    // at least: a roof that opens with its doors takes no more).
    var reach = roof.half - 0.025;
    for (final d in m.of(MountKind.door)) {
      if (d is! DoorMount || d.side != CarSide.right || d.glass.length != 4) {
        continue;
      }
      // (A door hung from the roof swings up past it: the bar stays
      // inside its hinges.)
      final axis = d.hingeTo - d.hingeFrom;
      if (axis.x.abs() > axis.y.abs() && axis.x.abs() > axis.z.abs()) {
        reach = math.min(d.hingeFrom.z, d.hingeTo.z) - 0.03;
        break;
      }
      if (d.tag == 'front' || d.tag.isEmpty) {
        reach = math.max(reach, math.min(d.glass[2].z, d.glass[3].z) - 0.1);
      }
    }
    final w = reach.clamp(0.18, 0.47);
    final sp = w < 0.3 ? 0.05 : 0.075;
    final sw = sweep * (w / 0.47);
    final x = roof.station(_driverX, 0.2 + sw);
    final lz = math.max(0.08, math.min(w - 0.1, roof.half - 0.04));
    // The rail: level, raised over the roof.
    final yb = roof.top(x - 0.06 - sw, x + 0.06) + flushGap + 0.026;
    // How far back the bar stands at [z].
    double back(double z) => z.abs() <= sp ? 0 : sw * (z.abs() - sp) / (w - sp);
    for (final k in [1.0, -1.0]) {
      foot(x - back(lz), k * lz, 0.04, 0.022, yb - flushGap, cover: _trim);
    }
    const rail = 0.018, rd = 0.066;
    List<Vector3> rect(double z, double d, double y0, double y1) => [
      Vector3(x - back(z) - d, y0, z),
      Vector3(x - back(z) + d, y0, z),
      Vector3(x - back(z) + d, y1, z),
      Vector3(x - back(z) - d, y1, z),
    ];
    stand.loft([
      for (final z in [-w, -sp, sp, w]) rect(z, rd, yb, yb + rail),
    ], _black);
    final y0 = yb + rail + flushGap;
    // The speaker: a black box, ribbed across its front and back, a
    // bright strip over it.
    const sh = 0.082, sd = 0.074;
    stand.box(
      Vector3(x - sd, y0, -sp),
      Vector3(x + sd, y0 + sh, sp),
      _black,
      skip: const {'-y'},
      covers: const {'+x': _ribbed, '-x': _ribbed},
    );
    stand.box(
      Vector3(x - sd + 0.012, y0 + sh + flushGap, -sp + 0.008),
      Vector3(x + sd - 0.012, y0 + sh + flushGap + 0.008, sp - 0.008),
      _chrome,
      skip: const {'-y'},
    );
    // The lenses: a low rounded section, cut in cells, their outer ends
    // bevelled.
    const lh = 0.072;
    List<Vector3> section(double z, double k) {
      const cy = lh * 0.4;
      Vector3 p(double a, double bb) =>
          Vector3(x - back(z) + a * k, y0 + cy + (bb - cy) * k, z);
      return [
        p(-0.06, 0),
        p(0.06, 0),
        p(0.066, 0.03),
        p(0.044, lh),
        p(-0.044, lh),
        p(-0.066, 0.03),
      ];
    }

    for (final k in [1.0, -1.0]) {
      final lens = f('light.beacon.${k > 0 ? 'right' : 'left'}');
      final cover = Fitted(k > 0 ? Atlas.beacon2 : Atlas.beacon, turn: true);
      final z0 = sp + 0.008, z1 = w - 0.004, tip = 0.035;
      final cells = math.max(1, ((z1 - tip - z0) / 0.1).round());
      final rings = [
        for (var i = 0; i <= cells; i++)
          section(k * (z0 + (z1 - tip - z0) * i / cells), 1),
        section(k * z1, 0.6),
      ];
      lens.loft(rings, cover);
    }
  }

  // --- A single beacon ----------------------------------------------------

  /// A round beacon on a magnet foot at the roof's front, over the
  /// driver.
  void beacon() {
    const n = 8;
    final x = roof.station(roof.xf - 0.19, 0.15);
    final z = m.cabin.driverSide.sign * math.max(0.0, roof.half - 0.13);
    final yb =
        roof.top(x - 0.07, x + 0.07, math.max(0, z.abs() - 0.07)) +
        flushGap +
        0.014;
    foot(x, z, 0.07, 0.07, yb, cap: true);
    final y0 = yb + flushGap;
    stand.loft(
      [_ring(x, z, 0.064, y0, n), _ring(x, z, 0.064, y0 + 0.02, n)],
      _chrome,
      open: 'both',
    );
    final y1 = y0 + 0.02 + flushGap;
    final lens = f('light.beacon');
    List<Vector3> r(double rad, double dy) => _ring(x, z, rad, y1 + dy, n);
    lens.loft(
      [r(0.058, 0), r(0.058, 0.07), r(0.044, 0.105), r(0.018, 0.12)],
      const Fitted(Atlas.beacon, turn: true),
      open: 'first',
    );
  }
}

// --- Their tiles ------------------------------------------------------------

// --- A taxi's fare meter ----------------------------------------------------

/// [s]'s fare meter in a cabin with the mounts [m]: one piece, a lamp
/// (`light.meter`: its housing and its display), on the interior parts'
/// page. It stands on the dash's top before the passenger, beside a
/// screen or a gauge pod in the middle, turned to the driver and clear
/// of the windscreen.
List<CarPiece> buildMeter(ServiceSpec s, CarMounts m) {
  if (!s.hasMeter) return const [];
  final c = m.cabin;
  final d = c.driverSide.sign;
  final row = frontRow(c);
  final mid = row.length < 2
      ? c.driverSeat.hip.z - d * 0.3
      : (row.first.hip.z + row.last.hip.z) / 2;
  const turn = 0.3, half = 0.056, tall = 0.056, deep = 0.044, clear = 0.012;
  final tc = math.cos(turn), ts = math.sin(turn);
  var ox = c.dashX + 0.085;
  if (c.glassX(tall * 0.7) case final low?) {
    final high = c.glassX(tall)!;
    ox = math.min(
      ox,
      math.min(low - clear - deep * tc - half * ts, high - clear - half * ts),
    );
  }
  final o = Vector3(ox, c.dashTopY + flushGap, mid - d * 0.215);
  final n = Vector3(-tc, 0, d * ts);
  final a = _up.cross(n);
  Vector3 v(double x, double h, double back) => o + a * x + _up * h - n * back;
  final f = Facets(page: cabinTexels.toDouble());
  const dark = Fitted(CabinAtlas.dark);
  f.face(
    [v(-half, tall, 0), v(half, tall, 0), v(half, 0, 0), v(-half, 0, 0)],
    const Whole(CabinAtlas.meter),
    toward: n,
  );
  // Its housing: the top sloping down to the back, its sides, its back.
  const low = tall * 0.7;
  f.face(
    [
      v(-half, tall, 0),
      v(half, tall, 0),
      v(half, low, deep),
      v(-half, low, deep),
    ],
    dark,
    toward: _up,
  );
  for (final k in [half, -half]) {
    f.face(
      [v(k, tall, 0), v(k, low, deep), v(k, 0, deep), v(k, 0, 0)],
      dark,
      toward: a * k,
    );
  }
  f.face(
    [
      v(-half, low, deep),
      v(half, low, deep),
      v(half, 0, deep),
      v(-half, 0, deep),
    ],
    dark,
    toward: -n,
  );
  return [CarPiece('light.meter', f.build(), cabin: true, extra: true)];
}

/// A fare meter's face, texel by texel (16 x 8): its housing (k), the
/// display's glass (.), a fare in three plain digits cut by hand (#), a
/// pilot lamp (p) and three keys under it (b).
const _meterFace = [
  'kkkkkkkkkkkkkkkk',
  'k.###.###.###..k',
  'k.#...#.#.#.#.pk',
  'k.###.###.#.#.pk',
  'k.#.#.#.#.#.#..k',
  'k.###.###.###..k',
  'kkkkkkkkkkkkkkkk',
  'kkbbkbbkbbkkkkkk',
];

void _meterTile(CabinPage page, {required bool lit}) {
  final plastic = grain('plastic');
  page.fill(CabinAtlas.meter, (x, y, tx, ty) {
    return switch (_meterFace[ty][tx]) {
      // (Unlit, the digits' segments show faintly in the glass.)
      '#' => lit ? mix(meterGlow, 0xFFFFFFFF, 0.3) : 0xFF3A1A14,
      '.' => lit ? 0xFF3A1008 : 0xFF140C0C,
      'p' => lit ? 0xFF6CF08A : 0xFF1C3A24,
      'b' => plastic.tint(lit ? 0xFF6A6C72 : 0xFF54565C, x, y, 0.08),
      _ => plastic.tint(0xFF1C1D20, x, y, 0.1),
    };
  });
}

/// Paints the fare meter's face on the interior parts' [page], unlit.
void paintServiceCabin(Uint32List page) =>
    _meterTile(CabinPage(page), lit: false);

/// [lit] (the interior parts' lit page) with the fare meter's display on.
Uint32List litServiceCabin(Uint32List lit) {
  _meterTile(CabinPage(lit), lit: true);
  return lit;
}

/// A taxi sign's mark, texel by texel (16 x 8): the lens's edge (-), its
/// lens (.) and its mark (#): four plain letters cut by hand, three
/// texels wide.
const _signMark = [
  '----------------',
  '................',
  '..###..#..#.#.#.',
  '...#..#.#.#.#.#.',
  '...#..###..#..#.',
  '...#..#.#.#.#.#.',
  '...#..#.#.#.#.#.',
  '----------------',
];

/// [c] as bright as it goes (its strongest channel full), for a lamp
/// lit.
int _full(int c) {
  final r = c >> 16 & 255, g = c >> 8 & 255, b = c & 255;
  final k = 255 / math.max(1, math.max(r, math.max(g, b)));
  int ch(int v) => (v * k).round().clamp(0, 255);
  return 0xFF000000 | ch(r) << 16 | ch(g) << 8 | ch(b);
}

void _tiles(Page page, ServiceSpec s, {required bool lit}) {
  final plastic = grain('acrylic');
  // The sign: a milky lens in its colour, its mark in the mark's. Lit, the
  // bulb shows through it: white-hot at the lens's middle, falling to the
  // lens's own colour at full strength (a little of the bulb's warmth in
  // it, so a white lens glows too) toward its ends and its rim.
  final glow = mix(_full(s.sign), 0xFFFFB040, 0.22);
  int hot(double u, double v) {
    final du = (u - 0.5) * 2, dv = (v - 0.5) * 2;
    final t = (1 - du * du * 0.9 - dv * dv * 0.35).clamp(0.0, 1.0);
    return mix(glow, 0xFFFFFFFF, 0.78 * t * t);
  }

  int lens(int x, int y, double u, double v) {
    if (lit) return hot(u, v);
    return plastic.tint(mix(s.sign, 0xFFFFFFFF, 0.12), x, y, 0.06);
  }

  // (The mark is paint on the lens: lit from behind it is a dark shape,
  // whatever its colour; a pale mark keeps a little of it.)
  final pale =
      ((s.signMark >> 16 & 255) +
          (s.signMark >> 8 & 255) +
          (s.signMark & 255)) /
      765;
  final mark = lit
      ? mix(s.signMark, 0xFF000000, 0.35 + 0.4 * pale)
      : s.signMark;
  final edge = lit ? glow : shade(s.sign, 0.72);
  final sign = Atlas.sign;
  page.fill(sign, (x, y, u, v) {
    final ch = _signMark[y - sign.y.toInt()][x - sign.x.toInt()];
    return switch (ch) {
      '#' => mark,
      '-' => edge,
      _ => lens(x, y, u, v),
    };
  });
  // (Its top, its ends and a globe: between the two.)
  page.fill(Atlas.signPlain, (x, y, u, v) => lens(x, y, 0.5, v * 0.5 + 0.6));
  final band = Atlas.signBand;
  page.fill(band, (x, y, u, v) {
    final ty = y - band.y.toInt();
    return ty == 1 || ty == 2 ? mark : lens(x, y, 0.5, 0.5);
  });
  // A beacon's lens: a fluted dome in its colour, the bulb's glint in its
  // middle, darker toward its foot (lit: a deep bright colour, a small hot
  // core: white in it would wash it out).
  for (final (t, color) in [
    (Atlas.beacon, s.beacon),
    (Atlas.beacon2, s.beacon2),
  ]) {
    page.fill(t, (x, y, u, v) {
      final tx = x - t.x.toInt(), ty = y - t.y.toInt();
      final core = (tx == 3 || tx == 4) && (ty == 3 || ty == 4);
      if (lit) {
        final c = _full(color);
        if (core) return mix(c, 0xFFFFFFFF, 0.55);
        return ty.isEven ? c : mix(c, 0xFFFFFFFF, 0.1);
      }
      // (The tile's rows run up a lens: its left is the lens's foot.)
      var c = shade(color, ty.isEven ? 0.86 : 0.7);
      if (tx < 2) c = shade(c, 0.86);
      if (core) c = mix(c, 0xFFFFFFFF, 0.45);
      if (tx == 6 && ty > 1) c = mix(c, 0xFFFFFFFF, 0.22);
      return c;
    });
  }
}

/// Paints [s]'s tiles on the car's [page]: the sign's face, its lens and
/// its band, the beacons' lenses, all unlit.
void paintService(Page page, ServiceSpec s) => _tiles(page, s, lit: false);

/// [lit] (the car's lit page) with [s]'s sign and beacons lit.
Uint32List litService(Uint32List lit, ServiceSpec s) {
  _tiles(Page(lit), s, lit: true);
  return lit;
}
