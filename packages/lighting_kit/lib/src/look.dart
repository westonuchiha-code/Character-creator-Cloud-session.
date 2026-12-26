/// A lighting look: everything that lights a scene, as numbers a game or
/// a video can switch between and blend. A look never holds a place or a
/// thing: it lights whatever is put in it (a room, an outdoor area, a
/// character, a car).
///
/// Directions are written as where a light comes FROM: [FarLight.turn]
/// degrees round from the back of the place (-z), clockwise seen from
/// above (90: from +x; 180: from the front, +z, where a camera looking
/// at a thing's face stands), and [FarLight.height] degrees over the
/// horizon (below 0: from under, a floor's glow). The same way round as
/// an outdoor area's sky glow.
///
/// A look's own lights ([LightSpec]) stand round a subject (what the
/// shot is of): their places and reach are in subject sizes (1 = the
/// subject's radius, half its biggest side), from its middle, so one
/// look fits a child, a van and a room.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Vector3;

import 'anim.dart';
import 'colour.dart';

double _n(Object? v, double or) => (v as num?)?.toDouble() ?? or;
double _r(double v) => (v * 1000).round() / 1000;

/// Toward where a light at [turn], [height] (degrees) comes from.
Vector3 fromDirection(double turn, double height) {
  final a = turn * math.pi / 180, e = height * math.pi / 180;
  return Vector3(
    math.sin(a) * math.cos(e),
    math.sin(e),
    -math.cos(a) * math.cos(e),
  );
}

/// The turn (degrees) at which [from] stands round [subject]: a camera's
/// place, for the looks set out round the camera ([LightingLook.frame]).
double turnOf(Vector3 from, Vector3 subject) =>
    (math.atan2(from.x - subject.x, -(from.z - subject.z)) * 180 / math.pi) %
    360;

/// A light from far away: the sun, the moon, a fill, a back light.
class FarLight {
  const FarLight({
    this.name = 'sun',
    required this.turn,
    required this.height,
    this.colour = 0xFFFFFFFF,
    this.intensity = 1,
    this.anim,
  });
  final String name;
  final double turn, height;
  final int colour;
  final double intensity;

  /// Its change over time (lightning, a furnace's glow).
  final LightAnim? anim;

  Map<String, Object?> toJson() => {
    'name': name,
    'turn': _r(turn),
    'height': _r(height),
    'colour': hex(colour),
    'intensity': _r(intensity),
    // (The way its light travels, for a game that wants the vector.)
    'direction': () {
      final d = fromDirection(turn, height);
      return [_r(-d.x), _r(-d.y), _r(-d.z)];
    }(),
    if (anim != null) 'anim': anim!.toJson(),
  };

  static FarLight fromJson(Map j) => FarLight(
    name: j['name'] as String? ?? 'sun',
    turn: _n(j['turn'], 0),
    height: _n(j['height'], 45),
    colour: colourFromHex(j['colour']) ?? 0xFFFFFFFF,
    intensity: _n(j['intensity'], 1),
    anim: LightAnim.fromJson(j['anim']),
  );
}

/// A look's sky: its colour overhead ([top]) fading to [horizon], and
/// maybe a [glow] (its alpha how strong) at [glowTurn] round the horizon.
class LookSky {
  const LookSky({
    required this.top,
    required this.horizon,
    this.glow,
    this.glowTurn = 0,
    this.glowHeight = 8,
    this.fadeHeight = 18,
  });
  final int top, horizon;
  final int? glow;
  final double glowTurn, glowHeight, fadeHeight;

  Map<String, Object?> toJson() => {
    'top': hex(top),
    'horizon': hex(horizon),
    if (glow != null) ...{
      'glow': hex8(glow!),
      'glowTurn': _r(glowTurn),
      'glowHeight': _r(glowHeight),
    },
    'fadeHeight': _r(fadeHeight),
  };

  static LookSky? fromJson(Object? j) {
    if (j is! Map) return null;
    return LookSky(
      top: colourFromHex(j['top']) ?? 0xFF000000,
      horizon: colourFromHex(j['horizon']) ?? 0xFF000000,
      glow: colourFromHex(j['glow']),
      glowTurn: _n(j['glowTurn'], 0),
      glowHeight: _n(j['glowHeight'], 8),
      fadeHeight: _n(j['fadeHeight'], 18),
    );
  }
}

/// A look's fog: its colour, and where it starts and hides everything
/// (metres; null: the place keeps its own distances, only the colour
/// changes).
class LookFog {
  const LookFog(this.colour, {this.near, this.far});
  final int colour;
  final double? near, far;

  Map<String, Object?> toJson() => {
    'colour': hex(colour),
    if (near != null) 'near': _r(near!),
    if (far != null) 'far': _r(far!),
  };

  static LookFog? fromJson(Object? j) {
    if (j is! Map) return null;
    return LookFog(
      colourFromHex(j['colour']) ?? 0xFF000000,
      near: (j['near'] as num?)?.toDouble(),
      far: (j['far'] as num?)?.toDouble(),
    );
  }
}

/// A coloured rim along edges (engine3d's RimLight). With a [turn] and
/// [height] only the edges facing that light take it.
class LookRim {
  const LookRim(
    this.colour, {
    this.intensity = 0.5,
    this.power = 2.5,
    this.turn,
    this.height = 20,
  });
  final int colour;
  final double intensity, power;
  final double? turn;
  final double height;

  Map<String, Object?> toJson() => {
    'colour': hex(colour),
    'intensity': _r(intensity),
    'power': _r(power),
    if (turn != null) ...{'turn': _r(turn!), 'height': _r(height)},
  };

  static LookRim? fromJson(Object? j) {
    if (j is! Map) return null;
    return LookRim(
      colourFromHex(j['colour']) ?? 0xFFFFFFFF,
      intensity: _n(j['intensity'], 0.5),
      power: _n(j['power'], 2.5),
      turn: (j['turn'] as num?)?.toDouble(),
      height: _n(j['height'], 20),
    );
  }
}

/// A light with a place: a point light, or a spotlight ([spot]) with a
/// cone ([inner] to [outer] degrees from its middle) aimed at [aim].
///
/// In a look, [at], [aim] and [range] are in subject sizes from the
/// subject's middle (x: to its left as it faces +z... the place's +x; y:
/// up; z: toward the front), turned with the camera when the look is set
/// out round it. In a fixture ([LightFixture]) they are metres from the
/// fixture's own spot.
class LightSpec {
  const LightSpec({
    required this.name,
    required this.at,
    this.colour = 0xFFFFE0B0,
    this.intensity = 1,
    this.range = 4,
    this.spot = false,
    this.aim = (0, 0, 0),
    this.inner = 18,
    this.outer = 28,
    this.anim,
    this.spin = 0,
  });
  final String name;
  final (double, double, double) at, aim;
  final int colour;
  final double intensity, range;
  final bool spot;
  final double inner, outer;
  final LightAnim? anim;

  /// Turns a second its beam sweeps round, about the upright through its
  /// place (a beacon, a searchlight; 0: still).
  final double spin;

  Map<String, Object?> toJson() => {
    'name': name,
    'type': spot ? 'spot' : 'point',
    'at': [_r(at.$1), _r(at.$2), _r(at.$3)],
    'colour': hex(colour),
    'intensity': _r(intensity),
    'range': _r(range),
    if (spot) ...{
      'aim': [_r(aim.$1), _r(aim.$2), _r(aim.$3)],
      'inner': _r(inner),
      'outer': _r(outer),
    },
    if (spin != 0) 'spin': _r(spin),
    if (anim != null) 'anim': anim!.toJson(),
  };

  static LightSpec fromJson(Map j) {
    (double, double, double) v(Object? l) => l is List && l.length == 3
        ? (_n(l[0], 0), _n(l[1], 0), _n(l[2], 0))
        : (0, 0, 0);
    return LightSpec(
      name: j['name'] as String? ?? '',
      at: v(j['at']),
      colour: colourFromHex(j['colour']) ?? 0xFFFFFFFF,
      intensity: _n(j['intensity'], 1),
      range: _n(j['range'], 4),
      spot: j['type'] == 'spot',
      aim: v(j['aim']),
      inner: _n(j['inner'], 18),
      outer: _n(j['outer'], 28),
      anim: LightAnim.fromJson(j['anim']),
      spin: _n(j['spin'], 0),
    );
  }
}

/// The soft shadow things stand in under a look (shadow.dart): how dark
/// ([strength], 0: none), how spread ([soft], 0: a firm blot, 1: wide
/// and faint-edged) and how far it slides away from the main light
/// ([stretch], 0: straight under the thing, 1: as far as the light's
/// slant throws it).
class LookShadow {
  const LookShadow({this.strength = 0.5, this.soft = 0.5, this.stretch = 0.3});
  static const none = LookShadow(strength: 0, soft: 1, stretch: 0);
  final double strength, soft, stretch;

  Map<String, Object?> toJson() => {
    'strength': _r(strength),
    'soft': _r(soft),
    'stretch': _r(stretch),
  };

  static LookShadow fromJson(Object? j) => j is Map
      ? LookShadow(
          strength: _n(j['strength'], 0.5),
          soft: _n(j['soft'], 0.5),
          stretch: _n(j['stretch'], 0.3),
        )
      : const LookShadow();
}

/// What is done to the finished picture (grade.dart): a flashback's
/// faded sepia, a little more punch at noon. [saturation] (1: as it is,
/// 0: grey), [contrast] and [brightness] (1: as they are), a [tint]
/// multiplied in [tintAmount] of the way, and a [vignette] (how dark
/// the corners go, 0: none).
class LookGrade {
  const LookGrade({
    this.saturation = 1,
    this.contrast = 1,
    this.brightness = 1,
    this.tint = 0xFFFFFFFF,
    this.tintAmount = 0,
    this.vignette = 0,
  });
  final double saturation, contrast, brightness, tintAmount, vignette;
  final int tint;

  Map<String, Object?> toJson() => {
    'saturation': _r(saturation),
    'contrast': _r(contrast),
    'brightness': _r(brightness),
    'tint': hex(tint),
    'tintAmount': _r(tintAmount),
    'vignette': _r(vignette),
  };

  static LookGrade? fromJson(Object? j) {
    if (j is! Map) return null;
    return LookGrade(
      saturation: _n(j['saturation'], 1),
      contrast: _n(j['contrast'], 1),
      brightness: _n(j['brightness'], 1),
      tint: colourFromHex(j['tint']) ?? 0xFFFFFFFF,
      tintAmount: _n(j['tintAmount'], 0),
      vignette: _n(j['vignette'], 0),
    );
  }
}

/// How a look's directions and lights are set out.
enum LookFrame {
  /// In the place: the sun stays where it is as the camera moves (the
  /// looks of a time, a weather, a mood).
  world,

  /// Round the camera: 180 is where the camera stands, so a key light
  /// stays to its side wherever it looks from (shot set-ups).
  camera,
}

/// One lighting look. See the library's notes for directions and sizes.
class LightingLook {
  const LightingLook({
    required this.id,
    required this.label,
    required this.about,
    this.group = 'look',
    this.frame = LookFrame.world,
    this.sky,
    this.fog,
    required this.ambient,
    required this.sun,
    this.more = const [],
    this.rim,
    this.lights = const [],
    this.shadow = const LookShadow(),
    this.grade,
    this.time = 'day',
    this.lampsOn = false,
    this.lampAnim,
    this.wet = false,
    this.weather,
  });

  /// Its name in files, and for people.
  final String id, label;

  /// What it is for, in a line.
  final String about;

  /// 'look' (a time, a weather, a mood) or 'shot' (a set-up for a
  /// picture or a cut scene, set out round the camera).
  final String group;
  final LookFrame frame;

  /// Its sky and fog (null: the scene keeps its own; a shot set-up lights
  /// a thing wherever it stands).
  final LookSky? sky;
  final LookFog? fog;

  /// The light with no direction.
  final int ambient;

  /// The main light from far away (the sun, the moon, a key light).
  final FarLight sun;

  /// Other lights from far away (fill, back, a floor's glow, lightning;
  /// engine3d draws four).
  final List<FarLight> more;
  final LookRim? rim;

  /// Its own lights round the subject.
  final List<LightSpec> lights;
  final LookShadow shadow;
  final LookGrade? grade;

  /// For a place that comes in times of day (an outdoor area's dawn,
  /// day, dusk and night files): the one this look sits on.
  final String time;

  /// Whether the place's own lights (lamps, lit signs, windows) are on
  /// under it, and how they change if they do (torches flicker).
  final bool lampsOn;
  final LightAnim? lampAnim;

  /// Whether the ground is wet under it (an area's wet roads and
  /// puddles), and the weather it goes with ('rain', 'snow', 'fog',
  /// 'mist', 'bubbles', 'dust': the game brings the effect).
  final bool wet;
  final String? weather;

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'about': about,
    'group': group,
    'frame': frame.name,
    if (sky != null) 'sky': sky!.toJson(),
    if (fog != null) 'fog': fog!.toJson(),
    'ambient': hex(ambient),
    'sun': sun.toJson(),
    'more': [for (final l in more) l.toJson()],
    if (rim != null) 'rim': rim!.toJson(),
    'lights': [for (final l in lights) l.toJson()],
    'shadow': shadow.toJson(),
    if (grade != null) 'grade': grade!.toJson(),
    'time': time,
    'lampsOn': lampsOn,
    if (lampAnim != null) 'lampAnim': lampAnim!.toJson(),
    'wet': wet,
    if (weather != null) 'weather': weather,
  };

  static LightingLook fromJson(Map j) => LightingLook(
    id: j['id'] as String? ?? '',
    label: j['label'] as String? ?? '',
    about: j['about'] as String? ?? '',
    group: j['group'] as String? ?? 'look',
    frame: j['frame'] == 'camera' ? LookFrame.camera : LookFrame.world,
    sky: LookSky.fromJson(j['sky']),
    fog: LookFog.fromJson(j['fog']),
    ambient: colourFromHex(j['ambient']) ?? 0xFF505868,
    sun: j['sun'] is Map
        ? FarLight.fromJson(j['sun'] as Map)
        : const FarLight(turn: 149, height: 60),
    more: [
      for (final l in (j['more'] as List?) ?? const [])
        if (l is Map) FarLight.fromJson(l),
    ],
    rim: LookRim.fromJson(j['rim']),
    lights: [
      for (final l in (j['lights'] as List?) ?? const [])
        if (l is Map) LightSpec.fromJson(l),
    ],
    shadow: LookShadow.fromJson(j['shadow']),
    grade: LookGrade.fromJson(j['grade']),
    time: j['time'] as String? ?? 'day',
    lampsOn: j['lampsOn'] == true,
    lampAnim: LightAnim.fromJson(j['lampAnim']),
    wet: j['wet'] == true,
    weather: j['weather'] as String?,
  );

  /// [a] to [b], [t] of the way: what a game shows while it changes from
  /// one look to another. Colours, strengths, directions and distances
  /// blend; far lights and the looks' own lights are matched by name
  /// (one without a partner fades in or out); what cannot blend (the
  /// time's file, the weather) changes half way.
  static LightingLook lerp(LightingLook a, LightingLook b, double t) {
    if (t <= 0) return a;
    if (t >= 1) return b;
    double n(double x, double y) => x + (y - x) * t;
    double turn(double x, double y) {
      final d = ((y - x + 540) % 360) - 180;
      return (x + d * t) % 360;
    }

    final half = t < 0.5 ? a : b;
    FarLight far(FarLight? x, FarLight? y) {
      final p = x ?? y!, q = y ?? x!;
      return FarLight(
        name: p.name,
        turn: turn(p.turn, q.turn),
        height: n(p.height, q.height),
        colour: mixColour(p.colour, q.colour, t),
        intensity: n(x?.intensity ?? 0, y?.intensity ?? 0),
        anim: (t < 0.5 ? x : y)?.anim ?? p.anim,
      );
    }

    LightSpec spec(LightSpec? x, LightSpec? y) {
      final p = x ?? y!, q = y ?? x!, h = t < 0.5 ? p : q;
      (double, double, double) v(
        (double, double, double) u,
        (double, double, double) w,
      ) => (n(u.$1, w.$1), n(u.$2, w.$2), n(u.$3, w.$3));
      return LightSpec(
        name: p.name,
        at: v(p.at, q.at),
        aim: v(p.aim, q.aim),
        colour: mixColour(p.colour, q.colour, t),
        intensity: n(x?.intensity ?? 0, y?.intensity ?? 0),
        range: n(p.range, q.range),
        spot: h.spot,
        inner: n(p.inner, q.inner),
        outer: n(p.outer, q.outer),
        anim: h.anim,
        spin: h.spin,
      );
    }

    List<T> match<T>(
      List<T> xs,
      List<T> ys,
      String Function(T) name,
      T Function(T?, T?) mix,
    ) => [
      for (final x in xs)
        mix(x, ys.where((y) => name(y) == name(x)).firstOrNull),
      for (final y in ys)
        if (!xs.any((x) => name(x) == name(y))) mix(null, y),
    ];

    LookSky? sky() {
      final x = a.sky, y = b.sky;
      if (x == null || y == null) return half.sky;
      final gx = x.glow ?? (y.glow ?? 0) & 0x00FFFFFF;
      final gy = y.glow ?? (x.glow ?? 0) & 0x00FFFFFF;
      return LookSky(
        top: mixColour(x.top, y.top, t),
        horizon: mixColour(x.horizon, y.horizon, t),
        glow: x.glow == null && y.glow == null ? null : mixColour(gx, gy, t),
        glowTurn: x.glow == null
            ? y.glowTurn
            : y.glow == null
            ? x.glowTurn
            : turn(x.glowTurn, y.glowTurn),
        glowHeight: n(x.glowHeight, y.glowHeight),
        fadeHeight: n(x.fadeHeight, y.fadeHeight),
      );
    }

    LookFog? fog() {
      final x = a.fog, y = b.fog;
      if (x == null || y == null) return half.fog;
      double? d(double? u, double? w) =>
          u == null || w == null ? (t < 0.5 ? u : w) : n(u, w);
      return LookFog(
        mixColour(x.colour, y.colour, t),
        near: d(x.near, y.near),
        far: d(x.far, y.far),
      );
    }

    LookRim? rim() {
      final x = a.rim, y = b.rim;
      if (x == null && y == null) return null;
      final p = x ?? y!, q = y ?? x!;
      return LookRim(
        mixColour(p.colour, q.colour, t),
        intensity: n(x?.intensity ?? 0, y?.intensity ?? 0),
        power: n(p.power, q.power),
        turn: p.turn == null || q.turn == null
            ? (t < 0.5 ? x : y)?.turn
            : turn(p.turn!, q.turn!),
        height: n(p.height, q.height),
      );
    }

    LookGrade? grade() {
      const plain = LookGrade();
      if (a.grade == null && b.grade == null) return null;
      final x = a.grade ?? plain, y = b.grade ?? plain;
      return LookGrade(
        saturation: n(x.saturation, y.saturation),
        contrast: n(x.contrast, y.contrast),
        brightness: n(x.brightness, y.brightness),
        tint: mixColour(x.tint, y.tint, t),
        tintAmount: n(x.tintAmount, y.tintAmount),
        vignette: n(x.vignette, y.vignette),
      );
    }

    return LightingLook(
      id: half.id,
      label: half.label,
      about: half.about,
      group: half.group,
      frame: half.frame,
      sky: sky(),
      fog: fog(),
      ambient: mixColour(a.ambient, b.ambient, t),
      sun: far(a.sun, b.sun),
      more: match(a.more, b.more, (l) => l.name, far),
      rim: rim(),
      lights: match(a.lights, b.lights, (l) => l.name, spec),
      shadow: LookShadow(
        strength: n(a.shadow.strength, b.shadow.strength),
        soft: n(a.shadow.soft, b.shadow.soft),
        stretch: n(a.shadow.stretch, b.shadow.stretch),
      ),
      grade: grade(),
      time: half.time,
      lampsOn: half.lampsOn,
      lampAnim: half.lampAnim,
      wet: half.wet,
      weather: half.weather,
    );
  }
}

/// A light fitting a game puts anywhere: a camp fire, a television, a
/// police car's bar, a club's spots. Its lights' places, aims and reach
/// are metres from its own spot, facing +z.
class LightFixture {
  const LightFixture({
    required this.id,
    required this.label,
    required this.about,
    required this.lights,
  });
  final String id, label, about;
  final List<LightSpec> lights;

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'about': about,
    'lights': [for (final l in lights) l.toJson()],
  };

  static LightFixture fromJson(Map j) => LightFixture(
    id: j['id'] as String? ?? '',
    label: j['label'] as String? ?? '',
    about: j['about'] as String? ?? '',
    lights: [
      for (final l in (j['lights'] as List?) ?? const [])
        if (l is Map) LightSpec.fromJson(l),
    ],
  );
}
