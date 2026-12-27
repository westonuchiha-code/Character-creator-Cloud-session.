/// Show paint jobs: whole-car custom paintwork, each painted on boards
/// (easel.dart) that follow the body's own lines (its belt, its sill,
/// its arches, its bonnet and roof, its lamps), so each one is laid out
/// afresh for every body. A paint job is a livery: its three colours are
/// the livery's, every shade in it is mixed from them, and it is in the
/// paint's own finish (candy panels, a metal-flake galaxy).
///
/// All of it is our own drawing: no brand, no words, no copy of anyone's
/// picture.
library;

import 'dart:math' as math;

import 'easel.dart';
import 'livery.dart';
import 'manga.dart' show inkOutline;
import 'tiles.dart';

const _white = 0xFFF8F6F0, _ink = 0xFF16141B;

/// A panel on the top that takes a picture of its own: from, to (back
/// from the nose) and how far out it goes each way.
typedef TopPanel = ({double from, double to, double half});

/// A paint job laid out on a body.
class PaintJob {
  PaintJob(this.livery, this.f, List<int> colors)
    : c1 = 0xFF000000 | colors[0],
      c2 = 0xFF000000 | colors[1],
      c3 = 0xFF000000 | colors[2];

  final Livery livery;
  final LiveryFrame f;
  final int c1, c2, c3;

  final _boards = <PanelFace, Easel>{};

  /// The dab of paint at a point of the car (null: the body's paint).
  Dab? at(PanelFace face, double s, double h, double z) {
    // (The two sides are painted alike.)
    final board = face == PanelFace.sideL ? PanelFace.sideR : face;
    final e = _boards[board] ??= _paint(board);
    return switch (board) {
      PanelFace.top => e.at(s, z),
      PanelFace.front || PanelFace.back => e.at(z, h),
      _ => e.at(s, h),
    };
  }

  // The body's lines.
  double get l => f.length;
  double get w2 => f.w2;
  double get base => f.base;
  double get sill => f.sill;
  double get crease => f.crease;
  double get fa => f.body.frontAxleS;
  double get ra => f.body.rearAxleS;
  double get arch => f.body.archRadius;
  double get hub => f.body.wheelRadius;
  double get cowl => f.body.cabin.first.$1;
  bool get bonnet => cowl > 0.62;

  /// Between the wheels: where the arches leave the side clear.
  double get mid0 => fa + arch + 0.05;
  double get mid1 => ra - arch - 0.05;

  /// The shoulder: the side's top at the door's front.
  double get shoulder => f.belt(fa + arch + 0.3);

  /// How far out ([s], [h]) is from the nearer wheel's hub.
  double wheel(double s, double h) {
    final dy = h - hub;
    final a = math.sqrt((s - fa) * (s - fa) + dy * dy);
    final b = math.sqrt((s - ra) * (s - ra) + dy * dy);
    return math.min(a, b);
  }

  /// The headlamps' sockets, on the right (a guess for a body that does
  /// not say).
  ({double z0, double z1, double y0, double y1}) get lamp =>
      f.lamp ??
      (z0: w2 * 0.5, z1: w2 * 0.8, y0: crease + 0.05, y1: crease + 0.18);

  /// The top's panels: the bonnet, the roof, what is behind the cabin (a
  /// boot, a truck's bed, a box's roof).
  late final List<TopPanel> panels = () {
    final roof = f.body.roofSpan, end = f.body.cabin.last.$1;
    return <TopPanel>[
      if (bonnet) (from: 0.1, to: cowl - 0.05, half: w2 - 0.1),
      (
        from: roof.$1 + 0.07,
        to: roof.$2 - 0.05,
        half: f.body.cabinHalfWidth(1) - 0.05,
      ),
      if (l - end > 0.3) (from: end + 0.07, to: l - 0.07, half: w2 - 0.1),
    ];
  }();

  /// A panel van's blank wall behind the doors, above the shoulder
  /// (null: glass there, or nothing).
  late final ({double s0, double s1, double y0, double y1})? wall = () {
    if (f.body.doors.isEmpty) return null;
    final s0 = f.body.doors.last.toS + 0.1, s1 = l - 0.42;
    final y0 = shoulder + 0.04, y1 = f.belt((s0 + s1) / 2) - 0.13;
    return s1 - s0 > 0.6 && y1 - y0 > 0.4
        ? (s0: s0, s1: s1, y0: y0, y1: y1)
        : null;
  }();

  // Mixing.
  Dab _d(int k, [double dark = 1]) {
    final c = k == 1 ? c1 : (k == 2 ? c2 : c3);
    return (k, dark == 1 ? c : shade(c, dark));
  }

  Dab _pale(int k, double t) {
    final d = _d(k);
    return (k, mix(d.$2, _white, t));
  }

  Dab _inkOf(int k) => (k, _ink);
  Dab _whiteOf(int k) => (k, _white);

  /// Between two of the colours.
  Dab _between(int a, int b, double t) =>
      (t < 0.5 ? a : b, mix(_d(a).$2, _d(b).$2, t));

  /// [ramp] at [t] (0..1), its steps dithered into each other.
  static Dab _step(List<Dab> ramp, double t, int i, int j) {
    final v = t.clamp(0.0, 1.0) * (ramp.length - 1);
    final k = math.min(v.floor(), ramp.length - 2);
    // (Mostly plain steps, dithered only where two meet.)
    return dither(i, j, (v - k - 0.5) * 2.2 + 0.5) ? ramp[k + 1] : ramp[k];
  }

  Easel _paint(PanelFace face) {
    final e = Easel(face, f);
    switch (livery) {
      case Livery.monsterFace:
        _monster(e);
      case Livery.flowingHair:
        _hair(e);
      case Livery.candyPanels:
        _candy(e);
      case Livery.webFans:
        _webs(e);
      case Livery.showScrolls:
        _scrolls(e);
      case Livery.tornOpen:
        _torn(e);
      case Livery.folkFlowers:
        _flowers(e);
      case Livery.colourGrid:
        _grid(e);
      case Livery.serape:
        _serape(e);
      case Livery.comicSunset:
        _comic(e);
      case Livery.boneDriver:
        _bones(e);
      case Livery.koiWaves:
        _koi(e);
      case Livery.pixels:
        _pixels(e);
      case Livery.lineScallops:
        _lines(e);
      case Livery.streetShapes:
        _street(e);
      case Livery.flameLicks:
        _licks(e);
      case Livery.colourBands:
        _bands(e);
      case Livery.neonGeometry:
        _neon(e);
      case Livery.galaxy:
        _galaxy(e);
      default:
        break;
    }
    return e;
  }

  static bool _isSide(Easel e) => e.face == PanelFace.sideR;

  /// A point's height, and how far out it is, whichever face it is on.
  (double s, double h, double z) _place(Easel e, double p, double q) =>
      switch (e.face) {
        PanelFace.top => (p, f.body.top(p.clamp(0.0, l)), q),
        PanelFace.front => (0, q, p),
        PanelFace.back => (l, q, p),
        _ => (p, q, w2),
      };

  // ---- A monster's face -------------------------------------------------

  /// Skin over the nose, a wide mouth of crooked teeth across the bumper
  /// and round the corners, staring eyes round the lamps, a furrowed
  /// brow up the bonnet, the skin ending in tufts of fur.
  void _monster(Easel e) {
    final skin = _d(1), dark = _d(1, 0.55), deep = _d(1, 0.3);
    final light = _pale(1, 0.4);
    final gum = _d(2), gullet = _d(2, 0.45);
    final tooth = _pale(3, 0.25);
    final y0 = base + 0.045, y1 = math.max(crease + 0.03, lamp.y0 - 0.065);
    void teeth(double from, double to, int seed) {
      // Two rows, each tooth its own width, length and lean.
      for (final up in [true, false]) {
        var p = from + (up ? 0.0 : 0.03);
        for (var k = 0; p < to - 0.03; k++) {
          final wide = 0.095 + 0.055 * hash01(k, up ? 1 : 2, seed);
          final long = (y1 - y0) * (0.33 + 0.13 * hash01(k, up ? 3 : 4, seed));
          final lean = (hash01(k, up ? 5 : 6, seed) - 0.5) * 0.03;
          final root = up ? y1 : y0, tip = up ? y1 - long : y0 + long;
          final end = math.min(p + wide, to);
          e.fill(
            [
              (p + 0.004, root),
              (end - 0.004, root),
              (end - 0.016 + lean, tip),
              (p + 0.014 + lean, tip + (up ? -0.008 : 0.008)),
            ],
            tooth,
            ink: _inkOf(2),
            line: 0.012,
          );
          p = end + 0.008;
        }
      }
    }

    switch (e.face) {
      case PanelFace.front:
        e.all((_, _, _, _) => skin);
        // Folds beside the nose, up to the brow.
        for (final k in [1.0, -1.0]) {
          final z0 = k * 0.05, z1 = k * w2;
          for (final (n, d) in [(0, dark), (1, light), (2, dark)]) {
            final up = y1 + 0.075 + n * 0.028;
            e.stroke(
              curve([
                (z1, up - 0.02),
                (k * w2 * 0.6, up + 0.015),
                (z0 + k * 0.1, up + 0.05),
                (z0, up + 0.12),
              ]),
              0.022,
              d,
            );
          }
        }
        // The lips, the mouth, the teeth.
        e.box(-w2, y0 - 0.05, w2, y1 + 0.06, (_, q, _, _) {
          if (q > y1 + 0.038 || q < y0 - 0.03) return deep;
          return q > y1 + 0.012 || q < y0 - 0.008 ? light : gum;
        });
        e.box(
          -w2,
          y0 + (y1 - y0) * 0.36,
          w2,
          y0 + (y1 - y0) * 0.66,
          (_, _, _, _) => gullet,
        );
        teeth(-w2, w2, 71);
        // The eyes: whites round the lamps, heavy lids.
        final e0 = lamp;
        final ez = (e0.z0 + e0.z1) / 2, ey = (e0.y0 + e0.y1) / 2;
        final rz = math.min((e0.z1 - e0.z0) / 2 + 0.1, w2 - ez + 0.03);
        final ry = (e0.y1 - e0.y0) / 2 + (bonnet ? 0.075 : 0.12);
        for (final k in [1.0, -1.0]) {
          e.oval(k * ez, ey, rz, ry, _whiteOf(3), ink: _inkOf(1), line: 0.026);
          e.stroke(
            curve([
              (k * (ez - rz - 0.04), ey + ry * 0.45),
              (k * ez, ey + ry + 0.02),
              (k * (ez + rz), ey + ry + 0.05),
            ]),
            0.05,
            deep,
          );
          e.stroke(
            curve([
              (k * (ez - rz - 0.05), ey + ry * 0.45 + 0.045),
              (k * ez, ey + ry + 0.065),
              (k * (ez + rz), ey + ry + 0.095),
            ]),
            0.03,
            light,
          );
        }
      case PanelFace.sideR || PanelFace.sideL:
        // The skin, ending in tufts of fur that point back.
        final edge = fa + arch * 0.4;
        double fur(double q, double at) {
          final t = q / 0.11;
          final n = t.floor();
          final up = t - n;
          return at +
              0.09 +
              (0.13 + 0.1 * hash01(n, 3, 9)) * (1 - (up - 0.35).abs() * 1.5);
        }

        e.all((p, q, _, _) {
          if (p < fur(q, edge)) return skin;
          if (p < fur(q, edge) + 0.035) return _inkOf(1);
          return null;
        });
        // (Shaded tufts among it.)
        for (var n = 0; n < 9; n++) {
          final q = base + 0.1 + n * 0.11;
          final p = 0.16 + 0.3 * hash01(n, 1, 41);
          if (wheel(p, q) < arch + 0.05 || q < y1 + 0.1) continue;
          e.stroke(
            [(p, q + 0.03), (p + 0.1, q + 0.02), (p + 0.2, q - 0.02)],
            0.045,
            n.isEven ? dark : light,
            to: 0,
          );
        }
        // The mouth's corner.
        final c = math.max(0.12, fa - arch - 0.04);
        final mouth = <P>[
          (-0.05, y1),
          (c * 0.7, y1 + 0.01),
          (c, (y0 + y1) / 2 + 0.05),
          (c * 0.7, y0 + 0.02),
          (-0.05, y0),
        ];
        e.stroke(mouth, 0.13, deep);
        e.stroke(mouth, 0.09, light);
        e.fill(mouth, gum);
        teeth(-0.03, c * 0.8, 72);
      case PanelFace.top:
        // The brow: rolls of skin across the bonnet; a body with none:
        // over the windscreen.
        final from = bonnet ? 0.0 : f.body.roofSpan.$1 - 0.1;
        final to = bonnet ? cowl - 0.02 : from + 0.62;
        double rag(double q) {
          final t = q.abs() / 0.13, n = t.floor();
          return (1 - (t - n - 0.5).abs() * 2) * (0.1 + 0.1 * hash01(n, 2, 5));
        }

        e.all((p, q, _, _) {
          if (p < to - 0.2 + rag(q)) return skin;
          return p < to - 0.17 + rag(q) ? _inkOf(1) : null;
        });
        final room = to - 0.24 - from;
        for (var n = 0; n < 4; n++) {
          final s = from + 0.07 + room * n / 4;
          for (final (off, d, wide) in [
            (0.0, deep, 0.035),
            (0.032, dark, 0.04),
            (0.075, light, 0.035),
          ]) {
            for (final k in [1.0, -1.0]) {
              e.stroke(
                curve([
                  (s + off + 0.1, k * (w2 - 0.06)),
                  (s + off + 0.06, k * w2 * 0.62),
                  (s + off - 0.02, k * w2 * 0.3),
                  (s + off + 0.035, 0),
                ]),
                wide,
                d,
              );
            }
          }
        }
      case PanelFace.back:
        break;
    }
  }

  // ---- Flowing hair -----------------------------------------------------

  /// A line-drawn face looking ahead from behind the front wheel, its
  /// hair streaming the length of the side in coloured locks.
  void _hair(Easel e) {
    if (e.face == PanelFace.front || e.face == PanelFace.top) return;
    final locks = <Dab>[
      _d(1),
      _pale(3, 0.35),
      _d(2),
      _between(1, 3, 0.5),
      _d(2, 0.55),
      _d(3),
      _pale(1, 0.45),
      _between(2, 3, 0.45),
      _d(1, 0.6),
      _pale(2, 0.5),
    ];
    final tall = math.min(shoulder - sill - 0.03, 0.62);
    final chin = sill + 0.02 + (shoulder - sill - 0.03 - tall) * 0.6;
    final hs = mid0 + 0.02 + tall * 0.42;
    final hh = chin + tall * 0.62;
    // Locks: bands that spread from the head, sway and swell.
    Dab? lock(double s, double q) {
      final run = s - (hs - tall * 0.12);
      final top = f.belt(math.min(s, l - 0.08)) + 0.3;
      final up = tall * 0.45 + (top - hh - tall * 0.45) * _ease(run / 0.75);
      final down = tall * 0.62 + (hh - base - tall * 0.62) * _ease(run / 0.5);
      final v = q > hh ? (q - hh) / up : (q - hh) / down;
      final sway =
          0.11 * math.sin(run * 4.2 + v * 1.5) * _ease(run / 0.35) +
          0.05 * math.sin(run * 9.0 - v * 4) * _ease(run / 0.6);
      final t = v + sway;
      if (run < 0 || t.abs() > 1.05) return null;
      if (t.abs() > 0.97) return _inkOf(1);
      // (Each lock swells and thins along its length.)
      final many = 3.6 + 3.2 * (q > hh ? top - hh : hh - base);
      final x = t * many + 0.42 * math.sin(run * 3.1 + t * 7);
      final n = x.floor(), r = x - n;
      final thick = 0.115 + 0.05 * math.sin(run * 6 + n * 2.0);
      if (r < thick * 1.25) return _inkOf(2);
      // (A lick of light in some.)
      if (n.isEven && r > 0.52 && r < 0.68 && math.sin(run * 5 + n) > 0.1) {
        return _pale(3, 0.75);
      }
      return locks[(n * 3 + 60) % locks.length];
    }

    // (Never up the window pillars.)
    Dab? inside(double s, double q) =>
        q > f.belt(math.min(s, l - 0.1)) + 0.015 ? null : lock(s, q);

    if (e.face == PanelFace.back) {
      // (Streaming on round the tail.)
      e.all((p, q, _, _) => inside(l + w2 - p.abs(), q));
      return;
    }
    e.all((p, q, _, _) => inside(p, q));
    // The face, pale, drawn in a line.
    P at(double x, double y) => (hs - x * tall, chin + y * tall);
    final face = curve([
      at(-0.04, 1.0),
      at(0.15, 0.99),
      at(0.29, 0.86),
      at(0.32, 0.72),
      at(0.29, 0.62),
      at(0.36, 0.53),
      at(0.43, 0.445),
      at(0.33, 0.41),
      at(0.375, 0.34),
      at(0.32, 0.3),
      at(0.355, 0.245),
      at(0.28, 0.19),
      at(0.31, 0.1),
      at(0.21, 0.01),
      at(0.04, 0.09),
      at(-0.1, 0.24),
    ], steps: 4);
    final cut = <P>[...face, at(-0.1, 0.8)];
    e.fill(cut, _pale(3, 0.82));
    e.stroke(face, e.fine * 1.35, _inkOf(1));
    // The hair over the brow and behind the cheek.
    for (final (n, pts) in [
      [at(-0.12, 1.02), at(0.12, 0.97), at(0.17, 0.84), at(0.1, 0.72)],
      [at(-0.12, 0.9), at(0.0, 0.84), at(0.04, 0.62), at(-0.04, 0.46)],
      [at(-0.12, 0.72), at(-0.07, 0.6), at(-0.04, 0.4), at(-0.1, 0.22)],
    ].indexed) {
      e.stroke(curve(pts), tall * 0.17, _inkOf(2), to: tall * 0.08);
      e.stroke(curve(pts), tall * 0.1, locks[n * 2], to: 0.01);
    }
    // The eye, its brow, the lips.
    e.stroke([at(0.14, 0.61), at(0.25, 0.63)], 0.022, _inkOf(1));
    e.stroke([at(0.2, 0.57), at(0.2, 0.53)], 0.03, _d(2, 0.75));
    e.stroke([at(0.14, 0.72), at(0.27, 0.72)], e.fine, _inkOf(1));
    e.stroke([at(0.25, 0.315), at(0.32, 0.315)], 0.032, _d(1));
    e.stroke([at(0.25, 0.265), at(0.31, 0.265)], 0.026, _d(1, 0.75));
  }

  static double _ease(double t) {
    final c = t.clamp(0.0, 1.0);
    return c * c * (3 - 2 * c);
  }

  // ---- Lowrider panels --------------------------------------------------

  /// The side's long panel between the wheels, pointed both ends.
  List<P> _spear(double inset) {
    final y0 = sill + 0.03, y1 = shoulder - 0.04;
    final mid = (y0 + y1) / 2 + 0.02;
    return [
      (mid0 + inset, mid + 0.02),
      (mid0 + inset + 0.13, y1),
      (mid1 - 0.05, y1),
      (mid1, y1 - 0.06),
      (mid1 - 0.12, y0),
      (mid0 + 0.1 + inset, y0),
    ];
  }

  /// A long thin panel over each arch, along the shoulder.
  List<List<P>> get _fins {
    final y1 = shoulder - 0.04;
    final over = hub + arch + 0.05;
    return [
      if (y1 - over > 0.12 && mid0 > 0.7)
        [
          (0.16, over + (y1 - over) * 0.1),
          (0.24, math.min(y1, f.belt(0.24) - 0.04)),
          (mid0 - 0.02, y1),
          (mid0 - 0.09, over),
        ],
      if (y1 - over > 0.12)
        [
          (mid1 + 0.1, over),
          (mid1 + 0.04, y1),
          (l - 0.2, y1),
          (l - 0.13, y1 - (y1 - over) * 0.5),
          (l - 0.2, over),
        ],
      if (wall case (:final s0, :final s1, y0: final b0, y1: final b1))
        [
          (s0, b0 + 0.14),
          (s0, b1 - 0.02),
          (s0 + 0.05, b1),
          (s1 - 0.12, b1),
          (s1 + 0.12, b0 + 0.1),
          (s1 + 0.04, b0),
          (s0 + 0.14, b0),
        ],
    ];
  }

  /// The top's panels cut in shapes: a bonnet's two halves (wide at the
  /// screen, narrow at the nose), a roof's two, a deck's.
  List<List<P>> _halves(double gap) => [
    for (final (n, p) in panels.indexed)
      if (p.half > 0.3 && p.to - p.from > 0.4)
        n == 0 && bonnet
            ? [
                (p.from + 0.05, gap),
                (p.from, p.half * 0.4),
                (p.to - 0.02, p.half),
                (p.to - 0.02, gap),
              ]
            : [
                (p.from + 0.03, gap),
                (p.from + 0.03, p.half),
                (p.to - 0.12, p.half),
                (p.to - 0.02, p.half * 0.55),
                (p.to - 0.02, gap),
              ],
  ];

  /// Candy panels: borders within borders, the middle fading from deep
  /// to bright under fine lines.
  void _candy(Easel e) {
    void panel(List<P> pts, P eye) {
      final far = pts
          .map(
            (p) => math.sqrt(
              math.pow(p.$1 - eye.$1, 2) + math.pow(p.$2 - eye.$2, 2),
            ),
          )
          .reduce(math.max);
      final near = pts
          .map(
            (p) => math.sqrt(
              math.pow(p.$1 - eye.$1, 2) + math.pow(p.$2 - eye.$2, 2),
            ),
          )
          .reduce(math.min);
      final wide = e.fine;
      final fade = [
        _d(1, 0.42),
        _d(1, 0.7),
        _d(1),
        _between(1, 3, 0.4),
        _pale(1, 0.45),
      ];
      e.shape(pts, (p, q, edge, i, j) {
        final n = (edge / wide).floor();
        if (n < 1) return _inkOf(2);
        if (n < 3) return _d(2);
        if (n < 4) return _pale(3, 0.6);
        if (n < 5) return _d(2, 0.4);
        if (n < 6) return _d(3);
        // The fade: lines fanning from the eye, arcs across them.
        final dx = p - eye.$1, dy = q - eye.$2;
        final d = math.sqrt(dx * dx + dy * dy);
        final t = (d - near) / (far - near);
        final ang = (math.atan2(dy, dx).abs()) / 0.21;
        if ((ang - ang.round()).abs() * 0.21 * d < wide * 0.42 && d > 0.25) {
          return _pale(1, 0.72);
        }
        return _step(fade, t, i, j);
      });
    }

    switch (e.face) {
      case PanelFace.sideR || PanelFace.sideL:
        panel(_spear(0), (mid0 - 0.25, (sill + shoulder) / 2 + 0.02));
        for (final fin in _fins) {
          panel(fin, (fin.first.$1 - 0.35, fin.first.$2 + 0.05));
        }
      case PanelFace.top:
        for (final h in _halves(0.035)) {
          panel(h, (h.first.$1 - 0.3, h.first.$2 + 0.06));
        }
        e.mirror();
      case PanelFace.front:
        e.box(-w2, base + 0.03, w2, base + 0.03 + e.ty * 4, (_, q, _, _) {
          final n = ((q - base - 0.03) / e.ty).floor();
          return n == 0 || n == 3 ? _d(2) : _d(3);
        });
      case PanelFace.back:
        final y1 = f.belt(l - 0.1) - 0.05;
        panel(
          [
            (0.02, crease + 0.05),
            (0.02, y1),
            (w2 * 0.55, y1),
            (w2 * 0.42, crease + 0.05),
          ],
          (0.1, crease - 0.35),
        );
        e.mirror();
    }
  }

  /// Spider-web fans in the top's panels, fish scales along the sides,
  /// broad pale borders round them.
  void _webs(Easel e) {
    final rim = _d(2);
    final fade = [_d(1, 0.35), _d(1, 0.6), _d(1, 0.85), _d(1), _pale(1, 0.3)];
    Dab? border(double edge) {
      final n = (edge / e.fine).floor();
      if (n < 2) return rim;
      if (n < 3) return _d(1, 0.4);
      return null;
    }

    if (e.face == PanelFace.top) {
      for (final h in _halves(0.045)) {
        // The web hangs from the panel's nose end.
        final eye = (h.first.$1 - 0.02, h.first.$2 + 0.05);
        final far = h.map((p) => p.$1).reduce(math.max) - eye.$1;
        const spoke = math.pi / 2 / 6;
        e.shape(h, (p, q, edge, i, j) {
          final b = border(edge);
          if (b != null) return b;
          final dx = p - eye.$1, dy = q - eye.$2;
          final d = math.sqrt(dx * dx + dy * dy);
          final a = math.atan2(dy, dx) / spoke;
          final off = (a - a.round()).abs();
          if (off * spoke * d < e.fine * 0.5) return _pale(2, 0.5);
          // (A thread sags between two spokes, toward the eye.)
          final sag = 1 - 0.13 * (1 - math.pow(1 - off * 2, 2));
          final ring = far * 0.17;
          final r = d / (2 - sag) / ring;
          if (d > ring * 0.8 && (r - r.round()).abs() * ring < e.fine * 0.5) {
            return _pale(2, 0.5);
          }
          return _step(fade, 1 - (r - r.floor()) * 0.75, i, j);
        });
      }
      e.mirror();
      return;
    }
    // Scales: rows of round scales, each lit at its rim.
    Dab scale(double p, double q, int i, int j) {
      const pitch = 0.105, row = 0.062;
      for (var k = (q / row).ceil() + 1; k > (q / row).floor() - 2; k--) {
        // (The lower rows lie over the upper ones' feet.)
        final n = (q / row).floor() * 2 - k + 1;
        final off = n.isOdd ? pitch / 2 : 0.0;
        final cp = ((p - off) / pitch).roundToDouble() * pitch + off;
        final cq = n * row + 0.01;
        final d = math.sqrt(math.pow(p - cp, 2) + math.pow(q - cq, 2));
        if (d < pitch * 0.56) {
          final t = d / (pitch * 0.56);
          return t > 0.8 ? _pale(2, 0.25) : _step(fade, 0.95 - t, i, j);
        }
      }
      return _d(1, 0.5);
    }

    if (_isSide(e)) {
      for (final pts in [_spear(0), ..._fins]) {
        e.shape(pts, (p, q, edge, i, j) => border(edge) ?? scale(p, q, i, j));
      }
    } else if (e.face == PanelFace.back) {
      final y1 = f.belt(l - 0.1) - 0.05;
      e.shape([
        (-w2 * 0.5, crease + 0.05),
        (-w2 * 0.66, y1),
        (w2 * 0.66, y1),
        (w2 * 0.5, crease + 0.05),
      ], (p, q, edge, i, j) => border(edge) ?? scale(p, q, i, j));
    } else {
      e.box(-w2, base + 0.03, w2, base + 0.03 + e.ty * 2, (_, _, _, _) => rim);
    }
  }

  /// Spears and teardrops lined twice, scrolls curling along the sides.
  void _scrolls(Easel e) {
    final line = _d(2);
    void drop(List<P> pts) {
      e.shape(pts, (p, q, edge, i, j) {
        final n = (edge / e.fine).floor();
        if (n < 1) return line;
        if (n < 2) return _d(1, 0.45);
        if (n < 3) return _pale(1, 0.55);
        // (Combed: fine waves down the middle.)
        final w = (p * 9 + 0.7 * math.sin(q * 22)) % 1;
        return w < 0.4 ? _pale(1, 0.28) : _d(1);
      });
    }

    // A scroll: an arm in to its eye.
    void scroll(double cp, double cq, double r, double from, double turn) {
      final pts = <P>[
        for (var k = 0; k <= 26; k++)
          (
            cp + r * (1 - k / 32) * math.cos(from + turn * k * 0.33),
            cq + r * (1 - k / 32) * math.sin(from + turn * k * 0.33),
          ),
      ];
      e.stroke(pts, e.fine * 1.3, line, to: e.fine);
      e.oval(pts.last.$1, pts.last.$2, e.fine * 1.1, e.fine * 1.1, line);
    }

    if (_isSide(e)) {
      // A vine along the middle, scrolls either side of it in turn.
      final y0 = sill + 0.05, y1 = shoulder - 0.05;
      final mid = (y0 + y1) / 2, r = math.min(0.125, (y1 - y0) / 3.4);
      final n = ((mid1 - mid0 - 0.2) / (r * 2.15)).floor();
      final pitch = (mid1 - mid0 - 0.16) / n;
      P vine(double s) =>
          (s, mid + r * 0.62 * math.sin((s - mid0 - 0.08) / pitch * math.pi));
      e.stroke(
        [for (var s = mid0; s <= mid1; s += 0.02) vine(s)],
        e.fine * 1.7,
        line,
      );
      for (var k = 0; k < n; k++) {
        final s = mid0 + 0.08 + pitch * (k + 0.5);
        final up = k.isEven ? -1.0 : 1.0;
        scroll(s, mid + up * r * 0.85, r * 0.8, -up * math.pi / 2 + 0.6, up);
        // (A leaf on the vine's other side.)
        final tip = mid - up * r * 1.55;
        e.fill(
          [
            (s - r * 0.3, mid - up * r * 0.78),
            (s + r * 0.55, tip),
            (s + r * 0.25, mid - up * r * 0.72),
          ],
          _pale(1, 0.4),
          ink: line,
          line: e.fine * 0.6,
        );
      }
      if (wall case (:final s0, :final s1, y0: final b0, y1: final b1)) {
        // (A blank wall: one long spear, scrolls over and under it.)
        final m = (b0 + b1) / 2 - 0.03, c = (s0 + s1) / 2, r = (b1 - b0) * 0.2;
        final h = (s1 - s0) / 2;
        drop(
          curve([
            (c - h * 0.8, m),
            (c - h * 0.45, m + r * 0.8),
            (c + h * 0.9, m),
            (c - h * 0.45, m - r * 0.8),
          ], closed: true),
        );
        for (final k in [1.0, -1.0]) {
          scroll(c - h * 0.1, m + k * r * 1.25, r * 0.8, -k * math.pi / 2, k);
          scroll(c + h * 0.45, m + k * r * 1.0, r * 0.6, -k * math.pi / 2, k);
        }
      }
      // Lines along the belt and over the arches.
      for (final (off, d) in [(0.045, line), (0.045 + e.fine * 2, _d(1))]) {
        e.all((p, q, _, _) {
          if (p < 0.06 || p > l - 0.06) return null;
          return (q - (f.belt(p) - off)).abs() < e.ty * 0.55 &&
                  q < shoulder + 0.02
              ? d
              : null;
        });
      }
      return;
    }
    if (e.face == PanelFace.top) {
      for (final h in _halves(0.05)) {
        final a = h.first.$1, b = h.map((p) => p.$1).reduce(math.max);
        final half = h.map((p) => p.$2).reduce(math.max);
        final len = b - a;
        // A spear from the panel's back toward the nose, a hook inside
        // it, and a scroll at the outer corner.
        drop(
          curve([
            (a + len * 0.04, 0.07),
            (a + len * 0.5, half * 0.24),
            (a + len * 0.78, half * 0.36),
            (a + len * 0.68, half * 0.62),
            (a + len * 0.4, half * 0.55),
          ], closed: true),
        );
        e.stroke(
          curve([
            (a + len * 0.02, 0.035),
            (a + len * 0.5, 0.05),
            (a + len * 0.92, half * 0.2),
            (a + len * 0.95, half * 0.5),
            (a + len * 0.8, half * 0.62),
          ]),
          e.fine * 1.3,
          line,
        );
        final r = math.min(0.11, half * 0.2);
        scroll(b - r * 1.5, half - r * 1.1, r, math.pi * 1.15, 1);
        e.stroke(
          curve([
            (b - r * 2.5, half - r * 1.3),
            (a + len * 0.55, half * 0.85),
            (a + len * 0.25, half * 0.55),
          ]),
          e.fine * 1.3,
          line,
        );
      }
      e.mirror();
      return;
    }
    if (e.face == PanelFace.back) {
      final y1 = f.belt(l - 0.1) - 0.05, y0 = crease + 0.06;
      final r = math.min(0.11, (y1 - y0) / 2.2);
      scroll(w2 * 0.32, (y0 + y1) / 2, r, math.pi, 1);
      e.stroke(
        curve([
          (w2 * 0.32 - r, (y0 + y1) / 2),
          (w2 * 0.1, y1 - 0.02),
          (0, y1 - 0.01),
        ]),
        e.fine * 1.3,
        line,
      );
      e.mirror();
    }
  }

  // ---- Torn open --------------------------------------------------------

  /// The paint torn away from the tail: riveted plate under it, and in
  /// the plate's openings the works: gears, pipes, coils.
  void _torn(Easel e) {
    if (e.face == PanelFace.front) return;
    final tear = mid0 + (mid1 - mid0) * 0.26;
    // The torn edge: ragged, leaning.
    double edge(double q) {
      final x = q / 0.085, n = x.floor();
      final a = hash01(n, 1, 77), b = hash01(n + 1, 1, 77);
      final r = x - n;
      return (a + (b - a) * r - 0.5) * 0.24 +
          0.09 * math.sin(q * 6.5) +
          0.035 * (r < 0.5 ? r : 1 - r);
    }

    double past(double p, double q) => switch (e.face) {
      PanelFace.back => 1,
      PanelFace.top => p - (f.body.roofSpan.$1 + 0.55 + edge(q + 4)),
      _ => p - (tear + (q - sill) * 0.45 + edge(q)),
    };

    final plate = [_d(1, 0.62), _d(1, 0.82), _d(1), _pale(1, 0.22)];
    final rust = mix(c1, 0xFF9A4A1E, 0.62);
    Dab metal(double p, double q, int i, int j) {
      final (s, h, z) = _place(e, p, q);
      final n =
          cloud(s * 5, h * 5, z * 5, 3) * 0.7 +
          cloud(s * 17, h * 17, z * 17, 4) * 0.3;
      if (n < 0.3) return (1, dither(i, j, 0.6) ? rust : _d(1, 0.6).$2);
      return _step(plate, n * 1.25 - 0.15, i, j);
    }

    // An opening in the plate, a rolled rim round it, rivets outside.
    void opening(List<P> hole, void Function() works) {
      e.stroke([...hole, hole.first], 0.05, _d(1, 0.42));
      e.stroke([...hole, hole.first], 0.024, _pale(1, 0.4));
      e.shape(hole, (p, q, d, i, j) => d < 0.02 ? _inkOf(2) : _d(2, 0.35));
      works();
    }

    void gear(double cp, double cq, double r, int teeth, List<P> hole) {
      e.box(cp - r, cq - r, cp + r, cq + r, (p, q, i, j) {
        if (!insidePoly(p, q, hole)) return null;
        final dx = p - cp, dy = q - cq;
        final d = math.sqrt(dx * dx + dy * dy) / r;
        final a = math.atan2(dy, dx) * teeth / (2 * math.pi);
        final rim = (a - a.floor()) < 0.5 ? 1.0 : 0.78;
        if (d > rim) return null;
        if (d < 0.2) return _inkOf(2);
        if (d < 0.36) return _pale(2, 0.75);
        if (d < 0.52) return _d(2, 0.4);
        // (Lit from above.)
        return dy > dx * 0.4 ? _pale(2, 0.62) : _pale(2, 0.25);
      });
    }

    void pipe(List<P> pts, double wide, List<P> hole, {bool ribbed = false}) {
      final line = curve(pts, steps: 30);
      e.shape(hole, (p, q, d, i, j) {
        if (d < 0.02) return null;
        var best = double.infinity, at = 0;
        for (final (k, o) in line.indexed) {
          final x = math.pow(p - o.$1, 2) + math.pow(q - o.$2, 2);
          if (x < best) {
            best = x.toDouble();
            at = k;
          }
        }
        final r = math.sqrt(best) / (wide / 2);
        if (r > 1.25) return null;
        if (r > 0.9) return _inkOf(2);
        if (ribbed && (at ~/ 3).isOdd) return _d(2, 0.5);
        return q > line[at].$2 ? _pale(2, 0.7) : _pale(2, 0.1);
      });
    }

    e.all((p, q, i, j) => past(p, q) > 0 ? metal(p, q, i, j) : null);

    void rivets(P a, P b) {
      final n = (_far(a, b) / 0.085).floor();
      for (var k = 0; k <= n; k++) {
        final p = a.$1 + (b.$1 - a.$1) * k / math.max(1, n);
        final q = a.$2 + (b.$2 - a.$2) * k / math.max(1, n);
        if (past(p, q) < 0.05) continue;
        e.box(p, q, p, q, (_, _, _, _) => _pale(1, 0.75));
        e.box(p, q - e.ty, p, q - e.ty, (_, _, _, _) => _d(1, 0.35));
      }
    }

    if (_isSide(e)) {
      final y0 = sill + 0.05, y1 = shoulder - 0.075;
      final from = tear + 0.27, to = mid1 + 0.01;
      if (to - from > 0.24) {
        final hole = <P>[
          (from + 0.05, y0),
          (from, y1 - 0.08),
          (from + 0.05, y1),
          (to - 0.02, y1),
          (to, y0 + 0.1),
          (to - 0.05, y0),
        ];
        final r = math.min((y1 - y0) * 0.42, (to - from) * 0.36);
        opening(hole, () {
          pipe(
            [(from, y1 - 0.05), (from + r * 1.6, y1 - 0.06), (to, y0 + 0.14)],
            0.075,
            hole,
            ribbed: true,
          );
          gear(from + r * 1.02, y0 + r * 1.05, r, 9, hole);
          gear(from + r * 2.45, y0 + r * 0.75, r * 0.6, 7, hole);
        });
        rivets((from - 0.03, y1 + 0.045), (to + 0.02, y1 + 0.045));
        rivets((from + 0.0, y0 - 0.04), (to - 0.02, y0 - 0.04));
      }
      // Rivets round the rear arch and up the tail; a coil behind it.
      for (var a = 0.1; a < math.pi; a += 0.24) {
        final p = ra + (arch + 0.06) * math.cos(a);
        final q = hub + (arch + 0.06) * math.sin(a);
        rivets((p, q), (p, q));
      }
      final over = hub + arch + 0.12, high = shoulder - 0.05;
      if (high - over > 0.13) {
        final hole = <P>[
          (ra - 0.12, over),
          (ra - 0.08, high),
          (l - 0.24, high),
          (l - 0.2, over),
        ];
        opening(hole, () {
          pipe(
            [(ra - 0.14, (over + high) / 2), (l - 0.18, (over + high) / 2)],
            (high - over) * 0.5,
            hole,
            ribbed: true,
          );
        });
      }
    } else if (e.face == PanelFace.top) {
      for (final p in panels) {
        final a = math.max(p.from + 0.05, f.body.roofSpan.$1 + 0.85);
        final b = p.to - 0.04;
        if (b - a < 0.25) continue;
        final z = p.half * 0.62;
        final hole = <P>[
          (a, -z * 0.7),
          (a + 0.05, z),
          (b, z * 0.8),
          (b - 0.04, -z),
        ];
        opening(hole, () {
          pipe(
            [(a, -z * 0.4), ((a + b) / 2, 0), (b, z * 0.55)],
            0.1,
            hole,
            ribbed: true,
          );
          pipe(
            [(a, z * 0.5), ((a + b) / 2, z * 0.45), (b, -z * 0.5)],
            0.06,
            hole,
          );
          final r = math.min(0.15, z * 0.6);
          gear(b - r * 1.2, -z * 0.45, r, 10, hole);
        });
        for (final k in [1.0, -1.0]) {
          rivets((a, k * (p.half - 0.03)), (b, k * (p.half - 0.03)));
        }
      }
    } else {
      final y0 = crease + 0.09, y1 = f.belt(l - 0.1) - 0.08;
      final z = w2 * 0.5;
      if (y1 - y0 > 0.12) {
        final hole = <P>[(-z, y0), (-z * 1.05, y1), (z * 1.05, y1), (z, y0)];
        opening(hole, () {
          final r = (y1 - y0) * 0.46;
          pipe(
            [(-z, y1 - r), (0, y0 + r * 0.8), (z, y1 - r)],
            0.07,
            hole,
            ribbed: true,
          );
          gear(-z * 0.45, (y0 + y1) / 2, r, 10, hole);
          gear(z * 0.5, (y0 + y1) / 2 - 0.01, r * 0.8, 9, hole);
        });
        rivets((-z, y1 + 0.045), (z, y1 + 0.045));
        rivets((-z, y0 - 0.04), (z, y0 - 0.04));
      }
    }
    // The tear itself: the paint's bare edge, its shadow on the plate.
    e.all((p, q, i, j) {
      final d = past(p, q);
      if (d <= 0 || e.face == PanelFace.back) return null;
      if (d < 0.03) return _whiteOf(1);
      return d < 0.065 ? _inkOf(1) : null;
    });
  }

  static double _far(P a, P b) {
    final x = a.$1 - b.$1, y = a.$2 - b.$2;
    return math.sqrt(x * x + y * y);
  }

  // ---- Folk flowers -----------------------------------------------------

  /// Big daisies with drooping petals, leaves growing up from the sills
  /// and a dragonfly on the nose, all outlined.
  void _flowers(Easel e) {
    final ink = _inkOf(2);
    void leaf(double p, double q, double long, double turn, Dab d) {
      final c = math.cos(turn), s = math.sin(turn);
      P at(double x, double y) =>
          (p + (x * c - y * s) * long, q + (x * s + y * c) * long);
      final pts = curve([
        at(0, 0),
        at(0.3, 0.2),
        at(0.7, 0.16),
        at(1, 0),
        at(0.7, -0.14),
        at(0.3, -0.18),
      ], closed: true);
      e.fill(pts, d, ink: ink, line: 0.016);
      e.stroke([at(0.12, 0), at(0.85, 0)], e.fine, _pale(2, 0.45));
    }

    // A daisy seen a little from above: its petals droop, long below.
    void daisy(
      double p,
      double q,
      double r, {
      int petals = 11,
      double droop = 0.35,
    }) {
      for (final back in [true, false]) {
        for (var k = 0; k < petals; k++) {
          final a = (k + 0.5) / petals * 2 * math.pi;
          final low = math.sin(a) < 0;
          if (low == back) continue;
          final reach = r * (1 - droop * math.sin(a));
          final tip = (p + math.cos(a) * reach, q + math.sin(a) * reach * 0.92);
          final side = math.pi / petals * 0.92;
          P rim(double off, double t) => (
            p + math.cos(a + off) * reach * t,
            q + math.sin(a + off) * reach * t * 0.92,
          );
          e.fill(
            curve(
              [
                (p, q),
                rim(side, 0.6),
                rim(side * 0.7, 0.88),
                tip,
                rim(-side * 0.7, 0.88),
                rim(-side, 0.6),
              ],
              closed: true,
              steps: 4,
            ),
            k.isEven ? _d(1) : _pale(1, 0.3),
            ink: ink,
            line: 0.012,
          );
        }
      }
      e.oval(p, q, r * 0.34, r * 0.3, _d(3), ink: ink, line: 0.018);
      e.oval(p - r * 0.05, q + r * 0.05, r * 0.16, r * 0.13, _pale(3, 0.5));
    }

    if (_isSide(e)) {
      // Leaves up from the sill all along, then the flowers.
      for (var s = 0.05, k = 0; s < l; s += 0.16, k++) {
        if ((s - fa).abs() < arch + 0.02 || (s - ra).abs() < arch + 0.02) {
          continue;
        }
        final up = 0.24 + 0.12 * hash01(k, 2, 12);
        leaf(
          s,
          base + 0.05,
          up,
          math.pi / 2 + (hash01(k, 3, 12) - 0.5) * 1.1,
          k % 3 == 0 ? _d(2, 0.7) : (k % 3 == 1 ? _d(2) : _between(2, 3, 0.4)),
        );
      }
      final r = math.min((shoulder - sill) * 0.42, (mid1 - mid0) * 0.24);
      final mid = sill + (shoulder - sill) * 0.56;
      // (A stalk under each.)
      for (final (p, q, k) in [
        (mid0 + r * 1.05, mid, 1.0),
        (mid1 - r * 0.85, mid + r * 0.1, 0.8),
      ]) {
        e.stroke([(p, q), (p + 0.03, sill)], 0.034, ink);
        e.stroke([(p, q), (p + 0.03, sill)], 0.018, _d(2));
        daisy(p, q, r * k);
      }
      // A box's tall side: a great one in the middle of it, two beside.
      final (bs, boxed, low, top) = signSpot(f);
      if (low > sill + 0.2) {
        final r = math.min(boxed * 0.44, (top - low) * 0.42);
        for (var n = 0; n < 5; n++) {
          leaf(
            bs,
            low + r * 1.15,
            r * 1.45,
            n * 1.26 + 0.3,
            n.isEven ? _d(2) : _d(2, 0.7),
          );
        }
        daisy(bs, low + r * 1.15, r, petals: 13);
        daisy(bs + r * 1.75, low + r * 1.9, r * 0.5, petals: 9, droop: 0.15);
        daisy(bs - r * 1.25, low + r * 2.1, r * 0.42, petals: 9, droop: 0.15);
      }
      // Small ones over the arches where there is room.
      final over = hub + arch + 0.03, room = shoulder - over;
      if (room > 0.13) {
        for (final p in [ra - 0.12, ra + 0.17]) {
          daisy(
            p,
            over + room * 0.5,
            math.min(room * 0.45, 0.13),
            petals: 8,
            droop: 0.1,
          );
        }
        if (fa - 0.1 > 0.15) {
          daisy(
            fa,
            over + room * 0.45,
            math.min(room * 0.42, 0.12),
            petals: 8,
            droop: 0.1,
          );
        }
      }
      return;
    }
    if (e.face == PanelFace.top) {
      for (final (n, p) in panels.indexed) {
        final len = p.to - p.from, mid = (p.from + p.to) / 2;
        if (n == 0) {
          // The dragonfly, its tail toward the screen, wings out.
          final k = math.min(math.min(len * 0.95, 0.95), p.half * 1.55);
          final head = mid - k * 0.4;
          for (final sgn in [1.0, -1.0]) {
            for (final (back, reach, d) in [
              (0.42, 0.6, _pale(2, 0.35)),
              (0.24, 0.66, _d(2)),
            ]) {
              final root = head + k * back * 0.8;
              final wing = curve([
                (root, sgn * 0.02),
                (root - k * 0.04, sgn * k * reach * 0.5),
                (root + k * 0.03, sgn * k * reach * 0.95),
                (root + k * 0.16, sgn * k * reach * 0.8),
                (root + k * 0.12, sgn * k * reach * 0.35),
              ], closed: true);
              e.fill(wing, d, ink: ink, line: 0.018);
              e.stroke(
                [
                  (root + k * 0.03, sgn * 0.05),
                  (root + k * 0.07, sgn * k * reach * 0.82),
                ],
                e.fine,
                ink,
              );
            }
          }
          e.stroke(
            [(head + k * 0.2, 0), (head + k * 0.95, 0)],
            k * 0.13,
            ink,
            to: k * 0.07,
          );
          e.stroke(
            [(head + k * 0.2, 0), (head + k * 0.93, 0)],
            k * 0.08,
            _d(1),
            to: k * 0.03,
          );
          for (var t = 0.42; t < 0.9; t += 0.14) {
            e.stroke(
              [(head + k * t, -k * 0.04), (head + k * t, k * 0.04)],
              e.fine,
              ink,
            );
          }
          e.oval(
            head + k * 0.2,
            0,
            k * 0.13,
            k * 0.085,
            _d(3),
            ink: ink,
            line: 0.018,
          );
          for (final sgn in [1.0, -1.0]) {
            e.oval(
              head + k * 0.045,
              sgn * k * 0.055,
              k * 0.06,
              k * 0.055,
              _d(1),
              ink: ink,
              line: 0.016,
            );
          }
        } else {
          final r = math.min(p.half * 0.62, len * 0.3);
          for (final (a, z, k) in [
            (p.from + r * 1.15, p.half * 0.25, 1.0),
            (p.to - r * 0.75, -p.half * 0.42, 0.68),
          ]) {
            if (p.to - p.from < r * 2.4 && k < 1) continue;
            for (var n = 0; n < 5; n++) {
              leaf(
                a,
                z,
                r * k * 1.35,
                n * 1.26 + 0.5,
                n.isEven ? _d(2) : _d(2, 0.7),
              );
            }
            daisy(a, z, r * k * 0.9, droop: 0);
          }
        }
      }
      return;
    }
    // The ends: leaves from the foot; a flower each side at the back.
    for (var k = -4; k <= 4; k++) {
      leaf(
        k * w2 / 4.4,
        base,
        0.26 + 0.05 * (k.abs() % 2),
        math.pi / 2 - k * 0.13,
        k.isEven ? _d(2) : _d(2, 0.7),
      );
    }
    if (e.face == PanelFace.back) {
      final y0 = crease + 0.05, y1 = f.belt(l - 0.1) - 0.03;
      daisy(
        -w2 * 0.3,
        (y0 + y1) / 2,
        math.min((y1 - y0) * 0.42, 0.18),
        droop: 0.15,
      );
      daisy(
        w2 * 0.25,
        (y0 + y1) / 2 + 0.01,
        math.min((y1 - y0) * 0.34, 0.14),
        droop: 0.1,
      );
    }
  }

  // ---- Colour grid ------------------------------------------------------

  /// Blocks of white and three plain colours in a grid of black bars,
  /// no two cars' columns alike.
  void _grid(Easel e) {
    final bar = math.max(0.03, e.fine * 1.6);
    final cells = <(double, double, double, double)>[];
    void cut(double a0, double b0, double a1, double b1, int seed, int deep) {
      final wide = a1 - a0, tall = b1 - b0;
      final r = hash01(seed, deep, 5);
      final long = wide > tall;
      final side = long ? wide : tall;
      if (side < 0.42 || (side < 0.72 && r < 0.4 && deep > 2)) {
        cells.add((a0, b0, a1, b1));
        return;
      }
      final t = 0.3 + 0.4 * hash01(seed, deep, 6);
      if (long) {
        final c = a0 + wide * t;
        cut(a0, b0, c, b1, seed * 2, deep + 1);
        cut(c, b0, a1, b1, seed * 2 + 1, deep + 1);
      } else {
        final c = b0 + tall * t;
        cut(a0, b0, a1, c, seed * 2, deep + 1);
        cut(a0, c, a1, b1, seed * 2 + 1, deep + 1);
      }
    }

    cut(e.p0, e.q0, e.p1, e.q1, 3 + e.face.index, 0);
    // (Dealt round, so each colour gets its share and its own place.)
    const deal = [0, 1, 0, 2, 3, 0, 2, 1, 0, 3, 1, 2];
    for (final (n, (a0, b0, a1, b1)) in cells.indexed) {
      final k = deal[(n * 5 + e.face.index * 3) % deal.length];
      final d = k == 0 ? _whiteOf(1) : _d(k);
      e.box(a0, b0, a1, b1, (p, q, _, _) {
        final edge = math.min(
          math.min(p - a0, a1 - p),
          math.min(q - b0, b1 - q),
        );
        return edge < bar / 2 ? _inkOf(1) : d;
      });
    }
  }

  // ---- Serape -----------------------------------------------------------

  /// A striped blanket's colours run nose to tail over the car and down
  /// its shoulders, ending in a sweep along the sides.
  void _serape(Easel e) {
    // One repeat: each colour's shades up to white and down again, thin
    // black between.
    final weave = <(Dab, double)>[
      (_inkOf(1), 0.02),
      (_d(1, 0.55), 0.03),
      (_d(1), 0.04),
      (_pale(1, 0.4), 0.025),
      (_whiteOf(1), 0.02),
      (_pale(2, 0.4), 0.025),
      (_d(2), 0.05),
      (_d(2, 0.55), 0.03),
      (_inkOf(2), 0.02),
      (_d(3), 0.05),
      (_pale(3, 0.5), 0.02),
      (_d(3, 0.6), 0.03),
      (_between(1, 2, 0.5), 0.04),
      (_whiteOf(2), 0.02),
      (_between(2, 3, 0.5), 0.045),
    ];
    final whole = weave.fold(0.0, (n, w) => n + w.$2);
    Dab stripe(double x) {
      var r = (x % whole + whole) % whole;
      for (final (d, w) in weave) {
        if (r < w) return d;
        r -= w;
      }
      return weave.last.$1;
    }

    // How far down from the shoulder it hangs: deep at the tail.
    double hem(double s) =>
        shoulder -
        (shoulder - sill) *
            (0.2 + 0.5 * math.pow((s / l).clamp(0.0, 1.0), 1.3));
    switch (e.face) {
      case PanelFace.top:
        e.all((_, q, _, _) => stripe(w2 - q.abs()));
      case PanelFace.sideR || PanelFace.sideL:
        e.all((p, q, _, _) {
          final foot = hem(p);
          if (q < foot - 0.045) return null;
          if (q < foot - 0.02) return _d(3);
          if (q < foot) return _inkOf(1);
          return stripe(-(shoulder - q) * 1.0 + whole * 0.62);
        });
      case PanelFace.front:
        // (Down the nose, straight on from the bonnet.)
        e.all((p, q, _, _) => q > crease + 0.01 ? stripe(w2 - p.abs()) : null);
      case PanelFace.back:
        e.all((p, q, _, _) => q > crease + 0.01 ? stripe(w2 - p.abs()) : null);
    }
  }

  // ---- Comic sunset -----------------------------------------------------

  /// The whole car in streaks of two fading colours, its panels outlined
  /// in brushed ink with quick strokes at their corners.
  void _comic(Easel e) {
    final sky = [
      _d(1),
      _between(1, 2, 0.33),
      _between(1, 2, 0.67),
      _d(2),
      _pale(2, 0.3),
    ];
    e.all((p, q, i, j) {
      final (s, h, z) = _place(e, p, q);
      // (Long streaks: clouds drawn out along the car.)
      final n =
          cloud(s * 1.1, h * 5.5, z * 4.5, 21) * 0.7 +
          cloud(s * 2.9, h * 13, z * 10, 22) * 0.3;
      return _step(sky, (n - 0.22) * 1.75, i, j);
    });
    e.all((p, q, _, _) {
      final (s, h, z) = _place(e, p, q);
      return inkOutline(f, e.face, s, h, z) ? _d(3) : null;
    });
    // Quick strokes: a few together, from an edge, each to a point.
    void ticks(
      double p,
      double q,
      double dp,
      double dq,
      double long,
      int seed,
    ) {
      final n = 3 + (hash01(seed, 1, 8) * 2).floor();
      for (var k = 0; k < n; k++) {
        final at = (k - n / 2) * 0.052;
        final len = long * (0.45 + 0.55 * hash01(seed, k, 9));
        e.stroke(
          [
            (p - dq * at, q + dp * at),
            (p - dq * at + dp * len, q + dp * at + dq * len),
          ],
          0.026,
          _d(3),
          to: 0,
        );
      }
    }

    if (_isSide(e)) {
      final doors = f.body.doors;
      var n = 0;
      for (final d in doors) {
        if (d.oneSide != null) continue;
        n += 3;
        ticks(d.toS, shoulder - 0.17, 1, 0, 0.17, n);
        ticks(d.fromS, sill + 0.13, 1, 0, 0.15, n + 1);
        ticks(d.toS - 0.02, sill + 0.17, -1, 0, 0.16, n + 2);
      }
      ticks(fa + 0.02, hub + arch + 0.05, 0.25, 0.97, 0.13, 41);
      ticks(ra + 0.1, hub + arch + 0.05, 0.3, 0.95, 0.15, 42);
      ticks(l - 0.05, shoulder - 0.12, -1, 0, 0.16, 43);
      ticks(0.05, crease + 0.12, 1, 0, 0.12, 44);
    } else if (e.face == PanelFace.top) {
      for (final (n, p) in panels.indexed) {
        for (final k in [1.0, -1.0]) {
          ticks(p.from + 0.02, k * p.half * 0.5, 1, 0, 0.22, n * 4 + 50);
          ticks(p.to - 0.02, k * p.half * 0.7, -1, 0, 0.2, n * 4 + 51);
        }
      }
    } else {
      for (final k in [1.0, -1.0]) {
        ticks(k * (w2 - 0.05), crease + 0.09, -k, 0, 0.13, 60);
        ticks(k * w2 * 0.35, base + 0.05, 0, 1, 0.09, 61);
      }
    }
  }

  // ---- The skeleton at the wheel ----------------------------------------

  /// A skeleton painted on each door as if you saw it through the metal:
  /// sat back in its seat, both hands on the wheel, a foot down.
  void _bones(Easel e) {
    if (!_isSide(e)) return;
    final door = f.body.doors.isEmpty ? null : f.body.doors.first;

    final mid = door == null ? (mid0 + mid1) / 2 : (door.fromS + door.toS) / 2;
    // (Between the sill and the glass, clear of the wheel; where the door
    // is over the wheel, above the arch.)
    final over = (mid - fa).abs() < arch + 0.12;
    final y0 = over ? hub + arch + 0.04 : sill + 0.03;
    final tall = math.min(shoulder - y0 - 0.02, 0.72);
    final s0 = over
        ? math.max(mid - tall * 0.66, 0.1)
        : math.max(mid - tall * 0.66, mid0 - 0.02);
    P at(double x, double y) => (s0 + x * tall, y0 + y * tall);
    final ink = _inkOf(3), bone = _d(1), dim = _d(1, 0.72);
    final k = tall;
    void limb(List<P> pts, double wide) {
      e.stroke(pts, wide * k + 0.028, ink);
      e.stroke(pts, wide * k, bone);
    }

    void knob(double x, double y, double r) {
      final (p, q) = at(x, y);
      e.oval(p, q, r * k, r * k, bone, ink: ink, line: 0.014);
    }

    // The shadow scrubbed in under it.
    for (final (n, y) in [0.0, 0.045, 0.09].indexed) {
      e.stroke(
        [at(-0.02 + n * 0.05, y), at(1.16 - n * 0.08, y + 0.012)],
        0.02,
        _d(3),
        to: 0.008,
      );
    }
    // The seat: a cushion and a leaning back.
    e.fill(
      curve([
        at(0.62, 0.14),
        at(0.6, 0.27),
        at(0.72, 0.31),
        at(1.12, 0.27),
        at(1.12, 0.12),
      ], closed: true),
      _d(2),
      ink: ink,
      line: 0.018,
    );
    e.fill(
      curve([
        at(1.02, 0.18),
        at(1.1, 0.6),
        at(1.18, 0.78),
        at(1.3, 0.76),
        at(1.26, 0.45),
        at(1.18, 0.14),
      ], closed: true),
      _d(2),
      ink: ink,
      line: 0.018,
    );
    e.stroke([at(1.15, 0.24), at(1.22, 0.68)], 0.02, _d(2, 0.7));
    // The column and the wheel.
    e.stroke([at(0.06, 0.1), at(0.42, 0.56)], 0.03, ink);
    e.stroke([at(0.34, 0.68), at(0.52, 0.42)], 0.042, ink);
    e.stroke([at(0.35, 0.665), at(0.51, 0.435)], 0.014, _d(2));
    // Legs: hip to knee to heel.
    limb([at(1.0, 0.33), at(0.6, 0.46)], 0.075);
    limb([at(0.6, 0.46), at(0.24, 0.13)], 0.065);
    e.stroke([at(0.98, 0.29), at(0.6, 0.4)], 0.012, dim);
    limb([at(0.25, 0.12), at(0.12, 0.2)], 0.06);
    knob(0.6, 0.45, 0.055);
    knob(0.24, 0.12, 0.04);
    // The hips, the spine, the ribs.
    e.oval(
      at(1.03, 0.33).$1,
      at(1.03, 0.33).$2,
      0.085 * k,
      0.07 * k,
      bone,
      ink: ink,
      line: 0.014,
    );
    e.stroke([at(1.05, 0.36), at(1.03, 0.7)], 0.05 * k + 0.026, ink);
    e.stroke([at(1.05, 0.36), at(1.03, 0.7)], 0.05 * k, bone);
    e.fill(
      curve([
        at(1.1, 0.68),
        at(0.95, 0.68),
        at(0.86, 0.58),
        at(0.88, 0.46),
        at(1.0, 0.43),
        at(1.1, 0.46),
      ], closed: true),
      ink,
    );
    for (var n = 0; n < 4; n++) {
      final y = 0.655 - n * 0.062;
      e.stroke(
        curve([
          at(1.08, y),
          at(0.97, y + 0.012),
          at(0.875 + (n == 0 ? 0.04 : (n == 3 ? 0.02 : 0)), y - 0.03),
        ]),
        math.max(e.fine, 0.032 * k),
        bone,
      );
    }
    // The arms: over the ribs, to the wheel.
    limb([at(1.02, 0.67), at(0.82, 0.42)], 0.05);
    limb([at(0.82, 0.42), at(0.49, 0.53)], 0.045);
    knob(0.82, 0.42, 0.036);
    limb([at(0.95, 0.68), at(0.7, 0.62)], 0.04);
    limb([at(0.7, 0.62), at(0.41, 0.64)], 0.04);
    knob(0.47, 0.53, 0.045);
    knob(0.4, 0.645, 0.045);
    // The skull: round behind, its jaw forward, a grin.
    final (cp, cq) = at(0.97, 0.87);
    e.stroke([at(1.02, 0.7), at(1.0, 0.78)], 0.05 * k + 0.02, ink);
    e.stroke([at(1.02, 0.7), at(1.0, 0.78)], 0.05 * k, bone);
    e.fill(
      curve([
        at(0.9, 0.85),
        at(0.8, 0.82),
        at(0.8, 0.73),
        at(0.92, 0.71),
        at(1.02, 0.78),
      ], closed: true),
      bone,
      ink: ink,
      line: 0.014,
    );
    e.oval(cp, cq, 0.145 * k, 0.125 * k, bone, ink: ink, line: 0.014);
    e.fill([
      at(0.82, 0.81),
      at(0.96, 0.78),
      at(1.0, 0.86),
      at(0.86, 0.88),
    ], bone);
    e.oval(at(0.89, 0.875).$1, at(0.89, 0.875).$2, 0.042 * k, 0.042 * k, ink);
    e.stroke([at(0.8, 0.8), at(0.82, 0.84)], e.fine, ink);
    e.stroke([at(0.79, 0.765), at(0.94, 0.765)], e.fine, ink);
  }

  // ---- Koi and waves ----------------------------------------------------

  /// A koi, its nose at ([p], [q]), [long] from nose to tail, bent like
  /// a bow; [up]: which way it bends.
  void _fish(
    Easel e,
    double p,
    double q,
    double long,
    double bend, {
    double turn = 0,
  }) {
    final ink = _inkOf(1);
    final c = math.cos(turn), s = math.sin(turn);
    // (Along the fish: 0 its nose, 1 its tail's root; across: right.)
    P mid(double t) {
      final x = t * long * 0.78;
      final y = bend * long * math.sin(t * math.pi * 1.15) * 0.8;
      return (p + x * c - y * s, q + x * s + y * c);
    }

    double thick(double t) =>
        long *
        0.135 *
        math.pow(math.sin(math.pow(t * 0.93 + 0.05, 0.62) * math.pi), 0.75);
    P at(double t, double a) {
      final (x0, y0) = mid(t);
      final (x1, y1) = mid(t + 0.01);
      final n = _far((x0, y0), (x1, y1));
      return (x0 - (y1 - y0) / n * a, y0 + (x1 - x0) / n * a);
    }

    final fin = _pale(1, 0.5);
    void fan(double t, double a, double t2, double a2, double wide) {
      final root = at(t, a), tip = at(t2, a2);
      final dx = tip.$1 - root.$1, dy = tip.$2 - root.$2;
      final pts = curve(
        [
          root,
          (root.$1 + dx * 0.6 - dy * wide, root.$2 + dy * 0.6 + dx * wide),
          (tip.$1 - dy * wide * 0.9, tip.$2 + dx * wide * 0.9),
          (root.$1 + dx * 0.85, root.$2 + dy * 0.85),
          (tip.$1 + dy * wide * 0.9, tip.$2 - dx * wide * 0.9),
          (root.$1 + dx * 0.6 + dy * wide, root.$2 + dy * 0.6 - dx * wide),
        ],
        closed: true,
        steps: 5,
      );
      e.fill(pts, fin, ink: ink, line: 0.014);
      for (final k in [-0.55, 0.0, 0.55]) {
        e.stroke(
          [
            (root.$1 + dx * 0.25, root.$2 + dy * 0.25),
            (
              tip.$1 * 0.9 + root.$1 * 0.1 - dy * wide * k,
              tip.$2 * 0.9 + root.$2 * 0.1 + dx * wide * k,
            ),
          ],
          e.fine,
          _d(1),
        );
      }
    }

    // The tail, the fins behind the body.
    fan(0.95, 0, 1.33, 0, 0.42);
    fan(0.42, thick(0.42) * 0.7, 0.62, long * 0.23, 0.3);
    // The body.
    final body = <P>[
      for (var k = 0; k <= 20; k++) at(k / 20, thick(k / 20)),
      for (var k = 20; k >= 0; k--) at(k / 20, -thick(k / 20)),
    ];
    e.fill(body, _d(1), ink: ink, line: 0.017);
    // Scales: rows of arcs down the back, the belly pale.
    e.shape(body, (x, y, edge, i, j) {
      var t = 0.0, best = double.infinity;
      for (var k = 0; k <= 40; k++) {
        final (a, b) = mid(k / 40);
        final d = (x - a) * (x - a) + (y - b) * (y - b);
        if (d < best) {
          best = d;
          t = k / 40;
        }
      }
      final (a, b) = mid(t);
      final (a2, b2) = mid(t + 0.01);
      final v =
          ((x - a) * -(b2 - b) + (y - b) * (a2 - a)) / _far((a, b), (a2, b2));
      final across = v / math.max(0.01, thick(t));
      if (t < 0.24) {
        // (The head: plain, a gill's line behind it.)
        if (t > 0.2) return _inkOf(1);
        return across < -0.45 ? _pale(1, 0.6) : _d(1, across > 0.35 ? 0.78 : 1);
      }
      if (long < 0.85) {
        // (A small one: no room for scales, patches instead.)
        final patch = math.sin(t * 13 + across * 1.2);
        return patch > -0.1 ? _d(1) : _whiteOf(3);
      }
      if (across < -0.55) return _pale(1, 0.7);
      final pitch = long * 0.062;
      final u = (t * long * 0.78) / pitch, w = v / pitch;
      final row = u.floor();
      final off = row.isOdd ? 0.5 : 0.0;
      final cw = w - off - (w - off).roundToDouble();
      final cu = u - row;
      final r = math.sqrt(cw * cw * 2.6 + (cu - 0.15) * (cu - 0.15));
      if (r > 0.62 && r < 0.95) return _d(1, 0.42);
      return cu > 0.45 ? _d(1) : _pale(1, 0.18);
    });
    // The back's fin, the near fin, the eye, the whiskers.
    e.stroke(
      [for (var t = 0.34; t < 0.72; t += 0.05) at(t, thick(t) + 0.012)],
      0.05,
      ink,
      to: 0.02,
    );
    e.stroke(
      [for (var t = 0.36; t < 0.7; t += 0.05) at(t, thick(t) + 0.014)],
      0.026,
      fin,
      to: 0.01,
    );
    fan(0.3, -thick(0.3) * 0.55, 0.46, -long * 0.26, 0.34);
    final (ex, ey) = at(0.105, thick(0.1) * 0.25);
    e.oval(
      ex,
      ey,
      long * 0.024,
      long * 0.024,
      _whiteOf(3),
      ink: ink,
      line: 0.014,
    );
    e.oval(ex, ey, 0.01, 0.01, ink);
    for (final k in [1.0, -1.0]) {
      e.stroke(
        curve([
          at(0.015, k * thick(0.02) * 0.6),
          at(-0.06, k * long * 0.06),
          at(-0.03, k * long * 0.12),
        ]),
        0.02,
        ink,
        to: 0.008,
      );
    }
  }

  /// Koi leaping through curling, clawed waves that climb to the tail.
  void _koi(Easel e) {
    final deep = _d(2, 0.6), sea = _d(2), lit = _pale(2, 0.4), foam = _d(3);
    // Where the sea stands at [s].
    double sea0(double s) =>
        base + (shoulder - base) * (0.22 + 0.42 * _ease((s - fa) / (l - fa)));
    // The waves' water: a crest every [pitch], leaning forward, foam
    // along it, stripes under it.
    Dab? water(
      double s,
      double q,
      double top,
      double pitch,
      double high,
      int seed,
    ) {
      final x = s + (q - top) * 0.75;
      final u = x / pitch + seed * 0.37;
      final r = u - u.floor();
      // (A slow back, a steep face toward the nose.)
      final crest =
          top +
          high * (r < 0.28 ? _ease(r / 0.28) : 1 - _ease((r - 0.28) / 0.72));
      final d = crest - q;
      if (d < 0) {
        // Drops thrown off the crest.
        final n = hash01((s / 0.05).floor(), (q / 0.05).floor(), seed + 3);
        return d > -0.09 && r > 0.1 && r < 0.5 && n > 0.86 ? foam : null;
      }
      // (The foam's claws: fingers hanging down from the crest.)
      final claw =
          0.035 +
          0.03 * math.sin(s * 48).abs() +
          (r > 0.1 && r < 0.45 ? 0.02 : 0);
      if (d < claw) return foam;
      if (d < claw + 0.022) return _inkOf(2);
      final band = ((d - claw) / 0.045 + r * 1.2);
      return switch (band.floor() % 4) {
        0 => sea,
        1 => lit,
        2 => sea,
        _ => deep,
      };
    }

    switch (e.face) {
      case PanelFace.sideR || PanelFace.sideL:
        e.all(
          (p, q, _, _) => q > f.belt(p) + 0.3
              ? null
              : water(p, q, sea0(p) + 0.05, 0.52, 0.15, 1),
        );
        if (wall case (:final s0, :final s1, :final y0, :final y1)) {
          _fish(e, s0 + 0.04, (y0 + y1) / 2 + 0.03, s1 - s0, 0.12, turn: -0.12);
        }
        final room = shoulder - sill;
        final long = math.min((mid1 - mid0) * 0.92, room * 2.15);
        _fish(e, mid0 + 0.03, sill + room * 0.5, long, 0.13, turn: 0.1);
        // The near sea over the fish's belly.
        e.all(
          (p, q, _, _) => water(p, q, base + 0.1 + 0.07 * p / l, 0.43, 0.12, 2),
        );
        // (A second fish over the rear arch where there is room.)
        final over = hub + arch + 0.05;
        if (shoulder - over > 0.2) {
          _fish(
            e,
            ra - 0.16,
            over + (shoulder - over) * 0.55,
            math.min(0.62, l - ra),
            -0.1,
          );
        }
      case PanelFace.top:
        for (final (n, p) in panels.indexed) {
          final len = p.to - p.from;
          final long = math.min(len * 0.8, p.half * 2.1);
          _fish(
            e,
            p.from + (len - long) / 2,
            p.half * 0.05,
            long,
            n.isEven ? 0.14 : -0.14,
          );
        }
      case PanelFace.front:
        e.all((p, q, _, _) => water(p + 5, q, base + 0.12, 0.43, 0.12, 2));
      case PanelFace.back:
        e.all((p, q, _, _) => water(p + 9, q, sea0(l) + 0.05, 0.52, 0.15, 1));
        e.all((p, q, _, _) => water(p + 5, q, base + 0.17, 0.43, 0.12, 2));
    }
  }

  // ---- Pixels -----------------------------------------------------------

  /// The whole car in squares, drifting from one colour to the next, a
  /// pale or a dark one dropped in here and there.
  void _pixels(Easel e) {
    // (Whole texels to a square, so every edge is crisp.)
    final ni = math.max(3, (0.088 / e.tx).round());
    final nj = math.max(3, (0.088 / e.ty).round());
    e.all((_, _, i, j) {
      final a = i ~/ ni, b = j ~/ nj;
      final (s, h, z) = _place(
        e,
        e.pAt(a * ni + ni ~/ 2),
        e.qAt(b * nj + nj ~/ 2),
      );
      final r = hash01(a, b, e.face.index + 40);
      if (r < 0.07) return _whiteOf(1);
      // (Drifts of colour, and each square a little off its neighbours'.)
      final t =
          (cloud(s * 1.25, h * 1.6, z * 1.4, 33) * 1.7 -
                  0.35 +
                  (hash01(a, b, 41) - 0.5) * 0.3)
              .clamp(0.0, 0.999) *
          3;
      final n = t.floor();
      final (k0, k1) = [(1, 2), (2, 3), (3, 1)][n];
      final v = ((t - n) * 3).floor() / 3;
      final d = _between(k0, k1, v);
      final l = hash01(a, b, 42);
      if (l < 0.2) return (d.$1, shade(d.$2, 0.66));
      if (l > 0.76) return (d.$1, mix(d.$2, _white, 0.38));
      return d;
    });
  }

  // ---- Line scallops ----------------------------------------------------

  /// Bold lines laid inside each panel, a deep U within them and long
  /// thin darts between.
  void _lines(Easel e) {
    final bold = math.max(0.06, e.fine * 2.8);
    void darts(P a, P b, double dp, double dq, double long, int n) {
      for (var k = 0; k < n; k++) {
        final t = (k + 0.5) / n;
        final len = long * (0.55 + 0.45 * math.sin(t * math.pi));
        final p = a.$1 + (b.$1 - a.$1) * t, q = a.$2 + (b.$2 - a.$2) * t;
        e.stroke(
          [(p, q), (p + dp * len, q + dq * len)],
          0.085,
          _d(k.isEven ? 1 : 2),
          to: 0,
        );
      }
    }

    if (e.face == PanelFace.top) {
      for (final (n, p) in panels.indexed) {
        final len = p.to - p.from, out = p.half - 0.02;
        final nose = n == 0 && bonnet;
        final front = nose ? out * 0.6 : out;
        // The border, open at the panel's back, its ends drawn to points.
        e.stroke(
          [
            (p.from + 0.03, 0),
            (p.from + 0.03, front - 0.08),
            (p.from + 0.11, front),
            (p.to - 0.1, out),
          ],
          bold,
          _d(1),
        );
        e.stroke(
          [
            (p.from + 0.03 + bold * 1.7, 0),
            (p.from + 0.03 + bold * 1.7, front - 0.12),
            (p.from + 0.17, front - 0.075),
            (p.to - 0.2, out - 0.075),
          ],
          e.fine,
          _d(2),
          to: 0,
        );
        // The U within it.
        final u = math.min(0.17, out * 0.32);
        e.stroke(
          [
            (p.from + len * 0.42, 0),
            (p.from + len * 0.42, u - 0.03),
            (p.from + len * 0.47, u),
            (p.to - 0.05, u),
          ],
          bold,
          _d(1),
        );
        darts(
          (p.to - 0.04, u + 0.07),
          (p.to - 0.04, out - 0.06),
          -1,
          0,
          len * 0.52,
          3,
        );
        darts(
          (p.from + 0.14, 0.05),
          (p.from + 0.14, front - 0.16),
          1,
          0,
          len * 0.24,
          2,
        );
      }
      e.mirror();
      return;
    }
    if (_isSide(e)) {
      final y1 = shoulder - 0.05;
      // Along the shoulder, down before the rear wheel and back along
      // the sill to a point.
      e.stroke(
        [
          (0.1, math.min(y1, f.belt(0.1) - 0.04)),
          (math.min(0.5, mid0), y1),
          (mid1 - 0.08, y1),
          (mid1, y1 - 0.08),
          (mid1, sill + 0.1),
          (mid1 - 0.08, sill + 0.045),
          (mid0 + 0.05, sill + 0.045),
        ],
        bold,
        _d(1),
        to: e.fine,
      );
      e.stroke(
        [
          (mid0, y1 - bold * 1.6),
          (mid1 - 0.12, y1 - bold * 1.6),
          (mid1 - bold * 1.6, y1 - 0.12),
          (mid1 - bold * 1.6, sill + 0.13),
        ],
        e.fine,
        _d(2),
      );
      darts(
        (mid1 - 0.1, y1 - 0.11),
        (mid1 - 0.1, sill + 0.08),
        -1,
        0,
        (mid1 - mid0) * 0.76,
        3,
      );
      if (wall case (:final s0, :final s1, y0: final b0, y1: final b1)) {
        e.stroke(
          [
            (s0 + 0.1, b1),
            (s1 - 0.1, b1),
            (s1, b1 - 0.1),
            (s1 + 0.08, b0 + 0.12),
            (s1, b0 + 0.02),
            (s0 + 0.1, b0 + 0.02),
          ],
          bold,
          _d(1),
          to: e.fine,
        );
        darts(
          (s1 - 0.09, b1 - 0.1),
          (s1 - 0.03, b0 + 0.1),
          -1,
          0,
          (s1 - s0) * 0.8,
          5,
        );
      }
      // The tail's own: over the arch, darts reaching forward.
      final over = hub + arch + 0.05;
      final high = math.min(f.belt(l - 0.12) - 0.05, shoulder + 0.02);
      e.stroke(
        [
          (mid1 + 0.1, y1),
          (l - 0.14, high),
          (l - 0.08, high - 0.06),
          (l - 0.08, crease + 0.05),
        ],
        bold,
        _d(1),
      );
      if (high - over > 0.1) {
        darts(
          (l - 0.12, high - 0.05),
          (l - 0.12, over + 0.01),
          -1,
          0,
          l - ra + 0.05,
          2,
        );
      }
      return;
    }
    final y1 = e.face == PanelFace.front
        ? lamp.y0 - 0.05
        : f.belt(l - 0.1) - 0.05;
    if (e.face == PanelFace.back) {
      e.stroke(
        [
          (0, crease + 0.05),
          (w2 * 0.52, crease + 0.05),
          (w2 * 0.6, crease + 0.12),
          (w2 * 0.6, y1),
        ],
        bold,
        _d(1),
      );
      darts((0.08, y1), (w2 * 0.5, y1), 0, -1, (y1 - crease) * 0.7, 3);
    } else {
      e.box(0, base + 0.035, w2, base + 0.035 + bold, (_, _, _, _) => _d(1));
    }
    e.mirror();
  }

  // ---- Street shapes ----------------------------------------------------

  /// Clouds, drips, leaning blocks, arrows and a strip of checks crowded
  /// together, all in one thick black line.
  void _street(Easel e) {
    final ink = _inkOf(1);
    const line = 0.03;
    void cloudy(double p, double q, double r, Dab d, {double flat = 1}) {
      final puffs = [
        (0.0, 0.0, 1.0),
        (-0.95, -0.25, 0.72),
        (0.98, -0.2, 0.78),
        (0.45, 0.5, 0.7),
        (-0.5, 0.42, 0.62),
      ];
      for (final grow in [line, 0.0]) {
        for (final (x, y, k) in puffs) {
          final rr = r * k + grow;
          e.oval(
            p + x * r,
            q + y * r * flat,
            rr,
            rr * (0.6 + 0.4 * flat),
            grow > 0 ? ink : d,
          );
        }
      }
    }

    void block(
      double p,
      double q,
      double wide,
      double tall,
      double lean,
      Dab d,
    ) {
      e.fill(
        [
          (p, q),
          (p + lean, q + tall),
          (p + lean + wide, q + tall),
          (p + wide, q),
        ],
        d,
        ink: ink,
        line: line,
      );
    }

    void checks(double p, double q, double wide, double tall, double lean) {
      block(p, q, wide, tall, lean, _whiteOf(1));
      final sq = math.max(0.066, e.fine * 3);
      e.shape(
        [
          (p, q),
          (p + lean, q + tall),
          (p + lean + wide, q + tall),
          (p + wide, q),
        ],
        (x, y, _, _, _) {
          final u = ((x - p - (y - q) * lean / tall) / sq).floor();
          return (u + ((y - q) / sq).floor()).isEven ? ink : null;
        },
      );
    }

    // A fat drip or flame: round at the root, curling to a point.
    void drip(
      double p,
      double q,
      double r,
      double turn,
      Dab d, [
      double k = 1,
    ]) {
      final c = math.cos(turn), s = math.sin(turn);
      P at(double x, double y) =>
          (p + (x * c - y * k * s) * r, q + (x * s + y * k * c) * r);
      e.fill(
        curve([
          at(-0.8, 0),
          at(-0.4, 0.62),
          at(0.4, 0.66),
          at(1.3, 0.35),
          at(2.3, 0.75),
          at(1.7, 0.0),
          at(0.9, -0.35),
          at(0.0, -0.62),
          at(-0.6, -0.45),
        ], closed: true),
        d,
        ink: ink,
        line: line,
      );
      e.stroke(
        curve([at(-0.3, 0.22), at(0.05, 0.3), at(0.4, 0.28)]),
        0.024,
        _whiteOf(d.$1),
      );
    }

    void arrow(double p, double q, double r, double turn, Dab d) {
      final c = math.cos(turn), s = math.sin(turn);
      P at(double x, double y) =>
          (p + (x * c - y * s) * r, q + (x * s + y * c) * r);
      e.fill(
        [
          at(-1.3, -0.3),
          at(-1.3, 0.3),
          at(0.1, 0.3),
          at(0.1, 0.8),
          at(1.3, 0),
          at(0.1, -0.8),
          at(0.1, -0.3),
        ],
        d,
        ink: ink,
        line: line,
      );
    }

    if (_isSide(e)) {
      final y0 = base - 0.05, y1 = shoulder + 0.32, tall = shoulder - y0;
      // From the back of the crowd to its front.
      block(-0.1, y0, fa + 0.25, tall * 1.6, 0.2, _d(1));
      block(fa + 0.15, y0, 0.62, y1 - y0, 0.45, _d(2));
      block(mid1 - 0.62, y0, 0.52, y1 - y0, 0.42, _d(3));
      block(mid1 - 0.05, y0, l - mid1 + 0.4, y1 - y0, 0.4, _whiteOf(2));
      checks(mid1 - 0.26, sill + tall * 0.42, 0.72, tall * 0.26, 0.18);
      drip(0.18, crease + 0.17, 0.15, 0.35, _d(3));
      drip(fa + 0.1, hub + arch + 0.1, 0.13, 0.15, _d(2));
      cloudy(mid0 + 0.17, sill + 0.1, tall * 0.19, _whiteOf(1));
      drip(mid0 + 0.42, sill + tall * 0.45, tall * 0.2, 0.55, _d(1));
      arrow(
        mid0 + 0.62,
        sill + tall * 0.23,
        tall * 0.15,
        math.pi * 0.84,
        _d(3),
      );
      cloudy(
        (mid0 + mid1) / 2 + 0.23,
        sill + tall * 0.12,
        tall * 0.15,
        _whiteOf(3),
      );
      drip(ra + 0.12, hub + arch + 0.16, 0.14, 0.1, _d(1));
      cloudy(l - 0.16, crease + 0.12, 0.13, _d(2));
      return;
    }
    if (e.face == PanelFace.top) {
      e.all((p, q, _, _) => q > -0.1 + 0.12 * math.sin(p * 4) ? _d(1) : _d(3));
      e.stroke(
        [
          for (var s = 0.0; s <= l; s += 0.05)
            (s, -0.1 + 0.12 * math.sin(s * 4)),
        ],
        line * 1.6,
        ink,
      );
      for (final (n, p) in panels.indexed) {
        final len = p.to - p.from, r = p.half * 0.27;
        block(p.from + len * 0.45, -w2, len * 0.22, w2 * 2, -len * 0.3, _d(2));
        cloudy(p.from + len * 0.25, p.half * 0.42, r, _whiteOf(1), flat: 0.9);
        drip(
          p.from + len * 0.62,
          p.half * 0.2,
          r * 1.05,
          n.isEven ? 0.4 : -0.3,
          _d(3),
        );
        drip(p.from + len * 0.3, -p.half * 0.52, r, -0.15, _d(1));
        if (n.isOdd || panels.length == 1) {
          checks(
            p.from + len * 0.62,
            -p.half * 0.85,
            len * 0.3,
            p.half * 0.42,
            0.08,
          );
        } else {
          cloudy(
            p.to - len * 0.12,
            -p.half * 0.5,
            r * 0.8,
            _whiteOf(3),
            flat: 0.9,
          );
        }
      }
      return;
    }
    final front = e.face == PanelFace.front;
    final y1 = front ? e.q1 : f.belt(l - 0.1) + 0.2;
    block(
      -w2 - 0.3,
      base - 0.05,
      w2 + 0.1,
      y1 - base + 0.1,
      0.35,
      _d(front ? 1 : 2),
    );
    block(-0.12, base - 0.05, w2 * 0.8, y1 - base + 0.1, 0.3, _d(3));
    block(w2 * 0.55, base - 0.05, w2, y1 - base + 0.1, 0.2, _d(front ? 2 : 1));
    cloudy(-w2 * 0.5, base + 0.07, 0.1, _whiteOf(1));
    drip(w2 * 0.35, crease + 0.12, 0.12, 0.3, _d(front ? 1 : 2));
    if (!front) checks(-w2 * 0.5, crease + 0.12, 0.4, 0.17, 0.1);
  }

  // ---- Flame licks ------------------------------------------------------

  /// Long licks of flame that curl back from the nose, the wheels and
  /// the screen, lined in the second colour.
  void _licks(Easel e) {
    final line = math.max(0.02, e.fine);
    // A fire rooted at [p], from [q0] to [q1] high, [long] at its longest:
    // S-shaped tongues to sharp tips, round hollows between them.
    void fire(
      double p,
      double q0,
      double q1,
      double long,
      List<double> run, {
      double lift = 0.0,
      double root = 0.16,
    }) {
      final n = run.length, tall = (q1 - q0) / n;
      P at(double x, double y) => (p + x, y);
      final pts = <P>[at(-0.06, q1)];
      for (var k = 0; k < n; k++) {
        final top = q1 - tall * k, mid = top - tall * 0.5;
        final reach = long * run[k];
        final tip = at(reach, mid + tall * 0.42 + lift * reach);
        final dip = k == n - 1
            ? 0.02
            : long * root * (0.75 + 0.5 * hash01(k, n, 6));
        // Out along the tongue's top, back along its underside.
        pts.addAll(
          curve([
            pts.last,
            at(reach * 0.3, mid + tall * 0.24),
            at(reach * 0.62, mid + tall * 0.02 + lift * reach * 0.4),
            at(reach * 0.84, mid + tall * 0.16 + lift * reach * 0.7),
            tip,
          ], steps: 5),
        );
        pts.addAll(
          curve([
            tip,
            at(reach * 0.8, mid - tall * 0.12 + lift * reach * 0.6),
            at(reach * 0.55, mid - tall * 0.3 + lift * reach * 0.3),
            at(dip + reach * 0.16, mid - tall * 0.24),
            at(dip, top - tall * 0.92),
          ], steps: 5),
        );
      }
      pts.add(at(-0.06, q0));
      e.stroke([...pts, pts.first], line * 2, _d(2));
      e.shape(pts, (_, _, _, _, _) => _d(1));
    }

    // A lone lick, blown off.
    void spark(double p, double q, double long, double wide) {
      final pts = curve(
        [
          (p, q),
          (p + long * 0.3, q + wide * 0.75),
          (p + long * 0.6, q + wide * 0.35),
          (p + long, q + wide * 0.95),
          (p + long, q + wide * 0.95),
          (p + long * 0.62, q - wide * 0.3),
          (p + long * 0.25, q - wide * 0.4),
        ],
        closed: true,
        steps: 5,
      );
      e.stroke([...pts, pts.first], line * 2, _d(2));
      e.shape(pts, (_, _, _, _, _) => _d(1));
    }

    if (_isSide(e)) {
      final high = shoulder - 0.035;
      // Off the nose and over the front wheel to the doors; from the
      // wheel across the doors; off the rear wheel to the tail.
      final over = hub + arch + 0.015;
      fire(
        mid0 - 0.06,
        sill + 0.02,
        math.min(high, over + 0.05),
        mid1 - mid0 + 0.02,
        const [0.72, 1.0],
        root: 0.1,
      );
      if (high - over > 0.08) {
        fire(
          0.0,
          over,
          high,
          (mid0 + mid1) / 2 + 0.05,
          high - over > 0.24 ? const [1.0, 0.72] : const [1.0],
          root: 0.3,
        );
        spark(
          ra - arch * 1.1,
          over + (high - over) * 0.42,
          l - ra + 0.24,
          math.min(0.13, (high - over) * 0.5),
        );
      } else {
        fire(0.0, crease - 0.02, high, fa * 0.95, const [1.0], root: 0.3);
      }
      if (wall case (:final s0, :final s1, :final y0, :final y1)) {
        fire(s0, y0 - 0.02, y1 + 0.02, s1 - s0, const [
          0.72,
          1.0,
          0.8,
        ], root: 0.14);
      }
      fire(0.0, base, crease, math.max(0.18, fa - arch), const [0.8, 1.0]);
      return;
    }
    if (e.face == PanelFace.top) {
      for (final (n, p) in panels.indexed) {
        final len = p.to - p.from;
        final nose = n == 0 && bonnet;
        final root = nose ? 0.0 : p.from + 0.02;
        fire(root, -p.half, p.half, len + p.from - root, const [
          0.66,
          0.98,
          0.7,
          1.0,
          0.7,
          0.98,
          0.66,
        ], root: nose ? 0.24 : 0.12);
      }
      e.mirror();
      return;
    }
    if (e.face == PanelFace.front) {
      final top = bonnet ? e.q1 : lamp.y1 + 0.04;
      e.all((_, q, _, _) => q < top ? _d(1) : null);
      if (!bonnet) {
        // (A flat nose: licks up to the windscreen.)
        for (var k = 0; k < 5; k++) {
          final z = w2 * (0.1 + 0.21 * k);
          final pts = curve([
            (z - 0.02, top - 0.04),
            (z + 0.035, top + 0.07),
            (z - 0.01, top + 0.14 + 0.07 * (k % 2)),
          ]);
          e.stroke(pts, 0.1 + line * 2, _d(2), to: line);
          e.stroke(pts, 0.1, _d(1), to: 0);
        }
        e.box(0, top - 0.1, w2, top, (_, _, _, _) => _d(1));
        e.mirror();
      }
    }
  }

  // ---- Colour bands -----------------------------------------------------

  /// Broad bands right round the car from nose to tail, every one its
  /// own colour, dark ones between bright.
  void _bands(Easel e) {
    final deck = <Dab>[
      _pale(3, 0.75),
      _between(1, 3, 0.35),
      _d(3),
      _d(3, 0.6),
      _d(1),
      _between(1, 2, 0.5),
      _d(2, 0.5),
      _pale(2, 0.45),
      _d(2),
      _between(2, 3, 0.5),
      _pale(1, 0.4),
      _d(1, 0.5),
      _whiteOf(1),
      _d(2, 0.7),
      _pale(3, 0.3),
      _inkOf(2),
      _d(1, 0.75),
      _pale(2, 0.7),
      _between(1, 3, 0.65),
    ];
    // (Whole texels to a band; the two ends finish the row.)
    final wide = (l / deck.length / (l / 192)).round();
    Dab band(double s) =>
        deck[((s / (l / 192)).floor() ~/ wide).clamp(0, deck.length - 1)];
    e.all((p, q, i, _) {
      final (s, _, _) = _place(e, p, q);
      final d = band(s);
      // (A hair of shadow at each join.)
      if (e.w == 192 && i % wide == 0) return (d.$1, shade(d.$2, 0.8));
      return d;
    });
  }

  // ---- Neon geometry ----------------------------------------------------

  /// Leaning bars, lines within lines, triangles, dots and checks in
  /// bright colours and white, mirrored about the middle of each panel.
  void _neon(Easel e) {
    final hot = <Dab>[
      _d(1), _d(2), _d(3), _whiteOf(1), _between(1, 2, 0.5),
      _pale(3, 0.45), _between(2, 3, 0.5), _pale(1, 0.4), //
    ];
    // One panel: [u] along from its middle, [v] up from its foot.
    Dab? field(double u0, double v0, double high0) {
      const big = 1.3;
      final u = u0 / big, v = v0 / big, high = high0 / big;
      final a = u.abs();
      // The leaning bars: a pitch each, drawn four ways in turn.
      final x = a - v * 0.85 + 4;
      const pitch = 0.27;
      final n = (x / pitch).floor(), r = x / pitch - n;
      final d = hot[(n * 3 + (u < 0 ? 0 : 1)) % hot.length];
      final d2 = hot[(n * 3 + 4) % hot.length];
      switch (n % 4) {
        case 0:
          // A broad bar, a thin line each side.
          if (r > 0.2 && r < 0.72) return d;
          return r < 0.09 || (r > 0.82 && r < 0.91) ? d2 : null;
        case 1:
          // A bar of dots, or of checks.
          final cu = ((x % 0.135) / 0.135 - 0.5),
              cv = ((v % 0.135) / 0.135 - 0.5);
          if (n % 8 == 1) return cu * cv > 0 ? d : null;
          return cu * cu + cv * cv < 0.09 ? d : null;
        case 2:
          // A frame: a line round a slab.
          final top = v > high * 0.78 || v < high * 0.14;
          if (r < 0.12 || r > 0.88 || (top && r < 0.88)) return d;
          return r > 0.28 && r < 0.72 && v > high * 0.26 && v < high * 0.66
              ? d2
              : null;
        default:
          // Triangles, point up, in rows.
          final row = (v / 0.2).floor(), t = v / 0.2 - row;
          final c = ((a / 0.24 + row * 0.5) % 1 - 0.5).abs() * 2;
          return t < 0.95 - c ? hot[(row + n) % hot.length] : null;
      }
    }

    if (_isSide(e)) {
      final foot = base + 0.02;
      final high = shoulder - foot;
      e.all(
        (p, q, _, _) =>
            q < foot ? null : field(p - (mid0 + mid1) / 2, q - foot, high),
      );
      e.stroke(
        [(0.02, sill + 0.01), (l - 0.02, sill + 0.01)],
        e.fine,
        _whiteOf(2),
      );
    } else if (e.face == PanelFace.top) {
      for (final p in panels) {
        e.box(
          p.from,
          -p.half,
          p.to,
          p.half,
          (s, z, _, _) => field(z * 1.0, s - p.from, p.to - p.from),
        );
      }
    } else {
      final foot = base + 0.02;
      e.all(
        (p, q, _, _) => q < foot ? null : field(p, q - foot, shoulder - foot),
      );
    }
  }

  // ---- Galaxy -----------------------------------------------------------

  /// Drifts of coloured gas and light from end to end, thick with stars,
  /// running on unbroken from panel to panel.
  void _galaxy(Easel e) {
    final gas = [
      _d(1, 0.35), _d(1, 0.7), _d(1), _between(1, 2, 0.5), _d(2),
      _pale(2, 0.35), //
    ];
    final glow = [_d(3, 0.75), _d(3), _pale(3, 0.4), _pale(3, 0.8)];
    e.all((p, q, i, j) {
      final (s, h, z) = _place(e, p, q);
      double at(double k, int seed) => cloud(s * k, h * k, z * k, seed);
      final big = at(1.5, 51) * 0.62 + at(3.7, 52) * 0.26 + at(8.5, 53) * 0.12;
      final arm = at(1.1, 54) * 0.55 + at(2.9, 55) * 0.3 + at(7.5, 56) * 0.15;
      // (A bright arm winds through: where one cloud is at its middle.)
      final lit = 1 - (arm - 0.5).abs() / 0.085;
      if (lit > 0 && dither(i, j, lit * 1.25)) {
        return _step(glow, lit * big * 1.75 - 0.1, i, j);
      }
      return _step(gas, (big - 0.26) * 2.0, i, j);
    });
    // Stars: single texels, brighter where they crowd; a few with rays.
    for (var j = 0; j < e.h; j++) {
      for (var i = 0; i < e.w; i++) {
        final r = hash01(i, j, 60 + e.face.index);
        if (r > 0.022) continue;
        final p = e.pAt(i), q = e.qAt(j);
        e.box(
          p,
          q,
          p,
          q,
          (_, _, _, _) => r < 0.014 ? _whiteOf(3) : _pale(2, 0.6),
        );
        if (r < 0.0016) {
          for (final (a, b) in [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
            e.box(
              p + a * e.tx,
              q + b * e.ty,
              p + a * e.tx,
              q + b * e.ty,
              (_, _, _, _) => _pale(3, 0.6),
            );
          }
        }
      }
    }
  }
}
