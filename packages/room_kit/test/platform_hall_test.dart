/// The ready-made Platform hall can be crossed by jumping: the numbers of
/// a platform game's girl (1.9 m high, 5.6 m far on the level, a ledge
/// grabbed 3.4 m up).
library;

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const high = 1.9, far = 5.6;

/// How far a jump goes that lands [up] metres higher (or lower).
double reach(double up) =>
    up > high ? 0 : far * (1 + math.sqrt(1 - up / high)) / 2;

/// A platform of the hall as it moves by itself.
class Mover {
  Mover(PlacedObject o, RoomDesign d)
    : p = o.platform!,
      m = platformMotionIn(d, o)! {
    final (x, y, z, a) = objectPlacement(d, o);
    at = (x, y, z);
    turn = a;
    state = PlatformState(m);
    now = platformAt(m, state, 0, false);
  }
  final RoomPlatform p;
  final PlatformMotion m;
  late final PlatformPoint at;
  late final double turn;
  late final PlatformState state;
  late PlatformNow now;

  void step(double dt) => now = platformAt(m, state, dt, false);

  double get top => at.$2 + p.top + now.offset.$2;

  /// Points round its edge.
  List<(double, double)> get edge {
    final (w, _, l) = p.size;
    final c = math.cos(turn), s = math.sin(turn);
    final cc = math.cos(turn + now.turn), ss = math.sin(turn + now.turn);
    final ox = at.$1 + now.offset.$1 * c + now.offset.$3 * s;
    final oz = at.$3 - now.offset.$1 * s + now.offset.$3 * c;
    return [
      for (var i = 0; i < 48; i++)
        () {
          final a = i / 24 * math.pi;
          var x = math.sin(a), z = math.cos(a);
          if (p.round) {
            x *= w / 2;
            z *= l / 2;
          } else {
            final k = math.max(x.abs(), z.abs());
            x *= w / 2 / k;
            z *= l / 2 / k;
          }
          return (ox + x * cc + z * ss, oz - x * ss + z * cc);
        }(),
    ];
  }

  double gapTo(Mover b) {
    var least = double.infinity;
    final to = b.edge;
    for (final (x, z) in edge) {
      for (final (u, v) in to) {
        least = math.min(least, (x - u) * (x - u) + (z - v) * (z - v));
      }
    }
    return math.sqrt(least);
  }
}

void main() {
  final d = platformHallSample;
  final all = [
    for (final o in d.objects)
      if (o.platform != null) o.id,
  ];
  // (Half a minute of the hall, a twentieth of a second at a time.)
  const steps = 600, dt = 0.05;

  test('each can be jumped on from the floor', () {
    for (final id in all) {
      final a = Mover(d.object(id)!, d);
      var low = double.infinity;
      for (var i = 0; i < steps; i++) {
        a.step(dt);
        if (a.now.solid) low = math.min(low, a.top);
      }
      // (The bridge waits up high for its lever: its edge is grabbed.)
      expect(low, lessThan(id == 'drop' ? 3.4 : high), reason: id);
    }
  });

  test('round the hall without touching the floor, at any moment', () {
    for (final (from, to) in const [
      ('swing', 'glide'),
      ('path', 'glide'),
      ('glide', 'ride'),
      ('ride', 'drop'),
      ('ride', 'turn'),
      ('turn', 'sink'),
      ('ride', 'sink'),
      ('sink', 'spring'),
      ('spring', 'crumble'),
      ('sink', 'crumble'),
      ('sink', 'circle'),
      ('crumble', 'circle'),
    ]) {
      final a = Mover(d.object(from)!, d), b = Mover(d.object(to)!, d);
      for (var i = 0; i < steps; i++) {
        a.step(dt);
        b.step(dt);
        expect(
          a.gapTo(b),
          lessThan(reach(b.top - a.top)),
          reason: '$from to $to at ${(i * dt).toStringAsFixed(2)} s',
        );
      }
    }
  });

  test('the stones that blink: the next is there while this one is', () {
    for (final (from, to) in const [
      ('blink1', 'blink2'),
      ('blink2', 'blink3'),
    ]) {
      final a = Mover(d.object(from)!, d), b = Mover(d.object(to)!, d);
      var both = 0, most = 0;
      for (var i = 0; i < steps; i++) {
        a.step(dt);
        b.step(dt);
        expect(a.gapTo(b), lessThan(1.1));
        both = a.now.solid && b.now.solid ? both + 1 : 0;
        most = math.max(most, both);
      }
      // (A jump over a metre takes a good half second.)
      expect(most * dt, greaterThan(0.8), reason: '$from and $to');
    }
  });
}
