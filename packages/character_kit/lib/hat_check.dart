/// Whether daylight shows between a hat and the head under it: the head,
/// its hair and what is worn on it looked at from all round, above and
/// below (as when it tips in a move), as the stage and a game with the
/// .glb draw them (one-sided parts are not there from behind).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'facet.dart';

/// The head of [s] with its hair and what it wears on it, ready to be
/// looked at.
class HatView {
  HatView._(this.spec, this._tris);

  /// The head of [model] (its hair and hat with it); with [without], less
  /// that many of the hat's last triangles (to see that a gap is seen).
  factory HatView.of(FacetModel model, {int without = 0}) {
    final tris = <_Tri>[];
    for (final e in model.parts.entries) {
      final kind = switch (e.key) {
        'hat' => _hat,
        'head' || 'skull' => _head,
        'hair' => _hair,
        _ => _other,
      };
      if (kind == _other) continue;
      _add(tris, e.value.mesh, kind, twoSided: e.key == 'hair');
    }
    if (without > 0) {
      final last = tris.lastIndexWhere((t) => t.kind == _hat) + 1;
      tris.removeRange(last - without, last);
    }
    // (What stands on it and moves, as it rests.)
    for (final (i, (_, mesh)) in model.movers.indexed) {
      if (model.moverSlots[i] != PartSlot.head.name) continue;
      _add(tris, mesh.mesh, _hat, twoSided: true);
    }
    return HatView._(model.spec, tris);
  }

  /// The same of a character's .glb read back ([node], as `loadGltfModel`
  /// gives it): its meshes by name, each one- or two-sided as its own
  /// material says.
  factory HatView.ofExport(FacetSpec spec, Node node) {
    final tris = <_Tri>[];
    node.visit(Matrix4.identity(), (n, world) {
      final mesh = n.mesh;
      final kind = switch (n.name) {
        'mesh_hat' => _hat,
        'mesh_hair' => _hair,
        'mesh_face' || 'mesh_skull' => _head,
        _ when n.name.startsWith('mesh_mover_') => _hat,
        _ => _other,
      };
      if (mesh == null || kind == _other) return;
      _add(
        tris,
        mesh,
        kind,
        twoSided: n.material?.doubleSided ?? false,
        at: world.getTranslation(),
      );
    });
    return HatView._(spec, tris);
  }

  final FacetSpec spec;
  final List<_Tri> _tris;

  static const _hat = 3, _head = 1, _hair = 2, _loose = 4, _other = 0;

  static void _add(
    List<_Tri> to,
    Mesh m,
    int kind, {
    required bool twoSided,
    Vector3? at,
  }) {
    final p = m.positions, idx = m.indices;
    final o = at ?? Vector3.zero();
    Vector3 c(int i) => o + Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]);
    for (var t = 0; t < idx.length; t += 3) {
      to.add(_Tri(c(idx[t]), c(idx[t + 1]), c(idx[t + 2]), kind, twoSided));
    }
  }

  /// How much daylight shows between the hat and the head looking along
  /// [yaw] (0 at the face) from [pitch] over it (below 0: from under it):
  /// its tallest streak, and all of it (head heights, and head heights
  /// square).
  ({double tall, double all}) daylight(double yaw, double pitch) {
    const px = 1 / 110;
    const w = 200, h = 260;
    final hh = spec.head.height;
    final to = Vector3(
      math.sin(yaw) * math.cos(pitch),
      math.sin(pitch),
      math.cos(yaw) * math.cos(pitch),
    );
    final right = Vector3(math.cos(yaw), 0, -math.sin(yaw));
    final up = to.cross(right);
    final mid = Vector3(0, spec.chinY + 0.75 * hh, spec.headZ);
    // (Hair hanging or standing clear of the head: background over it is
    // no gap.)
    final (sw, sf, sb) = headOutline(spec, 0.6);
    bool loose(Vector3 p) {
      final rz = p.z > 0 ? sf : sb;
      return p.y < spec.chinY + 0.45 * hh ||
          p.x * p.x / (sw * sw) + p.z * p.z / (rz * rz) > 1.4 * 1.4;
    }

    final depth = Float32List(w * h)..fillRange(0, w * h, -1e9);
    final what = Uint8List(w * h);
    var lo = double.infinity, hi = -double.infinity;
    for (final t in _tris) {
      final x = Float64List(3), y = Float64List(3), z = Float64List(3);
      for (final (i, v) in [t.a, t.b, t.c].indexed) {
        final d = v - mid;
        x[i] = d.dot(right) / hh / px + w / 2;
        y[i] = h / 2 - d.dot(up) / hh / px;
        z[i] = d.dot(to);
        if (t.kind == _head && v.y > spec.chinY + 0.7 * hh) {
          lo = math.min(lo, x[i]);
          hi = math.max(hi, x[i]);
        }
      }
      if (!t.twoSided && t.normal.dot(to) <= 0) continue;
      final area =
          (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0]);
      if (area.abs() < 1e-9) continue;
      final y0 = math.max(0, y.reduce(math.min).floor());
      final y1 = math.min(h - 1, y.reduce(math.max).ceil());
      final x0 = math.max(0, x.reduce(math.min).floor());
      final x1 = math.min(w - 1, x.reduce(math.max).ceil());
      for (var j = y0; j <= y1; j++) {
        for (var i = x0; i <= x1; i++) {
          final qx = i + 0.5, qy = j + 0.5;
          final a =
              ((x[1] - qx) * (y[2] - qy) - (x[2] - qx) * (y[1] - qy)) / area;
          final b =
              ((x[2] - qx) * (y[0] - qy) - (x[0] - qx) * (y[2] - qy)) / area;
          final c = 1 - a - b;
          if (a < -1e-4 || b < -1e-4 || c < -1e-4) continue;
          final d = a * z[0] + b * z[1] + c * z[2];
          final k = j * w + i;
          if (d > depth[k]) {
            depth[k] = d;
            what[k] = t.kind == _hair && loose(t.a * a + t.b * b + t.c * c)
                ? _loose
                : t.kind;
          }
        }
      }
    }
    // Background with the hat over it and the head or its hair under it,
    // well within the skull's own width (at its sides it curves
    // away under the brim: that is beside the head, not through it).
    final in0 = (lo + (hi - lo) * 0.12).ceil();
    final in1 = (hi - (hi - lo) * 0.12).floor();
    var tall = 0, all = 0;
    for (var i = math.max(0, in0); i <= math.min(w - 1, in1); i++) {
      var over = 0, run = 0;
      for (var j = 0; j < h; j++) {
        final k = what[j * w + i];
        if (k == 0) {
          run++;
          continue;
        }
        if (run > 0 &&
            over == _hat &&
            k != _hat &&
            k != _loose &&
            run * px < 0.45) {
          tall = math.max(tall, run);
          all += run;
        }
        over = k;
        run = 0;
      }
    }
    return (tall: tall * px, all: all * px * px);
  }

  /// The most daylight from anywhere round it, up to [above] over it and
  /// [below] under it (radians), and from where.
  ({double tall, double all, double yaw, double pitch}) worst({
    double above = 0.8,
    double below = 0.8,
    int around = 12,
    int steps = 9,
  }) {
    var best = (tall: 0.0, all: 0.0, yaw: 0.0, pitch: 0.0);
    for (var i = 0; i < around; i++) {
      final yaw = 2 * math.pi * i / around;
      for (var j = 0; j < steps; j++) {
        final pitch = -below + (above + below) * j / (steps - 1);
        final d = daylight(yaw, pitch);
        if (d.all > best.all) {
          best = (tall: d.tall, all: d.all, yaw: yaw, pitch: pitch);
        }
      }
    }
    return best;
  }
}

class _Tri {
  _Tri(this.a, this.b, this.c, this.kind, this.twoSided)
    : normal = (b - a).cross(c - a);
  final Vector3 a, b, c, normal;
  final int kind;
  final bool twoSided;
}
