/// How a car stands open: a view state, never saved in its design.
library;

/// How far each moving part is open: 0 shut .. 1 fully open, by the
/// part's id ('door.right', 'door.left', 'bonnet', 'hatch').
class CarPose {
  const CarPose([this.open = const {}]);

  /// Everything shut.
  static const shut = CarPose();

  /// Doors, bonnet and hatch fully open.
  static const allOpen = CarPose({
    'door.right': 1,
    'door.left': 1,
    'bonnet': 1,
    'hatch': 1,
  });

  final Map<String, double> open;

  /// How far the part [id] is open.
  double of(String id) => (open[id] ?? 0).clamp(0.0, 1.0);

  /// This pose with the part [id] open by [amount].
  CarPose withPart(String id, double amount) => CarPose({...open, id: amount});
}
