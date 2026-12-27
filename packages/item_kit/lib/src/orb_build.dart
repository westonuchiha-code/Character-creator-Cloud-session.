/// Builds an orb resting on Y = 0 (or on its stand, or a jar or bowl of
/// them), its front toward +Z. An orb is layers round one middle: the
/// skin, and inside a glass one a painted ball, a layer of ribbons with
/// its far side, or a cat's eye vane; a glossy one is a painted body
/// under a clear coat, a glowing one a bright core in two halos. Every
/// layer is the skin's own shape made smaller, so none touches the next
/// and no face lies on another (docs/MODEL_RULES.md). A stand is
/// measured against the orb it holds: the orb rests a hair above it.
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';

import 'design.dart';
import 'geometry.dart';
import 'kit_build.dart';
import 'model.dart';
import 'orbs.dart';
import 'paint.dart';

/// [d] (an orb) as a model.
ItemModel buildOrb(GameItemDesign d, FacetLook look) {
  final plan = OrbPlan(d);
  final b = _Orb(plan)..build();
  final pieces = b.parts.pieces();
  final (lo, hi) = piecesBounds(pieces);
  final r = plan.r;
  final big = math.max(hi.x - lo.x, math.max(hi.y - lo.y, hi.z - lo.z));
  final mid = (lo + hi) / 2;
  final shots = shotsOf(
    lo,
    hi,
    lo,
    hi,
    detail: (
      plan.pile ? mid : b.centre + Vector3(0, 0, r * 0.5),
      plan.pile ? big * 0.7 : b.wide * 2.5,
    ),
    end: (mid, big * 1.1),
  );
  final density = switch (plan.material) {
    'rubber' => 1100.0,
    'stone' => 2700.0,
    'metal' => 7800.0,
    'glow' => 0.0,
    _ => 2500.0,
  };
  final single = !plan.pile && plan.stand == 'none';
  final round = plan.shape == 'sphere' && (plan.squash - 1).abs() < 0.03;
  final base = d.colors['orbBase'] ?? 0;
  final info = ItemInfo(
    family: 'orb',
    material: const {
      'core': 'clear glass',
      'tinted': 'tinted glass',
      'opal': 'milky glass',
      'gloss': 'glossy glass',
      'rubber': 'rubber',
      'stone': 'polished stone',
      'metal': 'metal',
      'glow': 'light',
    }[plan.material]!,
    glow: plan.glows,
    clarity: plan.glows ? 'translucent' : 'opaque',
    hold: plan.pile ? mid : b.centre,
    holdRadius: plan.pile ? (hi.x - lo.x) / 2 : b.wide,
    bounds: (lo, hi),
    // (A flat stone is seen from above, not by its edge.)
    icon: single && hi.y - lo.y < 0.6 * (hi.x - lo.x)
        ? const IconView(yaw: 0.5, pitch: -0.85)
        : null,
    points: {
      'top': Vector3(mid.x, hi.y, mid.z),
      'bottom': Vector3(mid.x, lo.y, mid.z),
      'middle': plan.pile ? mid : b.centre,
      ...b.points,
    },
    game: {
      'itemKind': plan.kind.id,
      'use': plan.kind.use,
      'shape': plan.shape,
      'pattern': plan.pattern,
      'sparkle': plan.sparkle,
      'finish': plan.material,
      'glow': plan.glows,
      'glowColor': plan.glows
          ? '#${(base & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}'
          : null,
      'transparent': plan.glass,
      'clarity': plan.glass
          ? 'clear'
          : plan.material == 'opal'
          ? 'milky'
          : plan.glows
          ? 'light'
          : 'opaque',
      'stand': plan.stand,
      'holder': plan.group == 'one' ? 'none' : plan.group,
      'count': b.count,
      'throwable': single && b.size < 0.16,
      'rolls': single && round,
      'bounces': plan.material == 'rubber',
      'diameterMm': (r * 20000).round() / 10,
      'sizeMm': (b.size * 10000).round() / 10,
      'weightG': (b.volume * density * 1e4).round() / 10,
    },
  );
  return assemble(
    d: d,
    look: look,
    pieces: pieces,
    page: premultiplied(paintOrbPage(d, look.textureScale)),
    info: info,
    shots: shots,
    clearBody: plan.clear,
    clarity: plan.glows ? 'translucent' : 'opaque',
  );
}

class _Orb {
  _Orb(this.plan);
  final OrbPlan plan;
  final parts = Parts();
  final points = <String, Vector3>{};

  /// The orb's middle (one orb), how far it reaches sideways, its
  /// biggest measure and its volume; how many there are.
  Vector3 centre = Vector3.zero();
  double wide = 0, size = 0, volume = 0;
  int count = 1;

  double get r => plan.r;

  /// The room left between an orb and what holds it.
  double get gap => math.max(0.02 * r, 0.0006);

  void build() {
    _measure();
    if (plan.pile) {
      plan.group == 'jar' ? _jar() : _bowl();
    } else {
      _stand();
      _layers(centre);
    }
  }

  /// A layer: the skin's [faces] at [k] metres a unit round [c] (turned
  /// by [turn] first), painted from [map] or all [tex]; [inward]: its
  /// far side, seen from inside.
  void layer(
    String piece,
    Surf surf,
    List<OrbFace> faces,
    double k,
    Vector3 c, {
    OrbMap? map,
    Tex? tex,
    bool inward = false,
    bool lamp = false,
    Vector3 Function(Vector3 p)? turn,
  }) {
    final f = parts.of(piece, surf);
    for (final face in faces) {
      final pts = [
        for (final v in face)
          () {
            final q = plan.shaped(v) * k;
            return c + (turn == null ? q : turn(q));
          }(),
      ];
      final uvs = map?.uvs(face);
      final mid =
          pts.fold(Vector3.zero(), (a, b) => a + b) / pts.length.toDouble();
      f.face(
        pts,
        uvs == null ? flat(tex!) : (p) => uvs[pts.indexOf(p)],
        inside: inward ? c + (mid - c) * 2.0 : c,
        lamp: lamp,
      );
    }
  }

  /// Points all over the skin (metres, from the orb's middle).
  late final List<Vector3> _samples = () {
    final out = <Vector3>[];
    const n = 5;
    for (final face in plan.faces) {
      final q = [for (final v in face) plan.shaped(v) * r];
      for (var i = 0; i <= n; i++) {
        for (var j = 0; j <= n; j++) {
          final s = i / n, t = j / n;
          if (q.length == 3) {
            if (s + t > 1) continue;
            out.add(q[0] * (1 - s - t) + q[1] * s + q[2] * t);
          } else {
            final a = q[0] * (1 - s) + q[1] * s;
            final b = q[3] * (1 - s) + q[2] * s;
            out.add(a * (1 - t) + b * t);
          }
        }
      }
    }
    return out;
  }();

  void _measure() {
    final lo = Vector3.all(double.infinity);
    final hi = Vector3.all(-double.infinity);
    for (final p in _samples) {
      wide = math.max(wide, math.sqrt(p.x * p.x + p.z * p.z));
      Vector3.min(lo, p, lo);
      Vector3.max(hi, p, hi);
    }
    final d = hi - lo;
    size = math.max(d.x, math.max(d.y, d.z));
    for (final face in plan.faces) {
      final q = [for (final v in face) plan.shaped(v) * r];
      for (var i = 1; i + 1 < q.length; i++) {
        volume += q[0].dot(q[i].cross(q[i + 1])).abs() / 6;
      }
    }
    _low = lo.y;
  }

  double _low = 0;

  /// How high the orb's middle must be to rest a [gap] above a stand
  /// whose top is [top] high at each distance from the axis (null: no
  /// stand there).
  double _seat(double? Function(double rho) top) {
    var y = -double.infinity;
    for (final p in _samples) {
      final t = top(math.sqrt(p.x * p.x + p.z * p.z));
      if (t != null) y = math.max(y, t + gap - p.y);
    }
    return y;
  }

  /// The lowest the skin is at [rho] from the axis or further.
  double _lowBeyond(double rho) {
    var y = double.infinity;
    for (final p in _samples) {
      if (math.sqrt(p.x * p.x + p.z * p.z) >= rho) y = math.min(y, p.y);
    }
    return y.isFinite ? y : _low;
  }

  // ------------------------------------------------------------ stands

  void _stand() {
    const sec = Section(sides: 16);
    switch (plan.stand) {
      case 'ring':
        // A clear ring: the orb's underside hangs into it.
        final a = 0.5 * wide, t = math.max(0.13 * wide, 0.0012);
        final dip = _lowBeyond(a * 0.97) - _low;
        final h = math.max(0.3 * wide, dip + 0.08 * wide + gap);
        centre = Vector3(
          0,
          _seat((rho) => rho < a * 0.97 ? 0 : (rho <= a + t ? h : null)),
          0,
        );
        lathe(
          parts.of('stand', Surf.gem),
          [Pt(a, 0), Pt(a + t, 0), Pt(a + t, h), Pt(a, h)],
          sec,
          (_, _) => OrbAtlas.acrylic.mid,
        );
        points['seat'] = Vector3(0, h, 0);
      case 'cup':
        // A turned wood cup with a dished top.
        final a = 0.5 * wide, t = 0.16 * wide, b = 0.72 * wide;
        final f = 0.45 * a;
        final dish = _lowBeyond(a * 0.97) - _low + 2 * gap + 0.03 * wide;
        final h = math.max(0.5 * wide, dish / 0.7);
        centre = Vector3(
          0,
          _seat(
            (rho) => rho <= f
                ? h - dish
                : rho <= a
                ? h - dish + dish * (rho - f) / (a - f)
                : (rho <= a + t ? h : null),
          ),
          0,
        );
        lathe(
          parts.of('stand', Surf.solid),
          [
            Pt(0, 0),
            Pt(b, 0),
            Pt(b, 0.12 * h),
            Pt(b * 0.62, 0.3 * h),
            Pt(b * 0.55, 0.62 * h),
            Pt(a + t, 0.9 * h),
            Pt(a + t, h),
            Pt(a, h),
            Pt(f, h - dish),
            Pt(0, h - dish),
          ],
          sec,
          (u, p) => OrbAtlas.stand.at(u, 1 - p.y / h),
        );
        points['seat'] = Vector3(0, h - dish, 0);
      case 'claw':
        _claw(sec);
      default:
        centre = Vector3(0, -_low, 0);
    }
  }

  /// The skin's own surface (not its flat faces) toward [u] from the
  /// middle, set [off] metres out from it.
  Vector3 _outside(Vector3 u, double off) {
    const e = 1e-3;
    final a = (u.y.abs() < 0.9 ? Vector3(0, 1, 0) : Vector3(1, 0, 0))
        .cross(u)
        .normalized();
    final b = u.cross(a);
    Vector3 at(Vector3 v) => plan.shaped(v.normalized()) * r;
    final p = at(u);
    var n = (at(u + a * e) - p).cross(at(u + b * e) - p);
    if (n.length < 1e-18) return p + u * off;
    n = n.normalized();
    if (n.dot(p) < 0) n = -n;
    return p + n * off;
  }

  /// A pedestal with four prongs bent up round the orb.
  void _claw(Section sec) {
    final pr = math.max(0.05 * wide, 0.0007);
    // (Never so low that its flat faces lie within a millimetre.)
    final h = math.max(0.42 * wide, 6 * pr);
    var b = 0.62 * wide, hub = 0.45 * wide;
    // (The orb stands a little off the hub: room for the prongs' feet.)
    centre = Vector3(0, _seat((rho) => rho <= hub ? h : null) + 0.1 * wide, 0);
    final off = pr + gap + 0.025 * wide;
    final paths = <List<Vector3>>[];
    for (var k = 0; k < 4; k++) {
      final th = math.pi / 4 + k * math.pi / 2;
      Vector3 at(double deg) {
        final phi = deg * math.pi / 180;
        return centre +
            _outside(
              Vector3(
                math.sin(phi) * math.cos(th),
                -math.cos(phi),
                math.sin(phi) * math.sin(th),
              ),
              off,
            );
      }

      var from = 25.0;
      while (from < 70 && at(from).y < h + 2 * pr) {
        from += 5;
      }
      final first = at(from);
      hub = math.max(
        hub,
        math.sqrt(first.x * first.x + first.z * first.z) + 2.2 * pr,
      );
      paths.add([
        Vector3(first.x, h, first.z),
        for (var deg = from; deg <= 101; deg += 15) at(deg),
      ]);
    }
    b = math.max(b, 1.2 * hub);
    final f = parts.of('stand', Surf.solid);
    lathe(
      f,
      [
        Pt(0, 0),
        Pt(b, 0),
        Pt(b, 0.1 * h),
        Pt(0.3 * b, 0.28 * h),
        Pt(0.26 * b, 0.7 * h),
        Pt(hub, 0.84 * h),
        Pt(hub, h),
        Pt(0, h),
      ],
      sec,
      (u, p) => OrbAtlas.stand.at(u, 1 - p.y / h),
    );
    for (final (k, path) in paths.indexed) {
      final th = math.pi / 4 + k * math.pi / 2;
      f.tube(
        path,
        pr * 2,
        (p) => OrbAtlas.stand.at(0.5, 0.2),
        sides: 4,
        plane: Vector3(-math.sin(th), 0, math.cos(th)),
      );
    }
    points['seat'] = Vector3(0, h, 0);
  }

  // ------------------------------------------------------------ one orb

  void _layers(Vector3 c) {
    final faces = plan.faces;
    final skin = OrbAtlas.skin, inside = OrbAtlas.inside;
    switch (plan.material) {
      case 'core' || 'tinted' || 'opal':
        layer('glass', Surf.body, faces, r, c, map: skin);
      case 'glow':
        if (plan.glowCore == 0) {
          layer('core', Surf.solid, faces, r, c, map: inside, lamp: true);
          break;
        }
        layer(
          'halo',
          Surf.body,
          faces,
          r,
          c,
          tex: OrbAtlas.haloOut,
          lamp: true,
        );
        if (plan.glowMid > 0) {
          layer(
            'haloMid',
            Surf.liquid,
            faces,
            r * plan.glowMid,
            c,
            tex: OrbAtlas.haloMid,
            lamp: true,
          );
        }
        layer(
          'core',
          Surf.solid,
          faces,
          r * plan.glowCore,
          c,
          map: inside,
          lamp: true,
        );
      default:
        if (plan.coat) {
          layer('coat', Surf.gem, faces, r, c, tex: OrbAtlas.coat);
        }
        layer('body', Surf.solid, faces, r * plan.body, c, map: skin);
    }
    switch (plan.inner) {
      case 'ball':
        layer('core', Surf.solid, faces, r * plan.ball, c, map: inside);
      case 'ribbons':
        layer('ribbons', Surf.solid, faces, r * plan.ribbons, c, map: inside);
        layer(
          'ribbonsBack',
          Surf.solid,
          faces,
          r * plan.ribbonsBack,
          c,
          map: OrbAtlas.back,
          inward: true,
        );
      case 'wall':
        layer(
          'wall',
          Surf.solid,
          faces,
          r * plan.wall,
          c,
          map: inside,
          inward: true,
        );
      case 'vane':
        _vane(c);
    }
  }

  /// A cat's eye: three thin blades from one axis, widest in the middle
  /// and turning as they go, built as one solid (a three-pointed star
  /// drawn along the axis), so no blade cuts another.
  void _vane(Vector3 c) {
    const blades = 3, segs = 10, half = 0.76;
    final widest = 0.58 * (0.75 + 0.25 * plan.detail.clamp(0.6, 1.7));
    final f = parts.of('vane', Surf.solid);
    Vector3 place(double x, double y, double z) =>
        c + plan.shaped(plan.tilt(Vector3(x, y, z)) * plan.vane) * r;
    final tips = <List<Vector3>>[], dips = <List<Vector3>>[];
    for (var j = 0; j <= segs; j++) {
      final y = half * (-1 + 2 * j / segs);
      final w = widest * math.sqrt(math.max(0, 1 - (y / half) * (y / half)));
      final turn = plan.twist * 1.3 * (y / half);
      tips.add([
        for (var i = 0; i < blades; i++)
          () {
            final a = turn + 2 * math.pi * i / blades;
            return place(w * math.cos(a), y, w * math.sin(a));
          }(),
      ]);
      dips.add([
        for (var i = 0; i < blades; i++)
          () {
            final a = turn + 2 * math.pi * (i + 0.5) / blades;
            return place(0.15 * w * math.cos(a), y, 0.15 * w * math.sin(a));
          }(),
      ]);
    }
    for (var j = 0; j < segs; j++) {
      final v0 = j / segs, v1 = (j + 1) / segs;
      for (var i = 0; i < blades; i++) {
        final t = OrbAtlas.blade(i);
        final before = (i + blades - 1) % blades;
        for (final side in [i, before]) {
          // (A blade's side faces away from its other side.)
          final other = side == i ? before : i;
          final inside = (dips[j][other] + dips[j + 1][other]) / 2.0;
          final a = tips[j][i], b = dips[j][side];
          final cc = dips[j + 1][side], e = tips[j + 1][i];
          final ua = t.at(1, v0), ub = t.at(0, v0);
          final uc = t.at(0, v1), ue = t.at(1, v1);
          for (final (pts, uvs) in [
            ([a, b, cc], [ua, ub, uc]),
            ([a, cc, e], [ua, uc, ue]),
          ]) {
            if ((pts[1] - pts[0]).cross(pts[2] - pts[0]).length < 1e-14) {
              continue;
            }
            f.face(pts, (p) => uvs[pts.indexOf(p)], inside: inside);
          }
        }
      }
    }
  }

  // ------------------------------------------------------------ piles

  /// The orbs of a pile, small and plain, each turned its own way.
  void _pile(List<Vector3> at, Vector3 first) {
    final faces = orbBallFaces(6, 4);
    final k = r / plan.reach;
    count = at.length;
    for (final (i, p) in at.indexed) {
      final rnd = math.Random(plan.seed * 131 + i);
      final q = Quaternion.euler(
        rnd.nextDouble() * 6.3,
        rnd.nextDouble() * 6.3,
        rnd.nextDouble() * 6.3,
      );
      layer(
        'pile',
        Surf.solid,
        faces,
        k,
        first + p,
        map: OrbAtlas.pile(rnd.nextInt(4)),
        lamp: plan.glows,
        turn: q.rotated,
      );
    }
  }

  /// How far apart a pile's orbs lie.
  double get _step => 2.1 * r + 0.0005;

  void _jar() {
    const sec = Section(sides: 16);
    final step = _step;
    final room = step * 1.54;
    final ri = room + 1.1 * r, w = math.max(0.14 * r, 0.0012);
    final ro = ri + w, rn = 0.84 * ro;
    final at = orbPile(room, 4, step, seed: plan.seed);
    final y0 = w + 1.08 * r;
    final top = y0 + at.last.y + r;
    final sh = top + 0.35 * r, neck = sh + 0.9 * r, h = neck + 1.0 * r;
    lathe(
      parts.of('jar', Surf.gem),
      [
        Pt(0, 0),
        Pt(ro * 0.9, 0),
        Pt(ro, 0.5 * r),
        Pt(ro, sh),
        Pt(rn, neck),
        Pt(rn, h),
        Pt(rn - w, h),
        Pt(rn - w, neck),
        Pt(ri, sh),
        Pt(ri, w + 0.5 * r),
        Pt(ri * 0.92, w),
        Pt(0, w),
      ],
      sec,
      (_, _) => OrbAtlas.glass.mid,
    );
    // The screw band and its top.
    final g = math.max(0.05 * r, 0.0006), t = math.max(0.1 * r, 0.001);
    final rl = rn + g + t, bot = neck + 0.2 * r, lidTop = h + g + t;
    lathe(
      parts.of('lid', Surf.solid),
      [
        Pt(0, lidTop),
        Pt(rl, lidTop),
        Pt(rl, bot),
        Pt(rl - t, bot),
        Pt(rl - t, lidTop - t),
        Pt(0, lidTop - t),
      ],
      sec,
      (u, p) => OrbAtlas.lid.at(u, (lidTop - p.y) / (lidTop - bot)),
    );
    _pile(at, Vector3(0, y0, 0));
    points['opening'] = Vector3(0, h, 0);
  }

  void _bowl() {
    const sec = Section(sides: 16);
    final step = _step;
    final room = step * 1.75;
    final fi = room + 1.1 * r, w = math.max(0.16 * r, 0.0015);
    final hb = w + 2.3 * r, rim = fi + 1.5 * r;
    lathe(
      parts.of('bowl', Surf.solid),
      [
        Pt(0, 0),
        Pt(fi * 0.85, 0),
        Pt(fi + w * 1.1, 0.4 * r),
        Pt(rim + w, hb),
        Pt(rim, hb),
        Pt(fi, w + 0.45 * r),
        Pt(fi * 0.93, w),
        Pt(0, w),
      ],
      sec,
      (u, p) => OrbAtlas.bowl.at(u, 1 - p.y / hb),
    );
    _pile(orbPile(room, 4, step, heap: true), Vector3(0, w + 1.08 * r, 0));
    points['opening'] = Vector3(0, hb, 0);
  }
}
