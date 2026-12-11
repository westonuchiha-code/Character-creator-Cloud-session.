/// A vehicle as plain data (buildable off the UI thread), what a game
/// needs to drive it ([VehicleInfo]), and the vehicle in a scene.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook, facetSortGroup;
import 'package:engine3d/engine3d.dart';

import 'body.dart';
import 'build.dart';
import 'design.dart';
import 'geometry.dart';

/// One piece of a vehicle: a mesh with the baked light in its colours.
class VehiclePiece {
  VehiclePiece(this.name, this.mesh, {Vector3? position, this.wheel = false})
    : position = position ?? Vector3.zero();
  final String name;
  final Mesh mesh;
  final Vector3 position;

  /// It rolls: turns about its own Z axis.
  final bool wheel;
}

/// A seat: where a driver's or passenger's hips go (the joint, seated
/// upright, facing +X).
class SeatSpot {
  const SeatSpot(this.hip, this.cushionY, {this.driver = false});
  final Vector3 hip;
  final double cushionY;
  final bool driver;
}

class WheelSpot {
  const WheelSpot(
    this.name,
    this.hub,
    this.radius,
    this.width, {
    required this.steer,
    required this.drive,
  });
  final String name;
  final Vector3 hub;
  final double radius, width;
  final bool steer, drive;
}

class LightSpot {
  const LightSpot(this.kind, this.position, this.direction, this.color);

  /// 'head' or 'tail'.
  final String kind;
  final Vector3 position, direction;
  final int color;
}

/// An axis-aligned box (collision, pedals).
class Box3 {
  const Box3(this.min, this.max);
  final Vector3 min, max;
  Vector3 get size => max - min;
}

/// What a game needs to drive the vehicle (metres, +Y up, front +X).
class VehicleInfo {
  VehicleInfo({
    required this.chassis,
    required this.body,
    required this.seats,
    required this.pedals,
    required this.steeringWheel,
    required this.wheels,
    required this.travel,
    required this.mass,
    required this.bounds,
    required this.collision,
    required this.lights,
    this.waterline,
    this.prop,
    this.roofUnderside,
  });
  final String chassis, body;
  final List<SeatSpot> seats;

  /// The driver's pedal area (feet go here).
  final Box3 pedals;

  /// The driver's steering wheel: its hub.
  final Vector3 steeringWheel;
  final List<WheelSpot> wheels;

  /// Suspension travel each way (m) and a mass hint (kg).
  final double travel, mass;
  final Box3 bounds;

  /// Boxes that make up the collision shape (wheels are their own
  /// cylinders: [wheels]).
  final List<Box3> collision;
  final List<LightSpot> lights;

  /// A boat's waterline (Y) and its prop (where a wake starts).
  final double? waterline;
  final Vector3? prop;

  /// The underside of the roof, if there is one.
  final double? roofUnderside;
}

/// A camera shot of a vehicle: looking at [target] across [span]
/// metres, from [pitch] and [yaw].
class VehicleShot {
  const VehicleShot(this.target, this.span, this.pitch, this.yaw);
  final Vector3 target;
  final double span, pitch, yaw;

  Camera camera({double fov = 26}) {
    final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.02);
    cam.position =
        target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
    return cam;
  }
}

/// A vehicle as plain data: pieces and one texture page.
class VehicleModel {
  VehicleModel({
    required this.design,
    required this.look,
    required this.pieces,
    required this.page,
    required this.pageSize,
    required this.info,
    required this.shots,
    required this.shape,
  });
  final VehicleDesign design;
  final FacetLook look;
  final List<VehiclePiece> pieces;

  /// ARGB, premultiplied, [pageSize] square.
  final Uint32List page;
  final int pageSize;
  final VehicleInfo info;
  final Map<String, VehicleShot> shots;

  /// The body as built (tests check what is in its cockpit).
  final BodyShape shape;

  late final bool seeThrough = page.any((c) => (c >> 24) & 255 != 255);
  int get triangleCount => pieces.fold(0, (n, p) => n + p.mesh.triangleCount);
}

/// Builds [d]'s model (pure: run it with `runInBackground`). A design
/// that does not validate is built as `VehicleKit.repair` would make it.
VehicleModel buildVehicleModel(
  VehicleDesign d, [
  FacetLook look = FacetLook.ps1,
]) => buildVehicle(d, look);

/// Gaps between a vehicle's layers that still decide the draw order.
const vehicleSortSlack = 0.0005;

/// A vehicle in a scene.
class Vehicle {
  Vehicle._(this.model, this.root, this.wheels, this._page);
  final VehicleModel model;
  final Node root;
  final List<Node> wheels;
  final ui.Image _page;

  VehicleInfo get info => model.info;
  VehicleShot shot(String name) => model.shots[name] ?? model.shots['full']!;

  /// Turns the wheels to [angle] (radians).
  void roll(double angle) {
    final q = Quaternion.axisAngle(Vector3(0, 0, 1), angle);
    for (final w in wheels) {
      w.rotation = q;
      rebake(w.mesh!, q);
    }
  }

  /// Idle motion for a preview: the wheels turning slowly.
  void animate(double time) => roll(-time * 1.2);

  void dispose() => releaseImage(_page);
}

/// Makes [model]'s texture and nodes (drawn in the characters' sort
/// group: a driver sits in it).
Future<Vehicle> instantiateVehicle(
  VehicleModel model, {
  bool lit = false,
}) async {
  final page = await imageFromArgb(model.page, model.pageSize, model.pageSize);
  final surface = Surface(
    texture: page,
    lit: lit,
    fogged: !model.seeThrough,
    name: 'vehicle',
  );
  final root = Node(name: 'vehicle');
  final wheels = <Node>[];
  for (final p in model.pieces) {
    final n = root.add(
      Node(
        name: p.name,
        mesh: p.mesh,
        material: surface,
        position: p.position.clone(),
        sortGroup: facetSortGroup,
        sortSlack: vehicleSortSlack,
      ),
    );
    if (p.wheel) wheels.add(n);
  }
  return Vehicle._(model, root, wheels, page);
}

/// [d] built and put in a scene in one go (on this thread).
Future<Vehicle> buildVehicleNode(
  VehicleDesign d, {
  FacetLook look = FacetLook.ps1,
  bool lit = false,
}) => instantiateVehicle(buildVehicleModel(d, look), lit: lit);
