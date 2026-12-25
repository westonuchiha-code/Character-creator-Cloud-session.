/// Popped tyres: each wheel's tyre as made, flat or gone (a bare rim on
/// the road), set one by one (`CarDesign.tyres`), and what a game needs
/// to show them: how far each state lets its corner sink, how the body
/// leans on them, where a bare rim meets the road (its sparks, its
/// marks). The game decides when a tyre pops; the car carries every
/// state of every wheel (EXPORTS.md, Cars: Tyres). Pure: no Flutter.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Matrix4, Quaternion, Vector3;

import '../design.dart';
import '../mounts.dart';
import 'layout.dart';
import 'wheels.dart';

/// A four-wheeled car's wheels' ids, front right first ([wheelIdOf]).
const tyreWheels = ['front.right', 'front.left', 'rear.right', 'rear.left'];

/// [d]'s wheels' ids, front first: four, or a three-wheeler's
/// ([WheelLayout.wheels]).
List<String> tyreWheelsOf(CarDesign d) => WheelLayout.of(d).wheels;

/// A wheel's name in words ('Front right').
String tyreWheelLabel(String wheel) {
  final p = wheel.split('.');
  return '${p[0][0].toUpperCase()}${p[0].substring(1)} ${p[1]}';
}

/// The tyre state [d] gives [wheel].
TyreState tyreOf(CarDesign d, String wheel) => TyreState.of(d.tyres[wheel]);

/// Every wheel's tyre state in [d] that is not good, by wheel id.
Map<String, TyreState> tyreStatesOf(CarDesign d) => {
  for (final w in tyreWheelsOf(d))
    if (tyreOf(d, w) != TyreState.good) w: tyreOf(d, w),
};

/// [d] with [wheel]'s tyre at [state].
CarDesign withTyre(CarDesign d, String wheel, TyreState state) => d.copyWith(
  tyres: {
    for (final e in d.tyres.entries)
      if (e.key != wheel) e.key: e.value,
    if (state != TyreState.good) wheel: state.name,
  },
);

/// [d] with every tyre at [state].
CarDesign withAllTyres(CarDesign d, TyreState state) => d.copyWith(
  tyres: state == TyreState.good
      ? const {}
      : {for (final w in tyreWheelsOf(d)) w: state.name},
);

/// [d]'s tyres made right: wheels it has, states that exist, a good tyre
/// left out.
Map<String, String> repairTyres(CarDesign d) => {
  for (final e in d.tyres.entries)
    if (tyreWheelsOf(d).contains(e.key) &&
        TyreState.of(e.value).name == e.value &&
        e.value != TyreState.good.name)
      e.key: e.value,
};

/// What is wrong with [d]'s tyres in words (empty: nothing).
List<String> tyreProblems(CarDesign d) => [
  for (final e in d.tyres.entries)
    if (!tyreWheelsOf(d).contains(e.key))
      'A car has no wheel "${e.key}"'
    else if (TyreState.values.every((s) => s.name != e.value))
      'No tyre state "${e.value}"',
];

/// How a car leans on its tyres' drops: the body lowered by [down] at
/// the car's middle and turned by [turn] (car space, about the origin on
/// the ground), each wheel let down [wheel] more than the body's lean
/// takes it there (its suspension: + down, - up), by wheel id. The best
/// fit of a plane through the four corners' drops; all good: nothing.
class TyreLean {
  const TyreLean(this.down, this.turn, this.wheel);
  final double down;
  final Quaternion turn;
  final Map<String, double> wheel;

  static final none = TyreLean(0, Quaternion.identity(), const {});

  bool get isNone => down == 0 && wheel.isEmpty;

  /// Its transform, as a node's (a game's node takes [turn] and
  /// `(0, -down, 0)`).
  Matrix4 get matrix =>
      Matrix4.compose(Vector3(0, -down, 0), turn, Vector3.all(1));

  /// Where the point [p] (car space) goes when the body leans.
  Vector3 move(Vector3 p) => matrix.transformed3(p.clone());
}

/// How the car leans on [drops] (each wheel's drop, by id) at [hubs]
/// (each wheel's hub, car space, by id).
TyreLean tyreLeanOf(Map<String, double> drops, Map<String, Vector3> hubs) {
  if (drops.values.every((d) => d == 0)) return TyreLean.none;
  // Least squares: drop = a + b x + c z over the four corners.
  final m = List.generate(3, (_) => List.filled(4, 0.0));
  for (final e in hubs.entries) {
    final d = drops[e.key] ?? 0;
    final row = [1.0, e.value.x, e.value.z];
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < 3; j++) {
        m[i][j] += row[i] * row[j];
      }
      m[i][3] += row[i] * d;
    }
  }
  for (var c = 0; c < 3; c++) {
    var piv = c;
    for (var r = c + 1; r < 3; r++) {
      if (m[r][c].abs() > m[piv][c].abs()) piv = r;
    }
    final t = m[c];
    m[c] = m[piv];
    m[piv] = t;
    for (var r = 0; r < 3; r++) {
      if (r == c || m[c][c].abs() < 1e-12) continue;
      final k = m[r][c] / m[c][c];
      for (var j = c; j < 4; j++) {
        m[r][j] -= k * m[c][j];
      }
    }
  }
  final a = m[0][3] / m[0][0], b = m[1][3] / m[1][1], c = m[2][3] / m[2][2];
  // A point at x goes down b x (turned about +Z), at z down c z (about
  // +X).
  final turn =
      Quaternion.axisAngle(Vector3(0, 0, 1), -math.asin(b.clamp(-1.0, 1.0))) *
      Quaternion.axisAngle(Vector3(1, 0, 0), math.asin(c.clamp(-1.0, 1.0)));
  final lean = TyreLean(a, turn, const {});
  return TyreLean(a, turn, {
    for (final e in hubs.entries)
      e.key: (drops[e.key] ?? 0) - (e.value.y - lean.move(e.value).y),
  });
}

/// How [w]'s car on [arches] leans with [d]'s tyres.
TyreLean tyreLean(CarDesign d, WheelSpec w, List<ArchMount> arches) {
  final states = tyreStatesOf(d);
  if (states.isEmpty) return TyreLean.none;
  return tyreLeanOf(
    {
      for (final a in arches)
        wheelIdOf(a): tyreDrops(
          wheelOn(w, a),
        )[states[wheelIdOf(a)] ?? TyreState.good]!,
    },
    {for (final a in arches) wheelIdOf(a): _hub(wheelOn(w, a), a)},
  );
}

Vector3 _hub(WheelSpec w, ArchMount a) =>
    Vector3(a.hub.x, w.reach, a.hub.z + a.side.sign * w.offset);

/// The rim-scrape sparks' effects (vfx_kit's, by intensity): a few
/// spits, a steady stream, a shower.
const rimSparkEffects = {
  'light': 'rim_sparks_light',
  'steady': 'rim_sparks',
  'shower': 'rim_sparks_shower',
};

/// The skid marks a wheel's states leave (skid_kit's mark types).
const tyreMarks = {'flat': 'flat', 'rim': 'rimScrape'};

/// Where [w]'s bare rim on [a] meets the road with its corner sunk
/// (car space): the bottom of each flange, outer then inner (the sparks
/// fly from there, the gouges are cut there).
List<Vector3> rimContacts(WheelSpec w, ArchMount a) {
  w = wheelOn(w, a);
  final s = wheelFace(a);
  final hz = a.hub.z + a.side.sign * w.offset;
  return [
    for (final k in [1.0, -1.0])
      Vector3(a.hub.x, 0, hz + s * k * (w.zLip - WheelSpec.flangeT / 2)),
  ];
}
