/// The game data of a vehicle as JSON: in its .glb's extras and in the
/// sidecar `<name>.vehicle.json` (apps/character_creator/EXPORTS.md,
/// "Vehicles"). The vehicle is built nose +X; its files have it nose +Z
/// (its right side -X), like every export (`turnNoseXToZ`: EXPORTS.md,
/// "Forward"), so every point here is turned that way.
library;

import 'dart:convert';
import 'dart:math' as math;

import 'package:character_kit/facet.dart'
    show ExportBox, turnNoseXToZ, turnNoseXToZList;
import 'package:engine3d/engine3d.dart' show Vector3;
import 'package:skid_kit/skid_kit.dart' show treadOfVehicleTread;

import 'body.dart';
import 'design.dart';
import 'model.dart';

double _r(double v) => (v * 10000).round() / 10000;

/// The tread [d]'s tyres have (skid_kit's tread id: a game matches it to
/// the skid marks a room's grounds take).
String vehicleTread(VehicleDesign d) =>
    treadOfVehicleTread(d.part('tread', 'street')).id;

/// [v] (the model's axes, nose +X) in the files' (nose +Z).
List<double> _turned(Vector3 v) => turnNoseXToZ(v.x, v.y, v.z);
List<double> _v(Vector3 v) => [for (final c in _turned(v)) _r(c)];

/// [b] turned the same way (still an axis-aligned box).
Map<String, Object?> _box(Box3 b) {
  final lo = _turned(b.min), hi = _turned(b.max);
  return {
    'min': [for (var a = 0; a < 3; a++) _r(math.min(lo[a], hi[a]))],
    'max': [for (var a = 0; a < 3; a++) _r(math.max(lo[a], hi[a]))],
  };
}

/// The box [m]'s pieces really fill, as the .glb places them (turned).
ExportBox meshBox(VehicleModel m) {
  final box = ExportBox();
  for (final p in m.pieces) {
    if (p.mesh.vertexCount == 0 || p.mesh.indices.isEmpty) continue;
    final at = _turned(p.position);
    box.addPositions(
      turnNoseXToZList(p.mesh.positions),
      Vector3(at[0], at[1], at[2]),
    );
  }
  return box;
}

/// Whether [d]'s body has the flat roof a rack stands on.
bool takesRoofRack(VehicleDesign d) =>
    (bodySpecs[d.body] ?? bodySpecs['kart']!).cabin == Cabin.roof;

/// What is chosen on [d] that does not go with the rest of it, for a game
/// to read (as the cars' markers; nothing is refused).
List<Map<String, String>> vehicleMarkers(VehicleDesign d) => [
  if (d.part('rack') != 'none' && !takesRoofRack(d))
    {
      'code': 'rackNeedsFlatRoof',
      'level': 'yellow',
      'part': 'rack',
      'option': d.part('rack'),
      'text':
          'a roof rack needs a flat roof: this body has none, so the rack '
          'chosen is not on it',
    },
];

/// What a game needs to drive [m] (no design).
Map<String, Object?> vehicleGameJson(VehicleModel m) {
  final i = m.info;
  return {
    'units': 'metres',
    'up': '+Y',
    'forward': '+Z',
    'chassis': i.chassis,
    'body': i.body,
    'seats': [
      for (final s in i.seats)
        {'hip': _v(s.hip), 'cushionY': _r(s.cushionY), 'driver': s.driver},
    ],
    'pedals': _box(i.pedals),
    'steeringWheel': _v(i.steeringWheel),
    'steerAxis': i.wheels.isEmpty
        ? 'rudder (prop)'
        : 'Y through each front hub',
    'wheels': [
      for (final w in i.wheels)
        {
          'node': w.name,
          'hub': _v(w.hub),
          'radius': _r(w.radius),
          'width': _r(w.width),
          'steer': w.steer,
          'drive': w.drive,
          'tread': vehicleTread(m.design),
        },
    ],
    'suspensionTravel': _r(i.travel),
    'massKg': _r(i.mass),
    // What the model really reaches (EXPORTS.md, Size).
    ...meshBox(m).toJson(),
    'collision': {
      'boxes': [for (final b in i.collision) _box(b)],
      'wheelCylinders': 'each wheel: radius and width round its hub, axis X',
    },
    'lights': [
      for (final l in i.lights)
        {
          'kind': l.kind,
          'position': _v(l.position),
          'direction': _v(l.direction),
          'color': '#${(l.color & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}',
        },
    ],
    if (i.waterline != null) 'waterline': _r(i.waterline!),
    if (i.prop != null) 'prop': _v(i.prop!),
    if (i.roofUnderside != null) 'roofUnderside': _r(i.roofUnderside!),
    'markers': vehicleMarkers(m.design),
  };
}

/// The sidecar file's text: the game data and the design.
String vehicleSidecar(VehicleModel m) => const JsonEncoder.withIndent('  ')
    .convert({
      'kind': 'vehicle.game',
      'version': 1,
      'name': m.design.name,
      ...vehicleGameJson(m),
      'design': m.design.toJson(),
    });
