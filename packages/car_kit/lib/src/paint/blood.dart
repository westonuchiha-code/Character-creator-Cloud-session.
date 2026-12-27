/// Blood on a car: a layer of its own over everything outside (the
/// body, the kit, the glass, the lamps, the wheels), at three strengths
/// ([BloodLevel]), on every body and every damage stage.
///
/// It lands where it would on a car that has run something over: most
/// on the nose, the front bumper, the bonnet and the windscreen (smeared
/// in the wipers' sweep), round the front wheels and along the sills
/// behind them, thinning to the back. Droplets, splats, runs dripping
/// down the upright panels, streaks blown back along the top.
///
/// The layer is a picture of its own a level ([bloodTexels] square,
/// each texel blood or clear), laid over the car by a second set of
/// texture coordinates ([BloodSource.uvs]) worked out from where each
/// corner is on the car, not from its own picture: so the same three
/// pictures go on every part, whichever page it is skinned from and
/// whatever stage it is at, and a part's blood stays on it when it is
/// dented. Pure.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Mesh;

import '../design.dart';
import '../model.dart' show CarPiece;

/// How much blood is on the car.
enum BloodLevel {
  none('None', 'Clean'),
  light(
    'Light',
    'A few drops and a splat or two on the nose and the bonnet, a spot '
        'on the windscreen',
  ),
  medium(
    'Medium',
    'Splats and runs over the front, the windscreen smeared where the '
        'wipers swept, spray round the front wheels',
  ),
  heavy(
    'Heavy',
    'The front drenched: a great smear on the nose, runs down every '
        'panel, streaks back over the roof, the sills and arches sprayed',
  );

  const BloodLevel(this.label, this.note);
  final String label, note;
  static const slot = 'blood';

  /// The level [d] asks for.
  static BloodLevel of(CarDesign d) => named(d.parts[slot]);

  /// The level called [name] (none if none is).
  static BloodLevel named(String? name) =>
      values.firstWhere((s) => s.name == name, orElse: () => none);
}

/// How far the blood's faces stand off the faces they lie on (a layer
/// on a surface is never in its plane: docs/MODEL_RULES.md). Not a
/// height the cars' own layers stand at (trim, glass and badges stand
/// whole millimetres off their panels), so the blood on a panel is never
/// in the plane of what is fixed to it.
const bloodLift = 0.0012;

/// [positions] moved [bloodLift] out along [normals]. Corners at one
/// place that face much the same way move as one (along their normals'
/// mean), so faces that meet still meet and none comes to lie over its
/// neighbour; a sheet's two sides each go their own way.
Float32List bloodLifted(Float32List positions, Float32List normals) {
  final n = positions.length ~/ 3;
  final groups = <(int, int, int), List<int>>{};
  for (var i = 0; i < n; i++) {
    (groups[(
              (positions[i * 3] * 20000).round(),
              (positions[i * 3 + 1] * 20000).round(),
              (positions[i * 3 + 2] * 20000).round(),
            )] ??=
            [])
        .add(i);
  }
  final out = Float32List(positions.length);
  for (final g in groups.values) {
    for (final i in g) {
      final nx = normals[i * 3],
          ny = normals[i * 3 + 1],
          nz = normals[i * 3 + 2];
      var x = 0.0, y = 0.0, z = 0.0;
      for (final j in g) {
        final mx = normals[j * 3],
            my = normals[j * 3 + 1],
            mz = normals[j * 3 + 2];
        if (nx * mx + ny * my + nz * mz < 0.3) continue;
        x += mx;
        y += my;
        z += mz;
      }
      final l = math.sqrt(x * x + y * y + z * z);
      if (l < 1e-6) {
        x = nx;
        y = ny;
        z = nz;
      } else {
        x /= l;
        y /= l;
        z /= l;
      }
      out[i * 3] = positions[i * 3] + x * bloodLift;
      out[i * 3 + 1] = positions[i * 3 + 1] + y * bloodLift;
      out[i * 3 + 2] = positions[i * 3 + 2] + z * bloodLift;
    }
  }
  return out;
}

/// What the node drawing a piece's blood is called after the piece.
const bloodNodeSuffix = '.blood';

/// A blood picture's side, in texels.
const bloodTexels = 512;

/// Where a corner that takes no blood (the inside, the engine) points:
/// the picture's first texel, always clear.
const bloodClearUv = 0.5 / bloodTexels;

const _deep = 0xFF4A0508, _body = 0xFF70090E, _thin = 0xFF8C1418;
const _glint = 0xFFB23A36;

/// Whether [p] is outside, where blood lands (a soft top, a seal or a
/// load skinned from a room's texture too; not a light's glow).
bool bloodLandsOn(CarPiece p) =>
    !p.cabin &&
    !p.engine &&
    !p.bay &&
    !p.ground &&
    !p.picture &&
    !(p.room?.startsWith('glow') ?? false);

/// A car's blood: where each of its corners is in the blood pictures,
/// and the pictures.
class BloodSource {
  /// From the car as built and undamaged ([undamaged]).
  BloodSource(Iterable<CarPiece> undamaged, {this.seed = 0}) {
    final hubs = <(double, double, double), double>{};
    var x0 = double.infinity, x1 = -double.infinity;
    var y0 = double.infinity, y1 = -double.infinity;
    var z1 = 0.0;
    var sx0 = double.infinity, sx1 = -double.infinity;
    var sy0 = double.infinity, sy1 = -double.infinity;
    var sz0 = double.infinity, sz1 = -double.infinity;
    for (final p in undamaged) {
      if (!bloodLandsOn(p)) continue;
      final screen = p.name == 'glass.windscreen';
      final m = p.mesh.positions;
      if (p.wheel) {
        // (A wheel: its hub and how far its tyre reaches from it.)
        var r = 0.0;
        for (var i = 0; i + 2 < m.length; i += 3) {
          r = math.max(r, m[i] * m[i] + m[i + 1] * m[i + 1]);
        }
        final hub = (p.position.x, p.position.y, p.position.z);
        hubs[hub] = math.max(hubs[hub] ?? 0, math.sqrt(r));
      }
      for (var i = 0; i + 2 < m.length; i += 3) {
        final x = m[i] + p.position.x,
            y = m[i + 1] + p.position.y,
            z = m[i + 2] + p.position.z;
        x0 = math.min(x0, x);
        x1 = math.max(x1, x);
        y0 = math.min(y0, y);
        y1 = math.max(y1, y);
        z1 = math.max(z1, z.abs());
        if (screen) {
          sx0 = math.min(sx0, x);
          sx1 = math.max(sx1, x);
          sy0 = math.min(sy0, y);
          sy1 = math.max(sy1, y);
          sz0 = math.min(sz0, z);
          sz1 = math.max(sz1, z);
        }
      }
    }
    if (!x0.isFinite) {
      x0 = y0 = -1;
      x1 = y1 = z1 = 1;
    }
    _x0 = x0;
    _x1 = x1;
    _y0 = y0;
    _y1 = y1;
    _z1 = math.max(z1, 0.1);
    if (sx0.isFinite) _screen = (sx0, sx1, sy0, sy1, sz0, sz1);
    _wheels = [
      for (final e in hubs.entries)
        (
          e.key.$1,
          e.key.$2,
          e.key.$3,
          e.value,
          // (The front wheels throw the most.)
          e.key.$1 > (x0 + x1) / 2 ? 1.0 : 0.4,
        ),
    ];
  }

  /// Sets the patterns apart from car to car (the same on every car at
  /// 0).
  final int seed;

  late final double _x0, _x1, _y0, _y1, _z1;
  (double, double, double, double, double, double)? _screen;
  late final List<(double, double, double, double, double)> _wheels;

  /// Where the point ([x], [y], [z]: car space, nose +X) is in the
  /// pictures (0..1 each way). Every point of the car has its own place:
  /// it is seen from a point under the car's middle, and the half
  /// sphere of ways out from there is laid flat (an octahedron's top
  /// half, turned to fill the square), so no part is cut by a seam.
  (double, double) at(double x, double y, double z) {
    final px = (2 * x - _x0 - _x1) / (_x1 - _x0) / 1.04;
    final pz = z / _z1 / 1.04;
    final py = math.max(0.06, 0.34 + 0.9 * (y - _y0) / (_y1 - _y0));
    final l = px.abs() + py + pz.abs();
    final a = (px + pz) / l, b = (px - pz) / l;
    return (0.5 + 0.48 * a, 0.5 + 0.48 * b);
  }

  /// [p]'s corners' places in the pictures (two numbers a corner), or
  /// all of them the clear texel if no blood lands on it.
  Float32List uvs(CarPiece p) {
    final m = p.mesh.positions;
    final out = Float32List(m.length ~/ 3 * 2);
    if (!bloodLandsOn(p)) {
      out.fillRange(0, out.length, bloodClearUv);
      return out;
    }
    for (var i = 0, o = 0; i + 2 < m.length; i += 3, o += 2) {
      final (u, v) = at(
        m[i] + p.position.x,
        m[i + 1] + p.position.y,
        m[i + 2] + p.position.z,
      );
      out[o] = u;
      out[o + 1] = v;
    }
    return out;
  }

  /// The three pictures (light, medium, heavy; ARGB, each texel solid
  /// blood or clear) for [pieces]: every texel a piece's face covers
  /// gets the blood at that point of the face. Where two faces share a
  /// texel (one behind the other as seen from under the car) the outer
  /// one's is kept.
  List<Uint32List> pages(Iterable<CarPiece> pieces) {
    const n = bloodTexels;
    final out = [for (var l = 0; l < 3; l++) Uint32List(n * n)];
    final far = Float32List(n * n);
    // (What shows at each texel, found first: the blood is worked out
    // once a texel, for the face that wins it.)
    final won = Float64List(n * n * 6);
    final wonScreen = Uint8List(n * n);
    final cx = (_x0 + _x1) / 2, cy = _y0 - 0.4 * (_y1 - _y0);
    for (final p in pieces) {
      if (!bloodLandsOn(p)) continue;
      final screen = p.name.startsWith('glass.windscreen');
      final m = p.mesh;
      final uv = uvs(p);
      for (var t = 0; t + 2 < m.indices.length; t += 3) {
        final ia = m.indices[t], ib = m.indices[t + 1], ic = m.indices[t + 2];
        final ua = uv[ia * 2] * n, va = uv[ia * 2 + 1] * n;
        final ub = uv[ib * 2] * n, vb = uv[ib * 2 + 1] * n;
        final uc = uv[ic * 2] * n, vc = uv[ic * 2 + 1] * n;
        final d = (vb - vc) * (ua - uc) + (uc - ub) * (va - vc);
        if (d.abs() < 1e-9) continue;
        double pos(int i, int a) => m.positions[i * 3 + a] + p.position[a];
        final ax = pos(ia, 0), ay = pos(ia, 1), az = pos(ia, 2);
        final bx = pos(ib, 0), by = pos(ib, 1), bz = pos(ib, 2);
        final kx = pos(ic, 0), ky = pos(ic, 1), kz = pos(ic, 2);
        // (The face's own way, from its corners: a smooth shell's
        // corners lean.)
        final e1x = bx - ax, e1y = by - ay, e1z = bz - az;
        final e2x = kx - ax, e2y = ky - ay, e2z = kz - az;
        var nx = e1y * e2z - e1z * e2y,
            ny = e1z * e2x - e1x * e2z,
            nz = e1x * e2y - e1y * e2x;
        final nl = math.sqrt(nx * nx + ny * ny + nz * nz);
        if (nl < 1e-12) continue;
        // (Turned the way the corners' own normals face.)
        final s =
            (nx * m.normals[ia * 3] +
                    ny * m.normals[ia * 3 + 1] +
                    nz * m.normals[ia * 3 + 2]) <
                0
            ? -1 / nl
            : 1 / nl;
        nx *= s;
        ny *= s;
        nz *= s;
        final x0 = math.max(0, math.min(ua, math.min(ub, uc)).floor());
        final x1 = math.min(n - 1, math.max(ua, math.max(ub, uc)).ceil());
        final y0 = math.max(0, math.min(va, math.min(vb, vc)).floor());
        final y1 = math.min(n - 1, math.max(va, math.max(vb, vc)).ceil());
        for (var y = y0; y <= y1; y++) {
          for (var x = x0; x <= x1; x++) {
            final tx = x + 0.5, ty = y + 0.5;
            final a = ((vb - vc) * (tx - uc) + (uc - ub) * (ty - vc)) / d;
            final b = ((vc - va) * (tx - uc) + (ua - uc) * (ty - vc)) / d;
            final c = 1 - a - b;
            const e = -0.02;
            if (a < e || b < e || c < e) continue;
            final qx = ax * a + bx * b + kx * c;
            final qy = ay * a + by * b + ky * c;
            final qz = az * a + bz * b + kz * c;
            final dx = qx - cx, dy = qy - cy;
            final dist = dx * dx + dy * dy + qz * qz;
            final i = y * n + x;
            if (dist <= far[i]) continue;
            far[i] = dist;
            won[i * 6] = qx;
            won[i * 6 + 1] = qy;
            won[i * 6 + 2] = qz;
            won[i * 6 + 3] = nx;
            won[i * 6 + 4] = ny;
            won[i * 6 + 5] = nz;
            wonScreen[i] = screen ? 2 : 1;
          }
        }
      }
    }
    for (var i = 0; i < n * n; i++) {
      if (wonScreen[i] == 0) continue;
      final got = _blood(
        won[i * 6],
        won[i * 6 + 1],
        won[i * 6 + 2],
        won[i * 6 + 3],
        won[i * 6 + 4],
        won[i * 6 + 5],
        wonScreen[i] == 2,
      );
      for (var l = 0; l < 3; l++) {
        out[l][i] = got >> (8 * l) & 0xFF == 0
            ? 0
            : _tones[got >> (8 * l) & 0xFF];
      }
    }
    return out;
  }

  static const _tones = [0, _thin, _body, _deep, _glint];

  /// [p]'s mesh as its blood is drawn over it: the faces [page] (a
  /// level's picture) has blood on, skinned from that picture, its
  /// corners and their light the piece's own. Null if none of it shows
  /// any.
  Mesh? overlay(CarPiece p, Uint32List page) {
    if (!bloodLandsOn(p)) return null;
    const n = bloodTexels;
    final m = p.mesh, uv = uvs(p);
    final keep = <int>[];
    for (var t = 0; t + 2 < m.indices.length; t += 3) {
      var x0 = n, x1 = 0, y0 = n, y1 = 0;
      for (var k = 0; k < 3; k++) {
        final i = m.indices[t + k];
        final x = (uv[i * 2] * n).floor(), y = (uv[i * 2 + 1] * n).floor();
        x0 = math.min(x0, x);
        x1 = math.max(x1, x);
        y0 = math.min(y0, y);
        y1 = math.max(y1, y);
      }
      var any = false;
      for (var y = math.max(0, y0); y <= math.min(n - 1, y1) && !any; y++) {
        for (var x = math.max(0, x0); x <= math.min(n - 1, x1); x++) {
          if (page[y * n + x] != 0) {
            any = true;
            break;
          }
        }
      }
      if (any) keep.addAll([m.indices[t], m.indices[t + 1], m.indices[t + 2]]);
    }
    if (keep.isEmpty) return null;
    return Mesh(
      positions: bloodLifted(m.positions, m.normals),
      normals: m.normals,
      uvs: uv,
      indices: Uint32List.fromList(keep),
      colors: m.colors,
    );
  }

  double _h(int a, int b, int c, int k) {
    var h =
        a * 374761393 +
        b * 668265263 +
        c * 2147483647 +
        (k + seed) * 1274126177;
    h = (h ^ (h >> 13)) * 1274126177;
    h = h ^ (h >> 16);
    return (h & 0xFFFFFF) / 0x1000000;
  }

  /// Smooth noise 0-1 at a point ([f]: its grain, a metre).
  double _n(double x, double y, double z, double f, int k) {
    final gx = x * f, gy = y * f, gz = z * f;
    final ix = gx.floor(), iy = gy.floor(), iz = gz.floor();
    final fx = gx - ix, fy = gy - iy, fz = gz - iz;
    final sx = fx * fx * (3 - 2 * fx),
        sy = fy * fy * (3 - 2 * fy),
        sz = fz * fz * (3 - 2 * fz);
    double c(int a, int b, int d) => _h(ix + a, iy + b, iz + d, k);
    double mix(double a, double b, double t) => a + (b - a) * t;
    return mix(
      mix(mix(c(0, 0, 0), c(1, 0, 0), sx), mix(c(0, 1, 0), c(1, 1, 0), sx), sy),
      mix(mix(c(0, 0, 1), c(1, 0, 1), sx), mix(c(0, 1, 1), c(1, 1, 1), sx), sy),
      sz,
    );
  }

  /// How much lands at a point of a face facing ([nx], [ny], [nz]):
  /// 0..1 and over.
  double _exposure(
    double x,
    double y,
    double z,
    double nx,
    double ny,
    double nz,
    bool screen,
  ) {
    final fx = ((x - _x0) / (_x1 - _x0)).clamp(0.0, 1.0);
    final up = ((y - _y0) / (_y1 - _y0)).clamp(0.0, 1.0);
    // (Thick on the nose, a fifth of it by the car's middle, next to
    // nothing at the tail.)
    var e = math.pow(fx, 2.6).toDouble();
    final facing = nx > 0.35
        ? 1.5 - 0.5 * up
        : ny > 0.55
        ? 0.75
        : ny < -0.5
        ? 0.2
        : nx < -0.35
        ? 0.1
        : 0.5;
    e *= facing;
    if (screen) e = math.max(e, 0.42 * facing);
    // Round the wheels: thrown up the arch and back along the sill.
    if (ny.abs() < 0.8) {
      for (final (wx, wy, wz, r, much) in _wheels) {
        if (z * wz < 0 || (z - wz).abs() > 0.35) continue;
        final dx = x - wx, dy = y - wy;
        final d = math.sqrt(dx * dx + dy * dy);
        // (On the wheel and the arch's lip.)
        var w = d < r * 1.25 ? 0.7 : 0.0;
        // (Behind it, low: fading over 60 cm.)
        if (dx < 0 && dx > -0.6 - r && dy < r * 0.6) {
          w = math.max(w, 0.75 * (1 + (dx + r) / 0.6).clamp(0.0, 1.0));
        }
        e = math.max(e, w * much);
      }
    }
    return e;
  }

  /// The blood at a point: for each level (light in the low byte, then
  /// medium, heavy) 0 for none or a tone (1 thin, 2 body, 3 deep, 4 a
  /// glint).
  int _blood(
    double x,
    double y,
    double z,
    double nx,
    double ny,
    double nz,
    bool screen,
  ) {
    final e = _exposure(x, y, z, nx, ny, nz, screen);
    if (e < 0.004) return 0;
    final tone = [0, 0, 0];
    void put(int level, int t) {
      for (var l = level; l < 3; l++) {
        if (t > tone[l] || tone[l] == 0) tone[l] = t;
      }
    }

    // (How often, a level.)
    const drops = [0.07, 0.2, 0.42], splats = [0.2, 0.55, 1.1];
    int levelOf(double h, List<double> k) {
      for (var l = 0; l < 3; l++) {
        if (h < e * k[l]) return l;
      }
      return 3;
    }

    // Droplets: one a 4 cm cell at most, up to 1.8 cm across.
    const dc = 0.04;
    final bx = (x / dc - 0.5).floor(),
        by = (y / dc - 0.5).floor(),
        bz = (z / dc - 0.5).floor();
    for (var i = 0; i < 8; i++) {
      final cx = bx + (i & 1), cy = by + (i >> 1 & 1), cz = bz + (i >> 2);
      final level = levelOf(_h(cx, cy, cz, 1), drops);
      if (level > 2) continue;
      final r = 0.007 + 0.011 * _h(cx, cy, cz, 2);
      final ox = (cx + 0.3 + 0.4 * _h(cx, cy, cz, 3)) * dc - x,
          oy = (cy + 0.3 + 0.4 * _h(cx, cy, cz, 4)) * dc - y,
          oz = (cz + 0.3 + 0.4 * _h(cx, cy, cz, 5)) * dc - z;
      if (ox * ox + oy * oy + oz * oz < r * r) put(level, 2);
    }
    // Splats: one a 24 cm cell at most, ragged, with runs from them:
    // down an upright panel, blown back along a top one.
    const sc = 0.24;
    final upright = ny.abs() < 0.55, top = ny >= 0.55;
    final gx = (x / sc - 0.5).floor(),
        gy = (y / sc - 0.5).floor(),
        gz = (z / sc - 0.5).floor();
    for (var ix = 0; ix < (top ? 4 : 2); ix++) {
      for (var iy = 0; iy < (upright ? 4 : 2); iy++) {
        for (var iz = 0; iz < 2; iz++) {
          final cx = gx + ix, cy = gy + iy, cz = gz + iz;
          final level = levelOf(_h(cx, cy, cz, 11), splats);
          if (level > 2) continue;
          final r = 0.03 + 0.05 * _h(cx, cy, cz, 12);
          final sx = (cx + 0.25 + 0.5 * _h(cx, cy, cz, 13)) * sc,
              sy = (cy + 0.25 + 0.5 * _h(cx, cy, cz, 14)) * sc,
              sz = (cz + 0.25 + 0.5 * _h(cx, cy, cz, 15)) * sc;
          final ox = x - sx, oy = y - sy, oz = z - sz;
          final d = math.sqrt(ox * ox + oy * oy + oz * oz);
          final ragged = r * (0.65 + 0.7 * _n(x, y, z, 38, 16));
          if (d < ragged) {
            put(level, d < ragged * 0.55 ? 3 : 2);
            continue;
          }
          // (Only on the panel the splat is on.)
          if ((ox * nx + oy * ny + oz * nz).abs() > 0.07) continue;
          for (var k = 0; k < 3; k++) {
            // (More runs, and longer, the more blood.)
            final runLevel = math.max(level, k);
            final off = (_h(cx, cy, cz, 20 + k) - 0.5) * r * 1.5;
            final len = 0.05 + 0.24 * _h(cx, cy, cz, 24 + k);
            if (upright) {
              final t = nz.abs() > nx.abs() ? ox : oz;
              if ((t - off).abs() < 0.011 && oy < 0 && oy > -len) {
                // (A bead at its end.)
                put(runLevel, oy < -len + 0.03 ? 3 : 1);
              }
            } else if (top) {
              if ((oz - off).abs() < 0.011 && ox < 0 && ox > -len * 1.8) {
                put(runLevel, 1);
              }
            }
          }
        }
      }
    }
    // The blow itself: a smear on the nose, low and a little to one
    // side, broken into streaks at its edge.
    if (nx > 0.2 || (top && x > _x1 - 0.5)) {
      final iy = _y0 + 0.42 * (_y1 - _y0);
      final iz = (_h(7, 7, 7, 31) - 0.5) * _z1 * 0.7;
      final dy = (y - iy) * 1.25, dz = z - iz, dx = (x - _x1) * 0.6;
      final d = math.sqrt(dx * dx + dy * dy + dz * dz);
      final edge = 0.7 + 0.6 * _n(x, y, z, 9, 32);
      final streak = _n(x * 0.3, y * 6, z * 6, 9, 33);
      for (final (level, reach) in const [(1, 0.2), (2, 0.42)]) {
        final at = d / (reach * edge);
        if (at < 0.6 || (at < 1 && streak > 0.45)) {
          put(level, at < 0.35 ? 3 : 2);
        }
      }
    }
    // The windscreen: from the medium level the wipers have been at it.
    // Inside their sweep it is wiped to thin arcs of smear; a ridge of
    // it is left along the sweep's edge.
    if (screen && _screen != null) {
      final (sx0, sx1, sy0, sy1, sz0, sz1) = _screen!;
      // (Up the glass's slope from its foot.)
      final rise = math.sqrt((y - sy0) * (y - sy0) + (sx1 - x) * (sx1 - x));
      final slope = math.sqrt(
        (sy1 - sy0) * (sy1 - sy0) + (sx1 - sx0) * (sx1 - sx0),
      );
      final wide = sz1 - sz0;
      var wiped = false, ridge = false;
      var arc = 0.0;
      for (final pz in [sz0 + wide * 0.08, sz0 + wide * 0.52]) {
        final reach = math.min(slope * 0.92, wide * 0.46);
        final dz = z - pz;
        final rr = math.sqrt(dz * dz + rise * rise);
        // (Each blade sweeps from lying along the foot to near upright.)
        if (dz < -reach * 0.15 || rr < reach * 0.18) continue;
        if (rr < reach) {
          wiped = true;
          arc = rr;
        } else if (rr < reach + 0.022) {
          ridge = true;
        }
      }
      if (wiped) {
        final smear =
            _n(arc * 60, 0.5, z * 1.5, 1, 41) > 0.66 &&
            _n(x, y, z, 14, 42) > 0.3;
        for (var l = 1; l < 3; l++) {
          tone[l] = smear && (l == 2 || _n(arc * 60, 0.5, 0.5, 1, 43) > 0.5)
              ? 1
              : 0;
        }
      } else if (ridge && _n(x, y, z, 22, 44) > 0.35) {
        put(1, 2);
      }
    }
    // (A glint here and there where it lies thick.)
    for (var l = 0; l < 3; l++) {
      if (tone[l] == 3 &&
          _h((x * 90).floor(), (y * 90).floor(), (z * 90).floor(), 51) < 0.05) {
        tone[l] = 4;
      }
    }
    return tone[0] | tone[1] << 8 | tone[2] << 16;
  }
}
