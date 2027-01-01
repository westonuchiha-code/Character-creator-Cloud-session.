// Two monitors carried (moves_everyday_stack.dart): the pair stands on the
// hands, clear of every regular body, all through; it leaves the arms at
// its marked moment and comes to rest on the floor; and all of it is in the
// exported files (EXPORTS.md "Carrying a stack").
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/held_props.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_everyday.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/moves/stack_track.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_creator/src/stack_export.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart' show objectPart, roomObjectType;

import 'equip_fit_common.dart' show equipBases;

const _run = 'runCrash', _up = 'stackGetUp', _down = 'stackKnockedOver';

Map<String, Object?> _json(Uint8List glb) => (jsonDecode(
  utf8.decode(
    glb.sublist(
      20,
      20 + ByteData.sublistView(glb).getUint32(12, Endian.little),
    ),
  ),
) as Map).cast();

Character _rig(CharacterDesign d) =>
    facetRig(FacetModel.build(d.toSpec(), FacetLook.ps1), skinned: true);

/// How deep [p] (base figure metres) is in the monitor at [m].
double _into(StackPlace m, double k, Vector3 p) {
  final q = stackTurned(m.turn.inverted(), p - m.at) / k;
  if (q.y < 0 || q.y > stackTall) return 0;
  if (q.z >= stackCabinet) {
    return [
      stackWide / 2 - q.x.abs(),
      q.y,
      stackTall - q.y,
      stackFront - q.z,
    ].reduce(math.min);
  }
  final u = (q.z - stackBack) / (stackCabinet - stackBack);
  if (u < 0) return 0;
  return [
    (0.09 + 0.04 * u) * stackBigger - q.x.abs(),
    q.y - (0.07 - 0.05 * u) * stackBigger,
    (0.22 + 0.03 * u) * stackBigger - q.y,
    q.z - stackBack,
  ].reduce(math.min);
}

/// The deepest any of [rig]'s skin goes into the pair in [clip], by what
/// hangs it: the body, an arm.
({double body, double arm}) _clash(Character rig, AnimationClip clip) {
  final track = stackTracks[clip]!;
  var body = 0.0, arm = 0.0;
  final owners = {
    for (final n in rig.root.children)
      if (n.skin != null && n.mesh != null)
        n: stackOwners(n.skin!, n.mesh!.vertexCount),
  };
  for (var t = 0.0; t < clip.duration; t += 0.1) {
    clip.apply(t);
    updateSkins(rig.root);
    final pair = track.at(t, stackWorlds(rig.root));
    for (final MapEntry(key: n, value: on) in owners.entries) {
      final p = n.mesh!.positions;
      for (var v = 0; v < on.length; v++) {
        final at = Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]);
        for (final m in [pair.low, pair.high]) {
          final d = _into(m, track.k, at);
          if (d <= 0) continue;
          if (on[v].contains('Arm') || on[v].startsWith('hand')) {
            arm = math.max(arm, d);
          } else {
            body = math.max(body, d);
          }
        }
      }
    }
  }
  return (body: body, arm: arm);
}

void main() {
  final regular = <(String, Character Function())>[
    for (final b in equipBases)
      if (!b.$1.startsWith('Mini') && !b.$1.startsWith('Extreme'))
        (b.$1, () => _rig(b.$2)),
    for (final sex in RealisticSex.values)
      (
        'realistic ${sex.name}',
        () => realisticRig(RealisticBody.build(RealisticDesign(sex: sex))),
      ),
  ];

  for (final (name, make) in regular) {
    test('$name: the stack is on the hands and clear of the body', () {
      final rig = make();
      for (final id in stackMoves) {
        final clip = buildClip(moveById(id)!, rig);
        final track = stackTracks[clip]!;
        final deep = _clash(rig, clip);
        expect(deep.body, lessThan(0.01), reason: '$id: in the body');
        expect(deep.arm, lessThan(0.025), reason: '$id: in an arm');
        // The left hand is under the lower one as long as it is held.
        final until = track.play.release ?? clip.duration;
        for (var t = 0.0; t < until; t += 0.2) {
          clip.apply(t);
          final w = stackWorlds(rig.root);
          final low = track.at(t, w).low;
          final hand = w['handL']!.getTranslation();
          final q = stackTurned(low.turn.inverted(), hand - low.at) / track.k;
          expect(q.x.abs(), inInclusiveRange(0.1, 0.33), reason: '$id $t');
          expect(q.y, inInclusiveRange(-0.12, 0.08), reason: '$id $t');
        }
      }
    });
  }

  test('the near miss: the right hand catches the upper one, then is back', () {
    for (final (name, make) in regular) {
      final rig = make();
      final clip = buildClip(moveById('stackNearMiss')!, rig);
      final track = stackTracks[clip]!;
      Vector3 inside(double t, {required bool upper}) {
        clip.apply(t);
        final w = stackWorlds(rig.root), pair = track.at(t, w);
        final m = upper ? pair.high : pair.low;
        final hand = w['handR']!.getTranslation();
        return stackTurned(m.turn.inverted(), hand - m.at) / track.k;
      }

      for (final t in [0.0, clip.duration - 1e-3]) {
        final q = inside(t, upper: false);
        expect(q.y, inInclusiveRange(-0.12, 0.08), reason: '$name $t');
        // (The lower one faces him: his right is its left.)
        expect(q.x, inInclusiveRange(0.1, 0.33), reason: '$name $t');
      }
      // Caught: at its right side, between its foot and its top.
      final q = inside(1.1, upper: true);
      expect(q.x, inInclusiveRange(-0.3, -stackWide / 2), reason: name);
      expect(q.y, inInclusiveRange(-0.05, stackTall), reason: name);
    }
  });

  test('let go, both come to rest on the floor and stay there', () {
    final rig = _rig(keiDesign);
    final clip = buildClip(moveById(_down)!, rig);
    final track = stackTracks[clip]!;
    Vector3 lowest(StackPlace p) {
      var low = Vector3(0, double.infinity, 0);
      for (final x in const [-stackWide / 2, stackWide / 2]) {
        for (final y in const [0.0, stackTall]) {
          for (final z in const [stackCabinet, stackFront]) {
            final v = p.at + stackTurned(p.turn, Vector3(x, y, z) * track.k);
            if (v.y < low.y) low = v;
          }
        }
      }
      return low;
    }

    StackPair at(double t) {
      clip.apply(t);
      return track.at(t, stackWorlds(rig.root));
    }

    // (No jump as they leave the hands.)
    final free = track.play.release!;
    final a = at(free - 1e-3), b = at(free + 1e-3);
    expect((a.low.at - b.low.at).length, lessThan(0.02));
    expect((a.high.at - b.high.at).length, lessThan(0.02));
    for (var t = free; t < clip.duration; t += 0.05) {
      final p = at(t);
      expect(lowest(p.low).y, greaterThan(-0.002), reason: '$t');
      expect(lowest(p.high).y, greaterThan(-0.002), reason: '$t');
    }
    final end = at(clip.duration - 1e-3), before = at(clip.duration - 0.3);
    for (final (p, q) in [(end.low, before.low), (end.high, before.high)]) {
      expect(lowest(p).y.abs(), lessThan(0.01));
      expect((p.at - q.at).length, lessThan(1e-3));
      // Ahead of where he stood, not behind him.
      expect(p.at.z, greaterThan(0.2));
    }
  });

  test('one move goes on from another', () {
    final rig = _rig(keiDesign);
    Map<String, Vector3> pose(String id, double t) {
      final clip = buildClip(moveById(id)!, rig);
      clip.apply(t < 0 ? clip.duration - 1e-4 : t);
      return {
        for (final e in stackWorlds(rig.root).entries)
          if (rig.joints.containsKey(e.key)) e.key: e.value.getTranslation(),
      };
    }

    void same(Map<String, Vector3> a, Map<String, Vector3> b, String what) {
      for (final j in a.keys) {
        expect((a[j]! - b[j]!).length, lessThan(0.05), reason: '$what: $j');
      }
    }

    same(pose('stackStand', 0), pose('stackNearMiss', 0), 'stand, near miss');
    same(pose('stackStand', 0), pose('stackNearMiss', -1), 'and back');
    same(pose(_down, -1), pose(_up, 0), 'down, up');
  });

  test('in the files: the nodes keyed, the clip data, the monitor', () {
    final rig = _rig(junoDesign);
    final model = FacetModel.build(junoDesign.toSpec(), FacetLook.ps1);
    final glb = exportFacetGlb(
      model,
      clips: [for (final id in everydayStack) bakeGlbClip(id.id, rig)],
    );
    final json = _json(glb);
    final nodes = (json['nodes']! as List).cast<Map>();
    final hips = nodes.firstWhere((n) => n['name'] == 'hips');
    final at = {
      for (final name in stackNodes)
        name: nodes.indexWhere((n) => n['name'] == name),
    };
    for (final i in at.values) {
      expect(i, greaterThan(0));
      expect(hips['children'], contains(i));
    }
    final anims = {
      for (final a in (json['animations']! as List).cast<Map>()) a['name']: a,
    };
    for (final e in everydayStack) {
      final a = anims[e.id]!;
      final keyed = {
        for (final c in (a['channels'] as List).cast<Map>())
          ((c['target'] as Map)['node'], (c['target'] as Map)['path']),
      };
      final extras = a['extras'] as Map;
      for (final i in at.values) {
        for (final path in ['translation', 'rotation']) {
          expect(keyed.contains((i, path)), e.stack != null, reason: e.id);
        }
      }
      expect(extras.containsKey('stack'), e.stack != null);
      if (e.stack == null) continue;
      final stack = extras['stack'] as Map;
      expect(stack['nodes'], stackNodes);
      expect((stack['fit'] as Map)['marker'], 'green', reason: e.id);
      expect([
        for (final p in (extras['props'] as List).cast<Map>()) p['attach'],
      ], stackNodes);
      // (Open hands under it, no fists.)
      expect((extras['hands'] as Map).values, isNot(contains('fist')));
    }
    expect((anims['stackWalk']!['extras'] as Map)['rootSpeed'], isPositive);
    final gone = ((anims[_down]!['extras'] as Map)['stack'] as Map)['release'];
    expect((gone as Map)['at'], 0.2);
    for (final name in stackNodes) {
      final one = gone[name] as Map;
      // (Up and ahead, away from him.)
      expect((one['velocity'] as List)[1], isPositive);
      expect(one['lands'], greaterThan(0.5));
    }
    final cues = [
      for (final c
          in ((anims[_run]!['extras'] as Map)['everyday'] as Map)['cues']
              as List)
        (c as Map)['name'],
    ];
    expect(cues, ['hit', 'land', 'up']);

    // The monitor beside it, with its pictures, as big as it is held.
    final files = {
      for (final (suffix, bytes) in propFiles(junoDesign.toSpec(), [
        'stackWalk',
      ]))
        suffix: bytes,
    };
    final prop = _json(files[stackFileSuffix]!);
    expect((prop['images']! as List).length, greaterThanOrEqualTo(4));
    final size = ((prop['extras']! as Map)['size'] as List).cast<num>();
    final k = everydayScale(rig);
    expect(size[0], closeTo(stackWide * k, 0.01));
    expect(size[1], closeTo(stackTall * k, 0.01));
    // The room's own monitor, put there `objectScale` times as big, is the
    // same size, however big the Room Creator makes it.
    final stack = (anims['stackWalk']!['extras'] as Map)['stack'] as Map;
    final roomTall = objectPart(roomObjectType(stack['object'] as String)!).all
        .where((p) => p.mesh != null)
        .fold(0.0, (top, p) => math.max(top, p.mesh!.bounds[4]));
    expect(
      roomTall * (stack['objectScale'] as num),
      closeTo((stack['size'] as List)[1] as num, 0.002),
    );
    expect(propFiles(junoDesign.toSpec(), ['walk']), isEmpty);
  });

  test('a file without them has no such nodes', () {
    final rig = _rig(junoDesign);
    final json = _json(
      exportFacetGlb(
        FacetModel.build(junoDesign.toSpec(), FacetLook.ps1),
        clips: [bakeGlbClip('walk', rig)],
      ),
    );
    final names = [for (final n in json['nodes']! as List) (n as Map)['name']];
    expect(names, isNot(contains(stackNodes.first)));
  });

  test("in a realistic character's file too, with its monitor", () async {
    const design = RealisticDesign();
    final glb = realisticGlbJob((design.toJson(), const [_down], false, 64));
    final model = await loadGltfModel(glb, name: 'r');
    final clip = model.animations[_down]!;
    Vector3 place(String node, double t) {
      clip.apply(t);
      return stackWorlds(model.node)[node]!.getTranslation();
    }

    // (Held before the chest, then on the floor ahead of him.)
    expect(place(stackNodes[0], 0).y, greaterThan(0.8));
    expect(place(stackNodes[1], 0).y, greaterThan(1.1));
    for (final n in stackNodes) {
      final end = place(n, clip.duration - 1e-3);
      expect(end.y, lessThan(0.45));
      expect(end.z, greaterThan(0.2));
    }
    final props = realisticPropsJob((design.toJson(), true));
    expect(props.where((p) => p.$1 == stackFileSuffix), hasLength(1));
    final prop = _json(props.firstWhere((p) => p.$1 == stackFileSuffix).$2);
    expect((prop['extras']! as Map)['prop'], stackPropId);
  });

  test('a small NPC body is marked, not mended', () {
    final short = equipBases.firstWhere(
      (b) => b.$1 == 'Extreme sliders, short',
    );
    final clip = bakeGlbClip('stackWalk', _rig(short.$2));
    final fit = (clip.extras['stack']! as Map)['fit'] as Map;
    expect(fit['marker'], 'red');
    expect(fit['blocks'], isFalse);
  });
}
