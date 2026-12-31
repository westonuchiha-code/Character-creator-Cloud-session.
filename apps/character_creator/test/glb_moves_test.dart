// The character .glb carries the moves a game needs (EXPORTS.md,
// Animations): Juno's export has every expected clip, each keying the
// skeleton's joints, and engine3d's glTF reader loads them.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart' show seatedGlbParts;
import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves_vape.dart';
import 'package:character_creator/src/moves/moves.dart' show moveById;
import 'package:character_creator/src/moves/moves_remix.dart'
    show
        fieldHandoff,
        fieldLadderTop,
        fieldRoot,
        remixFieldClimb,
        remixFieldWorld;
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> extras0(Uint8List glb) =>
    _json(glb)['extras'] as Map<String, Object?>;

Map<String, Object?> _json(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Juno\'s .glb carries the game moves as named clips', () async {
    final watch = Stopwatch()..start();
    final glb = facetGlbJob((junoDesign.toJson(), FacetLook.ps1.index));
    final ms = watch.elapsedMilliseconds;
    // ignore: avoid_print
    print(
      'Juno .glb: ${glb.length} bytes, $ms ms, '
      '${glbMoveIds().length} clips',
    );
    final json = _json(glb);
    final anims = [for (final a in json['animations'] as List) a as Map];
    final names = [for (final a in anims) a['name'] as String];

    // Every battle and field move listed, under its move id, and after
    // each move posed for gear its bare-hands version (Juno carries
    // nothing): `<moveId>@unarmed`. Then the car seats' held poses
    // (EXPORTS.md, Car seats): `carSeat_<body>_<seat>`, every seat of
    // every car body.
    final model = buildModelJob((junoDesign.toJson(), FacetLook.ps1.index));
    final seated = seatedGlbParts(model);
    // (the leg bends, a tail's hinge and the cloth bones: cloth.dart)
    final extraJoints = ClothRig.of(model).extraNames.toSet();
    expect(names, [
      for (final id in glbMoveIds()) ...[
        id,
        if (hasLoadoutVariant(id, Loadout.unarmed)) '$id@unarmed',
      ],
      for (final c in seated.clips) c.name,
    ]);
    expect(seated.clips, isNotEmpty);
    // (and the driver moves in each car: EXPORTS.md, Driver moves)
    expect(
      seated.clips.every(
        (c) => c.name.startsWith('carSeat_') || c.name.startsWith('carDrive_'),
      ),
      isTrue,
    );
    expect(seated.clips.any((c) => c.name.startsWith('carDrive_')), isTrue);
    expect(names, contains('guard@unarmed'));
    expect(names, isNot(contains('walk@unarmed')));
    expect(
      names.toSet(),
      containsAll(<String>[
        'gearStance', 'battleIdle', 'attack', 'castMagic', 'heal', 'hit',
        'guard', 'dodgeStep', 'summon', 'victory', 'ko', 'revive',
        'limitOverdrive', 'idle', 'walk', 'run', 'jump', 'jumpBig', 'talk',
        'nod', 'wave', 'sit', 'sleep', 'openChest', //
      ]),
    );
    expect((extras0(glb)['clipSet'] as Map)['carried'], 'unarmed');
    expect(
      ((extras0(glb)['clipSet'] as Map)['idle'] as Map)['battle'],
      'battleIdle',
    );
    expect(names.length, names.toSet().length);
    // (No dances in the game set.)
    expect(names, isNot(contains('runningMan')));

    final nodes = json['nodes'] as List;
    final extras = json['extras'] as Map;
    final clips = extras['clips'] as Map;
    expect((extras['clipSet'] as Map)['naming'], 'moveId[@loadout]');
    expect((extras['clipSet'] as Map)['fps'], 30);
    for (final a in anims) {
      final name = a['name'] as String;
      final e = a['extras'] as Map;
      expect(clips[name], e, reason: name);
      // (a car seat's held pose: EXPORTS.md, Car seats; car_kit's own
      // tests check it)
      if (name.startsWith('carSeat_')) {
        expect(e['group'], 'carSeat', reason: name);
        continue;
      }
      // (a driver move in a car: car_kit's driver_moves_export_test)
      if (name.startsWith('carDrive_')) {
        expect(e['group'], 'carDrive', reason: name);
        continue;
      }
      expect(e['moveId'], name.split('@').first);
      expect(e['loadout'], name.contains('@') ? 'unarmed' : 'asCarried');
      expect(e['loop'], isA<bool>(), reason: name);
      expect(e['duration'] as num, greaterThan(0), reason: name);
      expect(e['group'], isA<String>(), reason: name);
      expect(e['scene'], anyOf('battle', 'field'), reason: name);
      expect(WeaponClassNames.all, contains(e['weaponClass']), reason: name);
      // Every joint turns in it (the hips also move), and the shield's
      // attach point (its turn on the strap); the extra joints, solved
      // from the pose, too.
      final targets = <String>{
        for (final c in a['channels'] as List)
          if ((c as Map)['target']['path'] == 'rotation')
            (nodes[c['target']['node'] as int] as Map)['name'] as String,
      };
      // (an energy attack's clip also keys where the attack starts)
      expect(targets.difference(extraJoints), {
        ...facetJoints,
        'shield_L',
        if (e['energy'] != null) 'energy_origin',
        // (the two monitors of a stack, in the clips that carry them)
        if (e['stack'] case {'nodes': final List two}) ...two,
      }, reason: name);
      expect(targets, containsAll(extraJoints), reason: name);
    }

    // The clips sidecar: every clip in the file's order, with its loop
    // flag and group (Godot drops glTF extras).
    final side = glbClipsSidecar(glb)!;
    final sc = (side['clips'] as List).cast<Map>();
    expect([for (final c in sc) c['name']], names);
    for (final c in sc) {
      final e = clips[c['name']] as Map;
      for (final k in ['loop', 'duration', 'group', 'weaponClass', 'loadout']) {
        expect(c[k], e[k], reason: '${c['name']} $k');
      }
    }
    expect(sc.firstWhere((c) => c['name'] == 'idle')['loop'], isTrue);
    expect(
      sc.firstWhere((c) => c['name'] == 'battleIdle')['role'],
      'battleIdle',
    );
    expect(side['clipSet'], extras['clipSet']);

    // engine3d reads them back: the same clips, on the skeleton's joints.
    final loaded = await loadGltfModel(glb, name: 'juno');
    expect(loaded.animations.keys.toSet(), names.toSet());
    for (final a in anims) {
      final name = a['name'] as String;
      final clip = loaded.animations[name]!;
      expect(clip.duration, closeTo((a['extras'] as Map)['duration'], 1e-3));
      final moved = {
        for (final c in clip.channels)
          if (c.path == AnimPath.rotation) c.target.name,
      };
      expect(moved, containsAll(facetJoints), reason: name);
    }
    // And the moves move: the walk swings the legs.
    final walk = loaded.animations['walk']!;
    final leg = walk.channels.firstWhere(
      (c) => c.target.name == 'upperLegL' && c.path == AnimPath.rotation,
    );
    final v = leg.values;
    var most = 0.0;
    for (var k = 4; k < v.length; k += 4) {
      most = [
        most,
        (v[k] - v[0]).abs(),
        (v[k + 3] - v[3]).abs(),
      ].reduce((a, b) => a > b ? a : b);
    }
    expect(most, greaterThan(0.05));
  });

  test("a crowd character exported the app's way has clips and a sidecar", () {
    final d = facetBaseDesigns.last;
    final glb = facetGlbJob((d.toJson(), FacetLook.ps1.index));
    final anims = _json(glb)['animations'] as List;
    expect(anims, isNotEmpty);
    final side = glbClipsSidecar(glb)!;
    expect((side['clips'] as List).length, anims.length);
  });

  test('vape magic: the wand spells, with the exhale effect cue', () {
    final d = junoDesign.withWeapon(
      WeaponCarry.rightHand,
      const WeaponDesign('steelPen'),
    );
    final model = buildModelJob((d.toJson(), FacetLook.ps1.index));
    final rig = facetRig(model);
    for (final (id, played, effect) in [
      ('castMagic', 'vapeCast', 'smoke_jet'),
      ('heal', 'vapeHeal', 'smoke_puff'),
      ('summon', 'vapeSummon', 'smoke_jet'),
      ('vapeCastBig', 'vapeCastBig', 'smoke_cloud_big'),
    ]) {
      final c = bakeGlbClip(
        id,
        rig,
        sword: true,
        loadout: Loadout.vape,
        named: id != played,
      );
      expect(c.name, id == played ? id : '$id@vape');
      final events = c.extras['events'] as List;
      expect(events, hasLength(1), reason: id);
      final e = events.single as Map;
      expect(e['effect'], effect);
      // (the spells from the cast point, in front of the face; the
      // summon blown up from the lips)
      expect(e['at'], vapeTiming[played]!.at);
      expect(
        (e['offset'] as List)[2],
        e['at'] == 'mouth' ? inInclusiveRange(0.08, 0.2) : greaterThan(0.28),
      );
      expect(e['t'], vapeTiming[played]!.exhale);
      expect((e['dir'] as List).length, 3);
      expect((e['offset'] as List).length, 3);
    }
    // Other loadouts keep their own magic, without cues; no vape spells.
    final staff = bakeGlbClip('castMagic', rig, loadout: Loadout.sword);
    expect(staff.extras.containsKey('events'), isFalse);
    expect(glbMoveIds(), isNot(contains('vapeCast')));
    expect(glbMoveIds(loadout: Loadout.vape), contains('vapeCastBig'));
    expect(hasLoadoutVariant('vapeCast', Loadout.vape), isFalse);
  });

  test('field moves say how the root moves', () {
    final model = buildModelJob((junoDesign.toJson(), FacetLook.ps1.index));
    final rig = facetRig(model);
    Map<String, Object?> e(String id) =>
        bakeGlbClip(id, rig, use: gameClips[id]).extras;
    // Loops on the spot: the floor's speed under a planted foot.
    expect(e('walk')['rootSpeed'] as num, closeTo(1.3, 0.05));
    expect(e('run')['rootSpeed'] as num, closeTo(3.6, 0.1));
    expect(e('walkBack')['rootSpeed'] as num, lessThan(-1));
    expect(e('push')['rootSpeed'] as num, inExclusiveRange(0.2, 0.8));
    expect(e('pull')['rootSpeed'] as num, inExclusiveRange(-0.8, -0.2));
    // Turns and skids move the body; the root follows at the end.
    expect(e('turnLeft')['rootTurnDegrees'], 90);
    expect(e('turnRight')['rootTurnDegrees'], -90);
    expect(e('turnAround')['rootTurnDegrees'], 180);
    expect((e('runStop')['rootOffset'] as List)[1] as num, greaterThan(0.3));
    expect((e('jumpBack')['rootOffset'] as List)[1] as num, lessThan(-0.15));
    expect((e('sitChair')['seatOffset'] as List)[1] as num, lessThan(-0.15));
    expect(e('idle').containsKey('rootSpeed'), isFalse);
    for (final id in fieldRoot.keys) {
      expect(gameClips[id]?.scene, 'field', reason: id);
    }
  });

  test('field moves 2: strafe, ladder, ledge, door, hand over', () {
    final model = buildModelJob((junoDesign.toJson(), FacetLook.ps1.index));
    final rig = facetRig(model);
    Map<String, Object?> e(String id) =>
        bakeGlbClip(id, rig, use: gameClips[id]).extras;
    for (final id in [
      'strafeLeft',
      'strafeRight',
      'ladderClimb',
      ...remixFieldClimb.map((m) => m.id),
      ...remixFieldWorld.map((m) => m.id),
    ]) {
      expect(gameClips[id]?.scene, 'field', reason: id);
    }
    expect(gameClips['strafeLeft']!.group, 'locomotion');
    expect(gameClips['ladderClimb']!.group, 'locomotion');
    expect(gameClips['ledgeClimbUp']!.group, 'world');
    expect(gameClips['doorOpen']!.group, 'world');
    expect(gameClips['giveItem']!.group, 'world');
    // Sideways: a speed along a direction (+X her left).
    final left = e('strafeLeft'), right = e('strafeRight');
    expect(left['rootSpeed'] as num, inExclusiveRange(0.3, 0.8));
    expect(left['rootDir'], [1, 0]);
    expect(right['rootDir'], [-1, 0]);
    expect(right['rootSpeed'], left['rootSpeed']);
    expect(left['loop'], isTrue);
    // Up a ladder; up and onto a ledge; through a door.
    final ladder = e('ladderClimb');
    expect(ladder['rootClimb'] as num, inExclusiveRange(0.3, 0.55));
    expect(ladder.containsKey('rootSpeed'), isFalse);
    final ledge = e('ledgeClimbUp');
    expect(ledge['rootRise'] as num, closeTo(1.7, 0.05));
    expect((ledge['rootOffset'] as List)[1] as num, greaterThan(0.3));
    final door = e('doorOpen');
    expect((door['rootOffset'] as List)[1] as num, greaterThan(0.7));
    expect((door['handleAt'] as List)[1] as num, inExclusiveRange(0.8, 1.1));
    // Give and receive hand over at the same moment, at chest height.
    final give = e('giveItem'), take = e('receiveItem');
    expect(give['handoffAt'], fieldHandoff);
    expect(take['handoffAt'], fieldHandoff);
    expect(give['duration'], take['duration']);
    for (final x in [give, take]) {
      final p = x['handoffPoint'] as List;
      expect(p[1] as num, inExclusiveRange(0.9, 1.2));
      expect(p[2] as num, inExclusiveRange(0.25, 0.5));
    }
  });

  test('field moves 3: off a ladder top, pull a door', () {
    final model = buildModelJob((junoDesign.toJson(), FacetLook.ps1.index));
    final rig = facetRig(model);
    Map<String, Object?> e(String id) =>
        bakeGlbClip(id, rig, use: gameClips[id]).extras;
    expect(gameClips['ladderClimbTop']!.scene, 'field');
    expect(gameClips['ladderClimbTop']!.group, 'locomotion');
    expect(gameClips['doorPull']!.scene, 'field');
    expect(gameClips['doorPull']!.group, 'world');
    expect(remixFieldClimb.map((m) => m.id), contains('ladderClimbTop'));
    expect(remixFieldWorld.map((m) => m.id), contains('doorPull'));
    // Off the top: up onto the floor and a little ahead, once.
    final top = e('ladderClimbTop');
    expect(top['loop'], isFalse);
    expect(top['rootRise'] as num, closeTo(fieldLadderTop, 0.05));
    final on = top['rootOffset'] as List;
    expect((on[0] as num).abs(), lessThan(0.05));
    expect(on[1] as num, inExclusiveRange(0.3, 0.6));
    // It starts on the loop's pose exactly (loop -> top chains).
    final loop = moveById('ladderClimb')!.keys.first.$2;
    final first = moveById('ladderClimbTop')!.keys.first.$2;
    expect(first.keys.toSet(), loop.keys.toSet());
    for (final j in loop.keys) {
      expect(first[j], loop[j], reason: j);
    }
    // Pulled: the handle at hand height ahead, stepped back, then through.
    final pull = e('doorPull');
    expect(pull['loop'], isFalse);
    final handle = pull['handleAt'] as List;
    expect(handle[1] as num, inExclusiveRange(0.8, 1.1));
    expect(handle[2] as num, inExclusiveRange(0.2, 0.45));
    final through = pull['rootOffset'] as List;
    expect(through[1] as num, greaterThan(0.7));
    expect((through[0] as num).abs(), lessThan(0.05));
  });

  test('field loops close cleanly', () {
    // The step over a loop's seam is no bigger than its other steps.
    for (final id in ['strafeLeft', 'strafeRight', 'ladderClimb']) {
      final m = moveById(id)!;
      final keys = m.keys;
      expect(m.loop, isTrue, reason: id);
      double step(
        Map<String, (double, double, double)> a,
        Map<String, (double, double, double)> b,
      ) {
        var most = 0.0;
        for (final j in a.keys) {
          final p = a[j]!, q = b[j] ?? p;
          for (final v in [p.$1 - q.$1, p.$2 - q.$2, p.$3 - q.$3]) {
            if (v.abs() > most) most = v.abs();
          }
        }
        return most;
      }

      var biggest = 0.0;
      for (var k = 0; k + 2 < keys.length; k++) {
        biggest = math.max(biggest, step(keys[k].$2, keys[k + 1].$2));
      }
      final seam = step(keys[keys.length - 2].$2, keys.last.$2);
      expect(step(keys.first.$2, keys.last.$2), 0, reason: id);
      expect(seam, lessThanOrEqualTo(biggest * 1.2 + 1e-9), reason: id);
    }
  });

  test('limit breaks: each loadout its own flourish, with hit cues', () {
    final model = buildModelJob((junoDesign.toJson(), FacetLook.ps1.index));
    final rig = facetRig(model);
    for (final id in ['limitOverdrive', 'limitWildWings']) {
      final seen = <String>{};
      for (final l in Loadout.values) {
        expect(hasLoadoutVariant(id, l), isTrue, reason: '$id@${l.name}');
        final c = bakeGlbClip(id, rig, sword: true, loadout: l, named: true);
        expect(c.name, '$id@${l.name}');
        expect(c.extras['loop'], isFalse);
        final d = c.extras['duration'] as num;
        expect(d, inInclusiveRange(3, 5), reason: c.name);
        final events = (c.extras['events'] as List).cast<Map>();
        final hits = [
          for (final e in events)
            if (e['event'] == 'hit') e['t'] as num,
        ];
        expect(hits.length, greaterThanOrEqualTo(3), reason: c.name);
        expect(hits.every((t) => t > 0 && t < d), isTrue);
        final smoke = events.where((e) => e['at'] == 'castPoint').toList();
        if (l == Loadout.vape) {
          expect(smoke.first['effect'], 'smoke_cloud_big');
          expect((smoke.first['offset'] as List).length, 3);
        } else {
          expect(smoke, isEmpty);
        }
        seen.add(c.extras['label'] as String);
      }
      expect(seen.length, Loadout.values.length, reason: id);
    }
  });

  test("a strapped shield's turn is baked on shield_L, upright", () {
    final d = junoDesign
        .withWeapon(WeaponCarry.rightHand, const WeaponDesign('shortSword'))
        .withWeapon(WeaponCarry.leftForearm, const WeaponDesign('roundShield'));
    final model = buildModelJob((d.toJson(), FacetLook.ps1.index));
    final rig = facetRig(model);
    var turned = false;
    for (final id in ['guard', 'battleIdle', 'walk']) {
      final c = bakeGlbClip(
        id,
        rig,
        sword: true,
        shield: true,
        loadout: Loadout.swordShield,
      );
      final t = c.attachRotations['shield_L']!;
      expect(t.length, c.times.length * 4);
      for (var k = 0; k < c.times.length; k++) {
        var arm = Quaternion.identity();
        for (final j in shieldArmChain) {
          final r = c.rotations[j]!;
          arm =
              arm *
              Quaternion(r[k * 4], r[k * 4 + 1], r[k * 4 + 2], r[k * 4 + 3]);
        }
        final turn = Quaternion(
          t[k * 4],
          t[k * 4 + 1],
          t[k * 4 + 2],
          t[k * 4 + 3],
        );
        if (turn.w.abs() < 0.999) turned = true;
        // In the turned shield's frame, world up has no Z: the shield
        // stands the right way up (when the fore arm is not upright).
        final up = (arm * turn)..normalize();
        final u = up.asRotationMatrix().transposed().transform(
          Vector3(0, 1, 0),
        );
        if (u.y * u.y + u.z * u.z > 0.04) {
          expect(u.z.abs(), lessThan(1e-3), reason: '$id key $k');
          expect(u.y, greaterThan(0), reason: '$id key $k');
        }
      }
    }
    expect(turned, isTrue);
  });

  test('an export with the largest shield bakes the arm held out, as the '
      'stage holds it', () {
    final d = junoDesign
        .withWeapon(WeaponCarry.rightHand, const WeaponDesign('shortSword'))
        .withWeapon(
          WeaponCarry.leftForearm,
          const WeaponDesign('kiteShield', '', '', {}, {'shape.size': 1.35}),
        );
    final big = carriedBigness(d);
    expect(big.left, greaterThan(0.9));
    expect(carriedBigness(junoDesign).left, 0);
    final model = buildModelJob((d.toJson(), FacetLook.ps1.index));
    final rig = facetRig(model);
    FacetClip bake(double bigLeft) => bakeGlbClip(
      'battleIdle',
      rig,
      sword: true,
      shield: true,
      loadout: Loadout.swordShield,
      bigRight: big.right,
      bigLeft: bigLeft,
    );
    // The upper arm that carries the shield turns away from the body.
    final plain = bake(0).rotations['upperArmL']!;
    final held = bake(big.left).rotations['upperArmL']!;
    var most = 0.0;
    for (var i = 0; i < plain.length; i += 4) {
      final dot =
          (plain[i] * held[i] +
                  plain[i + 1] * held[i + 1] +
                  plain[i + 2] * held[i + 2] +
                  plain[i + 3] * held[i + 3])
              .abs();
      if (1 - dot > most) most = 1 - dot;
    }
    expect(most, greaterThan(1e-3));
    // The export's clips are baked that way.
    final clips = glbClips(
      model,
      sword: true,
      shield: true,
      loadout: Loadout.swordShield,
      bigRight: big.right,
      bigLeft: big.left,
    );
    final idle = clips.firstWhere((c) => c.name == 'battleIdle');
    expect(idle.rotations['upperArmL'], held);
  });

  test('variants are named <moveId>@<loadout>', () {
    expect(clipName('guard'), 'guard');
    expect(clipName('guard', Loadout.sword), 'guard@sword');
    expect(clipName('guard', Loadout.dualSword), 'guard@dualSword');
    expect(clipName('guard', Loadout.swordShield), 'guard@swordShield');
  });

  test('each loadout writes its own variants; punch is a one-off', () {
    expect(hasLoadoutVariant('guard', Loadout.dualSword), isTrue);
    expect(hasLoadoutVariant('attack', Loadout.vape), isFalse);
    expect(hasLoadoutVariant('castMagic', Loadout.vape), isTrue);
    expect(hasLoadoutVariant('walk', Loadout.sword), isFalse);
    expect(moveById('punch')!.loop, isFalse);
    for (final l in Loadout.values) {
      final set = glbClipSet(
        all: false,
        sword: true,
        shield: false,
        loadout: l,
      );
      final c = set['clipSet'] as Map;
      expect(c['carried'], l.name);
      expect((c['idle'] as Map)['battleVariant'], 'battleIdle@${l.name}');
    }
  });

  test('a second sword in the left hand is saved and loaded', () {
    const sword = WeaponDesign('shortSword', 'steel');
    const shield = WeaponDesign('roundShield');
    final d = junoDesign
        .withWeapon(WeaponCarry.rightHand, sword)
        .withLeftHand(sword);
    expect(d.leftHand, sword);
    expect(designLoadout(d), Loadout.dualSword);
    final back = CharacterDesign.fromJson(d.toJson());
    expect(back.leftHand?.type, 'shortSword');
    expect(back.validate(), isEmpty);
    // A shield and a left sword take each other's place.
    final s = d.withWeapon(WeaponCarry.leftForearm, shield);
    expect(s.leftHand, isNull);
    expect(designLoadout(s), Loadout.swordShield);
    expect(s.withLeftHand(sword).leftArm, isNull);
    // A wand is no left-hand sword.
    final wand = CharacterDesign.fromJson({
      ...d.toJson(),
      'weapons': {
        'right': const WeaponDesign('steelPen').toJson(),
        'leftHand': const WeaponDesign('steelPen').toJson(),
      },
    });
    expect(wand.leftHand, isNull);
    expect(designLoadout(wand), Loadout.vape);
  });
}

/// The weapon class names a clip may carry.
abstract final class WeaponClassNames {
  static const all = ['sword', 'swordShield', 'staff', 'unarmed'];
}
