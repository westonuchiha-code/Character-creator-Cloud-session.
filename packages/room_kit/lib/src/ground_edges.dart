/// Where two grounds meet (master list 10j9): a road's asphalt and the
/// land beside it, a dirt or gravel path and the grass it runs through,
/// a path's mouth on a road. Without these each is a straight cut from
/// one texture to the next. The pieces (edge_build.dart) are opaque
/// strips lying a hair over both grounds; their pictures are made here,
/// from the grounds' own tiles (the owner's photo tiles), 32 texels a
/// metre as every ground is:
///
/// * [roadEdgeFinish]: the roadside. The asphalt runs on a little past
///   the road's own edge and breaks off raggedly, cracked and worn pale
///   along its rim, bites out of it, loose chips beyond it; then stony
///   gravel thinning into bare earth; then the land's own ground coming
///   back in tufts. Four different 8 m runs of it in one picture.
/// * [pathMouthFinish]: a loose path's first metres off a road: two
///   worn tyre tracks pressed into it, fading out along it.
///
/// Which grounds get them: [shoulderKind].
library;

import 'dart:typed_data';

import 'package:character_kit/facet.dart' show mixColor;

import 'finishes.dart';
import 'pack_art.dart' show to15;

/// Texels a metre (the grounds' own).
const edgeTexels = 32;

/// A roadside picture: [roadEdgeBands] runs of [roadEdgeAlong] metres,
/// each [roadEdgeAcross] metres across, the road's side first; its
/// first [roadEdgeIn] metres lie on the road.
const roadEdgeBands = 4;
const roadEdgeAlong = 8.0, roadEdgeAcross = 2.0, roadEdgeIn = 0.2;

/// How the land in ground [id] takes a road's or a path's edge:
/// `soil` (grass, meadow, leaf litter: gravel, earth, then tufts),
/// `earth` (bare dirt), `stones` (gravel), `sand`; null: none (made
/// ground: paving, concrete, asphalt; snow and ice, which lie over an
/// edge themselves).
String? shoulderKind(String id) => switch (id) {
  'grass' || 'phMeadow' || 'phGrass' || 'phLitter' => 'soil',
  'phDirt' || 'phEarth' || 'phMud' || 'wlHardpan' || 'wlCracked' => 'earth',
  'phGravel' || 'phStones' || 'phPebbles' || 'wlDryRock' => 'stones',
  'phSand' ||
  'phSandWhite' ||
  'phSandCoral' ||
  'phSandRipple' ||
  'phSandWet' ||
  'wlPebbleSand' => 'sand',
  _ => null,
};

/// Whether a path in ground [id] is loose (its sides fray into the land
/// and wash over a road): earth, gravel and sand.
bool looseGround(String id) => switch (shoulderKind(id)) {
  'earth' || 'stones' || 'sand' => true,
  _ => false,
};

/// The material of the roadside where road [road] meets ground
/// [ground].
String roadEdgeMaterial(String road, String ground) => 'edge:$road:$ground';

/// The material of a path's mouth in ground [ground].
String pathMouthMaterial(String ground) => 'edge:tracks:$ground';

int _hash(int a, int b, int c) {
  var h = (a * 374761393 + b * 668265263 + c * 1274126177) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1103515245) & 0x7FFFFFFF;
  return h ^ (h >> 16);
}

double _unit(int a, int b, int c) => (_hash(a, b, c) & 0xFFFF) / 65536;

/// Smooth noise 0..1 that wraps every [wrap] lattice cells along x.
double _noise(double x, double y, int wrap, int seed) {
  final i = x.floor(), j = y.floor();
  var tx = x - i, ty = y - j;
  tx = tx * tx * (3 - 2 * tx);
  ty = ty * ty * (3 - 2 * ty);
  double v(int a, int b) => _unit(a % wrap, b, seed);
  final top = v(i, j) + (v(i + 1, j) - v(i, j)) * tx;
  final bottom = v(i, j + 1) + (v(i + 1, j + 1) - v(i, j + 1)) * tx;
  return top + (bottom - top) * ty;
}

/// A ground's own tile, read by the metre.
class _Tile {
  _Tile(String id) : f = roomFinish(id, FinishUse.floor) {
    px = f.pixels();
  }
  final RoomFinish f;
  late final Uint32List px;

  /// Its texel at ([x], [z]) texels of [edgeTexels] a metre.
  int at(int x, int z) {
    final n = f.size;
    final k = n / (f.metres * edgeTexels);
    return px[((z * k).floor() % n) * n + (x * k).floor() % n];
  }
}

int _shade(int c, double k) =>
    to15(k < 0 ? mixColor(c, 0xFF1E1A2A, -k) : mixColor(c, 0xFFF4EEDC, k));

final _made = <String, RoomFinish>{};

/// The roadside's picture where road finish [road] meets ground
/// [ground] (one with a [shoulderKind]).
RoomFinish roadEdgeFinish(String road, String ground) =>
    _made['$road|$ground'] ??= () {
      final kind = shoulderKind(ground) ?? 'soil';
      final base = roomFinish(road, FinishUse.floor);
      const n = 256;
      return RoomFinish(
        'edge_${road}_$ground',
        'Roadside, ${base.label}',
        const {FinishUse.floor},
        base.colour,
        (_) {},
        metres: roadEdgeAlong,
        size: n,
        bends: true,
        source: () => _roadEdge(road, ground, kind, n),
      );
    }();

Uint32List _roadEdge(String road, String ground, String kind, int n) {
  final asphalt = _Tile(road);
  final own = _Tile(ground);
  // (What lies against the asphalt, and what beyond it.)
  final near = switch (kind) {
    'soil' || 'earth' => _Tile('phStones'),
    _ => own,
  };
  final far = switch (kind) {
    'soil' => _Tile('phEarth'),
    _ => own,
  };
  final sand = kind == 'sand';
  final out = Uint32List(n * n);
  final rows = n ~/ roadEdgeBands;
  // (Lattice cells along a run: the noise wraps with the picture.)
  const m = edgeTexels;
  final seed0 = road.hashCode & 0xFFF;
  for (var band = 0; band < roadEdgeBands; band++) {
    final seed = seed0 + band * 131;
    // The asphalt's broken edge, metres past the road's own, at each
    // texel along: a slow wander, a quick one, now and then a bite.
    final edge = Float64List(n);
    for (var x = 0; x < n; x++) {
      final u = x / m;
      var b =
          0.2 +
          0.2 * (_noise(u * 0.75, 0, 6, seed + 1) - 0.5) * 2 +
          0.09 * (_noise(u * 2.5, 0, 20, seed + 2) - 0.5) * 2 +
          0.04 * (_noise(u * 8, 0, 64, seed + 3) - 0.5) * 2;
      final bite = _noise(u * 1.5, 0, 12, seed + 4);
      if (bite > 0.66) b -= (bite - 0.66) * 1.1;
      // (Sand drifts over the rim: the asphalt shows less far.)
      if (sand) b -= 0.1;
      edge[x] = b.clamp(-0.12, 0.6);
    }
    // (Cracks running in from the edge, a metre or two apart.)
    final cracks = <(int, int, int)>[];
    for (var c = 0; c < 6; c++) {
      final at = (c * n / 6 + _unit(c, band, seed + 5) * n / 8).floor() % n;
      cracks.add((at, 3 + _hash(c, band, seed + 6) % 5, c));
    }
    for (var r = 0; r < rows; r++) {
      final dist = (r + 0.5) / m - roadEdgeIn;
      for (var x = 0; x < n; x++) {
        final u = x / m;
        final b = edge[x] + (_unit(x, r, seed + 7) - 0.5) * 0.03;
        final past = dist - b;
        int c;
        if (past < 0) {
          // On the asphalt: worn pale toward its rim, a crack along it,
          // cracks across it, grit lying on it.
          c = asphalt.at(x, r);
          final rim = -past;
          if (rim < 0.16 && dist > -roadEdgeIn + 0.07) {
            final wear = _noise(u * 3, r / 9, 24, seed + 8);
            if (wear + (0.16 - rim) * 2.2 > 0.78) c = _shade(c, 0.16);
          }
          final along =
              0.11 + 0.07 * (_noise(u * 1.8, 0, 14, seed + 9) - 0.5) * 2;
          if ((rim - along).abs() < 0.017 &&
              _noise(u * 0.9, 3, 7, seed + 10) > 0.42 &&
              dist > -roadEdgeIn + 0.07) {
            c = _shade(asphalt.at(x, r), -0.5);
          }
          for (final (at, len, id) in cracks) {
            final reach = len * 0.03;
            if (rim > reach || dist < -roadEdgeIn + 0.07) continue;
            final lean = (_unit(id, band, seed + 11) - 0.5) * 1.6;
            final wob = (_noise(rim * 14, id * 1.0, 64, seed + 12) - 0.5) * 3;
            final cx = at + (lean * rim * m + wob).round();
            if ((x - cx) % n == 0) c = _shade(asphalt.at(x, r), -0.5);
          }
          if (rim < 0.2 &&
              dist > -roadEdgeIn + 0.06 &&
              _unit(x, r, seed + 13) < (sand ? 0.3 : 0.1) * (1 - rim / 0.2)) {
            c = near.at(x, r);
          }
        } else {
          // Off it: stones thinning into earth, loose chips of asphalt
          // by the edge, the land's own ground coming back in tufts.
          final stony =
              1.1 -
              past * 1.5 +
              (_noise(u * 2.2, r / 14, 18, seed + 14) - 0.5) * 0.9;
          c = _unit(x, r, seed + 15) < stony ? near.at(x, r) : far.at(x, r);
          if (past < 0.22 &&
              _noise(u * 7, r / 4.5, 56, seed + 16) >
                  0.74 + past * 0.9 + (sand ? 0.08 : 0)) {
            c = _shade(asphalt.at(x, r), _unit(x ~/ 2, r ~/ 2, seed) * -0.25);
          }
          if (kind == 'soil') {
            final tuft =
                _noise(u * 3.2, r / 10, 26, seed + 17) +
                _unit(x, r, seed + 18) * 0.35 +
                (dist - 0.75) * 0.65;
            if (tuft > 1.08) c = own.at(x, r);
          }
        }
        out[(band * rows + r) * n + x] = c;
      }
    }
  }
  return out;
}

/// A path's mouth in loose ground [ground]: [pathMouthMetres] square,
/// the path's own ground with two tyre tracks down it (0.75 m either
/// side of its middle: pressed dark, a pale ridge thrown up beside
/// each, tread marks across), strongest at its first row (the road's
/// end) and fading out toward its last.
const pathMouthMetres = 6.0;

RoomFinish pathMouthFinish(String ground) => _made['tracks|$ground'] ??= () {
  final base = roomFinish(ground, FinishUse.floor);
  const n = 192;
  return RoomFinish(
    'edge_tracks_$ground',
    'Tyre tracks, ${base.label}',
    const {FinishUse.floor},
    base.colour,
    (_) {},
    metres: pathMouthMetres,
    size: n,
    bends: true,
    source: () {
      final own = _Tile(ground);
      final out = Uint32List(n * n);
      final seed = ground.hashCode & 0xFFF;
      const m = edgeTexels;
      for (var r = 0; r < n; r++) {
        // (How strong the tracks still are this far along.)
        final fade = (1.25 - r / n * 1.35).clamp(0.0, 1.0);
        for (var x = 0; x < n; x++) {
          var c = own.at(x, r);
          final across = (x + 0.5) / m - pathMouthMetres / 2;
          for (final (t, side) in const [(-0.75, 0), (0.75, 1)]) {
            final wander =
                0.07 * (_noise(r / 40, side * 1.0, 64, seed + 1) - 0.5) * 2;
            final off = (across - t - wander).abs();
            final lot = _unit(x, r, seed + 2 + side);
            if (off < 0.15) {
              // (The rut: dark, its tread a darker bar every 4 texels.)
              if (lot < fade * 0.95) {
                c = _shade(c, (r + side * 2) % 4 == 0 ? -0.34 : -0.2);
              }
            } else if (off < 0.24) {
              if (lot < fade * 0.6) c = _shade(c, 0.14);
            }
          }
          out[r * n + x] = c;
        }
      }
      return out;
    },
  );
}();
