/// Banked curves: a road's curve leaning into its turn, its outside
/// higher than its inside, as a race track's or a fast road's does.
///
/// A curve piece ([RoadPiece.bank], degrees) leans about the road's
/// middle line, whose own height stays as it was: the lean eases in from
/// level over [RoadPiece.bankEase] metres at the piece's start and back
/// out over the last ones (each at most half the curve), so a road is
/// level at a banked curve's ends. Curves one after another turning the
/// same way stay banked through their joint (at the lesser of the two).
/// The whole cross-section leans as one: road, median, kerbs, pavements,
/// a bridge's deck and parapets, guardrails; the land is graded to it and
/// eases away from its edges (grade.dart).
library;

import 'dart:math' as math;

import 'design.dart';

/// A street's lean along it.
class RoadBanks {
  RoadBanks._(this._runs, [this._lead]);

  /// The banks of [st], whose pieces lie at [spans] ([loop]: a ring).
  factory RoadBanks.of(
    RoomStreet st,
    List<(double, double)> spans, {
    bool loop = false,
    SlipBank? lead,
  }) {
    final p = st.pieces, n = p.length;
    if (spans.length != n) return none;
    if (lead == null && p.every((q) => q.lean == 0)) return none;
    final from = lead?.at(lead.to) ?? 0;
    double joint(double a, double b) =>
        a * b <= 0 ? 0 : a.sign * math.min(a.abs(), b.abs());
    return RoadBanks._([
      for (var k = 0; k < n; k++)
        (
          from: spans[k].$1,
          to: spans[k].$2,
          before: k > 0
              ? joint(p[k - 1].lean, p[k].lean)
              : loop
              ? joint(p[n - 1].lean, p[k].lean)
              : joint(from, p[k].lean),
          bank: p[k].lean,
          after: k < n - 1
              ? joint(p[k].lean, p[k + 1].lean)
              : loop
              ? joint(p[k].lean, p[0].lean)
              : 0,
          ease: math.min(p[k].bankEase, (spans[k].$2 - spans[k].$1) / 2),
        ),
    ], lead);
  }

  static final none = RoadBanks._(const []);

  /// A slip road's lean beside its banked street (that road's).
  final SlipBank? _lead;

  final List<
    ({
      double from,
      double to,
      double before,
      double bank,
      double after,
      double ease,
    })
  >
  _runs;

  bool get isEmpty => _runs.isEmpty;

  /// The lean [s] metres along it (degrees): more than 0, its right side
  /// is the lower (a right turn), less than 0, its left.
  double at(double s) {
    final l = _lead;
    if (l == null) return _own(s);
    if (s <= l.to) return l.at(s);
    // (Its street's lean eased out of as its own comes in.)
    final own = _own(s);
    final t = ((s - l.to) / math.max(1e-9, math.min(15.0, l.end - l.to))).clamp(
      0.0,
      1.0,
    );
    final left = l.at(l.to) * (1 - t * t * (3 - 2 * t));
    if (own * left <= 0) return own + left;
    return own.abs() > left.abs() ? own : left;
  }

  double _own(double s) {
    for (final r in _runs) {
      if (s > r.to && !identical(r, _runs.last)) continue;
      final ease = math.max(1e-9, r.ease);
      double e(double v) {
        final t = v.clamp(0.0, 1.0);
        return t * t * (3 - 2 * t);
      }

      if (s < r.from + ease) {
        return r.before + (r.bank - r.before) * e((s - r.from) / ease);
      }
      return r.after + (r.bank - r.after) * e((r.to - s) / ease);
    }
    return 0;
  }

  /// The most it leans anywhere (degrees).
  double get most {
    var m = _runs.fold(0.0, (a, r) => math.max(a, r.bank.abs()));
    final l = _lead;
    for (var s = 0.0; l != null && s <= l.to; s += 0.5) {
      m = math.max(m, l.at(s).abs());
    }
    return m;
  }
}

/// How a slip road leans beside its street: at each spot along it, as far
/// as [to]; [end]: its length.
typedef SlipBank = ({double Function(double s) at, double to, double end});

/// The comfortable speed round a curve of [radius] metres banked [bank]
/// degrees (km/h): a quarter of g sideways, as on a level one.
int bankedCurveKmh(double radius, double bank) {
  final t = math.tan(bank.abs() * math.pi / 180);
  return (3.6 * math.sqrt(9.81 * radius * (0.25 + t) / (1 - 0.25 * t))).round();
}
