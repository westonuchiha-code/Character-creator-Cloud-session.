// Blood on buildings and pavements: big marks, sized in metres, for the
// side of a building someone was shot beside, a pavement, a kerb, a
// flight of steps, a shop window. (The recipes' helpers are
// spatter_library.dart's.)
part of 'spatter.dart';

Spatter _b(
  String id,
  String label,
  List<String> on,
  double across,
  void Function(_Pad p) paint, {
  int w = 256,
  int h = 256,
  String lay = 'anywhere',
}) => Spatter._(
  'scene_$id',
  SpatterGroup.scene,
  label,
  on,
  paint,
  width: w,
  height: h,
  lay: lay,
  across: across,
);

/// Runs down from (x, y) over [wide], [n] of them.
void _runs(
  _Pad p,
  double x,
  double y,
  double wide,
  int n,
  double l0,
  double l1, {
  double r0 = 0.9,
  double r1 = 2.2,
}) {
  for (var i = 0; i < n; i++) {
    final l = l0 + (l1 - l0) * math.pow(p.rnd(), 1.6);
    p.run(
      x + p.rnd(-0.5, 0.5) * wide,
      y + p.rnd(-6, 6),
      l,
      p.rnd(r0, r1),
      wander: 1.2,
    );
  }
}

/// A creeping line of it through [pts], uneven, a fat end.
void _creep(_Pad p, List<(double, double)> pts, double r0, double r1) {
  final out = <(double, double, double)>[];
  for (var i = 0; i + 1 < pts.length; i++) {
    final (x0, y0) = pts[i];
    final (x1, y1) = pts[i + 1];
    for (var s = 0; s < 8; s++) {
      final f = (i + s / 8) / (pts.length - 1);
      out.add((
        x0 + (x1 - x0) * s / 8 + p.rnd(-0.7, 0.7),
        y0 + (y1 - y0) * s / 8 + p.rnd(-0.7, 0.7),
        (r0 + (r1 - r0) * f) * p.rnd(0.72, 1.3),
      ));
    }
  }
  p.path(out, k: 1.2);
  p.blob(pts.last.$1, pts.last.$2, r1 * 1.7, lump: 0.2, shine: false);
}

/// What came out of someone shot, on what was behind them: a wet middle,
/// streaks and drops out from it, fine ones furthest.
void _exit(_Pad p, double cx, double cy, double r, double reach, {int n = 90}) {
  p.blob(cx, cy, r, k: 1.6, lump: 0.32, lobes: 8, shine: false);
  for (var i = 0; i < 7; i++) {
    final a = p.turn, d = r * p.rnd(0.6, 1.2);
    p.blob(
      cx + math.cos(a) * d,
      cy + math.sin(a) * d,
      r * p.rnd(0.2, 0.45),
      lump: 0.3,
    );
  }
  _radial(p, cx, cy, n ~/ 2, r * 0.9, reach * 0.62, r0: 1.1, r1: 4.2);
  _radial(p, cx, cy, n, r * 1.2, reach, r0: 0.7, r1: 2.2, stretch: 3.4);
  p.scatter(cx, cy, reach, n * 2, r0: 0.5, r1: 1.1, power: 2.2);
}

/// Clears the joints between bricks (or slabs) [bw] x [bh], every other
/// course set over by half ([bond]), but where it lies thick.
void _joints(
  _Pad p,
  double bw,
  double bh, {
  double gap = 1.6,
  bool bond = true,
  double full = 1.7,
}) {
  p.mask((x, y) {
    final row = (y / bh).floor();
    final inX = (x + (bond && row.isOdd ? bw / 2 : 0)) % bw;
    if (y % bh >= gap && inX >= gap) return true;
    return p.t[y * p.w + x] > full && _noise(x / 5, y / 5, p.seed + 13) > 0.4;
  });
}

/// Every one of them, numbered on from the rest.
final List<Spatter> sceneSpatters = [
  _b('wall_shot', 'Shot beside a wall', _wall, 1.8, (p) {
    _exit(p, 128, 92, 30, 112);
    _runs(p, 128, 104, 62, 13, 24, 138);
  }, lay: 'upright'),
  _b('wall_shot_side', 'Shot along a wall: all thrown one way', _wall, 2.2, (
    p,
  ) {
    p.blob(36, 104, 19, k: 1.5, lump: 0.3, sy: 0.8, shine: false);
    p.spray(26, 104, -0.04, 0.95, 226, 130, r0: 0.8, r1: 5, stretch: 4);
    p.spray(26, 104, -0.04, 0.6, 130, 50, r0: 1.6, r1: 6, stretch: 3);
    p.mist(420, (x, y) => (1 - x) * math.exp(-math.pow((y - 0.4) * 4.4, 2)));
    _runs(p, 62, 112, 70, 9, 16, 110);
  }, lay: 'upright'),
  _b('wall_shot_low', 'Shot sitting against a wall', _wall, 1.4, (p) {
    _exit(p, 128, 128, 24, 80, n: 60);
    // (They slid down it: a wide smear to the ground.)
    _bundle(
      p,
      (u, v) => (128 + v * (26 + 14 * u), 128 + u * 126),
      rows: 24,
      r: 2.4,
      steps: 16,
      ragged: 0.02,
      taper: 0.35,
    );
    p.wear(0.33, ang: _pi / 2, long: 34, wide: 2, edge: 0.4);
  }, lay: 'bottom edge'),
  _b(
    'wall_slide',
    'Slid down a wall',
    _wall,
    1.2,
    (p) {
      p.blob(64, 38, 25, k: 1.6, lump: 0.28, lobes: 7, shine: false);
      _radial(p, 64, 38, 34, 22, 58, r1: 3);
      _bundle(
        p,
        (u, v) => (64 + v * (22 + 6 * math.sin(u * 3)), 44 + u * 206),
        rows: 19,
        r: 2.2,
        steps: 20,
        ragged: 0.22,
        taper: 0.5,
      );
      p.wear(0.36, ang: _pi / 2, long: 46, wide: 1.9, edge: 0.4);
      _runs(p, 64, 50, 48, 6, 30, 120);
    },
    w: 128,
    lay: 'upright',
  ),
  _b('wall_shotgun', 'Shotgun beside a wall', _wall, 2, (p) {
    _exit(p, 128, 104, 40, 122, n: 130);
    _runs(p, 128, 120, 84, 15, 20, 116);
    // (Where the shot went into the wall.)
    for (var i = 0; i < 26; i++) {
      final a = p.turn, d = 58 * math.sqrt(p.rnd());
      final x = 128 + math.cos(a) * d, y = 104 + math.sin(a) * d;
      p.cut(x, y, x + 0.6, y, p.rnd(1.2, 2.2));
    }
  }, lay: 'upright'),
  _b(
    'wall_burst',
    'Three shots along a wall',
    _wall,
    3,
    (p) {
      for (final (x, y, r) in [
        (52.0, 46.0, 13.0),
        (124.0, 56.0, 15.0),
        (198.0, 42.0, 12.0),
      ]) {
        _exit(p, x, y, r, 44, n: 34);
        _runs(p, x, y + 6, 24, 4, 14, 62, r1: 1.7);
      }
    },
    h: 128,
    lay: 'upright',
  ),
  _b(
    'wall_spurts',
    'Bled along a wall, in spurts',
    _wall,
    3,
    (p) {
      for (var i = 0; i < 6; i++) {
        final x0 = 8.0 + i * 41 + p.rnd(-7, 7),
            y0 = 32.0 + i * 5 + p.rnd(-7, 7);
        final up = p.rnd(9, 26), on = p.rnd(26, 44);
        for (var s = 0; s < 16; s++) {
          final f = s / 15;
          final x = x0 + f * on, y = y0 - up * math.sin(f * 2.9) + 5 * f;
          p.blob(x, y, p.rnd(1.6, 4.4) * (1 - 0.4 * f), lump: 0.15);
          if (p.rnd() < 0.42)
            p.run(x, y, p.rnd(10, 66 - i * 4), p.rnd(0.8, 1.6));
        }
      }
    },
    h: 128,
    lay: 'upright',
  ),
  _b(
    'wall_swing',
    'Thrown off a swung blade, across a wall',
    _wall,
    3,
    (p) {
      _arc(
        p,
        128,
        300,
        236,
        -2.05,
        -1.05,
        46, //
        r0: 4.4,
        r1: 1.4,
        jitter: 4,
        stretch: 3.4,
      );
      _arc(
        p,
        128,
        300,
        214,
        -1.95,
        -1.2,
        30, //
        r0: 2.6,
        r1: 1,
        jitter: 5,
        stretch: 3,
      );
      _runs(p, 66, 92, 74, 6, 8, 34, r1: 1.5);
    },
    h: 128,
    lay: 'upright',
  ),
  _b('wall_hands', 'Hands dragged down a wall', _wall, 0.9, (p) {
    for (final (x, y, m) in [(80.0, 52.0, true), (172.0, 74.0, false)]) {
      _stamp(p, _hand(p, n: m ? 1 : 5), x, y, scale: 1.15, mirror: m);
      final side = m ? -1 : 1;
      for (var f = 0; f < 5; f++) {
        final fx = x + (f - 2) * 9.4;
        final l = p.rnd(96, 158);
        _bundle(
          p,
          (u, v) => (
            fx + v * 2.8 + side * 9 * u * u,
            y - 14 + (f - 2).abs() * 5 + u * l,
          ),
          rows: 4,
          r: 1.2,
          steps: 12,
          ragged: 0.3,
          taper: 0.5,
        );
      }
    }
    p.wear(0.24, ang: _pi / 2, long: 26, wide: 1.4);
  }, lay: 'upright'),
  _b(
    'wall_lean',
    'Leaned on a wall and walked on',
    _wall,
    2,
    (p) {
      p.blob(34, 56, 20, k: 1.3, lump: 0.26, sy: 1.4, shine: false);
      _bundle(
        p,
        (u, v) => (30 + u * 218, 58 + v * (24 - 9 * u) + 7 * math.sin(u * 5)),
        rows: 17,
        r: 2,
        steps: 22,
        ragged: 0.4,
        taper: 0.6,
      );
      p.wear(0.42, long: 40, wide: 1.8, edge: 0.3);
      _runs(p, 46, 70, 44, 5, 8, 42);
    },
    h: 128,
    lay: 'upright',
  ),
  _b('wall_brick', 'Shot beside bare bricks: the joints dry', _wall, 1.8, (p) {
    _exit(p, 128, 100, 38, 116);
    _runs(p, 128, 112, 72, 11, 20, 118);
    _joints(p, 32, 11);
  }, lay: 'upright'),
  _b('wall_shutter', 'Across a ribbed metal shutter', _wall, 1.8, (p) {
    _exit(p, 128, 104, 38, 116, n: 80);
    // (It catches on the ribs' tops and runs along under them.)
    p.mask((x, y) => y % 14 < 9 || _noise(x / 7, y / 14, p.seed + 3) > 0.74);
    for (var i = 0; i < 15; i++) {
      final y = 14.0 * (4 + i % 9) + 8;
      final x = p.rnd(66, 176);
      p.line(x, y, x + p.rnd(12, 38), y, 1.1, 0.8);
      p.run(x + p.rnd(2, 10), y, p.rnd(6, 13), 1);
    }
  }, lay: 'upright'),
  _b('window', 'On glass: thin, running far', _wall, 1.4, (p) {
    _radial(p, 128, 58, 60, 10, 112, r0: 1, r1: 3.6);
    p.blob(128, 58, 27, k: 0.45, lump: 0.35, lobes: 8, shine: false);
    p.blob(124, 62, 13, k: 1, lump: 0.4, shine: false);
    // (Every drop on glass runs.)
    for (var i = 0; i < 30; i++) {
      final a = p.turn, d = 88 * math.sqrt(p.rnd());
      final x = 128 + math.cos(a) * d, y = 58 + math.sin(a) * d * 0.55;
      p.blob(x, y, p.rnd(1.2, 3.4), lump: 0.2, sy: 1.2, shine: false);
      p.run(x, y, p.rnd(24, 184) * (1 - d / 180), p.rnd(0.7, 1.6), wander: 1.6);
    }
  }, lay: 'upright'),
  _b('wall_corner', 'Round the corner of a building', _wall, 1.6, (p) {
    // (The corner runs down the middle: heavy on one side, only what
    // flew past on the other.)
    _exit(p, 94, 92, 30, 96);
    _runs(p, 92, 106, 56, 9, 30, 130);
    p.mask((x, y) => x < 127 || p.t[y * p.w + x] < 1.2 && x > 134);
    p.spray(126, 88, 0.1, 0.8, 118, 40, r1: 2.6, stretch: 4);
    _runs(p, 127, 96, 3, 3, 60, 146, r0: 1.6);
  }, lay: 'fold down the middle'),
  _b('wall_foot', 'Up a wall and over the pavement', _flat, 2, (p) {
    // (Top half the wall, bottom half the ground.)
    _exit(p, 128, 66, 25, 78, n: 60);
    _runs(p, 128, 76, 58, 12, 30, 52);
    p.mask((x, y) => y < 128);
    for (var i = 0; i < 13; i++) {
      p.blob(
        88 + i * 6.8 + p.rnd(-3, 3),
        132 + p.rnd(-1, 5),
        p.rnd(4, 10),
        lump: 0.3,
        shine: false,
      );
    }
    p.blob(128, 156, 46, k: 1.5, lump: 0.26, lobes: 7, sy: 0.62, shine: false);
    p.blob(180, 178, 15, lump: 0.24, sy: 0.7, shine: false);
    p.scatter(128, 178, 96, 50, r1: 2.6, sy: 0.55);
  }, lay: 'fold at the middle'),
  _b('walk_pool', 'Pool on paving slabs, down in the joints', _floor, 2.4, (p) {
    p.blob(120, 122, 62, k: 1.5, lump: 0.24, lobes: 8, shine: false);
    p.blob(172, 156, 26, k: 1.3, lump: 0.3, shine: false);
    // (It finds the joints between the slabs and runs along them.)
    _creep(p, [(150, 85), (194, 85), (238, 84)], 3.4, 1.6);
    _creep(p, [(64, 85), (42, 86), (18, 85)], 3.2, 1.5);
    _creep(p, [(85, 174), (85, 204), (86, 240)], 3.4, 1.6);
    _creep(p, [(170, 176), (170, 206), (170, 234), (206, 235)], 3.6, 1.6);
    _creep(p, [(170, 98), (170, 64), (169, 30)], 3, 1.4);
    p.scatter(124, 126, 122, 40, r1: 3, hole: 0.55);
  }),
  _b(
    'walk_shot',
    'Shot on the pavement: thrown along it',
    _floor,
    3,
    (p) {
      p.blob(48, 64, 27, k: 1.5, lump: 0.28, lobes: 7, shine: false);
      p.spray(40, 64, 0, 0.72, 206, 130, r0: 0.8, r1: 5, stretch: 4.4);
      p.spray(40, 64, 0, 0.42, 120, 46, r0: 2, r1: 6.5, stretch: 3);
      p.scatter(48, 64, 46, 34, r1: 2.4);
    },
    h: 128,
    lay: 'along x',
  ),
  _b(
    'walk_drag',
    'Dragged off along the ground',
    _floor,
    4,
    (p) {
      p.blob(36, 62, 30, k: 1.6, lump: 0.24, lobes: 7, shine: false);
      _bundle(
        p,
        (u, v) =>
            (44 + u * 206, 62 + v * (17 - 4 * u) + 12 * math.sin(u * 2.6)),
        rows: 18,
        r: 1.9,
        steps: 24,
        ragged: 0.24,
        taper: 0.4,
      );
      p.wear(0.38, long: 44, wide: 1.9, edge: 0.4);
      p.scatter(40, 62, 52, 26, r1: 2.4, hole: 0.5);
    },
    h: 128,
    lay: 'along x',
  ),
  _b(
    'walk_trail',
    'Drips of someone walking wounded',
    _floor,
    4,
    (p) {
      for (var i = 0; i < 24; i++) {
        final x = 6 + i * 10.4 + p.rnd(-3, 3);
        final y = 32 + 7 * math.sin(i * 0.55) + p.rnd(-6, 6);
        _angled(p, x, y, p.rnd(1.2, 3), p.rnd(-0.2, 0.2), p.rnd(1.1, 1.9));
        if (p.rnd() < 0.5) p.scatter(x, y, 7, 3, r1: 1);
        // (Where they stopped to breathe.)
        if (i == 9 || i == 18) {
          p.blob(x, y, 7.5, k: 1.3, lump: 0.28, lobes: 7, shine: false);
          p.scatter(x, y, 15, 12, r1: 1.8);
        }
      }
    },
    h: 64,
    lay: 'along x',
  ),
  _b(
    'walk_crawl',
    'Crawled along the ground, hand over hand',
    _floor,
    3.2,
    (p) {
      _bundle(
        p,
        (u, v) => (2 + u * 214, 66 + v * 17 + 6 * math.sin(u * 7)),
        rows: 18,
        r: 1.9,
        steps: 26,
        ragged: 0.16,
        taper: 0.25,
      );
      p.wear(0.4, long: 32, wide: 2, edge: 0.4);
      for (var i = 0; i < 5; i++) {
        final left = i.isEven;
        _stamp(
          p,
          _hand(p, n: 11 + i),
          38.0 + i * 47,
          left ? 28 : 104,
          rot: _pi / 2 + (left ? 0.2 : -0.2),
          scale: 0.52,
          mirror: left,
        );
      }
    },
    h: 128,
    lay: 'along x',
  ),
  _b('kerb', 'Pool running over a kerb into the road', _floor, 2, (p) {
    // (Top half the pavement, bottom half the road; the kerb's face is
    // the thin band between.)
    p.blob(112, 74, 48, k: 1.5, lump: 0.24, lobes: 7, sy: 0.86, shine: false);
    for (var i = 0; i < 9; i++) {
      final x = 84 + i * 7.6 + p.rnd(-2, 2);
      final l = p.rnd(18, 44);
      p.path([
        (x, 102, p.rnd(4, 7)),
        (x + p.rnd(-1, 1), 112, p.rnd(2, 4.4)),
        (x + p.rnd(-2, 2), 104 + l, p.rnd(1.6, 3.6)),
      ], k: 1.2);
    }
    p.blob(120, 160, 30, k: 1.4, lump: 0.26, sy: 0.5, shine: false);
    // (Then away along the gutter.)
    _creep(p, [(120, 156), (176, 153), (222, 155), (246, 154)], 8, 3);
    p.scatter(112, 80, 96, 36, r1: 2.6, hole: 0.55);
  }, lay: 'fold at the middle'),
  _b(
    'gutter',
    'Running away along a gutter',
    _floor,
    4,
    (p) {
      p.path([
        for (var i = 0; i <= 16; i++)
          (
            i * 16.0,
            32 + 3 * math.sin(i * 1.1),
            math.max(1.6, 10 - i * 0.5 + 2.4 * math.sin(i * 1.9)),
          ),
      ], k: 1.3);
      for (var i = 0; i < 9; i++) {
        p.blob(p.rnd(20, 236), 32 + p.rnd(-9, 9), p.rnd(2, 5), lump: 0.3);
      }
      p.scatter(70, 32, 60, 22, r1: 1.8, sy: 0.4);
    },
    h: 64,
    lay: 'along x',
  ),
  _b('steps', 'Down a flight of steps', _floor, 1.6, (p) {
    // (Eight steps, 32 texels each: it lies on the treads and drips over
    // every edge.)
    var x = 124.0;
    for (var s = 0; s < 8; s++) {
      final y = s * 32.0, r = 34 - s * 3.2;
      p.blob(x, y + 12, r, k: 1.4, lump: 0.28, lobes: 7, sy: 0.3, shine: false);
      p.line(x - r * 0.6, y + 21, x + r * 0.6, y + 21, 2.4, 2);
      _runs(p, x, y + 22, r * 1.1, 6 - s ~/ 2, 5, 11, r1: 1.7);
      p.scatter(x, y + 12, r * 1.5, 8, r1: 2, sy: 0.3);
      x += p.rnd(-9, 11);
    }
  }, lay: 'upright'),
  _b('floor_fight', 'Where a fight ended', _floor, 4, (p) {
    p.blob(152, 142, 38, k: 1.5, lump: 0.26, lobes: 8, shine: false);
    p.blob(76, 92, 17, k: 1.3, lump: 0.3, shine: false);
    p.spray(76, 92, -2.4, 0.8, 92, 40, r1: 3.2);
    _arc(p, 60, 226, 128, -1.5, -0.25, 26, r0: 3.2, r1: 1.2, jitter: 4);
    _bundle(
      p,
      (u, v) => (84 + u * 54, 96 + u * 34 + v * 10),
      rows: 9,
      r: 1.6,
      ragged: 0.2,
    );
    p.wear(0.2, ang: 0.56, long: 24, wide: 1.8, edge: 0.6);
    for (final (x, y, a, m) in [
      (206.0, 96.0, 0.9, false),
      (226.0, 58.0, 0.7, true),
      (212.0, 26.0, 0.5, false),
    ]) {
      _stamp(
        p,
        _shoe(p, n: 6 + x.toInt()),
        x,
        y,
        rot: a,
        scale: 0.4,
        mirror: m,
      );
    }
    p.scatter(130, 128, 120, 90, r1: 2.8);
  }),
  _b('walk_dried', 'Old stain soaked into the pavement', _floor, 2, (p) {
    p.blob(126, 130, 68, k: 1, lump: 0.24, lobes: 9, shine: false);
    // (Faded in the middle, its rim and what was thickest still dark.)
    for (var y = 0; y < p.h; y++) {
      for (var x = 0; x < p.w; x++) {
        final i = y * p.w + x;
        if (p.t[i] <= 0) continue;
        final n =
            0.7 * _noise(x / 17, y / 17, p.seed + 1) +
            0.3 * _noise(x / 6, y / 6, p.seed + 2);
        p.t[i] = p.t[i] < 0.72 || n > 0.6 ? 0.9 : 0.3;
      }
    }
    p.wear(0.24, long: 5, wide: 4);
    p.scatter(128, 128, 118, 46, r1: 2.6, hole: 0.5);
    p.matt();
  }),
];
