/// Low detail: the round small things (soda cans, bottles, a drinking
/// glass) built with fewer sides and rings, about as fine as a car, for
/// creators that set many of them in one model (a car's back fills
/// crates with bottles). The Room Creator always builds them in full.
library;

/// True only while [lowDetail] builds.
bool get buildingLowDetail => _low;
var _low = false;

/// [build] with the round small things in low detail.
T lowDetail<T>(T Function() build) {
  final was = _low;
  _low = true;
  try {
    return build();
  } finally {
    _low = was;
  }
}
