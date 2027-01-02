// Voxel versions of the effects: the same particles as the flipbook
// ([particlesAt]), lifted off the flat billboard into 3D and drawn as
// small glowing cubes, one cube about one PS1 pixel of the flipbook.
//
// The time-based description is the effect itself plus how each emitter is
// lifted into depth ([VoxelLift], chosen from the emitter unless
// [voxelHints] says otherwise). Space: metres, +y up, +x right (an aimed
// effect points along +x), +z toward the camera, the origin at the pivot.
import 'dart:math' as math;
import 'dart:typed_data';

import 'batch3.dart' show batch3Field;
import 'effect.dart';
import 'field.dart';
import 'library.dart';
import 'light.dart';
import 'magic.dart';
import 'render.dart';
import 'smoke.dart';

/// Library effects that are not battle effects (field and world: dust,
/// save points, markers; the smoke family): no voxel versions.
final _notBattle = {
  smokePuff.name,
  for (final fx in smokeEffects) fx.name,
  for (final fx in batch3Field) fx.name,
  'quest_marker_bounce',
  'interact_sparkle',
  'save_crystal_glow',
  for (final fx in fieldEffects) fx.name,
};

/// The battle effects after the magic batch, in library order; they get
/// voxel versions in batches of 12 ([voxelBatch]).
List<VfxEffect> get voxelBattleRest => [
  for (final fx in vfxLibrary)
    if (!_notBattle.contains(fx.name) &&
        !magicEffects.any((m) => m.name == fx.name))
      fx,
];

/// Voxel batch [n]: 0 is the magic batch, 1.. twelve each of
/// [voxelBattleRest].
List<VfxEffect> voxelBatch(int n) => n == 0
    ? magicEffects
    : voxelBattleRest.skip((n - 1) * 12).take(12).toList();

/// How many batches after magic have been checked.
const voxelBatchesDone = 8;

/// The effects that have voxel versions (checked on review sheets): the
/// battle effects and step 18's field effects.
List<VfxEffect> get voxelEffects => [
  for (var n = 0; n <= voxelBatchesDone; n++) ...voxelBatch(n),
  ...fieldVoxelEffects,
];

/// How an emitter's flat particles get depth.
enum VoxelLift {
  /// Turned round the upright axis through the pivot, each particle by its
  /// own angle: bursts become balls, rows become discs.
  revolve,

  /// Turned round the aim axis (+x) a little each way: jets become cones,
  /// and what floats up still floats up.
  aim,

  /// Kept in the picture's plane (paths: slashes, beams, smoke ropes).
  planar,

  /// A flattened ring or circle lies on the ground (its squashed height
  /// becomes depth); ring sprites lie flat.
  ground,

  /// The whole picture laid flat on the ground: its up becomes away from
  /// the camera (-z), so arrows drawn pointing right lie along +x.
  flat,

  /// Weather ([VfxEffect.tile]): each particle at its own depth through
  /// the tile's cube, every cube wrapped round the cube's sides.
  scatter,
}

/// A per-effect change to the automatic lifting.
class VoxelHint {
  const VoxelHint({
    this.lifts = const {},
    this.cellScale = 1,
    this.bubbles = false,
    this.skip = const {},
    this.opaque = const {},
  });

  /// Emitters whose round sprites (dot, puff, billow) stay as solid as
  /// their colour says instead of thinning through their depth (by
  /// index): bodies rather than glows.
  final Set<int> opaque;

  /// Emitters left out of the voxels (by index): layers that only help
  /// the flat picture, such as a dark rim under a smoke ring.
  final Set<int> skip;

  /// Ring sprites are bubbles: hollow balls.
  final bool bubbles;

  /// Lift by emitter index.
  final Map<int, VoxelLift> lifts;

  /// Cube size relative to the automatic one (one flipbook pixel).
  final double cellScale;
}

/// Tuning for effects the automatic lift does not suit.
const voxelHints = <String, VoxelHint>{
  // The ring and its sparks lie on the ground.
  'poison_bubbles': VoxelHint(bubbles: true),
  // The smoke rings' dark under-rims (for light rooms) would swallow the
  // rings in depth.
  'vape_ring_shot_cast': VoxelHint(skip: {0}),
  'vape_ring_barrage_cast': VoxelHint(skip: {0, 2, 4, 6, 8}),
  'vape_french_inhale': VoxelHint(skip: {0, 1, 2, 6}),
  // The jellyfish's bell is a body, not a glow.
  'vape_jellyfish_cast': VoxelHint(opaque: {0}),
  'magic_ring': VoxelHint(lifts: {0: VoxelLift.ground, 1: VoxelLift.ground}),
  // Field: the save point's ring halo only helps the flipbook; the exit
  // arrows lie flat; the exit edge is a curtain in its
  // plane.
  'save_point_glow': VoxelHint(skip: {0}),
  'exit_arrows': VoxelHint(
    lifts: {0: VoxelLift.flat, 1: VoxelLift.flat, 2: VoxelLift.flat},
  ),
  'exit_edge': VoxelHint(lifts: {0: VoxelLift.planar, 1: VoxelLift.planar}),
};

/// The lift used for emitter [i] of [fx].
VoxelLift voxelLift(VfxEffect fx, int i) {
  if (fx.tile) return VoxelLift.scatter;
  final h = voxelHints[fx.name]?.lifts[i];
  if (h != null) return h;
  if (fx.flat) return VoxelLift.flat;
  final e = fx.emitters[i];
  if (e.flatten > 0 &&
      (e.shape == EmitterShape.ring || e.shape == EmitterShape.circle)) {
    return VoxelLift.ground;
  }
  // Letters face the camera, as written.
  if (e.sprite == SpriteShape.letterZ) return VoxelLift.planar;
  if (e.orbit != 0 || e.drift != 0) return VoxelLift.planar;
  if (fx.aimDegrees != null) return VoxelLift.aim;
  return VoxelLift.revolve;
}

/// Cube size in metres: one pixel of the 64-pixel flipbook (it is drawn
/// at half resolution, so 32 across the frame).
double voxelCell(VfxEffect fx) =>
    fx.billboardMetres /
    (64 / fx.pixelScale) *
    (voxelHints[fx.name]?.cellScale ?? 1);

/// A tile effect's cube in cells: the lowest cell index on x, y and z,
/// and how many cells it is a side (cells wrap round it).
(List<int>, int) voxelTileCells(VfxEffect fx) {
  final cell = voxelCell(fx), b = fx.billboardMetres;
  final n = (b / cell).round();
  return (
    [
      (-fx.pivotX * b / cell).round(),
      (-(1 - fx.pivotY) * b / cell).round(),
      -n ~/ 2,
    ],
    n,
  );
}

/// One frame of cubes: cell (i, j, k) of [cell] metres has its centre at
/// (i, j, k) * cell. Colours are 0xFFRRGGBB in 15-bit steps (as the PS1).
class VoxelFrame {
  VoxelFrame(this.cell, this.ijk, this.colours, [this.glows]);
  final double cell;
  final Int32List ijk;
  final Uint32List colours;

  /// Which cubes glow by themselves (1) and which take the scene's light
  /// (0), of an effect with both; null for any other.
  final Uint8List? glows;
  int get length => colours.length;
}

// ---- vectors ------------------------------------------------------------------

class _V {
  const _V(this.x, this.y, this.z);
  final double x, y, z;
  _V operator +(_V o) => _V(x + o.x, y + o.y, z + o.z);
  _V operator -(_V o) => _V(x - o.x, y - o.y, z - o.z);
  _V operator *(double s) => _V(x * s, y * s, z * s);
  double dot(_V o) => x * o.x + y * o.y + z * o.z;
  double get length => math.sqrt(x * x + y * y + z * z);
  _V get unit {
    final l = length;
    return l < 1e-9 ? const _V(1, 0, 0) : this * (1 / l);
  }

  _V cross(_V o) => _V(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);
}

double _hash(double x) {
  final h = math.sin(x) * 43758.5453;
  return h - h.floorToDouble();
}

/// Two directions across [d].
(_V, _V) _across(_V d) {
  final u = d
      .cross(d.y.abs() > 0.9 ? const _V(1, 0, 0) : const _V(0, 1, 0))
      .unit;
  return (u, d.cross(u).unit);
}

// ---- the grid being filled ----------------------------------------------------

class _Grid {
  _Grid(this.cell, this.additive);
  final double cell;
  final bool additive;

  /// A tile effect's cube: its lowest cell on each axis and its size in
  /// cells; cells outside wrap round into it. Null: no wrapping.
  List<int>? wrapLo;
  int wrapN = 0;

  /// Whether y wraps too (not on a ground strip).
  bool wrapY = true;
  final r = <int, double>{}, g = <int, double>{}, b = <int, double>{};
  final a = <int, double>{};

  /// How much of each cell glows by itself (times its opacity); null:
  /// not asked for.
  Map<int, double>? l;
  double glow = 0;

  // Colour and opacity of the particle being stamped.
  double cr = 1, cg = 1, cb = 1, ca = 1, _ca0 = 1;

  /// The particle being stamped keeps its opacity ([VoxelHint.opaque]).
  bool keepOpaque = false;
  final _done = <int>{};

  /// For a solid of radius [rad] metres: thins its opacity so that, seen
  /// through its depth, it covers about as much as the flat sprite does.
  void solid(double rad) {
    if (keepOpaque) return;
    final n = math.max(1.0, 1.5 * rad / cell);
    ca = 1 - math.pow(1 - _ca0.clamp(0.0, 0.999), 1 / n).toDouble();
  }

  static int key(int i, int j, int k) =>
      ((i + 512) << 20) | ((j + 512) << 10) | (k + 512);

  void begin(double rr, double gg, double bb, double aa) {
    cr = rr;
    cg = gg;
    cb = bb;
    ca = _ca0 = aa;
    _done.clear();
  }

  /// Fills one cell once per particle.
  void put(int i, int j, int k) {
    final w = wrapLo;
    if (w != null) {
      i = w[0] + (i - w[0]) % wrapN;
      if (wrapY) j = w[1] + (j - w[1]) % wrapN;
      k = w[2] + (k - w[2]) % wrapN;
    }
    final kk = key(i, j, k);
    if (!_done.add(kk)) return;
    if (additive) {
      r[kk] = (r[kk] ?? 0) + cr * ca;
      g[kk] = (g[kk] ?? 0) + cg * ca;
      b[kk] = (b[kk] ?? 0) + cb * ca;
    } else {
      final o = a[kk] ?? 0;
      r[kk] = cr * ca + (r[kk] ?? 0) * (1 - ca);
      g[kk] = cg * ca + (g[kk] ?? 0) * (1 - ca);
      b[kk] = cb * ca + (b[kk] ?? 0) * (1 - ca);
      a[kk] = ca + o * (1 - ca);
      l?[kk] = glow * ca + (l![kk] ?? 0) * (1 - ca);
    }
  }

  /// A ball of radius [rad] metres (at least one cell).
  void ball(_V c, double rad) {
    final ci = (c.x / cell).round(),
        cj = (c.y / cell).round(),
        ck = (c.z / cell).round();
    final n = (rad / cell).floor();
    if (n <= 0) return put(ci, cj, ck);
    final lim = (rad / cell) * (rad / cell);
    for (var di = -n; di <= n; di++) {
      for (var dj = -n; dj <= n; dj++) {
        for (var dk = -n; dk <= n; dk++) {
          final x = (ci + di) * cell - c.x,
              y = (cj + dj) * cell - c.y,
              z = (ck + dk) * cell - c.z;
          if ((x * x + y * y + z * z) / (cell * cell) <= lim + 0.25) {
            put(ci + di, cj + dj, ck + dk);
          }
        }
      }
    }
  }

  /// A tapered line from [p] (radius [r0]) to [q] (radius [r1]).
  void line(_V p, _V q, double r0, double r1) {
    final d = q - p;
    final n = math.max(1, (d.length / (cell * 0.5)).ceil());
    for (var s = 0; s <= n; s++) {
      final f = s / n;
      ball(p + d * f, r0 + (r1 - r0) * f);
    }
  }

  /// A circle of radius [rad] in the plane of [u] and [v], [th] thick.
  void ring(_V c, _V u, _V v, double rad, double th) {
    final n = math.max(8, (2 * math.pi * rad / (cell * 0.5)).ceil());
    for (var s = 0; s < n; s++) {
      final a = s / n * 2 * math.pi;
      ball(c + u * (math.cos(a) * rad) + v * (math.sin(a) * rad), th);
    }
  }

  /// A hollow ball of radius [rad], [th] thick.
  void shell(_V c, double rad, double th) {
    final n = ((rad + th) / cell).ceil();
    final ci = (c.x / cell).round(),
        cj = (c.y / cell).round(),
        ck = (c.z / cell).round();
    for (var di = -n; di <= n; di++) {
      for (var dj = -n; dj <= n; dj++) {
        for (var dk = -n; dk <= n; dk++) {
          final x = (ci + di) * cell - c.x,
              y = (cj + dj) * cell - c.y,
              z = (ck + dk) * cell - c.z;
          final d = math.sqrt(x * x + y * y + z * z);
          if ((d - rad).abs() <= math.max(th, cell * 0.55)) {
            put(ci + di, cj + dj, ck + dk);
          }
        }
      }
    }
  }

  /// A filled disc facing [nrm].
  void disc(_V c, _V nrm, double rad) {
    final (u, v) = _across(nrm);
    final n = math.max(1, (rad / (cell * 0.5)).ceil());
    for (var a = -n; a <= n; a++) {
      for (var bb = -n; bb <= n; bb++) {
        final x = a / n * rad, y = bb / n * rad;
        if (x * x + y * y <= rad * rad) ball(c + u * x + v * y, 0);
      }
    }
  }

  /// A jagged line along [d] from [p], [len] long, kinked across [u]/[v].
  void jag(
    _V p,
    _V d,
    _V u,
    _V v,
    double len,
    double amp,
    double lump,
    double th, {
    bool pinEnds = true,
    double depth = 1,
  }) {
    const segs = 6;
    _V at(int n) {
      final f = n / segs;
      final pin = pinEnds && (n == 0 || n == segs);
      final ou = pin ? 0.0 : (_hash(lump * 7.1 + n * 12.9) - 0.5) * amp;
      final ov = pin ? 0.0 : (_hash(lump * 3.3 + n * 5.7) - 0.5) * amp * depth;
      return p + d * (len * f) + u * ou + v * ov;
    }

    for (var n = 0; n < segs; n++) {
      line(at(n), at(n + 1), th, th);
    }
  }
}

// ---- lifting and stamping -----------------------------------------------------------------

/// Draws [p] into [grid] as its sprite, lifted by [lift].
void _stamp(_Grid grid, VfxEffect fx, FxParticle p, VoxelLift lift) {
  final em = fx.emitters[p.emitter];
  // Each particle's own turn into depth.
  final phi = _hash(p.index * 1.618 + p.emitter * 7.77 + 0.31) * 2 * math.pi;
  _V pos, vel;
  _V Function(double, double) dir2; // a flat (x, y) direction in 3D
  switch (lift) {
    case VoxelLift.revolve:
      final c = math.cos(phi), s = math.sin(phi);
      pos = _V(p.x * c, p.y, p.x * s);
      vel = _V(p.vx * c, p.vy, p.vx * s);
      dir2 = (x, y) => _V(x * c, y, x * s);
    case VoxelLift.aim:
      final w = (phi / math.pi - 1) * 1.0, c = math.cos(w), s = math.sin(w);
      pos = _V(p.x, p.y * c, p.y * s);
      vel = _V(p.vx, p.vy * c, p.vy * s);
      dir2 = (x, y) => _V(x, y * c, y * s);
    case VoxelLift.planar:
      pos = _V(p.x, p.y, 0);
      vel = _V(p.vx, p.vy, 0);
      dir2 = (x, y) => _V(x, y, 0);
    case VoxelLift.flat:
      pos = _V(p.x, 0, -p.y);
      vel = _V(p.vx, 0, -p.vy);
      dir2 = (x, y) => _V(x, 0, -y);
    case VoxelLift.scatter:
      final b = fx.billboardMetres;
      pos = _V(p.x, p.y, (_hash(p.index * 2.399 + 0.7) - 0.5) * b);
      vel = _V(p.vx, p.vy, 0);
      dir2 = (x, y) => _V(x, y, 0);
    case VoxelLift.ground:
      final local = p.spawnY - em.offsetY;
      pos = _V(p.x, p.y - local, -local / (em.flatten > 0 ? em.flatten : 1));
      vel = _V(p.vx, p.vy, 0);
      dir2 = (x, y) => _V(x, y, 0);
  }
  final r = p.radius;
  final cell = grid.cell;
  final th = cell * 0.5;
  // The sprite's own direction (screen angle, y down) and its motion.
  final along = dir2(math.cos(p.angle), -math.sin(p.angle)).unit;
  final moving = vel.length > 1e-6 ? vel.unit : along;
  final up = dir2(0, 1).unit;
  final depth = along.cross(up).length > 0.1
      ? along.cross(up).unit
      : const _V(0, 0, 1);
  grid
    ..begin(p.r, p.g, p.b, p.alpha)
    ..keepOpaque = voxelHints[fx.name]?.opaque.contains(p.emitter) ?? false;
  switch (em.sprite) {
    case SpriteShape.dot
        when r >= 4 * cell && em.colour.any((k) => k.value >>> 24 >= 0xF0):
      // A big flash: a solid core that shrinks as it fades (thinned
      // through its depth it would be a cloud of loose cubes).
      final a = p.alpha.clamp(0.0, 1.0);
      grid
        ..ca = math.max(a, 0.75)
        ..ball(pos, r * math.sqrt(a));
    case SpriteShape.dot:
      grid
        ..solid(r)
        ..ball(pos, r);
    case SpriteShape.puff:
      grid
        ..solid(r * 0.85)
        ..ball(pos, r * 0.85);
    case SpriteShape.star:
      grid.ball(pos, r * 0.18);
      for (final a in [
        const _V(1, 0, 0),
        const _V(0, 1, 0),
        const _V(0, 0, 1),
      ]) {
        grid.line(pos - a * r, pos + a * r, th, th);
      }
    case SpriteShape.streak:
      grid.line(pos, pos - moving * r, th, th);
    case SpriteShape.ring when voxelHints[fx.name]?.bubbles ?? false:
      grid.shell(pos, r, th);
    case SpriteShape.ring when lift == VoxelLift.ground:
      grid.ring(pos, const _V(1, 0, 0), const _V(0, 0, 1), r, th);
    case SpriteShape.ring:
      grid.ring(pos, along, up.cross(along).length > 0.1 ? up : depth, r, th);
    case SpriteShape.billow:
      grid
        ..solid(r)
        ..ball(pos, r * 0.72);
      for (var n = 0; n < 4; n++) {
        final a = p.lump + n * math.pi / 2;
        grid.ball(
          pos +
              _V(
                math.cos(a) * r * 0.45,
                (n.isEven ? 0.2 : -0.1) * r,
                math.sin(a) * r * 0.45,
              ),
          r * 0.45,
        );
      }
    case SpriteShape.torus:
      final (u, v) = _across(moving);
      grid.ring(pos, u, v, r * 0.68, r * 0.3);
    case SpriteShape.flame:
      grid.line(pos - moving * (0.6 * r), pos, r * 0.3, r * 0.55);
      grid.line(pos, pos + moving * (1.3 * r), r * 0.55, 0);
    case SpriteShape.drop:
      grid.line(pos - moving * (1.9 * r), pos, 0, r * 0.75);
      grid.line(pos, pos + moving * (0.4 * r), r * 0.75, r * 0.5);
    case SpriteShape.shard:
      grid.line(
        pos - moving * (0.55 * r),
        pos - moving * (0.1 * r),
        th,
        r * 0.34,
      );
      grid.line(pos - moving * (0.1 * r), pos + moving * r, r * 0.34, 0);
    case SpriteShape.bolt:
      // Hangs up from the particle, as the flipbook's bolt: zigzags
      // across the picture, only a little in depth; a thin core (the
      // flipbook's bright middle).
      final u = dir2(1, 0).unit;
      grid.jag(
        pos,
        const _V(0, 1, 0),
        u,
        u.cross(const _V(0, 1, 0)).unit,
        2 * r,
        0.9 * r,
        p.lump,
        math.max(th, 0.06 * r),
        pinEnds: false,
        depth: 0.3,
      );
    case SpriteShape.zap:
      final (u, v) = _across(moving);
      grid.jag(pos - moving * r, moving, u, v, 2 * r, 0.8 * r, p.lump, th);
    case SpriteShape.rock:
      grid.ball(pos, r * 0.75);
      grid.ball(
        pos + _V(math.cos(p.lump), 0.3, math.sin(p.lump)) * (r * 0.35),
        r * 0.5,
      );
    case SpriteShape.feather:
      grid.line(pos - along * r, pos + along * r, r * 0.25, th);
    case SpriteShape.arrow:
    case SpriteShape.bigArrow:
      final side = moving.cross(depth).length > 0.1
          ? moving.cross(depth).unit
          : up;
      final w = em.sprite == SpriteShape.bigArrow ? math.max(th, r * 0.14) : th;
      grid.line(
        pos + moving * r,
        pos + moving * (-0.1 * r) + side * (0.8 * r),
        w,
        w,
      );
      grid.line(
        pos + moving * r,
        pos + moving * (-0.1 * r) - side * (0.8 * r),
        w,
        w,
      );
      grid.line(pos + moving * r, pos - moving * r, w, w);
    case SpriteShape.coin:
      // Flips round its own level axis, as the flipbook's coin.
      final flat = dir2(1, 0).cross(up).unit;
      grid.disc(pos, up * math.cos(p.angle) + flat * math.sin(p.angle), r);
    case SpriteShape.crest:
      final side = moving.cross(depth).length > 0.1
          ? moving.cross(depth).unit
          : up;
      _V at(double k) {
        final a = -0.6 * math.pi + k * 1.5 * math.pi, rc = r * (0.62 - 0.3 * k);
        return pos + moving * (math.cos(a) * rc) + side * (math.sin(a) * rc);
      }
      for (var n = 0; n < 8; n++) {
        grid.line(
          at(n / 8),
          at((n + 1) / 8),
          r * 0.3 * (1 - n / 8) + th * 0.5,
          r * 0.3 * (1 - (n + 1) / 8) + th * 0.5,
        );
      }
    case SpriteShape.hex:
      final u = along, v = up.cross(along).length > 0.1 ? up : depth;
      _V at(int n) =>
          pos +
          u * (math.cos(n * math.pi / 3) * r) +
          v * (math.sin(n * math.pi / 3) * r);
      for (var n = 0; n < 6; n++) {
        grid.line(at(n), at(n + 1), th, th);
      }
    case SpriteShape.letterZ:
      final u = dir2(1, 0).unit, v = up;
      final a = pos + u * -r + v * r, b = pos + u * r + v * r;
      final c = pos + u * -r + v * -r, d = pos + u * r + v * -r;
      grid.line(a, b, th, th);
      grid.line(b, c, th, th);
      grid.line(c, d, th, th);
    // (The later shapes, by their bulk.)
    case SpriteShape.square:
    case SpriteShape.blot:
    case SpriteShape.cog:
    case SpriteShape.eye:
    case SpriteShape.moth:
    case SpriteShape.card:
    case SpriteShape.bubble:
      grid.ball(pos, r * 0.7);
    case SpriteShape.scrawl:
    case SpriteShape.sign:
    case SpriteShape.crack:
    case SpriteShape.web:
    case SpriteShape.spiral:
      for (final a in [
        const _V(1, 0, 0),
        const _V(0, 1, 0),
        const _V(0, 0, 1),
      ]) {
        grid.line(pos - a * (r * 0.8), pos + a * (r * 0.8), th, th);
      }
    case SpriteShape.bar:
      final u = dir2(1, 0).unit;
      grid.line(pos - u * r, pos + u * r, th, th);
    case SpriteShape.drip:
      grid.line(pos, pos - up * (1.4 * r), th, th);
      grid.ball(pos - up * (1.2 * r), r * 0.2);
    case SpriteShape.hand:
      grid.ball(pos - moving * (0.3 * r), r * 0.36);
      grid.line(pos, pos + moving * r, r * 0.2, th);
      grid.line(
        pos - moving * (0.5 * r),
        pos - moving * (1.45 * r),
        r * 0.17,
        th,
      );
    case SpriteShape.thread:
      grid.line(pos + moving * (0.45 * r), pos - moving * (1.45 * r), th, th);
  }
}

const _bayer3 = [0, 4, 6, 2, 5, 1, 3, 7];

int _q5(double c) {
  final v = (c.clamp(0.0, 1.0) * 31).round();
  return (v << 3) | (v >> 2);
}

/// The cubes of [fx] at [t] seconds.
VoxelFrame voxelFrame(VfxEffect fx, double t) {
  final cell = voxelCell(fx);
  final grid = _Grid(cell, fx.blend == BlendMode.additive);
  if (fx.tile) {
    final (lo, n) = voxelTileCells(fx);
    grid
      ..wrapLo = lo
      ..wrapN = n
      ..wrapY = !fx.strip;
  }
  final lifts = [for (var i = 0; i < fx.emitters.length; i++) voxelLift(fx, i)];
  final skip = voxelHints[fx.name]?.skip ?? const <int>{};
  final mixed = pictureLight(fx) == PictureLight.mixed;
  final lights = [for (final e in fx.emitters) layerLight(fx, e)];
  if (mixed) grid.l = {};
  final glows = <int>[];
  for (final p in particlesAt(fx, t)) {
    if (skip.contains(p.emitter)) continue;
    grid.glow = lights[p.emitter].at(p.life);
    _stamp(grid, fx, p, lifts[p.emitter]);
  }
  final ijk = <int>[], cols = <int>[];
  for (final kk in grid.r.keys) {
    final i = ((kk >> 20) & 1023) - 512,
        j = ((kk >> 10) & 1023) - 512,
        k = (kk & 1023) - 512;
    var r = grid.r[kk]!, g = grid.g[kk]!, b = grid.b[kk]!;
    double a;
    if (grid.additive) {
      a = math.min(1.0, math.max(r, math.max(g, b)));
    } else {
      a = grid.a[kk]!;
    }
    // Ordered (dithered) thinning of faint cells, PS1 style.
    final th =
        0.2 +
        0.6 * (_bayer3[(i & 1) | ((j & 1) << 1) | ((k & 1) << 2)] + 0.5) / 8;
    if (a < th) continue;
    if (grid.additive) {
      r = math.min(r, 1.0) / a;
      g = math.min(g, 1.0) / a;
      b = math.min(b, 1.0) / a;
    } else {
      r /= a;
      g /= a;
      b /= a;
    }
    ijk.addAll([i, j, k]);
    if (mixed) glows.add(grid.l![kk]! / grid.a[kk]! >= 0.5 ? 1 : 0);
    cols.add(0xFF000000 | (_q5(r) << 16) | (_q5(g) << 8) | _q5(b));
  }
  return VoxelFrame(
    cell,
    Int32List.fromList(ijk),
    Uint32List.fromList(cols),
    mixed ? Uint8List.fromList(glows) : null,
  );
}

/// Every frame of [fx] as cubes, at the flipbook's frame times.
List<VoxelFrame> voxelFrames(VfxEffect fx) => [
  for (var i = 0; i < fx.frames; i++) voxelFrame(fx, i / fx.fps),
];

// ---- meshes ----------------------------------------------------------------------

/// Triangles of one frame: neighbouring faces of one colour merged into
/// rectangles, faces between cubes left out. Each side carries its own
/// fixed shade (top brightest), baked into the colours: draw unlit.
class VoxelMesh {
  VoxelMesh(
    this.positions,
    this.normals,
    this.colours,
    this.indices, [
    this.glowFrom,
  ]);
  final Float32List positions, normals;

  /// 0xAARRGGBB per vertex.
  final Uint32List colours;
  final Uint32List indices;

  /// Of an effect that partly glows: where in [indices] the faces that
  /// glow start, those that take the scene's light before them. Null for
  /// any other.
  final int? glowFrom;
  int get triangleCount => indices.length ~/ 3;
  int get vertexCount => positions.length ~/ 3;
}

/// The shade of each side: +x, -x, +y, -y, +z, -z.
const voxelShades = [0.8, 0.72, 1.0, 0.55, 0.9, 0.66];

int _shade(int c, double f) {
  int ch(int s) => (((c >> s) & 0xFF) * f).round().clamp(0, 255) << s;
  return 0xFF000000 | ch(16) | ch(8) | ch(0);
}

/// Builds the merged-face mesh of [frame].
VoxelMesh voxelMesh(VoxelFrame frame) {
  final pos = <double>[], nrm = <double>[], col = <int>[];
  final lit = <int>[], glowing = <int>[];
  if (frame.length == 0) {
    return VoxelMesh(
      Float32List(0),
      Float32List(0),
      Uint32List(0),
      Uint32List(0),
    );
  }
  final at = <int, int>{};
  final lo = [1 << 20, 1 << 20, 1 << 20],
      hi = [-(1 << 20), -(1 << 20), -(1 << 20)];
  for (var n = 0; n < frame.length; n++) {
    final c = [frame.ijk[n * 3], frame.ijk[n * 3 + 1], frame.ijk[n * 3 + 2]];
    at[_Grid.key(c[0], c[1], c[2])] =
        frame.colours[n] | (frame.glows?[n] ?? 0) << 32;
    for (var a = 0; a < 3; a++) {
      lo[a] = math.min(lo[a], c[a]);
      hi[a] = math.max(hi[a], c[a]);
    }
  }
  int? get(List<int> c) => at[_Grid.key(c[0], c[1], c[2])];
  final cell = frame.cell;
  for (var d = 0; d < 3; d++) {
    final u = (d + 1) % 3, v = (d + 2) % 3;
    final nu = hi[u] - lo[u] + 1, nv = hi[v] - lo[v] + 1;
    for (final sign in [1, -1]) {
      final shade = voxelShades[d * 2 + (sign > 0 ? 0 : 1)];
      final mask = List<int>.filled(nu * nv, 0);
      for (var s = lo[d]; s <= hi[d]; s++) {
        // Faces of this slice that see out.
        for (var a = 0; a < nu; a++) {
          for (var b = 0; b < nv; b++) {
            final c = [0, 0, 0];
            c[d] = s;
            c[u] = lo[u] + a;
            c[v] = lo[v] + b;
            final here = get(c);
            var show = 0;
            if (here != null) {
              c[d] = s + sign;
              if (get(c) == null) show = here;
            }
            mask[a * nv + b] = show;
          }
        }
        // Greedy: grow rectangles of one colour.
        for (var a = 0; a < nu; a++) {
          for (var b = 0; b < nv;) {
            final c = mask[a * nv + b];
            if (c == 0) {
              b++;
              continue;
            }
            var h = 1;
            while (b + h < nv && mask[a * nv + b + h] == c) {
              h++;
            }
            var w = 1;
            grow:
            while (a + w < nu) {
              for (var k = 0; k < h; k++) {
                if (mask[(a + w) * nv + b + k] != c) break grow;
              }
              w++;
            }
            for (var x = 0; x < w; x++) {
              for (var k = 0; k < h; k++) {
                mask[(a + x) * nv + b + k] = 0;
              }
            }
            // The face's corners, half a cell out along the normal.
            final base = pos.length ~/ 3;
            List<double> corner(double du, double dv) {
              final p = [0.0, 0.0, 0.0];
              p[d] = (s + 0.5 * sign) * cell;
              p[u] = (lo[u] + a - 0.5 + du) * cell;
              p[v] = (lo[v] + b - 0.5 + dv) * cell;
              return p;
            }

            final n = [0.0, 0.0, 0.0]..[d] = sign.toDouble();
            final sc = _shade(c, shade);
            final idx = c >> 32 != 0 ? glowing : lit;
            for (final (du, dv) in [
              (0.0, 0.0),
              (w.toDouble(), 0.0),
              (0.0, h.toDouble()),
              (w.toDouble(), h.toDouble()),
            ]) {
              pos.addAll(corner(du, dv));
              nrm.addAll(n);
              col.add(sc);
            }
            // u x v = d (cyclic axes): counter-clockwise seen from +d.
            if (sign > 0) {
              idx.addAll([
                base,
                base + 1,
                base + 2,
                base + 1,
                base + 3,
                base + 2,
              ]);
            } else {
              idx.addAll([
                base,
                base + 2,
                base + 1,
                base + 1,
                base + 2,
                base + 3,
              ]);
            }
            b += h;
          }
        }
      }
    }
  }
  return VoxelMesh(
    Float32List.fromList(pos),
    Float32List.fromList(nrm),
    Uint32List.fromList(col),
    Uint32List.fromList([...lit, ...glowing]),
    frame.glows == null ? null : lit.length,
  );
}
