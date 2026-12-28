// Piles up the Car Creator's real parts, dropped one by one so that each
// lies on what is under it (used by scrap_heaps_test.dart).
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';

/// Some triangles of a scrapped car with the page they are skinned from.
class ScrapSkin {
  ScrapSkin(this.page, this.size, this.name);
  final Uint32List page;
  final int size;
  final String name;
}

/// A part to throw on a pile: its triangles by page, about its middle.
class ScrapPart {
  ScrapPart(this.kind, this.name, this.tris);
  final String kind, name;

  /// Corner positions (9 a triangle) and page places (6) by skin.
  final Map<ScrapSkin, (List<double>, List<double>)> tris;

  late final Vector3 half = _middle();
  late final List<Vector3> points = _points();

  int get count => tris.values.fold(0, (n, t) => n + t.$1.length ~/ 9);

  Vector3 _middle() {
    final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
    for (final (p, _) in tris.values) {
      for (var i = 0; i < p.length; i += 3) {
        final v = Vector3(p[i], p[i + 1], p[i + 2]);
        Vector3.min(lo, v, lo);
        Vector3.max(hi, v, hi);
      }
    }
    final mid = (lo + hi) * 0.5;
    for (final (p, _) in tris.values) {
      for (var i = 0; i < p.length; i += 3) {
        p[i] -= mid.x;
        p[i + 1] -= mid.y;
        p[i + 2] -= mid.z;
      }
    }
    return (hi - lo) * 0.5;
  }

  List<Vector3> _points() {
    final out = <Vector3>[];
    for (final (p, _) in tris.values) {
      for (var t = 0; t < p.length; t += 9) {
        final a = Vector3(p[t], p[t + 1], p[t + 2]);
        final b = Vector3(p[t + 3], p[t + 4], p[t + 5]) - a;
        final c = Vector3(p[t + 6], p[t + 7], p[t + 8]) - a;
        final n = math.max(
          1,
          (math.max(b.length, math.max(c.length, (b - c).length)) / 0.035)
              .ceil(),
        );
        for (var i = 0; i <= n; i++) {
          for (var j = 0; i + j <= n; j++) {
            out.add(a + b * (i / n) + c * (j / n));
          }
        }
      }
    }
    return out;
  }

  /// The way its painted side faces, when it lies flat.
  Vector3 get outside => switch (kind) {
    'door' || 'wing' => Vector3(0, 0, name.contains('left') ? -1 : 1),
    'bonnet' || 'car' => Vector3(0, 1, 0),
    _ => thin,
  };

  /// The way it is thinnest.
  Vector3 get thin => half.x <= half.y && half.x <= half.z
      ? Vector3(1, 0, 0)
      : half.y <= half.z
      ? Vector3(0, 1, 0)
      : Vector3(0, 0, 1);
}

/// The parts of one car at [stage], in [paint].
class ScrapCar {
  ScrapCar(String body, int paint, this.stage)
    : model = buildCarModel(
        CarKit.repair(
          damageAll(
            CarKit.repair(
              CarDesign(
                name: 'scrap',
                parts: {'body': body},
                colors: {'paint': paint},
              ),
            ),
            stage,
          ),
        ),
      ),
      label = '$body ${stage.name}';

  final CarModel model;
  final DamageStage stage;
  final String label;
  final _skins = <String, ScrapSkin>{};

  ScrapSkin? _skin(CarPiece p) {
    if (p.glass || p.plastic || p.tint != null || p.room != null) return null;
    if (p.ground || p.picture) return null;
    if (p.stage > 0 && model.damagePages[p.stage] != null) {
      return _skins['d${p.stage}'] ??= ScrapSkin(
        model.damagePages[p.stage]!,
        model.pageSize,
        '$label d',
      );
    }
    if (p.cabin || p.engine) {
      if (model.cabinPage == null) return null;
      return _skins['c'] ??= ScrapSkin(
        model.cabinPage!,
        model.cabinPageSize,
        '$label c',
      );
    }
    return _skins['p'] ??= ScrapSkin(model.page!, model.pageSize, '$label p');
  }

  /// Those pieces [of] says, as one part.
  ScrapPart? part(
    String kind,
    bool Function(CarPiece) of, {
    double squash = 1,
    String of2 = '',
  }) {
    final out = <ScrapSkin, (List<double>, List<double>)>{};
    for (final p in model.pieces) {
      if (!of(p)) continue;
      final skin = _skin(p);
      if (skin == null) continue;
      final (pos, uv) = out[skin] ??= ([], []);
      final m = p.mesh;
      for (final i in m.indices) {
        pos.addAll([
          m.positions[i * 3] + p.position.x,
          (m.positions[i * 3 + 1] + p.position.y) * squash,
          m.positions[i * 3 + 2] + p.position.z,
        ]);
        uv.addAll([m.uvs[i * 2], m.uvs[i * 2 + 1]]);
      }
    }
    return out.isEmpty ? null : ScrapPart(kind, '$label $kind $of2', out);
  }

  ScrapPart? group(String id) =>
      part(id.split('.').first, (p) => p.damagePart == id, of2: id);

  ScrapPart? named(String kind, String start) =>
      part(kind, (p) => p.name.startsWith(start));
}

/// A part where it came to lie.
class Lying {
  Lying(this.part, this.turn, this.at);
  final ScrapPart part;
  final Matrix4 turn;
  final Vector3 at;
}

/// A pile, [rx] by [rz] (half its size) and [h] high.
class ScrapPile {
  ScrapPile(this.rx, this.rz, this.h, int seed) : rnd = math.Random(seed);
  final double rx, rz, h;
  final math.Random rnd;
  static const cell = 0.05;
  late final int w = (rx * 2 / cell).ceil() + 1, d = (rz * 2 / cell).ceil() + 1;
  late final Float64List top = Float64List(w * d);
  final lying = <Lying>[];

  double _top(double x, double z) {
    final i = ((x + rx) / cell).floor(), j = ((z + rz) / cell).floor();
    return i < 0 || j < 0 || i >= w || j >= d ? 0 : top[j * w + i];
  }

  /// Which way the pile slopes at [x], [z], over [r] round it.
  Vector3 _slope(double x, double z, double r) {
    double mean(double cx, double cz) {
      var s = 0.0;
      for (var i = -1; i <= 1; i++) {
        for (var j = -1; j <= 1; j++) {
          s += _top(cx + i * r * 0.3, cz + j * r * 0.3);
        }
      }
      return s / 9;
    }

    return Vector3(
      (mean(x - r, z) - mean(x + r, z)) / (2 * r),
      1,
      (mean(x, z - r) - mean(x, z + r)) / (2 * r),
    )..normalize();
  }

  /// Drops [part] where it lies best: low, near the middle, resting on
  /// as much as it can.
  bool drop(
    ScrapPart part, {
    int tries = 60,
    double askew = 0.35,
    Vector3? up,
    double? yaw,
    double? x,
    double? z,
  }) {
    var best = double.infinity;
    Matrix4? turn;
    Vector3? at;
    final size = math.max(part.half.x, math.max(part.half.y, part.half.z));
    for (var t = 0; t < tries; t++) {
      final a = rnd.nextDouble() * 2 * math.pi;
      final f = math.sqrt(rnd.nextDouble());
      final px = x ?? math.cos(a) * f * (rx - 0.3);
      final pz = z ?? math.sin(a) * f * (rz - 0.3);
      final slope = up == null ? _slope(px, pz, size * 0.6) : Vector3(0, 1, 0);
      final n =
          (slope +
                Vector3(
                      rnd.nextDouble() - 0.5,
                      rnd.nextDouble() - 0.5,
                      rnd.nextDouble() - 0.5,
                    ) *
                    (2 * askew))
            ..normalize();
      final shown = part.kind == 'car' || rnd.nextDouble() < 0.8 ? 1.0 : -1.0;
      final m = _turn(
        part.outside * shown,
        n,
        yaw ?? rnd.nextDouble() * 2 * math.pi,
      );
      final low = <int, double>{};
      var out = false;
      var high = -1e9;
      for (final p in part.points) {
        final q = m.transform3(p.clone());
        final i = ((q.x + px + rx) / cell).floor();
        final j = ((q.z + pz + rz) / cell).floor();
        if (i < 0 || j < 0 || i >= w || j >= d) {
          out = true;
          break;
        }
        final k = j * w + i;
        low[k] = math.min(low[k] ?? 1e9, q.y);
        high = math.max(high, q.y);
      }
      if (out) continue;
      var y = -1e9;
      low.forEach((k, v) => y = math.max(y, top[k] - v));
      if (y + high > h) continue;
      // (Heaped: nothing far out sticks up.)
      final out2 = math.sqrt(px * px / (rx * rx) + pz * pz / (rz * rz));
      if (up == null && y + high > h * (1.12 - out2) + 0.35) continue;
      var gap = 0.0;
      low.forEach((k, v) => gap += y + v - top[k]);
      gap /= low.length;
      final r = math.sqrt(px * px / (rx * rx) + pz * pz / (rz * rz));
      final score = (y + high) * 0.6 + y * 0.4 + h * 0.75 * r + gap * 2.5;
      if (score < best) {
        best = score;
        turn = m;
        at = Vector3(px, y + 0.004, pz);
      }
    }
    if (at == null) return false;
    lying.add(Lying(part, turn!, at));
    for (final p in part.points) {
      final q = turn.transform3(p.clone())..add(at);
      final k = ((q.z + rz) / cell).floor() * w + ((q.x + rx) / cell).floor();
      top[k] = math.max(top[k], q.y);
    }
    return true;
  }

  static Matrix4 _turn(Vector3 thin, Vector3 n, double yaw) {
    final other = thin.x.abs() > 0.5 ? Vector3(0, 1, 0) : Vector3(1, 0, 0);
    final side = thin.cross(other)..normalize();
    final along = side.cross(thin)..normalize();
    final ref = n.x.abs() > 0.8 ? Vector3(0, 0, 1) : Vector3(1, 0, 0);
    final u = (ref - n * ref.dot(n))..normalize();
    final v = n.cross(u);
    final a = u * math.cos(yaw) + v * math.sin(yaw);
    Matrix4 basis(Vector3 p, Vector3 q) {
      final r = p.cross(q);
      return Matrix4(
        p.x,
        p.y,
        p.z,
        0,
        q.x,
        q.y,
        q.z,
        0, //
        r.x,
        r.y,
        r.z,
        0,
        0,
        0,
        0,
        1,
      );
    }

    return basis(a, n)..multiply(basis(along, thin)..transpose());
  }
}
