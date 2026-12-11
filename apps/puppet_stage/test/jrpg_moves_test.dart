// The JRPG move set (moves_jrpg.dart): every move is in the catalogue
// with sound timing and a label that says loop or once; on Juno and the
// kid (Bo) nothing goes under the floor (the moves that lie on it may
// press into it a little), no limb flips, twists or jumps
// (tool/motion_scan.dart), and in the standing moves the feet stay where
// they are planted. (The loops' seams are checked with every other
// loop's in loop_seam_test.dart.)
import 'dart:math' as math;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puppet_stage/src/cast.dart' show Character;
import 'package:puppet_stage/src/moves.dart';
import 'package:puppet_stage/src/moves_jrpg.dart';

import '../tool/motion_scan.dart';

/// The lowest vertex of [b]'s skinned meshes as posed, and which mesh.
(double, String) _lowest(FacetCharacter b) {
  updateSkins(b.root);
  var low = double.infinity, where = '';
  for (final n in b.root.children) {
    final m = n.mesh;
    if (m == null || n.skin == null) continue;
    for (var v = 0; v < m.vertexCount; v++) {
      final y = m.positions[v * 3 + 1];
      if (y < low) (low, where) = (y, n.name);
    }
  }
  return (low, where);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const only = String.fromEnvironment('ONLY');
  final ids = [for (final m in jrpgKeyed) m.id, for (final m in jrpgLimit) m.id];
  final limits = {for (final m in jrpgLimit) m.id};
  List<String> picked() => [
    for (final id in ids)
      if (only.isEmpty || only.split(',').contains(id)) id,
  ];

  test('the moves are in the catalogue with sensible timing and labels', () {
    expect(ids.toSet().length, ids.length);
    for (final id in ids) {
      final m = moveById(id);
      expect(m, isNotNull, reason: id);
      expect(m!.keys.first.$1, 0, reason: id);
      expect(m.keys.last.$1, closeTo(m.duration, 1e-6), reason: id);
      var last = -1.0;
      for (final k in m.keys) {
        expect(k.$1, greaterThan(last), reason: '$id key times rise');
        last = k.$1;
      }
      expect(
        m.label.contains(m.loop ? 'loop' : 'once'),
        isTrue,
        reason: '${m.label}: says loop or once',
      );
      if (m.loop) {
        expect(m.keys.first.$2.keys, m.keys.last.$2.keys, reason: id);
      }
    }
    for (final id in jrpgWorldBorrowed) {
      expect(moveById(id), isNotNull, reason: id);
    }
  });

  for (final spec in [juno, bo]) {
    test('${spec.name}: out of the floor, no flips, feet planted', () async {
      final b = await buildFacet(spec);
      final c = Character(
        'human',
        b.root,
        b.joints,
        b.rest,
        b.hipsY,
        liftRef: FacetCharacter.liftRef,
      );
      restPose(c);
      final standing = _lowest(b).$1;
      final report = <String>[];
      for (final id in picked()) {
        final m = moveById(id)!;
        final clip = buildClip(m, c);
        // (falling and getting up begin or end on the floor too)
        final floor = onFloorMoves.contains(id) || id == 'ko' || id == 'revive';
        // The floor: the lowest point of the skin through the move.
        var low = 0.0, at = 0.0, where = '';
        final n = math.max(60, (m.duration * 60).round());
        final ankles = <List<Vector3>>[];
        for (var k = 0; k <= n; k++) {
          restPose(c);
          clip.apply(m.duration * k / n);
          final (y, mesh) = _lowest(b);
          if (y - standing < low) {
            (low, at, where) = (y - standing, m.duration * k / n, mesh);
          }
          final w = <String, Vector3>{};
          b.root.visit(Matrix4.identity(), (nd, mat) {
            if (nd.name == 'footL' || nd.name == 'footR') {
              w[nd.name] = mat.getTranslation();
            }
          });
          ankles.add([w['footL']!, w['footR']!]);
        }
        // (the limit breaks are the dances as they are: they dip as those do)
        final allow = floor ? 0.06 : limits.contains(id) ? 0.04 : 0.01;
        if (low < -allow) {
          report.add(
            '$id: ${(low * 100).toStringAsFixed(1)} cm under the floor at '
            '${at.toStringAsFixed(2)} s ($where)',
          );
        }
        // Flips, twists and jumps.
        // (the scan reads a clip as a loop: a one-shot's last frames
        // against its first are no jump)
        final faults = [
          for (final f in scanClip(m, clip, c))
            if (m.loop || f.kind != 'jump' || f.time < m.duration - 0.06) f,
        ];
        if (faults.isNotEmpty) report.add('$id: ${faults.join('; ')}');
        // Planted feet: an ankle near its lowest does not travel over the
        // floor (the floor moves get up off it, the special attack leaps,
        // a dance is its own).
        if (floor || limits.contains(id) || id == 'special') continue;
        for (final side in [0, 1]) {
          final lowest = ankles.map((a) => a[side].y).reduce(math.min);
          var worst = 0.0, atT = 0.0;
          for (var k = 1; k <= n; k++) {
            final p = ankles[k - 1][side], q = ankles[k][side];
            if (math.max(p.y, q.y) > lowest + 0.012) continue;
            final v = (Vector3(q.x, 0, q.z) - Vector3(p.x, 0, p.z)).length * 60;
            if (v > worst) (worst, atT) = (v, m.duration * k / n);
          }
          if (worst > 0.25) {
            report.add(
              '$id: ${side == 0 ? 'left' : 'right'} foot slides '
              '${worst.toStringAsFixed(2)} m/s at ${atT.toStringAsFixed(2)} s',
            );
          }
        }
      }
      b.dispose();
      // ignore: avoid_print
      print(report.isEmpty ? '${spec.name}: clean' : report.join('\n'));
      expect(report, isEmpty, reason: report.join('\n'));
    }, timeout: const Timeout(Duration(minutes: 10)));
  }
}
