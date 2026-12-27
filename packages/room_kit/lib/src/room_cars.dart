/// Car Creator cars standing in a room or an area as scenery (a wreck
/// by the road, a car parked in a yard): a placed object that carries
/// the car's whole design ([PlacedObject.car]: the car's JSON, its
/// damage stages in it) and a type that is only its footprint and
/// height ([carObjectType]).
///
/// room_kit cannot build a car (car_kit depends on room_kit), so the
/// object has no blocks of its own: it takes its cells (nothing else is
/// put there, nobody walks through it) and its node `obj_<id>` in the
/// room's model and .glb is empty, its extras saying which car goes
/// there ([roomCarExtras]). What can build a car puts it on that node:
/// the Room Creator on screen, and the exports as a file beside the
/// room's, `<room><suffix>` ([roomCarSuffix]).
library;

import 'dart:math' as math;

import 'catalogue.dart';
import 'design.dart';

/// The start of every placed car's type id.
const carTypePrefix = 'car-';

/// Whether [type] is a placed car's.
bool isCarType(String type) => type.startsWith(carTypePrefix);

final _types = <String, RoomObjectType>{};

/// The most cells a placed car takes each way (8 m).
const carMaxCells = 16;

/// The object type a car type id stands for (null: not a car's):
/// `car-<w>x<d>-<cm>`, [w] cells across by [d] cells long (it faces +z
/// unturned), [cm] centimetres tall.
RoomObjectType? carObjectType(String id) {
  if (!isCarType(id)) return null;
  final cached = _types[id];
  if (cached != null) return cached;
  final m = RegExp(r'^car-(\d+)x(\d+)-(\d+)$').firstMatch(id);
  if (m == null) return null;
  final w = int.parse(m[1]!), d = int.parse(m[2]!), cm = int.parse(m[3]!);
  if (w < 1 || d < 1 || w > carMaxCells || d > carMaxCells || cm < 1) {
    return null;
  }
  return _types[id] = RoomObjectType(id, 'Car', 'Cars', w, d, cm / 100, (_) {});
}

/// The type id of a car [width] metres across, [length] long and
/// [height] tall: the cells it covers, whole.
String carTypeId(double width, double length, double height) {
  int cells(double metres) =>
      (metres / RoomDesign.cell - 0.02).ceil().clamp(1, carMaxCells);
  final cm = math.max(1, (height * 100).ceil());
  return '$carTypePrefix${cells(width)}x${cells(length)}-$cm';
}

/// The file of placed car [id], beside its room's: the room's file name
/// less `.glb`, then this.
String roomCarSuffix(String id) => '.car_$id.glb';

/// What a placed car's node says of it: the file its model is in
/// (`suffix`, after the room's file name less `.glb`) and its whole
/// design. The car's file faces +z as the node does; it stands with the
/// middle of its box over the node, its lowest point on the floor.
Map<String, Object?> roomCarExtras(PlacedObject o) => {
  'suffix': roomCarSuffix(o.id),
  'design': o.car,
};

/// The placed cars of [d], in order.
List<PlacedObject> roomCars(RoomDesign d) => [
  for (final o in d.objects)
    if (isCarType(o.type) && o.car != null) o,
];
