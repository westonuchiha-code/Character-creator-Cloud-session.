/// The coins lying about: they come to her when she is near, and count.
library;

import 'dart:math' as math;

class Pickup {
  Pickup(this.kind, this.worth, this.x, this.y, this.z) : _home = (x, y, z);
  final String kind;
  final int worth;

  /// Its middle.
  double x, y, z;
  bool taken = false;
  final (double, double, double) _home;

  /// Still inside something (a crate's node), out of sight and reach.
  String? inside;

  // Thrown up out of it.
  double _vx = 0, _vy = 0, _vz = 0, _ground = 0, _flying = 0;

  void throwOut(double vx, double vz, double ground) {
    inside = null;
    _vx = vx;
    _vy = 4.2;
    _vz = vz;
    _ground = ground;
    _flying = 0.55;
  }

  double _pull = 0;

  /// Back where it lay, in [crate] if it was in one.
  void reset(String? crate) {
    x = _home.$1;
    y = _home.$2;
    z = _home.$3;
    taken = false;
    inside = crate;
    _flying = _pull = 0;
  }
}

class Pickups {
  Pickups(this.all) : _inside = [for (final p in all) p.inside];
  final List<Pickup> all;
  final List<String?> _inside;

  /// How near they start to come, and how near they are hers.
  static const near = 1.5, hers = 0.45;

  int worth = 0;
  int get taken => all.where((p) => p.taken).length;
  int get left => all.length - taken;

  /// What those on their way to her are worth: as good as hers.
  int get coming => all
      .where((p) => !p.taken && p._pull > 0)
      .fold(0, (sum, p) => sum + p.worth);

  /// All of them lying where they were.
  void reset() {
    worth = 0;
    for (final (i, p) in all.indexed) {
      p.reset(_inside[i]);
    }
  }

  /// [dt] seconds on, her middle at ([x], [y], [z]); calls [got] for each
  /// one taken. Not [open]: only those already coming still come.
  void advance(
    double x,
    double y,
    double z,
    double dt,
    void Function(Pickup p) got, {
    bool open = true,
  }) {
    for (final p in all) {
      if (p.taken || p.inside != null) continue;
      if (p._flying > 0) {
        p._flying -= dt;
        p._vy -= 13 * dt;
        p.x += p._vx * dt;
        p.z += p._vz * dt;
        p.y = math.max(p._ground, p.y + p._vy * dt);
        continue;
      }
      final dx = x - p.x, dy = y - p.y, dz = z - p.z;
      final d = math.sqrt(dx * dx + dy * dy + dz * dz);
      // (Once it has started, it comes all the way.)
      if (open && d < near || p._pull > 0) {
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
