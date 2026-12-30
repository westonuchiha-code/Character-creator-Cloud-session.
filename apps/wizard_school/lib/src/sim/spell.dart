/// Her first spell: a breath of smoke drawn in, held, and blown at what
/// stands before her. Held longer it is bigger. Nothing drawn here.
library;

import 'dart:math' as math;

import 'solids.dart';

/// Something a spell does something to.
class Castable {
  Castable(this.id, this.x, this.y, this.z, {this.radius = 0.6});
  final String id;

  /// Its middle, and how near a spell must come.
  final double x, y, z, radius;
  bool done = false;
}

/// A spell on its way.
class Bolt {
  Bolt(this.x, this.y, this.z, this.dx, this.dy, this.dz, {required this.big});
  double x, y, z;
  final double dx, dy, dz;
  final bool big;
  double age = 0;
  bool over = false;
}

enum CastStep { none, draw, hold, blow }

class Caster {
  Caster(this.solids, this.things);
  final Solids solids;
  final List<Castable> things;

  /// Drawing in, at the least; blowing out; the breath held this long is
  /// a big one.
  static const drawTime = 0.32, blowTime = 0.5, bigAfter = 0.75;

  /// How far it reaches, how fast it goes, and how far to the side it
  /// still finds something (as a slope: 1 is 45 degrees).
  static const reach = 9.0, speed = 13.0, aside = 0.9;

  CastStep step = CastStep.none;
  double _in = 0, held = 0;
  bool _blown = false;
  final bolts = <Bolt>[];

  /// Nothing cast, nothing broken.
  void reset() {
    step = CastStep.none;
    held = 0;
    bolts.clear();
    for (final c in things) {
      c.done = false;
    }
  }

  bool get busy => step != CastStep.none;
  bool get big => held >= bigAfter;

  /// What a spell cast now from ([x], [y], [z]) facing [facing] would go
  /// to: the nearest thing before her with nothing between.
  Castable? target(double x, double y, double z, double facing) {
    final fx = math.sin(facing), fz = math.cos(facing);
    Castable? best;
    var least = double.infinity;
    for (final c in things) {
      if (c.done) continue;
      final dx = c.x - x, dy = c.y - y, dz = c.z - z;
      final ahead = dx * fx + dz * fz;
      final side = (dx * fz - dz * fx).abs();
      if (ahead <= 0 || side > ahead * aside + 0.3) continue;
      final d = math.sqrt(dx * dx + dy * dy + dz * dz);
      if (d > reach || d + side >= least) continue;
      // (Clear to just short of it: it is solid itself.)
      final k = math.max(0.0, 1 - (c.radius + 0.15) / d);
      if (solids.clear(x, y, z, x + dx * k, y + dy * k, z + dz * k) < 1) {
        continue;
      }
      least = d + side;
      best = c;
    }
    return best;
  }

  void begin() {
    step = CastStep.draw;
    _in = held = 0;
    _blown = false;
  }

  /// [dt] on, the button [down]; [blow] is asked where the breath leaves
  /// from when it does.
  void advance(double dt, {required bool down, required Bolt Function() blow}) {
    _in += dt;
    switch (step) {
      case CastStep.none:
        break;
      case CastStep.draw || CastStep.hold:
        held += dt;
        if (_in >= drawTime) {
          step = CastStep.hold;
          if (!down) {
            step = CastStep.blow;
            _in = 0;
          }
        }
      case CastStep.blow:
        if (!_blown && _in > 0.08) {
          _blown = true;
          bolts.add(blow());
        }
        if (_in >= blowTime) step = CastStep.none;
    }
  }

  /// The spells on their way; [hit] for each thing one reaches, [lost]
  /// where one ends on something else.
  void fly(
    double dt, {
    required void Function(Castable c, Bolt b) hit,
    required void Function(Bolt b) lost,
  }) {
    for (final b in bolts) {
      final go = speed * dt;
      final nx = b.x + b.dx * go, ny = b.y + b.dy * go, nz = b.z + b.dz * go;
      b.age += dt;
      for (final c in things) {
        if (c.done) continue;
        final d = math.sqrt(
          math.pow(c.x - nx, 2) + math.pow(c.y - ny, 2) + math.pow(c.z - nz, 2),
        );
        if (d > c.radius + (b.big ? 0.35 : 0.15)) continue;
        b.over = true;
        // (A big one takes what stands close by along.)
        for (final o in things) {
          if (o.done) continue;
          final near =
              math.pow(o.x - c.x, 2) +
              math.pow(o.y - c.y, 2) +
              math.pow(o.z - c.z, 2);
          if (o == c || (b.big && near < 2.6 * 2.6)) {
            o.done = true;
            hit(o, b);
          }
        }
        break;
      }
      if (!b.over &&
          (solids.clear(b.x, b.y, b.z, nx, ny, nz) < 1 ||
              b.age * speed > reach + 1)) {
        b.over = true;
        lost(b);
      }
      b
        ..x = nx
        ..y = ny
        ..z = nz;
    }
    bolts.removeWhere((b) => b.over);
  }
}
