import 'dart:math' as math;

import 'package:vector_math/vector_math_64.dart';

/// A flipbook of a spotted mark at one moment: what to draw and where.
class SpottedCueNow {
  SpottedCueNow({
    required this.effect,
    required this.seconds,
    required this.ground,
    required this.position,
    required this.size,
    required this.tilt,
    required this.tint,
  });

  /// The flipbook's name (`<effect>.png`, `<effect>.vfx.json`).
  final String effect;

  /// How far into the flipbook it is (frame = seconds x its fps, the last
  /// one held).
  final double seconds;

  /// It lies flat on the ground ([position]: its middle); else it faces
  /// the camera ([position]: the middle of its lower edge).
  final bool ground;
  final Vector3 position;

  /// How many times its own `billboardMetres` its side is.
  final double size;

  /// Radians it is turned anticlockwise about its own middle.
  final double tilt;

  /// The colour to multiply its pixels by (0xAARRGGBB).
  final int tint;

  /// The frame of a flipbook of [frameCount] frames at [fps].
  int frame(int frameCount, double fps) =>
      (seconds * fps).floor().clamp(0, frameCount - 1);

  /// Its corners (top left, top right, bottom right, bottom left), from
  /// its .vfx.json's `billboardMetres` and the shape of a frame (height
  /// over width). One over a head faces a camera whose [right] and [up]
  /// are given; one on the ground lies flat, whatever they are.
  List<Vector3> corners(
    Vector3 right,
    Vector3 up, {
    required double billboardMetres,
    double shape = 1,
  }) {
    final w = billboardMetres * size, h = w * shape;
    if (ground) {
      final x = Vector3(1, 0, 0), z = Vector3(0, 0, 1);
      return [
        position - x * (w / 2) - z * (h / 2),
        position + x * (w / 2) - z * (h / 2),
        position + x * (w / 2) + z * (h / 2),
        position - x * (w / 2) + z * (h / 2),
      ];
    }
    // (Turned about its middle, which is half its height over its place.)
    final mid = position + up * (h / 2);
    final c = math.cos(tilt), s = math.sin(tilt);
    return [
      for (final (x, y) in [
        (-w / 2, h / 2),
        (w / 2, h / 2),
        (w / 2, -h / 2),
        (-w / 2, -h / 2),
      ])
        mid + right * (x * c - y * s) + up * (x * s + y * c),
    ];
  }
}

/// A spotted mark at one moment.
class SpottedMarkNow {
  SpottedMarkNow({
    required this.cues,
    required this.hop,
    required this.lean,
    required this.zoom,
    required this.joltYaw,
    required this.joltPitch,
    required this.frozen,
    required this.over,
  });

  /// What to draw.
  final List<SpottedCueNow> cues;

  /// Metres the person's feet are off the ground, and radians they tip
  /// back from what they face (below 0: forward), about their feet.
  final double hop, lean;

  /// The camera: its field of view times this, and radians to add to its
  /// yaw and pitch.
  final double zoom, joltYaw, joltPitch;

  /// Everything else in the picture stands still now.
  final bool frozen;

  /// It is past its seconds: nothing to draw, all as it was.
  final bool over;
}

/// Plays a spotted mark (vfx_kit's `spotted_marks.json`) over anyone's
/// head, from the decoded file alone.
///
/// Call [at] every frame with the seconds since it began, where the
/// person's feet are and how tall they are; draw its cues, lift and tip
/// the person and nudge the camera as it says. Once it is [SpottedMarkNow.over]
/// everything is as it was.
class SpottedMarkPlayer {
  /// [file] is the decoded `spotted_marks.json`, [mark] one of its marks'
  /// names.
  SpottedMarkPlayer(Map<String, Object?> file, this.mark) {
    final m = (file['marks']! as List).cast<Map>().firstWhere(
      (m) => m['name'] == mark,
    );
    seconds = _n(m['seconds']);
    kind = m['kind'] as String;
    colour = int.parse((m['colour'] as String).substring(1), radix: 16);
    _parts = [for (final p in m['parts'] as List) p as Map];
    final person = (m['person'] as Map)['tracks'] as Map;
    final picture = m['picture'] as Map;
    _hop = _keys(person['hop']);
    _lean = _keys(person['lean']);
    _zoom = _keys((picture['tracks'] as Map)['zoom']);
    _jolt = _keys((picture['tracks'] as Map)['jolt']);
    _freeze = _keys(picture['freeze']);
  }

  /// Every mark's name in [file], those only that suit: of [kind]
  /// (`spotted`, `lost`, `appears`), for [who] (`warden`, `rival`,
  /// `gymLeader`...), at [time] (`day`, `night`). The first is the one
  /// that suits best: marks say whom they suit most first.
  static List<String> suiting(
    Map<String, Object?> file, {
    String? kind = 'spotted',
    String? who,
    String? time,
  }) {
    final fit = <(int, String)>[];
    for (final m in (file['marks']! as List).cast<Map>()) {
      if (kind != null && m['kind'] != kind) continue;
      final suits = m['suits'] as Map;
      final whom = (suits['who'] as List).indexOf(who);
      if (who != null && whom < 0) continue;
      if (time != null && !(suits['time'] as List).contains(time)) continue;
      fit.add((whom, m['name'] as String));
    }
    // (Stable: the file's order among equals.)
    final order = [for (final (i, f) in fit.indexed) (f.$1, i, f.$2)]
      ..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    return [for (final f in order) f.$3];
  }

  final String mark;
  late final String kind;

  /// How long it lasts.
  late final double seconds;

  /// Its main colour (0xAARRGGBB).
  late final int colour;

  late final List<Map> _parts;
  late final List<(double, double)> _hop, _lean, _zoom, _jolt, _freeze;

  /// The flipbooks it needs.
  Set<String> get effects => {for (final p in _parts) p['effect'] as String};

  /// The mark [t] seconds in, over someone whose [feet] are there and who
  /// is [height] metres tall. [right]: the camera's right (for marks that
  /// slide sideways; without it they do not).
  SpottedMarkNow at(
    double t, {
    required Vector3 feet,
    required double height,
    Vector3? right,
  }) {
    final over = t >= seconds || t < 0;
    final hop = over ? 0.0 : _at(_hop, t);
    final jolt = over ? 0.0 : _at(_jolt, t) * math.pi / 180;
    return SpottedMarkNow(
      cues: [
        if (!over)
          for (final p in _parts)
            if (t >= _n(p['at']) && t < _n(p['until']))
              () {
                final tracks = p['tracks'] as Map;
                double v(String k) => _at(_keys(tracks[k]), t);
                final ground = p['where'] == 'ground';
                final up = ground
                    ? _n(p['above'])
                    : height + hop + _n(p['above']) + v('rise');
                final at = feet + Vector3(0, up, 0);
                if (!ground && right != null) at.addScaled(right, v('slide'));
                return SpottedCueNow(
                  effect: p['effect'] as String,
                  seconds: t - _n(p['at']),
                  ground: ground,
                  position: at,
                  size: v('size'),
                  tilt: ground ? 0 : v('tilt') * math.pi / 180,
                  tint: int.parse(
                    (p['tint'] as String).substring(1),
                    radix: 16,
                  ),
                );
              }(),
      ],
      hop: hop,
      lean: over ? 0 : _at(_lean, t) * math.pi / 180,
      zoom: over ? 1 : _at(_zoom, t),
      // (A shake anyone can do again: two sines that do not keep step.)
      joltYaw: jolt * math.sin(t * 97),
      joltPitch: jolt * math.sin(t * 71 + 1.3),
      frozen: !over && _freeze.any((f) => t >= f.$1 && t < f.$1 + f.$2),
      over: over,
    );
  }

  static double _n(Object? v) => (v! as num).toDouble();

  static List<(double, double)> _keys(Object? v) => [
    for (final k in (v! as List).cast<List>()) (_n(k[0]), _n(k[1])),
  ];

  static double _at(List<(double, double)> k, double t) {
    if (k.isEmpty) return 0;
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
}
