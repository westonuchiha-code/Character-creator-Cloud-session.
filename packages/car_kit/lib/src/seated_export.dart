/// People sat in cars, for a character's .glb (EXPORTS.md, Character:
/// Car seats): for each seat, the seat's setting for them, their seated
/// pose as a clip and, where their hair has to be flattened under the
/// roof, the flattened hair as a hair mesh of its own. With the car's
/// .glb (its `seat_<id>` nodes and `cabin` extras) a game, or Clip
/// Studio, sits them exactly as the creator does.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';

import 'bodies/bodies.dart';
import 'build.dart';
import 'design.dart';
import 'driver_moves.dart';
import 'fit_markers.dart';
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
  SeatedExport(
    this.name,
    this.car,
    this.seat,
    this.pose,
    this.hair, {
    this.hatSeat,
  });

  /// Its name in the file: `carSeat_<body>_<seat>` (the clip's; the hair
  /// mesh is `mesh_hair_<name>`).
  final String name;
  final CarModel car;
  final CarSeat seat;
  final SeatedPose pose;

  /// The hair's corners flattened for this seat (standing, as the model's
  /// own); null where the hair fits as it is.
  final Float32List? hair;

  /// The seat the hat is put on where it is taken off ([seatedHatOff]);
  /// null: it stays on.
  final CarSeat? hatSeat;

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
      // (A hat too tall for the roof comes off: the character's hat mesh
      // is hidden and drawn as it is made, standing, unskinned, moved so
      // the middle of its underside is at `at`, on the empty seat.)
      if (hatSeat case final h?)
        'hatOff': {
          'seat': h.id,
          'node': 'seat_${h.id}',
          'mesh': 'mesh_hat',
          'at': [for (final x in _fileAt(hatSpot(h))) round(x)],
        },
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
          var pose = seatedPose(
            model.spec,
            car,
            seat,
            headwear: headwear,
            hair: hairProfile,
            legs: legs,
          );
          final hatSeat = seatedHatOff(model, car, seat, pose);
          if (hatSeat != null) {
            pose = seatedPose(
              model.spec,
              car,
              seat,
              headwear: headwearProfile(model, hat: false),
              hair: hairProfile,
              legs: legs,
            );
          }
          final (ceiling, back, sides) = hairLimits(car, pose, model.spec);
          return SeatedExport(
            'carSeat_${car.body.id}_${seat.id}',
            car,
            seat,
            pose,
            flattenedHair(model.parts, ceiling, back: back, sides: sides),
            hatSeat: hatSeat,
          );
        }(),
  ];
}

/// A car model's point [v] (as built, on its wheels) in its file's axes
/// (nose +Z).
List<double> _fileAt(Vector3 v) => [-v.z, v.y, v.x];

/// The seat a driver's hat is put on when it is too tall for the roof:
/// the hat comes off (the head alone sits under the roof) and lies on the
/// empty front seat beside them. Null: the hat stays on ([model] has no
/// hat, [seat] is not the driver's, or the head clears the roof with the
/// hat on, [pose] as sat with it).
CarSeat? seatedHatOff(
  FacetModel model,
  CarModel car,
  CarSeat seat,
  SeatedPose pose,
) {
  if (!seat.driver || pose.fit.headroom) return null;
  if (!model.parts.containsKey('hat')) return null;
  return car.seats.where((s) => s.row == seat.row && !s.driver).firstOrNull;
}

/// Where a hat taken off sits on [seat] (car space, as built): the middle
/// of its underside on the cushion, a little ahead of the hips.
Vector3 hatSpot(CarSeat seat) =>
    Vector3(seat.hip.x + 0.08, seat.cushionY + 0.005, seat.hip.z);

/// A copy of the skinned [hat] node as it was made (standing, unskinned),
/// turned by [turn] and moved so the middle of its underside is at [at]:
/// the hat taken off and put down.
Node hatOffNode(Node hat, Vector3 at, {Quaternion? turn, String? name}) {
  final mesh = hat.mesh!;
  final made = hat.skin?.bindPositions ?? mesh.positions;
  var x0 = double.infinity, x1 = -double.infinity;
  var y0 = double.infinity;
  var z0 = double.infinity, z1 = -double.infinity;
  for (var i = 0; i + 2 < made.length; i += 3) {
    x0 = math.min(x0, made[i]);
    x1 = math.max(x1, made[i]);
    y0 = math.min(y0, made[i + 1]);
    z0 = math.min(z0, made[i + 2]);
    z1 = math.max(z1, made[i + 2]);
  }
  final base = Vector3((x0 + x1) / 2, y0, (z0 + z1) / 2);
  final positions = Float32List(made.length);
  for (var i = 0; i + 2 < made.length; i += 3) {
    positions[i] = made[i] - base.x;
    positions[i + 1] = made[i + 1] - base.y;
    positions[i + 2] = made[i + 2] - base.z;
  }
  return Node(
    name: name ?? 'hatOff',
    mesh: Mesh(
      positions: positions,
      normals: Float32List.fromList(hat.skin?.bindNormals ?? mesh.normals),
      uvs: mesh.uvs,
      indices: mesh.indices,
      colors: mesh.colors,
      sortOffsets: mesh.sortOffsets,
    ),
    material: hat.material,
    position: at,
    rotation: turn,
    depthBias: hat.depthBias,
    sortGroup: hat.sortGroup,
    sortSlack: hat.sortSlack,
  );
}

/// What a character's .glb carries for car seats ([seatedExports]): the
/// clips, the hair variants and the file extras (`carSeats`), to pass to
/// `exportFacetGlb`; with [driverMoves] (every export), the driver's
/// moves in each car too (`driverMoves`, `carDrive_` clips: worked out
/// once a model and its cars, then kept).
({
  List<FacetClip> clips,
  Map<String, Float32List> hairVariants,
  Map<String, Object?> extras,
})
seatedGlbParts(
  FacetModel model, {
  List<CarModel>? cars,
  bool driverMoves = true,
}) {
  final all = seatedExports(model, cars: cars);
  // (How well each seat works for them: EXPORTS.md, Fit markers.)
  final seatMarkers = characterFitMarkers(model, all);
  // (The driver's moves in each car, graded from the same seat markers:
  // EXPORTS.md, Driver moves.)
  final drive = driverMoves
      ? (_driveKept[model] ??= {})[cars ?? plainCars] ??= driverMoveExports(
          model,
          all,
          seatMarkers: seatMarkers,
        )
      : const <DriverMoveExport>[];
  return (
    clips: [
      for (final s in all) s.clip,
      for (final d in drive)
        if (d.poses.isNotEmpty) d.clip,
    ],
    hairVariants: {
      for (final s in all)
        if (s.hair != null) s.name: s.hair!,
    },
    extras: {
      'carSeats': [for (final s in all) s.json],
      'driverMoves': [for (final d in drive) d.json],
      'fitMarkers': {racingProfile: seatMarkers},
    },
  );
}

/// The driver moves worked out for a model, by its cars.
final _driveKept = Expando<Map<List<CarModel>, List<DriverMoveExport>>>(
  'driver moves',
);

/// A .glb's JSON (read once for each file's bytes: sitting someone in
/// every seat of a car asks for the same two files' again and again).
Map<String, Object?> _json(Uint8List glb) => _read[glb] ??= () {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(Uint8List.sublistView(glb, 20, 20 + len)))
      as Map<String, Object?>;
}();

final _read = Expando<Map<String, Object?>>('a .glb\'s JSON');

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
  // (On the body where the car has its feelings: they rock with it.)
  final on = named['act.body'] ?? car;
  if (!on.children.contains(character.node)) on.add(character.node);
  character.animations[e['clip']]?.apply(0);
  // Their hair as it is for this seat.
  final shown = e['hairMesh'] as String?;
  // (Hidden nodes too: a hidden hair's node and its mesh's.)
  _walk(character.node, (n) {
    if (n.name == 'mesh_hair') n.visible = shown == null;
    if (n.name.startsWith('mesh_hair_carSeat_')) n.visible = n.name == shown;
  });
  // Their hat: on, or taken off and put on the empty seat.
  final hatName = 'hatOff:${character.node.name}';
  on.children.removeWhere((n) => n.name == hatName);
  final off = e['hatOff'] as Map<String, Object?>?;
  _walk(character.node, (n) {
    if (n.name != 'mesh_hat' || n.mesh == null) return;
    n.visible = off == null;
    if (off == null) return;
    final at = v(off['at']);
    on.add(hatOffNode(n, Vector3(at[0], at[1], at[2]), name: hatName));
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
