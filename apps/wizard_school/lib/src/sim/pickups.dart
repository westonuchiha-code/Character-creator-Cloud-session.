/// The coins lying about: they come to her when she is near, and count.
library;

import 'dart:math' as math;

class Pickup {
  Pickup(this.kind, this.worth, this.x, this.y, this.z);
  final String kind;
  final int worth;

  /// Its middle.
  double x, y, z;
  bool taken = false;
  double _pull = 0;
}

class Pickups {
  Pickups(this.all);
  final List<Pickup> all;

  /// How near they start to come, and how near they are hers.
  static const near = 1.5, hers = 0.45;

  int worth = 0;
  int get taken => all.where((p) => p.taken).length;
  int get left => all.length - taken;

  /// [dt] seconds on, her middle at ([x], [y], [z]); calls [got] for each
  /// one taken.
  void advance(
    double x,
    double y,
    double z,
    double dt,
    void Function(Pickup p) got,
  ) {
    for (final p in all) {
      if (p.taken) continue;
      final dx = x - p.x, dy = y - p.y, dz = z - p.z;
      final d = math.sqrt(dx * dx + dy * dy + dz * dz);
      // (Once it has started, it comes all the way.)
      if (d < near || p._pull > 0) {
        p._pull += dt * 40;
        final go = math.min(d, p._pull * dt);
        if (d > 1e-6) {
          p.x += dx / d * go;
          p.y += dy / d * go;
          p.z += dz / d * go;
        }
        if (d - go < hers) {
          p.taken = true;
          worth += p.worth;
          got(p);
        }
      }
    }
  }
}
