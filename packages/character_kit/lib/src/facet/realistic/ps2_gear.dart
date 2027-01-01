// Jewellery and other small things worn over the clothes: chains that lie
// on whatever is worn under them, pendants, earrings, cuffs and bands.
// Pieces of their own on one picture ([WAtlas]); each corner goes with
// the skin or cloth it lies on, so it moves as that does.
part of 'ps2_shape.dart';

/// How a chain, cord or string of beads is made.
enum LowLinks {
  ball,
  curb,
  cable,
  cord,
  beads,
  spaced,
  ribbon,

  /// A leather band: pyramids on it; long spikes standing from it; bare.
  studs,
  spikes,
  strap,
}

/// What hangs on it.
enum LowPendant {
  none,
  tag,
  cross,
  bigCross,
  flower,
  orchid,
  drop,
  tail,
  ring,
  padlock,
  key,
}

/// One chain. Lengths are metres on the figure the clothes were drawn on.
class LowChain {
  const LowChain(
    this.links, {
    this.wide = 0.07,
    this.drop = 0.12,
    this.sag = 2.2,
    this.thick = 0.003,
    this.pendant = LowPendant.none,
    this.size = (0.02, 0.03),
    this.second = false,
  });

  /// Close round the neck, [up] over its foot.
  const LowChain.choker(
    this.links, {
    double up = 0.03,
    this.thick = 0.005,
    this.pendant = LowPendant.none,
    this.size = (0.012, 0.018),
    this.second = false,
  }) : wide = 0,
       drop = up,
       sag = 0;

  final LowLinks links;

  /// How far out it lies at the neck's sides, how low it hangs in front,
  /// and its line there (1: a V, more: a U).
  final double wide, drop, sag;

  /// Half how wide it is.
  final double thick;
  final LowPendant pendant;
  final (double, double) size;

  /// In the necklace's second colour.
  final bool second;
  bool get choker => sag == 0;
}

/// Something worn that is a piece of its own over the clothes.
abstract class LowGearCut extends LowCut {
  const LowGearCut();
  void build(Ps2Model m);
}

class LowNecklaceCut extends LowGearCut {
  const LowNecklaceCut(this.chains);
  final List<LowChain> chains;

  @override
  void build(Ps2Model m) => m._necklace(chains);
}

enum LowEarring { bolt, hoop }

class LowEarCut extends LowGearCut {
  const LowEarCut(this.kind);
  final LowEarring kind;

  @override
  void build(Ps2Model m) => m._earrings(kind);
}

/// One band round a forearm: from [from] to [to] along it (1 the elbow, 2
/// the wrist), standing [off] it.
class LowBand {
  const LowBand(
    this.from,
    this.to, {
    this.off = 0.0025,
    this.round = false,
    this.left = true,
    this.right = true,
  });
  final double from, to, off;

  /// A bangle: round, and a little loose.
  final bool round;
  final bool left, right;
}

class LowCuffCut extends LowGearCut {
  const LowCuffCut(this.bands, {this.spikes = false, this.tied = false});
  final List<LowBand> bands;

  /// Rows of spikes on it; or a knot with two ends.
  final bool spikes, tied;

  @override
  void build(Ps2Model m) => m._cuffs(this);
}

/// The pieces of that picture (texels of [HAtlas.size]).
abstract final class WAtlas {
  static PRect chain(int i) => PRect(0, 24.0 * i, 512, 24);
  static PRect pendant(int i) => PRect(96.0 * i, 72, 96, 96);
  static const ear = PRect(288, 72, 96, 96);
  static const tail = PRect(384, 72, 128, 96);
  static PRect band(int i) => PRect(0, 168 + 24.0 * i, 512, 24);
  static const sleeve = PRect(0, 168, 512, 88);
  static const belt = PRect(0, 256, 512, 56);
  static const buckle = PRect(0, 312, 96, 56);
  // (One thing is worn at the waist at a time: these are where a belt's
  // buckle and chains are.)
  static const shirt = PRect(0, 256, 384, 208);
  static const roll = PRect(0, 464, 512, 48);
  static PRect tiedSleeve(int i) => PRect(384 + 48.0 * i, 256, 48, 208);
  static const knot = PRect(480, 256, 32, 64);
  static const pouch = PRect(0, 312, 320, 160);
  static const ring = PRect(96, 312, 40, 40);
  static PRect swag(int i) => PRect(0, 368 + 24.0 * i, 512, 24);
}

extension Ps2Gear on Ps2Model {
  // The trunk and the neck, as triangles of corners: what lies on them.
  List<(int, int, int)> _under({bool neck = false, bool legs = false}) {
    final at = [for (final c in corners) c.at];
    return [
      for (final s in sheets)
        if ((legs && s.name == 'leg' && !s.twin) ||
            s.name == 'neck' ||
            s.name == (neck ? 'head' : 'trunk'))
          for (final t = triangles(s, at); t.isNotEmpty; t.removeRange(0, 3))
            (s.ids[t[0]], s.ids[t[1]], s.ids[t[2]]),
    ];
  }

  // Where [from] first meets [on] going [way]: there, which way it faces,
  // and what a corner there goes with.
  (V3, V3, RCorner)? _meet(List<(int, int, int)> on, V3 from, V3 way) {
    double? best;
    (V3, V3, RCorner)? out;
    for (final (i, j, l) in on) {
      final a = corners[i], b = corners[j], c = corners[l];
      final e1 = _sub(b.at, a.at), e2 = _sub(c.at, a.at);
      final p = _cross(way, e2), d = _dot(e1, p);
      if (d.abs() < 1e-14) continue;
      final s = _sub(from, a.at), u = _dot(s, p) / d;
      if (u < -1e-6 || u > 1 + 1e-6) continue;
      final q = _cross(s, e1), v = _dot(way, q) / d;
      if (v < -1e-6 || u + v > 1 + 1e-6) continue;
      final t = _dot(e2, q) / d;
      if (t <= 0 || (best != null && t >= best)) continue;
      best = t;
      final w = 1 - u - v;
      double mix(double Function(RCorner c) f) =>
          f(a) * w + f(b) * u + f(c) * v;
      final weight = <int, double>{};
      for (final (c, k) in [(a, w), (b, u), (c, v)]) {
        for (final e in c.weight.entries) {
          weight[e.key] = (weight[e.key] ?? 0) + e.value * k;
        }
      }
      weight.removeWhere((_, k) => k < 0.004);
      final sum = weight.values.reduce((a, b) => a + b);
      weight.updateAll((_, k) => k / sum);
      var n = _unit(_cross(e1, e2));
      if (_dot(n, way) > 0) n = _mul(n, -1);
      out = (
        _add(from, _mul(way, t)),
        n,
        RCorner((0, 0, 0), weight)
          ..head = mix((c) => c.head)
          ..arm = mix((c) => c.arm)
          ..leg = mix((c) => c.leg)
          ..side = a.side,
      );
    }
    return out;
  }

  // (None on the far side of the neck, seen from within.)
  (V3, V3, RCorner)? _near((V3, V3, RCorner)? hit, V3 from) =>
      hit == null || _len(_sub(hit.$1, from)) > 0.4 ? null : hit;

  int _like(RCorner c, V3 at) =>
      _c(at, c.weight, head: c.head, arm: c.arm, leg: c.leg, side: c.side);

  void _necklace(List<LowChain> chains) {
    final all = _under(), throat = _under(neck: true), s = _size, k = f.headH;
    final nk = f.neckY, zc = f.neck.$5 * k;
    final nw = f.neck.$1 * k, nd = f.neck.$3 * k;
    for (final (i, ch) in chains.indexed) {
      final off = 0.004 + 0.0015 * i;
      final on = ch.choker ? throat : all;
      var line = <(V3, V3, RCorner)>[];
      void add((V3, V3, RCorner)? p) {
        if (p != null) line.add((_add(p.$1, _mul(p.$2, off)), p.$2, p.$3));
      }

      V3? end;
      if (ch.choker) {
        const cols = 20;
        for (var j = 0; j < cols; j++) {
          // (From behind, round by the figure's left.)
          final a = (180 - 360 * j / cols) * math.pi / 180;
          final way = (-math.sin(a), 0.0, -math.cos(a));
          // (A little lower in front, as the neck leans.)
          final y = nk + ch.drop * s - 0.012 * math.cos(a);
          final from = (-way.$1 * 0.4, y, zc - way.$3 * 0.4);
          add(_near(_meet(on, from, way), from));
        }
      } else {
        final w = math.max(nw + 0.012, ch.wide * s);
        (V3, V3, RCorner)? top(double deg) {
          final a = deg * math.pi / 180;
          final hit = _meet(
            on,
            (w * math.sin(a), nk + 0.07, zc + (nd + 0.012) * math.cos(a)),
            (0, -1, 0),
          );
          if (hit != null && hit.$1.$2 < nk + 0.018) return hit;
          // (A collar or a hood stands there: under it, on the neck.)
          final way = (-math.sin(a), 0.0, -math.cos(a));
          final from = (-way.$1 * 0.4, nk + 0.012, zc - way.$3 * 0.4);
          final skin = _near(_meet(throat, from, way), from);
          if (skin == null) return hit;
          // (Out of sight there: never seen through the collar's cloth.)
          return (_add(skin.$1, _mul(skin.$2, -0.022)), skin.$2, skin.$3);
        }

        for (final d in const [180.0, 157.0, 134.0, 112.0]) {
          add(top(d));
        }
        final left = top(90), right = top(-90);
        if (left == null || right == null) continue;
        add(left);
        // In front: down to its lowest and up again. It hangs straight
        // down past what stands out over it.
        const half = 9;
        final low = nk - ch.drop * s;
        List<(V3, V3, RCorner)> down(double side, double y0) {
          final out = <(V3, V3, RCorner)>[];
          double? z, last;
          for (var j = 1; j <= half; j++) {
            final t = 1 - j / half;
            final y = low + (y0 - 0.004 - low) * math.pow(t, ch.sag);
            final hit = _meet(on, (side * w * t, y, 1), (0, 0, -1));
            if (hit == null) continue;
            var at = hit.$1;
            if (z != null) {
              final least = z - 0.45 * (last! - y);
              if (at.$3 < least) at = (at.$1, y, least);
            }
            z = at.$3;
            last = y;
            out.add((at, hit.$2, hit.$3));
          }
          return out;
        }

        final l = down(1, left.$1.$2), r = down(-1, right.$1.$2);
        l.forEach(add);
        end = line.last.$1;
        r.reversed.skip(1).forEach(add);
        add(right);
        for (final d in const [-112.0, -134.0, -157.0]) {
          add(top(d));
        }
      }
      if (line.length < 8) continue;
      // Between those places it goes over what stands out there (a
      // shoulder's top, a collar), never through it.
      for (var pass = 0; pass < 2; pass++) {
        final more = <(V3, V3, RCorner)>[];
        for (var j = 0; j < line.length; j++) {
          final a = line[j], b = line[(j + 1) % line.length];
          more.add(a);
          final gap = _len(_sub(b.$1, a.$1));
          if (ch.choker || gap < 0.016) continue;
          // (Behind, it stays under a hood or a collar.)
          if (a.$1.$3 + b.$1.$3 < 2 * zc) continue;
          final n = _unit(_add(a.$2, b.$2));
          var most = 0.0015;
          (V3, V3, RCorner)? there;
          for (final k in const [0.5, 0.25, 0.75]) {
            final mid = _add(_mul(a.$1, 1 - k), _mul(b.$1, k));
            final hit = _meet(on, _add(mid, _mul(n, 0.07)), _mul(n, -1));
            if (hit == null) continue;
            final over = _dot(_sub(hit.$1, mid), n) + off;
            // (More than that: it comes out from under a collar.)
            if (over <= most || over > 0.02 && mid.$2 > nk - 0.035) continue;
            most = over;
            there = (_add(mid, _mul(n, over)), n, hit.$3);
          }
          if (there != null) more.add(there);
        }
        line = more;
      }
      final n = line.length;
      if (ch.choker) {
        // (Its middle in front, wherever its corners are.)
        end = line[n ~/ 2].$1;
        for (var j = 0; j < n; j++) {
          final a = line[j].$1, b = line[(j + 1) % n].$1;
          if (a.$3 < zc || b.$3 < zc || a.$1 * b.$1 > 0) continue;
          final gap = (a.$1 - b.$1).abs();
          final k = gap < 1e-6 ? 0.0 : a.$1.abs() / gap;
          end = _add(_mul(a, 1 - k), _mul(b, k));
          break;
        }
      }
      // (What is behind the neck needs less of the picture.)
      final room = <double>[0];
      final along = <double>[0];
      for (var j = 1; j <= n; j++) {
        final step = _len(_sub(line[j % n].$1, line[j - 1].$1));
        along.add(along.last + step);
        room.add(room.last + step * (line[j % n].$1.$3 < zc ? 0.35 : 1));
      }
      final up = <int>[], down = <int>[];
      for (var j = 0; j < n; j++) {
        final before = line[(j + n - 1) % n], after = line[(j + 1) % n];
        final face = _unit(
          _add(line[j].$2, _mul(_add(before.$2, after.$2), 0.5)),
        );
        final run = _unit(_sub(after.$1, before.$1));
        final across = _mul(_unit(_cross(run, face)), ch.thick * s);
        // (Beads and links lie half in the cloth: their edges a little
        // nearer to it than their middles.)
        up.add(_like(line[j].$3, _sub(line[j].$1, across)));
        down.add(_like(line[j].$3, _add(line[j].$1, across)));
      }
      _sheet(
        'chain$i',
        WAtlas.chain(i),
        [
          [...up, up.first],
          [...down, down.first],
        ],
        colP: along,
        rowP: const [-1, 1],
        us: [for (final a in room) a / room.last],
        into: gearSheets,
      ).built = true;
      if (ch.pendant != LowPendant.none && end != null) {
        // (An orchid is pinned on the ribbon itself, over what is under it.)
        final pinned = ch.pendant == LowPendant.orchid;
        final up = pinned ? 0.32 * ch.size.$2 * s : 0.0;
        // (Nor is there cloth behind everything on a close one.)
        final bare = _meet(on, (end.$1, end.$2, 1), (0, 0, -1)) == null;
        _hangs(ch, i, pinned || bare ? [...on, ...all] : on, (
          end.$1,
          end.$2 + up,
          end.$3 + (pinned ? 0.006 : 0),
        ), off);
      }
    }
  }

  // What hangs at a chain's lowest place: a flat piece a little raised
  // along its middle, its outline cut in the picture.
  void _hangs(
    LowChain ch,
    int i,
    List<(int, int, int)> on,
    V3 end,
    double off,
  ) {
    final (w, h) = (ch.size.$1 * _size, ch.size.$2 * _size);
    final grid = <List<int>>[];
    final from = _meet(on, (end.$1, end.$2, 1), (0, 0, -1));
    var z = end.$3, last = end.$2;
    for (final v in const [0.0, 0.5, 1.0]) {
      final y = end.$2 + 0.003 - v * h;
      var most = z - 0.45 * (last - y).abs();
      for (final x in [-w / 2, 0.0, w / 2]) {
        final hit = _meet(on, (end.$1 + x, y, 1), (0, 0, -1));
        if (hit != null) most = math.max(most, hit.$1.$3 + off);
      }
      z = most;
      last = y;
      grid.add([
        for (final u in const [-0.5, 0.0, 0.5])
          _like(from!.$3, (end.$1 + u * w, y, z + (u == 0 ? 0.005 : 0.002))),
      ]);
    }
    _sheet(
      'pendant$i',
      WAtlas.pendant(i),
      grid,
      colP: const [-1, 0, 1],
      rowP: const [0, 0.5, 1],
      into: gearSheets,
    ).built = true;
  }

  void _earrings(LowEarring kind) {
    final s = _size;
    final lobe = _earAt(-0.055, 0.312, 0.016);
    for (final side in const [1, -1]) {
      final first = corners.length, sheet = gearSheets.length;
      int c(V3 p) => _c(
        (p.$1 * side, p.$2, p.$3),
        const {FJ.head: 1},
        head: 1,
        side: side,
      );
      switch (kind) {
        case LowEarring.bolt:
          // (Turned to be seen from in front and from the side.)
          const turn = 40 * math.pi / 180;
          final w = 0.03 * s, h = 0.082 * s;
          final cols = side > 0 ? const [-0.5, 0.5] : const [0.5, -0.5];
          _sheet(
            'ear',
            WAtlas.ear,
            [
              for (final v in const [0.0, 1.0])
                [
                  for (final u in cols)
                    c((
                      lobe.$1 + 0.008 + u * w * math.cos(turn),
                      lobe.$2 + 0.002 - v * h,
                      lobe.$3 - u * w * math.sin(turn),
                    )),
                ],
            ],
            colP: [for (final u in cols) u * 2],
            rowP: const [0, 1],
            us: [for (final u in cols) u + 0.5],
            into: gearSheets,
          ).built = true;
        case LowEarring.hoop:
          const n = 12, turn = 32 * math.pi / 180;
          final r = 0.021 * s, t = 0.0042 * s;
          final out = (math.sin(turn), 0.0, math.cos(turn));
          final across = (math.cos(turn), 0.0, -math.sin(turn));
          final mid = (lobe.$1 + 0.01, lobe.$2 - r + 0.004, lobe.$3);
          final grid = <List<int>>[];
          for (var j = 0; j < n; j++) {
            final a = 2 * math.pi * j / n;
            final way = _add(_mul(out, math.sin(a)), (0.0, math.cos(a), 0.0));
            final row = [
              for (var q = 0; q < 4; q++)
                () {
                  final b = math.pi / 2 * q + math.pi / 4;
                  return c(
                    _add(
                      _add(mid, _mul(way, r + t * math.cos(b))),
                      _mul(across, t * 1.2 * math.sin(b)),
                    ),
                  );
                }(),
            ];
            grid.add(row..add(row.first));
          }
          grid.add(grid.first);
          _sheet(
            'ear',
            WAtlas.ear,
            grid,
            colP: const [0, 1, 2, 3, 4],
            rowP: [for (var j = 0; j <= n; j++) j / n],
            into: gearSheets,
          );
      }
      _underHair(gearSheets.sublist(sheet), first, side, lobe);
    }
  }

  /// An earring under hair that hangs over the ear ([hung]: its sheets, all
  /// its corners from [first] on): it hangs flat between the neck and the
  /// hair, where it would stand out through it in pieces.
  void _underHair(List<PSheet> hung, int first, int side, V3 lobe) {
    // The faces of [over] on this side, near the earring.
    List<(V3, V3, V3)> near(Iterable<PSheet> over) {
      final at = [for (final c in corners) c.at];
      final low = lobe.$2 - 0.12 * _size, high = lobe.$2 + 0.02 * _size;
      return [
        for (final s in over)
          for (final t in [triangles(s, at)])
            for (var i = 0; i < t.length; i += 3)
              if ((at[s.ids[t[i]]], at[s.ids[t[i + 1]]], at[s.ids[t[i + 2]]])
                  case final w
                  when (w.$1.$1 + w.$2.$1 + w.$3.$1) * side > 0 &&
                      math.min(w.$1.$2, math.min(w.$2.$2, w.$3.$2)) < high &&
                      math.max(w.$1.$2, math.max(w.$2.$2, w.$3.$2)) > low)
                w,
      ];
    }

    // How far out they stand at a height and depth.
    double? out(List<(V3, V3, V3)> over, double y, double z) {
      double? x;
      for (final (p, q, r) in over) {
        final area =
            (q.$2 - p.$2) * (r.$3 - p.$3) - (r.$2 - p.$2) * (q.$3 - p.$3);
        if (area.abs() < 1e-12) continue;
        final u = ((q.$2 - y) * (r.$3 - z) - (r.$2 - y) * (q.$3 - z)) / area;
        final v = ((r.$2 - y) * (p.$3 - z) - (p.$2 - y) * (r.$3 - z)) / area;
        if (u < 0 || v < 0 || u + v > 1) continue;
        final at = (p.$1 * u + q.$1 * v + r.$1 * (1 - u - v)) * side;
        if (x == null || at > x) x = at;
      }
      return x;
    }

    final hair = near(hairSheets);
    if (hair.isEmpty) return;
    // How far each of some points on it stands out past the hair there.
    List<double?> past() => [
      for (final s in hung)
        for (final t in [
          triangles(s, [for (final c in corners) c.at]),
        ])
          for (var i = 0; i < t.length; i += 3)
            for (final (a, b) in const [
              (1.0, 0.0),
              (0.0, 1.0),
              (0.0, 0.0),
              (0.3, 0.3),
              (0.5, 0.25),
              (0.25, 0.5),
            ])
              () {
                final q = _add(
                  _add(
                    _mul(corners[s.ids[t[i]]].at, a),
                    _mul(corners[s.ids[t[i + 1]]].at, b),
                  ),
                  _mul(corners[s.ids[t[i + 2]]].at, 1 - a - b),
                );
                final x = out(hair, q.$2, q.$3);
                return x == null ? null : q.$1 * side - x;
              }(),
    ];
    // (Worn outside hair that only comes near it, or lies close behind.)
    final now = past();
    if (now.where((d) => d != null && d < 0).length < 0.3 * now.length) return;
    final skin = near(
      sheets.where((s) => s.name == 'head' || s.name == 'neck'),
    );
    V3 to(int i, double x) => (x * side, corners[i].at.$2, corners[i].at.$3);
    for (var i = first; i < corners.length; i++) {
      final x = corners[i].at.$1 * side;
      corners[i].at = to(i, lobe.$1 + (x - lobe.$1) * 0.4);
    }
    // (All of it in by as much as the worst of it needs.)
    final by = past().fold(
      0.0,
      (by, d) => d == null ? by : math.max(by, d + 0.004 * _size),
    );
    for (var i = first; i < corners.length; i++) {
      final p = corners[i].at, x = p.$1 * side - by;
      final on = out(skin, p.$2, p.$3), over = out(hair, p.$2, p.$3);
      var to = on == null ? x : math.max(x, on + 0.001 * _size);
      // (Hair lying on the neck itself: under it all the same.)
      if (over != null) to = math.min(to, over - 0.001 * _size);
      corners[i].at = (to * side, p.$2, p.$3);
    }
    // (And what still touches a strand between its corners.)
    final still = past().fold(0.0, (a, d) => d == null ? a : math.max(a, d));
    if (still > 0) {
      for (var i = first; i < corners.length; i++) {
        corners[i].at = to(i, corners[i].at.$1 * side - still);
      }
    }
  }

  void _cuffs(LowCuffCut cut) {
    if (top.coversWrists) return;
    final psi = Ps2Model.armPsi;
    for (final side in const [1, -1]) {
      int c(V3 p, double t) => _c(
        (p.$1 * side, p.$2, p.$3),
        {
          for (final e
              in (t < 1.75 && t > 1.3
                      ? const {FJ.lowerArmL: 1.0}
                      : _armWeight(t))
                  .entries)
            side > 0 ? e.key : FJ.mirror(e.key): e.value,
        },
        arm: 1,
        side: side,
      );
      for (final (i, b) in cut.bands.indexed) {
        if (!(side > 0 ? b.left : b.right)) continue;
        final long = b.to - b.from > 0.4;
        final rows = b.round
            ? [
                (b.from, b.off * 0.4),
                ((b.from + b.to) / 2, b.off + 0.003),
                (b.to, b.off * 0.4),
              ]
            : [
                (b.from, -0.004),
                (b.from + 0.006, b.off),
                if (long)
                  for (var t = b.from + 0.17; t < b.to - 0.1; t += 0.17)
                    (t, b.off),
                (b.to - 0.006, b.off),
                (b.to, -0.004),
              ];
        _sheet(
          'band$i',
          long ? WAtlas.sleeve : WAtlas.band(i),
          [
            for (final (t, ease) in rows)
              () {
                final row = [
                  for (var j = 0; j + 1 < psi.length; j++)
                    c(_armPoint(t, psi[j], ease + _overSleeve), t),
                ];
                return row..add(row.first);
              }(),
          ],
          colP: psi,
          rowP: [for (final (t, _) in rows) (t - b.from) / (b.to - b.from)],
          into: gearSheets,
        );
        if (cut.spikes) {
          for (final v in const [0.27, 0.73]) {
            for (var j = 0; j < 8; j++) {
              final p = psi[j] + 22.5 * (v < 0.5 ? 0 : 1);
              final t = _lerp(b.from, b.to, v);
              final off = b.off + _overSleeve;
              final base = [
                for (final (dt, dp) in const [
                  (-0.016, -9.0), (0.016, -9.0), (0.016, 9.0), (-0.016, 9.0), //
                ])
                  c(_armPoint(t + dt, p + dp, off), t),
              ];
              final tip = c(_armPoint(t, p, off + 0.012), t);
              _sheet(
                'spike',
                WAtlas.tail,
                [
                  [...base, base.first],
                  List.filled(5, tip),
                ],
                colP: const [0, 1, 2, 3, 4],
                rowP: const [0, 1],
                into: gearSheets,
              );
            }
          }
        }
        if (cut.tied) {
          // The knot's two ends, off the back of the wrist.
          final off = b.off + _overSleeve + 0.003;
          for (final turn in const [-26.0, 24.0]) {
            final t = (b.from + b.to) / 2;
            final way = _unit(
              _add(
                _mul(RForm.armAlong, 0.75),
                _add(_mul(RForm.armOut, 0.55), (0, 0, turn / 40)),
              ),
            );
            final root = _armPoint(t, 450, off);
            final across = _unit(_cross(way, RForm.armOut));
            final cols = side > 0 ? const [-1.0, 1.0] : const [1.0, -1.0];
            _sheet(
              'tail',
              WAtlas.tail,
              [
                for (final (v, w) in const [(0.0, 0.3), (0.5, 0.9), (1.0, 1.0)])
                  [
                    for (final u in cols)
                      c(
                        _add(
                          _add(root, _mul(way, v * 0.062 * _size)),
                          _mul(across, u * w * 0.016 * _size),
                        ),
                        t,
                      ),
                  ],
              ],
              colP: cols,
              rowP: const [0, 0.5, 1],
              us: [for (final u in cols) (u + 1) / 2],
              into: gearSheets,
            ).built = true;
          }
        }
      }
    }
  }
}
