/// Paper things a story hands out (plain items, key items): a letter that
/// has been opened, a parcel tied with string, a wanted notice flat and
/// rolled up (whose face is chosen, and a game can put in its own), a
/// train ticket and a bus ticket. Real sizes; parts stand on each other
/// or a little apart, never into each other (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'geometry.dart';
import 'model.dart';
import 'paint.dart';
import 'plain_build.dart';
import 'plain_shapes.dart';

const _white = 0xFFF4EFE2;

final Map<String, PlainBuilder> paperBuilders = {
  'letterOpen': _letterOpen,
  'parcel': _parcel,
  'wanted': _wanted,
  'wantedRoll': _wantedRoll,
  'trainTicket': _trainTicket,
  'busTicket': _busTicket,
};

/// The faces a wanted notice can show: id, label, what it is.
const wantedPictures = <(String, String, String)>[
  ('bandit', 'Bandit', 'A wide hat, a cloth over the face'),
  ('punk', 'Punk', 'A tall mohawk and dark glasses'),
  ('longHair', 'Long hair', 'Long hair and a raised eyebrow'),
  ('beast', 'Beast', 'Horns, a heavy jaw and fangs'),
  ('robot', 'Robot', 'A square head, a visor, an aerial'),
  ('unknown', 'Nobody knows', 'A dark shape and a question mark'),
];

/// Wanted face [id] at ([u], [v]) (0..1 across and down): 0 paper, 1 a
/// light tone, 2 a dark tone, 3 ink, 4 the notice's second colour.
int wantedFaceAt(String id, double u, double v) {
  final x = u - 0.5, a = x.abs();
  bool oval(double cx, double cy, double rx, double ry) {
    final p = (u - cx) / rx, q = (v - cy) / ry;
    return p * p + q * q < 1;
  }

  // (Two eyes [w] wide at height [y], [d] from the middle.)
  bool eyes(double y, double d, double w, double h) =>
      (a - d).abs() < w && (v - y).abs() < h;
  switch (id) {
    case 'bandit':
      if (v > 0.24 && v < 0.33 && a < 0.44 - (v - 0.24)) return 3;
      if (v > 0.06 && v <= 0.24 && a < 0.2 + (v - 0.06) * 0.25) {
        return v > 0.18 ? 4 : 3;
      }
      if (v >= 0.33 && v < 0.62 && a < 0.21) {
        if (v < 0.37) return 2;
        if (eyes(0.45, 0.09, 0.055, 0.03)) return 3;
        if (v > 0.385 && v < 0.405 && a > 0.03 && a < 0.16) return 3;
        if (v > 0.52) return (u * 24).floor().isEven ? 4 : 3;
        return 1;
      }
      if (v >= 0.62 && v < 0.84 && a < 0.21 - (v - 0.62) * 0.8) {
        return (u * 24).floor().isEven && (v * 24).floor().isEven ? 3 : 4;
      }
      if (v > 0.8 && a < 0.2 + (v - 0.8) * 1.3) return 2;
      return 0;
    case 'punk':
      // (Spikes: taller to the middle.)
      final k = ((x + 0.15) / 0.06).floor();
      if (k >= 0 && k < 5 && v < 0.32) {
        final c = (x + 0.15) / 0.06 - k - 0.5;
        final top = 0.03 + (k - 2).abs() * 0.06;
        if (v > top && c.abs() < 0.15 + (v - top) * 3) return 4;
      }
      if (v > 0.37 && v < 0.5 && a < 0.25) {
        if (eyes(0.435, 0.12, 0.105, 0.05)) {
          return (u + v * 0.6) % 0.22 < 0.03 ? 0 : 3;
        }
        if (v < 0.42) return 3;
      }
      if (oval(0.5, 0.48, 0.225, 0.25)) {
        if (v > 0.6 && v < 0.635 && a < 0.09) return 3;
        return v < 0.33 ? 2 : 1;
      }
      if (oval(0.255, 0.56, 0.03, 0.035)) return 4;
      if (a < 0.09 && v > 0.65 && v < 0.82) return 2;
      if (v > 0.78 && a < 0.16 + (v - 0.78) * 1.6) {
        return a < (v - 0.78) * 0.7 ? 4 : 3;
      }
      return 0;
    case 'longHair':
      final hair =
          oval(0.5, 0.4, 0.31, 0.34) || (v > 0.4 && v < 0.9 && a < 0.31);
      if (oval(0.5, 0.47, 0.19, 0.23) && v > 0.3 + (u - 0.35).abs() * 0.18) {
        if (eyes(0.46, 0.085, 0.05, 0.025)) return 3;
        if (v > 0.385 && v < 0.41 && x < -0.03 && x > -0.15) return 3;
        if (v > 0.355 && v < 0.38 && x > 0.03 && x < 0.15) return 3;
        if (oval(0.5, 0.6, 0.065, 0.026)) return 4;
        return 1;
      }
      if (a < 0.075 && v > 0.6 && v < 0.8) return 1;
      if (v > 0.79 && a < 0.22 + (v - 0.79) * 1.2) return 4;
      if (hair) return (u * 30).floor() % 4 == 0 ? 2 : 3;
      return 0;
    case 'beast':
      // (Horns out and up from a broad skull.)
      final t = (0.36 - v) / 0.32;
      if (t > 0 && t < 1) {
        final c = 0.2 + 0.2 * math.sin(t * 2.2);
        if ((a - c).abs() < 0.075 * (1 - t) + 0.008) return t > 0.7 ? 2 : 4;
      }
      if (v > 0.58 && v < 0.74 && a < 0.27) {
        // (A wide mouth, two fangs up from the jaw.)
        if ((a - 0.15).abs() < 0.035 * (v - 0.56) / 0.12) return 0;
        if (v > 0.63 && v < 0.69 && a < 0.22) return 3;
      }
      if (oval(0.5, 0.45, 0.25, 0.24) || oval(0.5, 0.66, 0.31, 0.17)) {
        if (eyes(0.43, 0.115, 0.06, 0.035)) return 4;
        if (v > 0.35 && v < 0.4 && a > 0.02 && a < 0.2) return 3;
        if (v > 0.51 && v < 0.54 && a > 0.02 && a < 0.06) return 3;
        return 2;
      }
      if (v > 0.78 && a < 0.42) return 3;
      return 0;
    case 'robot':
      if (oval(0.5, 0.07, 0.05, 0.05)) return 4;
      if (a < 0.015 && v < 0.2) return 3;
      if (v > 0.2 && v < 0.68 && a < 0.26) {
        if (v < 0.225 || v > 0.655 || a > 0.235) return 3;
        if (v > 0.33 && v < 0.46 && a < 0.19) {
          return v > 0.36 && v < 0.43 && a < 0.16 ? 4 : 3;
        }
        if (v > 0.54 && v < 0.61 && a < 0.13) {
          return (u * 26).floor().isEven ? 3 : 0;
        }
        return 1;
      }
      if (v > 0.36 && v < 0.52 && a < 0.32) return 2;
      if (a < 0.08 && v >= 0.68 && v < 0.78) {
        return (v * 40).floor().isEven ? 3 : 2;
      }
      if (v > 0.78 && a < 0.36) return a > 0.2 && a < 0.27 ? 3 : 2;
      return 0;
    default:
      // (A question mark on a dark shape.)
      const mark = [
        '01110',
        '10001',
        '00001',
        '00110',
        '00100',
        '00000',
        '00100',
      ];
      final gx = ((u - 0.37) / 0.052).floor(), gy = ((v - 0.27) / 0.06).floor();
      if (gx >= 0 && gx < 5 && gy >= 0 && gy < 7) {
        if (mark[gy][gx] == '1') return 4;
      }
      if (oval(0.5, 0.42, 0.25, 0.32)) return 3;
      if (v > 0.68 && a < 0.2 + (v - 0.68) * 0.9) return 3;
      return 0;
  }
}

/// A thin sheet bending along Z: [prof] its underside (z from the far
/// edge to the near one, height), [half] its half width there. [top] and
/// [under] lie over the whole of it; the top of step [open] is left out.
void bentSheet(
  Facets f,
  List<(double, double)> prof,
  double half,
  double th, {
  required Tex top,
  required Tex under,
  required Tex edge,
  int? open,
}) {
  final len = <double>[0];
  for (var i = 0; i + 1 < prof.length; i++) {
    final dz = prof[i + 1].$1 - prof[i].$1, dy = prof[i + 1].$2 - prof[i].$2;
    len.add(len.last + math.sqrt(dz * dz + dy * dy));
  }
  Vector3 at(double x, int i, bool up) =>
      v3(x, prof[i].$2 + (up ? th : 0), prof[i].$1);
  for (var i = 0; i + 1 < prof.length; i++) {
    final v0 = len[i] / len.last, v1 = len[i + 1] / len.last;
    final mid = v3(
      0,
      (prof[i].$2 + prof[i + 1].$2 + th) / 2,
      (prof[i].$1 + prof[i + 1].$1) / 2,
    );
    double v(Vector3 p) =>
        v0 + (v1 - v0) * (p.z - prof[i].$1) / (prof[i + 1].$1 - prof[i].$1);
    for (final up in [true, false]) {
      if (up && i == open) continue;
      f.face(
        [
          at(-half, i, up),
          at(half, i, up),
          at(half, i + 1, up),
          at(-half, i + 1, up),
        ],
        (p) {
          final u = (p.x + half) / (2 * half);
          return up ? top.at(u, v(p)) : under.at(1 - u, v(p));
        },
        inside: mid,
      );
    }
    for (final s in [-half, half]) {
      f.face(
        [
          at(s, i, true),
          at(s, i + 1, true),
          at(s, i + 1, false),
          at(s, i, false),
        ],
        (_) => edge.mid,
        inside: mid,
      );
    }
  }
  for (final (i, j) in [(0, 1), (prof.length - 1, prof.length - 2)]) {
    f.face(
      [
        at(-half, i, true),
        at(half, i, true),
        at(half, i, false),
        at(-half, i, false),
      ],
      (_) => edge.mid,
      inside: v3(0, prof[i].$2 + th / 2, prof[j].$1),
    );
  }
}

/// Where [t] is on the texture, 0..1: left, top, right, bottom.
List<double> _rectOf(Tex t) {
  final (u0, v0) = t.at(0, 0);
  final (u1, v1) = t.at(1, 1);
  return [
    for (final x in [u0, v0, u1, v1]) (x / pageTexels * 1e4).round() / 1e4,
  ];
}

// c: paper, wax, ink, stripe.
void _letterOpen(PlainBuild b) {
  const hx = 0.08, hz = 0.055, th = 0.004;
  final c = b.c;
  final dark = (c[0] >> 16 & 0xFF) < 0x60;
  final fold = dark ? mix(c[0], 0xFFFFFFFF, 0.2) : shade(c[0], 0.78);
  final inner = dark ? mix(c[0], c[1], 0.45) : mix(c[0], c[1], 0.3);
  final air = b.way.id == 'airmail';
  void border(PlainArt a) {
    if (!air) return;
    for (var i = 0; i < a.w; i += 4) {
      a.rect(i, a.h - 2, 3, 2, (i ~/ 4).isEven ? c[1] : c[3]);
    }
    for (var j = 0; j < a.h; j += 4) {
      final col = (j ~/ 4).isEven ? c[3] : c[1];
      a.rect(0, j, 2, 3, col);
      a.rect(a.w - 2, j, 2, 3, col);
    }
  }

  // The envelope, back up: the pocket dips in a V where its lining shows,
  // the letter's foot in it.
  final back = b.art('paper', c[0], 80, 56, (a) {
    for (var x = 0; x < 80; x++) {
      final dip = (19 * (1 - (x - 40).abs() / 40)).round();
      a.rect(x, 0, 1, dip, x > 7 && x < 73 ? _white : inner);
      a.rect(x, dip, 1, 1, shade(fold, 0.8));
    }
    border(a);
    a.line(1, 55, 34, 22, fold, a: 0.7);
    a.line(79, 55, 46, 22, fold, a: 0.7);
  });
  pbox(
    b.s,
    v3(-hx, 0, -hz),
    v3(hx, th, hz),
    b.mat('paper', shade(c[0], 0.82), w: 16, h: 8, edge: 'none'),
    top: back,
    bottom: b.art('paper', c[0], 80, 56, (a) {
      a.print(22, 24, 34, 3, c[2], gap: 5);
      a.rect(60, 6, 13, 15, _white);
      a.rect(61, 7, 11, 13, c[3]);
      a.ring(55, 15, 7, 1, c[2], a: 0.7);
    }),
  );
  // Its flap, folded open behind it, half the broken seal still on it.
  const tip = -hz - 0.066;
  extrude(
    b.s,
    const [
      (-hx, hz + 0.0002),
      (hx, hz + 0.0002),
      (0.012, -tip - 0.003),
      (0, -tip),
      (-0.012, -tip - 0.003),
    ],
    const [(0, 1), (0.001, 1)],
    frameUp(),
    side: b.mat('paper', fold, w: 8, h: 8, edge: 'none'),
    cap0: b.mat('paper', c[0], w: 32, h: 32, edge: 'none'),
    cap1: b.mat('paper', inner, w: 32, h: 32, edge: 'none'),
  );
  turned(
    b.s,
    v3(0, 0.0012, tip + 0.0095),
    const [(0.0085, 0), (0.0092, 0.0012), (0.0068, 0.0026)],
    b.mat('rubber', shade(c[1], 0.8), w: 16, h: 8, edge: 'none'),
    sides: 7,
    sz: 0.8,
    phase: 0.4,
    cap1: b.art('rubber', c[1], 16, 16, (a) {
      a.ring(8, 8, 5, 1, shade(c[1], 0.6));
      a.line(2, 12, 14, 5, shade(c[1], 0.5));
    }, edge: 'none'),
  );
  // The letter, drawn half out, sprung up along its fold.
  final page = b.art('paper', _white, 72, 44, (a) {
    final ink = dark ? 0xFF2E3448 : c[2];
    a.print(6, 5, 24, 1, ink);
    a.print(6, 11, 60, 6, ink, gap: 5);
    a.rect(0, 22, 72, 1, shade(_white, 0.72));
  });
  bentSheet(
    b.s,
    const [(-hz - 0.05, 0.0024), (-hz - 0.026, 0.009), (-hz - 0.0003, 0.0022)],
    0.0665,
    0.0009,
    top: page,
    under: b.mat('paper', shade(_white, 0.85), w: 16, h: 16, edge: 'none'),
    edge: b.mat('paper', shade(_white, 0.75), w: 8, h: 8, edge: 'none'),
  );
  b.hold = v3(0, th / 2, 0.01);
  b.holdRadius = hz * 0.8;
  b.points['page'] = v3(0, 0.0095, -hz - 0.026);
  b.game['sealed'] = false;
}

// c: paper, string, label, pattern.
void _parcel(PlainBuild b) {
  const hx = 0.08, hz = 0.058, h = 0.075, q = 0.0021;
  final c = b.c;
  final id = b.way.id;
  void wrap(PlainArt a) {
    if (id == 'gift') {
      a.stripes(0, 0, a.w, a.h, c[3], period: 10, on: 4);
    } else if (id == 'dots') {
      for (var y = 4; y < a.h; y += 9) {
        for (var x = (y ~/ 9).isOdd ? 8 : 4; x < a.w; x += 9) {
          a.disc(x, y, 1.7, c[3]);
        }
      }
    } else {
      // (Creases, as brown paper takes them.)
      for (var i = 0; i < 6; i++) {
        final x = (i * 17 + 5) % a.w, y = (i * 11 + 3) % a.h;
        a.line(x, y, x + 9, y + (i.isEven ? 5 : -4), shade(c[0], 0.8), a: 0.8);
      }
    }
  }

  final side = b.art('paper', c[0], 72, 34, wrap);
  // (The ends: the paper folded in to a point.)
  final end = b.art('paper', c[0], 52, 34, (a) {
    wrap(a);
    final f = shade(c[0], 0.62);
    a.line(0, 0, 26, 19, f);
    a.line(51, 0, 26, 19, f);
    a.line(0, 33, 20, 17, f);
    a.line(51, 33, 32, 17, f);
    a.rect(22, 14, 8, 9, mix(_white, c[0], 0.35));
  });
  extrude(
    b.s,
    roundRect(2 * hx, 2 * hz, 0.003, n: 1),
    const [(0, 0.985), (0.0025, 1), (h - 0.0025, 1), (h, 0.985)],
    frameUp(),
    side: b.mat('paper', shade(c[0], 0.85), w: 8, h: 8, edge: 'none'),
    // (From the middle of the front: front, corner, right, corner, back,
    // corner, left, corner, front.)
    sides: () {
      Tex part(Tex t, double u0, double u1) =>
          Tex(t.x + t.w * u0, t.y, t.w * (u1 - u0), t.h);
      final edge = b.mat('paper', shade(c[0], 0.8), w: 8, h: 34, edge: 'none');
      return [
        part(side, 0.5, 1),
        edge,
        end,
        edge,
        side,
        edge,
        end,
        edge,
        part(side, 0, 0.5),
      ];
    }(),
    cap0: b.mat('paper', shade(c[0], 0.85), w: 32, h: 24),
    cap1: b.art('paper', c[0], 80, 58, wrap),
  );
  // String both ways round it, knotted in a bow where it crosses.
  final cord = b.art('canvas', c[1], 8, 32, (a) {
    a.stripes(0, 0, 8, 32, shade(c[1], 0.62), period: 3, on: 1);
  }, edge: 'none');
  const x1 = hx + q, z1 = hz + q, y1 = h + q;
  const kx = -0.022;
  pipe(
    b.s,
    [v3(-x1, 0.001, 0), v3(-x1, y1, 0), v3(x1, y1, 0), v3(x1, 0.001, 0)],
    q,
    cord,
    sides: 4,
  );
  for (final s in [-1.0, 1.0]) {
    pipe(
      b.s,
      [v3(kx, 0.001, s * z1), v3(kx, y1, s * z1), v3(kx, y1, s * (q * 2.2))],
      q,
      cord,
      sides: 4,
    );
  }
  final ky = y1 + q + 0.004;
  orb(b.s, v3(kx, ky, 0), 0.0045, cord, sides: 6, bands: 4, sy: 0.8);
  for (final s in [-1.0, 1.0]) {
    // (A loop out to the side, standing up a little; an end hanging.)
    pipe(
      b.s,
      [
        v3(kx + s * 0.005, ky + 0.001, 0.001),
        v3(kx + s * 0.017, ky + 0.012, 0.009),
        v3(kx + s * 0.029, ky + 0.01, 0.004),
        v3(kx + s * 0.028, ky + 0.007, -0.005),
        v3(kx + s * 0.016, ky + 0.008, -0.007),
        v3(kx + s * 0.005, ky + 0.002, -0.002),
      ],
      q * 0.95,
      cord,
      sides: 4,
    );
    pipe(
      b.s,
      [
        v3(kx + s * 0.003, ky - 0.001, 0.0045),
        v3(kx + s * 0.012, y1 + 0.004, 0.016),
        v3(kx + s * 0.017, h + q + 0.0004, 0.029),
      ],
      q * 0.95,
      cord,
      sides: 4,
    );
  }
  // The label: lines to write on, and a stamp.
  const ly = h + 0.0004;
  pbox(
    b.s,
    v3(0.012, ly, 0.012),
    v3(0.069, ly + 0.0008, 0.048),
    b.mat('paper', shade(c[2], 0.8), w: 8, h: 8, edge: 'none'),
    top: b.art('paper', c[2], 48, 30, (a) {
      a.frame(0, 0, 48, 30, c[1]);
      a.rect(35, 3, 10, 11, c[3]);
      a.disc(40, 8.5, 3, mix(c[3], 0xFFFFFFFF, 0.6));
      a.ring(32, 10, 5, 1, shade(c[2], 0.45), a: 0.7);
      a.print(5, 7, 20, 1, shade(c[2], 0.35));
      a.print(5, 17, 38, 3, shade(c[2], 0.35), gap: 4);
    }, edge: 'none'),
  );
  b.hold = v3(0, h / 2, 0);
  b.holdRadius = hz;
  b.points['knot'] = v3(kx, ky, 0);
  b.points['label'] = v3(0.04, ly + 0.0008, 0.03);
  b.game['wrapped'] = true;
}

/// The colour of a wanted face's [tone] on [paper].
int? _tone(int tone, int paper, int ink, int second) => switch (tone) {
  1 => mix(paper, ink, 0.14),
  2 => mix(paper, ink, 0.52),
  3 => ink,
  4 => second,
  _ => mix(paper, 0xFFFFFFFF, 0.3),
};

String _faceOf(PlainBuild b) {
  final id = b.design.parts['keyitemPicture'];
  return wantedPictures.any((p) => p.$1 == id) ? id! : wantedPictures.first.$1;
}

/// The heading and foot of a wanted notice [a.w] across: the word from
/// row [y], a frame [size] square for the face from row [fy], the reward
/// under it.
void _notice(PlainArt a, List<int> c, int y, int fy, int size) {
  final w = a.w;
  a.rect(3, y - 3, w - 6, 1, c[1]);
  a.text('WANTED', w / 2, y + 5, c[1], pw: 2, ph: 2);
  a.rect(3, y + 12, w - 6, 1, c[1]);
  a.rect((w - size) ~/ 2 - 2, fy - 2, size + 4, size + 4, c[1]);
}

const _faceTexels = 60;

// c: paper, ink, second colour, pin.
void _wanted(PlainBuild b) {
  const hx = 0.078, z0 = -0.108, z1 = 0.066, th = 0.001;
  const p0 = -0.069, p1 = 0.021, ph = 0.045;
  final c = b.c, id = _faceOf(b);
  const prof = [
    (z0, 0.0),
    (z1, 0.0),
    (0.085, 0.0035),
    (0.098, 0.0105),
    (0.104, 0.016),
  ];
  const w = 104, h = 146;
  // (A texel is 1.5 mm; the sheet is 219 mm long, laid flat.)
  int row(double z) => ((z - z0) / 0.2185 * h).round();
  final face = b.art('paper', c[0], w, h, (a) {
    // (Old paper: darker to the edges, a crease across and one down.)
    for (var i = 0; i < 5; i++) {
      a.frame(i, i, w - 2 * i, h - 2 * i, shade(c[0], 0.6), a: 0.34 - i * 0.06);
    }
    _notice(a, c, 8, row(p0), _faceTexels);
    a.text('REWARD', w / 2, row(p1) + 11, c[2], pw: 3, ph: 3);
    a.print(14, row(p1) + 24, w - 28, 4, c[1], gap: 4);
    a.line(0, h * 0.52, w, h * 0.5, shade(c[0], 0.7), a: 0.7);
    // (Holes where it was pinned up.)
    for (final x in [5, w - 6]) {
      a.disc(x, 4, 1.4, shade(c[0], 0.3));
    }
  });
  final under = b.mat('paper', shade(c[0], 0.86), w: 32, h: 48);
  bentSheet(
    b.s,
    prof,
    hx,
    th,
    top: face,
    under: under,
    edge: b.mat('paper', shade(c[0], 0.7), w: 8, h: 8, edge: 'none'),
    open: 0,
  );
  // (The long flat part, its top in strips round the face: a piece of its
  // own in the same plane, so a game can change it. Cut at its corners,
  // so no strip's corner falls halfway along another's edge.)
  void flat(Facets f, double x0, double za, double x1, double zb, Tex? t) {
    f.face(
      [v3(x0, th, za), v3(x1, th, za), v3(x1, th, zb), v3(x0, th, zb)],
      (p) => t == null
          ? face.at((p.x + hx) / (2 * hx), (p.z - z0) / 0.2185)
          : t.at((p.x - x0) / (x1 - x0), (p.z - za) / (zb - za)),
      inside: v3(0, -1, (za + zb) / 2),
    );
  }

  for (final (x0, x1) in [(-hx, -ph), (-ph, ph), (ph, hx)]) {
    flat(b.s, x0, z0, x1, p0, null);
    flat(b.s, x0, p1, x1, z1, null);
  }
  flat(b.s, -hx, p0, -ph, p1, null);
  flat(b.s, ph, p0, hx, p1, null);
  final pic = b.art(
    'paper',
    c[0],
    _faceTexels,
    _faceTexels,
    (a) => a.picture(
      0,
      0,
      _faceTexels,
      _faceTexels,
      (u, v) => _tone(wantedFaceAt(id, u, v), c[0], c[1], c[2]),
    ),
    edge: 'none',
    wearK: 0.6,
  );
  flat(b.parts.of('picture', Surf.solid), -ph, p0, ph, p1, pic);
  b.hold = v3(0, th / 2, 0.05);
  b.holdRadius = 0.02;
  b.points['pictureCentre'] = v3(0, th, (p0 + p1) / 2);
  b.game['picture'] = id;
  b.game['pictureRect'] = _rectOf(pic);
  b.game['pictureSize'] = [2 * ph, p1 - p0];
}

// c: paper, ink, second colour, ribbon.
void _wantedRoll(PlainBuild b) {
  const hx = 0.078, r = 0.019, y0 = 0.0014;
  final c = b.c, id = _faceOf(b);
  // (Rolled print side out: the heading along the top of the roll, the
  // face going round it.)
  const w = 104, h = 80, size = 28, fy = 51;
  late Tex pic;
  final wrap = b.art('paper', c[0], w, h, (a) {
    _notice(a, c, 34, fy, size);
    a.rect(0, 0, 1, h, shade(c[0], 0.6));
    a.rect(w - 1, 0, 1, h, shade(c[0], 0.6));
    a.picture(
      (w - size) ~/ 2,
      fy,
      size,
      size,
      (u, v) => _tone(wantedFaceAt(id, u, v), c[0], c[1], c[2]),
    );
    pic = Tex(a.t.x + (w - size) / 2, a.t.y + fy, 28, 28);
  }, edge: 'none');
  final end = b.art('paper', shade(c[0], 0.8), 24, 24, (a) {
    // (Its turns, round a dark middle.)
    for (final q in [10.5, 8, 5.5]) {
      a.ring(12, 12, q, 1, shade(c[0], 0.45));
    }
    a.disc(12, 12, 3.4, shade(c[0], 0.25));
  }, edge: 'none');
  turned(
    b.s,
    v3(-hx, r + y0, 0),
    const [(r, 0), (r, 2 * hx)],
    // (Laid from the bottom of the page up, so it reads from the front.)
    Tex(wrap.x, wrap.y + wrap.h - 0.6, wrap.w, 1.2 - wrap.h),
    axis: v3(1, 0, 0),
    sides: 12,
    cap0: end,
    cap1: end,
    along: true,
  );
  // (Its loose edge, let down in front.)
  bentSheet(
    b.s,
    const [(0.004, 0), (0.026, 0), (0.035, 0.004)],
    hx,
    0.001,
    top: b.art('paper', c[0], 64, 12, (a) {
      a.print(6, 3, 52, 2, c[1], gap: 4);
    }, edge: 'none'),
    under: b.mat('paper', shade(c[0], 0.86), w: 16, h: 16, edge: 'none'),
    edge: b.mat('paper', shade(c[0], 0.7), w: 8, h: 8, edge: 'none'),
  );
  // (Tied near each end.)
  for (final x in [-0.066, 0.058]) {
    turned(
      b.s,
      v3(x, r + y0, 0),
      const [(r + 0.0013, 0), (r + 0.0013, 0.008)],
      b.mat('canvas', c[3], w: 24, h: 8, edge: 'none'),
      axis: v3(1, 0, 0),
      sides: 12,
      end0: false,
      end1: false,
    );
  }
  b.hold = v3(0, r + y0, 0);
  b.holdRadius = r;
  b.game['rolled'] = true;
  b.game['picture'] = id;
  b.game['pictureRect'] = _rectOf(pic);
}

/// The front of a train (or, [bus], a bus) in ink [c] on ground [g], in
/// a box [s] square at ([x], [y]).
void _vehicle(PlainArt a, int x, int y, int s, int c, int g, bool bus) {
  double k(double t) => t * s;
  void box(double x0, double y0, double x1, double y1, int col) => a.rect(
    x + k(x0).round(),
    y + k(y0).round(),
    math.max(1, k(x1 - x0).round()),
    math.max(1, k(y1 - y0).round()),
    col,
  );
  if (bus) {
    box(0.1, 0.06, 0.9, 0.86, c);
    box(0.18, 0.12, 0.82, 0.22, g);
    box(0.18, 0.3, 0.82, 0.58, g);
    box(0.18, 0.68, 0.32, 0.78, g);
    box(0.68, 0.68, 0.82, 0.78, g);
    box(0.16, 0.86, 0.32, 1, c);
    box(0.68, 0.86, 0.84, 1, c);
    box(0, 0.3, 0.07, 0.5, c);
    box(0.93, 0.3, 1, 0.5, c);
    return;
  }
  box(0.24, 0, 0.76, 0.1, c);
  box(0.14, 0.08, 0.86, 0.78, c);
  box(0.22, 0.2, 0.46, 0.46, g);
  box(0.54, 0.2, 0.78, 0.46, g);
  box(0.24, 0.58, 0.36, 0.7, g);
  box(0.64, 0.58, 0.76, 0.7, g);
  for (var i = 0; i < 4; i++) {
    // (The rails, running out under it.)
    a.px(x + k(0.24).round() - i, y + k(0.84).round() + i, c);
    a.px(x + k(0.76).round() + i, y + k(0.84).round() + i, c);
  }
  box(0.2, 0.9, 0.8, 0.94, c);
}

// c: card, ink, stripe, stamp.
void _trainTicket(PlainBuild b) {
  const w = 0.085, d = 0.054, th = 0.0016;
  final c = b.c;
  // (A stiff card, a bite clipped out of its far edge by the guard.)
  final shape = <P2>[
    ...roundRect(w, d, 0.004, n: 1).takeWhile((p) => !(p.$2 > d / 2 - 1e-6)),
    (w / 2 - 0.004, d / 2),
    (0.021, d / 2),
    (0.0205, d / 2 - 0.006),
    (0.0165, d / 2 - 0.0095),
    (0.0125, d / 2 - 0.006),
    (0.012, d / 2),
    (-w / 2 + 0.004, d / 2),
    (-w / 2, d / 2 - 0.004),
    (-w / 2, -d / 2 + 0.004),
    (-w / 2 + 0.004, -d / 2),
  ];
  const tw = 86, tz = 54;
  final face = b.art('board', c[0], tw, tz, (a) {
    a.frame(2, 2, tw - 4, tz - 4, c[1]);
    a.rect(0, 33, tw, 9, c[2]);
    a.rect(0, 32, tw, 1, c[1]);
    a.rect(0, 42, tw, 1, c[1]);
    _vehicle(a, 6, 8, 20, c[1], c[0], false);
    a.text('TRAIN', 45, 21, c[1], pw: 2, ph: 2);
    // (An arrow: one way.)
    a.rect(8, 37, 62, 2, c[0]);
    for (var i = 0; i < 4; i++) {
      a.rect(73 - i, 37 - i, 2, 2 + 2 * i, c[0]);
    }
    a.print(7, 46, 40, 1, c[1]);
    // (The date stamp.)
    a.ring(70, 42, 8, 1, c[3], a: 0.85);
    a.rect(61, 41, 19, 2, c[3], a: 0.85);
  });
  extrude(
    b.s,
    shape,
    const [(0, 1), (th, 1)],
    frameUp(),
    side: b.mat('board', shade(c[0], 0.78), w: 16, h: 8, edge: 'none'),
    cap0: b.art('board', shade(c[0], 0.92), 64, 40, (a) {
      a.print(8, 8, 48, 5, c[1], gap: 5);
    }),
    cap1: face,
  );
  b.hold = v3(0, th / 2, 0.012);
  b.holdRadius = 0.018;
  b.game['ride'] = 'train';
  b.game['punched'] = true;
}

// c: paper, ink, stripe, second stripe.
void _busTicket(PlainBuild b) {
  const w = 0.098, d = 0.04, th = 0.0008, n = 8;
  final c = b.c;
  // (Torn off a roll: a row of teeth at each end.)
  final shape = <P2>[
    for (var i = 0; i <= n; i++)
      (w / 2 - (i.isOdd ? 0.0032 : 0), -d / 2 + d * i / n),
    for (var i = 0; i <= n; i++)
      (-w / 2 + (i.isOdd ? 0.0032 : 0), d / 2 - d * i / n),
  ];
  const tw = 98, tz = 40;
  final face = b.art('paper', c[0], tw, tz, (a) {
    a.rect(0, 0, 30, tz, c[2]);
    a.rect(30, 0, 2, tz, c[3]);
    _vehicle(a, 6, 9, 21, c[0], c[2], true);
    a.text('BUS', 52, 13, c[1], pw: 3, ph: 3);
    // (Zones, one of them marked.)
    for (var i = 0; i < 4; i++) {
      a.rect(37 + i * 9, 26, 7, 7, i == 2 ? c[3] : mix(c[0], c[1], 0.2));
      a.text('${i + 1}', 40.5 + i * 9, 29.5, c[1]);
    }
    for (var y = 0; y < tz; y += 3) {
      a.rect(76, y, 1, 2, shade(c[0], 0.55));
    }
    // (The stub's bar code, running up it.)
    for (var y = 5; y < 35; y++) {
      if ((y * y * 7 + y * 3) % 11 > 4) a.rect(80, y, 12, 1, c[1]);
    }
  }, edge: 'none');
  extrude(
    b.s,
    shape,
    const [(0, 1), (th, 1)],
    frameUp(),
    side: b.mat('paper', shade(c[0], 0.75), w: 8, h: 8, edge: 'none'),
    cap0: b.art('paper', shade(c[0], 0.93), 64, 32, (a) {
      a.print(8, 6, 48, 4, c[1], gap: 5);
    }, edge: 'none'),
    cap1: face,
  );
  b.hold = v3(-0.03, th / 2, 0);
  b.holdRadius = 0.015;
  b.game['ride'] = 'bus';
}
