// The gun moves, read back from the exported files: only a character
// holding a gun gets them; the gun hung on `grip_R` points straight ahead
// when a shot goes off, with every gun on the realistic man and woman (the
// guns are for those: the owner); the left hand is on
// its second place (and goes with the pump); each clip's parts are the
// gun's own; and the clips meet end to end. The reloads: each gun has the
// one it is loaded by, what is carried stays in the left hand and goes home
// into the gun, the cues are in order, and every item named is there.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves_gun.dart';
import 'package:character_creator/src/moves_picker.dart' show movesRows;
import 'package:character_creator/src/rows.dart' show ChoiceRow;
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/render.dart' show buildModelJob;
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart' as items;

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

bool _under(Node top, Node n) =>
    identical(top, n) || top.children.any((c) => _under(c, n));

Vector3 _v(Object? l) {
  final v = [for (final x in l! as List) (x as num).toDouble()];
  return Vector3(v[0], v[1], v[2]);
}

Future<void> _check(
  String who,
  WeaponDesign design,
  Uint8List glb, {
  String mix = '',
}) async {
  final type = '${design.type}$mix';
  final json = glbJson(glb)!;
  final gunGlb = exportGearGlb(design)!;
  final gun = (glbJson(gunGlb)!['extras']! as Map)['gun'] as Map;
  final auto = (gun['shot'] as Map)['auto'] == true;
  final clips = {
    for (final a in (json['animations']! as List).cast<Map>())
      a['name'] as String: a['extras'] as Map,
  };
  const hits = ['gunHit', 'gunHitHeavy', 'gunHurt', 'gunKnockedBack'];
  final ids = {
    'gunReady', 'gunAim', 'gunFire', 'gunEmpty', //
    ...hits,
    if (auto) 'gunFireHold',
  };
  final kind = GunLoad.values.byName((gun['reload'] as Map)['kind'] as String);
  expect(clips.keys.where(gunHolds.containsKey).toSet(), {
    ...ids,
    ...gunReloadIds[kind]!,
  }, reason: who);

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
    // (Hit, it goes where it is knocked and the clip says no aim.)
    if (hits.contains(id)) {
      expect(g['aims'], isFalse, reason: tag);
    } else if (id != 'gunReady') {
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
        // (a hit is a jolt)
        final far = hits.contains(id) ? 0.45 : 0.2;
        expect((hand - was).length, lessThan(far), reason: '$tag $i');
      }
      was = hand;
    }
  }
  // Hit, they come from the ready stance and go back to it.
  {
    final ready = at('gunReady', 0);
    for (final id in hits) {
      for (final t in [0.0, (clips[id]!['duration'] as num).toDouble()]) {
        final w = at(id, t);
        for (final j in ['handR', 'handL', 'chest', 'head', 'footL']) {
          expect(
            (w[j]!.getTranslation() - ready[j]!.getTranslation()).length,
            lessThan(0.012),
            reason: '$who $type $id at $t: $j',
          );
        }
      }
    }
  }
  // They all start and end in the one aim.
  final start = at('gunAim', 0);
  // The trigger arm is not folded up against the face: a long gun is held
  // well ahead of the shoulder.
  {
    Vector3 j(String n) => start[n]!.getTranslation();
    final elbow = j('lowerArmR');
    final up = (j('upperArmR') - elbow)..normalize();
    final down = (j('handR') - elbow)..normalize();
    final bend = math.acos(up.dot(down).clamp(-1.0, 1.0)) * 180 / math.pi;
    expect(bend, greaterThan(70), reason: '$who $type');
  }
  // Its stock is beside the cheek, not in the face: whatever of the gun is
  // as far back as the face and as high is well to the right of it.
  {
    final head = start['head']!.getTranslation();
    figure.animations['gunAim']!.apply(0);
    var nearest = double.infinity;
    figure.node.visit(Matrix4.identity(), (n, w) {
      final p = n.mesh?.positions;
      if (p == null || !_under(held, n)) return;
      for (var i = 0; i < p.length; i += 3) {
        final v = w.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
        if (v.y < head.y || v.z > head.z + 0.12) continue;
        nearest = math.min(nearest, head.x - v.x);
      }
    });
    expect(nearest, greaterThan(0.05), reason: '$who $type');
    // (There is one there, on a rifle.)
    if (design.type == 'sciFiRifle') expect(nearest, lessThan(0.25));
  }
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
  _checkReload('$who $type', kind, gun, held, clips, at);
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

void _checkReload(
  String who,
  GunLoad kind,
  Map gun,
  Node held,
  Map<String, Map> clips,
  Map<String, Matrix4> Function(String id, double t) at,
) {
  double d(Object? n) => (n! as num).toDouble();
  final known = {for (final k in items.plainKinds) k.id};
  final size = held.scale.x;
  final nodes = <String>{};
  held.visit(Matrix4.identity(), (n, w) => nodes.add(n.name));
  final start = at('gunAim', 0);
  void meets(String id, double t, Map<String, Matrix4> other) {
    // (A hair before its end: a clip's own time is rounded, and past it
    // the player starts over.)
    final w = at(id, math.max(0, t - 1e-3));
    for (final j in ['handR', 'handL', 'chest', 'head']) {
      expect(
        (w[j]!.getTranslation() - other[j]!.getTranslation()).length,
        lessThan(0.012),
        reason: '$who $id at $t: $j',
      );
    }
  }

  final ids = gunReloadIds[kind]!;
  double long(String id) => d(clips[id]!['duration']);
  // From the aim and back to it, each clip on from the one before.
  meets(ids.first, 0, start);
  meets(ids.last, long(ids.last), start);
  for (var i = 1; i < ids.length; i++) {
    meets(ids[i], 0, at(ids[i - 1], long(ids[i - 1]) - 1e-3));
  }
  if (kind == GunLoad.shells) {
    meets('gunReloadShell', long('gunReloadShell'), at('gunReloadShell', 0));
  }
  final cues = <String>[];
  for (final id in ids) {
    final tag = '$who $id', e = clips[id]!, g = e['gun'] as Map;
    final end = long(id);
    expect(g['fits'], isTrue, reason: '$tag ${g['why']}');
    expect(g['aims'], isFalse, reason: tag);
    // The cues in order, within the clip, what drops a real thing.
    var last = -1.0;
    for (final c in ((e['events'] as List?) ?? const []).cast<Map>()) {
      expect(d(c['t']), greaterThanOrEqualTo(last), reason: '$tag $c');
      last = d(c['t']);
      expect(last, lessThanOrEqualTo(end), reason: '$tag $c');
      cues.add(c['event'] as String);
      if (c['drop'] case final String what) {
        expect(
          nodes.contains(what) || known.contains(what),
          isTrue,
          reason: what,
        );
      }
    }
    // The left hand opens and closes on its way, and ends on the gun.
    final shapes = ((e['handChanges'] as List?) ?? const []).cast<Map>();
    expect(shapes, isNotEmpty, reason: tag);
    for (final c in shapes) {
      expect(c['hand'], 'L', reason: tag);
      expect(d(c['at']), lessThan(end), reason: tag);
    }
    if (id == ids.last) expect(shapes.last['shape'], 'fist', reason: tag);
    // What is loose.
    for (final one in ((g['things'] as List?) ?? const []).cast<Map>()) {
      final keys = (one['keys'] as List).cast<List>();
      final show = (one['show'] as List).cast<List>();
      final what = '$tag ${one['node'] ?? one['item']}';
      expect(
        one['node'] == null
            ? known.contains(one['item'])
            : nodes.contains(one['node']),
        isTrue,
        reason: what,
      );
      final times = [for (final k in keys) d(k[0])];
      expect(times, [...times]..sort(), reason: what);
      for (final s in show) {
        expect(d(s[0]), lessThan(d(s[1])), reason: what);
      }
      for (final k in keys) {
        final q = Quaternion(d(k[4]), d(k[5]), d(k[6]), d(k[7]));
        expect(q.length, closeTo(1, 0.01), reason: what);
      }
      // (While it is seen it never jumps: a key to the next, the hand's
      // own way.)
      for (var i = 1; i < keys.length; i++) {
        if (!show.any((s) => times[i - 1] >= d(s[0]) && times[i] <= d(s[1]))) {
          continue;
        }
        final way = _v(keys[i].sublist(1, 4)) - _v(keys[i - 1].sublist(1, 4));
        expect(way.length, lessThan(0.16), reason: '$what at ${times[i]}');
      }
    }
    // What the hand brings is in it from the belt to the gun.
    final take = ((e['events'] as List?) ?? const [])
        .cast<Map>()
        .where((c) => c['event'] == 'take')
        .firstOrNull;
    if (take == null) continue;
    final own = gun['reload'] as Map;
    final carried = (g['things'] as List).cast<Map>().firstWhere(
      (o) => own['item'] != null && kind != GunLoad.magazine
          ? o['item'] == own['item']
          : (o['item'] ?? o['node']) == (own['item'] ?? own['node']),
    );
    final keys = (carried['keys'] as List).cast<List>();
    final near = <double>[];
    for (final k in keys) {
      final t = d(k[0]);
      if (t < d(take['t']) + 0.04 || t > d(take['t']) + 0.3) continue;
      final w = at(id, t);
      final p = w['grip_R']!.transformed3(_v(k.sublist(1, 4)) * size);
      near.add((p - w['grip_L']!.getTranslation()).length);
    }
    expect(near.length, greaterThan(3), reason: tag);
    // (One hold all the way: it does not slip in the fist.)
    expect(near.reduce(math.max), lessThan(0.13 * size), reason: tag);
    expect(
      near.reduce(math.max) - near.reduce(math.min),
      lessThan(0.012),
      reason: tag,
    );
  }
  expect(
    cues,
    containsAllInOrder(switch (kind) {
      GunLoad.magazine => ['magazineOut', 'take', 'magazineIn', 'ready'],
      GunLoad.cylinder => [
        'open', 'casesOut', 'take', 'roundsIn', 'loaderOut', 'shut', 'ready', //
      ],
      GunLoad.shells => ['take', 'roundIn', 'ready'],
    }),
    reason: who,
  );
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
    expect(offered(gunInfo(const WeaponDesign('pistol'))).length, 9);
    expect(offered(gunInfo(const WeaponDesign('smallMachineGun'))).length, 10);
    expect(offered(gunInfo(const WeaponDesign('pumpShotgun'))).length, 11);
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
        'reload': ['gunReload'],
        'hit': 'gunHit',
        'hitHeavy': 'gunHitHeavy',
        'hurt': 'gunHurt',
        'knockedBack': 'gunKnockedBack',
      },
    );
  });

  for (final sex in RealisticSex.values) {
    test('a realistic ${sex.name} fires every gun, read back', () async {
      for (final type in _guns) {
        final d = RealisticDesign.dressed(sex: sex)
            .withWeapon(WeaponCarry.rightHand, WeaponDesign(type));
        await _check(sex.name, WeaponDesign(type), _realistic(d));
      }
    });
  }

  for (final sex in RealisticSex.values) {
    test('and guns of other parts, a ${sex.name}', () async {
      for (final (type, mix) in const [
        ('sciFiRifle', 'barrel.prongs+magazine.cartridge+stock.thumbhole'),
        ('smallMachineGun', 'barrel.coils+magazine.belt+stock.cutOut'),
        ('pumpShotgun', 'barrel.lit+magazine.cartridge+stock.hooked'),
        ('pistol', 'barrel.fan+magazine.cartridge+stock.block'),
        ('revolver', 'barrel.beast+magazine.cartridge'),
        ('smallMachineGun', 'barrel.rocket+stock.shoulder+magazine.none'),
        ('pistol', 'magazine.hopper'),
        ('pumpShotgun', 'magazine.hopper+stock.wound'),
        ('pistol', 'barrel.rocket'),
        ('smallMachineGun', 'barrel.rockets+stock.shoulder+magazine.none'),
        ('sciFiRifle', 'barrel.rockets'),
        ('revolver', 'barrel.twin+stock.solid'),
        ('pumpShotgun', 'barrel.twin+stock.solid'),
        ('sciFiRifle', 'barrel.twin'),
        (
          'smallMachineGun',
          'gunBody.receiver+barrel.brake+stock.thumbhole+sights.longScope',
        ),
        ('pistol', 'barrel.brake+sights.longScope'),
        (
          'smallMachineGun',
          'gunBody.receiver+barrel.ribbed+magazine.belt+stock.block',
        ),
        ('pistol', 'barrel.ribbed'),
        ('sciFiRifle', 'barrel.rocket+stock.shoulder'),
      ]) {
        var gun = WeaponDesign(type);
        for (final one in mix.split('+')) {
          final [slot, id] = one.split('.');
          gun = gun.withPart(
            weaponPartsOf(WeaponSlot.values.byName(slot))
                .firstWhere((p) => p.id == id),
          );
        }
        final d = RealisticDesign.dressed(sex: sex)
            .withWeapon(WeaponCarry.rightHand, gun);
        await _check(sex.name, gun, _realistic(d), mix: ' $mix');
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
