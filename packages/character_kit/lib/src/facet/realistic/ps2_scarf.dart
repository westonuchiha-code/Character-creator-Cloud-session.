// Scarves: a soft roll round the neck over whatever stands there, and its
// ends down the front. Nothing it lies on is changed for it.
part of 'ps2_shape.dart';

/// How a scarf is worn. [ends]: how far each hangs down the front (metres;
/// none: tucked in under the top); [thick]: the roll; [point]: folded to a
/// point in front, this far down.
class LowScarfCut extends LowGearCut {
  const LowScarfCut({
    this.ends = const [],
    this.thick = 0.024,
    this.high = 0.072,
    this.wide = 0.078,
    this.point = 0,
    this.behind = false,
    this.under = false,
    this.knot = false,
  });
  final List<double> ends;
  final double thick, high, wide, point;

  /// Half as wide as its point is [v] of the way down.
  double across(double v) => 0.004 + 0.074 * math.pow(1 - v, 0.8);

  /// Worn in under the top: close round the neck, its ends out of sight.
  final bool under;

  /// Knotted in front, over its ends.
  final bool knot;

  /// Its ends hang down the back, tied there.
  final bool behind;

  @override
  void build(Ps2Model m) => m._scarf(this);
}

abstract final class ScarfAtlas {
  static const ring = PRect(0, 0, 512, 160);
  static PRect end(int i) => PRect(128.0 * i, 160, 128, 352);
  static const knot = PRect(384, 416, 64, 64);
  static const point = PRect(256, 160, 256, 256);
}

extension Ps2Scarf on Ps2Model {
  void _scarf(LowScarfCut cut) {
    final s = _size, zc = f.neck.$5 * f.headH, nk = f.neckY;
    final on = _under(), throat = _under(neck: true);
    const cols = 24;
    // The roll: as far out as the widest thing it goes round (a collar, a
    // hood's edge), smooth from one place to the next.
    final low = nk - 0.016 * s, high = cut.high * s;
    final reach = <double>[], foot = <double>[], rest = <double>[];
    for (var j = 0; j < cols; j++) {
      final a = (180 - 360 * j / cols) * math.pi / 180;
      final way = (-math.sin(a), 0.0, -math.cos(a));
      var r = 0.0;
      for (final v in const [0.35, 0.65, 0.95]) {
        final from = (-way.$1 * 0.4, low + v * high, zc - way.$3 * 0.4);
        for (final all in [if (!cut.under) on, throat]) {
          final hit = _near(_meet(all, from, way), from);
          if (hit == null) continue;
          final d = math.sqrt(
            math.pow(hit.$1.$1, 2) + math.pow(hit.$1.$3 - zc, 2),
          );
          if (d < 0.105 * s) r = math.max(r, d);
        }
      }
      reach.add(math.max(r, f.neck.$1 * f.headH * 0.9));
    }
    for (var j = 0; j < cols; j++) {
      final a = (180 - 360 * j / cols) * math.pi / 180;
      var most = 0.0, sum = 0.0;
      for (var k = -2; k <= 2; k++) {
        most = math.max(most, reach[(j + k + cols) % cols] - 0.004 * k.abs());
        sum += reach[(j + k + cols) % cols] / 5;
      }
      final r = math.max(most, sum);
      foot.add(r);
      // (It rests on the shoulders.)
      final x = math.sin(a) * (r + cut.thick * s * 0.6);
      final z = zc + math.cos(a) * (r + cut.thick * s * 0.6);
      final hit = _meet(on, (x, nk + 0.12 * s, z), (0, -1, 0));
      final y = hit == null ? low : hit.$1.$2 - 0.006 * s;
      rest.add(y > nk + 0.045 * s ? low : math.max(low, y));
    }
    const about = {FJ.neck: 0.45, FJ.chest: 0.55};
    // Its cross-section, from in under the chin round to the shoulder: how
    // far out (of the roll) and how far up.
    const round = [
      (-0.35, 0.72), (0.0, 0.96), (0.45, 1.0), (0.92, 0.72), //
      (1.0, 0.38), (0.7, 0.05), (0.05, -0.04),
    ];
    final grid = [for (final _ in round) <int>[]];
    final far = <double>[0];
    V3? last;
    for (var j = 0; j < cols; j++) {
      final a = (180 - 360 * j / cols) * math.pi / 180;
      // (Folds: it is wound, not turned on a lathe.)
      final fold = 1 + 0.13 * math.sin(a * 3 + 0.8) + 0.07 * math.sin(a * 7);
      final front = math.cos(a);
      final top = low + high * (1 - 0.16 * front), y0 = rest[j];
      for (final (i, (o, v)) in round.indexed) {
        final r = foot[j] + 0.003 + o * cut.thick * s * fold;
        final p = (
          math.sin(a) * r,
          _lerp(y0, math.max(top, y0 + 0.03 * s), v),
          zc + math.cos(a) * r + 0.012 * s * math.max(0, front) * v,
        );
        if (i == 3) {
          if (last != null) far.add(far.last + _len(_sub(p, last)));
          last = p;
        }
        grid[i].add(_c(p, about));
      }
    }
    far.add(far.last * cols / (cols - 1));
    _sheet(
      'scarfRing',
      ScarfAtlas.ring,
      [for (final row in grid) row..add(row.first)],
      colP: far,
      rowP: const [0, 0.16, 0.34, 0.56, 0.72, 0.88, 1],
      us: [for (final d in far) d / far.last],
      into: gearSheets,
    ).built = true;

    final way = cut.behind ? -1.0 : 1.0;
    // [half] its half width at [v] down it; hung from the roll, over what
    // stands out and straight down past it.
    void hang(
      String name,
      PRect rect,
      double x0,
      double long,
      double Function(double v) half,
      double lean,
      double off,
    ) {
      const us = [-1.0, -0.5, 0.0, 0.5, 1.0];
      final steps = long < 0.2 ? 6 : 8;
      final y1 = low + high * 0.3;
      final rows = <List<int>>[];
      final before = List<double?>.filled(us.length, null);
      final j = cut.behind ? 0 : cols ~/ 2;
      final start = zc + way * (foot[j] + cut.thick * s * 0.55);
      double x(double u, double v) => (x0 + lean * v) * s + u * half(v) * s;
      (V3, V3, RCorner)? meet(double u, double v) =>
          _meet(on, (x(u, v), y1 - v * long * s, way * 0.8), (0, 0, -way));
      final zs = <List<double>>[], hits = <List<RCorner?>>[];
      for (var i = 0; i <= steps; i++) {
        final v = i / steps;
        final row = <double>[], met = <RCorner?>[];
        for (final (k, u) in us.indexed) {
          final hit = meet(u, v);
          var z = hit == null ? null : hit.$1.$3 * way + off * s;
          final was = before[k];
          if (i == 0) z = start * way;
          if (was != null) {
            z = math.max(z ?? -9, was - 0.55 * long * s / steps);
          }
          before[k] = z;
          row.add(z!);
          met.add(hit?.$3);
        }
        zs.add(row);
        hits.add(met);
      }
      // (Clear of what bulges out between its corners too.)
      for (var i = 1; i < steps; i++) {
        for (var k = 0; k + 1 < us.length; k++) {
          final hit = meet((us[k] + us[k + 1]) / 2, (i + 0.5) / steps);
          if (hit == null) continue;
          final q = [(i, k), (i, k + 1), (i + 1, k), (i + 1, k + 1)];
          final at = q.fold(0.0, (sum, c) => sum + zs[c.$1][c.$2] / 4);
          final more = hit.$1.$3 * way + 0.004 * s - at;
          if (more <= 0) continue;
          for (final (a, b) in q) {
            zs[a][b] += more;
          }
        }
      }
      for (var i = 0; i <= steps; i++) {
        final v = i / steps, y = y1 - v * long * s;
        final row = <int>[];
        for (final (k, u) in us.indexed) {
          final bulge = 0.005 * s * (1 - u * u) * (1 - 0.6 * v);
          final p = (x(u, v), y, (zs[i][k] + bulge) * way);
          final like = hits[i][k];
          row.add(like == null ? _c(p, const {FJ.chest: 1}) : _like(like, p));
        }
        rows.add(cut.behind ? row.reversed.toList() : row);
      }
      _sheet(
        name,
        rect,
        rows,
        colP: cut.behind ? us.reversed.toList() : us,
        rowP: [for (var i = 0; i <= steps; i++) i / steps],
        us: const [0, 0.25, 0.5, 0.75, 1],
        into: gearSheets,
      ).built = true;
    }

    for (final (i, long) in cut.ends.indexed) {
      final side = cut.ends.length == 1 ? 0.6 : (i == 0 ? 1.0 : -1.0);
      hang(
        'scarfEnd$i',
        ScarfAtlas.end(i),
        side * cut.wide * 0.5,
        long,
        (v) => cut.wide / 2 * (0.72 + 0.28 * rSmooth(0, 0.25, v)),
        side * 0.012,
        0.009 + 0.005 * i,
      );
    }
    if (cut.knot) {
      final y = low + high * 0.32, r = 0.017 * s;
      final z = zc + way * (foot[cut.behind ? 0 : cols ~/ 2] + 0.016 * s);
      _sheet(
        'scarfKnot',
        ScarfAtlas.knot,
        [
          for (final (v, w, o) in const [
            (-1.0, 0.45, 0.0), (-0.6, 0.95, 0.75), (0.5, 0.9, 0.8), //
            (1.0, 0.5, 0.0),
          ])
            [
              for (final (u, d) in const [
                (-1.0, 0.0), (-0.6, 1.0), (0.6, 1.0), (1.0, 0.0), //
              ])
                _c((u * w * r * way, y - v * r, z + way * o * d * r), about),
            ],
        ],
        colP: const [-1, -0.6, 0.6, 1],
        rowP: const [0, 0.2, 0.75, 1],
        into: gearSheets,
      ).built = true;
    }
    if (cut.point > 0) {
      hang('scarfPoint', ScarfAtlas.point, 0, cut.point, cut.across, 0, 0.008);
    }
  }
}
