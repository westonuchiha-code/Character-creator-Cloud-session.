import 'dart:math' as math;

/// Whether the left stick also moves like the d-pad (true, the default:
/// it sends `PadButton.up` and the rest). An app that wants the left
/// stick for something else (a camera) sets it false: then only the
/// d-pad gives directions, and the stick is read from [PadAxes.lx] and
/// [PadAxes.ly].
bool leftStickAsDpad = true;

/// How far a stick is pushed before it counts, of its whole way (0 to
/// under 1): every pad's sticks, on every platform, as [PadAxes] gives
/// them. What is left of the way is the whole range again, so a smaller
/// one is finer round the middle. The default is wide enough for a worn
/// stick that no longer rests in its middle; an app that steers or aims
/// with a stick sets it lower (0.1 to 0.15), or lets its player.
/// (The left stick read as a d-pad has its own, about half the way.)
double get stickDeadZone => _stickDeadZone;
double _stickDeadZone = defaultStickDeadZone;
set stickDeadZone(double v) => _stickDeadZone = _checkedDead(v);

/// [stickDeadZone] until an app sets it.
const defaultStickDeadZone = 0.24;

/// The same for the triggers ([PadAxes.lt], [PadAxes.rt]).
double get triggerDeadZone => _triggerDeadZone;
double _triggerDeadZone = defaultTriggerDeadZone;
set triggerDeadZone(double v) => _triggerDeadZone = _checkedDead(v);

/// [triggerDeadZone] until an app sets it.
const defaultTriggerDeadZone = 0.12;

double _checkedDead(double v) => v >= 0 && v < 1
    ? v
    : throw ArgumentError.value(v, 'dead zone', 'must be 0 to under 1');

/// The sticks and the triggers as amounts (the d-pad, and the left stick
/// while [leftStickAsDpad], are directions too: see `PadButton`). [lx],
/// [rx] grow to the right and [ly], [ry] upward, all -1..1 with the dead
/// zone taken out; [lt] and [rt] are 0..1.
class PadAxes {
  const PadAxes({
    this.rx = 0,
    this.ry = 0,
    this.lt = 0,
    this.rt = 0,
    this.lx = 0,
    this.ly = 0,
  });
  final double rx, ry, lt, rt, lx, ly;

  static const zero = PadAxes();

  /// Nothing is pushed or squeezed.
  bool get idle =>
      rx == 0 && ry == 0 && lt == 0 && rt == 0 && lx == 0 && ly == 0;

  /// How far anything is pushed (to pick the pad in use).
  double get amount =>
      [rx.abs(), ry.abs(), lt, rt, lx.abs(), ly.abs()].reduce(math.max);

  /// A stick axis from its raw reading: [value] off centre, out of
  /// [full], with [dead] of it ([stickDeadZone]) ignored round the
  /// middle.
  static double stick(num value, num full, [double? dead]) {
    dead ??= stickDeadZone;
    final v = (value / full).clamp(-1.0, 1.0);
    if (v.abs() <= dead) return 0;
    return (v.abs() - dead) / (1 - dead) * v.sign;
  }

  /// A trigger from its raw reading, with a little slack at rest
  /// ([triggerDeadZone]).
  static double trigger(num value, num full, [double? dead]) {
    dead ??= triggerDeadZone;
    final v = (value / full).clamp(0.0, 1.0);
    return v <= dead ? 0 : (v - dead) / (1 - dead);
  }

  @override
  String toString() =>
      'PadAxes(lx $lx, ly $ly, rx $rx, ry $ry, lt $lt, rt $rt)';
}

/// A `PadSource` that can also say how far the right stick and the
/// triggers are pushed (asked after each read).
abstract class PadAxesSource {
  /// The pad pushed furthest, or null if none is.
  PadAxes? axes();
}
