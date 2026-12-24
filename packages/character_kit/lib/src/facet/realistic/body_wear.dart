// What the realistic bodies wear as their template: underwear, cut as
// the era cut tight clothes: a thin shell just off the skin, on the
// skin's own corners (so it bends exactly as the skin does), drawn with
// a picture laid out as the skin's and see-through where there is no
// cloth, so its edges are painted curves and not the mesh's steps.
//
// The same hook dresses the body later: any tight garment is a shell of
// the squares it covers and a picture on the same layout.
import 'dart:math' as math;

import 'body_figure.dart';
import 'body_shape.dart';
import 'body_spec.dart';

/// A place on the skin as a garment's cut sees it: on the figure as
/// drawn ([at], metres), on the trunk or a leg ([leg]) or elsewhere
/// ([other]: an arm, the head), [front] 1 on the front and 0 behind.
class RWearAt {
  const RWearAt(
    this.f,
    this.at,
    this.front, {
    this.leg = false,
    this.other = false,
  });
  final RFigure f;
  final V3 at;
  final double front;
  final bool leg, other;
}

/// One thing worn as a shell on the skin.
class RWear {
  const RWear(this.id, this.slot, this.label, this.zones, this._inside);

  /// Its piece's name is `wear_<id>`.
  final String id;

  /// 'top' or 'bottom'.
  final String slot;
  final String label;

  /// The skin zones it lies on (their names without a side): what a
  /// game may hide under it is its own choice; these say where it is.
  final List<String> zones;

  final double Function(RWearAt at) _inside;

  /// How far inside its cloth a place on the skin is (metres, roughly;
  /// below zero: bare skin).
  double inside(RWearAt at) => _inside(at);

  /// Where the square ([i], [j]) of [sheet] is as a garment sees it,
  /// [a] and [b] of the way across it.
  static RWearAt? where(RModel m, RSheet sheet, double i, double j) {
    final core = sheet.name == 'core', leg = sheet.name == 'leg';
    if (!core && !leg) return null;
    final i0 = i.floor().clamp(0, sheet.rows - 2),
        j0 = j.floor().clamp(0, sheet.cols - 2);
    final a = i - i0, b = j - j0;
    V3 p(int r, int c) => m.corners[sheet.at(r, c)].at;
    final p00 = p(i0, j0), p10 = p(i0 + 1, j0);
    final p01 = p(i0, j0 + 1), p11 = p(i0 + 1, j0 + 1);
    double mix(double q00, double q10, double q01, double q11) =>
        (q00 * (1 - a) + q10 * a) * (1 - b) + (q01 * (1 - a) + q11 * a) * b;
    final at = (
      mix(p00.$1, p10.$1, p01.$1, p11.$1),
      mix(p00.$2, p10.$2, p01.$2, p11.$2),
      mix(p00.$3, p10.$3, p01.$3, p11.$3),
    );
    // (The front: the half of the trunk's columns about its front's
    // middle; of a leg's, about its own front.)
    final front = core
        ? rSmooth(6.6, 5.4, (j - 12).abs())
        : rSmooth(-0.1, 0.1, math.sin((j / (sheet.cols - 1)) * 2 * math.pi));
    return RWearAt(m.f, at, front, leg: leg);
  }

  /// Whether it lies on any of the square ([i], [j]) of [sheet].
  bool covers(RModel m, RSheet sheet, int i, int j) {
    if (sheet.name != 'core' && sheet.name != 'leg') return false;
    for (final a in const [0.06, 0.5, 0.94]) {
      for (final b in const [0.06, 0.5, 0.94]) {
        if (inside(where(m, sheet, i + a, j + b)!) > -0.002) return true;
      }
    }
    return false;
  }

  /// The underwear each body wears.
  static List<RWear> underwear(RealisticSex sex) =>
      sex == RealisticSex.female ? const [bra, briefs] : const [trunks];

  /// His: short-legged trunks.
  static const trunks = RWear('under_bottom', 'bottom', 'Trunks', [
    'hips',
    'thigh',
  ], _trunks);

  /// Hers: a soft bra and briefs.
  static const bra = RWear('under_top', 'top', 'Bra', ['neck', 'chest'], _bra);
  static const briefs = RWear('under_bottom', 'bottom', 'Briefs', [
    'hips',
  ], _briefs);
}

// Under the trunk, between the legs' tops.
double _trunks(RWearAt p) {
  final y = p.at.$2;
  final waist = p.f.hipsY + 0.022 - 0.014 * p.front;
  final hem = p.f.crotchY - 0.088;
  return math.min(waist - y, y - hem);
}

double _briefs(RWearAt p) {
  final y = p.at.$2, ax = p.at.$1.abs();
  final c = p.f.crotchY;
  final waist = p.f.hipsY + 0.026 - 0.016 * p.front * rBell(ax, 0.1);
  // The leg's opening: cut high over the hip in front, lower behind.
  // (Between the legs the cloth runs right under, front to back: its
  // edge there is on the thigh's inside, a little under the seam.)
  final high = c - 0.014 + 0.122 * math.pow(rSmooth(0.024, 0.168, ax), 0.85);
  final low = c - 0.014 + 0.11 * math.pow(rSmooth(0.05, 0.178, ax), 1.7);
  final open = low + (high - low) * p.front;
  final main = math.min(waist - y, (y - open) * 0.8);
  return main;
}

double _bra(RWearAt p) {
  if (p.leg) return -1;
  final y = p.at.$2 - p.f.shoulderY, ax = p.at.$1.abs();
  // (Heights from her shoulder joints.)
  const band = -0.172;
  // The straps' line: up from the cups' tops, over the shoulders and
  // down the back.
  final strap = 0.0095 - (ax - (0.079 + 0.012 * rSmooth(-0.06, 0.03, y))).abs();
  // In front: the cups, from the band under the bust up to a neckline
  // that dips between them and rises to the straps; cut down again to
  // the sides.
  final top = ax < 0.079
      ? -0.082 + 0.052 * math.pow(ax / 0.079, 1.7)
      : -0.03 - 0.098 * rSmooth(0.079, 0.15, ax);
  final cups = math.min(y - band, top - y);
  final front = y > -0.04 ? math.max(cups, strap) : cups;
  // Behind: the band, a little higher toward the sides, and the straps.
  final rear = math.min(y - band, -0.13 + 0.014 * rSmooth(0.08, 0.15, ax) - y);
  final back = y > -0.14 ? math.max(rear, strap) : rear;
  return back + (front - back) * p.front;
}
