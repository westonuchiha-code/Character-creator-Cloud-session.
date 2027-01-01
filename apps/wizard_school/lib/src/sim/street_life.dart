/// What gets in her way in the street besides the cars: three dogs that
/// let nobody through their alley but who jumps right over them, a cat on a roof, a man with two
/// monitors. Each says so before it can hurt. Pure Dart.
library;

import 'dart:math' as math;

import 'solids.dart';
import 'tumble.dart';

double _apart(double ax, double az, double bx, double bz) =>
    math.sqrt((ax - bx) * (ax - bx) + (az - bz) * (az - bz));

// ------------------------------------------------------------- the dogs

enum DogDoes { waits, barks, growls, bites }

class Dog {
  Dog(this.x, this.z, this.reach);
  final double x, z;

  /// How near its bite takes hold.
  final double reach;
  double facing = 0;
  DogDoes does = DogDoes.waits;
  double time = 0;
  bool _bitten = false;
}

class DogPack {
  DogPack(this.dogs, {required this.x0, required this.x1, required this.line});

  /// The alley's walls, and across it the line nobody walks over.
  final double x0, x1, line;
  final List<Dog> dogs;

  /// The bite: its teeth meet this long after it starts, and it is over.
  static const teeth = 0.38, bite = 0.85;

  /// How near she is before they bark, growl.
  static const hears = 11.0, minds = 3.6;

  /// Her feet higher than this are over their heads.
  static const tall = 1.15;

  double _rest = 0;

  /// She is on her way over them, or just down behind them.
  bool _over = false;

  void reset() {
    _rest = 0;
    _over = false;
    for (final d in dogs) {
      d
        ..does = DogDoes.waits
        ..time = 0
        ..facing = 0;
    }
  }

  bool _between(double x) => x > x0 - 0.2 && x < x1 + 0.2;

  /// Where she may be, come from [wasZ]: not over their line, unless she
  /// jumps it clear of their heads. Then she is through, and they are too
  /// late for her.
  double hold(double x, double wasZ, double z, double y) {
    if (!_between(x) || (z - line).abs() >= 0.95) {
      _over = false;
      return z;
    }
    if (_over) return z;
    if (y > tall) {
      if ((wasZ >= line) != (z >= line)) {
        _over = true;
        _rest = 2;
      }
      return z;
    }
    return wasZ >= line ? line + 0.95 : line - 0.95;
  }

  void advance(
    double dt,
    double x,
    double y,
    double z, {
    required bool open,
    required void Function(String what, Dog d) tell,
    required void Function(Dog d) bitten,
  }) {
    _rest -= dt;
    final far = _apart(x, z, (x0 + x1) / 2, line);
    // (Round the corner they do not know of her.)
    final sees =
        _between(x) ||
        (z > line && z - line > (x - (x0 + x1) / 2).abs() * 0.35);
    final near = _between(x) ? (z - line).abs() : double.infinity;
    final biting = dogs.any((d) => d.does == DogDoes.bites);
    Dog? next;
    if (!biting && open && _rest <= 0 && near < 1.45 && y < 1.5) {
      next = dogs.reduce(
        (a, b) => _apart(a.x, a.z, x, z) < _apart(b.x, b.z, x, z) ? a : b,
      );
    }
    for (final (i, d) in dogs.indexed) {
      d.time += dt;
      if (d.does == DogDoes.bites) {
        if (!d._bitten && d.time >= teeth) {
          d._bitten = true;
          if (open &&
              _rest <= 0 &&
              _apart(d.x, d.z, x, z) < d.reach &&
              y < 0.9) {
            bitten(d);
          }
        }
        if (d.time < bite) continue;
        _rest = math.max(_rest, 0.5);
      }
      if (far < hears + 2) {
        final to = math.atan2(x - d.x, z - d.z);
        final turn = math.atan2(
          math.sin(to - d.facing),
          math.cos(to - d.facing),
        );
        d.facing += turn * (1 - math.exp(-7 * dt));
      }
      final now = identical(d, next)
          ? DogDoes.bites
          : near < minds
          ? DogDoes.growls
          : far < hears && sees
          ? DogDoes.barks
          : DogDoes.waits;
      if (now == d.does) continue;
      d
        ..does = now
        // (Not all with one voice.)
        ..time = now == DogDoes.barks ? i * -0.23 : 0
        .._bitten = false;
      if (now == DogDoes.growls && i == 0) tell('growl', d);
      if (now == DogDoes.bites) tell('bite', d);
    }
  }
}

// -------------------------------------------------------------- the cat

enum CatDoes { sits, stalks, leaps, bounces, landed, runs, gone }

class RoofCat {
  RoofCat(this.homeX, this.homeY, this.homeZ, this.away) {
    reset();
  }

  /// Its place at the roof's edge, and where it makes off to after.
  final double homeX, homeY, homeZ;
  final List<(double, double)> away;

  /// It lets her see and hear it this long, then is this long in the air.
  static const warns = 0.95, flies = 0.55, reach = 8.5;

  double x = 0, y = 0, z = 0, facing = 0, time = 0;
  CatDoes does = CatDoes.sits;
  double _fx = 0, _fy = 0, _fz = 0, toX = 0, toY = 0, toZ = 0;
  int _leg = 0;

  /// How far its nose points down as it flies.
  double get dives => switch (does) {
    CatDoes.leaps => -0.45 + 1.15 * math.min(1, time / flies),
    CatDoes.bounces => 0.3 * math.sin(math.min(1, time / 0.4) * math.pi),
    CatDoes.landed => 0.7 * math.max(0, 1 - time / 0.12) * (_hit ? 0 : 1),
    _ => 0,
  };
  bool _hit = false;

  void reset() {
    _hit = false;
    x = homeX;
    y = homeY;
    z = homeZ;
    facing = -math.pi / 2;
    time = 0;
    does = CatDoes.sits;
    _leg = 0;
  }

  void _now(CatDoes d) {
    does = d;
    time = 0;
  }

  void advance(
    double dt,
    Solids solids,
    ({double x, double y, double z, double vx, double vz, bool open}) her, {
    required bool Function(double x, double z) wakes,
    required void Function(String what) tell,
    required void Function() struck,
  }) {
    time += dt;
    void look(double tx, double tz, double rate) {
      final to = math.atan2(tx - x, tz - z) - facing;
      facing +=
          math.atan2(math.sin(to), math.cos(to)) * (1 - math.exp(-rate * dt));
    }

    switch (does) {
      case CatDoes.sits:
        if (!wakes(her.x, her.z)) return;
        _now(CatDoes.stalks);
        tell('meow');
      case CatDoes.stalks:
        look(her.x, her.z, 9);
        if (time < warns) return;
        // Where she will be if she only runs on.
        var tx = her.x + her.vx * flies, tz = her.z + her.vz * flies;
        final d = _apart(x, z, tx, tz);
        if (d > reach) {
          tx = x + (tx - x) / d * reach;
          tz = z + (tz - z) / d * reach;
        }
        (tx, tz) = solids.pushOut(tx, tz, 0.4, 0.5, 1.5, most: 1);
        toX = tx;
        toZ = tz;
        toY = solids.floorBelow(tx, tz, 1.2)?.y ?? 0;
        _fx = x;
        _fz = z;
        facing = math.atan2(tx - x, tz - z);
        _now(CatDoes.leaps);
        tell('leap');
      case CatDoes.leaps:
        final u = math.min(1.0, time / flies);
        x = _fx + (toX - _fx) * u;
        z = _fz + (toZ - _fz) * u;
        y = homeY + (toY - homeY) * u + 4 * 0.75 * u * (1 - u);
        final near =
            _apart(x, z, her.x, her.z) < 0.62 &&
            y < her.y + 1.5 &&
            y > her.y - 0.4;
        if (near && her.open) {
          struck();
          _hit = true;
          // Off her again, to one side of the way it came.
          final way = facing + math.pi + 0.7;
          _fx = x;
          _fy = y;
          _fz = z;
          final (bx, bz) = solids.pushOut(
            x + math.sin(way) * 1.1,
            z + math.cos(way) * 1.1,
            0.3,
            0.5,
            1.5,
            most: 1,
          );
          toX = bx;
          toZ = bz;
          toY = solids.floorBelow(toX, toZ, 1.2)?.y ?? toY;
          return _now(CatDoes.bounces);
        }
        if (u < 1) return;
        x = toX;
        z = toZ;
        y = toY;
        _now(CatDoes.landed);
        tell('land');
      case CatDoes.bounces:
        final u = math.min(1.0, time / 0.4);
        x = _fx + (toX - _fx) * u;
        z = _fz + (toZ - _fz) * u;
        y = _fy + (toY - _fy) * u + 4 * 0.45 * u * (1 - u);
        if (u < 1) return;
        _now(CatDoes.landed);
        tell('land');
      case CatDoes.landed:
        if (time > 0.4) _now(CatDoes.runs);
      case CatDoes.runs:
        if (_leg >= away.length) return _now(CatDoes.gone);
        final (ax, az) = away[_leg];
        look(ax, az, 10);
        x += math.sin(facing) * 5.2 * dt;
        z += math.cos(facing) * 5.2 * dt;
        y = solids.floorBelow(x, z, y + 0.5)?.y ?? y;
        if (_apart(x, z, ax, az) < 0.6) _leg++;
      case CatDoes.gone:
        return;
    }
  }
}

// --------------------------------------------------- the man, two monitors

/// One of his monitors, once it is out of his hands.
class Loose {
  Loose(this.x, this.y, this.z, this.vx, this.vy, this.vz, this.facing);
  double x, y, z, vx, vy, vz, facing;

  /// How far it has tipped over, forward.
  double tip = 0;
  bool lies = false;

  void advance(double dt, double floor) {
    if (lies) return;
    vy -= 13 * dt;
    x += vx * dt;
    y += vy * dt;
    z += vz * dt;
    tip = math.min(math.pi / 2, tip + 3.4 * dt);
    if (y <= floor && vy < 0) {
      if (vy < -1.6) {
        vy *= -0.3;
        vx *= 0.45;
        vz *= 0.45;
      } else {
        lies = true;
      }
      y = floor;
    }
  }
}

class Carrier {
  Carrier(this.solids, this.way, {this.moves = const TumbleMoves()}) {
    reset();
  }
  final Solids solids;
  TumbleMoves moves;

  /// The points he goes through, tottering a little from side to side.
  final List<(double, double)> way;
  static const speed = 1.05, wide = 0.42;

  double x = 0, y = 0, z = 0, facing = 0, time = 0, _s = 0;
  bool going = false;
  bool get arrived => _s >= _length;
  Tumble? fall;

  /// He has lost them.
  bool upset = false;
  final loose = <Loose>[];
  double get _length {
    var l = 0.0;
    for (var i = 1; i < way.length; i++) {
      l += _apart(way[i - 1].$1, way[i - 1].$2, way[i].$1, way[i].$2);
    }
    return l;
  }

  /// How far the stack leans to his left, radians.
  double get sways => upset || !going
      ? math.sin(time * 1.6) * 0.03
      : math.sin(time * 2.1) * 0.13 + math.sin(time * 3.7) * 0.05;

  bool get walks => going && !upset && !arrived;

  void reset() {
    _s = time = 0;
    going = upset = false;
    fall = null;
    loose.clear();
    _put();
  }

  (double, double) _at(double s) {
    for (var i = 1; i < way.length; i++) {
      final (ax, az) = way[i - 1];
      final (bx, bz) = way[i];
      final l = _apart(ax, az, bx, bz);
      if (s <= l || i == way.length - 1) {
        final k = math.min(1.0, s / l);
        final off = math.sin(s * 1.5) * 0.28;
        return (
          ax + (bx - ax) * k - (bz - az) / l * off,
          az + (bz - az) * k + (bx - ax) / l * off,
        );
      }
      s -= l;
    }
    return way.last;
  }

  void _put() {
    final (px, pz) = _at(_s);
    x = px;
    z = pz;
    final (nx, nz) = _at(math.min(_length, _s + 0.2));
    if (_apart(x, z, nx, nz) > 0.05) facing = math.atan2(nx - x, nz - z);
    y = solids.floorBelow(x, z, 1.2)?.y ?? 0;
  }

  void advance(double dt, void Function(String what) tell) {
    time += dt;
    for (final l in loose) {
      final was = l.vy;
      l.advance(dt, (solids.floorBelow(l.x, l.z, l.y + 0.5)?.y ?? 0) + 0.02);
      if (was < -2 && l.vy > 0) tell('smash');
    }
    if (fall case final Tumble f) {
      f.advance(dt);
      x = f.x;
      z = f.z;
      y = solids.floorBelow(x, z, y + 0.6)?.y ?? y;
      if (f.done) fall = null;
      return;
    }
    if (!walks) return;
    final was = _s;
    // (Quicker and slower as the stack tips.)
    _s += speed * (1 + 0.35 * math.sin(time * 2.1)) * dt;
    if ((was / 0.5).floor() != (_s / 0.5).floor()) tell('step');
    _put();
  }

  /// Run into from ([fromX], [fromZ]): down he goes, and they fly.
  void knock(double fromX, double fromZ) {
    if (upset) return;
    upset = true;
    fall = Tumble(moves, solids, x, y, z, fromX, fromZ);
    final sn = math.sin(facing), cs = math.cos(facing);
    for (final (h, side, up) in const [(0.95, 1.0, 2.2), (1.25, -1.0, 3.2)]) {
      loose.add(
        Loose(
          x + sn * 0.35,
          y + h,
          z + cs * 0.35,
          cs * side * 1.3 + sn * 0.5,
          up,
          -sn * side * 1.3 + cs * 0.5,
          facing,
        ),
      );
    }
    facing = fall!.facing;
  }
}
