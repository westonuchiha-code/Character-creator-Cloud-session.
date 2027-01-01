// Belts, and chains that hang from the hip: jewellery's own way of lying
// on what is worn (`ps2_gear.dart`), round the waist and down the leg.
part of 'ps2_shape.dart';

/// What a belt is: plain leather, woven web, leather with rows of eyelets,
/// studded leather plates on rings, or a chain of ovals.
enum LowBeltKind {
  leather,
  web,
  eyelets,
  conchos,
  ovals,

  /// Rows of pyramids; brass rounds in loops.
  pyramids,
  rounds,
}

enum LowBeltBuckle {
  none,
  square,
  plate,

  /// A big engraved oval; a butterfly.
  western,
  butterfly;

  /// How wide it is (metres), and how high against the belt.
  (double, double) get size => switch (this) {
    western => (0.084, 1.75),
    butterfly => (0.112, 2.1),
    _ => (0.052, 1.22),
  };
}

/// A belt, metres on the figure the clothes were drawn on.
class LowBelt {
  const LowBelt(
    this.kind, {
    this.high = 0.034,
    this.low = 0,
    this.tilt = 0,
    this.buckle = LowBeltBuckle.none,
  });
  final LowBeltKind kind;

  /// How high it is, how far under the trousers' top it lies (less than 0:
  /// on the skin over them), and how much lower on her left than her right.
  final double high, low, tilt;
  final LowBeltBuckle buckle;

  /// Cut out in the picture, not a band.
  bool get open => kind == LowBeltKind.conchos || kind == LowBeltKind.ovals;
}

/// A chain hanging in a curve on the left hip, from [from] degrees round
/// (0 the front, 90 the side) to [to]; its ends [start] and [end] under
/// the trousers' top, its lowest place [sag] under them.
class LowSwag {
  const LowSwag(
    this.links, {
    this.from = 28,
    this.to = 128,
    this.start = 0.03,
    this.end = 0.05,
    this.sag = 0.2,
    this.thick = 0.0042,
  });
  final LowLinks links;
  final double from, to, start, end, sag, thick;
}

class LowWaistCut extends LowGearCut {
  const LowWaistCut({this.belt, this.swags = const [], this.pouches = false});
  final LowBelt? belt;
  final List<LowSwag> swags;

  /// Pouches and a radio on the belt, round behind the hips.
  final bool pouches;

  @override
  void build(Ps2Model m) => m._waistGear(this);
}

extension Ps2Belts on Ps2Model {
  /// Whether a belt of its own is seen on it: none is painted then.
  bool get beltWorn => switch (wear.at(PartSlot.waist)?.cut) {
    final LowWaistCut c => c.belt != null && c.belt!.low >= 0 && !overHips,
    LowTiedCut() || LowBumBagCut() => true,
    _ => false,
  };

  void _waistGear(LowWaistCut cut) {
    final s = _size;
    // (The legs under one are bare: it is a piece of its own.)
    final skirt = switch (wear.skirt?.cut) {
      final LowBottomCut c => c.skirt,
      _ => null,
    };
    final waist =
        f.hipsY - 0.004 + (skirt == null ? bottom.rise : skirt.rise * s);
    if (cut.belt case final b? when !overHips) {
      // (With nothing round the hips there is nothing for a belt to hold.)
      if (skirt != null || !bottom.bare || b.low < 0) {
        _belt(b, waist, skirt);
        if (cut.pouches) _pouches(b, waist);
      }
    }
    // (A skirt swings: chains hang on trousers.)
    if (skirt != null || bottom.bare) return;
    double? hem;
    if (overHips) {
      final trunk = sheets.firstWhere((s) => s.name == 'trunk');
      final row = marks[(top.shape?.tail ?? false) ? 'low' : 'hem']!;
      hem = [
        for (var j = 0; j < trunk.cols; j++) corners[trunk.at(row, j)].at.$2,
      ].reduce(math.min);
    }
    for (final (i, w) in cut.swags.indexed) {
      _swag(w, i, waist, hem);
    }
  }

  // What is carried on a duty belt: its place round (degrees), its width,
  // height and depth (metres), how far over the belt it starts.
  static const _carried = [
    (52.0, 0.052, 0.062, 0.03, 0.004),
    (-52.0, 0.052, 0.062, 0.03, 0.004),
    (128.0, 0.05, 0.105, 0.034, 0.03),
    (-128.0, 0.062, 0.07, 0.034, 0.004),
    (180.0, 0.068, 0.056, 0.03, 0.004),
  ];

  void _pouches(LowBelt b, double waist) {
    final s = _size, y0 = waist - b.low * s;
    for (final (i, (deg, wide, high, deep, up)) in _carried.indexed) {
      final a = deg * math.pi / 180, zm = _body(y0).zm;
      final out = (math.sin(a), 0.0, math.cos(a));
      final along = (-math.cos(a), 0.0, math.sin(a));
      var r = 0.0;
      for (final v in const [0.0, 0.5, 1.0]) {
        final hull = _outline(y0 + (up - v * high) * s);
        for (final k in const [-0.8, 0.0, 0.8]) {
          final q = a + k * wide * s / 2 / 0.15;
          r = math.max(
            r,
            Ps2Tied._reach(hull, zm, q) * math.cos(q - a) +
                _skirtOut(v * high * s),
          );
        }
      }
      // (Under a hand high: a few faces each.)
      const cols = [(-1.0, 0.0), (-0.86, 1.0), (0.86, 1.0), (1.0, 0.0)];
      const rows = [
        (0.0, 0.94, 0.0),
        (0.1, 1.0, 1.0),
        (0.92, 1.0, 1.0),
        (1.0, 0.94, 0.0),
      ];
      _sheet(
        'duty$i',
        PRect(144 + 73.0 * i, 312, 72, 56),
        [
          for (final (v, w, d) in rows)
            [
              for (final (u, e) in cols)
                _c(
                  _add(
                    (0, y0 + (up - v * high) * s, zm),
                    _add(
                      _mul(out, r + 0.004 + d * e * deep * s),
                      _mul(along, -u * w * wide * s / 2),
                    ),
                  ),
                  const {FJ.hips: 1},
                ),
            ],
        ],
        colP: const [-1.25, -0.95, 0.95, 1.25],
        rowP: [for (final (v, _, _) in rows) v],
        us: const [0, 0.14, 0.86, 1],
        into: gearSheets,
      ).built = true;
    }
  }

  void _belt(LowBelt b, double waist, LowSkirt? skirt) {
    final on = _under(), s = _size;
    final off = 0.003 + (skirt == null ? 0 : (skirt.ease + 0.004) * s);
    final high = b.high * s;
    const cols = 40;
    // (What lies out of true round a skirt would swing free of it.)
    final low = skirt == null || b.low < 0 ? b.low * s : 0.0;
    final tilt = skirt == null ? b.tilt * s : 0.0;
    double topAt(double a) => waist - 0.001 - low - tilt * math.sin(a);

    final rows = b.open
        ? const [(0.0, 1.0), (1.0, 1.0)]
        : const [(0.0, -0.5), (0.04, 1.0), (0.96, 1.0), (1.0, -0.5)];
    final grid = [for (final _ in rows) <int>[]];
    final along = <double>[0];
    V3? last, first;
    for (var j = 0; j < cols; j++) {
      final a = (180 - 360 * j / cols) * math.pi / 180;
      final way = (-math.sin(a), 0.0, -math.cos(a));
      // (Straight up and down, as leather is: out as far as the roundest
      // of what it lies on.)
      final y0 = topAt(a), zm = _body(y0).zm;
      final hits = [
        for (final v in const [0.02, 0.5, 0.98])
          _meet(on, (-way.$1 * 0.6, y0 - v * high, zm - way.$3 * 0.6), way),
      ];
      final all = [for (final h in hits) ?h];
      if (all.isEmpty) return;
      double out(V3 p) => -way.$1 * p.$1 - way.$3 * (p.$3 - zm);
      final r0 = out((hits.first ?? all.first).$1);
      final r1 = out((hits.last ?? all.last).$1);
      final rm = out((hits[1] ?? all.first).$1);
      final more = math.max(0.0, rm - (r0 + r1) / 2);
      for (final (i, (v, o)) in rows.indexed) {
        final r = _lerp(r0, r1, v) + more + off * o;
        final p = (-way.$1 * r, y0 - v * high, zm - way.$3 * r);
        grid[i].add(_like((hits[1] ?? all.first).$3, p));
        if (i == 0) {
          first ??= p;
          if (last != null) along.add(along.last + _len(_sub(p, last)));
          last = p;
        }
      }
    }
    along.add(along.last + _len(_sub(first!, last!)));
    _sheet(
      'belt',
      WAtlas.belt,
      [
        for (final r in grid) [...r, r.first],
      ],
      colP: along,
      rowP: [for (final (v, _) in rows) v],
      us: [for (final a in along) a / along.last],
      into: gearSheets,
    ).built = true;
    if (b.buckle == LowBeltBuckle.none) return;
    final (wide, tall) = b.buckle.size;
    final w = wide * s, h = high * tall, y = topAt(0) - high / 2;
    final plate = <List<int>>[];
    for (final v in const [-0.5, 0.5]) {
      final row = <int>[];
      for (final u in const [-0.5, 0.0, 0.5]) {
        final hit = _meet(on, (u * w, y + v * -high * 0.9, 1), (0, 0, -1));
        if (hit == null) return;
        row.add(_like(hit.$3, (u * w, y - v * h, hit.$1.$3 + off + 0.005)));
      }
      plate.add(row);
    }
    _sheet(
      'buckle',
      WAtlas.buckle,
      plate,
      colP: const [-1, 0, 1],
      rowP: const [-1, 1],
      into: gearSheets,
    ).built = true;
  }

  void _swag(LowSwag w, int i, double waist, double? hem) {
    final s = _size, off = 0.005 + 0.0012 * i;
    final on = _under(legs: true);
    // (Straight in at the left leg's middle, from all round it.)
    final cx = f.legX * 0.8, zm = _body(f.crotchY).zm;
    double yAt(double u) =>
        waist -
        _lerp(w.start, w.end, u) * s -
        w.sag * s * (1 - math.pow((2 * u - 1).abs(), 2.4));
    (V3, V3, RCorner)? at(double u) {
      final a = _lerp(w.from, w.to, u) * math.pi / 180;
      final y = yAt(u);
      final way = (-math.sin(a), 0.0, -math.cos(a));
      final hit = _meet(on, (cx - way.$1 * 0.6, y, zm - way.$3 * 0.6), way);
      if (hit == null) return null;
      return (_add(hit.$1, _mul(way, -off)), _mul(way, -1), hit.$3);
    }

    // (Up under a long top it is out of sight: it comes out at the hem,
    // or, too short to be more than a scrap there, not at all.)
    var u0 = 0.0, u1 = 1.0;
    if (hem != null) {
      final y = hem - 0.003;
      if (yAt(0.5) > y - 0.05 * s) return;
      double cross(double from) {
        if (yAt(from) <= y) return from;
        var a = from, b = 0.5;
        for (var i = 0; i < 24; i++) {
          final mid = (a + b) / 2;
          yAt(mid) > y ? a = mid : b = mid;
        }
        return b;
      }

      u0 = cross(0);
      u1 = cross(1);
    }
    final line = [for (var j = 0; j <= 18; j++) ?at(_lerp(u0, u1, j / 18))];
    if (line.length < 8) return;
    final up = <int>[], down = <int>[], along = <double>[0];
    for (var j = 0; j < line.length; j++) {
      final before = line[math.max(0, j - 1)];
      final after = line[math.min(line.length - 1, j + 1)];
      final run = _unit(_sub(after.$1, before.$1));
      final across = _mul(_unit(_cross(run, line[j].$2)), w.thick * s);
      up.add(_like(line[j].$3, _add(line[j].$1, across)));
      down.add(_like(line[j].$3, _sub(line[j].$1, across)));
      if (j > 0) along.add(along.last + _len(_sub(line[j].$1, line[j - 1].$1)));
    }
    _sheet(
      'swag$i',
      WAtlas.swag(i),
      [up, down],
      colP: along,
      rowP: const [-1, 1],
      us: [for (final a in along) a / along.last],
      into: gearSheets,
    ).built = true;
    // The rings it is clipped on by.
    for (final e in [if (u0 == 0) line.first, if (u1 == 1) line.last]) {
      final face = e.$2, side = _unit(_cross((0, 1, 0), face));
      final r = 0.0105 * s;
      V3 to(double u, double v) => _add(
        _add(e.$1, _mul(face, 0.003)),
        _add(_mul(side, u * r), (0, v * r + r * 0.5, 0)),
      );
      _sheet(
        'ring',
        WAtlas.ring,
        [
          [_like(e.$3, to(-1, 1)), _like(e.$3, to(1, 1))],
          [_like(e.$3, to(-1, -1)), _like(e.$3, to(1, -1))],
        ],
        colP: const [-1, 1],
        rowP: const [-1, 1],
        into: gearSheets,
      ).built = true;
    }
  }
}
