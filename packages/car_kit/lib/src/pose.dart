/// How a car stands open and which lights are on: a view state, never
/// saved in its design.
library;

import 'lights.dart';

/// How far each moving part is open: 0 shut .. 1 fully open, by the
/// part's id ('door.right', 'door.left', 'bonnet', 'hatch'; 'box.hatch':
/// a shop box's side hatch; 'box.door.right', 'box.door.left': a box
/// back's rear doors; 'bedTop.wing.right' and 'bedTop.wing.left':
/// a gull-wing work box's sides; and
/// 'engineCover': what is over an engine that is not under a bonnet, a
/// seat base or a lid. A body that does not model it yet still shows
/// its engine when it is open: `CarModel.bayAccess`).
class CarPose {
  const CarPose([this.open = const {}, this.lights = CarLights.off]);

  /// Everything shut.
  static const shut = CarPose();

  /// The id of the cover over an engine that is not under a bonnet.
  static const engineCover = 'engineCover';

  /// Doors, bonnet, hatch and engine cover fully open (a body with two
  /// doors a side: 'door.front.right', 'door.rear.right' and so on).
  static const allOpen = CarPose({
    'door.right': 1,
    'door.left': 1,
    'door.front.right': 1,
    'door.front.left': 1,
    'door.rear.right': 1,
    'door.rear.left': 1,
    'bonnet': 1,
    'hatch': 1,
    engineCover: 1,
    'box.hatch': 1,
    'box.door.right': 1,
    'box.door.left': 1,
    'lamps': 1,
    'bedTop.wing.right': 1,
    'bedTop.wing.left': 1,
    'top.lid': 1,
  });

  /// Every side window wound all the way down (EXPORTS.md, Cars: Windows;
  /// each is a part of its own on its door: 'window.door.right').
  static const windowsDown = CarPose({
    'window.door.right': 1,
    'window.door.left': 1,
    'window.door.front.right': 1,
    'window.door.front.left': 1,
    'window.door.rear.right': 1,
    'window.door.rear.left': 1,
  });

  final Map<String, double> open;

  /// Which lights are on.
  final CarLights lights;

  /// How far the part [id] is open.
  double of(String id) => (open[id] ?? 0).clamp(0.0, 1.0);

  /// This pose with the part [id] open by [amount].
  CarPose withPart(String id, double amount) =>
      CarPose({...open, id: amount}, lights);

  /// This pose with [lights] on.
  CarPose withLights(CarLights lights) => CarPose(open, lights);
}
