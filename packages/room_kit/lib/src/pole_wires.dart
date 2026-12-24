part of 'street_objects.dart';

// Wires from pole to pole (master list step 10j8): where each kind of
// pole ties its wires, and the wires themselves as one shape
// (wire_build.dart strings them between an area's poles).

/// Where a pole of each kind ties its wires: points in its own space
/// (the tops of a utility pole's three insulators).
const poleWirePoints = <String, List<(double, double, double)>>{
  'sfUtilityPole': [
    (-0.95, 8.12, 0.175),
    (-0.35, 8.12, 0.175),
    (0.95, 8.12, 0.175),
  ],
};

const _pwWire = 0xFF24262C;

/// An area's pole wires as one thing: each of [wires] a line of points
/// in the room (a hanging curve), a thin three-sided strand.
RoomObjectType poleWiresType(List<List<Vector3>> wires) =>
    RoomObjectType('sfPoleWires', 'Pole wires', 'Street', 1, 1, 9, (k) {
      for (final w in wires) {
        _tube(k, w, 0.02, _pwWire, 'gunmetal', sides: 3, caps: false);
      }
    });
