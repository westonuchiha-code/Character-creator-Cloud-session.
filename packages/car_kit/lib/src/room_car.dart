/// Cars as scenery in the Room Creator's rooms and areas (room_kit's
/// room_cars.dart: a placed object that carries a car's design and takes
/// its footprint; room_kit cannot build the car itself). Here: a car's
/// design made ready to stand somewhere ([sceneryCar], wrecked or at any
/// damage stage), the placed object's type from the car's real size
/// ([carTypeFor]), the cars put on their nodes in a room on screen
/// ([attachRoomCars]) and each car's own .glb to go beside the room's
/// ([roomCarCompanions]).
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart'
    show RoomDesign, RoomView, carTypeId, roomCarSuffix, roomCars;

import 'build.dart';
import 'damage/damage.dart';
import 'design.dart';
import 'glb_export.dart';
import 'model.dart';
import 'registry.dart';

/// [d]'s JSON to stand in a room as scenery, every part of it at
/// [stage] (null: as the design has them).
Map<String, Object?> sceneryCar(CarDesign d, {DamageStage? stage}) {
  final whole = CarKit.repair(d);
  return (stage == null ? whole : damageAll(whole, stage)).toJson();
}

/// The car in [json] (a placed object's `car`), made whole (null: not a
/// car).
CarDesign? roomCarDesign(Map<String, Object?>? json) {
  if (json == null) return null;
  try {
    return CarKit.repair(CarDesign.fromJson(json));
  } on FormatException {
    return null;
  } on TypeError {
    return null;
  }
}

final _models = <String, CarModel>{};

/// [json]'s car built (the last few kept: a room is built again on
/// every change). Null: not a car.
CarModel? roomCarModel(Map<String, Object?>? json) {
  final d = roomCarDesign(json);
  if (d == null) return null;
  final key = jsonEncode(json);
  final hit = _models.remove(key);
  if (hit != null) return _models[key] = hit;
  final m = buildCarModel(d);
  _models[key] = m;
  while (_models.length > 8) {
    _models.remove(_models.keys.first);
  }
  return m;
}

/// The placed object's type for [json]'s car: its real footprint and
/// height (null: not a car).
String? carTypeFor(Map<String, Object?>? json) {
  final m = roomCarModel(json);
  if (m == null) return null;
  final b = m.bounds;
  // (A car's own space: x forward, z to its right.)
  return carTypeId(b[5] - b[2], b[3] - b[0], b[4] - b[1]);
}

/// How [m] sits on its placed object's node: turned so its nose (+x)
/// points down the node's +z, the middle of its box over the node, its
/// lowest point on the floor.
(Vector3, Quaternion) roomCarPose(CarModel m) {
  final b = m.bounds;
  final rot = Quaternion.axisAngle(Vector3(0, 1, 0), -math.pi / 2);
  final mid = Vector3((b[0] + b[3]) / 2, b[1], (b[2] + b[5]) / 2);
  return (-rot.rotated(mid), rot);
}

/// The cars standing in a room on screen: [dispose] when the room's
/// view goes.
class RoomCars {
  RoomCars._(this._cars);
  final List<Car> _cars;

  int get count => _cars.length;

  void dispose() {
    for (final c in _cars) {
      c.dispose();
    }
    _cars.clear();
  }
}

/// Puts every placed car of [d] on its node in [view] (made from [d]).
Future<RoomCars> attachRoomCars(RoomView view, RoomDesign d) async {
  final cars = <Car>[];
  for (final o in roomCars(d)) {
    final node = view.root.find('obj_${o.id}');
    final m = roomCarModel(o.car);
    if (node == null || m == null) continue;
    final car = await instantiateCar(m, realistic: d.realistic);
    final (at, rot) = roomCarPose(m);
    node.add(
      Node(name: 'car_${o.id}', children: [car.root])
        ..position.setFrom(at)
        ..rotation.setFrom(rot),
    );
    cars.add(car);
  }
  return RoomCars._(cars);
}

/// Every placed car of the room in [json] (a room's JSON) as its own
/// .glb, keyed by what follows the room's file name less `.glb`
/// ([roomCarSuffix]); pure: run it with `runInBackground`. Each is a
/// whole Car Creator export (every damage stage to switch, parts that
/// open), drawn as [look] draws it, in the room's own look (normal or
/// realistic).
Map<String, Uint8List> roomCarCompanions(
  Map<String, Object?> json, {
  FacetLook look = FacetLook.ps1,
}) {
  final d = RoomDesign.fromJson(json);
  if (d == null) return const {};
  return {
    for (final o in roomCars(d))
      if (roomCarModel(o.car) case final m?)
        roomCarSuffix(o.id): exportCarGlb(
          m,
          look: look,
          realistic: d.realistic,
        ),
  };
}
