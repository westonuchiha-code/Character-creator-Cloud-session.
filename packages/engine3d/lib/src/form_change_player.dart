import 'dart:math' as math;

import 'package:vector_math/vector_math_64.dart';

import 'catch_look_player.dart' show CatchCueNow;
import 'dissolve.dart';
import 'mesh.dart';
import 'scene.dart';

/// Where a changing form scene's camera is at one moment.
class FormCameraNow {
  FormCameraNow(this.position, this.yaw, this.pitch, this.fov);
  final Vector3 position;

  /// As [Camera]'s: radians, 0 looks along -Z.
  final double yaw, pitch;

  /// Upright angle of view, degrees.
  final double fov;
}

/// A changing form scene's backdrop at one moment (0xAARRGGBB each).
class FormBackdropNow {
  FormBackdropNow(this.sky, this.horizon, this.floor, this.ambient, this.light);
  final int sky, horizon, floor, ambient, light;
}

/// One of the two bodies of a scene: its node, measured as it stands, and
/// what the scene's tracks do to it.
class _Body {
  _Body(this.node, this.shadows, Map j)
    : _position = node.position.clone(),
      _rotation = node.rotation.clone(),
      _scale = node.scale.clone(),
      _visible = node.visible,
      hold = _n(j['hold']),
      colour = _hues(j['colour']),
      tracks = {
        for (final e in (j['tracks'] as Map).entries)
          e.key as String: _keys(e.value),
      } {
    final reveal = j['reveal'] as Map;
    final from = reveal['from'] as String, noise = _n(reveal['noise']);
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

    // Its box as it stands (a skinned one as its joints hold it now), in
    // its node's own space.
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
      lo.y + (hi.y - lo.y) * hold,
      (lo.z + hi.z) / 2,
    );
    height = math.max((hi.y - lo.y) * _scale.y.abs(), 1e-6);
    final across = math.max(
      (hi.x - lo.x) * _scale.x.abs(),
      (hi.z - lo.z) * _scale.z.abs(),
    );
    size = math.max(height, across * 0.9);
    _stood = _place(_anchor, _position, _rotation, _scale);
    foot = _stood.clone()..y -= hold * height;
    facing = _rotation.rotated(Vector3(0, 0, 1));
    left = _rotation.rotated(Vector3(1, 0, 0));
  }

  final Node node;
  final List<Node> shadows;
  late final List<bool> _shadowsShown;
  final Vector3 _position, _scale;
  final Quaternion _rotation;
  final bool _visible;
  final double hold;
  final List<(double, int)> colour;
  final Map<String, List<(double, double)>> tracks;
  late final Dissolve _dissolve;
  final _edge = Surface(lit: false);
  late final Vector3 _anchor, _stood;

  /// The middle of the ground under it, the way it faces and its left.
  late final Vector3 foot, facing, left;
  late final double height, size;
  (double, double, int)? _last;

  static Vector3 _place(Vector3 p, Vector3 at, Quaternion turn, Vector3 scale) {
    final v = Vector3(p.x * scale.x, p.y * scale.y, p.z * scale.z);
    turn.rotate(v);
    return v + at;
  }

  /// What a body at rest has of each track.
  static const rest = {
    'shown': 1.0,
    'lit': 0.0,
    'size': 1.0,
    'wide': 1.0,
    'tall': 1.0,
    'deep': 1.0,
    'spin': 0.0,
    'shake': 0.0,
    'rise': 0.0,
    'slide': 0.0,
  };

  /// As it is [t] seconds in; from [heldAt] on (if not null) on its way
  /// back to rest, [back] of the way there ([gone]: not there at all).
  void apply(double t, {double? heldAt, double back = 0, bool gone = false}) {
    double v(String name) {
      final k = tracks[name]!;
      if (heldAt == null) return _at(k, t);
      final was = _at(k, heldAt);
      var to = rest[name]!;
      // (Round to the nearest whole turn.)
      if (name == 'spin') to = was.roundToDouble();
      return was + (to - was) * back;
    }

    final shown = gone ? 0.0 : v('shown'), lit = v('lit');
    final hue = _hue(colour, heldAt ?? t);
    final now = (shown, lit, hue);
    if (now != _last) {
      _last = now;
      _edge.color = hue;
      _dissolve.apply(
        front: shown >= 1 ? 1.0001 : shown,
        band: lit <= 0 ? 0 : (lit >= 1 ? 2 : lit),
        edge: _edge,
      );
    }
    node.visible = _visible && shown > 0;
    for (final n in shadows) {
      n.visible = false;
    }
    final size = v('size'), wide = size * v('wide');
    node.scale.setValues(
      _scale.x * wide,
      _scale.y * size * v('tall'),
      _scale.z * wide * v('deep'),
    );
    node.rotation.setFrom(
      _rotation *
          Quaternion.axisAngle(Vector3(0, 1, 0), v('spin') * 2 * math.pi),
    );
    final p = _stood.clone()
      ..y += v('rise') * height
      ..addScaled(facing, v('slide') * this.size);
    final shake = v('shake') * this.size;
    if (shake > 0) {
      final k = (t * 30).floor();
      p.x += (_noise(k * 2) - 0.5) * 2 * shake;
      p.z += (_noise(k * 2 + 1) - 0.5) * 2 * shake;
    }
    node.position.setFrom(
      p - _place(_anchor, Vector3.zero(), node.rotation, node.scale),
    );
  }

  void restore() {
    _dissolve.restore();
    _last = null;
    for (final (i, n) in shadows.indexed) {
      n.visible = _shadowsShown[i];
    }
    node
      ..visible = _visible
      ..position.setFrom(_position)
      ..rotation.setFrom(_rotation)
      ..scale.setFrom(_scale);
  }
}

double _n(Object? v) => (v! as num).toDouble();

List<(double, double)> _keys(Object? v) => [
  for (final k in v! as List) (_n((k as List)[0]), _n(k[1])),
];

int _hex(Object? v) =>
    int.parse((v! as String).replaceFirst('#', ''), radix: 16);

List<(double, int)> _hues(Object? v) => [
  for (final k in v! as List) (_n((k as List)[0]), _hex(k[1])),
];

double _at(List<(double, double)> k, double t) {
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

int _mix(int a, int b, double f) {
  var out = 0;
  for (var s = 0; s < 32; s += 8) {
    final x = (a >> s) & 0xFF, y = (b >> s) & 0xFF;
    out |= (x + (y - x) * f).round().clamp(0, 255) << s;
  }
  return out;
}

int _hue(List<(double, int)> k, double t) {
  if (t <= k.first.$1) return k.first.$2;
  for (var i = 1; i < k.length; i++) {
    if (t <= k[i].$1) {
      final (t0, v0) = k[i - 1];
      final (t1, v1) = k[i];
      return t1 <= t0 ? v1 : _mix(v0, v1, (t - t0) / (t1 - t0));
    }
  }
  return k.last.$2;
}

double _noise(int k) {
  var h = (k * 73856093) ^ 0x5bd1e995;
  h = (h ^ (h >> 13)) * 0x5bd1e995 & 0x7fffffff;
  h ^= h >> 15;
  return (h & 0xffff) / 0xffff;
}

/// Plays a changing form scene (vfx_kit's `form_changes.json`) on two
/// models: the one that changes and what it becomes. Put both in a scene
/// with nothing else, on the same spot, facing the same way.
///
/// Every frame, with the seconds since the start: call [apply], put the
/// camera where [cameraAt] says, colour the scene as [backdropAt] says,
/// draw what [cues] gives and lay [addAt] and [multiplyAt] over the
/// picture. When [seconds] have gone call [restore]: both models are then
/// exactly as they were (show the new one, or, after [holdBack], the old).
/// The models' own animation may go on; nothing else may move their nodes
/// meanwhile.
class FormChangePlayer {
  /// [file] is the decoded `form_changes.json`, [scene] one of its
  /// scenes' names. [oldShadows], [nextShadows]: nodes under each that
  /// are not its body but its shadow on the ground: not measured or
  /// changed, and hidden for the scene.
  FormChangePlayer(
    Map<String, Object?> file,
    String scene,
    Node old,
    Node next, {
    List<Node> oldShadows = const [],
    List<Node> nextShadows = const [],
  }) {
    final s = (file['scenes']! as List).cast<Map>().firstWhere(
      (s) => s['name'] == scene,
    );
    name = scene;
    _length = _n(s['seconds']);
    holdUntil = _n(s['holdUntil']);
    changedAt = _n(s['changedAt']);
    proudAt = _n(s['proudAt']);
    _old = _Body(old, oldShadows, s['old'] as Map);
    _next = _Body(next, nextShadows, s['new'] as Map);
    final camera = s['camera'] as Map;
    _fov = _n(camera['fov']);
    _camera = {
      for (final e in (camera['tracks'] as Map).entries)
        e.key as String: _keys(e.value),
    };
    final backdrop = s['backdrop'] as Map;
    floorWide = _n(backdrop['floorWide']) * math.max(_old.size, _next.size);
    _colours = {
      for (final e in (backdrop['colours'] as Map).entries)
        e.key as String: _hues(e.value),
    };
    _effects = [for (final e in s['effects'] as List) e as Map];
    final screen = s['screen'] as Map;
    _add = _hues(screen['add']);
    _multiply = _hues(screen['multiply']);
    _bodyMetres = _n(file['bodyMetres'] ?? 2);
  }

  /// The scene of [file] for a creature of [element] (null: none is
  /// named for it).
  static String? sceneFor(Map<String, Object?> file, String element) =>
      (file['elements'] as Map?)?[element] as String?;

  late final String name;
  late final double _length, _fov, _bodyMetres;

  /// Until when it may be stopped, when the new one is there, and from
  /// when it stands proud.
  late final double holdUntil, changedAt, proudAt;

  /// The floor's radius, in the models' own units.
  late final double floorWide;
  late final _Body _old, _next;
  late final Map<String, List<(double, double)>> _camera;
  late final Map<String, List<(double, int)>> _colours;
  late final List<Map> _effects;
  late final List<(double, int)> _add, _multiply;
  double? _heldAt;

  /// How long going back to the old one takes once it is stopped.
  static const backSeconds = 0.7;

  /// How long it is (after [holdBack]: until the old one is whole again).
  double get seconds => _heldAt == null ? _length : _heldAt! + backSeconds;

  /// Whether it was stopped.
  bool get held => _heldAt != null;

  /// Whether the new one is the one there [t] seconds in.
  bool changed(double t) => !held && t >= changedAt;

  /// Stops it [t] seconds in, if that is before [holdUntil]: the old one
  /// comes back whole. Whether it did.
  bool holdBack(double t) {
    if (_heldAt != null) return true;
    if (t >= holdUntil) return false;
    _heldAt = math.max(0, t);
    return true;
  }

  /// The middle of the floor.
  Vector3 get floorMiddle => _old.foot.clone();

  double _back(double t) =>
      _heldAt == null ? 0 : ((t - _heldAt!) / backSeconds).clamp(0.0, 1.0);

  /// The time the camera, backdrop and effects go by: it stands still
  /// once the scene is stopped.
  double _clock(double t) => math.min(t.clamp(0.0, seconds), _heldAt ?? 1e9);

  /// Sets both models as they are [t] seconds in.
  void apply(double t) {
    t = t.clamp(0.0, seconds);
    final back = _back(t);
    _old.apply(t, heldAt: _heldAt, back: back);
    _next.apply(t, heldAt: _heldAt, gone: held);
  }

  double _fit(double t) => _at(_camera['fit']!, t).clamp(0.0, 1.0);

  /// Where the camera is [t] seconds in. [room]: how many times further
  /// off than the scene says (a picture wider than high needs 1; a
  /// narrow one, or one partly covered, more).
  FormCameraNow cameraAt(double t, {double room = 1}) {
    final c = _clock(t);
    final fit = _fit(c);
    final size = _old.size + (_next.size - _old.size) * fit;
    final height = _old.height + (_next.height - _old.height) * fit;
    final at = _old.foot + (_next.foot - _old.foot) * fit
      ..y += height * _at(_camera['look']!, c);
    final turn = _at(_camera['turn']!, c) * 2 * math.pi;
    final tilt = _at(_camera['tilt']!, c) * math.pi / 180;
    final front = Quaternion.axisAngle(
      Vector3(0, 1, 0),
      turn,
    ).rotated(_old.facing);
    final way = front * math.cos(tilt) + Vector3(0, math.sin(tilt), 0);
    final far =
        _at(_camera['far']!, c) *
        room *
        (size / 2) /
        math.tan(_fov * math.pi / 360);
    final eye = at + way * far;
    final shake = _at(_camera['shake']!, c) * size;
    if (shake > 0 && !held) {
      final k = (t * 30).floor();
      eye.x += (_noise(k * 2 + 7) - 0.5) * 2 * shake;
      eye.y += (_noise(k * 2 + 8) - 0.5) * 2 * shake;
    }
    return FormCameraNow(
      eye,
      math.atan2(way.x, way.z),
      -math.asin(way.y),
      _fov,
    );
  }

  /// The backdrop's colours [t] seconds in.
  FormBackdropNow backdropAt(double t) {
    final c = _clock(t);
    int of(String k) => _hue(_colours[k]!, c);
    return FormBackdropNow(
      of('sky'),
      of('horizon'),
      of('floor'),
      of('ambient'),
      of('light'),
    );
  }

  /// The colour to add to the whole picture [t] seconds in (black:
  /// nothing), and the one to multiply it by (white: nothing).
  int addAt(double t) => _mix(_hue(_add, _clock(t)), 0xFF000000, _back(t));
  int multiplyAt(double t) =>
      _mix(_hue(_multiply, _clock(t)), 0xFFFFFFFF, _back(t));

  /// The effects to draw [t] seconds in, for a camera at [eye]: those
  /// furthest from it first.
  List<CatchCueNow> cues(double t, Vector3 eye) {
    final out = <CatchCueNow>[];
    // (Stopped: what was playing thins out with the old one's return.)
    final c = _clock(t), back = _back(t);
    if (back >= 1) return out;
    final fit = _fit(c);
    for (final e in _effects) {
      final at = _n(e['at']), until = _n(e['until']);
      if (c < at || c >= until) continue;
      final (double size, double height, Vector3 foot) = switch (e['of']) {
        'old' => (_old.size, _old.height, _old.foot),
        'next' => (_next.size, _next.height, _next.foot),
        _ => (
          _old.size + (_next.size - _old.size) * fit,
          _old.height + (_next.height - _old.height) * fit,
          _old.foot + (_next.foot - _old.foot) * fit,
        ),
      };
      final p = foot.clone()
        ..y += _n(e['up']) * height
        ..addScaled(_old.facing, _n(e['front']) * size)
        ..addScaled(_old.left, _n(e['side']) * size);
      final to = eye - p;
      if (to.length2 > 1e-12) {
        p.addScaled(to.normalized(), _n(e['near']) * size);
      }
      final scale = (e['scale'] as List).cast<num>();
      final f = until > at ? (c - at) / (until - at) : 0.0;
      var tint = _hex(e['tint']);
      if (back > 0) {
        tint = (tint & 0xFFFFFF) | (((tint >>> 24) * (1 - back)).round() << 24);
      }
      out.add(
        CatchCueNow(
          effect: e['effect'] as String,
          seconds: c - at,
          loop: e['loop'] == true,
          position: p,
          size: (scale[0] + (scale[1] - scale[0]) * f) * size / _bodyMetres,
          tint: tint,
        ),
      );
    }
    out.sort(
      (a, b) =>
          (b.position - eye).length2.compareTo((a.position - eye).length2),
    );
    return out;
  }

  /// Puts both models back exactly as they were: whole, in their place.
  void restore() {
    _old.restore();
    _next.restore();
  }
}
