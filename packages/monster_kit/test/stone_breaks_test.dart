// What a slime or scorpion made out of stones shows, and where it stands:
// both eyes in sight on every shape, whatever it carries; and every crystal
// and cube in a stone of its own that is broken open, its foot in the rock.
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:monster_kit/src/rock.dart' show rockPieces, RockSeat;
import 'package:monster_kit/src/rock_body.dart' show openedStones, Stone;
import 'package:monster_kit/src/scorpion_crab/stone.dart' show stoneParts;
import 'package:monster_kit/src/slime/build.dart' show stoneHeap;
import 'package:monster_kit/src/slime/stone.dart';

import 'stone_slime_checks.dart';
import 'stone_slime_parts.dart';

/// The corners of each thing in [m] that hangs together.
List<List<Vector3>> _apart(Mesh m) {
  Vector3 at(int i) => Vector3(
    m.positions[i * 3],
    m.positions[i * 3 + 1],
    m.positions[i * 3 + 2],
  );
  final up = <String, String>{}, pts = <String, Vector3>{};
  String root(String k) {
    while (up[k] != k) {
      k = up[k]!;
    }
    return k;
  }

  String key(int i) {
    final p = at(i),
        k =
            '${p.x.toStringAsFixed(7)} '
            '${p.y.toStringAsFixed(7)} ${p.z.toStringAsFixed(7)}';
    up.putIfAbsent(k, () => k);
    pts[k] = p;
    return k;
  }

  for (var i = 0; i < m.indices.length; i += 3) {
    final a = key(m.indices[i]);
    for (final j in [1, 2]) {
      up[root(key(m.indices[i + j]))] = root(a);
    }
  }
  final out = <String, List<Vector3>>{};
  for (final e in pts.entries) {
    out.putIfAbsent(root(e.key), () => []).add(e.value);
  }
  return out.values.toList();
}

/// What in the breaks [seats] does not stand in its stone with its foot.
List<String> _loose(List<RockSeat> seats, Stone Function(RockSeat) stone) {
  final bad = <String>[];
  for (final s in seats) {
    final q = stone(s);
    final o = s.on(0, 0, 0), n = (s.on(0, 0, 1) - o).normalized();
    for (final p in rockPieces([s], (_) => Vector3.zero(), 3000).pieces) {
      for (final (i, pts) in _apart(p.mesh).indexed) {
        pts.sort((a, b) => n.dot(a).compareTo(n.dot(b)));
        // (The three lowest corners of it: in the rock, under the break.)
        for (final c in pts.take(3)) {
          if (q.deep(c, -1e-4 * s.size) && n.dot(c - o) < 1e-4) continue;
          bad.add('${s.kind} on ${s.joint}: ${p.name} $i');
          break;
        }
      }
    }
  }
  return bad;
}

void main() {
  for (final shape in shapes) {
    test('both eyes are in sight: $shape', () {
      final bad = <String>[];
      for (final e in {'bare': <String, String>{}, ...kits}.entries) {
        for (final end in const [null, 0.0, 1.0]) {
          final spec = SlimeSpec(
            stoneSlime(shape, end, {...e.value, 'eyes': 'angry'}),
          );
          final heap = stoneHeap(spec, SlimeRig(spec));
          final what = '${e.key} ${end ?? 'as made'}';
          if (heap.eyes.length != 2) bad.add('$what: ${heap.eyes.length} eyes');
          for (final (_, at, n, r, _) in heap.eyes) {
            final lane = StoneParts.lane(at, n, r);
            final hid = lane.where(
              (p) => heap.chunks.any((c) => c.solid.any((s) => s.holds(p))),
            );
            if (hid.isEmpty) continue;
            bad.add('$what: ${hid.length} of ${lane.length} at x ${at.x}');
          }
        }
      }
      expect(bad, isEmpty, reason: bad.join('\n'));
    }, timeout: const Timeout(Duration(minutes: 10)));

    test('what is in its broken stones has its foot in them: $shape', () {
      for (final kind in const ['rockCrystals', 'rockGold', 'rockGeodes']) {
        for (final end in const [null, 0.0, 1.0]) {
          final spec = SlimeSpec(
            stoneSlime(shape, end, {'elementParts': kind}),
          );
          final heap = stoneHeap(spec, SlimeRig(spec));
          final what = '$shape $kind $end';
          expect(heap.seats, isNotEmpty, reason: what);
          expect(
            _loose(
              heap.seats,
              (s) => heap.chunks.firstWhere((c) => c.joint == s.joint).stone,
            ),
            isEmpty,
            reason: what,
          );
        }
      }
    }, timeout: const Timeout(Duration(minutes: 10)));
  }

  test('what is in a stone scorpion stands in its stones too', () {
    final start = scorpionCrabType.presets.firstWhere(
      (d) => d.name == 'Stone Scorpion',
    );
    for (final kind in const ['crystal', 'gold', 'geode']) {
      final spec = ScorpionCrabSpec(MonsterKit.repair(start));
      final each = stoneParts(
        spec,
        ScorpionCrabRig(spec),
        geodes: [
          RockSeat(kind, 'body', 0.12 * spec.u, (a, b, l) => Vector3(a, l, b)),
        ],
      ).$2;
      final seats = openedStones(each, kind);
      expect(seats, isNotEmpty, reason: kind);
      expect(_loose(seats, (s) => each[s.seed].$2), isEmpty, reason: kind);
    }
  });

  test('a stone scorpion has the same body whatever is in its stones', () {
    final start = scorpionCrabType.presets.firstWhere(
      (d) => d.name == 'Stone Scorpion',
    );
    final spec = ScorpionCrabSpec(MonsterKit.repair(start));
    String key((String, Stone) q) =>
        '${q.$1} ${[for (final p in q.$2.corners) '${(p.x * 1e4).round()} ${(p.y * 1e4).round()} ${(p.z * 1e4).round()}'].join(',')}';
    final bare = {
      for (final q in stoneParts(spec, ScorpionCrabRig(spec)).$2) key(q),
    };
    for (final kind in const ['crystal', 'gold', 'geode']) {
      final rig = ScorpionCrabRig(spec);
      final each = stoneParts(
        spec,
        rig,
        geodes: [
          RockSeat(kind, 'body', 0.12 * spec.u, (a, b, l) => Vector3(a, l, b)),
        ],
      ).$2;
      final open = openedStones(each, kind).map((s) => s.seed).toSet();
      expect(open.length, greaterThan(2), reason: kind);
      final other = [
        for (final (i, q) in each.indexed)
          if (!open.contains(i) && !bare.contains(key(q))) q.$1,
      ];
      // (Those that lean on a broken one may be cut to it.)
      expect(other.length, lessThan(each.length ~/ 10), reason: '$kind $other');
      expect(each.length, greaterThan(bare.length - 4), reason: kind);
    }
  });

  test('crystals and gold in stone are in the model it makes', () {
    for (final kind in const ['rockCrystals', 'rockGold', 'rockGeodes']) {
      final m = buildMonsterModel(
        stoneSlime('cube', null, {'elementParts': kind}),
        FacetLook.ps1,
      );
      final facts = (m.facts['element'] as Map)['stones'] as List;
      expect(facts, isNotEmpty, reason: kind);
      expect((m.facts['leftOut'] as Map?)?['elementParts'], isNull);
    }
  });
}
