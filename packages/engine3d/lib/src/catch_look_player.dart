import 'dart:math' as math;

import 'package:vector_math/vector_math_64.dart';

import 'dissolve.dart';
import 'mesh.dart';
import 'scene.dart';

/// An effect of a catching look at one moment: what to draw and where.
class CatchCueNow {
  CatchCueNow({
    required this.effect,
    required this.seconds,
    required this.loop,
    required this.position,
    required this.size,
    required this.tint,
    this.direction,
  });

  /// The flipbook's name (`<effect>.png`, `<effect>.vfx.json`).
  final String effect;

  /// How far into the flipbook it is (frame = seconds x its fps; [loop]:
  /// round and round, else held inside its frames).
  final double seconds;
  final bool loop;

  /// Where its pivot is, in the space the model's node sits in.
  final Vector3 position;

  /// How many times its own `billboardMetres` its side is.
  final double size;

  /// The colour to multiply its pixels by (0xAARRGGBB).
  final int tint;

  /// For an aimed one: the way it is going.
  final Vector3? direction;

  /// The frame of a flipbook of [frameCount] frames at [fps].
  int frame(int frameCount, double fps) {
    final k = (seconds * fps).floor();
    return loop ? k % frameCount : k.clamp(0, frameCount - 1);
  }

  /// Its square's corners (top left, top right, bottom right, bottom
  /// left) facing a camera whose [right] and [up] are given, from its
  /// .vfx.json's `billboardMetres`, `pivot` and (an aimed one)
  /// `aimDegrees`. [flat]: the .vfx.json has `flat` (it lies on the ground,
  /// whatever the camera).
  List<Vector3> corners(
    Vector3 right,
    Vector3 up, {
    required double billboardMetres,
    required double pivotX,
    required double pivotY,
    double? aimDegrees,
    bool flat = false,
  }) {
    // (One that lies on the ground: its right along +x, its up along -z.)
    if (flat) {
      right = Vector3(1, 0, 0);
      up = Vector3(0, 0, -1);
    }
    final m = billboardMetres * size;
    var turn = 0.0;
    final d = direction;
    if (d != null && aimDegrees != null) {
      turn = math.atan2(d.dot(up), d.dot(right)) - aimDegrees * math.pi / 180;
    }
    final c = math.cos(turn), s = math.sin(turn);
    return [
      for (final (x, y) in [
        (-pivotX * m, pivotY * m),
        ((1 - pivotX) * m, pivotY * m),
        ((1 - pivotX) * m, -(1 - pivotY) * m),
        (-pivotX * m, -(1 - pivotY) * m),
      ])
        position + right * (x * c - y * s) + up * (x * s + y * c),
    ];
  }
}

/// Plays a catching look (vfx_kit's `catch_looks.json`) on a model: the
/// way in takes it from where it stands to a point, the way out brings it
/// from the point to where it stands.
///
/// Call [apply] every frame with the seconds since the start, draw what
/// [cues] gives, and call [restore] when it is over: after the way out the
/// model is exactly as it was (after the way in, restore it once it is
/// hidden or taken away). The model's node must not be moved by anything
/// else meanwhile; its own animation may go on.
class CatchLookPlayer {
  /// [file] is the decoded `catch_looks.json`, [look] one of its looks'
  /// names, [out] the way out. [point] is where the model goes to or
  /// comes from and [groundY] the height of the ground under it, both in
  /// the space [node] sits in (the scene's, for a node at its root).
  /// [shadows]: nodes under [node] that are not its body but its shadow
  /// on the ground (a blob): not measured or changed, and hidden for as
  /// long as the body is not standing whole in its place.
  CatchLookPlayer(
    Map<String, Object?> file,
    String look,
    this.node, {
    required Vector3 point,
    bool out = false,
    double? groundY,
    this.shadows = const [],
  }) : point = point.clone(),
       _position = node.position.clone(),
       _rotation = node.rotation.clone(),
       _scale = node.scale.clone() {
    final l = (file['looks']! as List).cast<Map>().firstWhere(
      (l) => l['name'] == look,
    );
    final pass = l[out ? 'out' : 'in'] as Map;
    seconds = _n(pass['seconds']);
    _arc = _n(pass['arc']);
    _tracks = {
      for (final e in (pass['tracks'] as Map).entries)
        e.key as String: _keys(e.value),
    };
    _effects = [for (final e in pass['effects'] as List) e as Map];
    _hold = _n(l['hold']);
    // (A pass with an order of its own for the pieces uses it.)
    final reveal = {...l['reveal'] as Map, ...?(pass['reveal'] as Map?)};
    final from = reveal['from'] as String, noise = _n(reveal['noise']);
    final colour = _argb(reveal['edgeColour']);
    final body = (l['body'] as Map?) ?? const {};
    final style = body['style'] as String? ?? 'flat';
    _edge = switch (style) {
      'shaded' => Surface(color: colour),
      'glass' => Surface(color: colour, clear: Clear.glass),
      'glow' => Surface(
        color: colour,
        lit: false,
        clear: const Clear(glow: true, cover: 0.4, edge: 0.9),
      ),
      _ => Surface(color: colour, lit: false),
    };
    // (Its own picture and light under the colour.)
    if (style == 'tinted') {
      final made = <Surface?, Surface>{};
      _edgeOf = (own) => made[own] ??= Surface(
        color: colour,
        texture: own?.texture,
        lit: own?.lit ?? true,
        doubleSided: own?.doubleSided ?? false,
      );
    }
    if (body['rim'] != null) {
      _rimEdge = Surface(color: _argb(body['rim']), lit: false);
      _rim = _n(body['rimWidth'] ?? 0.06);
    }
    // (The key of vfx_kit's Reveal.)
    _dissolve = Dissolve(
      node,
      key: (height, across, random, depth) {
        final base = switch (from) {
          'top' => 1 - height,
          'centre' => across,
          'front' => 1 - depth,
          _ => height,
        };
        return base * (1 - noise) + random * noise;
      },
      skip: shadows.contains,
      parts: true,
    );
    _shadowsShown = [for (final n in shadows) n.visible];

    // The model's box as it stands (a skinned one as its joints hold it
    // now), in its node's own space.
    final lo = Vector3.all(double.infinity), hi = Vector3.all(-double.infinity);
    final worlds = <Node, Matrix4>{};
    void place(Node n, Matrix4 world) {
      worlds[n] = world;
      for (final c in n.children) {
        place(c, world * c.local);
      }
    }

    place(node, Matrix4.identity());
    void walk(Node n, Matrix4 world) {
      // (What is not drawn is not its body.)
      if (!n.visible) return;
      final mesh = n.mesh;
      if (mesh != null && !shadows.contains(n)) {
        final skin = n.skin;
        final v = Vector3.zero(), sum = Vector3.zero();
        if (skin != null && skin.joints.every(worlds.containsKey)) {
          final mats = [
            for (final (i, j) in skin.joints.indexed)
              worlds[j]! * skin.inverseBind[i],
          ];
          final p = skin.bindPositions;
          for (var i = 0; i * 3 + 2 < p.length; i++) {
            sum.setZero();
            var total = 0.0;
            for (var k = 0; k < 4; k++) {
              final w = skin.weights[i * 4 + k];
              if (w == 0) continue;
              v.setValues(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]);
              mats[skin.jointIndices[i * 4 + k]].transform3(v);
              sum.addScaled(v, w);
              total += w;
            }
            if (total <= 0) continue;
            sum.scale(1 / total);
            Vector3.min(lo, sum, lo);
            Vector3.max(hi, sum, hi);
          }
        } else {
          final p = mesh.positions;
          for (var i = 0; i + 2 < p.length; i += 3) {
            v.setValues(p[i], p[i + 1], p[i + 2]);
            world.transform3(v);
            Vector3.min(lo, v, lo);
            Vector3.max(hi, v, hi);
          }
        }
      }
      for (final c in n.children) {
        walk(c, world * c.local);
      }
    }

    walk(node, Matrix4.identity());
    if (lo.x > hi.x) {
      lo.setZero();
      hi.setZero();
    }
    _anchor = Vector3(
      (lo.x + hi.x) / 2,
      lo.y + (hi.y - lo.y) * _hold,
      (lo.z + hi.z) / 2,
    );
    height = (hi.y - lo.y) * _scale.y.abs();
    final across = math.max(
      (hi.x - lo.x) * _scale.x.abs(),
      (hi.z - lo.z) * _scale.z.abs(),
    );
    size = math.max(math.max(height, across * 0.9), 1e-6);
    _stood = _place(_anchor, _position, _rotation, _scale);
    final foot = _stood.y - _hold * height;
    _gap = math.max(0, foot - (groundY ?? _position.y));
    _ground = foot - _gap;
    final r = size / _n(file['bodyMetres'] ?? 2);
    final sizing = file['effectSizing'] as Map?;
    _unit = _sized(r, sizing?['body'] as Map?);
    _unitThere = _sized(r, sizing?['point'] as Map?);
  }

  final Node node;
  final Vector3 point;
  final List<Node> shadows;
  late final List<bool> _shadowsShown;
  final Vector3 _position, _scale;
  final Quaternion _rotation;

  /// How long the pass is.
  late final double seconds;

  /// The model's height and its size (the bigger of its height and most
  /// of its width or length), as it stands.
  late final double height, size;

  late final double _arc, _hold, _gap, _ground, _unit, _unitThere;
  late final Map<String, List<(double, double)>> _tracks;
  late final List<Map> _effects;
  late final Surface _edge;
  Surface Function(Surface? own)? _edgeOf;
  Surface? _rimEdge;
  double _rim = 0;
  late final Dissolve _dissolve;
  late final Vector3 _anchor, _stood;

  /// Where the body's held point is now (before any shake).
  Vector3 _held = Vector3.zero();
  double _tallNow = 1;

  static double _n(Object? v) => (v! as num).toDouble();

  /// The file's `effectSizing`: how big effects are drawn on a creature
  /// [r] times the size the looks were drawn on (as it is, without one).
  static double _sized(double r, Map? m) {
    if (m == null) return r;
    final even = (m['even'] as List).cast<num>();
    final power = _n(m['power']);
    final lo = even[0].toDouble(), hi = even[1].toDouble();
    final v = r < lo
        ? lo * math.pow(r / lo, power)
        : r > hi
        ? hi * math.pow(r / hi, power)
        : r;
    return v.clamp(_n(m['least']), _n(m['most'])).toDouble();
  }

  static int _argb(Object? v) =>
      int.parse((v! as String).replaceFirst('#', ''), radix: 16);

  static List<(double, double)> _keys(Object? v) => [
    for (final k in v! as List) (_n((k as List)[0]), _n(k[1])),
  ];

  static double _at(List<(double, double)> k, double t) {
    if (t <= k.first.$1) return k.first.$2;
    for (var i = 1; i < k.length; i++) {
      if (t <= k[i].$1) {
        final (t0, v0) = k[i - 1];
        final (t1, v1) = k[i];
        return t1 <= t0 ? v1 : v0 + (v1 - v0) * (t - t0) / (t1 - t0);
      }
    }
    return k.last.$2;
  }

  static Vector3 _place(Vector3 p, Vector3 at, Quaternion turn, Vector3 scale) {
    final v = Vector3(p.x * scale.x, p.y * scale.y, p.z * scale.z);
    turn.rotate(v);
    return v + at;
  }

  /// A point [along] of the way (0..1) from [from] to the point, lifted
  /// by [arc] of the way's length in the middle.
  Vector3 _way(Vector3 from, double along, double arc) {
    final p = from + (point - from) * along;
    p.y += arc * math.sin(math.pi * along) * (point - from).length;
    return p;
  }

  double _track(String name, double t) => _at(_tracks[name]!, t);

  /// Sets the model as it is [t] seconds into the pass.
  void apply(double t) {
    t = t.clamp(0.0, seconds);
    final shown = _track('shown', t), lit = _track('lit', t);
    _dissolve.apply(
      front: shown >= 1 ? 1.0001 : shown,
      band: lit <= 0 ? 0 : (lit >= 1 ? 2 : lit),
      edge: _edge,
      edgeOf: _edgeOf,
      // (No wider than what is lit.)
      rim: lit <= 0 ? 0 : math.min(_rim, lit),
      rimEdge: _rimEdge,
    );
    final size = _track('size', t);
    final wide = size * _track('wide', t);
    _tallNow = size * _track('tall', t);
    final rise = _track('rise', t), travel = _track('travel', t);
    final standing =
        shown >= 1 && wide == 1 && _tallNow == 1 && rise == 0 && travel == 0;
    for (final (i, n) in shadows.indexed) {
      n.visible = _shadowsShown[i] && standing;
    }
    node.scale.setValues(_scale.x * wide, _scale.y * _tallNow, _scale.z * wide);
    node.rotation.setFrom(
      _rotation *
          Quaternion.axisAngle(
            Vector3(0, 1, 0),
            _track('spin', t) * 2 * math.pi,
          ),
    );
    final from = _stood.clone()..y += rise * height - _track('drop', t) * _gap;
    _held = _way(from, travel, _arc);
    final p = _held.clone();
    final shake = _track('shake', t) * this.size;
    if (shake > 0) {
      // (A new place thirty times a second, the same every time.)
      final k = (t * 30).floor();
      p.x += (_noise(k * 2) - 0.5) * 2 * shake;
      p.z += (_noise(k * 2 + 1) - 0.5) * 2 * shake;
    }
    node.position.setFrom(
      p - _place(_anchor, Vector3.zero(), node.rotation, node.scale),
    );
  }

  static double _noise(int k) {
    var h = (k * 73856093) ^ 0x5bd1e995;
    h = (h ^ (h >> 13)) * 0x5bd1e995 & 0x7fffffff;
    h ^= h >> 15;
    return (h & 0xffff) / 0xffff;
  }

  /// The effects to draw [t] seconds into the pass (after [apply] at the
  /// same [t], for the ones that follow the body).
  List<CatchCueNow> cues(double t) {
    final out = <CatchCueNow>[];
    for (final e in _effects) {
      final at = _n(e['at']), until = _n(e['until']);
      if (t < at || t >= until) continue;
      final along = _keys(e['along']);
      final arc = _n(e['arc']);
      final Vector3 start;
      if (e['ground'] == true) {
        start = Vector3(_stood.x, _ground, _stood.z);
      } else if (e['follow'] == true) {
        start = _held.clone()..y += (_n(e['up']) - _hold) * height * _tallNow;
      } else {
        start = _stood.clone()..y += (_n(e['up']) - _hold) * height;
      }
      final f = _at(along, t);
      final here = _way(start, f, arc);
      Vector3? going;
      if (e['aimed'] == true) {
        going =
            _way(start, _at(along, t + 0.02), arc) -
            _way(start, _at(along, t - 0.02), arc);
        if (going.length2 < 1e-12) going = point - start;
        if (going.length2 < 1e-12) {
          going = null;
        } else {
          going.normalize();
        }
      }
      final scale = (e['scale'] as List).cast<num>();
      out.add(
        CatchCueNow(
          effect: e['effect'] as String,
          seconds: e['backward'] == true ? until - t : t - at,
          loop: e['loop'] == true,
          position: here,
          size:
              (scale[0] + (scale[1] - scale[0]) * f) *
              (_unit + (_unitThere - _unit) * f.clamp(0.0, 1.0)),
          tint: int.parse(
            (e['tint'] as String).replaceFirst('#', ''),
            radix: 16,
          ),
          direction: going,
        ),
      );
    }
    return out;
  }

  /// Puts the model back exactly as it was: whole, in its place.
  void restore() {
    _dissolve.restore();
    for (final (i, n) in shadows.indexed) {
      n.visible = _shadowsShown[i];
    }
    node.position.setFrom(_position);
    node.rotation.setFrom(_rotation);
    node.scale.setFrom(_scale);
  }
}
