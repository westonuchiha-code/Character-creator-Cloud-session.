/// The wheel layout: four wheels, or three (one front wheel on the
/// centre line under the nose, the body's own front arches closed with
/// blanking panels; the owner's Japan photos, a three-wheeled micro
/// truck). A layout is not a body: it goes under every body, read from
/// the body's mounts alone (its front arches, its front bumper's
/// section).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Vector3;

import '../design.dart';
import '../mounts.dart';

/// The nose: the body's own, or a three-wheeler's (the owner's photos
/// of three-wheeled kei trucks): everything ahead of the cabin is one
/// narrow, rounded cowl that tapers to a single front wheel, as big as
/// the rear ones, under its tip; a mudguard and a fork that steer with
/// the wheel; round lamps on the cowl; a bright strip along its foot;
/// the front arches gone (smooth flanks). The cowl holds the fork and
/// the lamps, not an engine: nothing opens on it. A front, not a body:
/// it is built on every body from the body's own panels and mounts.
enum Nose {
  stock('Stock', 'The body\'s own nose'),
  cowlTwin(
    'Three-wheeler nose',
    'A rounded cowl tapering to one front wheel, a round lamp on each '
        'cheek; the lamps, grille, front bumper and bonnet give way to it',
  ),
  cowlSingle(
    'Three-wheeler nose, one lamp',
    'The cowl with a single round lamp in the middle',
  );

  const Nose(this.label, this.note);
  final String label, note;
  static const slot = 'nose';
  static Nose of(CarDesign d) =>
      values.firstWhere((v) => v.name == d.parts[slot], orElse: () => stock);
  bool get isCowl => this != stock;
}

/// How many wheels a car stands on, and where: tied to its nose.
enum WheelLayout {
  four,
  three;

  static WheelLayout of(CarDesign d) => Nose.of(d).isCowl ? three : four;

  /// The wheels' ids on this layout, front first.
  List<String> get wheels => switch (this) {
    four => const ['front.right', 'front.left', 'rear.right', 'rear.left'],
    three => const [threeWheelFront, 'rear.right', 'rear.left'],
  };
}

/// The single front wheel's id.
const threeWheelFront = 'front.centre';

/// How far before the cut the single front wheel's tyre begins (metres:
/// the bulkhead, the room to steer).
const threeWheelGap = 0.07;

/// How far the single front wheel may rise under the cowl (metres): the
/// room it is built with over the mudguard.
const threeWheelRoom = 0.045;

/// How far forward [m]'s nose comes (its front bumper's face; the
/// furthest point of anything it publishes without one).
double noseX(CarMounts m) {
  final b = m.find(MountKind.bumperF);
  if (b is BumperMount) {
    return b.sections.fold(-double.infinity, (a, s) => math.max(a, s.out));
  }
  var x = -double.infinity;
  for (final mount in m.all) {
    for (final p in mount.points) {
      x = math.max(x, p.x);
    }
  }
  return x;
}

/// Where a three-wheeler's nose begins on a body with [m] (x): what is
/// ahead of it gives way to the cowl. At the bonnet's hinge line on a
/// body with a bonnet, just behind the face of one without; never back
/// into the cabin (its dash and pedals).
double noseCut(CarMounts m) {
  final c = m.cabin;
  final cabin = math.max(c.dashX, c.pedalMax.x) + 0.05;
  final bonnet = m.find(MountKind.bonnet);
  final nose = noseX(m) - 0.06;
  var cut = nose;
  if (bonnet is PanelMount) {
    cut =
        bonnet.outline.fold(double.infinity, (a, p) => math.min(a, p.x)) -
        0.004;
  }
  return math.min(nose, math.max(cut, cabin));
}

/// The single front wheel's place on a body with [m], for tyres of
/// [radius] (the same as the rear ones): an arch of its own on the
/// centre line, the whole wheel ahead of the cabin, under the cowl.
ArchMount? centreArch(CarMounts m, double radius) {
  ArchMount? front;
  for (final a in m.arches) {
    if (a.axle == Axle.front && a.side == CarSide.right) front = a;
  }
  if (front == null) return null;
  return ArchMount(
    CarSide.centre,
    axle: Axle.front,
    hub: Vector3(noseCut(m) + threeWheelGap + radius, front.hub.y, 0),
    archRadius: front.archRadius,
    archWidth: front.archWidth,
    maxWheelRadius: front.maxWheelRadius,
    maxWheelWidth: front.maxWheelWidth,
    wheelRadius: front.wheelRadius,
    wheelWidth: front.wheelWidth,
    steers: true,
  );
}

/// Where the wheels of [layout] stand on a body with [m]: its arches, or
/// the rear ones and the centre one ([radius]: the tyres').
List<ArchMount> wheelArches(CarMounts m, WheelLayout layout, double radius) {
  if (layout == WheelLayout.four) return m.arches;
  final centre = centreArch(m, radius);
  if (centre == null) return m.arches;
  return [
    centre,
    for (final a in m.arches)
      if (a.axle != Axle.front) a,
  ];
}

/// What a three-wheeler's nose changes or does not go with on [d]
/// (each a code, how much it matters and what it is in words; empty:
/// a stock nose). Nothing is refused: a game (or the AI writing it)
/// reads these from the export and decides.
List<Map<String, String>> threeWheelMarkers(CarDesign d, CarMounts m) {
  if (!Nose.of(d).isCowl) return const [];
  final out = <Map<String, String>>[];
  void add(String code, String level, String text) =>
      out.add({'code': code, 'level': level, 'text': text});
  add(
    'noBonnet',
    'green',
    'the nose is one cowl over the fork and the front wheel: no bonnet '
        'opens on it (the bonnet-open pose does nothing)',
  );
  add(
    'frontPartsGiveWay',
    'green',
    'the headlights, grille, front bumper, fog lamps, tow hook, bonnet '
        'and front plate chosen do not show, nor what hangs on the front '
        'bumper (a chin, canards, an oil cooler, a nose spare): the cowl '
        'has its own lamps '
        '(a bumper that wraps the flanks behind the nose keeps that part)',
  );
  final bay = m.find(MountKind.engineBay);
  if (bay is BoxMount && bay.place == EnginePlace.front) {
    add(
      'engineNotShown',
      'yellow',
      'this body\'s engine is in its nose: with the cowl there is no '
          'engine bay to show (a three-wheeler\'s small engine sits with '
          'the cab)',
    );
  }
  return out;
}
