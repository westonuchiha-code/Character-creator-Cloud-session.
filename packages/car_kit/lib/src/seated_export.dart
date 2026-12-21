/// People sat in cars, for a character's .glb (EXPORTS.md, Character:
/// Car seats): for each seat, the seat's setting for them, their seated
/// pose as a clip and, where their hair has to be flattened under the
/// roof, the flattened hair as a hair mesh of its own. With the car's
/// .glb (its `seat_<id>` nodes and `cabin` extras) a game, or Clip
/// Studio, sits them exactly as the creator does.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';

import 'bodies/bodies.dart';
import 'build.dart';
import 'design.dart';
import 'model.dart';
import 'parts/interior.dart' show CarSeat;
import 'registry.dart';
import 'seating.dart';

/// A hand closed into a fist, as a clip keys it (`handL` / `handR`
/// scale): drawn up short and thick, as the Creator's moves close a hand
/// (EXPORTS.md, Animations).
const seatFist = (1.75, 0.58, 0.92);

/// How a character sits in one seat of one car.
class SeatedExport {
  SeatedExport(this.name, this.car, this.seat, this.pose, this.hair);

  /// Its name in the file: `carSeat_<body>_<seat>` (the clip's; the hair
  /// mesh is `mesh_hair_<name>`).
  final String name;
  final CarModel car;
  final CarSeat seat;
  final SeatedPose pose;

  /// The hair's corners flattened for this seat (standing, as the model's
  /// own); null where the hair fits as it is.
  final Float32List? hair;

  /// The seated pose as a clip: held (two keys, the same pose).
  FacetClip get clip {
    final rotations = <String, Float32List>{};
    for (final j in facetJoints) {
      final q = pose.rotations[j] ?? Quaternion.identity();
      rotations[j] = Float32List.fromList([
        q.x,
        q.y,
        q.z,
        q.w,
        q.x,
        q.y,
        q.z,
        q.w,
      ]);
    }
    final h = pose.hips;
    // (The driver holds the wheel: both hands closed into fists, keyed as
    // every clip keys a fist, by the hand's scale; the others' open, keyed
    // too, so a fist left by another clip opens.)
    final (fx, fy, fz) = seatGrips(seat, pose.fit) ? seatFist : (1.0, 1.0, 1.0);
    final fist = Float32List.fromList([fx, fy, fz, fx, fy, fz]);
    return FacetClip(
      name: name,
      times: Float32List.fromList([0, 1 / 30]),
      rotations: rotations,
      hips: Float32List.fromList([h.x, h.y, h.z, h.x, h.y, h.z]),
      scales: {'handL': fist, 'handR': fist},
      // Long cloth lies on the cabin floor, not the road under it (in the
      // character's own space: its root is at the car's ground line).
      clothFloor: car.mounts.cabin.floorY + car.lift - pose.root.y,
      extras: {
        'label': 'Sitting in the ${car.body.id} (${seat.id})',
        'duration': 1 / 30,
        'fps': 30,
        'loop': true,
        'group': 'carSeat',
        'gear': 'stowed',
      },
    );
  }

  /// What the file's `carSeats` lists for it: in the car .glb's axes
  /// (nose +Z, on the wheels).
  Map<String, Object?> get json {
    final f = pose.fit;
    final r = pose.root;
    double round(double v) => (v * 10000).round() / 10000;
    return {
      'body': car.body.id,
      'seat': seat.id,
      'node': 'seat_${seat.id}',
      'clip': name,
      'hairMesh': hair == null ? null : 'mesh_hair_$name',
      // Where the character's root goes in the car's file, unturned (both
      // face +Z).
      'root': [round(-r.z), round(r.y), round(r.x)],
      // The seat set for them: the cushion (and the backrest) moved by
      // cushionMove, the backrest turned about its reclineAxis by
      // backTurn.
      'drop': round(f.drop),
      'recline': round(f.recline),
      'slide': round(f.slide),
      'cushionMove': [0, round(-f.drop), round(f.slide)],
      'backTurn': round(f.recline - seat.recline),
      'fits': f.fits,
      'why': ?f.why,
      'flattensHair': hair != null,
      // (The clip closes both hands round the wheel; a driver whose hands
      // do not reach it rests them open on the knees.)
      'grips': seatGrips(seat, f),
      if (seat.driver) 'hold': round(f.hold),
    };
  }
}

/// Every body of the Car Creator as plainly built (its seats and cabin
/// are the body's), built once.
final List<CarModel> plainCars = [
  for (final b in carBodies)
    buildCarModel(CarKit.repair(CarDesign(parts: {'body': b.id}))),
];

/// How [model] sits in every seat of each of [cars] ([plainCars] if not
/// given).
List<SeatedExport> seatedExports(FacetModel model, {List<CarModel>? cars}) {
  final headwear = headwearProfile(model);
  final hairProfile = headwearProfile(model, hair: true);
  final legs = legProfile(model);
  return [
    for (final car in cars ?? plainCars)
      for (final seat in car.seats)
        () {
          final pose = seatedPose(
            model.spec,
            car,
            seat,
            headwear: headwear,
            hair: hairProfile,
            legs: legs,
          );
          final (ceiling, back, sides) = hairLimits(car, pose, model.spec);
          return SeatedExport(
            'carSeat_${car.body.id}_${seat.id}',
            car,
            seat,
            pose,
            flattenedHair(model.parts, ceiling, back: back, sides: sides),
          );
        }(),
  ];
}

/// What a character's .glb carries for car seats ([seatedExports]): the
/// clips, the hair variants and the file extras (`carSeats`), to pass to
/// `exportFacetGlb`.
({
  List<FacetClip> clips,
  Map<String, Float32List> hairVariants,
  Map<String, Object?> extras,
})
seatedGlbParts(FacetModel model, {List<CarModel>? cars}) {
  final all = seatedExports(model, cars: cars);
  return (
    clips: [for (final s in all) s.clip],
    hairVariants: {
      for (final s in all)
        if (s.hair != null) s.name: s.hair!,
    },
    extras: {
      'carSeats': [for (final s in all) s.json],
    },
  );
}

/// A .glb's JSON.
Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(Uint8List.sublistView(glb, 20, 20 + len)))
      as Map<String, Object?>;
}

/// Where the car's moving seat pieces were as loaded.
final _home = Expando<(Vector3, Quaternion)>('seat piece as loaded');

/// Sits a character exported with its car seats ([seatedGlbParts]) in a
/// car exported by `exportCarGlb`, both read with engine3d's
/// `loadGltfModel` ([carGlb], [characterGlb] their bytes, [car] and
/// [character] what was loaded), in [seat] ('front.right'...): the
/// character is put in the car's node where the creator sits them, posed
/// with their seated clip, the seat set for them and, where it is
/// flattened, the flattened hair shown in the hair's place. Returns the
/// file's `carSeats` entry used (its `fits`, `why`...), or null where the
/// character's file has none for this car's body and seat. (Call
/// `updateSkins` or draw after it.)
Map<String, Object?>? seatGlbCharacter({
  required Uint8List carGlb,
  required Node car,
  required Uint8List characterGlb,
  required GltfModel character,
  required String seat,
}) {
  final carExtras = _json(carGlb)['extras'] as Map<String, Object?>;
  final who = _json(characterGlb)['extras'] as Map<String, Object?>;
  final body = carExtras['body'];
  final entries = (who['carSeats'] as List?) ?? const [];
  Map<String, Object?>? e;
  for (final x in entries.cast<Map<String, Object?>>()) {
    if (x['body'] == body && x['seat'] == seat) e = x;
  }
  if (e == null) return null;
  final named = <String, Node>{};
  _walk(car, (n) => named.putIfAbsent(n.name, () => n));
  final seatJson = _seatExtras(carGlb, 'seat_$seat');
  // The seat set for them.
  List<double> v(Object? o) => [
    for (final x in o! as List) (x as num).toDouble(),
  ];
  final move = v(e['cushionMove']);
  final down = Vector3(move[0], move[1], move[2]);
  void set(String? name, Quaternion turn) {
    final n = name == null ? null : named[name];
    if (n == null) return;
    final home = _home[n] ??= (n.position.clone(), n.rotation.clone());
    n
      ..position = home.$1 + down
      ..rotation = turn * home.$2;
  }

  set(seatJson?['cushion'] as String?, Quaternion.identity());
  final axis = seatJson?['reclineAxis'];
  set(
    seatJson?['back'] as String?,
    axis == null
        ? Quaternion.identity()
        : Quaternion.axisAngle(
            Vector3(v(axis)[0], v(axis)[1], v(axis)[2]),
            (e['backTurn']! as num).toDouble(),
          ),
  );
  // The character where the creator sits them, in their seated pose.
  final root = v(e['root']);
  character.node.position = Vector3(root[0], root[1], root[2]);
  if (!car.children.contains(character.node)) car.add(character.node);
  character.animations[e['clip']]?.apply(0);
  // Their hair as it is for this seat.
  final shown = e['hairMesh'] as String?;
  // (Hidden nodes too: a hidden hair's node and its mesh's.)
  _walk(character.node, (n) {
    if (n.name == 'mesh_hair') n.visible = shown == null;
    if (n.name.startsWith('mesh_hair_carSeat_')) n.visible = n.name == shown;
  });
  return e;
}

/// The extras of the node named [name] in [glb].
Map<String, Object?>? _seatExtras(Uint8List glb, String name) {
  for (final n in (_json(glb)['nodes'] as List).cast<Map<String, Object?>>()) {
    if (n['name'] == name) return n['extras'] as Map<String, Object?>?;
  }
  return null;
}

/// Every node under [n] (and [n]), shown or hidden.
void _walk(Node n, void Function(Node) f) {
  f(n);
  for (final c in n.children) {
    _walk(c, f);
  }
}
