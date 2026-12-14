/// How a car stands open: a view state, never saved in its design.
library;

/// How far each moving part is open: 0 shut .. 1 fully open, by the
/// part's id ('door.right', 'door.left', 'bonnet', 'hatch'; and
/// 'engineCover': what is over an engine that is not under a bonnet, a
/// seat base or a lid. A body that does not model it yet still shows
/// its engine when it is open: `CarModel.bayAccess`).
class CarPose {
  const CarPose([this.open = const {}]);

  /// Everything shut.
  static const shut = CarPose();

  /// The id of the cover over an engine that is not under a bonnet.
  static const engineCover = 'engineCover';

  /// Doors, bonnet, hatch and engine cover fully open.
  static const allOpen = CarPose({
    'door.right': 1,
    'door.left': 1,
    'bonnet': 1,
    'hatch': 1,
    engineCover: 1,
  });

  final Map<String, double> open;

  /// How far the part [id] is open.
  double of(String id) => (open[id] ?? 0).clamp(0.0, 1.0);

  /// This pose with the part [id] open by [amount].
  CarPose withPart(String id, double amount) => CarPose({...open, id: amount});
}
