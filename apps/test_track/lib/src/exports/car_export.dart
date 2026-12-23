/// A car's driving numbers read from its exported .glb (EXPORTS.md,
/// Cars): the file's `gameData` and its wheel nodes. Nothing is made
/// up: a file without what the driving needs is refused with a message
/// naming the missing key, so a gap in an export is found and fixed in
/// the creator.
library;

import 'dart:typed_data';

import '../sim/car_spec.dart';
import '../sim/vec.dart';
import 'glb.dart';

/// The [CarSpec] of a car's .glb ([bytes]); [id] is the asset's id.
CarSpec readCarSpec(String id, Uint8List bytes) =>
    carSpecOf(id, GlbFile.parse(bytes));

/// Each wheel's tyre seat (EXPORTS.md, Cars: Racing seats), in the
/// wheels' order: its patch on the road, the way out of the car and back
/// along the road. A file from before the seats: under each hub.
List<({Vec3 origin, Vec3 out, Vec3 back})> tyreSeatsOf(
  GlbFile glb,
  CarSpec spec,
) {
  final racing = glb.extras['racing'];
  final seats = racing is Json ? racing['seats'] : null;
  final tyres = seats is Json ? seats['tyre'] : null;
  Vec3 vec(Object? v, String what) {
    final (x, y, z) = jsonXyz(v, '${spec.id}: tyre seat $what');
    return Vec3(x, y, z);
  }

  return [
    for (final w in spec.wheels)
      if (tyres is Json && tyres[w.node.replaceFirst('wheel.', '')] is Json)
        () {
          final s = tyres[w.node.replaceFirst('wheel.', '')]! as Json;
          return (
            origin: vec(s['origin'], 'origin'),
            out: vec(s['x'], 'x'),
            back: vec(s['z'], 'z'),
          );
        }()
      else
        (
          origin: Vec3(w.hub.x, 0, w.hub.z),
          out: Vec3(w.left ? 1 : -1, 0, 0),
          back: const Vec3(0, 0, -1),
        ),
  ];
}

CarSpec carSpecOf(String id, GlbFile glb) {
  final x = glb.extras;
  if (x['kind'] != 'car') {
    throw FormatException('$id: not a car export (kind ${x['kind']})');
  }
  if (x['forward'] != '+Z' || x['up'] != '+Y') {
    throw FormatException(
      '$id: expected a car facing +Z, +Y up; '
      'found forward ${x['forward']}, up ${x['up']}',
    );
  }
  Json map(Json from, String key) {
    final v = from[key];
    if (v is Json) return v;
    throw FormatException('$id: extras.$key is missing');
  }

  final game = map(x, 'gameData');
  final mass = map(game, 'mass');
  final engine = map(game, 'engine');
  final drivetrain = map(game, 'drivetrain');
  final bounds = map(x, 'bounds');
  final (minX, minY, minZ) = jsonXyz(bounds['min'], '$id: bounds.min');
  final (maxX, maxY, maxZ) = jsonXyz(bounds['max'], '$id: bounds.max');
  final (cx, cy, cz) = jsonXyz(mass['centre'], '$id: gameData.mass.centre');

  final wheels = <WheelSpec>[];
  for (var i = 0; i < glb.nodes.length; i++) {
    final e = glb.extrasOf(i);
    if (e['wheel'] != true) continue;
    // (A damaged look of a wheel is another node of the same wheel:
    // only the one shown counts.)
    if (glb.hidden(i)) continue;
    final name = glb.nameOf(i);
    final (hx, hy, hz) = glb.positionOf(i);
    wheels.add(
      WheelSpec(
        node: name,
        hub: Vec3(hx, hy, hz),
        radius: jsonDouble(e['radius'], '$id: $name radius'),
        width: jsonDouble(e['width'], '$id: $name width'),
        steers: e['steer'] == true,
        driven: e['drive'] == true,
        tread: (e['tread'] as String?) ?? '',
      ),
    );
  }
  if (wheels.length < 4) {
    throw FormatException('$id: found ${wheels.length} wheel nodes, need 4');
  }
  // Front left, front right, rear left, rear right: one order for all.
  wheels.sort((a, b) {
    if (a.front != b.front) return a.front ? -1 : 1;
    return a.left == b.left ? a.node.compareTo(b.node) : (a.left ? -1 : 1);
  });

  return CarSpec(
    id: id,
    name: (x['car'] as String?) ?? id,
    body: (x['body'] as String?) ?? '',
    boundsMin: Vec3(minX, minY, minZ),
    boundsMax: Vec3(maxX, maxY, maxZ),
    massKg: jsonDouble(mass['kerbKg'], '$id: gameData.mass.kerbKg'),
    centreOfMass: Vec3(cx, cy, cz),
    frontShare: jsonDouble(mass['frontShare'], '$id: gameData.mass.frontShare'),
    powerKw: jsonDouble(engine['powerKw'], '$id: gameData.engine.powerKw'),
    layout: (drivetrain['layout'] as String?) ?? '',
    wheels: wheels,
  );
}
