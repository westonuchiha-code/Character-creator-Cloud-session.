// The first-person file, read back as a game would: only the arms, the
// character's own; a camera between the eyes that never moves; and every
// first-person clip of the gun held, in sight, on the sights when it aims,
// each meeting the next.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/first_person.dart';
import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves_gun.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

double _d(Object? n) => (n! as num).toDouble();

RealisticDesign _with(RealisticSex sex, String gun) =>
    RealisticDesign.dressed(sex: sex)
        .withWeapon(WeaponCarry.rightHand, WeaponDesign(gun));

Future<void> _check(String tag, RealisticDesign d) async {
  final glb = realisticFirstPersonJob((d.toJson(), 64))!;
  final gunGlb = exportGearGlb(d.rightHand!)!;
  final gun = (glbJson(gunGlb)!['extras']! as Map)['gun'] as Map;
  final json = glbJson(glb)!, extras = json['extras']! as Map;
  expect(extras['kind'], 'firstPerson', reason: tag);
  expect(extras['design'], jsonDecode(jsonEncode(d.toJson())), reason: tag);

  // Its clips are the ones its list names, and no others.
  final set = (extras['clipSet'] as Map)['firstPerson'] as Map;
  final named = {
    for (final v in set.values) ...v is List ? v.cast<String>() : [v as String],
  };
  final clips = {
    for (final a in (json['animations']! as List).cast<Map>())
      a['name'] as String: a['extras'] as Map,
  };
  expect(clips.keys.toSet(), named, reason: tag);
  expect(set.containsKey('fireHold'), (gun['shot'] as Map)['auto'] == true);

  final figure = await loadGltfModel(glb, name: tag);
  // Only the arms: nothing drawn at rest is nearer the spine than the
  // shoulder joints, and nothing of the head is there.
  final rest = <String, Matrix4>{};
  figure.node.visit(Matrix4.identity(), (n, w) {
    if (n.name.isNotEmpty) rest[n.name] = w.clone();
  });
  final shoulder = rest['upperArmL']!.getTranslation();
  final accessors = (json['accessors']! as List).cast<Map>();
  for (final m in (json['meshes']! as List).cast<Map>()) {
    if ('${m['name']}'.startsWith('mesh_hand_')) continue;
    for (final p in (m['primitives'] as List).cast<Map>()) {
      final a = accessors[(p['attributes'] as Map)['POSITION'] as int];
      final low = a['min'] as List, high = a['max'] as List;
      final near = _d(low[0]) > 0
          ? _d(low[0])
          : _d(high[0]) < 0
          ? -_d(high[0])
          : null;
      if (near != null) {
        expect(
          near,
          greaterThan(shoulder.x * 0.6),
          reason: '$tag ${m['name']}',
        );
      }
      expect(_d(high[1]), lessThan(shoulder.y + 0.1), reason: tag);
    }
  }
  expect(extras['triangles'], inInclusiveRange(100, 4000), reason: tag);

  // The eye: a camera of the file's, before the head joint, facing on.
  final eyeNode = (json['nodes']! as List).cast<Map>().singleWhere(
    (n) => n['name'] == 'eye',
  );
  final camera = (json['cameras']! as List)[eyeNode['camera'] as int] as Map;
  expect(
    _d((camera['perspective'] as Map)['yfov']),
    closeTo(firstPersonFov * math.pi / 180, 1e-6),
  );
  final eye = rest['eye']!.getTranslation();
  final looks = rest['eye']!.getRotation().transformed(Vector3(0, 0, -1));
  expect((looks - Vector3(0, 0, 1)).length, lessThan(1e-5), reason: tag);
  expect(eye.y, greaterThan(shoulder.y + 0.1), reason: tag);
  expect(eye.x.abs(), lessThan(0.005), reason: tag);

  final held = (await loadGltfModel(gunGlb, name: 'gun')).node;
  final grip = (json['nodes']! as List).cast<Map>().firstWhere(
    (n) => n['name'] == 'grip_R',
  );
  final size = _d((grip['extras'] as Map)['gearScale']);
  held.scale = Vector3.all(size);
  figure.node.find('grip_R')!.add(held);
  Map<String, Matrix4> at(String id, double t) {
    figure.animations[id]!.apply(t);
    final out = <String, Matrix4>{};
    figure.node.visit(Matrix4.identity(), (n, w) {
      if (n.name.isNotEmpty) out[n.name] = w.clone();
    });
    return out;
  }

  final way = Vector3.array([for (final x in gun['aim'] as List) _d(x)]);
  // How far off the middle of the view (degrees) [p] is.
  double off(Vector3 p) {
    final v = p - eye;
    return math.atan2(math.sqrt(v.x * v.x + v.y * v.y), v.z) * 180 / math.pi;
  }

  for (final e in clips.entries) {
    final id = e.key, says = e.value['gun'] as Map;
    expect(e.value['group'], 'firstPerson', reason: '$tag $id');
    expect(says['fits'], isTrue, reason: '$tag $id ${says['why']}');
    final long = _d(e.value['duration']);
    Vector3? was;
    for (var i = 0; i <= 16; i++) {
      final w = at(id, math.min(long * i / 16, long - 1e-3));
      expect(
        (w['eye']!.getTranslation() - eye).length,
        lessThan(1e-6),
        reason: '$tag $id: the eye moves',
      );
      // (The gun stays before the eye, and in sight.)
      final hand = w['grip_R']!.getTranslation();
      expect(hand.z - eye.z, greaterThan(0.1), reason: '$tag $id $i');
      expect(
        off(w['muzzle']!.getTranslation()),
        lessThan(40),
        reason: '$tag $id $i',
      );
      if (was != null) {
        expect((hand - was).length, lessThan(0.2), reason: '$tag $id $i');
      }
      was = hand;
    }
  }
  // On the sights: the muzzle dead ahead, a little under the line of
  // sight, the gun pointing where the eye looks.
  for (final id in ['fpAim', 'fpAimFire']) {
    final w = at(id, 0), m = w['muzzle']!.getTranslation() - eye;
    expect(m.x.abs(), lessThan(0.01), reason: '$tag $id');
    expect(m.y, inInclusiveRange(-0.12, 0.0), reason: '$tag $id');
    final a = w['grip_R']!.getRotation().transformed(way)..normalize();
    expect(a.z, greaterThan(math.cos(3 * math.pi / 180)), reason: '$tag $id');
  }
  // Every clip goes on from the one before it: the hip's from the idle,
  // the sights' from the aim, a reload's one after the other.
  void meets(String a, double t, String b, double u) {
    final x = at(a, t), y = at(b, u);
    for (final j in ['handR', 'handL']) {
      expect(
        (x[j]!.getTranslation() - y[j]!.getTranslation()).length,
        lessThan(0.012),
        reason: '$tag $a at $t, $b at $u: $j',
      );
    }
  }

  double end(String id) => _d(clips[id]!['duration']) - 1e-3;
  for (final (id, from) in [('fpFire', 'fpIdle'), ('fpAimFire', 'fpAim')]) {
    meets(id, 0, from, 0);
    meets(id, end(id), from, 0);
  }
  meets('fpEmpty', 0, 'fpIdle', 0);
  meets('fpEmpty', end('fpEmpty'), 'fpIdle', 0);
  final reload = (set['reload'] as List).cast<String>();
  meets(reload.first, 0, 'fpIdle', 0);
  meets(reload.last, end(reload.last), 'fpIdle', 0);
  for (var i = 1; i < reload.length; i++) {
    meets(reload[i], 0, reload[i - 1], end(reload[i - 1]));
  }
  // (What a reload tells a game is all there.)
  final cues = [
    for (final id in reload)
      for (final c in ((clips[id]!['events'] as List?) ?? const []).cast<Map>())
        c['event'],
  ];
  expect(cues, containsAllInOrder(['take', 'ready']), reason: tag);

  // A rocket is seen going in: it comes to the tube before the eye.
  if ((gun['shot'] as Map)['leaves'] == null) return;
  final home = (clips['fpReloadShell']!['events'] as List)
      .cast<Map>()
      .firstWhere((c) => c['event'] == 'roundIn');
  final w = at('fpReloadShell', _d(home['t']));
  final seen = w['muzzle']!.getTranslation() - eye;
  expect(seen.z, greaterThan(0.2), reason: tag);
  final half = math.tan(firstPersonFov * math.pi / 360);
  expect((seen.y / seen.z).abs(), lessThan(half * 0.8), reason: tag);
  expect((seen.x / seen.z).abs(), lessThan(half * 0.8), reason: tag);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final guns = [for (final t in weaponTypesOf(WeaponKind.gun)) t.id];

  test('no gun, no first-person file; no first-person clip elsewhere', () {
    final d = RealisticDesign.dressed(sex: RealisticSex.male);
    expect(realisticFirstPersonJob((d.toJson(), 64)), isNull);
    final sword = d.withWeapon(
      WeaponCarry.rightHand,
      const WeaponDesign('shortSword'),
    );
    expect(realisticFirstPersonJob((sword.toJson(), 64)), isNull);
    for (final g in guns) {
      final ids = glbMoveIds(all: true, gun: gunInfo(WeaponDesign(g)));
      expect(ids.where(firstPersonOf.containsKey), isEmpty);
    }
  });

  for (final sex in RealisticSex.values) {
    test('first person, ${sex.name}: every gun', () async {
      for (final g in guns) {
        await _check('${sex.name} $g', _with(sex, g));
      }
      // (A launcher and a double barrel made of any of them.)
      for (final (g, id) in [
        for (final g in guns) ...[(g, 'rocket'), (g, 'rockets'), (g, 'twin')],
      ]) {
        final tube = weaponPartsOf(WeaponSlot.barrel)
            .firstWhere((p) => p.id == id);
        await _check(
          '${sex.name} $g, $id',
          RealisticDesign.dressed(
            sex: sex,
          ).withWeapon(WeaponCarry.rightHand, WeaponDesign(g).withPart(tube)),
        );
      }
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  test('a full-size file is small', () {
    final Uint8List glb = realisticFirstPersonJob((
      _with(RealisticSex.female, 'pistol').toJson(),
      1024,
    ))!;
    expect(glb.length, lessThan(2 * 1024 * 1024));
  });
}
