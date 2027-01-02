import 'dart:math' as math;

import 'package:vector_math/vector_math_64.dart';

import 'catch_look_player.dart' show CatchCueNow;
import 'dissolve.dart';
import 'mesh.dart';
import 'scene.dart';

/// A part of a moment's screen at one instant: what to draw over the
/// picture.
class MomentScreenNow {
  MomentScreenNow({
    required this.kind,
    required this.colour,
    required this.alpha,
    this.blend = 'over',
    this.effect,
    this.seconds = 0,
    this.loop = false,
    this.size = 1,
    this.onBody = false,
    this.share = 0,
    this.turn = 0,
    this.flip = 1,
    this.lift = 0,
    this.dark = 0,
  });

  /// `wash`, `book`, `bars`, `edges` or `thing`.
  final String kind;

  /// 0xAARRGGBB, and how strong the part is now (0..1).
  final int colour;
  final double alpha;

  /// A wash: `over`, `add` or `multiply`.
  final String blend;

  /// A book: the flipbook's name, how far into it it is, whether it goes
  /// round, its frame's side over the screen's longer side, and whether
  /// its middle is the body's place on the screen (else the screen's).
  final String? effect;
  final double seconds;
  final bool loop;
  final double size;
  final bool onBody;

  /// Bars: each bar's share of the height.
  final double share;

  /// A thing ([size]: its side over the screen's shorter side): turns,
  /// width (below 0: its back), how far over the middle, and how much of
  /// it is only its shape in [colour].
  final double turn, flip, lift, dark;

  /// The frame of a book of [frameCount] frames at [fps].
  int frame(int frameCount, double fps) {
    final k = (seconds * fps).floor();
    return loop ? k % frameCount : k.clamp(0, frameCount - 1);
  }
}

/// Plays a moment (vfx_kit's `moments.json`) on a model, or with no model
/// (only the screen and the camera).
///
/// Every frame: [apply] with the seconds since the start, draw what
/// [cues] gives in the scene and what [screen] gives over the picture,
/// run the picture's time at [pace], shake the camera by [quake] and
/// multiply its field of view by [zoom]. When it is over call [restore],
/// unless [stays] (the body is left as it ended until the game takes it
/// away: then [restore] before it is used again). The model's node must
/// not be scaled by anything else meanwhile; its own animation may go on,
/// and its place and facing may be set anew before each [apply].
class MomentPlayer {
  /// [file] is the decoded `moments.json`, [moment] one of its moments'
  /// names. [groundY]: the height of the ground under [node], in the
  /// space it sits in. [shadows]: nodes under [node] that are its shadow
  /// on the ground, not its body.
  MomentPlayer(
    Map<String, Object?> file,
    String moment,
    this.node, {
    double? groundY,
    this.shadows = const [],
  }) {
    final m = (file['moments']! as List).cast<Map>().firstWhere(
      (m) => m['name'] == moment,
    );
    name = moment;
    kind = m['kind'] as String;
    seconds = _n(m['seconds']);
    length = _n(m['length'] ?? m['seconds']);
    stays = m['stays'] == true;
    _tracks = {
      for (final part in ['body', 'camera'])
        for (final e in (m[part] as Map).entries)
          e.key as String: _keys(e.value),
    };
    _effects = [for (final e in m['effects'] as List) e as Map];
    _screen = [for (final e in m['screen'] as List) e as Map];
    final n = node;
    if (n == null) return;
    _position = n.position.clone();
    _rotation = n.rotation.clone();
    _scale = n.scale.clone();
    _shadowsShown = [for (final s in shadows) s.visible];
    bool moves(String k, double rest) =>
        _tracks[k]!.any((key) => key.$2 != rest);
    if (moves('shown', 1) || moves('lit', 0)) {
      final reveal = m['reveal'] as Map;
      final from = reveal['from'] as String, noise = _n(reveal['noise']);
      _edge = Surface(color: _colour(reveal['edgeColour']), lit: false);
      _dissolve = Dissolve(
        n,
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
    }
    final box = _box(n);
    final lo = box.$1, hi = box.$2;
    _foot = Vector3((lo.x + hi.x) / 2, lo.y, (lo.z + hi.z) / 2);
    _tall = hi.y - lo.y;
    height = _tall * _scale.y.abs();
    final across = math.max(
      (hi.x - lo.x) * _scale.x.abs(),
      (hi.z - lo.z) * _scale.z.abs(),
    );
    size = math.max(math.max(height, across * 0.9), 1e-6);
    _unit = size / _n(file['bodyMetres'] ?? 2);
    final stood = _place(_foot, _position, _rotation, _scale);
    _gap = math.max(0, stood.y - (groundY ?? _position.y));
  }

  /// The model (null: none).
  final Node? node;
  final List<Node> shadows;
  late final String name, kind;

  /// How long the moment is, and how long until the last of its effects
  /// has played out.
  late final double seconds, length;

  /// The body is left as the moment ends.
  late final bool stays;

  /// The model's height and its size as it stands (0 with no model).
  double height = 0, size = 0;

  late final Map<String, List<(double, double)>> _tracks;
  late final List<Map> _effects, _screen;
  late final Vector3 _position, _scale, _foot;
  late final Quaternion _rotation;
  late final List<bool> _shadowsShown;
  late final double _tall, _unit, _gap;
  Dissolve? _dissolve;
  Surface? _edge;

  /// Where the foot and the top of the body are now, and where its foot
  /// stands, in the space the node sits in.
  Vector3 _footNow = Vector3.zero(), _upNow = Vector3(0, 1, 0);
  Vector3 _stood = Vector3.zero();

  static double _n(Object? v) => (v! as num).toDouble();

  static int _colour(Object? v) =>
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

  /// The model's box as it stands (a skinned one as its joints hold it
  /// now), in its node's own space.
  (Vector3, Vector3) _box(Node node) {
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
    return (lo, hi);
  }

  double _track(String name, double t) => _at(_tracks[name]!, t);

  /// How fast the picture's time runs [t] seconds in (0: it stands
  /// still), how hard the camera shakes (0..1) and what its field of view
  /// is multiplied by.
  double pace(double t) => t >= seconds ? 1 : _track('pace', t);
  double quake(double t) => t >= seconds ? 0 : _track('quake', t);
  double zoom(double t) => t >= seconds ? 1 : _track('zoom', t);

  /// Whether it is over [t] seconds in, its last effect played out.
  bool over(double t) => t >= length;

  /// The middle of the body now, in the space the node sits in (null: no
  /// body): where the screen's `onBody` parts belong.
  Vector3? get middle =>
      node == null ? null : _footNow + _upNow * (height * 0.5);

  /// Sets the model as it is [t] seconds into the moment. ([placed]: the
  /// node's place and facing have been set anew since the last call, as a
  /// game's own mover does each frame; else they are taken as they were at
  /// the start.)
  void apply(double t, {bool placed = false}) {
    final n = node;
    if (n == null) return;
    t = t.clamp(0.0, seconds);
    final at = placed ? n.position.clone() : _position;
    final facing = placed ? n.rotation.clone() : _rotation;
    if (_dissolve case final d?) {
      final shown = _track('shown', t), lit = _track('lit', t);
      d.apply(
        front: shown >= 1 ? 1.0001 : shown,
        band: lit <= 0 ? 0 : (lit >= 1 ? 2 : lit),
        edge: _edge!,
      );
    }
    final s = _track('size', t);
    final wide = s * _track('wide', t), tall = s * _track('tall', t);
    final rise = _track('rise', t);
    final tip = _track('tip', t), nod = _track('nod', t);
    final shownNow = _track('shown', t);
    final standing =
        shownNow >= 1 && wide == 1 && tall == 1 && rise == 0 && tip == 0;
    for (final (i, sh) in shadows.indexed) {
      sh.visible = _shadowsShown[i] && standing;
    }
    n.scale.setValues(_scale.x * wide, _scale.y * tall, _scale.z * wide);
    // (Over onto its side, and forward: about its foot.)
    final ahead = facing.rotated(Vector3(0, 0, 1));
    final side = facing.rotated(Vector3(1, 0, 0));
    final over =
        Quaternion.axisAngle(ahead, tip * 2 * math.pi) *
        Quaternion.axisAngle(side, nod * 2 * math.pi);
    n.rotation.setFrom(
      over *
          facing *
          Quaternion.axisAngle(
            Vector3(0, 1, 0),
            _track('spin', t) * 2 * math.pi,
          ),
    );
    _stood = _place(_foot, at, facing, _scale);
    final p = _stood.clone()..y += rise * height;
    _upNow = over.rotated(Vector3(0, 1, 0)) * tall;
    final shake = _track('shake', t) * size;
    _footNow = p.clone();
    if (shake > 0) {
      final k = (t * 30).floor();
      p.x += (_noise(k * 2) - 0.5) * 2 * shake;
      p.z += (_noise(k * 2 + 1) - 0.5) * 2 * shake;
    }
    n.position.setFrom(p - _place(_foot, Vector3.zero(), n.rotation, n.scale));
  }

  static double _noise(int k) {
    var h = (k * 73856093) ^ 0x5bd1e995;
    h = (h ^ (h >> 13)) * 0x5bd1e995 & 0x7fffffff;
    h ^= h >> 15;
    return (h & 0xffff) / 0xffff;
  }

  /// The effects to draw in the scene [t] seconds in (after [apply] at
  /// the same [t]). None with no body.
  List<CatchCueNow> cues(double t) {
    final out = <CatchCueNow>[];
    if (node == null) return out;
    for (final e in _effects) {
      final at = _n(e['at']), until = _n(e['until']);
      if (t < at || t >= until) continue;
      final Vector3 here;
      if (e['ground'] == true) {
        here = Vector3(_stood.x, _stood.y - _gap + 0.02, _stood.z);
      } else if (e['follow'] == true) {
        here = _footNow + _upNow * (_n(e['up']) * height);
      } else {
        here = _stood.clone()..y += _n(e['up']) * height;
      }
      out.add(
        CatchCueNow(
          effect: e['effect'] as String,
          seconds: t - at,
          loop: e['loop'] == true,
          position: here,
          size: _n(e['scale']) * _unit,
          tint: _colour(e['tint']),
        ),
      );
    }
    return out;
  }

  /// What to draw over the picture [t] seconds in, in this order.
  List<MomentScreenNow> screen(double t) {
    final out = <MomentScreenNow>[];
    if (t >= seconds) return out;
    for (final s in _screen) {
      final at = _n(s['at']), until = _n(s['until']);
      if (t < at || t >= until) continue;
      double track(String k, double rest) =>
          s[k] == null ? rest : _at(_keys(s[k]), t);
      out.add(
        MomentScreenNow(
          kind: s['kind'] as String,
          colour: _colour(s['colour']),
          alpha: track('alpha', 1).clamp(0.0, 1.0),
          blend: s['blend'] as String? ?? 'over',
          effect: s['effect'] as String?,
          seconds: t - at,
          loop: s['loop'] == true,
          size: track('size', 1),
          onBody: s['onBody'] == true,
          share: track('share', 0),
          turn: track('turn', 0),
          flip: track('flip', 1),
          lift: track('lift', 0),
          dark: track('dark', 0),
        ),
      );
    }
    return out;
  }

  /// Puts the model back exactly as it was: whole, in its place.
  void restore() {
    final n = node;
    if (n == null) return;
    _dissolve?.restore();
    for (final (i, s) in shadows.indexed) {
      s.visible = _shadowsShown[i];
    }
    n.position.setFrom(_position);
    n.rotation.setFrom(_rotation);
    n.scale.setFrom(_scale);
  }
}
