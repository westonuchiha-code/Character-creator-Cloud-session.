import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../body.dart';
import '../fit.dart';
import '../mesh.dart';
import '../paint.dart';
import '../painter.dart';
import '../parts.dart';
import '../spec.dart';
import 'bags.dart' show torsoSurface;
import 'underclothes.dart';

const _white = 0xFFFFFFFF, _black = 0xFF101014;

/// Waistcoats: worn over a top (`TopPart.overTop`, picked on the Jacket
/// page; the top's sleeves are the arms, and its collar and chest show in
/// the neckline), or as the top itself (over a plain vest, arms bare).
///
/// Channels: the cloth (top), its pattern and buttons (accent).
enum _Kind { stars, argyle, caped }

/// The armholes' lowest point (see [BodyForm.y]).
const _armhole = 3.3;

TopFit _fit(BodyForm f) {
  final b = f.base, u = f.unit;
  final hip = f.hips, chest = f.outline(f.y(3));
  final sh = f.shoulders;
  TorsoRing at(double y, double ease) =>
      f.ring(y, ease: ease, add: 0.012, square: 0.4);
  final waist = at(f.y(2), 1.12);
  return (
    torso: [
      TorsoRing(
        b.hipsY - 0.03 * u,
        math.max(hip.w * 1.12, chest.w * 0.98),
        hip.front * 1.2 + 0.01 * u,
        hip.back * 1.16 + 0.01 * u,
        square: 0.45,
      ),
      TorsoRing(
        waist.y,
        math.max(waist.w, (hip.w + chest.w) * 0.54),
        math.max(waist.front, chest.front * 1.02),
        math.max(waist.back, chest.back * 1.02),
        square: 0.4,
      ),
      at(f.y(2.6), 1.15),
      at(f.y(3), 1.15),
      at(f.y(_armhole), 1.12),
      TorsoRing(
        b.shoulderY - 0.012 * u,
        sh.w * 1.07,
        sh.front * 1.16,
        sh.back * 1.14,
        square: 0.3,
      ),
      TorsoRing(
        b.neckY + 0.035 * u,
        b.neckR * 1.95,
        b.neckR * 1.9,
        b.neckR * 1.8,
      ),
    ],
    arm: underBareChest.fit!(f).arm,
  );
}

/// The waistcoat's hem: the widest ring with a narrower one just under.
double _hemOf(FacetSpec s) {
  var hemY = s.hipsY;
  for (var i = 1; i < s.torso.length; i++) {
    if ((s.torso[i].y - s.torso[i - 1].y).abs() < 0.012) hemY = s.torso[i].y;
  }
  return hemY;
}

/// Little five-pointed stars, every other row set over by half.
const _starRows = ['..#..', '#####', '.###.', '.#.#.'];

bool _starAt(int x, int y) {
  final r = y ~/ 7;
  final cx = (x + (r.isOdd ? 5 : 0)) % 10, cy = y % 7;
  return cx < 5 && cy < 4 && _starRows[cy][cx] == '#';
}

void _paint(Painter p, FacetSpec s, _Kind kind) {
  final c = s.palette;
  p.region(Tex.torso);
  final w = p.w, h = p.h;
  final top = s.torso.last.y, bottom = s.torso.first.y;
  double row(double y) => (top - y) / (top - bottom) * h;
  final hem = row(_hemOf(s)).roundToDouble();
  final neck = row(s.neckY), chest = row(s.chestY), waist = row(s.spineY);
  final arm = row(s.chestY + (_armhole - 3) * (s.shoulderY - s.chestY));
  final fx = Tex.torsoFront * w, quarter = w / 4;
  // (Worn as the top itself: a plain vest under it, the arms bare.)
  if (s.underTop == null) underVest.paintTorso!(p, s);
  final knit = kind == _Kind.argyle;
  final shade = shadeColor(c.top, 0.72), light = mixColor(c.top, _white, 0.25);
  double fromFront(double x) {
    final d = (x - fx) % w;
    return d > w / 2 ? d - w : d;
  }

  // The V of the neck: down to the breast, to a button.
  final point = chest + (waist - chest) * (knit ? 0.12 : 0.3);
  double vee(double y) =>
      y >= point ? -1 : 5.6 * math.pow(1 - y / point, 0.8).toDouble();
  double hole(double x, double y) {
    final d = fromFront(x).abs() - quarter;
    return math.sqrt(
      math.pow(d / 5.2, 2) + math.pow(y / math.max(arm, 1), 2).toDouble(),
    );
  }

  bool cloth(double x, double y) {
    if (y >= hem || hole(x, y) <= 1) return false;
    final d = fromFront(x).abs();
    // (The nape: cut just clear of the collar under it.)
    if (d > quarter) return y > neck * 0.45;
    return d > vee(y);
  }

  // Its shadow on the shirt, then the cloth.
  p.plotEach(0, 0, w, h, (x, y) {
    if (!cloth(x, y)) return null;
    final tx = x.floor(), ty = y.floor(), d = fromFront(x).abs();
    var col = c.top;
    if (knit) {
      // Diamonds down the front, a fine line crossing them.
      final a = (d % 8 - 4).abs() / 4, e = ((y - point) % 10 - 5).abs() / 5;
      if (a + e < 0.95) col = c.accent;
      if ((tx + ty) % 8 == 0 || (tx - ty) % 8 == 0) {
        col = mixColor(col, _white, 0.35);
      }
      if (ty.isOdd) col = mixColor(col, _black, 0.07);
    } else if (d < quarter + 3) {
      if (_starAt(tx, ty)) col = c.accent;
    } else {
      // (The back: lining cloth, one shade down.)
      col = mixColor(c.top, c.accent, 0.22);
    }
    // The edges: bound (ribbed on the knit) in the second colour.
    final edge =
        (d <= quarter && d - vee(y) < (knit ? 1.9 : 1.1) && y < point + 1) ||
        hole(x, y) < (knit ? 1.32 : 1.18) ||
        y > hem - (knit ? 2.6 : 1);
    if (edge) {
      col = knit && tx.isOdd ? mixColor(c.accent, _black, 0.2) : c.accent;
    }
    return col;
  });
  paintSideShade(p, Tex.torsoFront, arm + 1, hem, shade, max: 0.55);
  if (!knit) {
    paintWrapped(p, (o) {
      // Buttons, the front's edge, two welt pockets.
      final x = o + fx;
      p.rect(x + 1, point, x + 1.6, hem, shade, opacity: 0.7);
      for (var y = point + 1.5; y < hem - 2; y += (hem - point) / 3.4) {
        p.rect(x - 0.9, y, x + 0.9, y + 1.6, mixColor(c.accent, _white, 0.45));
        p.rect(x - 0.9, y + 1.2, x + 0.9, y + 1.6, shade);
      }
      for (final side in [-1.0, 1.0]) {
        final px = x + side * 7;
        final py = waist + (hem - waist) * 0.35;
        p.rect(px - 2.4, py, px + 2.4, py + 1.3, c.accent);
        p.rect(px - 2.4, py + 1.3, px + 2.4, py + 1.9, shade);
      }
      // Behind: a strap and its buckle drawing it in.
      final bx = x + w / 2;
      p.rect(bx - 6, waist - 0.8, bx + 6, waist + 0.9, c.accent);
      p.rect(bx - 1.2, waist - 1.4, bx + 1.2, waist + 1.5, light);
      p.rect(bx - 0.5, waist - 0.5, bx + 0.5, waist + 0.6, shade);
    });
  }
  paintSeatOf(p, s, hem + 1.8);
}

/// Bare arms (worn as the top itself; over a top, the top's own).
void _arm(Painter p, FacetSpec s) => underVest.paintArm!(p, s);

// -------------------------------------------------------------- capelet

/// Rows of [Tex.outer] the capelet's outside takes; its lining is the
/// last rows.
const _capeRows = 34.0;

/// A capelet: a collar and a short cape round the shoulders, over the
/// tops of the arms. What lies over an arm goes with it.
void _capelet(FacetBuilder b, FacetSpec s) {
  final u = s.neckY - s.hipsY;
  // The sleeves' reach over the top half of the arm.
  var ax = 0.0, az = 0.0;
  for (final r in s.arm) {
    if (r.t < 0.05 || r.t > 0.75) continue;
    ax = math.max(ax, r.rx + math.max(0.0, r.x));
    az = math.max(az, r.rz + r.z.abs());
  }
  final sh = s.torso.lastWhere(
    (r) => r.y <= s.shoulderY + 0.01,
    orElse: () => s.torso.last,
  );
  final neck = s.torso.last;
  final low = s.shoulderY - 0.5 * s.upperArm;
  var front = 0.0, back = 0.0;
  for (final r in s.torso) {
    if (r.y < math.min(low, s.chestY) - 0.15 * u || r.y > s.shoulderY) continue;
    front = math.max(front, r.front + r.z);
    back = math.max(back, r.back - r.z);
  }
  final wide = math.max(sh.w, s.shoulderX + ax);
  // (A hood lies out over it behind: close to the back under one.)
  final hooded = s.hoodPart != null;
  // Rings from the collar's edge down: height, half width, front, back.
  final rings = [
    (neck.y + 0.045 * u, neck.w * 1.12, neck.front * 1.14, neck.back * 1.14),
    (
      neck.y - 0.012 * u,
      neck.w * 1.08,
      neck.front * 1.12,
      neck.back * (hooded ? 1.02 : 1.12),
    ),
    (
      s.shoulderY + ax * 0.62 + 0.012 * u,
      wide * 0.82,
      math.max(sh.front * 1.12, az) + 0.015 * u,
      hooded ? sh.back + 0.01 * u : math.max(sh.back * 1.12, az) + 0.015 * u,
    ),
    (
      s.shoulderY - 0.1 * u,
      wide + 0.03 * u,
      math.max(front, az) + 0.03 * u,
      math.max(back, az) + 0.03 * u,
    ),
    (
      low,
      wide + 0.075 * u,
      math.max(front, az) + 0.07 * u,
      math.max(back, az) + 0.075 * u,
    ),
  ];
  const n = 16;
  final out = <List<int>>[], inn = <List<int>>[];
  for (final (j, (y, w, f, bk)) in rings.indexed) {
    final o = <int>[], i = <int>[];
    for (var k = 0; k < n; k++) {
      // (0: the middle of the front; round by the figure's left.)
      final a = 2 * math.pi * k / n;
      final fold = j == rings.length - 1 && k.isOdd ? 0.93 : 1.0;
      final q = Vector3(
        math.sin(a) * w * fold,
        y,
        math.cos(a) * (math.cos(a) > 0 ? f : bk) * fold,
      );
      // (Clear of the body's own corners, squarer than the cape's round.)
      if (j > 2 && q.x.abs() < sh.w && math.cos(a).abs() > 0.2) {
        final ahead = q.z > 0;
        final on = [
          for (final d in [-0.08, 0.0, 0.08])
            torsoSurface(s, q.x, y + d * u, ahead).abs(),
        ].reduce(math.max);
        q.z = (ahead ? 1 : -1) * math.max(q.z.abs(), on + 0.035 * u);
      }
      final share = j < 2
          ? 0.0
          : ((q.x.abs() / s.shoulderX - 0.45) / 0.5).clamp(0.0, 1.0) *
                (j == 2 ? 0.6 : 0.92);
      Wt wt = share <= 0
          ? const Wt(FJ.chest)
          : Wt(FJ.chest, FJ.upperArmL, share);
      if (q.x < 0) wt = wt.mirrored;
      o.add(b.vert(q, wt));
      i.add(b.vert(q - Vector3(q.x, 0, q.z).normalized() * 0.003, wt));
    }
    out.add(o);
    inn.add(i);
  }
  const vs = [0.0, 0.1, 0.42, 0.68, 1.0];
  // How far round each column is, by the cloth's own length there (its
  // pattern is not drawn out where the cape is wide).
  final round = [0.0];
  for (var k = 0; k < n ~/ 2; k++) {
    final d = b.pos(out[3][k + 1]) - b.pos(out[3][k]);
    round.add(round.last + d.length);
  }
  final half = round.last;
  for (var k = 0; k < round.length; k++) {
    round[k] /= half;
  }
  for (var j = 0; j + 1 < rings.length; j++) {
    for (var k = 0; k < n; k++) {
      final m = (k + 1) % n;
      final mid = 2 * math.pi * (k + 0.5) / n;
      final axis = Vector3(0, (rings[j].$1 + rings[j + 1].$1) / 2 - 0.02, 0);
      final way = Vector3(math.sin(mid), 0, math.cos(mid));
      // (Ahead of the waistcoat's own tall panels under it, that reach down
      // a round back lying further out than the cape; but a hood lies
      // out over the cape behind.)
      final hood = hooded && way.z < -0.3 && j < 3;
      b.sortBy =
          way * (hood ? -0.03 : (j < 2 ? 0.02 : (way.z < -0.3 ? 0.13 : 0.06)));
      // (Half round to a picture's width: front at the left, back at the
      // right.)
      double at(int k) => round[k <= n ~/ 2 ? k : n - k];
      final u0 = at(k), u1 = at(k + 1 == n ? 0 : k + 1);
      final v0 = vs[j] * _capeRows / 40, v1 = vs[j + 1] * _capeRows / 40;
      b.polyFacing(
        [out[j][k], out[j][m], out[j + 1][m], out[j + 1][k]],
        [
          Tex.outer.at(u0, v0),
          Tex.outer.at(u1, v0),
          Tex.outer.at(u1, v1),
          Tex.outer.at(u0, v1),
        ],
        axis,
      );
      if (j < 2) continue;
      b.sortBy = way * 0.03;
      const l0 = (_capeRows + 1) / 40;
      b.polyFacing(
        [inn[j][k], inn[j][m], inn[j + 1][m], inn[j + 1][k]],
        [
          Tex.outer.at(u0, l0),
          Tex.outer.at(u1, l0),
          Tex.outer.at(u1, 0.98),
          Tex.outer.at(u0, 0.98),
        ],
        axis + way * (wide * 4),
      );
    }
  }
  b.sortBy = null;
}

void _paintCaped(Painter p, FacetSpec s) {
  _paint(p, s, _Kind.caped);
  final c = s.palette;
  p.region(Tex.outer);
  final w = p.w;
  final a = mixColor(c.top, _black, 0.22), d = c.accent;
  p.plotEach(0, 0, w, _capeRows, (x, y) {
    // The collar, in the second colour; the opening down the front with a
    // clasp; soft folds; a broad hem with stars over it.
    if (y < 3.4) return mixColor(d, _black, y > 2.6 ? 0.4 : 0.06);
    if (x < 0.8) return mixColor(a, _black, 0.45);
    if (x < 3 && y > 5 && y < 8) return mixColor(d, _white, 0.55);
    if (y > _capeRows - 3.2) return mixColor(d, _black, y > 33 ? 0.35 : 0);
    // (One row of stars, clear of the clasp.)
    if (y >= 20 && y < 24 && x > 3) {
      final cx = (x.floor() - 4) % 9;
      if (cx < 5 && _starRows[y.floor() - 20][cx] == '#') return d;
    }
    final fold = math.sin(x / w * math.pi * 8) * (y / _capeRows);
    return fold < 0
        ? mixColor(a, _black, -fold * 0.3)
        : mixColor(a, _white, fold * 0.14);
  });
  p.rect(0, _capeRows, w, p.h, mixColor(d, _black, 0.45));
}

// ---------------------------------------------------------------- parts

const _channels = [ColorChannel.top, ColorChannel.accent];

/// `vest_waistcoat_stars`: a buttoned waistcoat sprinkled with stars.
final vestWaistcoatStars = TopPart(
  id: 'vest_waistcoat_stars',
  label: 'Star waistcoat',
  fit: _fit,
  paintTorso: (p, s) => _paint(p, s, _Kind.stars),
  paintArm: _arm,
  overTop: true,
  ownUnder: true,
  channels: _channels,
  colorways: const [
    Colorway('Plum, lemon stars', {
      ColorChannel.top: 0xFF5E2A86,
      ColorChannel.accent: 0xFFF6DC4A,
    }),
    Colorway('Teal, coral stars', {
      ColorChannel.top: 0xFF14706E,
      ColorChannel.accent: 0xFFFF8068,
    }),
    Colorway('Tangerine, ink stars', {
      ColorChannel.top: 0xFFF07A28,
      ColorChannel.accent: 0xFF26224A,
    }),
    Colorway('Ink, aqua stars', {
      ColorChannel.top: 0xFF262640,
      ColorChannel.accent: 0xFF62E4E6,
    }),
  ],
);

/// `vest_knit_argyle`: a sleeveless jumper in diamonds.
final vestKnitArgyle = TopPart(
  id: 'vest_knit_argyle',
  label: 'Diamond knit vest',
  fit: _fit,
  paintTorso: (p, s) => _paint(p, s, _Kind.argyle),
  paintArm: _arm,
  overTop: true,
  ownUnder: true,
  channels: _channels,
  colorways: const [
    Colorway('Moss and pink', {
      ColorChannel.top: 0xFF5C7A3A,
      ColorChannel.accent: 0xFFFF9AC4,
    }),
    Colorway('Cobalt and lemon', {
      ColorChannel.top: 0xFF2C4AC8,
      ColorChannel.accent: 0xFFF8E060,
    }),
    Colorway('Rust and sky', {
      ColorChannel.top: 0xFFB8502C,
      ColorChannel.accent: 0xFF9AD8F4,
    }),
    Colorway('Lilac and grape', {
      ColorChannel.top: 0xFFBCA0EC,
      ColorChannel.accent: 0xFF4A2478,
    }),
  ],
);

/// `vest_caped`: the waistcoat with a capelet round the shoulders.
final vestCaped = TopPart(
  id: 'vest_caped',
  label: 'Waistcoat with a shoulder cape',
  fit: _fit,
  paintTorso: _paintCaped,
  paintArm: _arm,
  buildExtra: _capelet,
  overTop: true,
  ownUnder: true,
  channels: _channels,
  colorways: const [
    Colorway('Forest and tangerine', {
      ColorChannel.top: 0xFF24704E,
      ColorChannel.accent: 0xFFFF9438,
    }),
    Colorway('Cobalt and peach', {
      ColorChannel.top: 0xFF2C48C4,
      ColorChannel.accent: 0xFFFFBC94,
    }),
    Colorway('Magenta and aqua', {
      ColorChannel.top: 0xFFB82A7E,
      ColorChannel.accent: 0xFF6CE6DE,
    }),
    Colorway('Ink and lime', {
      ColorChannel.top: 0xFF2C2A48,
      ColorChannel.accent: 0xFFB4EC48,
    }),
  ],
);

final List<FacetPart> waistcoatParts = [
  vestWaistcoatStars,
  vestKnitArgyle,
  vestCaped,
];
