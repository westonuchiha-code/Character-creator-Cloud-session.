/// A car as plain data (buildable off the UI thread), and in a scene.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'bodies/body.dart';
import 'design.dart';
import 'mounts.dart';

/// One piece of a car: a mesh with the light baked into its colours,
/// placed at [position] in car space.
class CarPiece {
  CarPiece(this.name, this.mesh, {Vector3? position, this.wheel = false})
    : position = position ?? Vector3.zero();
  final String name;
  final Mesh mesh;
  final Vector3 position;

  /// It rolls: turns about its own Z axis.
  final bool wheel;
}

/// A camera shot of a car: looking at [target] across [span] metres, from
/// [pitch] and [yaw] (yaw 0 looks along -Z, at the car's right side).
class CarShot {
  const CarShot(this.target, this.span, this.pitch, this.yaw);
  final Vector3 target;
  final double span, pitch, yaw;

  Camera camera({double fov = 26}) {
    final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.05);
    cam.position =
        target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
    return cam;
  }
}

/// A car as plain data: its pieces and mounts. The same every time for
/// the same design. Car space: metres, front at +X, +Y up, right at +Z,
/// on the ground at y = 0, its length centred on x = 0.
class CarModel {
  CarModel({
    required this.design,
    required this.body,
    required this.pieces,
    required this.mounts,
  });
  final CarDesign design;
  final CarBody body;
  final List<CarPiece> pieces;
  final CarMounts mounts;

  /// The body's size: length (x), height (y), width (z).
  Vector3 get size => Vector3(body.length, body.height, body.width);

  int get triangleCount => pieces.fold(0, (n, p) => n + p.mesh.triangleCount);

  /// The smallest box round every piece: (minX, minY, minZ, maxX, maxY,
  /// maxZ).
  List<double> get bounds {
    final b = [
      double.infinity,
      double.infinity,
      double.infinity,
      -double.infinity,
      -double.infinity,
      -double.infinity,
    ];
    for (final p in pieces) {
      final m = p.mesh.bounds;
      for (var k = 0; k < 3; k++) {
        b[k] = math.min(b[k], m[k] + p.position[k]);
        b[k + 3] = math.max(b[k + 3], m[k + 3] + p.position[k]);
      }
    }
    return b;
  }

  /// Its camera shots: 'full' (three-quarter front), 'front', 'side',
  /// 'back'.
  Map<String, CarShot> get shots {
    final t = Vector3(0, body.height / 2, 0);
    final span = body.length * 1.25;
    return {
      'full': CarShot(t, span, -0.25, math.pi / 4),
      'front': CarShot(t, body.width * 1.6, -0.05, math.pi / 2),
      'side': CarShot(t, span, -0.03, 0),
      'back': CarShot(t, body.width * 1.6, -0.05, -math.pi / 2),
    };
  }
}

/// A car in a scene.
class Car {
  Car._(this.model, this.root, this.wheels);
  final CarModel model;
  final Node root;
  final List<Node> wheels;

  /// Turns the wheels to [angle] (radians; rolling towards +X is
  /// negative).
  void roll(double angle) {
    final q = Quaternion.axisAngle(Vector3(0, 0, 1), angle);
    for (final w in wheels) {
      w.rotation = q;
    }
  }

  void dispose() {}
}

/// The sort group of a car's pieces: character_kit's `facetSortGroup`,
/// so a person sitting in it sorts truly with it (a test checks they
/// match).
const carSortGroup = 1;

/// Gaps between a car's layers that still decide the draw order (see
/// `Node.sortSlack`; the plan: 0.5 mm).
const carSortSlack = 0.0005;

/// Makes [model]'s nodes. The car carries its own light (baked into its
/// colours) unless [lit] asks for the scene's.
Future<Car> instantiateCar(CarModel model, {bool lit = false}) async {
  final surface = Surface(lit: lit, name: 'car');
  final root = Node(name: 'car');
  final wheels = <Node>[];
  for (final p in model.pieces) {
    final n = root.add(
      Node(
        name: p.name,
        mesh: p.mesh,
        material: surface,
        position: p.position.clone(),
        sortGroup: carSortGroup,
        sortSlack: carSortSlack,
      ),
    );
    if (p.wheel) wheels.add(n);
  }
  return Car._(model, root, wheels);
}
