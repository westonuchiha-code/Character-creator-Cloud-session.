/// The light a car's lamps throw on what is round it, from its export
/// (`gameData.lights`: each lamp's `beam` and `highBeam`): spotlights that
/// go with the car. The graphics card works them out for each pixel, so
/// only a few numbers a lamp are sent a frame, never a mesh.
///
/// The world is not lit by the scene: its night is baked into its colours.
/// While the lamps are on, its near surfaces are lit ones ([takesLight]) in
/// a scene whose own light is plain white: the baked look times (white +
/// the beams).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../exports/car_export.dart';
import '../sim/vec.dart';

/// Every number of how the lamps are used. The beams themselves (reach,
/// cone, colour, strength) are the exports': true to a real lamp, which
/// stands half a metre up and so only grazes the road. By them alone the
/// road past 30 m would stay dark and what stands beside it would burn out.
class LampTuning {
  const LampTuning({
    this.reach = 2.8,
    this.power = 0.32,
    this.lift = 6.5,
    this.wide = 2.4,
    this.spill = 1,
    this.highFrom = 45,
    this.highBy = 75,
    this.rear = 0.6,
    this.darkest = 0.12,
    this.merged = false,
  });

  /// For a small graphics card: one light for both headlamps, from between
  /// them, and none for the lamps behind. Two lights a car, not five.
  const LampTuning.cheap() : this(merged: true, rear: 0);

  /// THE ONE to race by: how many times further than the export's `range`
  /// the headlamps carry (2.8: high beam 55 m becomes 154, the road by it
  /// readable to about 70 m). 1: the exports' own reach.
  final double reach;

  /// The headlamps' strength, of the export's. Less than whole, because
  /// from [lift] the light falls on the road many times more squarely; this
  /// low so that a rail or a sign close ahead keeps its colours. 0: the
  /// lamps shine and light nothing.
  final double power;

  /// Metres the headlamps' light comes from over the lamps themselves, aimed
  /// at the road as far ahead as the export's own `range`. Up: the road
  /// further off is lit as well as the road near by, and things that stand
  /// up burn out less.
  final double lift;

  /// The headlamps' cone, of the export's `cone`; the light fades evenly
  /// from its middle to there, so the pool has no edge.
  final double wide;

  /// A weak wide light just ahead of the car, of the headlamps' strength:
  /// the road at its nose, the verges and rails beside it. 0: none, and one
  /// light fewer.
  final double spill;

  /// The headlamps go from low beam to high beam between these two
  /// speeds, km/h. (Both 0: always high; very large: always low.)
  final double highFrom, highBy;

  /// The strength of the tail, brake and reverse lamps' light on the road
  /// behind, of the export's. 0: none, and two lights fewer.
  final double rear;

  /// The beams show the world as it is by day, however dark its baked
  /// colours are: by the hour's `onThings`, never less than this.
  final double darkest;

  /// One light for both headlamps.
  final bool merged;
}

/// Whether a surface of the world takes the lamps' light: all but what
/// shines or shades by itself (glows, lit windows, halos, shadows).
bool takesLight(Surface s) {
  final kind = s.name.split(':').first;
  return kind != 'glow' && kind != 'halo' && kind != 'shade';
}

/// A car's lamps as lights of a scene.
class CarLampLights {
  CarLampLights(this.lamps, {this.tuning = const LampTuning()});

  final List<CarLamp> lamps;
  LampTuning tuning;

  final _lights = <Object, SpotLight>{};

  /// The lights on after the last [shine].
  int get lit => _on.length;
  final _on = <SpotLight>[];

  /// Puts the lamps that are on into [scene], the car standing [at] and
  /// [turned], going [kmh]. [onThings]: the hour's light on things (ARGB).
  /// Nothing is lit with [on] false.
  void shine(
    Scene scene, {
    required bool on,
    required bool brake,
    required bool reverse,
    required Vec3 at,
    required Quat turned,
    required double kmh,
    required int onThings,
  }) {
    _on.forEach(scene.lights.remove);
    _on.clear();
    if (!on) return;
    final t = tuning, high = highOf(kmh);

    void light(
      Object key,
      Vec3 from,
      Vec3 way,
      int colour, {
      required double range,
      required double inner,
      required double outer,
      required double strength,
    }) {
      if (strength <= 0) return;
      final p = at + turned.rotate(from), d = turned.rotate(way);
      // Its colour over the hour's, the brightest part full.
      double part(int shift) =>
          ((colour >> shift) & 255) /
          math.max(((onThings >> shift) & 255) / 255, t.darkest);
      final r = part(16), g = part(8), b = part(0);
      final top = math.max(1e-6, math.max(r, math.max(g, b)));
      int whole(double v) => (v / top * 255).round();
      final l =
          (_lights[key] ??= SpotLight(
              position: Vector3.zero(),
              direction: Vector3(0, 0, 1),
            ))
            ..position.setValues(p.x, p.y, p.z)
            ..direction.setValues(d.x, d.y, d.z)
            ..range = range
            ..inner = inner
            ..outer = math.min(180, outer)
            ..color = 0xFF000000 | whole(r) << 16 | whole(g) << 8 | whole(b)
            ..intensity = strength * top / 255;
      _on.add(l);
      scene.lights.add(l);
    }

    // The headlamps, and what they spill just ahead.
    final heads = [
      for (final l in lamps)
        if (l.beam != null &&
            (l.kind == 'head' || (l.kind == 'high' && high > 0)))
          l,
    ];
    var middle = Vec3.zero, whole = 0.0;
    for (final l in heads) {
      final b = l.beam!, hi = l.highBeam ?? b;
      double mix(double a, double z) => a + (z - a) * high;
      final strength = mix(b.strength, hi.strength) * t.power;
      whole += strength;
      middle += l.position / heads.length.toDouble();
      if (t.merged && l != heads.last) continue;
      final from = (t.merged ? middle : l.position) + Vec3(0, t.lift, 0);
      final far = mix(b.range, hi.range);
      light(
        l,
        from,
        Vec3(b.direction.x * far, -from.y, far).normalized(),
        b.colour,
        range: far * t.reach,
        inner: 0,
        outer: mix(b.cone, hi.cone) * t.wide,
        strength: t.merged ? whole : strength,
      );
    }
    if (heads.isNotEmpty) {
      light(
        this,
        middle + const Vec3(0, 2.4, 0),
        const Vec3(0, -3, 8).normalized(),
        heads.first.beam!.colour,
        range: 30,
        inner: 0,
        outer: 75,
        strength: whole / heads.length * t.spill,
      );
    }

    // The lamps behind.
    for (final l in lamps) {
      final b = l.beam;
      if (b == null) continue;
      final shines = switch (l.kind) {
        'tail' => !brake,
        'brake' => brake,
        'reverse' => reverse,
        _ => false,
      };
      if (!shines) continue;
      light(
        l,
        l.position,
        b.direction,
        b.colour,
        range: b.range,
        inner: b.inner,
        outer: b.cone,
        strength: b.strength * t.rear,
      );
    }
  }

  /// How far the headlamps are from low beam (0) to high beam (1).
  double highOf(double kmh) {
    final span = tuning.highBy - tuning.highFrom;
    if (span <= 0) return kmh >= tuning.highFrom ? 1 : 0;
    final t = ((kmh - tuning.highFrom) / span).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }
}
