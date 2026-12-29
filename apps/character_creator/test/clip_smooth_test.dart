// No clip has a joint that jumps: every move the export writes, on every
// base and size, played at the export's own frames.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/gear_moves.dart'
    show gearBigness, gearMove;
import 'package:character_creator/src/moves/moves.dart'
    show Move, moveById, restPose;
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/moves/steady_arms.dart' show handJumps;
import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'npc_bodies.dart';
import 'equip_fit_common.dart' show equipBases;

/// The turn between frames [i] and [k] of [r], degrees.
double _turn(Float32List r, int i, int k) {
  var dot = 0.0;
  for (var a = 0; a < 4; a++) {
    dot += r[i * 4 + a] * r[k * 4 + a];
  }
  return 2 * math.acos(dot.abs().clamp(0.0, 1.0)) * 180 / math.pi;
}

/// The jumps (over 25 degrees; a quick wrist's flick is not one) of a joint's rotations [r]: a frame it is thrown out to and
/// straight back from (`spike`), and one it gets to in a single step
/// while it hardly moves on either side (`snap`): (frame, degrees, what).
List<(int, double, String)> jumpsOf(Float32List r) {
  final n = r.length ~/ 4;
  final out = <(int, double, String)>[];
  for (var i = 1; i + 1 < n; i++) {
    final a = _turn(r, i - 1, i), b = _turn(r, i, i + 1);
    if (math.min(a, b) > 25 && _turn(r, i - 1, i + 1) < math.min(a, b) * 0.6) {
      out.add((i, math.min(a, b), 'spike'));
    }
    final before = i >= 2 ? _turn(r, i - 2, i - 1) : 0.0;
    if (a > 45 && math.max(before, b) < a * 0.25) out.add((i, a, 'snap'));
  }
  return out;
}

/// Jumps that are not a fault of the clip.
bool _known(String id, String joint) =>
    // A pop and a half turn on the spot in two frames, measured from a
    // dancer: the hips spin and the limbs hang back.
    id.startsWith('breakPop') ||
    // The throw itself: the arm whips from beside the body to straight
    // ahead in a tenth of a second.
    ((id == 'energyFire' || id == 'energyBlast') &&
        joint.startsWith('lowerArm'));

/// How far the hand of [side] goes from [t0] to [t1] in the keys of [move]
/// itself (with the gear it is written for), nothing of them fitted to the figure [rig]: a jump back
/// flings the arms up in a frame on every body, and a dance measured from a
/// dancer is as quick as the dancer was.
double _asKeyed(Move move, String side, Character rig, double t0, double t1) {
  final keys = move.keys;
  Vector3 at(double t) {
    var i = keys.lastIndexWhere((k) => k.$1 <= t + 1e-9);
    i = i.clamp(0, math.max(0, keys.length - 2));
    final k = math.min(i + 1, keys.length - 1);
    final long = keys[k].$1 - keys[i].$1;
    final x = long > 0 ? ((t - keys[i].$1) / long).clamp(0.0, 1.0) : 0.0;
    restPose(rig);
    for (final j in ['upperArm$side', 'lowerArm$side']) {
      Quaternion of(int n) {
        final e = keys[n].$2[j] ?? (0.0, 0.0, 0.0);
        final r = rig.rest[j] ?? (0.0, 0.0, 0.0);
        return euler(r.$1 + e.$1, r.$2 + e.$2, r.$3 + e.$3);
      }

      final a = of(i), b = of(k);
      final s = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w < 0 ? -1 : 1;
      rig.joints[j]!.rotation = Quaternion(
        a.x + (b.x * s - a.x) * x,
        a.y + (b.y * s - a.y) * x,
        a.z + (b.z * s - a.z) * x,
        a.w + (b.w * s - a.w) * x,
      )..normalize();
    }
    final w = <String, Matrix4>{};
    for (final child in rig.root.children) {
      child.visit(Matrix4.identity(), (n, m) => w[n.name] = m.clone());
    }
    return Matrix4.inverted(w['chest']!)
        .transformed3(w['hand$side']!.getTranslation());
  }

  final far = (at(t1) - at(t0)).length;
  restPose(rig);
  return far;
}

/// Where the hand of each side goes in [clip] on [rig], seen from the
/// chest, and the frames it gets to in a single step while it hardly moves
/// on either side.
List<(String, int, double)> _handJumps(FacetClip clip, Character rig) {
  final size = rig.hipsY / 0.865, n = clip.rotations['hips']!.length ~/ 4;
  final at = {'handL': <Vector3>[], 'handR': <Vector3>[]};
  for (var i = 0; i < n; i++) {
    for (final e in clip.rotations.entries) {
      final v = e.value;
      rig.joints[e.key]!.rotation = Quaternion(
        v[i * 4],
        v[i * 4 + 1],
        v[i * 4 + 2],
        v[i * 4 + 3],
      );
    }
    final w = <String, Matrix4>{};
    for (final child in rig.root.children) {
      child.visit(Matrix4.identity(), (n, m) => w[n.name] = m.clone());
    }
    final back = Matrix4.inverted(w['chest']!);
    for (final e in at.entries) {
      e.value.add(back.transformed3(w[e.key]!.getTranslation()));
    }
  }
  restPose(rig);
  return [
    for (final e in at.entries)
      for (final i in handJumps([
        0,
        for (var i = 1; i < n; i++) (e.value[i] - e.value[i - 1]).length,
      ], 0.07 * size))
        (e.key, i, (e.value[i] - e.value[i - 1]).length),
  ];
}

/// Whether [clip] says itself (its `armFit`) that the arm of [joint] jumps
/// at frame [i].
bool _told(FacetClip clip, String joint, int i) {
  final fit = clip.extras['armFit'] as Map?;
  return [
    for (final c in (fit?['conflicts'] as List?) ?? const [])
      if ((c as Map)['part'] ==
              (joint.endsWith('L') ? 'left arm' : 'right arm') &&
          ((c['at'] as double) - i / glbClipFps).abs() < 0.05)
        c,
  ].isNotEmpty;
}

/// The jumps in [clips], as text.
List<String> _found(
  Iterable<(String, FacetClip)> clips,
  Character rig, [
  Loadout? loadout,
]) => [
  for (final (id, clip) in clips) ...[
    for (final e in clip.rotations.entries)
      if (!_known(id, e.key))
        for (final (i, deg, what) in jumpsOf(e.value))
          if (!_told(clip, e.key, i))
            '${clip.name} ${e.key}: $what of ${deg.round()} degrees at '
                '${(i / glbClipFps).toStringAsFixed(2)} s',
    // (the throw of an energy ball is as quick for the hand)
    if (!_known(id, 'lowerArm'))
      for (final (joint, i, far) in _handJumps(clip, rig))
        if (!_told(clip, joint, i) &&
            _asKeyed(
                  gearMove(moveById(id)!, loadout: loadout),
                  joint.substring(4),
                  rig,
                  (i - 1) / glbClipFps,
                  i / glbClipFps,
                ) <
                far * 0.5)
          '${clip.name} $joint: ${(far * 1000).round()} mm in one frame at '
              '${(i / glbClipFps).toStringAsFixed(2)} s',
  ],
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final bases = <(String, Character Function())>[
    for (final (name, design) in equipBases)
      (
        name,
        () => facetRig(
          FacetModel.build(design.toSpec(), FacetLook.ps1),
          skinned: true,
        ),
      ),
    for (final sex in RealisticSex.values)
      (
        'Realistic ${sex.name}',
        () => realisticRig(
          RealisticBody.build(RealisticDesign(name: 'r', sex: sex)),
        ),
      ),
  ];
  for (final (name, make) in bases) {
    bodyTest(name, '$name: no joint and no hand jumps in any clip', () {
      final rig = make();
      final clips = [
        for (final id in glbMoveIds(all: true, loadout: Loadout.vape))
          (id, bakeGlbClip(id, rig)),
      ];
      expect(_found(clips, rig), isEmpty);
      // Only the shortest body there is has arms that cannot get round it,
      // and only in a few moves.
      final told = [
        for (final (id, clip) in clips)
          if (clip.extras.containsKey('armFit')) id,
      ];
      if (name == 'Extreme sliders, short') {
        expect(told.length, lessThanOrEqualTo(3), reason: '$told');
      } else {
        expect(told, isEmpty);
      }
    });
  }
  for (final base in facetBaseDesigns) {
    test('${base.name}: nor with any gear in the hands', () {
      final model = FacetModel.build(base.toSpec(), FacetLook.ps1);
      final rig = facetRig(model, skinned: true);
      expect([
        for (final l in Loadout.values)
          ..._found(
            [
              for (final id in glbMoveIds(all: true, loadout: l))
                if (hasLoadoutVariant(id, l))
                  (id, bakeGlbClip(id, rig, loadout: l, named: true)),
            ],
            rig,
            l,
          ),
      ], isEmpty);
    });
  }

  // (A wand in the hand used to throw Confused's arm 100 to 120 degrees
  // round in one frame, at 2.03 s, on every body: a turn at a quarter turn
  // read back wrong, `turns.dart`.)
  test('Confused with a wand in the hand turns the arm no more than without, '
      'in the .glb', () async {
    double most(Channel c) => [
      for (var i = 1; i < c.values.length ~/ 4; i++) _turn(c.values, i - 1, i),
    ].reduce(math.max);
    for (final (name, design) in equipBases) {
      final spec = design.toSpec();
      final model = FacetModel.holding(
        spec,
        FacetLook.ps1,
        right: true,
        left: false,
      );
      Future<Map<String, double>> turns(WeaponDesign? wand) async {
        final rig = facetRig(model, skinned: true);
        var big = 0.0;
        if (wand != null) {
          final made = buildWeaponModel(wand)!;
          big = gearBigness(made);
          rig.joints['handR']!.add(
            Node(name: 'weapon ${made.type.id}', mesh: made.mesh)
              ..position = swordGripOffset(spec)
              ..rotation = Quaternion.axisAngle(Vector3(1, 0, 0), swordSeat)
              ..scale = Vector3.all(weaponScale(spec)),
          );
        }
        final file = await loadGltfModel(
          exportFacetGlb(
            model,
            clips: [
              bakeGlbClip(
                'confused',
                rig,
                sword: true,
                loadout: Loadout.vape,
                bigRight: big,
              ),
            ],
            faces: false,
          ),
          name: 'file',
        );
        return {
          for (final c in file.animations.values.single.channels)
            if (c.path == AnimPath.rotation &&
                const {
                  'upperArmR',
                  'lowerArmR',
                  'handR',
                }.contains(c.target.name))
              c.target.name: most(c),
        };
      }

      final bare = await turns(null);
      expect(bare, contains('upperArmR'));
      for (final (what, wand) in [
        ('slim stick', const WeaponDesign('carbonStick')),
        ('skull box', const WeaponDesign('skullBox')),
        (
          'big skull box',
          const WeaponDesign('skullBox', '', '', {}, {'body.size': 1.6}),
        ),
        (
          'largest axe wand',
          const WeaponDesign('axeWand', '', '', {}, {
            'body.size': 2.2,
            'body.length': 1.4,
          }),
        ),
      ]) {
        final held = await turns(wand);
        for (final MapEntry(:key, :value) in held.entries) {
          expect(
            value,
            lessThan((bare[key] ?? 0) + 6),
            reason: '$name, $what: $key',
          );
        }
      }
    }
  });
  test(
    'a written .glb carries the arms steadied, and says where one is not',
    () async {
      CharacterDesign of(String name) =>
          equipBases.firstWhere((b) => b.$1 == name).$2;
      // The big Mini: its throwing arm and its thrust, read back.
      final glb = facetGlbJob((
        of('Mini frame, big').toJson(),
        FacetLook.ps1.index,
      ));
      final model = await loadGltfModel(glb, name: 'mini');
      for (final id in ['throwWindup', 'energyHand', 'energyFinger', 'talk']) {
        final clip = model.animations[id]!;
        var arms = 0;
        for (final ch in clip.channels) {
          if (ch.path != AnimPath.rotation || !ch.target.name.contains('Arm')) {
            continue;
          }
          arms++;
          expect(jumpsOf(ch.values), isEmpty, reason: '$id ${ch.target.name}');
        }
        expect(arms, greaterThanOrEqualTo(4), reason: id);
      }
      // The shortest: what is left is said on the clip, and only there.
      final file = facetGlbJob((
        of('Extreme sliders, short').toJson(),
        FacetLook.ps1.index,
      ));
      final len = ByteData.sublistView(file).getUint32(12, Endian.little);
      final json = jsonDecode(utf8.decode(file.sublist(20, 20 + len))) as Map;
      final told = {
        for (final a in json['animations'] as List)
          if (((a as Map)['extras'] as Map)['armFit'] case final Map fit)
            a['name']: fit,
      };
      expect(told.keys, contains('bedGetUp'));
      expect(told.length, lessThanOrEqualTo(3), reason: '${told.keys}');
      for (final fit in told.values) {
        expect(fit['marker'], 'yellow');
        expect(fit['blocks'], isFalse);
        final c = (fit['conflicts'] as List).first as Map;
        expect(c['code'], 'armJumps');
        expect(c['part'], isIn(['left arm', 'right arm']));
        expect(c['at'], isA<num>());
      }
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );
}
