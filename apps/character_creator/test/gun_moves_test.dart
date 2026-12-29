// The gun moves, read back from the exported files: only a character
// holding a gun gets them; the gun hung on `grip_R` points straight ahead
// when a shot goes off, with every gun on the realistic man and woman (the
// guns are for those: the owner); the left hand is on
// its second place (and goes with the pump); each clip's parts are the
// gun's own; and the clips meet end to end.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/gear_moves.dart' show Loadout;
import 'package:character_creator/src/moves/moves_gun.dart';
import 'package:character_creator/src/moves_picker.dart' show movesRows;
import 'package:character_creator/src/rows.dart' show ChoiceRow;
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/render.dart' show buildModelJob;
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

final _guns = weaponTypesOf(WeaponKind.gun).map((t) => t.id).toList();

Uint8List _realistic(RealisticDesign d) {
  final ids = realisticMoveIds(design: d.toJson());
  return realisticGlbJob((
    d.toJson(),
    [...ids.where(gunHolds.containsKey), 'idle'],
    false,
    64,
  ));
}

Map<String, Matrix4> _worlds(Node root) {
  final out = <String, Matrix4>{};
  root.visit(Matrix4.identity(), (n, w) {
    if (n.name.isNotEmpty) out[n.name] = w.clone();
  });
  return out;
}

Vector3 _v(Object? l) {
  final v = [for (final x in l! as List) (x as num).toDouble()];
  return Vector3(v[0], v[1], v[2]);
}

Future<void> _check(String who, String type, Uint8List glb) async {
  final json = glbJson(glb)!;
  final gunGlb = exportGearGlb(WeaponDesign(type))!;
  final gun = (glbJson(gunGlb)!['extras']! as Map)['gun'] as Map;
  final auto = (gun['shot'] as Map)['auto'] == true;
  final clips = {
    for (final a in (json['animations']! as List).cast<Map>())
      a['name'] as String: a['extras'] as Map,
  };
  final ids = {
    'gunReady', 'gunAim', 'gunFire', 'gunEmpty', //
    if (auto) 'gunFireHold',
  };
  expect(clips.keys.where(gunHolds.containsKey).toSet(), ids, reason: who);

  final figure = await loadGltfModel(glb, name: who);
  final held = (await loadGltfModel(gunGlb, name: type)).node;
  final grip = (json['nodes']! as List).cast<Map>().firstWhere(
    (n) => n['name'] == 'grip_R',
  );
  held.scale = Vector3.all(
    ((grip['extras'] as Map)['gearScale'] as num).toDouble(),
  );
  figure.node.find('grip_R')!.add(held);
  final size = held.scale.x;
  Map<String, Matrix4> at(String id, double t) {
    figure.animations[id]!.apply(t);
    return _worlds(figure.node);
  }

  Vector3 aim(Map<String, Matrix4> w) =>
      w['grip_R']!.getRotation().transformed(_v(gun['aim']))..normalize();

  for (final id in ids) {
    final tag = '$who $type $id', e = clips[id]!, g = e['gun'] as Map;
    expect(g['fits'], isTrue, reason: '$tag ${g['why']}');
    expect(e['group'], 'gun', reason: tag);
    expect(e['hands'], {'L': 'fist', 'R': 'trigger'}, reason: tag);
    // (Its parts are the gun file's own, in time order, in the clip.)
    for (final p in ((g['parts'] as Map?) ?? const {}).entries) {
      expect((gun['parts'] as Map).keys, contains(p.key), reason: tag);
      final times = [
        for (final k in (p.value as List).cast<List>()) k[0] as num,
      ];
      expect(times, [...times]..sort(), reason: '$tag ${p.key}');
      expect(times.first, greaterThanOrEqualTo(0), reason: '$tag ${p.key}');
      expect(times.last, lessThanOrEqualTo(e['duration'] as num), reason: tag);
    }
    // The cues.
    final cues = ((e['events'] as List?) ?? const []).cast<Map>();
    int count(String k) => cues.where((c) => c['event'] == k).length;
    final shots = (g['shots'] as List?) ?? const [];
    expect(
      shots.length,
      {'gunFire': 1, 'gunFireHold': gunHoldShots}[id] ?? 0,
      reason: tag,
    );
    expect(count('shot'), shots.length, reason: tag);
    final casing = (gun['shot'] as Map)['casing'] as Map?;
    expect(
      count('casing'),
      casing?['when'] == 'shot' ? shots.length : 0,
      reason: tag,
    );
    expect(count('click'), id == 'gunEmpty' ? 1 : 0, reason: tag);
    // The gun: straight ahead, upright, before the face when it aims.
    if (id != 'gunReady') {
      final w = at(id, 0), a = aim(w);
      expect(a.z, greaterThan(math.cos(3 * math.pi / 180)), reason: tag);
      final m = w['muzzle']!.getTranslation();
      expect((m - _v(g['muzzleAt'])).length, lessThan(0.01), reason: tag);
      expect(m.z, greaterThan(w['head']!.getTranslation().z), reason: tag);
    }
    // The left hand: on the gun's second place all through.
    final n = 8, d = (e['duration'] as num).toDouble();
    Vector3? was;
    for (var i = 0; i < n; i++) {
      final w = at(id, d * i / n);
      final fist = w['grip_L']!.getTranslation();
      final spot = w['grip_second']?.getTranslation();
      if (spot != null) {
        // (the pump's stroke, 8 cm or so, goes with the hand)
        final slack = id == 'gunFire' ? 0.13 : 0.05;
        expect((fist - spot).length, lessThan(slack * size), reason: '$tag $i');
      } else {
        final right = w['grip_R']!.getTranslation();
        expect((fist - right).length, lessThan(0.09 * size), reason: '$tag $i');
      }
      // (nothing jumps)
      final hand = w['handR']!.getTranslation();
      if (was != null) {
        expect((hand - was).length, lessThan(0.2), reason: '$tag $i');
      }
      was = hand;
    }
  }
  // They all start and end in the one aim.
  final start = at('gunAim', 0);
  for (final id in ['gunFire', 'gunEmpty']) {
    for (final t in [0.0, (clips[id]!['duration'] as num).toDouble()]) {
      final w = at(id, t);
      for (final j in ['handR', 'handL', 'chest', 'head']) {
        expect(
          (w[j]!.getTranslation() - start[j]!.getTranslation()).length,
          lessThan(0.012),
          reason: '$who $type $id at $t: $j',
        );
      }
    }
  }
  // The kick: the muzzle goes up after the shot.
  final up = (((gun['shot'] as Map)['recoil'] as Map)['up'] as num).toDouble();
  final kicked = aim(at('gunFire', gunFireAt + up));
  final climb = math.asin(kicked.y) * 180 / math.pi;
  final want = ((gun['shot'] as Map)['recoil'] as Map)['climbDegrees'] as num;
  expect(climb, closeTo(want, want * 0.35), reason: '$who $type');
  // The pump goes back with the left hand.
  if ((gun['parts'] as Map).containsKey('pump')) {
    double along(double t) {
      final w = at('gunFire', t);
      return (w['grip_L']!.getTranslation() - w['grip_R']!.getTranslation())
          .length;
    }

    expect(along(gunFireAt) - along(0.5), greaterThan(0.03 * size));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('only a gun in the hand brings the gun moves', () {
    expect(_guns.length, 5);
    expect(glbMoveIds().where(gunHolds.containsKey), isEmpty);
    expect(
      glbMoveIds(all: true, loadout: Loadout.sword).where(gunHolds.containsKey),
      isEmpty,
    );
    expect(
      realisticMoveIds(
        all: true,
        design: RealisticDesign.dressed().toJson(),
      ).where(gunHolds.containsKey),
      isEmpty,
    );
    Set<String> offered(GunInfo? gun) => {
      for (final row in movesRows(loadout: Loadout.sword, gun: gun))
        if (row case ChoiceRow(label: 'Gun', :final choices))
          for (final o in choices) o.label,
    };
    expect(offered(null), isEmpty);
    expect(offered(gunInfo(const WeaponDesign('pistol'))).length, 4);
    expect(offered(gunInfo(const WeaponDesign('smallMachineGun'))).length, 5);
    expect(
      (glbClipSet(
            all: false,
            sword: true,
            shield: false,
            loadout: Loadout.sword,
            gun: gunInfo(const WeaponDesign('smallMachineGun')),
          )['clipSet']!
          as Map)['gun'],
      {
        'ready': 'gunReady',
        'aim': 'gunAim',
        'fire': 'gunFire',
        'fireHold': 'gunFireHold',
        'empty': 'gunEmpty',
      },
    );
  });

  for (final sex in RealisticSex.values) {
    test('a realistic ${sex.name} fires every gun, read back', () async {
      for (final type in _guns) {
        final d = RealisticDesign.dressed(sex: sex)
            .withWeapon(WeaponCarry.rightHand, WeaponDesign(type));
        await _check(sex.name, type, _realistic(d));
      }
    });
  }

  test('a gun on an anime body works, and is marked not compatible', () {
    Map<String, Object?> extras(CharacterDesign d) =>
        glbJson(
              exportFacetGlb(
                buildModelJob((d.toJson(), FacetLook.ps1.index)),
                design: d.toJson(),
                extras: const {
                  'fitMarkers': {'racing': <String, Object?>{}},
                },
              ),
            )!['extras']!
            as Map<String, Object?>;
    for (final base in [junoDesign, boDesign]) {
      for (final type in _guns) {
        final d = base.withWeapon(WeaponCarry.rightHand, WeaponDesign(type));
        // (Never refused: it is carried, and its moves are there.)
        expect(d.rightHand?.type, type);
        expect(
          glbMoveIds(
            loadout: Loadout.sword,
            gun: gunInfo(d.rightHand!),
          ).where(gunHolds.containsKey),
          isNotEmpty,
        );
        expect(animeGearNote(d.rightHand), contains('not compatible'));
        if (type != _guns.first) continue;
        final fits = extras(d)['fitMarkers']! as Map;
        expect(fits.keys, contains('racing'));
        final gear = fits['gear']! as Map;
        expect(gear['blocks'], isFalse);
        expect(gear['marker'], 'red');
        final c = (gear['conflicts'] as List).single as Map;
        expect(c['code'], 'gunNotForAnimeBody');
        expect(c['into'], type);
      }
      final sword = base.withWeapon(
        WeaponCarry.rightHand,
        WeaponDesign(weaponTypesOf(WeaponKind.sword).first.id),
      );
      expect(animeGearNote(sword.rightHand), isNull);
      expect(
        (extras(sword)['fitMarkers']! as Map).keys,
        isNot(contains('gear')),
      );
    }
    // The gun's own file says it too.
    for (final type in _guns) {
      final gun =
          (glbJson(exportGearGlb(WeaponDesign(type))!)!['extras']!
                  as Map)['gun']
              as Map;
      expect(gun['bodies'], {'realistic': 'green', 'anime': 'red'});
    }
  });
}
