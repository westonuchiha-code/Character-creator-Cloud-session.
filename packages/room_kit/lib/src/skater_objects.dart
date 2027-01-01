/// The skater bedroom's objects (after the owner's concept pack, sizes
/// translated to our grid and characters: see ROOM_STYLE.md): a bed with
/// a draped quilt, a beanbag, a round rug, a pendant lamp, crates and a
/// door desk on crates, seats, a cubby bookcase, a CRT and console, wall
/// things (a deck rack, decks, posters, stickers, graffiti, a shelf) and
/// clothes on the floor.
///
/// Every layer stands off the one under it (2 mm at least, wall things
/// 1 cm off the wall, the rug above the floor), blocks that meet are
/// pushed into each other so the builder cuts what is inside, and
/// crossing members differ in thickness so no two faces share a plane
/// (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'beanbag_objects.dart';
import 'catalogue.dart';
import 'skater_art.dart';

// ------------------------------------------------------------- helpers

/// A ring of a lofted shape: its height [y], radii and middle.
class _Ring {
  const _Ring(this.y, this.rx, this.rz, {this.cz = 0});
  final double y, rx, rz, cz;
  double get cx => 0;

  Vector3 at(double t) {
    final x = cx + rx * math.sin(t), z = cz + rz * math.cos(t);
    return Vector3(x, y, z);
  }
}

/// Rings joined into flat facets ([sides] round, bottom to top: faces
/// outward; [inward]: faces in), closed at the top by a fan to
/// ([rings].last's middle, [apexY]) if given. Texture coordinates: u
/// across each panel from 0 ([mu] metres a repeat), v up the profile
/// ([mv]). [parity] keeps only the even (0) or odd (1) panels.
Mesh _loft(
  List<_Ring> rings,
  int sides, {
  double phase = 0,
  double? apexY,
  bool inward = false,
  double mu = 0.5,
  double mv = 0.5,
  int? parity,
}) {
  final b = MeshBuilder();
  void tri(
    Vector3 a,
    Vector3 c,
    Vector3 d,
    (double, double) ua,
    (double, double) uc,
    (double, double) ud,
  ) {
    if (inward) {
      (c, d) = (d, c);
      (uc, ud) = (ud, uc);
    }
    final n = (c - a).cross(d - a);
    if (n.length < 1e-10) return;
    n.normalize();
    final i = b.vertex(a.x, a.y, a.z, n.x, n.y, n.z, ua.$1, ua.$2);
    b.vertex(c.x, c.y, c.z, n.x, n.y, n.z, uc.$1, uc.$2);
    b.vertex(d.x, d.y, d.z, n.x, n.y, n.z, ud.$1, ud.$2);
    b.triangle(i, i + 1, i + 2);
  }

  var v = 0.0;
  for (var r = 0; r + 1 < rings.length; r++) {
    final lo = rings[r], hi = rings[r + 1];
    final step = (hi.at(phase) - lo.at(phase)).length / mv;
    for (var j = 0; j < sides; j++) {
      if (parity != null && j % 2 != parity) continue;
      final t0 = phase + j * 2 * math.pi / sides;
      final t1 = phase + (j + 1) * 2 * math.pi / sides;
      final l0 = lo.at(t0), l1 = lo.at(t1), h0 = hi.at(t0), h1 = hi.at(t1);
      final wl = (l1 - l0).length / mu, wh = (h1 - h0).length / mu;
      tri(l0, l1, h1, (0, v), (wl, v), (wh, v + step));
      tri(l0, h1, h0, (0, v), (wh, v + step), (0, v + step));
    }
    v += step;
  }
  if (apexY != null && parity != 1) {
    final top = rings.last;
    final c = Vector3(top.cx, apexY, top.cz);
    for (var j = 0; j < sides; j++) {
      final t0 = phase + j * 2 * math.pi / sides;
      final t1 = phase + (j + 1) * 2 * math.pi / sides;
      final a = top.at(t0), d = top.at(t1);
      tri(c, a, d, (c.x / mu, c.z / mv), (a.x / mu, a.z / mv), (
        d.x / mu,
        d.z / mv,
      ));
    }
  }
  return b.build();
}

/// The sat-in beanbag's skin: ten panels from the floor up over the rim
/// ([dip] false) or from the rim down into the seat ([dip] true), the
/// even or odd ones ([parity]). Front is +z. Texture: u across each
/// panel from its seam, v along the profile (0.55 m a repeat).
Mesh _beanbag(int parity, {required bool dip}) {
  const sides = 10, m = 0.55;
  // Unevenness round the bag: how far the base spread, how high the rim.
  const spread = <double>[0, 12, -6, 10, 0, -8, 6, 14, -4, 8];
  const lump = <double>[0, 8, 18, -8, 14, 0, 16, -12, 10, -4];
  // Which half of the crease picture each panel shows.
  const half = <double>[0, 0.5, 0.5, 0, 0, 0.5, 0, 0.5, 0.5, 0];
  const dx = 0.02, dz = -0.06, dipY = 0.40;
  Vector3 at(int j, int level) {
    final t = j * 2 * math.pi / sides, i = j % sides;
    final back = (1 - math.cos(t)) / 2, side = math.sin(t) * math.sin(t);
    final w = spread[i] / 1000, l = lump[i] / 1000;
    // The rim's height: low in front, high behind.
    final rim = 0.41 + 0.27 * back + 0.03 * side + l;
    final (cx, cz, r, y) = switch (level) {
      0 => (0.0, 0.0, 0.42 + w / 2, 0.004),
      1 => (0.0, 0.0, 0.472 + w, 0.075),
      2 => (0.0, 0.0, 0.425 + w * 0.5, 0.18),
      3 => (0.0, -0.01, 0.375 + 0.03 * back, 0.27 + 0.14 * back + 0.04 * side),
      4 => (0.005, -0.02, 0.33 + 0.03 * back, rim - 0.04),
      5 => (0.01, -0.03, 0.265 + 0.03 * back, rim),
      _ => (dx, dz, 0.19, 0.41 + 0.08 * back + 0.02 * side),
    };
    return Vector3(cx + r * math.sin(t), y, cz + r * math.cos(t));
  }

  final b = MeshBuilder();
  void tri(
    Vector3 a,
    Vector3 c,
    Vector3 d,
    (double, double) ua,
    (double, double) uc,
    (double, double) ud,
  ) {
    final n = (c - a).cross(d - a)..normalize();
    final i = b.vertex(a.x, a.y, a.z, n.x, n.y, n.z, ua.$1, ua.$2);
    b.vertex(c.x, c.y, c.z, n.x, n.y, n.z, uc.$1, uc.$2);
    b.vertex(d.x, d.y, d.z, n.x, n.y, n.z, ud.$1, ud.$2);
    b.triangle(i, i + 1, i + 2);
  }

  for (var j = parity; j < sides; j += 2) {
    final u0 = dip ? half[j] : 0.0;
    var v = 0.0;
    for (var r = dip ? 5 : 0; r < (dip ? 6 : 5); r++) {
      final l0 = at(j, r), l1 = at(j + 1, r);
      final h0 = at(j, r + 1), h1 = at(j + 1, r + 1);
      final step = ((h0 - l0).length + (h1 - l1).length) / 2 / m;
      final wl = (l1 - l0).length / m, wh = (h1 - h0).length / m;
      tri(l0, l1, h1, (u0, v), (u0 + wl, v), (u0 + wh, v + step));
      tri(l0, h1, h0, (u0, v), (u0 + wh, v + step), (u0, v + step));
      v += step;
    }
    if (!dip) continue;
    // The seat itself: each panel runs to a point in the dip.
    final a = at(j, 6), d = at(j + 1, 6), c = Vector3(dx, dipY, dz);
    final w = (d - a).length / m;
    final step = ((c - a).length + (c - d).length) / 2 / m;
    tri(a, d, c, (u0, v), (u0 + w, v), (u0 + w / 2, v + step));
  }
  return b.build();
}

/// A picture's cut-out: one flat quad per run of painted texels (rows
/// with the same runs merged), [wm] × [hm] metres. Upright (facing +z,
/// standing on y = 0, middle x = 0) or [flat] (facing up, middle at the
/// origin, the picture's top toward -z).
Mesh _cutout(RoomTexture t, double wm, double hm, {bool flat = false}) {
  final b = MeshBuilder();
  final rects = <(int, int, int, int)>[]; // x0, y0, x1, y1 (texels)
  var open = <(int, int), int>{}; // run -> first row
  for (var y = 0; y <= t.h; y++) {
    final runs = <(int, int)>{};
    if (y < t.h) {
      var x = 0;
      while (x < t.w) {
        if (t.isClear(x, y)) {
          x++;
          continue;
        }
        final s = x;
        while (x < t.w && !t.isClear(x, y)) {
          x++;
        }
        runs.add((s, x));
      }
    }
    final next = <(int, int), int>{};
    for (final e in open.entries) {
      if (runs.contains(e.key)) {
        next[e.key] = e.value;
      } else {
        rects.add((e.key.$1, e.value, e.key.$2, y));
      }
    }
    for (final r in runs) {
      next.putIfAbsent(r, () => y);
    }
    open = next;
  }
  for (final (x0, y0, x1, y1) in rects) {
    final u0 = x0 / t.w, u1 = x1 / t.w, v0 = y0 / t.h, v1 = y1 / t.h;
    final ax = -wm / 2 + u0 * wm, bx = -wm / 2 + u1 * wm;
    if (flat) {
      final az = -hm / 2 + v0 * hm, bz = -hm / 2 + v1 * hm;
      final i = b.vertex(ax, 0, bz, 0, 1, 0, u0, v1);
      b.vertex(bx, 0, bz, 0, 1, 0, u1, v1);
      b.vertex(bx, 0, az, 0, 1, 0, u1, v0);
      b.vertex(ax, 0, az, 0, 1, 0, u0, v0);
      b.triangle(i, i + 1, i + 2);
      b.triangle(i, i + 2, i + 3);
    } else {
      final ty = hm - v0 * hm, by = hm - v1 * hm;
      final i = b.vertex(ax, by, 0, 0, 0, 1, u0, v1);
      b.vertex(bx, by, 0, 0, 0, 1, u1, v1);
      b.vertex(bx, ty, 0, 0, 0, 1, u1, v0);
      b.vertex(ax, ty, 0, 0, 0, 1, u0, v0);
      b.triangle(i, i + 1, i + 2);
      b.triangle(i, i + 2, i + 3);
    }
  }
  return b.build();
}

/// A picture's cut-out (see [_cutout]): one flat quad per run of painted
/// texels, upright facing +z or [flat] facing up.
Mesh cutoutMesh(RoomTexture t, double wm, double hm, {bool flat = false}) =>
    _cutout(t, wm, hm, flat: flat);

/// Metres of [texels] at 64 texels a metre.
double _m(int texels) => texels / 64;

const _white = 0xFFFFFFFF;
const _woodTint = 0xFFF4E8DC;
const _darkMetal = 0xFF3A3642;
const _ink = 0xFF2A2436;
const _grain = TexMap(0.5, 0.5);

/// A leg from ([tx], [ty], [tz]) at the top splayed out to ([bx], 0,
/// [bz]): an upper part [w] thick in [colour], a foot [w] + 1 cm thick in
/// [foot], one turn for both (so the builder cuts the upper's end inside
/// the foot).
void _leg(
  ShapeKit k,
  double tx,
  double ty,
  double tz,
  double bx,
  double bz,
  double w,
  int colour,
  int foot,
) {
  final d = Vector3(tx - bx, ty, tz - bz);
  final len = d.length;
  final u = d / len;
  // (Turns: z first (sideways splay), then x (front/back).)
  final tzA = math.asin(-u.x);
  final txA = math.asin((u.z / math.cos(tzA)).clamp(-1.0, 1.0));
  final tilt = math.max(txA.abs(), tzA.abs());
  void seg(double s0, double s1, double t, int c, {bool worn = true}) {
    final mid = Vector3(bx, 0, bz) + u * ((s0 + s1) / 2);
    k.box(
      t,
      s1 - s0,
      t,
      c,
      mid.x,
      mid.y,
      mid.z,
      turnX: txA,
      turnZ: tzA,
      tex: worn ? 'worn' : null,
      map: _grain,
    );
  }

  // (Each end's corners stay off the floor and under the seat.)
  seg(0.06, len - (w / 2 * math.sin(tilt) + 0.002), w, colour);
  seg(
    (w + 0.01) / 2 * math.sin(tilt) + 0.001,
    0.08,
    w + 0.01,
    foot,
    worn: false,
  );
}

// --------------------------------------------------------------- crates

/// A milk crate (0.42 × 0.36 × 0.42, posts 8 mm proud of the rims, the
/// lattice inset), standing on ([x], [y], [z]).
void _crate(ShapeKit k, int c, {double x = 0, double y = 0, double z = 0}) {
  void b(double w, double h, double d, double px, double py, double pz) =>
      k.box(w, h, d, c, x + px, y + py, z + pz, tex: 'plastic', map: _grain);
  final rim = c;
  for (final sx in [-1.0, 1.0]) {
    for (final sz in [-1.0, 1.0]) {
      b(0.06, 0.36, 0.06, sx * 0.178, 0.18, sz * 0.178);
    }
  }
  // (Rims 6 mm inside the posts' ends, the side rims 4 mm inside the
  // front ones: no two tops in one plane.)
  for (final ry in [0.026, 0.334]) {
    for (final s in [-1.0, 1.0]) {
      k.box(
        0.40,
        0.04,
        0.035,
        rim,
        x,
        y + ry,
        z + s * 0.1825,
        tex: 'plastic',
        map: _grain,
      );
      k.box(
        0.035,
        0.032,
        0.40,
        rim,
        x + s * 0.1825,
        y + ry,
        z,
        tex: 'plastic',
        map: _grain,
      );
    }
  }
  // The lattice: two upright slats and a cross bar a side, the bar 5 mm
  // behind the slats' faces.
  for (final s in [-1.0, 1.0]) {
    for (final sx in [-0.06, 0.06]) {
      b(0.03, 0.29, 0.02, sx, 0.18, s * 0.185);
      b(0.02, 0.29, 0.03, s * 0.185, 0.18, sx);
    }
    b(0.32, 0.03, 0.01, 0, 0.18, s * 0.185);
    b(0.01, 0.03, 0.32, s * 0.185, 0.18, 0);
  }
  b(0.34, 0.02, 0.34, 0, 0.022, 0);
}

const _cratePink = 0xFFF0509A, _crateLime = 0xFFB8EC4A;
const _cratePurple = 0xFFA064E0;

// ---------------------------------------------------------------- decks

/// A skate deck hanging flat 1.2 cm off the wall, its top at [top]: a
/// body and two narrower end caps, the graphic across all three.
void _deck(ShapeKit k, String kind, double x, double top) {
  const w = 0.21, cap = 0.05, body = 0.56, d = 0.012, z = 0.012 + d / 2;
  final tex = 'deck_$kind';
  const full = cap * 2 + body;
  k.box(
    0.15,
    cap,
    d,
    _white,
    x,
    top - cap / 2,
    z,
    tex: tex,
    map: const TexMap(w, full, u0: -w / 2, v0: cap / 2),
  );
  k.box(
    w,
    body,
    d,
    _white,
    x,
    top - cap - body / 2,
    z,
    tex: tex,
    map: const TexMap(w, full, u0: -w / 2, v0: cap + body / 2),
  );
  k.box(
    0.15,
    cap,
    d,
    _white,
    x,
    top - full + cap / 2,
    z,
    tex: tex,
    map: const TexMap(w, full, u0: -w / 2, v0: full - cap / 2),
  );
}

/// A poster on foam board: [w] × [h], 1.2 cm thick, 1 cm off the wall,
/// its middle [cy] high.
void _poster(ShapeKit k, String kind, double w, double h, double cy) => k.box(
  w,
  h,
  0.012,
  _white,
  0,
  cy,
  0.016,
  tex: 'poster_$kind',
  map: TexMap(w, h, u0: -w / 2, v0: h / 2),
);

// ------------------------------------------------------------- catalogue

RoomObjectType _poster2(String kind, int cells, double cy) {
  final (_, tw, th) = posterSizes.firstWhere((p) => p.$1 == kind);
  final w = _m(tw), h = _m(th);
  return RoomObjectType(
    'skPoster_$kind',
    'Poster: $kind',
    'Wall',
    cells,
    1,
    cy + h / 2,
    (k) => _poster(k, kind, w, h, cy),
    mount: RoomMount.wall,
    tags: const RoomTags(readable: 'poster'),
  );
}

RoomObjectType _sticker(String kind, double bottom) {
  final (_, tw, th) = stickerSizes.firstWhere((p) => p.$1 == kind);
  return RoomObjectType(
    'skSticker_$kind',
    'Sticker: $kind',
    'Wall',
    1,
    1,
    bottom + _m(th),
    (k) => k.mesh(
      _cutout(roomTexture('sticker_$kind')!, _m(tw), _m(th)),
      _white,
      at: Vector3(0, bottom, 0.01),
      tex: 'sticker_$kind',
      map: const TexMap.mesh(),
    ),
    mount: RoomMount.wall,
  );
}

RoomObjectType _floorCloth(
  String id,
  String label,
  String tex,
  int cells,
  double turn,
) {
  final t = roomTexture(tex)!;
  return RoomObjectType(
    id,
    label,
    'Clothes',
    cells,
    cells,
    0.02,
    (k) => k.mesh(
      _cutout(t, _m(t.w), _m(t.h), flat: true),
      _white,
      // (1.6 cm up: over a rug's top, never in it.)
      at: Vector3(0, 0.016, 0),
      turnY: turn,
      tex: tex,
      map: const TexMap.mesh(),
    ),
    small: true,
  );
}

/// The skater bedroom's objects, in the order of the picture grid.
final skaterObjects = <RoomObjectType>[
  // A chunky wooden bed: posts, rails, headboard, a mattress on the
  // rails, a pinched pillow, a quilt draped over both sides and the foot
  // (2 × 4 cells: 1 × 2 m; the mattress top at 0.54 m, a little over
  // Juno's knee).
  RoomObjectType(
    'skBed',
    'Skater bed',
    'Furniture',
    2,
    4,
    0.86,
    (k) {
      for (final x in [-0.455, 0.455]) {
        for (final (z, h) in [(-0.93, 0.86), (0.93, 0.56)]) {
          k.box(
            0.08,
            h,
            0.08,
            _woodTint,
            x,
            h / 2,
            z,
            tex: 'wood',
            map: _grain,
          );
        }
        k.box(
          0.08,
          0.14,
          1.86,
          _woodTint,
          x * 0.935,
          0.29,
          0,
          tex: 'wood',
          map: _grain,
        );
      }
      k.box(
        0.84,
        0.14,
        0.06,
        _woodTint,
        0,
        0.29,
        0.93,
        tex: 'wood',
        map: _grain,
      );
      k.box(
        0.88,
        0.40,
        0.05,
        _woodTint,
        0,
        0.60,
        -0.93,
        tex: 'wood',
        map: _grain,
      );
      // Mattress on the rails (2 mm up).
      k.box(
        0.80,
        0.18,
        1.76,
        0xFFF4EAD8,
        0,
        0.452,
        0,
        tex: 'worn',
        map: _grain,
      );
      // The quilt: a top 2 mm over the mattress, drapes 5 mm out from
      // its sides and foot, a turned-down band at the head end.
      const quilt = TexMap(1.2, 1.2);
      k.box(
        0.84,
        0.018,
        1.215,
        _white,
        0,
        0.553,
        0.2775,
        tex: 'quilt_patchwork',
        map: quilt,
      );
      for (final s in [-1.0, 1.0]) {
        k.box(
          0.02,
          0.15,
          1.195,
          _white,
          s * 0.415,
          0.475,
          0.2775,
          tex: 'quilt_patchwork',
          map: quilt,
        );
      }
      k.box(
        0.80,
        0.162,
        0.02,
        _white,
        0,
        0.481,
        0.895,
        tex: 'quilt_patchwork',
        map: quilt,
      );
      k.box(
        0.86,
        0.028,
        0.12,
        0xFFE8E0F0,
        0,
        0.576,
        -0.275,
        tex: 'quilt_patchwork',
        map: quilt,
      );
      // The pillow: raised in the middle, tapered corners.
      k.mesh(
        _loft(
          const [
            _Ring(0.546, 0.31, 0.19, cz: -0.66),
            _Ring(0.60, 0.27, 0.155, cz: -0.66),
          ],
          8,
          phase: math.pi / 8,
          apexY: 0.67,
        ),
        _white,
        tex: 'pillow_stripe',
        alt: 'beanbag_canvas',
        map: const TexMap(0.4, 0.4),
      );
    },
    tags: const RoomTags(
      seats: [SeatSpot(0, 0.56, 0.55)],
      swap: 'lime canvas pillow',
    ),
  ),
  // A beanbag someone has sat in: the fill slumped out at the base, the
  // back and sides puffed up round a seat dip (a little off the middle,
  // toward the back), a low lip in front; panels alternate a shade at
  // the seams and creases run down into the dip.
  RoomObjectType('skBeanbag', 'Beanbag', 'Seats', 2, 2, 0.72, (k) {
    for (final p in [0, 1]) {
      final tint = p == 0 ? _white : 0xFFE4E4DC;
      k.mesh(
        _beanbag(p, dip: false),
        tint,
        tex: 'beanbag_panel',
        map: const TexMap.mesh(),
      );
      k.mesh(
        _beanbag(p, dip: true),
        tint,
        tex: 'beanbag_crease',
        map: const TexMap.mesh(),
      );
    }
  }, tags: const RoomTags(seats: [SeatSpot(0, 0.52, 0.05)])),
  // The rest of the beanbag family (beanbag_objects.dart).
  ...beanbagObjects,
  // A round braided rug, 1.8 m across, 1.2 cm thick: furniture stands on
  // it (it lies under everything).
  RoomObjectType(
    'skRug',
    'Round rug',
    'Floor',
    4,
    4,
    0.012,
    (k) => k.mesh(
      _loft(
        const [_Ring(0, 0.905, 0.905), _Ring(0.012, 0.905, 0.905)],
        24,
        apexY: 0.012,
      ),
      _white,
      tex: 'rug',
      map: const TexMap(1.85, 1.85, u0: -0.925, v0: -0.925),
    ),
    cover: true,
  ),
  // A pink enamel pendant: a ceiling rose, a stem, a twelve-sided half
  // dome with a warm inside that glows while the light is on.
  RoomObjectType(
    'skPendant',
    'Pendant lamp',
    'Lights',
    1,
    1,
    0.55,
    (k) {
      k.mesh(
        cylinderMesh(0.06, 0.02, segments: 12),
        0xFFE8489A,
        at: Vector3(0, -0.025, 0),
      );
      k.box(0.024, 0.285, 0.024, _darkMetal, 0, -0.1675, 0);
      k.mesh(
        _loft(
          const [
            _Ring(-0.55, 0.23, 0.23),
            _Ring(-0.48, 0.228, 0.228),
            _Ring(-0.40, 0.205, 0.205),
            _Ring(-0.34, 0.15, 0.15),
            _Ring(-0.31, 0.05, 0.05),
          ],
          12,
          apexY: -0.31,
        ),
        0xFFF0509A,
        tex: 'worn',
        map: _grain,
      );
      k.mesh(
        _loft(const [
          _Ring(-0.545, 0.218, 0.218),
          _Ring(-0.55, 0.23, 0.23),
        ], 12),
        0xFFC03A78,
      );
      k.mesh(
        _loft(
          const [
            _Ring(-0.545, 0.218, 0.218),
            _Ring(-0.48, 0.216, 0.216),
            _Ring(-0.40, 0.193, 0.193),
            _Ring(-0.352, 0.14, 0.14),
          ],
          12,
          apexY: -0.352,
          inward: true,
        ),
        0xFFFFD4A8,
        group: 'glow',
      );
      k.box(0.03, 0.03, 0.03, _darkMetal, 0, -0.368, 0);
      k.mesh(
        _loft(
          const [
            _Ring(-0.44, 0.004, 0.004),
            _Ring(-0.42, 0.045, 0.045),
            _Ring(-0.39, 0.03, 0.03),
          ],
          8,
          apexY: -0.384,
        ),
        0xFFFFF4D8,
        group: 'glow',
      );
    },
    mount: RoomMount.ceiling,
    tags: const RoomTags(
      light: LightTag(0, -0.45, 0, colour: 0xFFFFC8A8, range: 5),
    ),
  ),
  for (final (id, label, c) in const [
    ('skCratePink', 'Pink crate', _cratePink),
    ('skCrateLime', 'Lime crate', _crateLime),
    ('skCratePurple', 'Purple crate', _cratePurple),
  ])
    RoomObjectType(
      id,
      label,
      'Storage',
      1,
      1,
      0.36,
      (k) => _crate(k, c),
      // (Small: one crate can stand on another, a TV on a crate.)
      small: true,
      tags: const RoomTags(
        surfaceTop: 0.36,
        breaks: BreakTag('smashes', speed: 4),
      ),
    ),
  // An old door on two stacks of crates (1.2 cm apart: their rims stand
  // a little proud of their posts): one object, its top at 0.8 m.
  RoomObjectType('skDoorDesk', 'Door desk', 'Furniture', 4, 2, 0.795, (k) {
    for (final (x, c) in [(-0.6, _cratePurple), (0.6, _crateLime)]) {
      _crate(k, c, x: x);
      _crate(k, c, x: x, y: 0.372);
    }
    k.box(1.65, 0.05, 0.71, 0xFFF8ECDC, 0, 0.769, 0, tex: 'wood', map: _grain);
    // Its old knob plate on the end, a painted stripe along the front.
    k.box(0.008, 0.028, 0.10, 0xFFC8A050, 0.829, 0.769, 0);
    k.box(1.2, 0.016, 0.008, 0xFFF0509A, 0, 0.769, 0.359);
  }, tags: const RoomTags(surfaceTop: 0.795)),
  // A school chair: a chipped lime seat at 0.45 m, splayed violet legs
  // with dark feet, a lime backrest on two posts.
  RoomObjectType('skChair', 'Lime chair', 'Seats', 1, 1, 0.9, (k) {
    k.box(0.42, 0.04, 0.40, 0xFFB8E040, 0, 0.43, 0, tex: 'worn', map: _grain);
    for (final sx in [-1.0, 1.0]) {
      for (final sz in [-1.0, 1.0]) {
        _leg(
          k,
          sx * 0.16,
          0.408,
          sz * 0.15,
          sx * 0.19,
          sz * 0.18,
          0.03,
          0xFF8C58C8,
          _ink,
        );
      }
      k.box(
        0.03,
        0.418,
        0.03,
        0xFF8C58C8,
        sx * 0.17,
        0.661,
        -0.17,
        tex: 'worn',
        map: _grain,
      );
    }
    k.box(
      0.38,
      0.14,
      0.03,
      0xFFB8E040,
      0,
      0.78,
      -0.138,
      tex: 'worn',
      map: _grain,
    );
    k.box(
      0.40,
      0.03,
      0.035,
      0xFF8C58C8,
      0,
      0.887,
      -0.17,
      tex: 'worn',
      map: _grain,
    );
  }, tags: const RoomTags(seats: [SeatSpot(0, 0.45, 0.03)])),
  // A round stool, the same seat height.
  RoomObjectType('skStool', 'Stool', 'Seats', 1, 1, 0.45, (k) {
    k.mesh(
      cylinderMesh(0.17, 0.05, segments: 10),
      0xFFB8E040,
      at: Vector3(0, 0.40, 0),
      tex: 'worn',
      map: _grain,
    );
    for (var i = 0; i < 4; i++) {
      final a = math.pi / 4 + i * math.pi / 2;
      _leg(
        k,
        math.sin(a) * 0.10,
        0.396,
        math.cos(a) * 0.10,
        math.sin(a) * 0.15,
        math.cos(a) * 0.15,
        0.03,
        0xFFB8B0C0,
        _ink,
      );
    }
  }, tags: const RoomTags(seats: [SeatSpot(0, 0.45, 0)])),
  // A two-bay cubby: books in the top bay, a canvas box in the bottom
  // one, things can stand on top.
  RoomObjectType('skBookcase', 'Cubby bookcase', 'Storage', 1, 1, 0.78, (k) {
    for (final s in [-1.0, 1.0]) {
      k.box(
        0.03,
        0.752,
        0.36,
        _woodTint,
        s * 0.225,
        0.376,
        0,
        tex: 'wood',
        map: _grain,
      );
    }
    k.box(0.49, 0.03, 0.38, _woodTint, 0, 0.765, 0, tex: 'wood', map: _grain);
    for (final y in [0.055, 0.385]) {
      k.box(0.43, 0.03, 0.34, _woodTint, 0, y, 0, tex: 'wood', map: _grain);
    }
    k.box(
      0.43,
      0.04,
      0.03,
      0xFFD8C4AC,
      0,
      0.02,
      0.155,
      tex: 'wood',
      map: _grain,
    );
    k.box(
      0.43,
      0.75,
      0.01,
      0xFFC8B4A0,
      0,
      0.375,
      -0.17,
      tex: 'wood',
      map: _grain,
    );
    k.box(
      0.30,
      0.24,
      0.26,
      _white,
      0,
      0.192,
      0.0,
      tex: 'beanbag_canvas',
      map: const TexMap(0.55, 0.55),
    );
    k.box(0.10, 0.03, 0.008, _ink, 0, 0.25, 0.134);
    for (final (i, (c, h)) in const [
      (0xFFF0509A, 0.24),
      (0xFF8C58C8, 0.26),
      (0xFFB8E040, 0.22),
      (0xFF38B8D0, 0.25),
      (0xFFFFB040, 0.21),
    ].indexed) {
      k.box(
        0.045,
        h,
        0.22,
        c,
        -0.16 + i * 0.058,
        0.402 + h / 2,
        0.02,
        tex: 'worn',
        map: _grain,
      );
    }
  }, tags: const RoomTags(surfaceTop: 0.78)),
  // A lidded canvas box.
  RoomObjectType(
    'skBox',
    'Storage box',
    'Storage',
    1,
    1,
    0.30,
    (k) {
      k.box(
        0.38,
        0.26,
        0.32,
        _white,
        0,
        0.13,
        0,
        tex: 'beanbag_canvas',
        map: const TexMap(0.55, 0.55),
      );
      k.box(
        0.392,
        0.04,
        0.332,
        0xFFDCE8C4,
        0,
        0.282,
        0,
        tex: 'beanbag_canvas',
        map: const TexMap(0.55, 0.55),
      );
      k.box(0.12, 0.035, 0.008, _ink, 0, 0.17, 0.164);
    },
    small: true,
    tags: const RoomTags(storage: true),
  ),
  // A purple CRT: a deep tapered shell, the picture set back in its
  // bezel (it glows while on), two knobs.
  RoomObjectType(
    'skCrt',
    'CRT',
    'Electronics',
    1,
    1,
    0.38,
    (k) {
      const c = 0xFF9A58D0;
      void b(double w, double h, double d, double x, double y, double z) =>
          k.box(w, h, d, c, x, y, z, tex: 'plastic', map: _grain);
      b(0.34, 0.28, 0.16, 0, 0.19, -0.02);
      b(0.24, 0.20, 0.09, 0, 0.19, -0.145);
      b(0.44, 0.06, 0.06, 0, 0.35, 0.09);
      b(0.44, 0.08, 0.06, 0, 0.04, 0.09);
      for (final s in [-1.0, 1.0]) {
        b(0.06, 0.24, 0.06, s * 0.19, 0.20, 0.09);
      }
      k.box(
        0.316,
        0.236,
        0.012,
        _white,
        0,
        0.20,
        0.076,
        group: 'glow',
        tex: 'crt_screen',
        map: const TexMap(0.316, 0.236, u0: -0.158, v0: 0.118),
      );
      k.box(0.03, 0.02, 0.012, 0xFFB8EC4A, 0.12, 0.04, 0.126);
      k.box(0.03, 0.02, 0.012, 0xFFF0509A, 0.165, 0.04, 0.126);
    },
    small: true,
    tags: const RoomTags(
      light: LightTag(0, 0.2, 0.25, colour: 0xFF9AD0F0, range: 2.5),
      stateList: ['off', 'on', 'static'],
    ),
  ),
  // A games console with its lid and ports.
  RoomObjectType('skConsole', 'Console', 'Electronics', 1, 1, 0.085, (k) {
    k.box(
      0.30,
      0.07,
      0.24,
      0xFFE8E0D8,
      0,
      0.035,
      0,
      tex: 'plastic',
      map: _grain,
    );
    k.mesh(
      cylinderMesh(0.085, 0.01, segments: 12),
      0xFFC8C0CC,
      at: Vector3(-0.05, 0.072, -0.02),
    );
    k.box(0.03, 0.012, 0.03, 0xFFF0509A, 0.10, 0.078, 0.06);
    for (final x in [-0.06, 0.06]) {
      k.box(0.05, 0.02, 0.008, _ink, x, 0.03, 0.124);
    }
  }, small: true),
  // A gamepad with a cable trailing back.
  RoomObjectType('skGamepad', 'Gamepad', 'Electronics', 1, 1, 0.04, (k) {
    const c = 0xFFE8E0E0;
    k.box(0.14, 0.028, 0.07, c, 0, 0.014, 0, tex: 'plastic', map: _grain);
    for (final s in [-1.0, 1.0]) {
      k.box(
        0.05,
        0.032,
        0.08,
        c,
        s * 0.075,
        0.016,
        0.01,
        tex: 'plastic',
        map: _grain,
      );
    }
    k.box(0.036, 0.006, 0.012, _ink, -0.03, 0.033, 0);
    k.box(0.012, 0.010, 0.036, _ink, -0.03, 0.035, 0);
    for (final (x, z, col) in const [
      (0.02, 0.0, 0xFFF0509A),
      (0.04, 0.0, 0xFFB8EC4A),
      (0.03, -0.012, 0xFF38B8D0),
      (0.03, 0.012, 0xFFFFD84A),
    ]) {
      k.box(0.01, 0.007, 0.01, col, x, 0.0315, z);
    }
    k.box(0.012, 0.010, 0.175, 0xFF6A6470, 0, 0.005, -0.1175);
    k.box(0.15, 0.010, 0.012, 0xFF6A6470, 0.081, 0.005, -0.199);
  }, small: true),
  // A traffic-cone lamp: a black base, a striped cone that glows.
  RoomObjectType(
    'skConeLamp',
    'Cone lamp',
    'Lights',
    1,
    1,
    0.34,
    (k) {
      k.box(0.20, 0.03, 0.20, _ink, 0, 0.015, 0);
      double r(double y) => 0.085 - (y - 0.032) / 0.308 * 0.065;
      const bands = [0.032, 0.10, 0.15, 0.22, 0.26, 0.34];
      for (var i = 0; i + 1 < bands.length; i++) {
        final y0 = bands[i], y1 = bands[i + 1];
        k.mesh(
          _loft(
            [_Ring(y0, r(y0), r(y0)), _Ring(y1, r(y1), r(y1))],
            8,
            apexY: i == bands.length - 2 ? y1 : null,
          ),
          i.isOdd ? 0xFFF4EEDC : 0xFFFF8A2A,
          group: 'glow',
        );
      }
    },
    small: true,
    tags: const RoomTags(
      light: LightTag(0, 0.2, 0, colour: 0xFFFFA050, range: 3),
    ),
  ),
  // A potted plant: a terracotta pot, soil, six leaves from a ring.
  RoomObjectType('skPlant', 'Leafy plant', 'Plants', 1, 1, 0.32, (k) {
    k.mesh(
      _loft(
        const [
          _Ring(0, 0.085, 0.085),
          _Ring(0.13, 0.105, 0.105),
          _Ring(0.13, 0.117, 0.117),
          _Ring(0.16, 0.117, 0.117),
          _Ring(0.16, 0.098, 0.098),
          _Ring(0.148, 0.098, 0.098),
        ],
        8,
        apexY: 0.148,
      ),
      0xFFD0683E,
      tex: 'worn',
      map: _grain,
    );
    k.mesh(
      cylinderMesh(0.09, 0.004, segments: 8),
      0xFF4A3424,
      at: Vector3(0, 0.150, 0),
    );
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3 + 0.2;
      final tilt = i.isEven ? 0.5 : 0.78, len = i.isEven ? 0.17 : 0.14;
      const r0 = 0.07, d = 0.008;
      k.box(
        0.06,
        len,
        d,
        i.isEven ? 0xFF5AB04A : 0xFF3E8A3A,
        math.sin(a) * (r0 + math.sin(tilt) * len / 2),
        0.154 + math.cos(tilt) * len / 2 + d / 2 * math.sin(tilt) + 0.002,
        math.cos(a) * (r0 + math.sin(tilt) * len / 2),
        turnY: a,
        turnX: tilt,
      );
    }
  }, small: true),
  _floorCloth('skTee', 'Tee on the floor', 'tee', 1, 0.15),
  _floorCloth('skSocks', 'Socks on the floor', 'socks', 1, -0.3),
  _floorCloth('skHoodie', 'Hoodie on the floor', 'jacket', 2, -0.2),
  // Wall things.
  RoomObjectType('skDeckRack', 'Deck rack', 'Wall', 3, 1, 1.93, (k) {
    k.box(
      1.30,
      0.07,
      0.03,
      _woodTint,
      0,
      1.895,
      0.025,
      tex: 'wood',
      map: _grain,
    );
    for (final (i, kind) in const ['alien', 'star', 'wave'].indexed) {
      final x = -0.40 + i * 0.40;
      k.box(0.025, 0.025, 0.05, _darkMetal, x, 1.88, 0.065);
      _deck(k, kind, x, 1.84);
    }
  }, mount: RoomMount.wall),
  for (final kind in const ['alien', 'star', 'wave'])
    RoomObjectType('skDeck_$kind', 'Deck: $kind', 'Wall', 1, 1, 1.80, (k) {
      k.box(0.025, 0.025, 0.05, _darkMetal, 0, 1.78, 0.035);
      _deck(k, kind, 0, 1.75);
    }, mount: RoomMount.wall),
  _poster2('skater', 2, 1.55),
  _poster2('flame', 1, 1.45),
  _poster2('cat', 1, 1.5),
  _poster2('bridge', 1, 1.5),
  _poster2('bolt', 1, 1.3),
  _poster2('star', 1, 1.75),
  _sticker('alien', 1.1),
  _sticker('bolt', 0.95),
  _sticker('star', 1.7),
  _sticker('sun', 1.2),
  _sticker('wave', 1.0),
  RoomObjectType(
    'skGraffiti',
    'Graffiti piece',
    'Wall',
    3,
    1,
    1.67,
    (k) => k.mesh(
      _cutout(roomTexture('graffiti')!, _m(84), _m(46)),
      _white,
      at: Vector3(0, 0.95, 0.01),
      tex: 'graffiti',
      map: const TexMap.mesh(),
    ),
    mount: RoomMount.wall,
  ),
  // A wall shelf on two brackets, a canvas box, books and a trailing
  // vine on it.
  RoomObjectType('skWallShelf', 'Wall shelf', 'Wall', 2, 1, 1.80, (k) {
    k.box(
      0.80,
      0.03,
      0.20,
      _woodTint,
      0,
      1.615,
      0.11,
      tex: 'wood',
      map: _grain,
    );
    for (final s in [-1.0, 1.0]) {
      k.box(0.02, 0.14, 0.015, _darkMetal, s * 0.3, 1.53, 0.0175);
      k.box(0.02, 0.02, 0.17, _darkMetal, s * 0.3, 1.59, 0.11);
    }
    k.box(
      0.24,
      0.16,
      0.16,
      _white,
      -0.2,
      1.712,
      0.11,
      tex: 'beanbag_canvas',
      map: const TexMap(0.55, 0.55),
    );
    for (final (i, (w, c, x)) in const [
      (0.20, 0xFFF0509A, 0.10),
      (0.18, 0xFF8C58C8, 0.11),
      (0.19, 0xFFB8E040, 0.095),
    ].indexed) {
      k.box(
        w,
        0.035,
        0.14 - i * 0.01,
        c,
        x,
        1.6495 + i * 0.037,
        0.11,
        tex: 'worn',
        map: _grain,
      );
    }
    k.mesh(
      _loft(
        const [_Ring(1.632, 0.045, 0.045), _Ring(1.71, 0.055, 0.055)],
        8,
        apexY: 1.70,
      ),
      0xFFD0683E,
      at: Vector3(0.31, 0, 0.11),
      tex: 'worn',
      map: _grain,
    );
    k.box(0.006, 0.36, 0.006, 0xFF3E8A3A, 0.33, 1.44, 0.215);
    for (var i = 0; i < 5; i++) {
      k.box(
        0.05,
        0.05,
        0.008,
        i.isEven ? 0xFF5AB04A : 0xFF3E8A3A,
        0.33 + (i.isEven ? -0.025 : 0.025),
        1.58 - i * 0.06,
        0.225,
      );
    }
  }, mount: RoomMount.wall),
];
