// Backpacks, and bags over a shoulder or in a hand: boxes with rounded
// edges, their pockets boxes on them, their straps lying on whatever the
// figure has on.
part of 'ps2_shape.dart';

/// A box on a bag: where its middle is across it and how wide (1: the bag's
/// half width), from where to where down it, and from how far out to how far
/// (1: the bag's own depth).
class LowPocket {
  const LowPocket(this.x, this.half, this.from, this.to, this.deep, this.out);
  final double x, half, from, to, deep, out;
}

/// The size of a bag's body, metres on a 1.7 m figure, and how round its top
/// is (0-1).
class LowBagBody {
  const LowBagBody(
    this.wide,
    this.high,
    this.deep, {
    this.round = 0.5,
    this.pockets = const [],
  });
  final double wide, high, deep, round;

  /// (At most four.)
  final List<LowPocket> pockets;
}

/// A bag on the back, a strap over each shoulder; [drop] metres down from
/// the neck.
class LowBackpackCut extends LowGearCut {
  const LowBackpackCut(this.body, {this.drop = 0.05, this.strap = 0.02});
  final LowBagBody body;
  final double drop, strap;

  @override
  void build(Ps2Model m) => m._backpack(this);
}

/// A bag behind the left hip, its strap over the right shoulder; [fringe]
/// metres of fringe under it.
class LowSlungBagCut extends LowGearCut {
  const LowSlungBagCut(
    this.body, {
    this.drop = 0.035,
    this.strap = 0.014,
    this.fringe = 0,
  });
  final LowBagBody body;
  final double drop, strap, fringe;

  @override
  void build(Ps2Model m) => m._slungBag(this);
}

/// A flat bag held in the left hand, against its palm.
class LowClutchCut extends LowGearCut {
  const LowClutchCut(this.body);
  final LowBagBody body;

  @override
  void build(Ps2Model m) => m._clutch(this);
}

/// Where the pieces of a bag's picture are.
abstract final class BagAtlas {
  static const body = PRect(0, 0, 320, 320);
  static PRect pocket(int i) => PRect(320, 80.0 * i, 192, 80);
  static PRect strap(int i) => PRect(0, 320 + 40.0 * i, 512, 40);
  static const fringe = PRect(0, 400, 512, 112);
}

extension Ps2Bags on Ps2Model {
  // The box of a bag: [at] gives the place across (-1 to 1), down (0-1) and
  // out (0-1).
  void _bagBox(
    String name,
    PRect rect,
    double round,
    int Function(double u, double v, double d) at,
  ) {
    final r = round;
    final rows = [
      (0.0, 1 - 0.5 * r, 0.0), (0.02 + 0.02 * r, 1 - 0.26 * r, 0.6), //
      (0.08 + 0.05 * r, 1 - 0.05 * r, 0.94), (0.34, 1.0, 1.0),
      (0.9, 1.0, 1.0), (0.98, 0.97, 0.75), (1.0, 0.92, 0.0),
    ];
    const cols = [
      (-1.0, 0.0), (-0.96, 0.8), (-0.8, 1.0), (0.0, 1.06), //
      (0.8, 1.0), (0.96, 0.8), (1.0, 0.0),
    ];
    _sheet(
      name,
      rect,
      [
        for (final (v, w, d) in rows)
          [for (final (u, e) in cols) at(u * w, v, d * e)],
      ],
      colP: const [-1.3, -1.05, -0.8, 0, 0.8, 1.05, 1.3],
      rowP: [for (final (v, _, _) in rows) v],
      us: const [0, 0.1, 0.2, 0.5, 0.8, 0.9, 1],
      into: gearSheets,
    ).built = true;
  }

  void _bag(LowBagBody bag, int Function(double u, double v, double d) at) {
    _bagBox('pack', BagAtlas.body, bag.round, at);
    for (final (i, k) in bag.pockets.indexed) {
      _bagBox(
        'packPocket$i',
        BagAtlas.pocket(i),
        0.15,
        (u, v, d) => at(
          k.x + u * k.half,
          k.from + v * (k.to - k.from),
          k.deep + d * (k.out - k.deep),
        ),
      );
    }
  }

  void _backpack(LowBackpackCut cut) {
    final s = _size, b = cut.body;
    final top = f.neckY - cut.drop * s,
        high = b.high * s,
        half = b.wide * s / 2;
    // (Flat against what stands out furthest behind there.)
    var back = 0.0;
    for (final v in const [0.05, 0.25, 0.45, 0.65, 0.85, 1.0]) {
      for (final (x, z) in _outline(top - v * high)) {
        if (x.abs() < half * 0.9) back = math.min(back, z);
      }
    }
    V3 at(double u, double v, double d) =>
        (-u * half, top - v * high, back - 0.004 - d * b.deep * s);
    const on = {FJ.chest: 1.0};
    _bag(b, (u, v, d) => _c(at(u, v, d), on));
    // The straps: from its top over the shoulder, down the chest, and back
    // under the arm to its foot.
    final under = _under();
    for (final (i, side) in const [1.0, -1.0].indexed) {
      final x0 = side * math.max(0.082 * s, f.neck.$1 * f.headH + 0.024 * s);
      final tip = _meet(
        under,
        (x0, f.neckY + 0.1, f.neck.$5 * f.headH),
        (0, -1, 0),
      );
      if (tip == null) continue;
      final foot = at(-side * 0.93, 0.84, 0.12);
      final low = math.max(foot.$2 + 0.05 * s, f.chestY - 0.13 * s);
      final hull = _outline(low), zm = _body(low).zm;
      final wide = hull.map((p) => p.$1.abs()).reduce(math.max);
      final line = <(V3, V3, RCorner)>[
        (at(-side * 0.34, 0.035, 0.2), (0, 1, 0), RCorner((0, 0, 0), on)),
        (_add(tip.$1, _mul(tip.$2, 0.005)), tip.$2, tip.$3),
      ];
      const steps = 9;
      for (var j = 1; j <= steps; j++) {
        final t = j / steps;
        final x = _lerp(x0, side * wide * 0.96, math.pow(t, 2.4).toDouble());
        final y = _lerp(tip.$1.$2, low, math.pow(t, 0.9).toDouble());
        final way = _unit((-side * 0.95 * math.pow(t, 2), 0.0, -1.0));
        final hit = _meet(under, _add((x, y, zm), _mul(way, -0.6)), way);
        if (hit == null || _dot(hit.$2, way) > -0.05) continue;
        line.add((_add(hit.$1, _mul(hit.$2, 0.005)), hit.$2, hit.$3));
      }
      for (final deg in const [96.0, 122.0]) {
        final a = side * deg * math.pi / 180,
            r = Ps2Tied._reach(hull, zm, a) + 0.006;
        final p = (math.sin(a) * r, low, zm + math.cos(a) * r);
        line.add((
          p,
          (math.sin(a), 0, math.cos(a)),
          RCorner((0, 0, 0), line.last.$3.weight),
        ));
      }
      line.add((foot, (side, 0, 0), RCorner((0, 0, 0), on)));
      _webbing(line, cut.strap * s, 'packStrap$i', BagAtlas.strap(i));
    }
  }

  void _slungBag(LowSlungBagCut cut) {
    final s = _size, waist = _waistTop, zm = _body(waist).zm, b = cut.body;
    const turn = 142 * math.pi / 180;
    final out = (math.sin(turn), 0.0, math.cos(turn));
    final along = (-math.cos(turn), 0.0, math.sin(turn));
    final top = waist - cut.drop * s, high = b.high * s, half = b.wide * s / 2;
    var back = 0.0;
    for (final v in const [0.0, 0.33, 0.66, 1.0]) {
      final y = top - v * high;
      for (final (x, z) in _outline(y)) {
        final p = (x, 0.0, z - zm);
        if (_dot(p, along).abs() > half) continue;
        back = math.max(back, _dot(p, out) + _skirtOut(waist - y));
      }
    }
    V3 at(double u, double v, double d) => _add((
      0,
      top - v * high,
      zm,
    ), _add(_mul(out, back + 0.003 + d * b.deep * s), _mul(along, -u * half)));
    int c(V3 p) => _c(p, const {FJ.hips: 1});
    _bag(b, (u, v, d) => c(at(u, v, d)));
    if (cut.fringe > 0) {
      final long = cut.fringe / b.high;
      _sheet(
        'packFringe',
        BagAtlas.fringe,
        [
          for (final v in [0.9, 0.9 + long / 2, 0.9 + long])
            [
              for (final (u, d) in const [
                (-1.0, 0.5),
                (-0.8, 1.02),
                (0.0, 1.08),
                (0.8, 1.02),
                (1.0, 0.5),
              ])
                c(at(u, v, d)),
            ],
        ],
        colP: const [-1.15, -0.8, 0, 0.8, 1.15],
        rowP: const [0, 0.5, 1],
        us: const [0, 0.16, 0.5, 0.84, 1],
        into: gearSheets,
      ).built = true;
    }
    _slung(
      [at(0.86, 0.06, 0.5), at(-0.86, 0.06, 0.5)]
        ..sort((a, b) => b.$3.compareTo(a.$3)),
      out,
      cut.strap * s,
      'packStrap0',
      BagAtlas.strap(0),
    );
  }

  void _clutch(LowClutchCut cut) {
    final s = _size, b = cut.body;
    V3 middle(int joint) {
      var sum = (0.0, 0.0, 0.0), n = 0;
      for (final c in corners) {
        if ((c.weight[joint] ?? 0) < 0.9) continue;
        sum = _add(sum, c.at);
        n++;
      }
      return n == 0 ? sum : _mul(sum, 1 / n);
    }

    final hand = middle(FJ.handL), arm = middle(FJ.lowerArmL);
    if (_len(hand) == 0) return;
    // Down the arm, in to the palm, and across.
    final down = _unit(_sub(hand, arm));
    const into = (-1.0, 0.0, 0.0);
    final palm = _unit(_sub(into, _mul(down, _dot(into, down))));
    final along = _cross(down, palm);
    final from = _add(hand, _add(_mul(palm, 0.02 * s), _mul(down, -0.01 * s)));
    _bag(
      b,
      (u, v, d) => _c(
        _add(
          from,
          _add(
            _mul(along, u * b.wide * s / 2),
            _add(_mul(down, v * b.high * s), _mul(palm, d * b.deep * s)),
          ),
        ),
        const {FJ.handL: 1},
      ),
    );
  }
}
