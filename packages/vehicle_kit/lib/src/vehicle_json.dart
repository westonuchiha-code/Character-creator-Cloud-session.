/// The game data of a vehicle as JSON: in its .glb's extras and in the
/// sidecar `<name>.vehicle.json` (apps/character_creator/EXPORTS.md,
/// "Vehicles").
library;

import 'dart:convert';

import 'package:character_kit/facet.dart' show ExportBox;
import 'package:engine3d/engine3d.dart' show Vector3;

import 'model.dart';

double _r(double v) => (v * 10000).round() / 10000;
List<double> _v(Vector3 v) => [_r(v.x), _r(v.y), _r(v.z)];
Map<String, Object?> _box(Box3 b) => {'min': _v(b.min), 'max': _v(b.max)};

/// The box [m]'s pieces really fill, as the .glb places them.
ExportBox meshBox(VehicleModel m) {
  final box = ExportBox();
  for (final p in m.pieces) {
    if (p.mesh.vertexCount == 0 || p.mesh.indices.isEmpty) continue;
    box.addPositions(p.mesh.positions, p.position);
  }
  return box;
}

/// What a game needs to drive [m] (no design).
Map<String, Object?> vehicleGameJson(VehicleModel m) {
  final i = m.info;
  return {
    'units': 'metres',
    'up': '+Y',
    'forward': '+X',
    'chassis': i.chassis,
    'body': i.body,
    'seats': [
      for (final s in i.seats)
        {'hip': _v(s.hip), 'cushionY': _r(s.cushionY), 'driver': s.driver},
    ],
    'pedals': _box(i.pedals),
    'steeringWheel': _v(i.steeringWheel),
    'steerAxis': i.wheels.isEmpty ? 'rudder (prop)' : 'Y through each front hub',
    'wheels': [
      for (final w in i.wheels)
        {
          'node': w.name,
          'hub': _v(w.hub),
          'radius': _r(w.radius),
          'width': _r(w.width),
          'steer': w.steer,
          'drive': w.drive,
        },
    ],
    'suspensionTravel': _r(i.travel),
    'massKg': _r(i.mass),
    // What the model really reaches (EXPORTS.md, Size).
    ...meshBox(m).toJson(),
    'collision': {
      'boxes': [for (final b in i.collision) _box(b)],
      'wheelCylinders': 'each wheel: radius and width round its hub, axis Z',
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
  };
}

/// The sidecar file's text: the game data and the design.
String vehicleSidecar(VehicleModel m) =>
    const JsonEncoder.withIndent('  ').convert({
      'kind': 'vehicle.game',
      'version': 1,
      'name': m.design.name,
      ...vehicleGameJson(m),
      'design': m.design.toJson(),
    });
