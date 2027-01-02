import 'dart:convert';
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

// A file as vfx_kit writes it (spotted_marks.json), cut down to two marks.
const _file = '''
{"format":"spotted-marks/1","marks":[
 {"name":"a","kind":"spotted","seconds":0.8,"colour":"#FFC8FF2A",
  "suits":{"who":["warden","rival"],"time":["day","night"],"mood":[]},
  "parts":[
   {"effect":"mark_a","where":"head","at":0,"until":0.8,"tint":"#FFFFFFFF",
    "above":0.1,"tracks":{"size":[[0,0.5],[0.1,1.5],[0.2,1]],
     "tilt":[[0,0],[0.4,90]],"rise":[[0,0],[0.2,0.3]],"slide":[[0,0.5]]}},
   {"effect":"ring_a","where":"ground","at":0.1,"until":0.5,
    "tint":"#FF102030","above":0.03,"tracks":{"size":[[0,2]],
     "tilt":[[0,0]],"rise":[[0,0]],"slide":[[0,0]]}}],
  "person":{"tracks":{"hop":[[0,0],[0.1,0.2],[0.2,0]],"lean":[[0,0],[0.1,9],[0.2,0]]}},
  "picture":{"freeze":[[0.1,0.05]],
   "tracks":{"zoom":[[0,1],[0.1,0.9],[0.2,1]],"jolt":[[0,0],[0.1,2],[0.2,0]]}}},
 {"name":"b","kind":"lost","seconds":1,"colour":"#FF000000",
  "suits":{"who":["rival"],"time":["night"],"mood":[]},
  "parts":[],"person":{"tracks":{"hop":[[0,0]],"lean":[[0,0]]}},
  "picture":{"freeze":[],"tracks":{"zoom":[[0,1]],"jolt":[[0,0]]}}},
 {"name":"c","kind":"spotted","seconds":0.5,"colour":"#FF000000",
  "suits":{"who":["rival","warden"],"time":["day"],"mood":[]},
  "parts":[],"person":{"tracks":{"hop":[[0,0]],"lean":[[0,0]]}},
  "picture":{"freeze":[],"tracks":{"zoom":[[0,1]],"jolt":[[0,0]]}}}]}
''';

void main() {
  final file = jsonDecode(_file) as Map<String, Object?>;

  test('a mark is played from the file alone', () {
    final p = SpottedMarkPlayer(file, 'a');
    expect(p.seconds, 0.8);
    expect(p.kind, 'spotted');
    expect(p.colour, 0xFFC8FF2A);
    expect(p.effects, {'mark_a', 'ring_a'});
    final feet = Vector3(2, 1, 3);

    var now = p.at(0, feet: feet, height: 1.7);
    expect(now.over, false);
    expect(now.cues.single.effect, 'mark_a');
    expect(now.cues.single.size, 0.5);
    expect(now.cues.single.position.y, closeTo(1 + 1.7 + 0.1, 1e-9));
    expect(now.cues.single.position.x, 2);
    expect((now.hop, now.zoom, now.frozen), (0.0, 1.0, false));

    // At its height: the ring is there, they are off the ground, leaning,
    // the picture is held and the camera nudged.
    now = p.at(0.1, feet: feet, height: 1.7, right: Vector3(1, 0, 0));
    expect([for (final c in now.cues) c.effect], ['mark_a', 'ring_a']);
    final [mark, ring] = now.cues;
    expect(mark.size, closeTo(1.5, 1e-9));
    expect(mark.position.x, closeTo(2.5, 1e-9));
    expect(mark.position.y, closeTo(1 + 1.7 + 0.2 + 0.1 + 0.15, 1e-9));
    expect(mark.tilt, closeTo(math.pi / 8, 1e-9));
    expect(mark.frame(16, 20), 2);
    expect(ring.ground, true);
    expect(ring.position, Vector3(2, 1.03, 3));
    expect(ring.tint, 0xFF102030);
    expect(ring.seconds, 0);
    expect(now.hop, closeTo(0.2, 1e-9));
    expect(now.lean, closeTo(9 * math.pi / 180, 1e-9));
    expect(now.zoom, closeTo(0.9, 1e-9));
    expect(now.frozen, true);
    expect(now.joltYaw.abs(), lessThanOrEqualTo(2 * math.pi / 180));
    expect(now.joltYaw, isNot(0));

    now = p.at(0.6, feet: feet, height: 1.7);
    expect(now.cues.single.effect, 'mark_a');
    expect(now.cues.single.frame(8, 20), 7);
    expect((now.hop, now.lean, now.zoom, now.frozen), (0.0, 0.0, 1.0, false));

    // Over: nothing to draw and all as it was.
    now = p.at(0.8, feet: feet, height: 1.7);
    expect(now.over, true);
    expect(now.cues, isEmpty);
    expect((now.hop, now.lean, now.zoom), (0.0, 0.0, 1.0));
    expect((now.joltYaw, now.joltPitch, now.frozen), (0.0, 0.0, false));
  });

  test('corners: over a head turned about its middle, flat on the ground', () {
    final p = SpottedMarkPlayer(file, 'a');
    final now = p.at(0.4, feet: Vector3.zero(), height: 2);
    final right = Vector3(1, 0, 0), up = Vector3(0, 1, 0);
    final mark = now.cues.first;
    // (Turned a quarter: its top left is now at its bottom left.)
    final c = mark.corners(right, up, billboardMetres: 1);
    final mid = mark.position + up * 0.5;
    expect((c[0] - mid).x, closeTo(-0.5, 1e-9));
    expect((c[0] - mid).y, closeTo(-0.5, 1e-9));
    final ring = now.cues.last;
    final g = ring.corners(right, up, billboardMetres: 1.5);
    expect(g.every((v) => v.y == 0.03), true);
    expect(g[1].x - g[0].x, closeTo(3, 1e-9));
    expect(g[3].z - g[0].z, closeTo(3, 1e-9));
  });

  test('the marks that suit, the one that suits best first', () {
    expect(SpottedMarkPlayer.suiting(file), ['a', 'c']);
    expect(SpottedMarkPlayer.suiting(file, who: 'rival'), ['c', 'a']);
    expect(SpottedMarkPlayer.suiting(file, who: 'warden'), ['a', 'c']);
    expect(SpottedMarkPlayer.suiting(file, time: 'night'), ['a']);
    expect(SpottedMarkPlayer.suiting(file, kind: 'lost', who: 'rival'), ['b']);
    expect(SpottedMarkPlayer.suiting(file, who: 'gymLeader'), isEmpty);
    expect(SpottedMarkPlayer.suiting(file, kind: null), ['a', 'b', 'c']);
  });
}
