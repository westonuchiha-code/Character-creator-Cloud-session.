/// The circuit in a scene: grass to the fog, the road (the Room
/// Creator's asphalt), white edge lines, red and white kerbs round the
/// corners and a chequered start line. PS1 look: small squares (little
/// texture warp), fog, flat at y = 0.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart';

import 'track.dart';

class TrackScene {
  TrackScene._(this.track, this.scene, this.grass);

  final Track track;
  final Scene scene;

  /// The grass: a square round the car, moved with it (in whole
  /// texture repeats, so it never slides under the wheels).
  final Node grass;

  /// Grass reaches this far round the car (past the fog).
  static const grassReach = 160.0;

  /// One grass texture repeat, metres.
  static const grassTile = 4.0;

  /// The kerbs: on bends sharper than this (radians a metre).
  static const kerbBend = 0.012;

  /// How far the grass lies below the road (so a depth buffer never
  /// mixes the two up far away).
  static const grassDrop = 0.12;

  /// Kerb width and edge line width, metres.
  static const kerbWidth = Track.verge, lineWidth = 0.3;

  static Future<TrackScene> build(Track track) async {
    final scene = Scene(
      sky: 0xFF6F98C8,
      skyHorizon: 0xFFC4D2DA,
      ambient: 0xFF6A6E78,
      sunDirection: Vector3(-0.45, -1, -0.3),
      sunColor: 0xFFE8E0CC,
      fogColor: 0xFFC4D2DA,
      fogNear: 70,
      fogFar: 150,
    );
    final root = scene.root;

    Future<Surface> finish(String id) async {
      final f = roomFinish(id, FinishUse.floor);
      return Surface(texture: await imageFromArgb(f.pixels(), f.size, f.size));
    }

    final meadow = await finish('phMeadow');
    final road0 = roomFinish('asphalt', FinishUse.floor);
    final asphalt = Surface(
      texture: await imageFromArgb(
        _asphaltPixels(road0),
        road0.size * 2,
        road0.size * 2,
      ),
    );
    final lineSurface = Surface(color: 0xFFE8E6DE);
    final kerbSurface = Surface(
      texture: await imageFromArgb(_kerbPixels(), 8, 8),
    );
    final startSurface = Surface(
      texture: await imageFromArgb(_chequerPixels(), 16, 16),
    );

    final grass = root.add(
      Node(
        name: 'grass',
        mesh: planeMesh(
          grassReach * 2,
          grassReach * 2,
          split: 40,
          tile: grassTile,
        ),
        material: meadow,
        layer: -2,
        position: Vector3(0, -grassDrop, 0),
      ),
    );

    final road = MeshBuilder(), lines = MeshBuilder();
    final kerbs = MeshBuilder(), start = MeshBuilder();
    final n = track.points;
    final half = track.width / 2;
    // Sides of the road at each point: the left and right edges.
    (double, double) side(int i, double offset) {
      final (dx, dz) = track.direction(i);
      return (track.xs[i] - dz * offset, track.zs[i] + dx * offset);
    }

    // A strip from [a] to [b] across (offsets, left < right) between
    // points i and j, in [across] pieces; u across, v along.
    void strip(
      MeshBuilder b,
      int i,
      int j,
      double a,
      double c,
      int across, {
      double u0 = 0,
      double u1 = 1,
      double v0 = 0,
      double v1 = 1,
    }) {
      final base = <int>[];
      for (final (k, p) in [(0, i), (1, j)]) {
        for (var q = 0; q <= across; q++) {
          final off = a + (c - a) * q / across;
          final (x, z) = side(p, off);
          base.add(
            b.vertex(
              x,
              0,
              z,
              0,
              1,
              0,
              u0 + (u1 - u0) * q / across,
              k == 0 ? v0 : v1,
            ),
          );
        }
      }
      for (var q = 0; q < across; q++) {
        final l0 = base[q], r0 = base[q + 1];
        final l1 = base[across + 1 + q], r1 = base[across + 2 + q];
        // Counter-clockwise seen from above.
        b.triangle(l0, r0, l1);
        b.triangle(r0, r1, l1);
      }
    }

    // (The asphalt texture: four of the Room Creator's tiles.)
    final roadTile = road0.metres * 2;
    for (var i = 0; i < n; i++) {
      final j = (i + 1) % n;
      final s0 = track.distances[i];
      final s1 = j == 0 ? track.length : track.distances[j];
      if (i == 0) {
        // The start line: one step of the road, chequered.
        strip(start, i, j, -half, half, 6, u1: track.width / 2, v1: 1);
      } else {
        strip(
          road,
          i,
          j,
          -half,
          half,
          4,
          u1: track.width / roadTile,
          v0: s0 / roadTile,
          v1: s1 / roadTile,
        );
      }
      // Outside each edge: a kerb on the bends, a white line elsewhere.
      final bend =
          math.max(track.curvature(i).abs(), track.curvature(j).abs()) >
          kerbBend;
      for (final sign in [-1.0, 1.0]) {
        final inner = half * sign;
        if (bend) {
          strip(
            kerbs,
            i,
            j,
            sign < 0 ? inner - kerbWidth : inner,
            sign < 0 ? inner : inner + kerbWidth,
            1,
            v0: s0 / 2,
            v1: s1 / 2,
          );
        } else {
          strip(
            lines,
            i,
            j,
            sign < 0 ? inner - lineWidth : inner,
            sign < 0 ? inner : inner + lineWidth,
            1,
          );
        }
      }
    }
    for (final (name, b, surface) in [
      ('road', road, asphalt),
      ('start line', start, startSurface),
      ('edge lines', lines, lineSurface),
      ('kerbs', kerbs, kerbSurface),
    ]) {
      root.add(Node(name: name, mesh: b.build(), material: surface, layer: -1));
    }
    return TrackScene._(track, scene, grass);
  }

  /// Keeps the grass round the car at ([x], [z]).
  void follow(double x, double z) {
    const step = grassTile * 2;
    grass.position = Vector3(
      (x / step).roundToDouble() * step,
      -grassDrop,
      (z / step).roundToDouble() * step,
    );
  }

  /// The ground's height [offset] metres to the side of the centre line:
  /// the road and its kerbs at 0, the grass [grassDrop] lower.
  double groundY(double offset) {
    final out = offset.abs() - (track.width / 2 + kerbWidth);
    return out <= 0 ? 0 : -grassDrop * math.min(1, out / 0.6);
  }
}

/// The Room Creator's asphalt, four tiles in one, turned different ways
/// and with its hairline crack in one of them only (a crack in every
/// tile reads as a pattern across a wide road).
Uint32List _asphaltPixels(RoomFinish f) {
  const crack = 0xFF34323A;
  final src = f.pixels(), n = f.size, m = n * 2;
  final px = Uint32List(m * m);
  for (var y = 0; y < m; y++) {
    for (var x = 0; x < m; x++) {
      final qx = x ~/ n, qy = y ~/ n;
      final sx = qx == 1 ? n - 1 - x % n : x % n;
      final sy = qy == 1 ? n - 1 - y % n : y % n;
      var c = src[sy * n + sx];
      if (c == crack && (qx != 0 || qy != 0)) c = f.colour;
      px[y * m + x] = c;
    }
  }
  return px;
}

/// A kerb: red and white blocks along it (one each per repeat).
Uint32List _kerbPixels() {
  const red = 0xFFC83A32, white = 0xFFE8E4DA;
  final px = Uint32List(64);
  for (var y = 0; y < 8; y++) {
    for (var x = 0; x < 8; x++) {
      px[y * 8 + x] = y < 4 ? red : white;
    }
  }
  return px;
}

/// The start line: black and white squares, two rows.
Uint32List _chequerPixels() {
  const black = 0xFF1E1E24, white = 0xFFE8E6DE;
  final px = Uint32List(256);
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      px[y * 16 + x] = ((x ~/ 8) + (y ~/ 8)).isEven ? black : white;
    }
  }
  return px;
}
