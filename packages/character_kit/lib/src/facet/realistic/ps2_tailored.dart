// A tie, and braces: pieces of their own over whatever is worn, as the
// scarves and the belts are. Nothing they lie on is changed for them, but
// that a shirt goes into the trousers under braces.
part of 'ps2_shape.dart';

/// A tie round the collar, down to the waist. Without a collar its loop
/// shows, lying round the neck. In an open jacket or a V neck it goes in
/// where that closes.
class LowTieCut extends LowGearCut {
  const LowTieCut({this.wide = 0.05, this.bow = false});

  /// Tied in a bow in place of hanging down.
  final bool bow;

  /// How wide it is at its widest (metres on her figure).
  final double wide;

  @override
  void build(Ps2Model m) => m._tie(this);
}

/// Braces: two straps up over the shoulders, joined behind on a patch, one
/// down from there, each held by a clip.
class LowBracesCut extends LowGearCut {
  const LowBracesCut({this.wide = 0.03, this.out = 0.078});

  /// How wide a strap is, how far out it runs.
  final double wide, out;

  @override
  void build(Ps2Model m) => m._braces(this);
}

extension Ps2Tailored on Ps2Model {
  /// Whether braces hold its trousers up: what hangs over the hips goes in
  /// at the waist then, as inside dungarees.
  bool get braced =>
      wear.at(PartSlot.waist)?.cut is LowBracesCut &&
      (wear.skirt != null || !bottom.bare);

  // Half as wide as the top is open at the height [y], so that something
  // worn in it shows (null: it is shut, and that goes over it).
  double? _openAt(double y) {
    final v = (y - f.chestY) / (f.shoulderY - f.chestY) * 0.149;
    final cut = top.shape;
    if (cut != null && cut.gap.isNotEmpty) {
      return y > f.shoulderY ? 0.056 : cut.open(v);
    }
    final vee = switch (wear.at(PartSlot.top)?.paint) {
      LowTopPaint(:final look?) => look.vee,
      _ => null,
    };
    if (vee == null) return null;
    final t = ((v - vee) / (0.19 - vee)).clamp(0.0, 1.0);
    return 0.062 * math.pow(t, 0.8);
  }

  void _tie(LowTieCut cut) {
    final s = _size, on = _under();
    final shape = top.shape;
    if (shape == null || shape.neck != LowNeck.collar) {
      _necklace(const [
        LowChain(
          LowLinks.ribbon,
          wide: 0.062,
          drop: 0.05,
          sag: 1.5,
          thick: .008,
        ),
      ]);
    }
    if (cut.bow) return _bowTie(on);
    final y0 = f.neckY - 0.046 * s, y1 = y0 - 0.018 * s;
    // (Down to the waist, or to where what it is worn in closes over it.)
    var y2 = _waistTop - 0.012 * s;
    for (var y = y1; y > y2; y -= 0.004 * s) {
      if ((_openAt(y) ?? 1) < 0.011) y2 = y;
    }
    const us = [-1.0, 0.0, 1.0];
    const steps = 10;
    final rows = <List<int>>[], vs = <double>[];
    double? last, lastY;
    (V3, V3, RCorner)? meet(double x, double y) =>
        _meet(on, (x, y, 0.8), (0, 0, -1));
    for (var i = 0; i <= steps; i++) {
      final v = i / steps, y = _lerp(y1, y2, v);
      var half = cut.wide / 2 * s * _lerp(0.42, 1, rSmooth(0, 0.85, v));
      final open = _openAt(y);
      if (open != null) half = math.min(half, (open - 0.009) * s);
      if (half < 0.0015 * s) break;
      // (Flat across, as far out as what it lies on is anywhere under it;
      // from her chest it hangs on down.)
      (V3, V3, RCorner)? mid;
      var z = -9.0;
      for (final k in const [0.0, 0.35, 0.7]) {
        for (final u in us) {
          final hit = meet(u * half, y - k * (y1 - y2) / steps);
          if (hit == null) continue;
          if (u == 0 && k == 0) mid = hit;
          z = math.max(z, hit.$1.$3);
        }
      }
      if (mid == null) break;
      z += 0.005 * s;
      if (last != null) z = math.max(z, last - 0.5 * (lastY! - y));
      last = z;
      lastY = y;
      rows.add([
        for (final u in us)
          _like(mid.$3, (u * half, y, z + (u == 0 ? 0.004 * s : 0))),
      ]);
      vs.add(v);
    }
    if (rows.length > 2) {
      _sheet(
        'tie',
        TieAtlas.blade,
        rows,
        colP: us,
        rowP: vs,
        us: const [0, 0.5, 1],
        into: gearSheets,
      ).built = true;
    }
    final hold = meet(0, y0 - 0.014 * s);
    if (hold == null) return;
    final z = hold.$1.$3;
    _sheet(
      'tieKnot',
      TieAtlas.knot,
      [
        for (final (v, w, o) in const [
          (0.0, 0.8, 0.1),
          (0.14, 1.0, 1.0),
          (0.82, 0.68, 1.0),
          (1.0, 0.56, 0.4), //
        ])
          [
            for (final (u, d) in const [
              (-1.0, -0.2), (-0.55, 1.0), (0.55, 1.0), (1.0, -0.2), //
            ])
              _like(hold.$3, (
                u * w * 0.0175 * s,
                y0 - v * 0.032 * s,
                z + 0.002 + o * math.max(d, 0) * 0.012 * s,
              )),
          ],
      ],
      colP: const [-1, -0.55, 0.55, 1],
      rowP: const [0, 0.14, 0.82, 1],
      into: gearSheets,
    ).built = true;
  }

  void _bowTie(List<(int, int, int)> on) {
    final s = _size, y0 = f.neckY - 0.052 * s;
    final mid = _meet(on, (0, y0, 0.8), (0, 0, -1));
    if (mid == null) return;
    // (As far out as what it lies on is behind any of it.)
    var z = mid.$1.$3;
    for (final x in const [-0.03, 0.03]) {
      for (final y in const [-0.018, 0.0, 0.018]) {
        final hit = _meet(on, (x * s, y0 + y * s, 0.8), (0, 0, -1));
        if (hit != null) z = math.max(z, hit.$1.$3);
      }
    }
    z += 0.004 * s;
    const us = [-1.0, -0.62, -0.1, 0.1, 0.62, 1.0];
    V3 at(double u, double v) {
      final a = u.abs();
      final high = a < 0.2 ? 0.007 : (a < 0.8 ? 0.0195 : 0.023);
      final out =
          (a < 0.2 ? 0.003 : (a < 0.8 ? 0.011 : 0.002)) + (v == 0 ? 0.004 : 0);
      return (u * 0.056 * s, y0 + v * high * s, z + out * s);
    }

    _sheet(
      'tieBow',
      TieAtlas.bow,
      [
        for (final v in const [1.0, 0.0, -1.0])
          [for (final u in us) _like(mid.$3, at(u, v))],
      ],
      colP: us,
      rowP: const [-1, 0, 1],
      into: gearSheets,
    ).built = true;
    _sheet(
      'tieKnot',
      TieAtlas.knot,
      [
        for (final (v, o) in const [
          (1.0, 0.3),
          (0.6, 1.0),
          (-0.6, 1.0),
          (-1.0, 0.3),
        ])
          [
            for (final (u, d) in const [
              (-1.0, 0.0), (-0.55, 1.0), (0.55, 1.0), (1.0, 0.0), //
            ])
              _like(mid.$3, (
                u * 0.0105 * s,
                y0 + v * 0.0115 * s,
                z + (0.004 + 0.009 * o * d) * s,
              )),
          ],
      ],
      colP: const [-1, -0.55, 0.55, 1],
      rowP: const [0, 0.2, 0.8, 1],
      into: gearSheets,
    ).built = true;
  }

  void _braces(LowBracesCut cut) {
    // (Nothing round the hips: nothing to hold up.)
    if (!braced) return;
    final s = _size, on = _under(), zc = f.neck.$5 * f.headH;
    final web = cut.wide / 2 * s, x0 = cut.out * s;
    final y0 = _waistTop - 0.012 * s;
    final join = f.chestY - 0.01 * s;
    const off = 0.0045;
    (V3, V3, RCorner)? front(double x, double y) =>
        _meet(on, (x, y, 0.8), (0, 0, -1));
    (V3, V3, RCorner)? back(double x, double y) =>
        _meet(on, (x, y, -0.8), (0, 0, 1));
    void clip((V3, V3, RCorner) at) {
      final face = _unit((at.$2.$1, 0, at.$2.$3));
      final side = _unit(_cross((0, 1, 0), face));
      V3 to(double u, double v) => _add(
        _add(at.$1, _mul(face, 0.009 * s)),
        _add(_mul(side, u * web * 1.12), (0, v * 0.021 * s, 0)),
      );
      _sheet(
        'braceClip',
        WAtlas.ring,
        [
          [_like(at.$3, to(-1, 1)), _like(at.$3, to(1, 1))],
          [_like(at.$3, to(-1, -1)), _like(at.$3, to(1, -1))],
        ],
        colP: const [-1, 1],
        rowP: const [-1, 1],
        into: gearSheets,
      ).built = true;
    }

    void strap(List<(V3, V3, RCorner)> line, PRect rect, String name) {
      if (line.length < 2) return;
      var pts = _pulled([
        for (final p in line) (_add(p.$1, _mul(p.$2, off)), p.$2, p.$3),
      ]);
      // (Over what stands out between two of its places, never through it.)
      for (var pass = 0; pass < 2; pass++) {
        final more = [pts.first];
        for (var i = 1; i < pts.length; i++) {
          final a = pts[i - 1], b = pts[i];
          final n = _unit(_add(a.$2, b.$2));
          var most = 0.001;
          (V3, V3, RCorner)? there;
          for (final k in const [0.5, 0.3, 0.7]) {
            final mid = _add(_mul(a.$1, 1 - k), _mul(b.$1, k));
            final hit = _meet(on, _add(mid, _mul(n, 0.06)), _mul(n, -1));
            if (hit == null) continue;
            final up = _dot(_sub(hit.$1, mid), n) + off;
            if (up <= most || up > 0.03) continue;
            most = up;
            there = (_add(mid, _mul(n, up)), n, hit.$3);
          }
          if (there != null) more.add(there);
          more.add(b);
        }
        pts = more;
      }
      _webbing(pts, web, name, rect);
    }

    final open = top.shape?.gap.isNotEmpty ?? false;
    for (final side in const [1.0, -1.0]) {
      // (Out to the shoulder's middle, clear of a collar.)
      double out(double v) => (x0 + 0.02 * s * v) * side;
      final up = <(V3, V3, RCorner)>[];
      const steps = 10;
      (V3, V3, RCorner)? over(double z) =>
          _meet(on, (out(1), f.neckY + 0.1, zc + z * s), (0, -1, 0));
      final tip = over(0);
      if (tip == null) return;
      for (var i = 0; i < steps; i++) {
        final v = i / (steps - 1);
        final y = _lerp(y0, tip.$1.$2 - 0.034 * s, v);
        // (Under an open jacket: only what its opening shows.)
        if (open && out(v).abs() + web > (_openAt(y)! - 0.012) * s) continue;
        if (front(out(v), y) case final hit?) up.add(hit);
      }
      if (open) {
        strap(up, WAtlas.belt, 'brace');
        if (up.length > 2 && up.first.$1.$2 < y0 + 0.02) clip(up.first);
        continue;
      }
      // (Over the top, then in to the patch between the shoulder blades.)
      for (final z in const [0.026, 0.0, -0.026]) {
        final hit = over(z);
        if (hit != null && hit.$1.$2 > up.last.$1.$2) up.add(hit);
      }
      const down = 6;
      for (var i = 1; i <= down; i++) {
        final t = i / down;
        final y = _lerp(tip.$1.$2 - 0.03 * s, join, t);
        if (back(out(1) * (1 - 0.92 * math.pow(t, 1.3)), y) case final hit?) {
          up.add(hit);
        }
      }
      strap(up, WAtlas.belt, 'brace');
      clip(up.first);
    }
    if (open) return;
    final low = [for (var i = 0; i <= 6; i++) ?back(0, _lerp(join, y0, i / 6))];
    strap(low, WAtlas.swag(3), 'braceBack');
    if (low.isNotEmpty) clip(low.last);
    final patch = [
      for (final v in const [-1.0, 0.0, 1.0])
        [
          for (final u in const [1.0, 0.0, -1.0])
            () {
              final w = v == 0 ? 1.0 : 0.62;
              final hit = back(u * w * web * 1.5, join - v * 0.03 * s);
              return hit == null
                  ? null
                  : _like(hit.$3, _add(hit.$1, _mul(hit.$2, off + 0.0035)));
            }(),
        ],
    ];
    if (patch.any((r) => r.contains(null))) return;
    _sheet(
      'bracePatch',
      WAtlas.buckle,
      [
        for (final r in patch) [for (final c in r) c!],
      ],
      colP: const [1, 0, -1],
      rowP: const [-1, 0, 1],
      into: gearSheets,
    ).built = true;
  }
}

abstract final class TieAtlas {
  // (The loop round the neck is `WAtlas.chain(0)`.)
  static const blade = PRect(0, 32, 96, 480);
  static const knot = PRect(128, 32, 96, 96);
  static const bow = PRect(240, 32, 256, 112);
}
