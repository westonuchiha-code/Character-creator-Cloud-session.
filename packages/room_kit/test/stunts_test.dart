// Ramps and road blocks (lib/src/stunt_props.dart): every one in every
// state builds, stands on the ground and draws in order; the road blocks'
// chunks are catalogue objects that together make the whole thing; and
// each ramp's jump data matches its model.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'flush_subjects.dart';

const _ramps = ['rpPlank', 'rpDirt', 'rpSteel', 'rpRoadEnd'];
const _blocks = ['cbBarrier', 'cbHoarding', 'cbCrates'];

/// The world-space bounds of what [n] shows.
(Vector3, Vector3) _bounds(Node n) {
  final lo = Vector3(1e9, 1e9, 1e9), hi = Vector3(-1e9, -1e9, -1e9);
  void walk(Node n, Matrix4 m) {
    if (!n.visible) return;
    final w = m * n.local;
    final mesh = n.mesh;
    if (mesh != null) {
      final ps = mesh.positions;
      for (var i = 0; i < ps.length; i += 3) {
        final p = w.transform3(Vector3(ps[i], ps[i + 1], ps[i + 2]));
        lo.setValues(
          math.min(lo.x, p.x),
          math.min(lo.y, p.y),
          math.min(lo.z, p.z),
        );
        hi.setValues(
          math.max(hi.x, p.x),
          math.max(hi.y, p.y),
          math.max(hi.z, p.z),
        );
      }
    }
    for (final c in n.children) {
      walk(c, w);
    }
  }

  walk(n, Matrix4.identity());
  return (lo, hi);
}

void main() {
  test('the ramps and road blocks are in the catalogue with states, '
      'colourways and chunks', () {
    for (final id in [..._ramps, ..._blocks]) {
      final t = roomObjectType(id);
      expect(t, isNotNull, reason: id);
      expect(streetSlots[id], isNotEmpty, reason: id);
    }
    for (final id in _ramps) {
      expect(rampSpecOf(id), isNotNull, reason: id);
    }
    for (final id in _blocks) {
      final t = roomObjectType(id)!;
      expect(t.tags.stateList, ['intact', 'damaged', 'broken'], reason: id);
      final b = t.tags.breaks!;
      expect(b.stages.map((s) => s.state), ['damaged', 'broken']);
      expect(b.pieces, isNotEmpty, reason: id);
      for (final p in b.pieces) {
        final o = roomObjectType(p.object);
        expect(o, isNotNull, reason: '$id chunk ${p.object}');
        expect(o!.tags.breaks?.kind, 'knocks');
        expect(p.centre, isNotNull);
        for (final s in p.goneIn) {
          expect(t.tags.stateList, contains(s));
        }
      }
      // (Broken leaves less standing than damaged, damaged less than
      // whole: more chunks are gone.)
      int left(String s) => b.pieces.where((p) => !p.goneIn.contains(s)).length;
      expect(left('damaged'), lessThan(left('intact')), reason: id);
      expect(left('broken'), lessThan(left('damaged')), reason: id);
    }
    expect(roomObjectType('rpPlank')!.tags.stateList, [
      'intact',
      'cracked',
      'broken',
    ]);
    expect(roomObjectType('rpSteel')!.tags.stateList, ['intact', 'bent']);
  });

  test('every one in every state stands on the ground and fits its '
      'footprint', () {
    for (final id in [..._ramps, ..._blocks]) {
      final t = roomObjectType(id)!;
      for (final s in t.tags.stateList ?? const <String?>[null]) {
        final n = objectNode(t, value: s);
        final (lo, hi) = _bounds(n);
        expect(lo.y, closeTo(0, 0.03), reason: '$id $s on the ground');
        expect(
          hi.x - lo.x,
          lessThan(t.w * RoomDesign.cell + 0.3),
          reason: '$id $s wide',
        );
        expect(
          hi.z - lo.z,
          lessThan(t.d * RoomDesign.cell + 0.6),
          reason: '$id $s deep',
        );
        expect(hi.y, lessThan(t.height + 0.05), reason: '$id $s height');
      }
    }
    // Each loose chunk stands on the ground on its own.
    for (final t in stuntObjects) {
      if (_ramps.contains(t.id) || _blocks.contains(t.id)) continue;
      final (lo, _) = _bounds(objectNode(t));
      expect(lo.y, closeTo(0, 0.03), reason: '${t.id} on the ground');
    }
  });

  test('each ramp\'s lip is where its jump data says', () {
    for (final id in _ramps) {
      final t = roomObjectType(id)!;
      final r = rampSpecOf(id)!;
      final (lo, hi) = _bounds(objectNode(t, value: t.tags.startValue));
      expect(hi.y, closeTo(r.lip, 0.2), reason: '$id lip height');
      expect(r.lipZ, lessThanOrEqualTo(hi.z + 0.01), reason: '$id lip');
      expect(r.lipZ, greaterThan(lo.z), reason: '$id lip');
      expect(r.angle, inInclusiveRange(5, 40), reason: '$id angle');
      expect(r.width, greaterThan(1.5), reason: '$id: a car fits');
    }
  });

  test('every one in every state draws in order', () {
    final bad = <String>[];
    for (final t in stuntObjects) {
      for (final s in t.tags.stateList ?? const <String?>[null]) {
        final n = objectNode(t, value: s);
        final r = checkSubject(
          FlushSubject('obj:${t.id}:$s', flushScene()..root.add(n), n),
        );
        if (r.per10k > 5 || r.coplanar * 1e4 > 0.5) bad.add('$r');
      }
    }
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
