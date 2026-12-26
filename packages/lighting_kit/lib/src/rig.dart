/// Puts a look (or a fixture) on an engine3d scene, keeps its changing
/// lights going, and takes it off again: what the creators' previews,
/// the review sheets and a video use; a game does the same from the
/// exported numbers.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'anim.dart';
import 'colour.dart';
import 'look.dart';
import 'pool.dart';

/// What a look's own lights stand round: the thing the shot is of. Its
/// middle, and its radius (half its biggest side).
class LightSubject {
  LightSubject(this.center, this.radius);

  /// A thing [width] by [height] by [depth] standing on the ground at
  /// [at] (its origin on the ground at its middle, as every export).
  factory LightSubject.standing(
    Vector3 at, {
    required double width,
    required double height,
    required double depth,
  }) => LightSubject(
    at + Vector3(0, height / 2, 0),
    math.max(height, math.max(width, depth)) / 2,
  );
  final Vector3 center;
  final double radius;
}

class _Live {
  _Live(this.spec, this.light, this.origin, this.scale, this.frameTurn);
  final LightSpec spec;
  final PointLight light;
  final Vector3 origin;
  final double scale, frameTurn;
}

/// [v] turned [degrees] about the upright, clockwise from above (the
/// way [FarLight.turn] counts).
Vector3 _turned((double, double, double) v, double degrees) {
  final r = degrees * math.pi / 180, c = math.cos(r), s = math.sin(r);
  return Vector3(v.$1 * c - v.$3 * s, v.$2, v.$1 * s + v.$3 * c);
}

/// A look (or fixtures) on a scene. [update] moves its changing lights
/// to a time; [remove] puts the scene back as it was.
class LightRig {
  LightRig._(this.scene);
  final Scene scene;

  /// The look on the scene (null: only fixtures).
  LightingLook? look;
  final _live = <_Live>[];
  final _far = <(FarLight, DirectionalLight)>[];
  final _lamps = <(PointLight, double, int)>[];
  FarLight? _sun;
  void Function()? _restore;

  /// The point lights and spotlights it put in the scene.
  List<PointLight> get lights => [for (final l in _live) l.light];

  /// Takes a place's own lights (a room's lamps, an area's street lamps)
  /// under the look: they change as [LightingLook.lampAnim] says, each a
  /// little out of step with the next. They stay the place's: [remove]
  /// gives them their own strength and colour back.
  void adoptLamps(Iterable<PointLight> lamps) {
    final off = look != null && !look!.lampsOn;
    for (final l in lamps) {
      _lamps.add((l, l.intensity, l.color));
      // (A look that says the lamps are off: dark under it.)
      if (off) l.intensity = 0;
    }
  }

  final _pools = <(_Live, Node, double)>[];
  Node? _poolParent;

  /// Lays the pool each of its spotlights throws on the ground at
  /// [groundY] under [parent] (pool.dart: a beam's round pool on any
  /// floor, whatever the look), kept in step by [update] and taken away
  /// by [remove].
  void addPools(Node parent, {double groundY = 0}) {
    _poolParent = parent;
    for (final l in _live) {
      final light = l.light;
      if (light is! SpotLight || _pools.any((p) => p.$1 == l)) continue;
      // (Built as the beam stands at time 0; a sweeping beam's pool is
      // turned about the light's foot.)
      final now = light.direction.clone();
      final at = _turned(l.spec.at, l.frameTurn),
          aim = _turned(l.spec.aim, l.frameTurn);
      final d = aim - at;
      if (d.length2 > 1e-12) light.direction = d.normalized();
      final node = lightPoolNode(light, groundY: groundY);
      light.direction = now;
      if (node == null) continue;
      parent.add(node);
      _pools.add((l, node, groundY));
    }
  }

  /// Sets every changing light as it is at [t] seconds.
  void update(double t) {
    for (final l in _live) {
      final s = l.spec, a = s.anim;
      l.light
        ..intensity = s.intensity * (a?.levelAt(t) ?? 1)
        ..color = a?.colourAt(t, s.colour) ?? s.colour;
      final light = l.light;
      if (light is SpotLight) {
        final at = _turned(s.at, l.frameTurn),
            aim = _turned(s.aim, l.frameTurn);
        var d = (aim - at);
        if (s.spin != 0) {
          final r = t * s.spin * 360;
          d = _turned((d.x, d.y, d.z), r);
        }
        if (d.length2 > 1e-12) light.direction = d.normalized();
      }
    }
    for (final (spec, light) in _far) {
      final a = spec.anim;
      light
        ..intensity = spec.intensity * (a?.levelAt(t) ?? 1)
        ..color = a?.colourAt(t, spec.colour) ?? spec.colour;
    }
    if (_sun case final s?) {
      final a = s.anim;
      if (a != null) {
        scene.sunColor = scaleColour(
          a.colourAt(t, s.colour),
          math.min(1, s.intensity) * a.levelAt(t),
        );
      }
    }
    for (final (l, node, groundY) in _pools) {
      final light = l.light as SpotLight;
      node.material!.color = poolColour(light, groundY: groundY);
      node.rotation = Quaternion.axisAngle(
        Vector3(0, 1, 0),
        -t * l.spec.spin * 2 * math.pi,
      );
    }
    final la = look?.lampAnim;
    if (la != null && look!.lampsOn) {
      for (final (i, (l, strength, colour)) in _lamps.indexed) {
        final a = la.shifted(i * 0.381966);
        l
          ..intensity = strength * a.levelAt(t)
          ..color = a.colourAt(t, colour);
      }
    }
  }

  /// Takes the rig off: its lights out of the scene, the scene's sky,
  /// fog and light as they were, the adopted lamps their own again.
  void remove() {
    final own = lights;
    scene.lights.removeWhere(own.contains);
    for (final (_, node, _) in _pools) {
      _poolParent?.children.remove(node);
    }
    _pools.clear();
    _live.clear();
    for (final (l, strength, colour) in _lamps) {
      l
        ..intensity = strength
        ..color = colour;
    }
    _lamps.clear();
    _restore?.call();
    _restore = null;
    _far.clear();
    _sun = null;
    look = null;
  }

  void _add(
    LightSpec s,
    Vector3 origin,
    double scale,
    double frameTurn,
    double time,
  ) {
    final at = origin + _turned(s.at, frameTurn) * scale;
    final PointLight light;
    if (s.spot) {
      var d = _turned(s.aim, frameTurn) - _turned(s.at, frameTurn);
      if (d.length2 < 1e-12) d = Vector3(0, -1, 0);
      light = SpotLight(
        position: at,
        direction: d,
        color: s.colour,
        range: s.range * scale,
        intensity: s.intensity,
        inner: s.inner,
        outer: s.outer,
      );
    } else {
      light = PointLight(
        position: at,
        color: s.colour,
        range: s.range * scale,
        intensity: s.intensity,
      );
    }
    scene.lights.add(light);
    _live.add(_Live(s, light, origin, scale, frameTurn));
  }
}

/// Lights [scene] with [look]: its sky and fog (where it has them), its
/// light from far away, its rim, and its own lights round [subject]
/// (none given: a person-sized thing at the scene's middle). For a look
/// set out round the camera ([LookFrame.camera]), [cameraTurn] is where
/// the camera stands round the subject ([turnOf]; 180: before it).
/// What the scene had (a place's own lamps among its lights) stays; the
/// returned rig's [LightRig.remove] undoes all of it. [time]: seconds,
/// for the lights that change (then [LightRig.update]).
LightRig applyLook(
  Scene scene,
  LightingLook look, {
  LightSubject? subject,
  double cameraTurn = 180,
  double time = 0,
}) {
  final rig = LightRig._(scene)..look = look;
  final s = subject ?? LightSubject(Vector3(0, 0.9, 0), 0.9);
  final frameTurn = look.frame == LookFrame.camera ? cameraTurn - 180 : 0.0;

  // What the scene had.
  final sky = scene.sky,
      skyHorizon = scene.skyHorizon,
      skyGlow = scene.skyGlow,
      skyGlowDirection = scene.skyGlowDirection,
      skyFadeAngle = scene.skyFadeAngle,
      ambient = scene.ambient,
      sunDirection = scene.sunDirection.clone(),
      sunColor = scene.sunColor,
      fogColor = scene.fogColor,
      fogNear = scene.fogNear,
      fogFar = scene.fogFar,
      rim = scene.rim;
  final moreSuns = [...scene.moreSuns];
  rig._restore = () {
    scene
      ..sky = sky
      ..skyHorizon = skyHorizon
      ..skyGlow = skyGlow
      ..skyGlowDirection = skyGlowDirection
      ..skyFadeAngle = skyFadeAngle
      ..ambient = ambient
      ..sunDirection = sunDirection
      ..sunColor = sunColor
      ..fogColor = fogColor
      ..fogNear = fogNear
      ..fogFar = fogFar
      ..rim = rim;
    scene.moreSuns
      ..clear()
      ..addAll(moreSuns);
  };

  if (look.sky case final k?) {
    scene
      ..sky = k.top
      ..skyHorizon = k.horizon
      ..skyGlow = k.glow
      ..skyGlowDirection = k.glow == null
          ? null
          : fromDirection(k.glowTurn + frameTurn, k.glowHeight)
      ..skyFadeAngle = k.fadeHeight;
  }
  if (look.fog case final f?) {
    scene
      ..fogColor = f.colour
      ..fogNear = f.near ?? scene.fogNear
      ..fogFar = f.far ?? scene.fogFar;
  }
  scene.ambient = look.ambient;

  // The main light: the scene's sun (a colour can hold no more than
  // full strength: what is over goes in a second light the same way).
  final sun = look.sun;
  final travel = -fromDirection(sun.turn + frameTurn, sun.height);
  scene
    ..sunDirection = travel
    ..sunColor = scaleColour(sun.colour, math.min(1, sun.intensity));
  rig._sun = sun;
  scene.moreSuns.clear();
  if (sun.intensity > 1) {
    final over = FarLight(
      name: '${sun.name}_over',
      turn: sun.turn,
      height: sun.height,
      colour: sun.colour,
      intensity: sun.intensity - 1,
      anim: sun.anim,
    );
    final d = DirectionalLight(
      direction: travel,
      color: sun.colour,
      intensity: sun.intensity - 1,
    );
    scene.moreSuns.add(d);
    rig._far.add((over, d));
  }
  for (final l in look.more) {
    final d = DirectionalLight(
      direction: -fromDirection(l.turn + frameTurn, l.height),
      color: l.colour,
      intensity: l.intensity,
    );
    scene.moreSuns.add(d);
    rig._far.add((l, d));
  }
  scene.rim = switch (look.rim) {
    null => null,
    final r => RimLight(
      color: r.colour,
      intensity: r.intensity,
      power: r.power,
      direction: r.turn == null
          ? null
          : -fromDirection(r.turn! + frameTurn, r.height),
    ),
  };
  for (final l in look.lights) {
    rig._add(l, s.center, s.radius, frameTurn, time);
  }
  rig.update(time);
  return rig;
}

/// Stands [fixture] in [scene] at [at], turned [turn] degrees (0: it
/// faces +z), its lights in metres. [into]: a rig to add it to (a look's,
/// or an earlier fixture's), so one [LightRig.update] keeps all going.
LightRig placeFixture(
  Scene scene,
  LightFixture fixture, {
  required Vector3 at,
  double turn = 0,
  double time = 0,
  LightRig? into,
}) {
  final rig = into ?? LightRig._(scene);
  for (final l in fixture.lights) {
    rig._add(l, at, 1, turn, time);
  }
  rig.update(time);
  return rig;
}

/// The strength and colour of a light with [anim] at [t] seconds, for a
/// light of a game's or a creator's own (a car's beacon, a room's
/// television): ([base] strength times the level, the colour).
(double, int) animated(LightAnim anim, double t, double base, int colour) =>
    (base * anim.levelAt(t), anim.colourAt(t, colour));
