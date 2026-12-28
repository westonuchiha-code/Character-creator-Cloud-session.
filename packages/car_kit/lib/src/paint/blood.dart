/// Blood on a car: a layer of its own over everything outside (the
/// body, the kit, the glass, the lamps, the wheels), at five strengths
/// ([BloodLevel]), on every body and every damage stage.
///
/// It lands where it would on a car that has run something over: most
/// on the nose, the front bumper, the bonnet and the windscreen (smeared
/// in the wipers' sweep), round the front wheels and along the sills
/// behind them, thinning to the back; the two levels over those three lie
/// on every side, roof, tail and underside too (a car that rolled, or
/// was fought over). Droplets, splats, runs dripping
/// down the upright panels, streaks blown back along the top.
///
/// The layer is a picture of its own a level ([bloodTexels] square,
/// each texel blood or clear), laid over the car by a second set of
/// texture coordinates ([BloodSource.uvs]) worked out from where each
/// corner is on the car, not from its own picture: so the same
/// pictures go on every part, whichever page it is skinned from and
/// whatever stage it is at, and a part's blood stays on it when it is
/// dented. Pure.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Mesh, Vector3;

import '../design.dart';
import '../model.dart' show CarPiece;

part 'inside.dart';
part 'layers.dart';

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
  ),
  allOver(
    'All over',
    'Splats and runs on every side: the roof, the flanks, the tail and '
        'the underside too, as after a roll or a fight between cars',
  ),
  drenched(
    'Drenched all over',
    'Every part of the car covered, front to back, roof and underside',
  );

  /// It lies on every side of the car, not thickest at the front.
  bool get everywhere => this == allOver || this == drenched;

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
/// on a surface is never in its plane: docs/MODEL_RULES.md). Half way to
/// what is fixed to a panel (trim, glass and badges stand 2 mm or more
/// off it), so the blood on the panel is in neither's plane.
const bloodLift = 0.001;

/// The ways the faces of a car look round each place on it, piece by
/// piece: panels that run on into each other in one flat face lift what
/// lies on them alike where they meet ([bloodLifted]).
class LayerWays {
  final _ways = <(int, int, int), List<List<Vector3>>>{};

  static (int, int, int) _at(Vector3 p) =>
      ((p.x * 20000).round(), (p.y * 20000).round(), (p.z * 20000).round());

  /// The ways of all [pieces] layers lie on.
  static LayerWays of(Iterable<CarPiece> pieces) {
    final w = LayerWays();
    for (final p in pieces) {
      if (!takesLayers(p)) continue;
      w.add(p.mesh.positions, p.mesh.indices, p.position);
    }
    return w;
  }

  /// The ways round [p] for a piece with the ways [own] there: its own,
  /// and those of the pieces with a face in one plane with one of them.
  List<Vector3> _round(Vector3 p, List<Vector3> own) {
    final out = [...own];
    for (final l in _ways[_at(p)] ?? const <List<Vector3>>[]) {
      if (!l.any((w) => own.any((o) => o.dot(w) > 0.99999))) continue;
      for (final w in l) {
        if (out.every((o) => o.dot(w) < 0.99999)) out.add(w);
      }
    }
    return out;
  }

  /// Adds a piece's faces, standing at [at].
  void add(Float32List positions, List<int> indices, Vector3 at) {
    Vector3 p(int i) => Vector3(
      positions[i * 3] + at.x,
      positions[i * 3 + 1] + at.y,
      positions[i * 3 + 2] + at.z,
    );
    final mine = <(int, int, int), List<Vector3>>{};
    for (var t = 0; t + 2 < indices.length; t += 3) {
      final a = p(indices[t]), b = p(indices[t + 1]), c = p(indices[t + 2]);
      final f = (b - a).cross(c - a);
      if (f.length < 1e-10) continue;
      f.normalize();
      for (final k in {_at(a), _at(b), _at(c)}) {
        final l = mine[k] ??= [];
        if (l.every((w) => w.dot(f) < 0.99999)) l.add(f);
      }
    }
    mine.forEach((k, l) => (_ways[k] ??= []).add(l));
  }
}

/// [positions] moved out so that every face of [indices] stands
/// [bloodLift] off where it was. Corners at one place whose faces look
/// much the same way move as one, so faces that meet still meet and none
/// comes to lie over its neighbour; a sheet's two sides each go their own
/// way ([normals]: the corners'). [ways]: the whole car's, with the piece
/// standing [at] there (else the piece's own).
Float32List bloodLifted(
  Float32List positions,
  Float32List normals,
  List<int> indices, {
  LayerWays? ways,
  Vector3? at,
}) {
  final n = positions.length ~/ 3;
  final o = ways == null ? Vector3.zero() : at ?? Vector3.zero();
  final self = LayerWays()..add(positions, indices, o);
  final out = Float32List(positions.length);
  for (var i = 0; i < n; i++) {
    final own = Vector3(normals[i * 3], normals[i * 3 + 1], normals[i * 3 + 2]);
    final p = Vector3(
      positions[i * 3] + o.x,
      positions[i * 3 + 1] + o.y,
      positions[i * 3 + 2] + o.z,
    );
    final mine = self._ways[LayerWays._at(p)]?.single ?? const <Vector3>[];
    final round = [
      for (final w in ways?._round(p, mine) ?? mine)
        if (w.dot(own) >= 0.3) w,
    ];
    final d = Vector3.zero();
    if (round.isEmpty) {
      d.setFrom(own);
    } else {
      // Out until it is one lift off each of them (a few rounds of
      // stepping to each face in turn), a sharp point no more than two.
      for (final w in round) {
        d.add(w);
      }
      d.normalize();
      for (var k = 0; k < 12; k++) {
        for (final w in round) {
          d.addScaled(w, 1 - w.dot(d));
        }
      }
      if (d.length > 2) d.scale(2 / d.length);
    }
    out[i * 3] = positions[i * 3] + d.x * bloodLift;
    out[i * 3 + 1] = positions[i * 3 + 1] + d.y * bloodLift;
    out[i * 3 + 2] = positions[i * 3 + 2] + d.z * bloodLift;
  }
  return out;
}

/// What the node drawing what lies on a piece (its blood, mud and bullet
/// holes, one picture: [stackLayers]) is called after the piece.
const bloodNodeSuffix = '.over';

/// A blood picture's height, in texels: it is twice as wide, its left half
/// the outside of the car, its right half the inside.
const bloodTexels = 512;

/// Where a corner that takes no blood (the inside, the engine) points:
/// the picture's first texel, always clear.
const bloodClearUv = 0.5 / bloodTexels;

const _deep = 0xFF4A0508, _body = 0xFF70090E, _thin = 0xFF8C1418;
const _glint = 0xFFB23A36;

/// Whether [p] is outside, where blood lands (a soft top, a seal or a
/// load skinned from a room's texture, a sign board and what hangs under
/// the floor skinned from the engine's too; not a light's glow).
bool bloodLandsOn(CarPiece p) =>
    !p.cabin &&
    !_bodyInside.contains(p.base ?? p.name) &&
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
    _inside = _InsideMap(undamaged, _z1, x0, x1);
    // (The driver's seat, by the wheel; the floor, by the mats.)
    Vector3 middle(CarPiece p) {
      final m = p.mesh.positions;
      final lo = Vector3.all(double.infinity), hi = -lo;
      for (var i = 0; i + 2 < m.length; i += 3) {
        final v = Vector3(m[i], m[i + 1], m[i + 2]);
        Vector3.min(lo, v, lo);
        Vector3.max(hi, v, hi);
      }
      return (lo + hi) * 0.5 + p.position;
    }

    CarPiece? named(String n) =>
        undamaged.where((p) => p.name.startsWith(n)).firstOrNull;
    final side = switch (named('steering')) {
      final p? => middle(p).z,
      null => 0.35 * _z1,
    };
    final backs = [
      for (final p in undamaged)
        if (p.name.startsWith('seatback.front')) middle(p),
    ]..sort((a, b) => (a.z - side).abs().compareTo((b.z - side).abs()));
    _seat = backs.isEmpty
        ? ((x0 + x1) / 2, (y0 + y1) / 2, side)
        : (backs.first.x, backs.first.y, backs.first.z);
    _floorY = switch (named('mats') ?? named('cabin')) {
      final p? => () {
        var y = double.infinity;
        final m = p.mesh.positions;
        for (var i = 1; i < m.length; i += 3) {
          y = math.min(y, m[i] + p.position.y);
        }
        return y;
      }(),
      null => y0,
    };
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

  late final double _x0, _x1, _y0, _y1, _z1, _floorY;
  late final (double, double, double) _seat;
  late final _InsideMap _inside;
  (double, double, double, double, double, double)? _screen;
  late final List<(double, double, double, double, double)> _wheels;

  /// Where the point ([x], [y], [z]: car space, nose +X) of the outside is
  /// in the pictures' left half (0..1 each way of it). Every point of the car has its own place:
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
    if (!takesLayers(p)) {
      out.fillRange(0, out.length, bloodClearUv);
      return out;
    }
    final inside = _inside.places(p);
    for (var i = 0, o = 0; i + 2 < m.length; i += 3, o += 2) {
      final within = inside[i ~/ 3];
      final (u, v) =
          within ??
          at(
            m[i] + p.position.x,
            m[i + 1] + p.position.y,
            m[i + 2] + p.position.z,
          );
      out[o] = (within == null ? 0 : 0.5) + u / 2;
      out[o + 1] = v;
    }
    return out;
  }

  /// What shows at each texel of the outside's half of a picture ([half]
  /// 0) or the inside's (1), [n] across: the point (3) and the way it
  /// faces (3), and what it is (0 nothing, 1 a panel, 2 the windscreen, 3
  /// other glass, 4 a wheel, 5 a seat). Where two faces share a texel
  /// (one behind the other as seen from under the car) the outer one's is
  /// kept; a piece as built always before a damaged or worn version of
  /// one, so a file that carries every stage is painted just as the car
  /// alone is. [outward]: before either of those, a face that looks away
  /// from the car's middle is kept over one that looks in (a roof over the
  /// lining under it), for what lies by the way a face looks.
  (Float64List, Uint8List) _seen(
    Iterable<CarPiece> pieces,
    int n,
    int half, {
    bool outward = false,
  }) {
    final far = Float32List(n * n);
    final won = Float64List(n * n * 6);
    final kind = Uint8List(n * n);
    final rank = Uint8List(n * n);
    final cx = (_x0 + _x1) / 2, cy = _y0 - 0.4 * (_y1 - _y0);
    final shelf = _y0 + 0.4 * (_y1 - _y0);
    bool built(CarPiece p) => p.stage == 0 && p.wear == 0 && p.base == null;
    for (final p in pieces) {
      if (!takesLayers(p)) continue;
      final is_ = p.name.startsWith('glass.windscreen')
          ? 2
          : p.name.startsWith('glass')
          ? 3
          : p.wheel
          ? 4
          : (p.base ?? p.name).startsWith('seat')
          ? 5
          : 1;
      final m = p.mesh;
      final uv = uvs(p);
      final asBuilt = built(p) ? 1 : 0;
      for (var t = 0; t + 2 < m.indices.length; t += 3) {
        final ia = m.indices[t], ib = m.indices[t + 1], ic = m.indices[t + 2];
        // (A face is all in one half: its corners are its own.)
        if ((uv[ia * 2] >= 0.5 ? 1 : 0) != half) continue;
        final ua = (uv[ia * 2] * 2 - half) * n, va = uv[ia * 2 + 1] * n;
        final ub = (uv[ib * 2] * 2 - half) * n, vb = uv[ib * 2 + 1] * n;
        final uc = (uv[ic * 2] * 2 - half) * n, vc = uv[ic * 2 + 1] * n;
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
            // (And a top before the upright panel past its edge: snow
            // lies on the one, not the other.)
            final int k;
            if (outward && nx * dx + ny * dy + nz * qz > 0) {
              k = 3 + 2 * asBuilt + (ny > 0.5 && qy > shelf ? 1 : 0);
            } else {
              k = 1 + asBuilt;
            }
            if (k < rank[i] || (k == rank[i] && dist <= far[i])) continue;
            rank[i] = k;
            far[i] = dist;
            won[i * 6] = qx;
            won[i * 6 + 1] = qy;
            won[i * 6 + 2] = qz;
            won[i * 6 + 3] = nx;
            won[i * 6 + 4] = ny;
            won[i * 6 + 5] = nz;
            kind[i] = is_;
          }
        }
      }
    }
    return (won, kind);
  }

  /// [layer]'s pictures (a level each, in its order; ARGB, each texel
  /// solid or clear) for [pieces]: every texel a piece's face covers
  /// gets what lies at that point of the face.
  List<Uint32List> pages(Iterable<CarPiece> pieces, [CarLayer? layer]) {
    final of = layer ?? bloodLayer;
    final n = of.texels;
    final out = [for (final _ in of.levels) Uint32List(2 * n * n)];
    if (of.inside) {
      _insidePages(pieces, of, out);
      return out;
    }
    final (won, kind) = _seen(pieces, n, 0, outward: of == snowLayer);
    final shots = of == bulletLayer ? _allShots() : null;
    for (var i = 0; i < n * n; i++) {
      if (kind[i] == 0) continue;
      final x = won[i * 6], y = won[i * 6 + 1], z = won[i * 6 + 2];
      final nx = won[i * 6 + 3], ny = won[i * 6 + 4], nz = won[i * 6 + 5];
      final screen = kind[i] == 2;
      final at = i ~/ n * 2 * n + i % n;
      if (shots != null) {
        // (A tyre that is shot goes flat: Cars: Tyres.)
        if (kind[i] == 4) continue;
        final glass = kind[i] != 1;
        for (var l = 0; l < shots.length; l++) {
          out[l][at] = _bullet(shots[l], x, y, z, nx, ny, nz, glass);
        }
      } else if (of == splashLayer) {
        final got = _splash(x, y, z, nx, ny, nz, screen);
        for (var l = 0; l < out.length; l++) {
          out[l][at] = got[l];
        }
      } else if (of == mudLayer) {
        final got = _mud(x, y, z, nx, ny, nz, screen);
        for (var l = 0; l < out.length; l++) {
          out[l][at] = _mudTones[got[l]];
        }
      } else if (of == snowLayer) {
        final got = _snow(x, y, z, nx, ny, nz, kind[i]);
        for (var l = 0; l < out.length; l++) {
          out[l][at] = _snowTones[got[l]];
        }
      } else {
        final got = _blood(x, y, z, nx, ny, nz, screen);
        for (var l = 0; l < 3; l++) {
          out[l][at] = _tones[got >> (8 * l) & 0xFF];
        }
        // (All over: the heavy one and as much again on every other side,
        // at the medium and the heavy rate.)
        final all = _blood(x, y, z, nx, ny, nz, screen, everywhere: true);
        // (And sheets of it between the splats, run down an upright panel,
        // blown back along a top; fine underneath, so it reaches the small
        // parts hung there. Not in the wipers' sweep.)
        final double wash;
        if (screen) {
          wash = 1;
        } else if (ny < -0.5) {
          wash = 0.35 * _n(x, y, z, 7, 65) + 0.65 * _n(x, y, z, 24, 66);
        } else if (ny > 0.55) {
          wash =
              0.55 * _n(x, y, z, 2.6, 65) + 0.45 * _n(x * 0.12, y, z, 26, 66);
        } else {
          wash =
              0.5 * _n(x, y, z, 2.6, 65) +
              0.5 * _n(x, y * 0.09, z, 30, 66) +
              // (More at the top of a panel than at its foot.)
              0.10 * (0.5 - (y - _y0) / (_y1 - _y0));
        }
        int over(int tone, double much, int under) => tone != 0
            ? _tones[tone]
            : wash < much
            ? _tones[wash < much - 0.07 ? 2 : 1]
            : under;
        out[3][at] = over(all >> 8 & 0xFF, 0.36, out[2][at]);
        out[4][at] = over(all >> 16 & 0xFF, 0.5, out[3][at]);
      }
    }
    return out;
  }

  /// The inside's pictures of [of] into [out]: the cabin in their right
  /// half, the windows' inner sides in their left.
  void _insidePages(
    Iterable<CarPiece> pieces,
    CarLayer of,
    List<Uint32List> out,
  ) {
    final n = of.texels;
    final mud = of == mudInsideLayer;
    for (final half in [if (!mud) 0, 1]) {
      final (won, kind) = _seen(pieces, n, half);
      for (var i = 0; i < n * n; i++) {
        final glass = half == 0;
        if (kind[i] == 0 || (glass && kind[i] != 2 && kind[i] != 3)) continue;
        final x = won[i * 6], y = won[i * 6 + 1], z = won[i * 6 + 2];
        final nx = won[i * 6 + 3], ny = won[i * 6 + 4], nz = won[i * 6 + 5];
        final got = mud
            ? _mudInside(x, y, z, nx, ny, nz, seat: kind[i] == 5)
            : _bloodInside(x, y, z, nx, ny, nz, glass: glass);
        final at = i ~/ n * 2 * n + half * n + i % n;
        for (var l = 0; l < out.length; l++) {
          out[l][at] = (mud ? _mudTones : _tones)[got[l]];
        }
      }
    }
  }

  static const _tones = [0, _thin, _body, _deep, _glint];

  /// [p]'s mesh as its blood is drawn over it: the faces [page] (a
  /// level's picture) has blood on, skinned from that picture, its
  /// corners and their light the piece's own. Null if none of it shows
  /// any.
  /// [ways]: the car's, all its pieces together.
  Mesh? overlay(
    CarPiece p,
    Uint32List page, [
    int n = bloodTexels,
    LayerWays? ways,
  ]) {
    if (!takesLayers(p)) return null;
    final w = 2 * n;
    final m = p.mesh, uv = uvs(p);
    final keep = <int>[];
    for (var t = 0; t + 2 < m.indices.length; t += 3) {
      var x0 = w, x1 = 0, y0 = n, y1 = 0;
      for (var k = 0; k < 3; k++) {
        final i = m.indices[t + k];
        final x = (uv[i * 2] * w).floor(), y = (uv[i * 2 + 1] * n).floor();
        x0 = math.min(x0, x);
        x1 = math.max(x1, x);
        y0 = math.min(y0, y);
        y1 = math.max(y1, y);
      }
      var any = false;
      for (var y = math.max(0, y0); y <= math.min(n - 1, y1) && !any; y++) {
        for (var x = math.max(0, x0); x <= math.min(w - 1, x1); x++) {
          if (page[y * w + x] != 0) {
            any = true;
            break;
          }
        }
      }
      if (any) keep.addAll([m.indices[t], m.indices[t + 1], m.indices[t + 2]]);
    }
    if (keep.isEmpty) return null;
    return Mesh(
      positions: bloodLifted(
        m.positions,
        m.normals,
        m.indices,
        ways: ways,
        at: p.position,
      ),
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

  /// The wipers' sweep at a point of the windscreen: whether it is
  /// wiped, whether it is on the sweep's edge, and how far from the
  /// blade's foot.
  (bool, bool, double) _sweep(double x, double y, double z) {
    if (_screen == null) return (false, false, 0);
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
    return (wiped, ridge, arc);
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
    bool screen, {
    bool everywhere = false,
    double? given,
  }) {
    var e = given ?? _exposure(x, y, z, nx, ny, nz, screen);
    if (everywhere) {
      // (In patches, a little less on the flat top and underneath.)
      final facing = ny > 0.55
          ? 0.8
          : ny < -0.5
          ? 0.6
          : 1.0;
      e = math.max(e, facing * (0.25 + 0.75 * _n(x, y, z, 1.7, 61)));
    }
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
    if (given == null && (nx > 0.2 || (top && x > _x1 - 0.5))) {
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
      final (wiped, ridge, arc) = _sweep(x, y, z);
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
