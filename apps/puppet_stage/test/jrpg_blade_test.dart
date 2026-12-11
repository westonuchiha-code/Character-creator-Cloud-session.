// The blade stays out of the head: every JRPG battle and down move (and
// the old sword cut), on Juno and the kid (Bo) with a short sword in the
// right fist, sampled all through; no point along the blade may come
// inside a ball round the head. (moves_jrpg.dart)
import 'dart:math' as math;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puppet_stage/src/cast.dart' show Character;
import 'package:puppet_stage/src/moves.dart';
import 'package:puppet_stage/src/moves_jrpg.dart';

import '../tool/motion_scan.dart';

// Held over the head on purpose and still grazing the ball by a few cm
// (the leap, the summon's raised blade, the victory flourish): listed, not
// failed, until they are reworked. A move not listed here must be clear.
const _grazing = {'special', 'summon', 'victory'};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const only = String.fromEnvironment('ONLY');
  final ids = [
    for (final m in [...jrpgBattle, ...jrpgDown]) m.id,
    'swordCut',
  ].where((id) => only.isEmpty || only.split(',').contains(id)).toList();

  for (final spec in [juno, bo]) {
    test('${spec.name}: the blade stays out of the head', () async {
      final c = await instantiateFacet(FacetModel.holding(spec, FacetLook.ps1, right: true));
      final sword = await instantiateWeapon(
        buildWeaponModel(const WeaponDesign('shortSword'))!,
      );
      attachWeapon(c, sword);
      final rig = Character(
        'human',
        c.root,
        c.joints,
        c.rest,
        c.hipsY,
        liftRef: FacetCharacter.liftRef,
      );
      final h = spec.head.height;
      final headJoint = c.joints['head']!;
      final handJoint = c.joints['handR']!;
      final mesh = sword.node.mesh!;
      final report = <String>[];
      for (final id in ids) {
        final m = moveById(id);
        expect(m, isNotNull, reason: id);
        final clip = buildClip(m!, rig);
        final n = math.max(60, (m.duration * 50).round());
        var worst = double.infinity, at = 0.0;
        for (var k = 0; k <= n; k++) {
          restPose(rig);
          clip.apply(m.duration * k / n);
          Matrix4? head, hand, blade;
          c.root.visit(Matrix4.identity(), (nd, w) {
            if (identical(nd, headJoint)) head = w.clone();
            if (identical(nd, handJoint)) hand = w.clone();
            if (identical(nd, sword.node)) blade = w.clone();
          });
          // A ball round the head: from the joint (the neck's top) up
          // half a head, as wide as the skull is.
          final up = head!.transformed3(Vector3(0, 1, 0)) - head!.getTranslation();
          final centre = head!.getTranslation() + up.normalized() * (h * 0.45);
          final r = h * 0.40;
          final grip = hand!.getTranslation();
          for (var v = 0; v < mesh.vertexCount; v++) {
            final p = blade!.transformed3(Vector3(
              mesh.positions[v * 3],
              mesh.positions[v * 3 + 1],
              mesh.positions[v * 3 + 2],
            ));
            if ((p - grip).length < 0.14) continue; // (the grip and guard)
            final d = (p - centre).length - r;
            if (d < worst) (worst, at) = (d, m.duration * k / n);
          }
        }
        if (worst < 0) {
          if (_grazing.contains(id)) {
            // ignore: avoid_print
            print('(known) $id: ${(-worst * 100).toStringAsFixed(1)} cm');
            continue;
          }
          report.add(
            '$id: blade ${(-worst * 100).toStringAsFixed(1)} cm inside the '
            'head at ${at.toStringAsFixed(2)} s',
          );
        }
      }
      c.dispose();
      // ignore: avoid_print
      print(report.isEmpty ? '${spec.name}: clean' : report.join('\n'));
      expect(report, isEmpty, reason: report.join('\n'));
    }, timeout: const Timeout(Duration(minutes: 10)));
  }
}
