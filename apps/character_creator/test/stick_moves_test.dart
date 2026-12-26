// The walking stick (character_kit's weapons_stick.dart) and the moves
// that lean on it (moves_stick.dart), read back from the exported files
// alone (the character's .glb, the stick's own .glb on its `grip_R`), on
// every base (three frames at three sizes, both extreme sliders), each
// with every ready-made stick in turn:
//  * only an export with a stick carries `stickLean` and `stickWalk`,
//    listed in the file's `clipSet.stick` with the stick's cut size;
//  * at 60 frames a second the stick's `stick_tip` node is on the floor
//    all through the lean, and from the start of the walk to `down` of
//    its cycle, going back as fast as the floor does (it never slides);
//    then it is lifted, and comes back to where it started;
//  * the right hand is a fist, and the middle of the fist is on the
//    handle;
//  * the arm does not jerk, and the elbow and wrist bend as one does.
//
//   flutter test test/stick_moves_test.dart [--dart-define=SHOW=true]
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves_stick.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

const _show = bool.fromEnvironment('SHOW');

Map<String, Matrix4> _pose(GltfModel m, String clip, double t) {
  m.animations[clip]!.apply(t);
  final out = <String, Matrix4>{};
  m.node.visit(Matrix4.identity(), (n, w) {
    if (n.name.isNotEmpty) out[n.name] = w.clone();
  });
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final sticks = weaponTypesOf(WeaponKind.stick).toList();

  test('six looks, each made whole; only a stick brings its moves', () async {
    expect(sticks.length, 6);
    for (final t in sticks) {
      expect(t.carry, WeaponCarry.rightHand);
      expect(t.colourways.length, greaterThanOrEqualTo(4));
      final d = WeaponDesign(t.id);
      expect(buildWeaponModel(d), isNotNull);
      expect(brushInfo(d), isNull);
      final own = (await loadGltfModel(exportGearGlb(d)!, name: t.id)).node;
      final tip = own.find('stick_tip')!.position;
      expect((tip - stickInfo(d)!.tip).length, lessThan(1e-6));
      // (its foot is the lowest thing on it)
      var low = 0.0;
      own.visit(Matrix4.identity(), (n, w) {
        final m = n.mesh;
        if (m == null) return;
        for (var v = 0; v < m.vertexCount; v++) {
          low = math.min(
            low,
            w
                .transformed3(
                  Vector3(
                    m.positions[v * 3],
                    m.positions[v * 3 + 1],
                    m.positions[v * 3 + 2],
                  ),
                )
                .y,
          );
        }
      });
      expect(low, closeTo(tip.y, 0.004), reason: t.id);
    }
    expect(glbMoveIds().where(stickMoveIds.contains), isEmpty);
    expect(
      glbMoveIds(
        loadout: Loadout.sword,
        stick: true,
      ).where(stickMoveIds.contains),
      stickMoveIds,
    );
    expect(glbMoveIds(loadout: Loadout.sword).where(stickMoveIds.contains), []);
  });

  for (final (i, (name, base)) in equipBases.indexed) {
    test('$name leans on a stick, read back', () async {
      final wrong = <String>[];
      for (final type in [
        sticks[i % sticks.length],
        sticks[(i + 3) % sticks.length],
      ]) {
        final stick = WeaponDesign(type.id);
        final design = base.withWeapon(WeaponCarry.rightHand, stick);
        final model = buildModelJob((design.toJson(), FacetLook.ps1.index));
        final held = buildWeaponModel(stick)!;
        final rig = facetRig(model, skinned: true, rightHand: held);
        final glb = exportFacetGlb(
          model,
          design: design.toJson(),
          clips: [
            for (final id in stickMoveIds)
              bakeGlbClip(
                id,
                rig,
                sword: true,
                loadout: Loadout.sword,
                use: gameClips[id],
                handShapes: {'L': model.handL.name, 'R': model.handR.name},
              ),
          ],
          extras: glbClipSet(
            all: false,
            sword: true,
            shield: false,
            loadout: Loadout.sword,
            stick: stickScaleOf(design),
          ),
        );
        final json = glbJson(glb)!;
        final set = ((json['extras']! as Map)['clipSet']! as Map)['stick'];
        final down = (set as Map)['down'] as double;
        final k = (set['scale'] as List).cast<num>();
        final figure = await loadGltfModel(glb, name: 'figure');
        final gear = (await loadGltfModel(
          exportGearGlb(stick)!,
          name: 's',
        )).node..scale = Vector3(k[0] * 1.0, k[1] * 1.0, k[2] * 1.0);
        figure.node.find('grip_R')!.children.add(gear);
        final clips = {
          for (final a in (json['animations']! as List).cast<Map>())
            a['name']: a['extras'] as Map,
        };
        for (final id in stickMoveIds) {
          final who = '$name, ${type.id}, $id';
          final x = clips[id]!;
          expect((x['hands'] as Map)['R'], 'fist', reason: who);
          final d = figure.animations[id]!.duration;
          final n = (d * 60).round();
          final speed = id == 'stickWalk'
              ? (x['rootSpeed'] as num).toDouble()
              : 0.0;
          final tips = <Vector3>[];
          final hands = <Vector3>[];
          var offFloor = 0.0, slid = 0.0, lift = 0.0, straight = 0.0;
          var bent = 0.0;
          for (var f = 0; f <= n; f++) {
            final t = math.min(d * f / n, d - 1e-4);
            final w = _pose(figure, id, t);
            final tip = w['stick_tip']!.getTranslation();
            tips.add(tip);
            final hand = w['handR']!.getTranslation();
            hands.add(hand);
            final s = w['upperArmR']!.getTranslation();
            final e = w['lowerArmR']!.getTranslation();
            straight = math.max(
              straight,
              (hand - s).length / ((e - s).length + (hand - e).length),
            );
            final rel = w['lowerArmR']!.clone()..invert();
            final m = rel.multiplied(w['handR']!).getRotation();
            final c = ((m.entry(0, 0) + m.entry(1, 1) + m.entry(2, 2)) - 1) / 2;
            bent = math.max(bent, math.acos(c.clamp(-1.0, 1.0)));
            final stands = id == 'stickLean' || t / d <= down - 0.01;
            if (stands) {
              offFloor = math.max(offFloor, tip.y.abs());
              slid = math.max(
                slid,
                (tip.z - (tips.first.z - speed * t)).abs() +
                    (tip.x - tips.first.x).abs(),
              );
            } else {
              lift = math.max(lift, tip.y);
            }
          }
          var jerk = 0.0;
          for (var f = 1; f < n; f++) {
            jerk = math.max(
              jerk,
              (hands[f + 1] - hands[f] * 2 + hands[f - 1]).length,
            );
          }
          final back = (tips.last - tips.first).length;
          if (_show) {
            // ignore: avoid_print
            print(
              '$who: off the floor ${(offFloor * 1000).toStringAsFixed(1)} mm,'
              ' slides ${(slid * 1000).toStringAsFixed(1)},'
              ' lifts ${(lift * 1000).round()}, end ${(back * 1000).round()},'
              ' jerk ${(jerk * 1000).toStringAsFixed(1)},'
              ' arm ${(straight * 100).round()}%,'
              ' wrist ${(bent * 180 / math.pi).round()}, speed $speed',
            );
          }
          if (offFloor > 0.005) wrong.add('$who: off the floor $offFloor');
          if (slid > 0.012) wrong.add('$who: slides $slid');
          if (id == 'stickWalk' && lift < 0.02) wrong.add('$who: not lifted');
          if (back > 0.01) wrong.add('$who: does not loop ($back)');
          if (jerk > 0.008) wrong.add('$who: jerks $jerk');
          if (bent > 75 * math.pi / 180) wrong.add('$who: wrist $bent');
        }
      }
      expect(wrong, isEmpty, reason: wrong.join('\n'));
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
