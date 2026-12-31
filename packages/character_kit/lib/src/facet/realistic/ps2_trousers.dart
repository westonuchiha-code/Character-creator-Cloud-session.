part of 'ps2_shape.dart';

// The trousers and shorts made from the owner's photos: one way of
// building a leg, and a table for each cut. (Their pictures are in
// `ps2_trouser_paint.dart`.)

/// How a trouser leg ends.
enum LowHem {
  /// Hangs over the shoe.
  open,

  /// Turned up.
  cuff,

  /// Drawn in round the ankle, the leg blousing over it.
  gathered,

  /// Ends on the bare leg.
  cropped,
}

/// A trouser leg's cut.
class LowLegs {
  const LowLegs(
    this.wide, {
    this.hem = LowHem.open,
    this.end = 0.024,
    this.deep = 0.055,
  });

  /// Down the leg, four numbers a place, from the ground up: where (-1 the
  /// ground, 0 the knee, 1 the crotch), how far the cloth is off the leg,
  /// how far it is from the leg's middle at the least (so a wide one hangs
  /// straight past a thin calf), both in metres on a 1.7 m figure, and how
  /// much it flares.
  final List<double> wide;
  final LowHem hem;

  /// The hem's height over the ground, and how deep its cuff is.
  final double end, deep;
}

extension _Ps2Trousers on Ps2Model {
  void _cutLegs(_LegRing ring, LowLegs cut) {
    final kn = f.kneeY, s = _size, top = _crotchY - 0.055 * s;
    var made = 0;
    double part(double y) => y >= kn ? (y - kn) / (top - kn) : (y - kn) / kn;
    ({double front, double out, double back, double inn}) at(
      double y, [
      double off = 0,
    ]) {
      final t = part(y).clamp(-1.0, 1.0);
      double of(int col) => rTab(cut.wide, t, stride: 4, col: col);
      var r = _slim(math.max(y, 0.085 * s), of(1), of(3));
      if (bottom.close) {
        // (On the leg itself, let go lower down.)
        r = _hug(y, r, cut.hem == LowHem.cropped ? cut.end * s : 0);
      }
      // (On the body it is no wider than the body.)
      final least = of(2) * s * (bottom.close && loose ? 1 - _onLeg(y) : 1);
      return (
        front: math.max(r.front, least) + off,
        out: math.max(r.out, least) + off,
        back: math.max(r.back, least * 1.06) + off,
        inn: math.max(r.inn, least) + off,
      );
    }

    void go(double y, [double off = 0, double rise = 0, double? cz]) {
      ring(y, at(y, off), rise: rise * s, cz: cz);
      made++;
    }

    // The leg itself, bare below the hem.
    void bare(double y) {
      final b = _legBody(math.max(y, 0.085 * s));
      ring(y, (front: b.front, out: b.out, back: b.back, inn: b.inn));
      made++;
    }

    // (Above, at and under the knee: three to go round its bend.)
    final places = [
      if (bottom.close) ...[
        // (The bare leg's own rows.)
        _crotchY - 0.05 * s,
        _crotchY - 0.12 * s,
        (_crotchY - 0.05 * s + kn) / 2,
      ] else ...[
        top,
        (top + kn) / 2 + 0.03 * s,
      ],
      kn + 0.055,
      kn,
      kn - 0.055,
      kn - 0.16 * s,
      0.2 * s,
    ];
    final end = cut.end * s, deep = cut.deep * s;
    // How low the leg runs before its hem's own rings.
    final stop = switch (cut.hem) {
      LowHem.open => end + 0.075 * s,
      LowHem.cuff => end + deep + 0.03 * s,
      LowHem.gathered => end + 0.1 * s,
      LowHem.cropped => end + 0.025 * s,
    };
    // (Straight cloth over a rolled or gathered hem needs no row close to it.)
    final near = switch (cut.hem) {
      LowHem.cuff => 0.045,
      LowHem.gathered => 0.055,
      _ => 0.015,
    };
    for (final y in places) {
      if (y > stop + near * s) go(y);
    }
    // Where it lies on the shoe it is up in front, the lower the more.
    double up(double y) => rTab(const [
      0, 0.062, 0.03, 0.06, 0.09, 0.036, 0.14, 0.008, 0.18, 0, //
    ], y / s);
    double lean(double y) => 0.004 + 0.008 * rSmooth(0.12, 0.02, y / s);
    switch (cut.hem) {
      case LowHem.open:
        final low = end < 0.06 * s;
        go(stop, 0, low ? up(stop) : 0, low ? lean(stop) : null);
        marks['legHem'] = made + 1;
        go(end, 0.001, low ? up(end) : 0, low ? lean(end) : null);
        go(end + 0.014 * s, -0.012, low ? up(end) : 0, low ? lean(end) : null);
        if (!low) {
          bare(end - 0.02 * s);
          bare(0.05 * s);
        }
      case LowHem.cuff:
        final low = end < 0.06 * s;
        final a = end + deep;
        double r(double y) => low ? up(y) : 0;
        double? z(double y) => low ? lean(y) : null;
        go(stop, 0, r(stop) * 0.8, z(stop));
        go(a - 0.003 * s, -0.002, r(a), z(a));
        marks['legCuff'] = made + 1;
        go(a, 0.007, r(a), z(a));
        marks['legHem'] = made + 1;
        go(end, 0.008, r(end), z(end));
        go(end + 0.014 * s, -0.012, r(end), z(end));
        if (!low) bare(math.max(0.05 * s, end - 0.03 * s));
      case LowHem.gathered:
        go(stop);
        // (It hangs over its own band.)
        final full = at(stop);
        final b = _legBody(math.max(end, 0.085 * s));
        ({double front, double out, double back, double inn}) between(
          double k,
          double off,
        ) => (
          front: _lerp(b.front + off, full.front, k),
          out: _lerp(b.out + off, full.out, k),
          back: _lerp(b.back + off, full.back, k),
          inn: _lerp(b.inn + off, full.inn, k),
        );
        ring(end + 0.052 * s, between(0.86, 0.012));
        ring(end + 0.026 * s, between(0.3, 0.012));
        made += 2;
        marks['legCuff'] = made;
        marks['legHem'] = made + 1;
        ring(end, between(0, 0.012));
        ring(end + 0.006 * s, between(0, 0.001));
        made += 2;
        bare(math.max(0.045 * s, end - 0.035 * s));
      case LowHem.cropped:
        go(stop);
        marks['legHem'] = made + 1;
        go(end, 0.001);
        // In to the leg, and down it to the shoe.
        final b = _legBody(end);
        ring(end + 0.01 * s, (
          front: b.front + 0.001,
          out: b.out + 0.001,
          back: b.back + 0.001,
          inn: b.inn + 0.001,
        ));
        made++;
        for (final y in [
          kn + 0.055,
          kn,
          kn - 0.055,
          kn - 0.14 * s,
          kn - 0.24 * s,
          0.14 * s,
          0.05 * s,
        ]) {
          if (y < end - 0.02 * s) bare(y);
        }
    }
  }
}

/// The cuts themselves.
abstract final class LowLegCuts {
  static const _skinny = [
    -1.0, 0.004, 0.0, 0.0, -0.75, 0.003, 0.0, 0.0, 0.0, 0.004, 0.0, 0.0, //
    1.0, 0.005, 0.0, 0.0,
  ];
  static const _flare = [
    -1.0, 0.012, 0.0, 1.15, -0.6, 0.012, 0.0, 0.5, -0.3, 0.011, 0.0, 0.1, //
    0.0, 0.0075, 0.0, 0.0, 1.0, 0.0065, 0.0, 0.0,
  ];
  static const _bigFlare = [
    -1.0, 0.016, 0.0, 1.75, -0.6, 0.014, 0.0, 0.85, -0.3, 0.012, 0.0, 0.25, //
    0.0, 0.0085, 0.0, 0.0, 1.0, 0.007, 0.0, 0.0,
  ];
  static const _boot = [
    -1.0, 0.014, 0.0, 0.6, -0.6, 0.012, 0.0, 0.25, -0.2, 0.011, 0.0, 0.0, //
    0.0, 0.009, 0.0, 0.0, 1.0, 0.008, 0.0, 0.0,
  ];
  static const _straight = [
    -1.0, 0.022, 0.066, 0.2, -0.5, 0.022, 0.066, 0.0, 0.0, 0.02, 0.066, 0.0, //
    1.0, 0.014, 0.07, 0.0,
  ];
  static const _wide = [
    -1.0, 0.02, 0.112, 0.0, 0.0, 0.02, 0.092, 0.0, 1.0, 0.014, 0.077, 0.0, //
  ];
  static const _tapered = [
    -1.0, 0.014, 0.0, 0.0, -0.75, 0.015, 0.0, 0.0, -0.3, 0.017, 0.0, 0.0, //
    0.0, 0.022, 0.0, 0.0, 0.5, 0.022, 0.0, 0.0, 1.0, 0.014, 0.0, 0.0,
  ];
  static const _loose = [
    -1.0, 0.02, 0.066, 0.0, -0.4, 0.02, 0.076, 0.0, 0.0, 0.02, 0.08, 0.0, //
    1.0, 0.014, 0.079, 0.0,
  ];
  static const _balloon = [
    -1.0, 0.03, 0.074, 0.0, -0.7, 0.03, 0.094, 0.0, -0.25, 0.03, 0.112, 0.0, //
    0.2, 0.03, 0.106, 0.0, 1.0, 0.016, 0.082, 0.0,
  ];
  static const _barrel = [
    -1.0, 0.03, 0.1, 0.0, -0.6, 0.03, 0.118, 0.0, 0.0, 0.03, 0.13, 0.0, //
    0.6, 0.03, 0.108, 0.0, 1.0, 0.016, 0.084, 0.0,
  ];
  static const _puddle = [
    -1.0, 0.03, 0.128, 0.0, -0.75, 0.03, 0.116, 0.0, 0.0, 0.03, 0.106, 0.0, //
    1.0, 0.016, 0.083, 0.0,
  ];
  static const _shorts = [
    -1.0, 0.016, 0.0, 0.0, 0.0, 0.014, 0.0, 0.0, 1.0, 0.008, 0.0, 0.0, //
  ];
  static const _wideShorts = [
    -1.0, 0.03, 0.112, 0.0, 0.0, 0.03, 0.104, 0.0, 1.0, 0.016, 0.081, 0.0, //
  ];

  static const _boxers = [
    -1.0, 0.02, 0.0, 0.0, 0.0, 0.022, 0.094, 0.0, 1.0, 0.012, 0.079, 0.0, //
  ];

  static const skinny = LowLegs(_skinny, hem: LowHem.open, end: 0.088);
  static const leggings = LowLegs(_skinny, hem: LowHem.open, end: 0.105);
  static const flare = LowLegs(_flare);
  static const bigFlare = LowLegs(_bigFlare, end: 0.014);
  static const boot = LowLegs(_boot);
  static const straight = LowLegs(_straight);
  static const wide = LowLegs(_wide);
  static const puddle = LowLegs(_puddle, end: 0.008);
  static const loose = LowLegs(_loose);
  static const deepCuff = LowLegs(
    _straight,
    hem: LowHem.cuff,
    end: 0.075,
    deep: 0.095,
  );
  static const pinroll = LowLegs(
    _tapered,
    hem: LowHem.cuff,
    end: 0.098,
    deep: 0.034,
  );
  static const taperedCrop = LowLegs(_tapered, end: 0.105);
  static const pleated = LowLegs(_tapered, end: 0.09);
  static const gathered = LowLegs(_loose, hem: LowHem.gathered, end: 0.085);
  static const balloon = LowLegs(_balloon, hem: LowHem.gathered, end: 0.095);
  static const tied = LowLegs(_loose, hem: LowHem.gathered, end: 0.1);
  static const curved = LowLegs(_balloon, end: 0.03);
  static const barrelCuff = LowLegs(
    _barrel,
    hem: LowHem.cuff,
    end: 0.03,
    deep: 0.085,
  );
  static const balloonIn = LowLegs(_balloon, hem: LowHem.gathered, end: 0.05);
  static const capri = LowLegs(_boot, hem: LowHem.cropped, end: 0.27);
  static const kneeShorts = LowLegs(_shorts, hem: LowHem.cropped, end: 0.5);
  static const longShorts = LowLegs(
    _wideShorts,
    hem: LowHem.cropped,
    end: 0.37,
  );
  static const boxers = LowLegs(_boxers, hem: LowHem.cropped, end: 0.66);
  static const looseShorts = LowLegs(_boxers, hem: LowHem.cropped, end: 0.6);
  static const boardShorts = LowLegs(_boxers, hem: LowHem.cropped, end: 0.485);
  static const hotShorts = LowLegs(_skinny, hem: LowHem.cropped, end: 0.69);
  static const cutoffs = LowLegs(_shorts, hem: LowHem.cropped, end: 0.655);
}
