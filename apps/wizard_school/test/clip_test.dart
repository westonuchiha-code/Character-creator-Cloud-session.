// Nothing of her goes into what is solid, and her head stays in the
// picture, on whole runs both ways.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/game/play_session.dart';
import 'package:wizard_school/src/sim/hero.dart';

import 'support/files.dart';
import 'support/walker.dart';

const joints = [
  'handL', 'handR', 'lowerArmL', 'lowerArmR', 'head', //
  'fingertip_L', 'fingertip_R',
];

/// Looks at her every few steps while [p] plays.
class Look {
  Look(this.s, Player p) {
    p.heard = (_) {
      if (_steps++ % 4 == 0 && s.hero.state != HeroState.fallen) _look();
    };
  }
  final PlaySession s;
  int _steps = 0, seen = 0, out = 0;
  final inside = <String, double>{};

  void _look() {
    seen++;
    final c = s.camera.camera;
    final at = <String, Vector3>{};
    s.girl.root.visit(Matrix4.identity(), (n, w) {
      if (joints.contains(n.name)) at[n.name] = w.transformed3(Vector3.zero());
    });
    // (Not drawn: the camera is too close to see past her.)
    if (at.isEmpty) return;
    for (final MapEntry(key: name, value: p) in at.entries) {
      // (From her middle, as she is drawn.)
      final m = s.girl.root.position;
      final k = s.place.data.solids.clear(m.x, p.y, m.z, p.x, p.y, p.z);
      final deep = (1 - k) * (p - Vector3(m.x, p.y, m.z)).length;
      // (A gateway is a metre wide: jumping in one, her fingers brush it.)
      if (deep < (s.hero.grounded ? 0.06 : 0.14)) continue;
      final what = s.workings.against != null ? 'pushing' : s.hero.state.name;
      final where = '$what $name at ${s.hero.x.round()}, ${s.hero.z.round()}';
      inside[where] = math.max(inside[where] ?? 0, deep);
    }
    // The top of her hair (30 cm over the joint of her head), over the
    // middle of the picture.
    final v = at['head']! + Vector3(0, 0.31, 0) - c.position;
    if (v.length < 1.5) return;
    final up = math.atan2(v.y, math.sqrt(v.x * v.x + v.z * v.z)) - c.pitch;
    if (up > c.fov * math.pi / 360) out++;
  }

  void check() {
    expect(seen, greaterThan(50));
    expect(out, 0, reason: 'her head out of the picture');
    expect(inside, isEmpty);
  }
}

void main() {
  if (!haveExports) return;

  test('through the gate along either post', () async {
    final s = (await loadFromDisk()).$1;
    for (final g in s.workings.gates) {
      g.held = true;
    }
    final p = Player(s)..wait(2);
    final look = Look(s, p);
    for (final side in [-1.0, 1.0]) {
      // (As far over as she fits between the posts.)
      final x = -15.75 + side * 0.14;
      s.hero.placeAt(x, 6.8);
      s.camera.snap(x, 4, 6.8, 0);
      for (var i = 0; i < 500 && s.hero.z < 10; i++) {
        p.step(const HeroWish(z: 0.6));
      }
      expect(s.hero.z, greaterThan(9.9));
    }
    look.check();
  });

  for (final short in [false, true]) {
    test(short ? 'the short way' : 'the long way', () async {
      final s = (await loadFromDisk()).$1;
      final p = Player(s);
      final look = Look(s, p);
      expect(p.overWater(), true);
      expect(short ? p.shortWay() : p.longWay(), true);
      expect(p.toDoor(), true);
      look.check();
    });
  }
}
