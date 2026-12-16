import 'dart:math' as math;

import 'package:battle_test/src/director.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// The demo's places, standing still.
class _Field implements FieldView {
  final at = <String, Vector3>{
    'juno': Vector3(-2, 0, 3.3),
    'kei': Vector3(0, 0, 3.8),
    'bo': Vector3(2, 0, 3.4),
    'grunt': Vector3(-2.6, 0, -2.6),
    'spider': Vector3(0, 0, -3.6),
    'bat': Vector3(2.9, 0, -2.4),
  };
  @override
  Vector3 positionOf(String id) => at[id]!;
  @override
  double heightOf(String id) => 1.6;
  @override
  double middleOf(String id) => 1.0;
  @override
  double reachOf(String id) => 0.35;
  @override
  List<String> get party => ['juno', 'kei', 'bo'];
  @override
  List<String> get enemies => ['grunt', 'spider', 'bat'];
}

/// Where [p] is ahead of [cam]: (right, up) as a share of the half view,
/// and whether it is in front at all.
(double, double, bool) _onScreen(Camera cam, Vector3 p) {
  final v = cam.view.transformed3(p);
  final f = 1 / math.tan(cam.fov * math.pi / 360);
  if (v.z >= 0) return (0, 0, false);
  return (v.x / -v.z * f, v.y / -v.z * f, true);
}

void main() {
  test('each beat picks one of its own shots, never the last one again', () {
    final rng = math.Random(3);
    for (final beat in Beat.values) {
      ShotKind? last;
      for (var i = 0; i < 200; i++) {
        final k = pickShot(beat, rng, last);
        expect(shotsFor[beat], contains(k));
        if (shotsFor[beat]!.length > 1) expect(k, isNot(last));
        last = k;
      }
    }
  });

  test('every shot of a beat gets used (variety)', () {
    final rng = math.Random(9);
    for (final beat in Beat.values) {
      final used = <ShotKind>{};
      ShotKind? last;
      for (var i = 0; i < 200; i++) {
        last = pickShot(beat, rng, last);
        used.add(last);
      }
      expect(used, shotsFor[beat]!.toSet(), reason: beat.name);
    }
  });

  test('the shots fit the beats: close on the actor, then on the hit', () {
    expect(shotsFor[Beat.menu], [ShotKind.command]);
    expect(shotsFor[Beat.start]!.first, ShotKind.actorClose);
    expect(shotsFor[Beat.impact]!.first, ShotKind.impact);
    expect(shotsFor[Beat.cast], contains(ShotKind.actorClose));
    expect(shotsFor[Beat.after], containsAll([ShotKind.orbit, ShotKind.pan]));
  });

  test('a close-up frames its fighter near the middle, a hit its target', () {
    final field = _Field();
    final d = Director(field);
    for (final side in [-1.0, 1.0]) {
      d.show(
        Shot(ShotKind.actorClose, actor: 'kei', target: 'spider', side: side),
      );
      d.update(1);
      final (x, y, ahead) = _onScreen(d.camera, Vector3(0, 1.2, 3.8));
      expect(ahead, isTrue);
      expect(x.abs(), lessThan(0.3));
      expect(y.abs(), lessThan(0.4));
      d.show(Shot(ShotKind.impact, actor: 'kei', target: 'spider', side: side));
      d.update(0.5);
      final (ix, _, iAhead) = _onScreen(d.camera, Vector3(0, 1.0, -3.6));
      expect(iAhead, isTrue);
      expect(ix.abs(), lessThan(0.3));
    }
  });

  test('the menu shot looks over the shoulder at the enemies', () {
    final field = _Field();
    final d = Director(field)
      ..show(Shot(ShotKind.command, actor: 'juno', side: -1));
    d.update(1);
    // Behind Juno (further from the enemies than she is)...
    expect(d.camera.position.z, greaterThan(3.3));
    // ...and the enemies in view.
    for (final id in field.enemies) {
      final (x, y, ahead) = _onScreen(d.camera, field.positionOf(id));
      expect(ahead, isTrue, reason: id);
      expect(x.abs(), lessThan(1.6), reason: id);
      expect(y.abs(), lessThan(1), reason: id);
    }
  });

  test('the camera never stands still, and the circle goes round', () {
    final field = _Field();
    final d = Director(field);
    for (final kind in ShotKind.values) {
      d.show(Shot(kind, actor: 'kei', target: 'spider', duration: 2));
      d.update(0.05);
      final a = d.camera.position.clone();
      final yaw = d.camera.yaw;
      d.update(0.5);
      final moved =
          (d.camera.position - a).length > 1e-3 ||
          (d.camera.yaw - yaw).abs() > 1e-3;
      expect(moved, isTrue, reason: kind.name);
    }
    // The orbit turns a good way round the field in its time.
    d.show(Shot(ShotKind.orbit, duration: 3));
    d.update(0.01);
    final p0 = d.camera.position.clone()..y = 0;
    d.update(3);
    final p1 = d.camera.position.clone()..y = 0;
    expect(p0.angleTo(p1), greaterThan(0.6));
  });

  test('a blend goes smoothly from one shot to the next', () {
    final field = _Field();
    final d = Director(field)..show(Shot(ShotKind.wide, duration: 3));
    d.update(1);
    final before = d.camera.position.clone();
    d.show(Shot(ShotKind.command, actor: 'kei'), blend: 0.6);
    d.update(1 / 60);
    // Barely moved after one frame of the blend; there by its end.
    expect((d.camera.position - before).length, lessThan(0.5));
    d.update(0.7);
    final want = d.pose(d.shot!, 0.7 + 1 / 60).eye;
    expect((d.camera.position - want).length, lessThan(0.05));
  });

  test('a shot turns to the side with nothing in the way', () {
    final field = _Field();
    final d = Director(field);
    for (final kind in Director.sided) {
      for (final side in [-1.0, 1.0]) {
        final s = Shot(kind, actor: 'juno', target: 'grunt', side: side);
        final picked = d.clearSide(s);
        final mirror = Shot(
          kind,
          actor: 'juno',
          target: 'grunt',
          side: -picked.side,
        );
        expect(
          d.blockage(picked),
          lessThanOrEqualTo(d.blockage(mirror) + 0.05),
          reason: kind.name,
        );
      }
    }
  });
}
