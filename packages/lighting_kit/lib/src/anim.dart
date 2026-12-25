/// How a light changes over time: a fire's flicker, a slow pulse, a
/// strobe, a television's jumps, a club light's colours. Plain sums a
/// game can work out the same way (EXPORTS.md gives each formula): no
/// random numbers, so a video comes out the same every time.
library;

import 'dart:math' as math;

import 'colour.dart';

/// The kinds of change.
enum LightAnimKind {
  /// A fire: restless, never dark (three sines of different speeds).
  flicker,

  /// Up and down smoothly.
  pulse,

  /// On and off (one flash a turn, or several close together).
  strobe,

  /// Held levels that jump (a television, a broken tube).
  steps,

  /// Through a list of colours.
  cycle,
}

/// A light's change over time. [rate]: turns a second; [depth]: how far
/// it dips (0 none, 1 to dark); [phase]: where in its turn it starts (0
/// to 1: two lights half a turn apart take turns).
class LightAnim {
  const LightAnim(
    this.kind, {
    this.rate = 1,
    this.depth = 1,
    this.phase = 0,
    this.duty = 0.5,
    this.flashes = 1,
    this.colours = const [],
    this.smooth = false,
  });

  /// A fire's flicker.
  const LightAnim.flicker({
    double rate = 8,
    double depth = 0.4,
    double phase = 0,
  }) : this(LightAnimKind.flicker, rate: rate, depth: depth, phase: phase);

  /// A smooth pulse.
  const LightAnim.pulse({double rate = 1, double depth = 0.6, double phase = 0})
    : this(LightAnimKind.pulse, rate: rate, depth: depth, phase: phase);

  /// A strobe: on for [duty] of each turn, in [flashes] quick flashes.
  const LightAnim.strobe({
    double rate = 2,
    double duty = 0.5,
    int flashes = 1,
    double depth = 1,
    double phase = 0,
  }) : this(
         LightAnimKind.strobe,
         rate: rate,
         duty: duty,
         flashes: flashes,
         depth: depth,
         phase: phase,
       );

  /// Held levels that jump [rate] times a second, each with one of
  /// [colours] (none: the light's own).
  const LightAnim.steps({
    double rate = 4,
    double depth = 0.6,
    double phase = 0,
    List<int> colours = const [],
  }) : this(
         LightAnimKind.steps,
         rate: rate,
         depth: depth,
         phase: phase,
         colours: colours,
       );

  /// Through [colours], [rate] of them a second, blended ([smooth]) or
  /// jumping.
  const LightAnim.cycle(
    List<int> colours, {
    double rate = 1,
    double phase = 0,
    bool smooth = true,
  }) : this(
         LightAnimKind.cycle,
         rate: rate,
         depth: 0,
         phase: phase,
         colours: colours,
         smooth: smooth,
       );

  final LightAnimKind kind;
  final double rate, depth, phase, duty;
  final int flashes;
  final List<int> colours;
  final bool smooth;

  /// The same change starting [by] of a turn later.
  LightAnim shifted(double by) => LightAnim(
    kind,
    rate: rate,
    depth: depth,
    phase: (phase + by) % 1,
    duty: duty,
    flashes: flashes,
    colours: colours,
    smooth: smooth,
  );

  static double _frac(double v) => v - v.floorToDouble();

  /// What the light's strength is multiplied by at [t] seconds.
  double levelAt(double t) {
    const tau = math.pi * 2;
    switch (kind) {
      case LightAnimKind.flicker:
        final x = t * rate + phase * 7.31;
        final n =
            0.5 +
            0.30 * math.sin(tau * x) +
            0.14 * math.sin(tau * 2.31 * x + 1.3) +
            0.06 * math.sin(tau * 5.17 * x + 4.1);
        return 1 - depth * n;
      case LightAnimKind.pulse:
        return 1 - depth * (0.5 - 0.5 * math.cos(tau * (t * rate + phase)));
      case LightAnimKind.strobe:
        final f = _frac(t * rate + phase);
        final on =
            f < duty && (flashes <= 1 || _frac(f / duty * flashes) < 0.5);
        return on ? 1 : 1 - depth;
      case LightAnimKind.steps:
        final k = (t * rate + phase).floor();
        return 1 - depth * _frac((k + 1) * 0.61803398875);
      case LightAnimKind.cycle:
        return 1;
    }
  }

  /// The light's colour at [t] seconds ([base]: its own).
  int colourAt(double t, int base) {
    if (colours.isEmpty) return base;
    final n = colours.length;
    switch (kind) {
      case LightAnimKind.steps:
        final k = (t * rate + phase).floor();
        return colours[(_frac((k + 1) * 0.38196601125) * n).floor() % n];
      case LightAnimKind.cycle:
        final x = t * rate + phase * n;
        final i = x.floor() % n;
        if (!smooth) return colours[i];
        return mixColour(colours[i], colours[(i + 1) % n], _frac(x));
      default:
        return base;
    }
  }

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'rate': rate,
    if (kind != LightAnimKind.cycle) 'depth': depth,
    if (phase != 0) 'phase': phase,
    if (kind == LightAnimKind.strobe) ...{'duty': duty, 'flashes': flashes},
    if (colours.isNotEmpty) 'colours': [for (final c in colours) hex(c)],
    if (kind == LightAnimKind.cycle) 'smooth': smooth,
  };

  static LightAnim? fromJson(Object? j) {
    if (j is! Map) return null;
    final kind = LightAnimKind.values
        .where((k) => k.name == j['kind'])
        .firstOrNull;
    if (kind == null) return null;
    double n(String key, double or) => (j[key] as num?)?.toDouble() ?? or;
    return LightAnim(
      kind,
      rate: n('rate', 1),
      depth: n('depth', kind == LightAnimKind.cycle ? 0 : 1),
      phase: n('phase', 0),
      duty: n('duty', 0.5),
      flashes: (j['flashes'] as num?)?.toInt() ?? 1,
      colours: [
        for (final c in (j['colours'] as List?) ?? const []) ?colourFromHex(c),
      ],
      smooth: j['smooth'] == true,
    );
  }
}
