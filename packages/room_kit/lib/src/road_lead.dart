/// A slip road's first metres laid beside its street ([RoadSlip.beside]):
/// round the street's curve with it, up and down with it, leaning with
/// it, on its bridges too, before the slip road's own pieces take it away.
library;

import 'dart:math' as math;

/// Where a slip road runs beside its street: [len] metres of the slip
/// road, [off] metres to the right of the street's middle line, each
/// stretch of it (from, to along the slip road) next to a stretch of the
/// street (from, to along that; falling where the slip road runs against
/// the way the street is laid).
class SlipLead {
  const SlipLead(this.host, this.off, this.way, this.runs);
  final int host;
  final double off;

  /// 1: it runs the way its street is laid; -1: against it.
  final double way;
  final List<(double, double, double, double)> runs;

  double get len => runs.isEmpty ? 0 : runs.last.$2;

  /// How far along its street the slip road's [s] is (held at its ends).
  double hostS(double s) {
    for (final (a, b, h0, h1) in runs) {
      if (s <= b || identical(b, runs.last.$2)) {
        final t = ((s - a) / math.max(1e-9, b - a)).clamp(0.0, 1.0);
        return h0 + (h1 - h0) * t;
      }
    }
    return runs.last.$4;
  }

  /// The stretches of the slip road beside [on] (from, to along its
  /// street).
  List<(double, double)> beside(List<(double, double)> on) {
    final out = <(double, double)>[];
    for (final (a, b, h0, h1) in runs) {
      final lo = math.min(h0, h1), hi = math.max(h0, h1);
      for (final (f, t) in on) {
        final x = math.max(lo, f), y = math.min(hi, t);
        if (y - x < 1e-6) continue;
        double at(double h) => a + (b - a) * (h - h0) / (h1 - h0);
        final p = at(x), q = at(y);
        out.add((math.min(p, q), math.max(p, q)));
      }
    }
    return joinRuns(out);
  }
}

/// [runs] in order, those that touch made one.
List<(double, double)> joinRuns(List<(double, double)> runs) {
  final l = [...runs]..sort((a, b) => a.$1.compareTo(b.$1));
  final out = <(double, double)>[];
  for (final (a, b) in l) {
    if (out.isNotEmpty && a - out.last.$2 < 1e-6) {
      out[out.length - 1] = (out.last.$1, math.max(out.last.$2, b));
    } else {
      out.add((a, b));
    }
  }
  return out;
}
