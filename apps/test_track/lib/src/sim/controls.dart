/// What a driver (a player, later traffic or the police) asks of a car
/// for one step.
library;

class CarControls {
  const CarControls({
    this.throttle = 0,
    this.brake = 0,
    this.steer = 0,
    this.handbrake = 0,
  });

  /// The accelerator, 0..1.
  final double throttle;

  /// The brake pedal, 0..1. Held at a standstill it backs the car up;
  /// the accelerator then slows it and drives it forward again.
  final double brake;

  /// The steering, -1 (full left) .. 1 (full right).
  final double steer;

  /// The drift button, 0..1 (over a half is pressed): with the steering
  /// over it starts and holds a drift; going straight, or slowly, it is
  /// the handbrake and locks the rear wheels.
  final double handbrake;

  static const none = CarControls();

  CarControls copyWith({
    double? throttle,
    double? brake,
    double? steer,
    double? handbrake,
  }) => CarControls(
    throttle: throttle ?? this.throttle,
    brake: brake ?? this.brake,
    steer: steer ?? this.steer,
    handbrake: handbrake ?? this.handbrake,
  );
}
