/// What stands before the camera turns see-through: a pole, a tree, a
/// sign or somebody between it and her, or right up against it, fades,
/// and is itself again once it is out of the way. The camera itself
/// goes on as it does.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart';

class SeePast {
  /// All that stands along [place]'s street, as its file [glb] names it.
  /// (Not its fences and gates: she goes over and through them, and they
  /// would blink at every one.)
  SeePast(GlbFile glb, Node place) {
    final named = place.byName();
    for (var i = 0; i < glb.nodes.length; i++) {
      final e = glb.extrasOf(i);
      final object = e['object'];
      if (object is! String || object.startsWith('fc')) continue;
      final node = named[glb.nameOf(i)];
      if (node == null) continue;
      final thing = Fading(node, Bounds());
      _within(place, thing);
      if (thing.faces.isNotEmpty) _things.add(thing);
    }
  }

  /// See-through as far as this: enough of it left to know it is there.
  static const least = 0.22;

  /// How near the camera something is in its way wherever it stands.
  static const near = 2.3;

  final List<Fading> _things = [];

  /// Those who move: their boxes are set anew each time.
  final List<Fading> movers = [];

  Iterable<Fading> get all => _things.followedBy(movers);

  /// Fades what is in the way of [camera] looking at her, her feet at
  /// ([x], [y], [z]).
  void look(Camera camera, double x, double y, double z, double dt) {
    final eye = camera.position;
    final ahead = Vector3(
      -math.sin(camera.yaw) * math.cos(camera.pitch),
      math.sin(camera.pitch),
      -math.cos(camera.yaw) * math.cos(camera.pitch),
    );
    // (Her, from the camera: five lines side by side at three heights.)
    final side = Vector3(math.cos(camera.yaw), 0, -math.sin(camera.yaw));
    final her = [
      for (final up in const [0.35, 0.85, 1.35])
        for (final by in const [-0.24, -0.12, 0.0, 0.12, 0.24])
          Vector3(x, y + up, z) + side * by,
    ];
    for (final t in all) {
      final inWay =
          _before(eye, ahead, t) ||
          _between(eye, Vector3(x, y + 0.85, z), t.box, 0.6) &&
              her.any((p) => _covers(eye, p, t));
      t._to(inWay ? least : 1, dt);
    }
  }

  /// Whether [t] itself, not only the room round it, is between [a] and
  /// her at [b].
  static bool _covers(Vector3 a, Vector3 b, Fading t) {
    if (!_between(a, b, t.box, 0)) return false;
    if (t.faces.isEmpty) return true;
    final d = b - a;
    final far = 1 - _short / d.length;
    for (final (p, q, r) in t.faces) {
      final e = q - p, f = r - p;
      final h = d.cross(f);
      final k = e.dot(h);
      if (k.abs() < 1e-9) continue;
      final s = a - p;
      final u = s.dot(h) / k;
      if (u < 0 || u > 1) continue;
      final g = s.cross(e);
      final v = d.dot(g) / k;
      if (v < 0 || u + v > 1) continue;
      final at = f.dot(g) / k;
      if (at > 0 && at < far) return true;
    }
    return false;
  }

  /// What she stands beside or behind is not in the way: up to just
  /// before her.
  static const _short = 0.35;

  /// All of it solid for a picture ([yes]), and as it was again.
  void whole(bool yes) {
    for (final t in all) {
      if (t.solid < 1) yes ? t._mend() : t._swap();
    }
  }

  /// Right before the camera.
  static bool _before(Vector3 eye, Vector3 ahead, Fading t) {
    final b = t.box;
    final at = Vector3(
      eye.x.clamp(b.min.x, b.max.x),
      eye.y.clamp(b.min.y, b.max.y),
      eye.z.clamp(b.min.z, b.max.z),
    );
    bool close(Vector3 at) {
      final d = at - eye;
      // (And in the picture: at its very edge it is in nobody's way.)
      return d.length < near && d.dot(ahead) > d.length * 0.78;
    }

    if (t.faces.isEmpty) return close(at);
    if ((at - eye).length >= near) return false;
    // (Each face at the camera's own height: what stands up before it.)
    for (final (p, q, r) in t.faces) {
      for (final (m, n) in [(p, q), (q, r), (r, p)]) {
        final d = n - m;
        final s = d.length2 == 0
            ? 0.0
            : ((eye - m).dot(d) / d.length2).clamp(0.0, 1.0);
        if (close(m + d * s)) return true;
      }
    }
    return false;
  }

  /// Whether the way from [a] to her at [b] goes through [box], or no
  /// further by than [room].
  static bool _between(Vector3 a, Vector3 b, Bounds box, double room) {
    final d = b - a;
    var from = 0.0, to = math.max(0.0, 1 - _short / d.length);
    for (var i = 0; i < 3; i++) {
      final low = box.min[i] - room - a[i], high = box.max[i] + room - a[i];
      if (d[i].abs() < 1e-9) {
        if (low > 0 || high < 0) return false;
        continue;
      }
      final s = low / d[i], e = high / d[i];
      from = math.max(from, math.min(s, e));
      to = math.min(to, math.max(s, e));
    }
    return from < to;
  }

  /// Where [t]'s shapes are in the place: its box is only what of them is no higher than the camera gets (a lamp's arm and a pole's
  /// wires overhead are in nobody's way).
  static void _within(Node place, Fading t) {
    final node = t.node, box = t.box;
    const highest = 3.2;
    var under = false;
    void walk(Node n, Matrix4 world) {
      final here = world * n.local as Matrix4;
      final was = under;
      if (n == node) under = true;
      if (n.mesh case final Mesh m when under && n.visible) {
        Vector3 at(int c) {
          final v = m.indices[c] * 3;
          return here.transform3(
            Vector3(m.positions[v], m.positions[v + 1], m.positions[v + 2]),
          );
        }

        for (var i = 0; i < m.triangleCount * 3; i += 3) {
          final face = (at(i), at(i + 1), at(i + 2));
          if (math.min(face.$1.y, math.min(face.$2.y, face.$3.y)) <= highest) {
            t.faces.add(face);
          }
          for (var e = 0; e < 3; e++) {
            final a = at(i + e), b = at(i + (e + 1) % 3);
            if (a.y <= highest) box.take(a);
            if ((a.y > highest) != (b.y > highest)) {
              box.take(a + (b - a) * ((highest - a.y) / (b.y - a.y)));
            }
          }
        }
      }
      for (final c in n.children) {
        walk(c, here);
      }
      under = was;
    }

    walk(place, Matrix4.identity());
  }
}

/// The room something takes up (nothing yet).
class Bounds {
  final Vector3 min = Vector3.all(double.infinity);
  final Vector3 max = Vector3.all(double.negativeInfinity);

  void take(Vector3 p) {
    Vector3.min(min, p, min);
    Vector3.max(max, p, max);
  }
}

/// Something that can fade: [node], and where it stands.
class Fading {
  Fading(this.node, this.box);

  final Node node;
  final Bounds box;

  /// Its shapes there (none: its box counts as it).
  final List<(Vector3, Vector3, Vector3)> faces = [];

  /// How solid it is now (1: wholly).
  double solid = 1;

  // Its looks as they are made, and their see-through likes.
  final List<(Node, Surface?, List<(int, int, Surface)>?)> _made = [];
  final Map<Surface, Surface> _likes = {};

  void _to(double want, double dt) {
    final was = solid;
    // (At once where no time goes by: a new start.)
    solid = dt <= 0
        ? want
        : want < solid
        ? math.max(want, solid - dt / 0.18)
        : math.min(want, solid + dt / 0.3);
    if (solid >= 1) {
      if (was < 1) _mend();
      return;
    }
    if (was >= 1) _swap();
    for (final MapEntry(key: made, value: like) in _likes.entries) {
      // (Its picture anew: a face blinks.)
      like
        ..texture = made.texture
        ..color = made.color
        ..clear = Clear(tint: 0, cover: solid, edge: 0, shine: 0);
    }
  }

  void _swap() {
    Surface like(Surface s) => _likes[s] ??= Surface(
      color: s.color,
      texture: s.texture,
      lit: s.lit,
      doubleSided: s.doubleSided,
      fogged: s.fogged,
      crisp: s.crisp,
      name: s.name,
    );
    void walk(Node n) {
      if (n.mesh != null) {
        final parts = n.parts, own = n.material;
        // (What is see-through as made stays so.)
        bool solid(Surface s) => s.clear == null;
        _made.add((n, own, parts));
        if (own != null && solid(own)) n.material = like(own);
        if (parts != null) {
          n.parts = [
            for (final (a, b, s) in parts) (a, b, solid(s) ? like(s) : s),
          ];
        }
      }
      n.children.forEach(walk);
    }

    walk(node);
  }

  void _mend() {
    for (final (n, own, parts) in _made) {
      n
        ..material = own
        ..parts = parts;
    }
    _made.clear();
  }
}
