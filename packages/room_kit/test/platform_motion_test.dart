// How moving platforms move (lib/src/platform_motion.dart): each kind's
// way, times, warnings and riders; numbers there and back through JSON.
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/src/platform_motion.dart';

double len(PlatformPoint a) =>
    math.sqrt(a.$1 * a.$1 + a.$2 * a.$2 + a.$3 * a.$3);
PlatformPoint less(PlatformPoint a, PlatformPoint b) =>
    (a.$1 - b.$1, a.$2 - b.$2, a.$3 - b.$3);

void main() {
  const dt = 1 / 60;

  /// [m] run for [seconds]: every moment's answer.
  List<PlatformNow> run(
    PlatformMotion m,
    double seconds, {
    bool Function(double t)? ridden,
    bool Function(double t)? on,
  }) {
    final s = PlatformState(m);
    return [
      for (var i = 0; i < (seconds / dt).round(); i++)
        () {
          if (on != null) s.on = on(i * dt);
          return platformAt(m, s, dt, ridden?.call(i * dt) ?? false);
        }(),
    ];
  }

  test('every kind comes back from JSON the same', () {
    for (final k in PlatformKind.values) {
      final m = PlatformMotion.of(k).copyWith(phase: 0.25).tidied();
      final back = PlatformMotion.fromJson(jsonDecode(jsonEncode(m.toJson())));
      expect(
        back?.toJson(),
        PlatformMotion.of(k).copyWith(phase: k.clock ? 0.25 : 0).toJson(),
        reason: k.name,
      );
    }
    expect(PlatformMotion.fromJson({'kind': 'dance'}), isNull);
    expect(PlatformMotion.fromJson(null), isNull);
  });

  test('moved adds up to where it is, and nothing jumps but a fall', () {
    for (final k in PlatformKind.values) {
      final m = PlatformMotion.of(k);
      final all = run(m, 20, ridden: (t) => t % 7 < 3, on: (t) => t % 9 < 6);
      var sum = all.first.offset;
      for (final (i, n) in all.indexed.skip(1)) {
        sum = (sum.$1 + n.moved.$1, sum.$2 + n.moved.$2, sum.$3 + n.moved.$3);
        expect(len(less(sum, n.offset)), lessThan(1e-6), reason: k.name);
        // (A crumbled one is put back while it cannot be seen.)
        if (n.solid && all[i - 1].solid && !n.falling) {
          expect(len(n.moved), lessThan(0.4), reason: '${k.name} at $i');
        }
      }
    }
  });

  test('clock kinds go round in their loop, phase added', () {
    for (final k in PlatformKind.values.where((k) => k.clock)) {
      final m = PlatformMotion.of(k), loop = m.loop;
      expect(loop, greaterThan(1), reason: k.name);
      PlatformNow at(PlatformMotion m, double t) =>
          platformAt(m, PlatformState(m), t, false);
      for (final t in [0.0, 0.3, 1.1, 2.7]) {
        final a = at(m, t).offset, b = at(m, t + loop).offset;
        expect(len(less(a, b)), lessThan(1e-6), reason: k.name);
        final c = at(m.copyWith(phase: 0.5), t).offset;
        final d = at(m, t + loop / 2).offset;
        expect(len(less(c, d)), lessThan(1e-6), reason: '${k.name} phase');
      }
    }
  });

  test('its way holds every place it is', () {
    for (final k in PlatformKind.values) {
      final m = PlatformMotion.of(k);
      final way = m.way;
      for (final n in run(m, 15, ridden: (t) => t < 9, on: (t) => t < 12)) {
        var near = double.infinity;
        for (var i = 0; i < way.length; i++) {
          if (i == way.length - 1 && !m.closed && way.length > 1) break;
          final a = way[i], b = way[(i + 1) % way.length];
          final ab = less(b, a), p = less(n.offset, a);
          final l2 = len(ab) * len(ab);
          final f = l2 == 0
              ? 0.0
              : ((p.$1 * ab.$1 + p.$2 * ab.$2 + p.$3 * ab.$3) / l2).clamp(
                  0.0,
                  1.0,
                );
          near = math.min(
            near,
            len(less(p, (ab.$1 * f, ab.$2 * f, ab.$3 * f))),
          );
        }
        expect(near, lessThan(0.02), reason: k.name);
      }
    }
  });

  test('glide waits at both ends and never passes its speed by much', () {
    final m = PlatformMotion.of(PlatformKind.glide);
    final all = run(m, m.loop);
    expect(all[(1.4 / dt).round()].offset, (0, 0, 0));
    expect(all[(3.0 / dt).round()].offset.$1, closeTo(3, 1e-6));
    // (Eased: half as fast again in the middle.)
    for (final n in all) {
      expect(len(n.moved) / dt, lessThan(m.speed * 1.51));
    }
  });

  test('ride goes with a rider, waits, comes back', () {
    final m = PlatformMotion.of(PlatformKind.ride);
    final all = run(m, 6, ridden: (t) => t > 1 && t < 3);
    expect(all[50].offset, (0, 0, 0));
    expect(all[(2.5 / dt).round()].offset.$1, 3);
    expect(all[(3.8 / dt).round()].offset.$1, 3);
    expect(all.last.offset, (0, 0, 0));
  });

  test('sink goes down ridden, comes up slower', () {
    final m = PlatformMotion.of(PlatformKind.sink);
    final all = run(m, 8, ridden: (t) => t < 3);
    expect(all[59].offset.$2, closeTo(-1.8, 0.01));
    expect(all[179].offset.$2, -3.75);
    expect(all[239].offset.$2, closeTo(-3.75 + 1.08, 0.02));
    expect(all.last.offset.$2, 0);
  });

  test('crumble shakes, falls, is gone and comes back', () {
    final m = PlatformMotion.of(PlatformKind.crumble);
    final all = run(m, 6, ridden: (t) => t < 0.8);
    final shaking = all.where((n) => len((n.shake.$1, n.shake.$2, 0)) > 0);
    expect(shaking.length * dt, closeTo(0.7, 0.05));
    expect(shaking.every((n) => n.solid && n.offset.$2 == 0), isTrue);
    expect(all.where((n) => n.falling && n.solid), isEmpty);
    expect(all.where((n) => !n.shown).length * dt, closeTo(3, 0.05));
    expect(all.last.solid && all.last.shown, isTrue);
  });

  test('spring throws once a step on, then rests', () {
    final m = PlatformMotion.of(PlatformKind.spring);
    final all = run(m, 1, ridden: (t) => true);
    final thrown = [
      for (final (i, n) in all.indexed)
        if (n.launch > 0) i * dt,
    ];
    expect(thrown.first, 0);
    expect(thrown[1], closeTo(PlatformMotion.springRest, 0.03));
    expect(all.first.launch, 4);
    expect(all.first.squash, 1);
  });

  test('swing keeps its chains as long all the way', () {
    final m = PlatformMotion.of(PlatformKind.swing);
    for (final n in run(m, 4)) {
      final (x, y, z) = n.offset;
      expect(len((x, y - m.hang, z)), closeTo(m.hang, 1e-9));
      expect(x, closeTo(m.hang * math.sin(n.chain), 1e-9));
    }
  });

  test('blink flickers before it goes', () {
    final m = PlatformMotion.of(PlatformKind.blink);
    final all = run(m, m.loop);
    expect(all.where((n) => !n.solid).length * dt, closeTo(1.5, 0.03));
    for (final (i, n) in all.indexed) {
      final t = (i + 1) * dt;
      if (n.solid && !n.shown) {
        expect(t, greaterThan(m.hold - PlatformMotion.blinkWarn - dt));
      }
    }
  });

  test('crush shakes, slams, sits, winds up', () {
    final m = PlatformMotion.of(PlatformKind.crush);
    final all = run(m, m.loop);
    final shaking = all.where((n) => n.shake != (0.0, 0.0)).length * dt;
    expect(shaking, closeTo(PlatformMotion.crushWarn, 0.05));
    expect(all.map((n) => n.offset.$2).reduce(math.min), -4.5);
    expect(all.last.offset.$2, closeTo(0, 0.05));
    expect(all.where((n) => n.falling), isNotEmpty);
  });

  test('drop hangs up until it is switched on, and is wound up again', () {
    final m = PlatformMotion.of(PlatformKind.drop);
    final all = run(m, 8, on: (t) => t > 1 && t < 4);
    expect(all.first.offset.$2, 2.5);
    expect(all[(2 / dt).round()].offset, (0, 0, 0));
    expect(all[(2 / dt).round()].solid, isTrue);
    expect(all.where((n) => n.falling && n.solid), isEmpty);
    expect(all.last.offset.$2, 2.5);
  });

  test('turn goes round its axis, stops where told, and never jumps', () {
    for (final (stops, spin, about) in const [
      (0, 0.7854, (0.0, 0.0, 0.0)),
      (4, -1.2, (0.0, 0.0, 0.0)),
      (3, 1.2, (1.5, 0.0, -0.5)),
    ]) {
      final m = PlatformMotion.of(PlatformKind.turn)
          .copyWith(stops: stops, spin: spin, about: about)
          .tidied();
      final all = run(m, m.loop * 2);
      var sum = all.first.turn;
      final waits = <double>{};
      for (final n in all.skip(1)) {
        sum += n.turned;
        expect(math.cos(sum), closeTo(math.cos(n.turn), 1e-6));
        expect(math.sin(sum), closeTo(math.sin(n.turn), 1e-6));
        expect(n.turned.abs() / dt, lessThan(spin.abs() * 1.51));
        // (Its axis stays where it is.)
        expect(len(less(n.offset, about)), closeTo(len(about), 1e-6));
        if (n.turned == 0) waits.add((n.turn * 1000).round() / 1000);
      }
      expect(sum.abs(), closeTo(4 * math.pi, 0.1), reason: '$stops stops');
      expect(sum.sign, spin.sign);
      expect(waits.length, greaterThanOrEqualTo(stops), reason: '$waits');
    }
  });

  test('whoever stands on it anywhere stays on the same spot of it', () {
    for (final k in PlatformKind.values) {
      final m = PlatformMotion.of(k).copyWith(about: (0.5, 0, 0.25));
      final all = run(m, 20, ridden: (t) => t % 7 < 3, on: (t) => t % 9 < 6);
      const spot = (0.7, 0.0, -1.2);
      PlatformPoint stood(PlatformNow n) {
        final c = math.cos(n.turn), s = math.sin(n.turn);
        return (
          n.offset.$1 + spot.$1 * c + spot.$3 * s,
          n.offset.$2,
          n.offset.$3 - spot.$1 * s + spot.$3 * c,
        );
      }

      var at = stood(all.first);
      for (final n in all.skip(1)) {
        at = n.carry(at);
        expect(len(less(at, stood(n))), lessThan(1e-6), reason: k.name);
      }
    }
  });

  test('switched off it stands still', () {
    for (final k in PlatformKind.values.where((k) => k.clock)) {
      final m = PlatformMotion.of(k);
      final all = run(m, 4, on: (t) => t < 1.9);
      expect(all.last.offset, all[(2 / dt).round()].offset, reason: k.name);
    }
  });
}
