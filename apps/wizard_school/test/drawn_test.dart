// What moves is drawn where it is solid, always, and never goes into the
// ground or a wall.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/scene/place_view.dart';
import 'package:wizard_school/src/sim/hero.dart';
import 'package:wizard_school/src/sim/moving.dart';
import 'package:wizard_school/src/sim/workings.dart';

import 'support/files.dart';

/// The box round what is drawn of [name] and all in it.
(Vector3, Vector3) drawn(Node root, String name) {
  final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
  void go(Node n, Matrix4 m, bool on) {
    final at = m * n.local as Matrix4;
    on = on || n.name == name;
    if (on && n.mesh != null && !n.name.endsWith('_shadow')) {
      final q = n.mesh!.positions;
      for (var k = 0; k + 2 < q.length; k += 3) {
        final p = at.transformed3(Vector3(q[k], q[k + 1], q[k + 2]));
        Vector3.min(lo, p, lo);
        Vector3.max(hi, p, hi);
      }
    }
    for (final c in n.children) {
      go(c, at, on);
    }
  }

  go(root, Matrix4.identity(), false);
  return (lo, hi);
}

/// The box round what is solid of it.
(Vector3, Vector3) solid(MovingBox b) {
  final c = math.cos(b.turn).abs(), s = math.sin(b.turn).abs();
  final x = b.round ? b.halfX : b.halfX * c + b.halfZ * s;
  final z = b.round ? b.halfX : b.halfX * s + b.halfZ * c;
  return (
    Vector3(b.x - x, b.bottom, b.z - z),
    Vector3(b.x + x, b.top, b.z + z),
  );
}

void main() {
  if (!haveExports) return;
  late PlaceView v;
  late Workings w;
  late Hero h;
  setUp(() async {
    v = await PlaceView.load(exportFile('yard.glb').readAsBytesSync());
    w = workingsOf(v.data);
    h = Hero(v.data.solids)..placeAt(12, 16);
  });

  void same(String name, MovingBox b, String when) {
    final (lo, hi) = drawn(v.root, name);
    final (from, to) = solid(b);
    for (final (a, c) in [(lo, from), (hi, to)]) {
      expect(a.x, closeTo(c.x, 0.13), reason: '$name $when: x');
      // (A dish or a frame may hang under what is stood on.)
      final under = identical(a, lo) ? 0.35 : 0.13;
      expect(a.y, closeTo(c.y, under), reason: '$name $when: height');
      expect(a.z, closeTo(c.z, 0.13), reason: '$name $when: z');
    }
  }

  /// Not in anything that stands still.
  void clear(String name, MovingBox b, String when) {
    for (final u in const [-0.95, 0.0, 0.95]) {
      for (final t in const [-0.95, 0.0, 0.95]) {
        final c = math.cos(b.turn), s = math.sin(b.turn);
        final lx = u * b.halfX * (b.round ? 0.7 : 1);
        final lz = t * (b.round ? b.halfX * 0.7 : b.halfZ);
        final x = b.x + lx * c + lz * s, z = b.z - lx * s + lz * c;
        final f = v.data.solids.floorBelow(x, z, 50);
        // (The highest thing here is it, or lies below it.)
        expect(
          f == null || f.y <= b.top + 0.02 && (f.on == b || f.y <= b.bottom),
          true,
          reason: '$name $when: in the ground at $x, $z (${f?.y})',
        );
      }
    }
  }

  test('every platform left alone, for two of its rounds', () {
    for (var i = 0; i < 120 * 28; i++) {
      w.advance(Hero.step, h, const HeroWish());
      if (i % 20 != 0) continue;
      v.show();
      for (final p in v.data.platforms) {
        same(p.node, p.box, 'at ${i / 120} s');
        clear(p.node, p.box, 'at ${i / 120} s');
      }
    }
  });

  test('every platform stood on: sinking, shaking, falling, back again', () {
    for (final p in v.data.platforms) {
      for (var i = 0; i < 120 * 7; i++) {
        if (i < 120 * 2 && !p.box.gone) {
          h
            ..placeAt(p.box.x, p.box.z)
            ..on = p.box;
        } else if (i == 120 * 2) {
          h.placeAt(12, 16);
        }
        w.advance(Hero.step, h, const HeroWish());
        if (i % 10 != 0) continue;
        v.show();
        if (p.now.shown) same(p.node, p.box, 'ridden, at ${i / 120} s');
        if (!p.box.gone) clear(p.node, p.box, 'ridden, at ${i / 120} s');
        expect(!p.box.gone && !p.now.shown, false, reason: 'unseen but solid');
      }
    }
  });

  test('crates pushed about, plates and gates', () {
    for (final m in v.data.movers) {
      if (m.object == 'dwPushCrate') m.box.x += 1.5;
    }
    for (final g in w.gates) {
      g.held = true;
    }
    for (var i = 0; i < 240; i++) {
      w.advance(Hero.step, h, const HeroWish());
    }
    v.show();
    for (final m in v.data.movers) {
      same(m.node, m.box, 'moved');
    }
    // And back.
    w.reset();
    v.show();
    for (final m in v.data.movers) {
      same(m.node, m.box, 'after a restart');
    }
  });
}
