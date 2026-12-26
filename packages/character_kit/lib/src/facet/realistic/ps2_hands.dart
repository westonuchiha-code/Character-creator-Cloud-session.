// (Some of the plans' settings are used only by the shapes to try.)
// ignore_for_file: unused_element_parameter
part of 'ps2_shape.dart';

// The low-poly figure's hand shapes: the same set, under the same names,
// as every character's (`hand_set.dart`'s HandShape), so a game or a move
// swaps them the same way, and a few more to try. Each is a small mesh of
// its own on each side, on the hand's joint; the open hand is the figure's
// own ('hand' sheets). They are rough low-poly hands as the consoles of
// that time built them: a palm block, the fingers boxes bent at their
// joints (one block, or a finger or two apart for a gesture), at most a
// small thumb. All share the open hand's piece of the picture: a finger
// lies on its own stripe of it, so the painted lines between the fingers
// run between them whatever the shape.
//
// Built in the hand's own frame (metres): x along the hand from the
// wrist, y out of the back of the hand (the palm is -y), z to the thumb's
// side.

/// A hand shape of the low-poly figure.
class PHandShape {
  const PHandShape(
    this.name,
    this.label, {
    this.optional = false,
    this.tryOut = false,
    this.holds,
  });

  /// Its name in files: a HandShape's own name for the set every
  /// character has.
  final String name;
  final String label;

  /// A gesture hand beside the standard set (as HandShape.optional).
  final bool optional;

  /// One made to be judged: not in every character's set, and dropped if
  /// it does not look good.
  final bool tryOut;

  /// What it is made to hold, if anything.
  final String? holds;
}

/// The hand shapes a low-poly figure's file carries, on each side: the
/// standard set, the gesture hands, then the ones to try.
const ps2HandShapes = <PHandShape>[
  PHandShape('open', 'Straight'),
  PHandShape('fist', 'Fist', holds: 'a sword, a bat, a brush'),
  PHandShape('cup', 'Cup', holds: 'a vape wand'),
  PHandShape('relaxed', 'Relaxed'),
  PHandShape('flat', 'Flat'),
  PHandShape('grip', 'Grip', holds: 'a wheel, a handlebar, a rail'),
  PHandShape('pinch', 'Pinch', holds: 'a cigarette, a card, a pen'),
  PHandShape('grab', 'Grab'),
  PHandShape('clasped', 'Clasped'),
  PHandShape('chop', 'Chop'),
  PHandShape('point', 'Point', optional: true),
  PHandShape('peace', 'Peace', optional: true),
  PHandShape('fingerGun', 'Finger gun', optional: true),
  PHandShape('thumbsUp', 'Thumbs up', optional: true),
  ...ps2TryOutHands,
];

// A finger, or a few together as one block ([i0] to [i1]: 0 the index, 3
// the little finger). Either wrapped round the hand's grip point
// ([wrap]: how far round each of its rings is, degrees from the back of
// the hand, by way of the knuckles' front, the palm's side, and back up
// toward the wrist) or bent at the knuckle and its two joints ([bends],
// degrees toward the palm).
class _Fingers {
  const _Fingers(
    this.i0,
    this.i1, {
    this.wrap,
    this.radii,
    this.bends = const [0, 0, 0],
    this.yaw = 0,
    this.lens = const [0.25, 0.17, 0.11],
    this.thick = 1,
  });
  final int i0, i1;
  final List<double>? wrap;

  /// How far out each wrapped ring's back is, against the plan's round
  /// (corners: the knuckles and the fingers' first joints).
  final List<double>? radii;
  final List<double> bends;

  /// Turned toward the thumb's side (degrees).
  final double yaw;

  /// Its three bones (shares of the hand's length), when bent.
  final List<double> lens;
  final double thick;
}

// A thumb: a small box from the heel of the palm's front edge along
// [dir], bent [bend] degrees toward [toward] half way.
class _Thumb {
  const _Thumb(
    this.dir, {
    this.len = 0.3,
    this.bend = 0,
    this.toward = (1.0, 0.0, 0.0),
    this.base = (0.13, -0.3, 0.8),
    this.thick = 1,
  });
  final V3 dir, toward;
  final double len, bend, thick;

  /// Where it starts: along the hand (a share of its length), through it
  /// and across it (shares of its half thickness and half width).
  final V3 base;
}

class _HandPlan {
  const _HandPlan(
    this.fingers, {
    this.thumb,
    this.palmEnd = 0.47,
    this.thin = 1,
    this.wide = 1,
    this.hold,
    this.round = 0.034,
    this.lean = false,
  });
  final List<_Fingers> fingers;
  final _Thumb? thumb;

  /// How far along the hand the knuckles are (when it holds nothing),
  /// and the palm's thickness and width against the open hand's.
  final double palmEnd, thin, wide;

  /// For a hand closed round the grip point: the radius of what it is
  /// closed on (metres, for a hand 9 cm wide; 0: closed tight), and of
  /// the fingers' backs round it ([round], likewise).
  final double? hold;
  final double round;

  /// Closed round a bar that leans in the hand as a held grip does
  /// (`swordSlant`, as every character's grip hand).
  final bool lean;
}

// A closed fist, as a block: the back of the hand runs flat to the
// knuckles' corner, the fingers' first bones make its flat front, and
// they fold right in onto the heel of the palm: no way through.
const _fistWrap = <double>[10, 46, 100, 150, 215, 282];
const _fistRadii = <double>[0.98, 1.2, 1.0, 1.14, 0.9, 0.74];

const _handPlans = <String, _HandPlan>{
  // Closed tight round the grip point.
  'fist': _HandPlan([
    _Fingers(0, 3, wrap: _fistWrap, radii: _fistRadii),
  ], hold: 0),
  // An open C: what it holds lies in it, in view.
  'cup': _HandPlan(
    [
      _Fingers(0, 3, wrap: [8, 58, 108, 152]),
    ],
    hold: 0.014,
    round: 0.036,
  ),
  'relaxed': _HandPlan([
    _Fingers(0, 3, bends: [14, 22, 20]),
  ]),
  // Pressed flat on something: straight, a little thinner.
  'flat': _HandPlan([_Fingers(0, 3)], thin: 0.8),
  // Closed round a bar, open right through.
  'grip': _HandPlan(
    [
      _Fingers(0, 3, wrap: [8, 70, 132, 196, 258]),
    ],
    hold: 0.0152,
    round: 0.036,
    lean: true,
  ),
  // The fingers' tip closed on a thumb nub.
  'pinch': _HandPlan([
    _Fingers(0, 3, bends: [48, 40, 8]),
  ], thumb: _Thumb((0.8, -0.58, 0.1), len: 0.4, base: (0.14, -0.8, 0.75))),
  // A claw: spread and hooked hard.
  'grab': _HandPlan([
    _Fingers(0, 1, bends: [20, 60, 55], yaw: 9),
    _Fingers(2, 3, bends: [20, 60, 55], yaw: -9),
  ], wide: 1.06),
  // Half of two hands together: gently closed over the other.
  'clasped': _HandPlan([
    _Fingers(0, 3, bends: [30, 45, 30]),
  ], thin: 0.9),
  // A stiff blade.
  'chop': _HandPlan(
    [
      _Fingers(0, 3, bends: [0, 0, 3]),
    ],
    thin: 0.85,
    wide: 0.9,
  ),
  'point': _HandPlan([
    _Fingers(0, 0, bends: [-8, 0, 0]),
    _Fingers(1, 3, wrap: _fistWrap, radii: _fistRadii),
  ], hold: 0),
  'peace': _HandPlan([
    _Fingers(0, 0, bends: [-8, 0, 0], yaw: 9),
    _Fingers(1, 1, bends: [-8, 0, 0], yaw: -7),
    _Fingers(2, 3, wrap: _fistWrap, radii: _fistRadii),
  ], hold: 0),
  'fingerGun': _HandPlan(
    [
      _Fingers(0, 1, bends: [-8, 0, 0]),
      _Fingers(2, 3, wrap: _fistWrap, radii: _fistRadii),
    ],
    hold: 0,
    thumb: _Thumb((0.2, 0.1, 1), len: 0.34, base: (0.28, 0.2, 0.8)),
  ),
  'thumbsUp': _HandPlan(
    [_Fingers(0, 3, wrap: _fistWrap, radii: _fistRadii)],
    hold: 0,
    thumb: _Thumb((0.12, 0.1, 1), len: 0.36, base: (0.3, 0.2, 0.8)),
  ),
};

// A ring of a hand piece, in the hand's side view: its place on the back
// of the hand (or the fingers' backs) and on the palm side.
typedef _Ring = ({double ox, double oy, double ix, double iy, double hz});

extension _Ps2Hands on Ps2Model {
  // Where down the hand's piece of the picture a place [s] along the
  // open hand is.
  double _handV(double s) {
    final p = _handRowP, v = _handVs;
    if (s <= p.first) return v.first;
    for (var i = 1; i < p.length; i++) {
      if (s <= p[i]) {
        return _lerp(v[i - 1], v[i], (s - p[i - 1]) / (p[i] - p[i - 1]));
      }
    }
    return v.last;
  }

  void _handShapes() {
    final wrist = _add(_shoulder, _mul(RForm.armAlong, f.upperArm + f.foreArm));
    final a = RForm.armAlong, o = RForm.armOut;
    final len = f.handLen * (f.female ? 1.3 : 1.12);
    final k = f.handW / 0.09 * (f.female ? 1.62 : 1.34);
    // (metres in the hand's frame, to the figure)
    V3 at(V3 p) =>
        _add(_add(wrist, _mul(a, p.$1)), _add(_mul(o, p.$2), (0.0, 0.0, p.$3)));
    const w = {FJ.handL: 1.0};
    int c(V3 p) => _c(at(p), w, arm: 1, side: 1, hand: true);
    double u(double deg) => (deg - 180) / 360;
    final g = handGrip;
    const angles = <double>[180, 240, 300, 360, 420, 480];

    for (final shape in ps2HandShapes) {
      final plan = _handPlans[shape.name] ?? _tryOutPlans[shape.name];
      if (plan == null) continue;
      final out = <PSheet>[];
      final wide = 0.046 * k * plan.wide;
      final hold = plan.hold;
      // (Closed tight: the fingers' palm side meets at the grip point.)
      final rIn = hold == null || hold == 0
          ? 0.0
          : hold * f.handW / 0.09 + 0.003;
      final rOut = plan.round * k;
      (double, double) round(double deg, double r) => (
        g.$1 + r * math.sin(deg * math.pi / 180),
        g.$2 + r * math.cos(deg * math.pi / 180),
      );

      // A tube of [rings] across the fingers [i0] to [i1] (the whole
      // hand: 0 to 3), turned [yaw] about its first ring, closed to a
      // point at its end; [rowS]: how far along the open hand each ring
      // is in the picture.
      void tube(
        List<_Ring> rings,
        List<double> rowS,
        int i0,
        int i1, {
        double yaw = 0,
        bool thumbSide = false,
        int leanFrom = 1 << 30,
      }) {
        double edge(int i) => 1 - i / 2;
        final z1 = edge(i0), z0 = edge(i1 + 1);
        final whole = i0 == 0 && i1 == 3;
        final zc = (z0 + z1) / 2, half = (z1 - z0) / 2 * (whole ? 1 : 0.95);
        final x0 = rings.first.ox, zBase = zc * rings.first.hz;
        final cy = math.cos(yaw * math.pi / 180);
        final sy = math.sin(yaw * math.pi / 180);
        final grid = <List<int>>[];
        final slant = plan.lean ? math.tan(swordSlant) : 0.0;
        for (final (n, r) in rings.indexed) {
          final lean = n >= leanFrom ? slant : 0.0;
          final mx = (r.ox + r.ix) / 2, my = (r.oy + r.iy) / 2;
          final hx = (r.ox - r.ix) / 2, hy = (r.oy - r.iy) / 2;
          final row = <int>[
            for (final deg in angles)
              () {
                final t = deg * math.pi / 180;
                final sn = math.sin(t), cs = math.cos(t);
                final dx = mx + hx * sn - x0;
                final dz =
                    (zc + half * cs * (sn.abs() > 0.5 ? 0.82 : 1)) * r.hz +
                    (thumbSide && cs > 0 ? 0.012 * k * cs * cs : 0) -
                    zBase;
                return c((
                  x0 + dx * cy - dz * sy + lean * (dz + zBase - g.$3),
                  my + hy * sn,
                  zBase + dx * sy + dz * cy,
                ));
              }(),
          ];
          // (The thumb's edge twice: its palm side and its back are
          // different places in the picture.)
          grid.add([row[0], row[1], row[2], row[3], ...row.sublist(3), row[0]]);
        }
        final last = rings.last, before = rings[rings.length - 2];
        final mx = (last.ox + last.ix) / 2, my = (last.oy + last.iy) / 2;
        final bx = (before.ox + before.ix) / 2,
            by = (before.oy + before.iy) / 2;
        final d = math.max(
          math.sqrt((mx - bx) * (mx - bx) + (my - by) * (my - by)),
          1e-6,
        );
        final tx = mx + (mx - bx) / d * 0.008 - x0;
        final tz = zc * last.hz - zBase;
        final tip = c((
          x0 +
              tx * cy -
              tz * sy +
              (rings.length > leanFrom ? slant : 0) * (tz + zBase - g.$3),
          my + (my - by) / d * 0.008,
          zBase + tx * sy + tz * cy,
        ));
        grid.add([for (var j = 0; j < 8; j++) tip]);
        // Its own stripe of the picture.
        final pNear = 360.0 - 45 * i0, pFar = 360.0 - 45 * (i1 + 1);
        final bNear = 360.0 + 45 * i0, bFar = 360.0 + 45 * (i1 + 1);
        final cols = <double>[
          pFar,
          _lerp(pFar, pNear, 1 / 3),
          _lerp(pFar, pNear, 2 / 3),
          pNear,
          bNear,
          _lerp(bNear, bFar, 1 / 3),
          _lerp(bNear, bFar, 2 / 3),
          bFar,
        ];
        final rowP = [...rowS, rowS.last + 0.04];
        out.add(
          PSheet(
            'hand',
            PAtlas.hand,
            grid.length,
            8,
            [for (final r in grid) ...r],
            [for (final d in cols) u(d)],
            [for (final s in rowP) _handV(s)],
            colP: cols,
            rowP: rowP,
          ),
        );
      }

      // ---- the palm, to the knuckles.
      final t = plan.thin;
      final palm = <_Ring>[
        (
          ox: -0.05 * len,
          oy: 0.017 * k,
          ix: -0.05 * len,
          iy: -0.017 * k,
          hz: 0.021 * k,
        ),
        (
          ox: 0.18 * len,
          oy: 0.026 * k * t,
          ix: 0.18 * len,
          // (A tight fist's fingertips lie on the heel of the palm; a
          // hand round a bar leaves it room.)
          iy:
              (hold == null
                  ? -0.024
                  : hold == 0
                  ? -0.036
                  : -0.019) *
              k *
              t,
          hz: 0.039 * k * plan.wide,
        ),
      ];
      final _Ring knuckle;
      if (hold != null) {
        final (ox, oy) = round(8, rOut);
        final (ix, iy) = round(8, rIn);
        knuckle = (ox: ox, oy: oy, ix: ix, iy: iy, hz: wide);
      } else {
        knuckle = (
          ox: plan.palmEnd * len,
          oy: 0.027 * k * t,
          ix: plan.palmEnd * len,
          iy: -0.027 * k * t,
          hz: wide,
        );
      }

      // A piece's rings from the knuckles on.
      List<_Ring> fingerRings(_Fingers fg) {
        final wrap = fg.wrap;
        if (wrap != null) {
          return [
            for (final (j, deg) in wrap.indexed)
              () {
                final (ox, oy) = round(deg, rOut * (fg.radii?[j] ?? 1));
                final (ix, iy) = round(deg, rIn);
                return (
                  ox: ox,
                  oy: oy,
                  ix: ix,
                  iy: iy,
                  hz: wide * (1 - 0.03 * j),
                );
              }(),
          ];
        }
        // Bent: along the fingers' backs.
        final rings = <_Ring>[];
        var x = knuckle.ox, y = knuckle.oy;
        final thick0 = math.sqrt(
          (knuckle.ox - knuckle.ix) * (knuckle.ox - knuckle.ix) +
              (knuckle.oy - knuckle.iy) * (knuckle.oy - knuckle.iy),
        );
        var dir = math.atan2(knuckle.ox - knuckle.ix, knuckle.oy - knuckle.iy);
        final bends = [for (final b in fg.bends) b * math.pi / 180];
        for (var j = 0; j <= 3; j++) {
          final half = j < 3 ? bends[j] / 2 : 0.0;
          final phi = dir + half;
          final th =
              math.min(thick0, 0.054 * k * t) *
              const [1.0, 0.78, 0.63, 0.5][j] *
              fg.thick /
              math.max(math.cos(half), 0.8);
          rings.add((
            ox: x,
            oy: y,
            ix: x - math.sin(phi) * th,
            iy: y - math.cos(phi) * th,
            hz: wide * (1 - 0.04 * j),
          ));
          if (j < 3) {
            dir += bends[j];
            x += fg.lens[j] * len * math.cos(dir);
            y -= fg.lens[j] * len * math.sin(dir);
          }
        }
        // (Straight: no rings at its joints.)
        if (bends[1].abs() < 0.1 && bends[2].abs() < 0.1) {
          return [rings.first, rings.last];
        }
        return rings;
      }

      List<double> spread(int n) => [
        for (var j = 0; j < n; j++) 0.47 + 0.51 * j / (n - 1),
      ];

      final only = plan.fingers.length == 1 ? plan.fingers.single : null;
      if (only != null && only.i0 == 0 && only.i1 == 3 && only.yaw == 0) {
        // One closed shape, wrist to fingertips.
        final rings = fingerRings(only);
        tube(
          [...palm, ...rings],
          [-0.05, 0.18, ...spread(rings.length)],
          0,
          3,
          thumbSide: true,
          leanFrom: 2,
        );
      } else {
        tube(
          [
            ...palm,
            knuckle,
            (
              ox: knuckle.ox + 0.004,
              oy: _lerp(knuckle.oy, knuckle.iy, 0.3),
              ix: knuckle.ix + 0.004,
              iy: _lerp(knuckle.oy, knuckle.iy, 0.7),
              hz: wide * 0.9,
            ),
          ],
          [-0.05, 0.18, 0.47, 0.5],
          0,
          3,
          thumbSide: true,
        );
        for (final fg in plan.fingers) {
          final rings = fingerRings(fg);
          tube(rings, spread(rings.length), fg.i0, fg.i1, yaw: fg.yaw);
        }
      }

      // ---- the thumb.
      final th = plan.thumb;
      if (th != null) {
        final thick = 0.027 * k * t;
        final d1 = _unit(th.dir);
        final bend = th.bend * math.pi / 180;
        final d2 = _unit(
          _add(
            _mul(d1, math.cos(bend)),
            _mul(_unit(th.toward), math.sin(bend)),
          ),
        );
        // (It starts inside the palm, so no gap shows at its root.)
        final start = _add((
          th.base.$1 * len,
          -0.004 * k + th.base.$2 * thick * 0.6,
          th.base.$3 * 0.036 * k * plan.wide,
        ), _mul(d1, -0.006));
        final l = th.len * len;
        final mid = _add(start, _mul(d1, l * 0.5));
        final end = _add(mid, _mul(d2, l * 0.5));
        final grid = <List<int>>[];
        for (final (p, d, r) in [
          (start, d1, 0.014),
          (mid, _unit(_add(d1, d2)), 0.0125),
          (end, d2, 0.0105),
        ]) {
          var side = _cross(d, (0.0, 1.0, 0.0));
          if (_len(side) < 0.2) side = _cross(d, (1.0, 0.0, 0.0));
          side = _unit(side);
          final up = _unit(_cross(side, d));
          final rr = r * k * th.thick;
          int corner(double su, double sw) =>
              c(_add(p, _add(_mul(up, su * rr * 0.85), _mul(side, sw * rr))));
          final c0 = corner(-1, -1), c1 = corner(-1, 1);
          final c2 = corner(1, 1), c3 = corner(1, -1);
          grid.add([c0, c1, c2, c3, c0]);
        }
        final tip = c(_add(end, _mul(d2, 0.006)));
        grid.add([for (var j = 0; j < 5; j++) tip]);
        const cols = <double>[332, 344, 358, 368, 372];
        const rowS = <double>[0.1, 0.33, 0.52, 0.57];
        out.add(
          PSheet(
            'hand',
            PAtlas.hand,
            grid.length,
            5,
            [for (final r in grid) ...r],
            [for (final d in cols) u(d)],
            [for (final s in rowS) _handV(s)],
            colP: cols,
            rowP: rowS,
          ),
        );
      }

      handSheets[shape.name] = [
        ...out,
        for (final s in out)
          PSheet(
            s.name,
            s.rect,
            s.rows,
            s.cols,
            [for (final id in s.ids) _twin(id)],
            s.us,
            s.vs,
            colP: s.colP,
            rowP: s.rowP,
            twin: true,
          ),
      ];
    }
  }
}
