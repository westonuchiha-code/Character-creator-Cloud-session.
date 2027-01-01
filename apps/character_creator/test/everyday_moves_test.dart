// The everyday moves (moves_everyday.dart) on every base: the three
// frames at three sizes, both extreme sliders, and the realistic man and
// woman, each on its own skinned shape. Played through at 30 frames a
// second:
//  * nothing goes through the floor, and a foot flat on the floor stays
//    where it stands (no sliding);
//  * the body really rests on its seat, sofa or bed (its own underside
//    is at the furniture's top), and the hands that rest on a counter
//    are on it;
//  * no elbow or wrist goes through the trunk;
//  * going into and out of a hatch nothing goes through the deck round
//    it, the feet stand on the deck and on the floor inside, and in it
//    the hands are on its rim;
//  * the moves that follow each other join (getting on a stool ends
//    where sitting there starts, and so on).
// They are on the Moves page, in a game export with what a game needs to
// set them up (furniture, what is held and when), and read back from a
// written .glb.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/free_arm.dart';
import 'package:character_creator/src/moves/gear_state.dart';
import 'package:character_creator/src/moves/hand_place.dart' show restUnder;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_everyday.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/moves/skin_bones.dart';
import 'package:character_creator/src/moves_picker.dart' show moveGroups;
import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'npc_bodies.dart';
import 'equip_fit_common.dart' show equipBases;

/// Only these moves (comma separated), to try one.
const _only = String.fromEnvironment('MOVES');

/// Every base: its name and its skeleton with its skin on it.
Future<List<(String, Character)>> _bases() async {
  final out = <(String, Character)>[];
  for (final (name, d) in equipBases) {
    final c = await instantiateFacet(
      FacetModel.build(d.toSpec(), FacetLook.ps1),
    );
    out.add((
      name,
      Character(
        'human',
        c.root,
        c.joints,
        c.rest,
        c.hipsY,
        liftRef: FacetCharacter.liftRef,
      ),
    ));
  }
  for (final sex in RealisticSex.values) {
    out.add((
      'Realistic ${sex.name}',
      realisticRig(RealisticBody.build(RealisticDesign(name: 'r', sex: sex))),
    ));
  }
  return out;
}

Map<String, Matrix4> _worlds(Character c) {
  final out = <String, Matrix4>{};
  c.root.visit(Matrix4.identity(), (n, w) {
    if (n.name.isNotEmpty) out[n.name] = w.clone();
  });
  return out;
}

/// The lowest point of the body's own skin as posed now.
double _lowest(Character c) {
  updateSkins(c.root);
  var y = double.infinity;
  for (final n in c.root.children) {
    if (n.name != 'skin:body' || n.mesh == null) continue;
    final p = n.mesh!.positions;
    for (var v = 1; v < p.length; v += 3) {
      y = math.min(y, p[v]);
    }
  }
  return y;
}

/// How far forward (+Z) the trunk and the thighs come between the heights
/// [from] and [to], as posed now, clothes and all.
double _frontAt(Character c, double from, double to) {
  updateSkins(c.root);
  var front = double.negativeInfinity;
  for (final n in c.root.children) {
    final skin = n.skin, mesh = n.mesh;
    if (skin == null || mesh == null) continue;
    final per = skin.jointIndices.length ~/ mesh.vertexCount;
    final p = mesh.positions, ix = mesh.indices;
    bool trunk(int v) {
      var b = 0;
      for (var q = 1; q < per; q++) {
        if (skin.weights[v * per + q] > skin.weights[v * per + b]) b = q;
      }
      final j = boneAt(skin, v * per + b).name;
      return const {'hips', 'spine', 'chest'}.contains(j) ||
          j.startsWith('upperLeg');
    }

    for (var f = 0; f < ix.length; f++) {
      final a = ix[f], b = ix[f % 3 == 2 ? f - 2 : f + 1];
      for (var u = 0.0; u < 1; u += 0.25) {
        final y = p[a * 3 + 1] + (p[b * 3 + 1] - p[a * 3 + 1]) * u;
        if (y < from || y > to) continue;
        final z = p[a * 3 + 2] + (p[b * 3 + 2] - p[a * 3 + 2]) * u;
        if (z > front && trunk(a) && trunk(b)) front = z;
      }
    }
  }
  return front;
}

/// How deep [c], as posed now, is in a deck round a hatch: the body, its
/// clothes and its limbs may go through the opening ([half] wide each way
/// round the root), never through the deck beside it, which lies between
/// [low] and [high]. Metres past the rim's edge, 0 when clear.
double _intoDeck(Character c, double half, double low, double high) {
  updateSkins(c.root);
  var worst = 0.0;
  for (final n in c.root.children) {
    final mesh = n.mesh;
    if (n.skin == null || mesh == null) continue;
    final p = mesh.positions, ix = mesh.indices;
    for (var f = 0; f < ix.length; f++) {
      final a = ix[f] * 3, b = ix[f % 3 == 2 ? f - 2 : f + 1] * 3;
      // (the edge a-b where it passes the middle of the deck)
      final mid = (low + high) / 2;
      final ya = p[a + 1] - mid, yb = p[b + 1] - mid;
      if ((ya > 0) == (yb > 0)) continue;
      final u = ya / (ya - yb);
      final x = p[a] + (p[b] - p[a]) * u;
      final z = p[a + 2] + (p[b + 2] - p[a + 2]) * u;
      worst = math.max(worst, math.max(x.abs(), z.abs()) - half);
    }
  }
  return worst;
}

Map<String, Object?> _json(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

/// The pairs of moves that follow each other: the first ends where the
/// second starts.
final _joins = [
  ('stoolSit', 'stoolIdle'),
  ('stoolIdle', 'stoolDrink'),
  ('stoolDrink', 'stoolIdle'),
  ('stoolIdle', 'stoolOff'),
  ('sofaFlop', 'sofaSlump'),
  ('bedGetIn', 'bedSleep'),
  ('bedSleep', 'bedGetUp'),
  ('counterStand', 'counterBeckon'),
  ('counterBeckon', 'counterStand'),
  ('counterStand', 'counterHand'),
  ('counterHand', 'counterStand'),
  ('boxIdle', 'boxPutDown'),
  ('sofaCurlUp', 'sofaCurlSleep'),
  ('benchSit', 'benchIdle'),
  ('benchIdle', 'benchUp'),
  ('boxPickUp', 'boxIdle'),
  ('boxPutDown', 'boxPickUp'),
  ('hatchIn', 'turretStand'),
  ('turretStand', 'hatchOut'),
  ('hatchOut', 'hatchIn'),
  for (final hand in ['', 'Left']) ...[
    ('phonePickUp$hand', 'phoneTalk$hand'),
    ('phoneTalk$hand', 'phoneListen$hand'),
    ('phoneListen$hand', 'phoneTalk$hand'),
    ('phoneTalk$hand', 'phoneHangUp$hand'),
    ('phoneListen$hand', 'phoneHangUp$hand'),
    ('phoneHangUp$hand', 'phonePickUp$hand'),
  ],
];

/// The moves with a hand at the figure's own face, and a moment it is there.
final _atFace = <String, double>{
  'stoolDrink': 2.5,
  'radioTalk': 1.0,
  'binocularsLook': 1.0,
  'standScratchHead': 2.0,
  'talkWhisper': 3.5,
  'listenDoubt': 2.0,
  'lookout': 3.0,
  'wipeBrow': 1.8,
  'cough': 1.0,
  'sofaNap': 5.0,
  'standWaitFace': 1.3,
  for (final hand in ['', 'Left']) ...{
    'phonePickUp$hand': 2.7,
    'phoneTalk$hand': 1.0,
    'phoneListen$hand': 1.0,
    'phoneHangUp$hand': 0.02,
  },
};

/// The moves whose hands rest on a counter, and when (seconds; null: to
/// the end).
const _onCounter = <String, (double, double?)>{
  'stoolIdle': (0, null),
  'stoolSit': (3.25, null),
  'stoolOff': (0, 0.3),
  'counterStand': (0, null),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final all = [
    for (final e in everydayAll)
      if (_only.isEmpty || _only.split(',').contains(e.id)) e,
  ];

  test('the everyday moves are on the Moves page and in a game export', () {
    final listed = {
      for (final (_, list) in moveGroups)
        for (final m in list) m.id,
    };
    final groups = [
      for (final (name, list) in moveGroups)
        if (name.startsWith('Everyday')) [for (final m in list) m.id],
    ];
    expect(groups.expand((g) => g), everydayIds);
    for (final e in everydayAll) {
      expect(moveById(e.id), isNotNull, reason: e.id);
      expect(listed, contains(e.id));
      expect(glbMoveIds(), contains(e.id));
      expect(gameClips[e.id]?.scene, 'field', reason: e.id);
      expect(gameClips[e.id]?.group, e.group, reason: e.id);
      // (ids are not used twice)
      expect(
        movesFor('human').where((m) => m.id == e.id).length,
        1,
        reason: e.id,
      );
    }
  });

  test('every base plays them on its furniture, feet planted', () async {
    final bases = await _bases();
    for (final (name, c) in bases) {
      await bodyCheck(name, () async {
        final k = everydayScale(c);
        for (final e in all) {
          final why = '$name, ${e.id}';
          final clip = buildClip(moveById(e.id)!, c);
          final n = (e.duration * 30).ceil();
          Map<String, Matrix4>? before;
          double? seat;
          if (e.seatAt case final at?) {
            restPose(c);
            clip.apply(math.min(at, e.duration - 1e-5));
            // (on a deck round a hatch the thighs lie too, as far as its edge)
            final edge = e.deck?.edge;
            seat = restUnder(
              c.root,
              lying: true,
              edge: edge == null ? null : edge * k,
            );
            // The body rests on its furniture: its underside at the top
            // the move is made for.
            expect(seat, isNotNull, reason: why);
            expect(
              seat! / k,
              closeTo(e.furniture.first.top, 0.004),
              reason: '$why: the seat',
            );
          }
          for (var i = 0; i <= n; i++) {
            final t = math.min(e.duration * i / n, e.duration - 1e-5);
            restPose(c);
            clip.apply(t);
            final w = _worlds(c);
            final at = '$why at ${t.toStringAsFixed(2)} s';
            // Nothing under the floor.
            // (Kneeling to a child: up to 2.5 mm more, measured, on the biggest
            // body, whose knee is rounder.)
            final under = e.id.startsWith('kneel') ? 0.0235 : 0.021;
            expect(_lowest(c), greaterThan(-under * k), reason: at);
            // A foot flat on the floor stays where it stands.
            // (a walk on the spot is the one move the floor goes by under:
            // its clip says how fast, `rootSpeed`)
            if (before != null && e.made == null) {
              for (final f in ['footL', 'footR']) {
                final a = before[f]!, b = w[f]!;
                final stand = c.joints[f]!;
                restPose(c);
                final rest = _worlds(c)[stand.name]!.getTranslation().y;
                clip.apply(t);
                final pa = a.getTranslation(), pb = b.getTranslation();
                bool flat(Matrix4 m, Vector3 p) =>
                    (p.y - rest).abs() < 0.002 * k &&
                    m.getRotation().up.y > 0.9995;
                if (flat(a, pa) && flat(b, pb)) {
                  expect(
                    math.sqrt(
                      math.pow(pa.x - pb.x, 2) + math.pow(pa.z - pb.z, 2),
                    ),
                    lessThan(0.005),
                    reason: '$at: $f slides',
                  );
                }
              }
            }
            before = w;
            // No elbow or wrist inside the trunk.
            final chest = Matrix4.inverted(w['chest']!);
            final hips = Matrix4.inverted(w['hips']!);
            for (final j in ['lowerArmL', 'lowerArmR', 'handL', 'handR']) {
              final p = w[j]!.getTranslation();
              final a = chest.transformed3(p.clone()) / k;
              final b = hips.transformed3(p.clone()) / k;
              expect(
                a.x.abs() < 0.08 &&
                    a.z.abs() < 0.045 &&
                    a.y > -0.08 &&
                    a.y < 0.14,
                isFalse,
                reason: '$at: $j in the chest $a',
              );
              expect(
                b.x.abs() < 0.08 &&
                    b.z.abs() < 0.045 &&
                    b.y > -0.02 &&
                    b.y < 0.2,
                isFalse,
                reason: '$at: $j in the belly $b',
              );
            }
            // Hands resting on the counter are on it: the wrists just
            // over its top, past its near edge.
            if (_onCounter[e.id] case (final from, final to)?
                when t >= from && t <= (to ?? e.duration)) {
              final top = e.furniture.firstWhere((f) => f.kind == 'counter');
              for (final j in ['handL', 'handR']) {
                final p = w[j]!.getTranslation() / k;
                expect(
                  p.y - top.top,
                  inInclusiveRange(0.0, 0.09),
                  reason: '$at: $j over the counter',
                );
                expect(p.z, greaterThan(top.z - top.d / 2 - 0.06), reason: at);
              }
            }
          }
          // Resting hands of a seated or lying figure never dip into what
          // it rests on.
          if (e.id == 'bedSleep' || e.id == 'sofaSlump') {
            restPose(c);
            clip.apply(0);
            final w = _worlds(c);
            for (final j in ['handL', 'handR']) {
              expect(
                w[j]!.getTranslation().y,
                greaterThan(seat! - 0.005 * k),
                reason: '$why: $j',
              );
            }
            if (e.id == 'bedSleep') {
              // Lying flat: the chest no higher than a hand's width over
              // the hips, the feet at the far end.
              final hipsAt = w['hips']!.getTranslation();
              final chestAt = w['chest']!.getTranslation();
              expect(
                (chestAt.y - hipsAt.y).abs() / k,
                lessThan(0.09),
                reason: why,
              );
              expect(
                (w['footL']!.getTranslation().x - hipsAt.x) / k,
                greaterThan(0.55),
                reason: why,
              );
              // The right hand lies on the belly, not in it.
              expect(
                w['handR']!.getTranslation().y,
                greaterThan(hipsAt.y),
                reason: why,
              );
            }
          }
          // Work: the tool comes to the work, the bracing hand is on the
          // bench, a broom keeps its length between the hands, and under a
          // vehicle nothing of the arms or the head is up through it.
          if (e.group == 'townWork') {
            final hits = [
              for (final (name, at) in e.cues)
                if (name == 'hit') at,
            ];
            for (var i = 0; i < n; i++) {
              final t = e.duration * i / n;
              restPose(c);
              clip.apply(t);
              final w = _worlds(c);
              final l = w['handL']!.getTranslation() / k;
              final r = w['handR']!.getTranslation() / k;
              if (e.workAt case (final x, final y, final z)?) {
                final far = (r - Vector3(x, y, z)).length;
                if (hits.isEmpty) {
                  expect(far, lessThan(0.42), reason: '$why at $t: the tool');
                }
                for (final h in hits) {
                  if ((t - h).abs() < 0.02) {
                    expect(far, lessThan(0.34), reason: '$why: the blow at $h');
                  }
                }
              }
              if (e.id == 'wrenchStand' || e.id == 'hammer') {
                final bench = e.furniture.first;
                expect(
                  l.y - bench.top,
                  inInclusiveRange(0.0, 0.09),
                  reason: '$why at $t: the left hand on the bench',
                );
                expect(l.z, greaterThan(bench.z - bench.d / 2), reason: why);
              }
              if (e.id == 'underCarWork') {
                final under = e.furniture[1].top;
                for (final j in ['handL', 'handR', 'lowerArmL', 'lowerArmR']) {
                  expect(
                    w[j]!.getTranslation().y / k,
                    lessThan(under + 0.005),
                    reason: '$why at $t: $j under the vehicle',
                  );
                }
                expect(
                  w['head']!.getTranslation().y / k,
                  lessThan(under - 0.12),
                  reason: '$why: the head under the vehicle',
                );
                // (the left palm is up against the underside)
                expect(l.y, greaterThan(under - 0.1), reason: '$why at $t');
              }
            }
            for (final (_, at) in e.cues) {
              expect(at, inInclusiveRange(0, e.duration), reason: why);
            }
          }
          // A thing in both hands keeps them the same way apart while it
          // is held.
          for (final h in e.held) {
            if (h.hand != 'both') continue;
            // (Its right hand leaves to catch the upper one:
            // stack_moves_test.dart.)
            if (e.id == 'stackNearMiss') continue;
            double? between;
            for (var i = 0; i < n; i++) {
              final t = e.duration * i / n;
              if (t < (h.take ?? 0) + 0.3 || t > (h.release ?? 1e9) - 0.05) {
                continue;
              }
              restPose(c);
              clip.apply(t);
              final w = _worlds(c);
              final d =
                  (w['handL']!.getTranslation() - w['handR']!.getTranslation())
                      .length /
                  k;
              between ??= d;
              expect(
                d,
                closeTo(between, 0.06),
                reason: '$why at $t: both hands on the ${h.item}',
              );
            }
          }
          // With things: the radio at the mouth, the binoculars at the
          // eyes, the hands over the keys, the box before the belly and
          // down on the floor, the stroking hand at the animal, the throw
          // from behind the shoulder to ahead of it.
          if (e.group == 'townThings') {
            Map<String, Vector3> at(double t) {
              restPose(c);
              clip.apply(t);
              final w = _worlds(c);
              return {
                for (final j in ['handL', 'handR', 'head', 'chest', 'hips'])
                  j: w[j]!.getTranslation() / k,
              };
            }

            for (var i = 0; i < n; i++) {
              final t = e.duration * i / n;
              final p = at(t);
              final l = p['handL']!, r = p['handR']!, head = p['head']!;
              if (e.id == 'radioTalk') {
                // (up by the face all through: over the chest, ahead of it)
                expect(
                  r.y,
                  greaterThan(p['chest']!.y - 0.08),
                  reason: '$why at $t',
                );
                expect(r.z, greaterThan(p['chest']!.z), reason: '$why at $t');
              }
              if (e.id == 'binocularsLook') {
                for (final h in [l, r]) {
                  // (up at the eyes: over the neck, before the face)
                  expect(h.y, greaterThan(head.y), reason: '$why at $t');
                  expect(h.y, lessThan(head.y + 0.4), reason: '$why at $t');
                }
              }
              if (e.id == 'typeStand') {
                final keys = e.furniture.first;
                for (final h in [l, r]) {
                  expect(
                    h.y - keys.top,
                    inInclusiveRange(0.0, 0.1),
                    reason: '$why at $t: over the keys',
                  );
                  expect(
                    h.z,
                    greaterThan(keys.z - keys.d / 2 - 0.08),
                    reason: why,
                  );
                }
              }
              if (e.id == 'boxIdle' || e.id == 'boxWalk' || e.id == 'mapRead') {
                // (held before the body, between the hips and the chin)
                for (final h in [l, r]) {
                  expect(
                    h.z,
                    greaterThan(p['hips']!.z + 0.1),
                    reason: '$why at $t',
                  );
                  expect(h.y, greaterThan(p['hips']!.y), reason: '$why at $t');
                  expect(h.y, lessThan(head.y), reason: '$why at $t');
                }
              }
            }
            if (e.id == 'radioTalk') {
              // (nearer the mouth while she talks than while she listens;
              // a big head keeps the wrist further from its joint)
              final talk = at(1.2), listen = at(3.3);
              expect(
                (talk['handR']! - talk['head']!).length,
                lessThan((listen['handR']! - listen['head']!).length - 0.05),
                reason: why,
              );
            }
            if (e.id == 'boxPutDown') {
              final h = e.held.first;
              final p = at(h.release!);
              // (the hands are on the box's sides as it stands on the floor,
              // as near as the arms reach)
              for (final j in ['handL', 'handR']) {
                expect(
                  p[j]!.y,
                  lessThan(0.4),
                  reason: '$why: $j down at the box',
                );
                expect(p[j]!.z, greaterThan(0.1), reason: '$why: $j');
              }
              final end = at(e.duration - 1e-5);
              expect(
                end['handR']!.y,
                greaterThan(0.6),
                reason: '$why: up again',
              );
            }
            if (e.id == 'petAnimal') {
              final (x, y, z) = e.workAt!;
              for (final (_, t) in e.cues) {
                final r = at(t + 0.2)['handR']!;
                expect(
                  (r - Vector3(x, y, z)).length,
                  lessThan(0.25),
                  reason: '$why: the hand on the animal at $t',
                );
              }
            }
            if (e.id == 'grenadeThrow') {
              // (The pin pulled out sideways before the chest, then the same
              // throw as `throwWindup`.)
              final ring = at(0.48), out = at(0.8);
              double apart(Map<String, Vector3> p) =>
                  (p['handL']! - p['handR']!).length;
              expect(
                apart(out),
                greaterThan(apart(ring) + 0.08),
                reason: '$why: the pin out',
              );
              for (final j in ['handL', 'handR']) {
                expect(ring[j]!.z, greaterThan(ring['chest']!.z), reason: why);
              }
              final back = at(1.65), go = at(e.held.first.release!);
              expect(
                back['handR']!.z,
                lessThan(back['chest']!.z - 0.1),
                reason: '$why: pulled back',
              );
              expect(
                go['handR']!.z,
                greaterThan(go['chest']!.z + 0.2),
                reason: '$why: let go ahead',
              );
            }
            if (e.id == 'minePlace') {
              final p = at(e.held.first.release!);
              for (final j in ['handL', 'handR']) {
                expect(p[j]!.y, lessThan(0.35), reason: '$why: $j down');
                expect(p[j]!.z, greaterThan(0.1), reason: '$why: $j');
              }
              // (Its top pressed by the right hand, nearer its middle.)
              final press = at(e.cues.first.$2);
              expect(
                press['handR']!.y,
                lessThan(0.35),
                reason: '$why: pressed',
              );
              expect(
                press['handR']!.x.abs(),
                lessThan(p['handR']!.x.abs()),
                reason: '$why: pressed in its middle',
              );
              final end = at(e.duration - 1e-5);
              expect(
                end['handR']!.y,
                greaterThan(0.6),
                reason: '$why: up again',
              );
              // (No hand thrown about at the end of its reach.)
              var was = at(0);
              for (var i = 1; i < n; i++) {
                final p = at(i / 30);
                for (final j in ['handL', 'handR']) {
                  expect(
                    (p[j]! - was[j]!).length,
                    lessThan(0.12),
                    reason: '$why at frame $i: $j jumps',
                  );
                }
                was = p;
              }
            }
            if (e.id == 'throwWindup') {
              final back = at(0.8), go = at(e.held.first.release!);
              expect(
                back['handR']!.z,
                lessThan(back['chest']!.z - 0.1),
                reason: '$why: pulled back',
              );
              expect(
                back['handR']!.y,
                greaterThan(back['chest']!.y),
                reason: '$why: pulled back and up',
              );
              expect(
                go['handR']!.z,
                greaterThan(go['chest']!.z + 0.2),
                reason: '$why: let go ahead',
              );
              expect(
                go['handR']!.z - back['handR']!.z,
                greaterThan(0.6),
                reason: '$why: a long throw',
              );
            }
          }
          // Standing about: the hands are where the pose says, on the
          // figure's own body and not in it.
          if (e.group == 'townStand') {
            Map<String, Vector3> at(double t) {
              restPose(c);
              clip.apply(t);
              final w = _worlds(c);
              return {
                for (final j in [
                  'handL',
                  'handR',
                  'head',
                  'chest',
                  'hips',
                  'footL',
                  'footR',
                  'upperArmL',
                  'upperArmR',
                ])
                  j: w[j]!.getTranslation() / k,
              };
            }

            for (var i = 0; i < n; i++) {
              final t = e.duration * i / n;
              final p = at(t);
              final l = p['handL']!, r = p['handR']!;
              final hips = p['hips']!, chest = p['chest']!;
              if (e.id == 'standHandsHips' || e.id == 'standTapFoot') {
                // (on the waist's side: out from the middle, between the
                // hips and the shoulders, the elbow out)
                for (final h in [l, if (e.id == 'standHandsHips') r]) {
                  expect(
                    (h.x - hips.x).abs(),
                    greaterThan(0.06),
                    reason: '$why at $t',
                  );
                  expect(h.y, greaterThan(hips.y - 0.03), reason: '$why at $t');
                  expect(
                    h.y,
                    lessThan(p['upperArmL']!.y - 0.08),
                    reason: '$why at $t',
                  );
                }
              }
              if (e.id == 'standHandsBack') {
                for (final h in [l, r]) {
                  expect(
                    h.z,
                    lessThan(hips.z - 0.04),
                    reason: '$why at $t: behind',
                  );
                  expect(
                    (h.x - hips.x).abs(),
                    lessThan(0.2),
                    reason: '$why at $t',
                  );
                }
              }
              if (e.id == 'standArmsCrossed' || e.id == 'standCrossedRock') {
                // (each hand over on the other side, before the chest)
                expect(r.x, greaterThan(l.x), reason: '$why at $t: crossed');
                for (final h in [l, r]) {
                  expect(
                    h.z,
                    greaterThan(chest.z + 0.03),
                    reason: '$why at $t',
                  );
                  expect(h.y, greaterThan(hips.y + 0.08), reason: '$why at $t');
                }
              }
              if (e.id == 'standRockHeels') {
                for (final h in [l, r]) {
                  expect(h.z, greaterThan(hips.z + 0.03), reason: '$why at $t');
                  expect(
                    (h.x - hips.x).abs(),
                    lessThan(0.16),
                    reason: '$why at $t',
                  );
                }
              }
            }
            if (e.id == 'standCheckWatch') {
              final look = at(1.7), down = at(4.4);
              expect(
                look['handL']!.z,
                greaterThan(look['chest']!.z + 0.12),
                reason: why,
              );
              expect(
                look['handL']!.y,
                greaterThan(look['hips']!.y + 0.15),
                reason: why,
              );
              expect(
                down['handL']!.y,
                lessThan(down['hips']!.y + 0.05),
                reason: why,
              );
            }
            if (e.id == 'standScratchHead') {
              final p = at(1.8);
              expect(p['handR']!.y, greaterThan(p['head']!.y), reason: why);
              expect(p['handR']!.z, lessThan(p['head']!.z + 0.06), reason: why);
            }
            if (e.id == 'standStretch') {
              final p = at(2.4);
              for (final j in ['handL', 'handR']) {
                expect(
                  p[j]!.y,
                  greaterThan(p['head']!.y + 0.1),
                  reason: '$why: $j up',
                );
              }
              // (up on the toes at the top, down again after)
              expect(
                p['footL']!.y,
                greaterThan(at(5.5)['footL']!.y + 0.008),
                reason: why,
              );
            }
            if (e.id == 'standRockHeels') {
              expect(
                at(1.2)['footL']!.y,
                greaterThan(at(0)['footL']!.y + 0.008),
                reason: why,
              );
            }
            if (e.id == 'standEasy') {
              // (the weight goes from one leg over onto the other)
              expect(
                at(1.5)['hips']!.x - at(5.5)['hips']!.x,
                greaterThan(0.05),
                reason: why,
              );
            }
          }
          // Talking: nothing of a talker comes past half the way to the
          // other one, so two of them facing each other never touch.
          if (e.group == 'townTalk') {
            final half = e.workAt!.$3 / 2;
            for (var i = 0; i < n; i++) {
              final t = e.duration * i / n;
              restPose(c);
              clip.apply(t);
              final w = _worlds(c);
              for (final j in [
                'handL',
                'handR',
                'head',
                'lowerArmL',
                'lowerArmR',
              ]) {
                final p = w[j]!.getTranslation() / k;
                // (a hand is 0.1 long past its joint; the whisper's hand
                // stands upright by the mouth, its fingers up)
                final past = !j.startsWith('hand')
                    ? 0.02
                    : e.id == 'talkWhisper'
                    ? 0.04
                    : 0.1;
                expect(
                  p.z,
                  lessThan(half - past),
                  reason: '$why at $t: $j too far forward',
                );
              }
            }
            Vector3 at(String j, double t) {
              restPose(c);
              clip.apply(t);
              return _worlds(c)[j]!.getTranslation() / k;
            }

            if (e.id == 'talkWhisper') {
              expect(
                at('handR', 3.5).y,
                greaterThan(at('head', 3.5).y - 0.2),
                reason: '$why: the hand by the mouth',
              );
              expect(
                at('handR', 0.3).y,
                lessThan(at('hips', 0.3).y + 0.05),
                reason: why,
              );
              expect(
                at('head', 3.5).z,
                greaterThan(at('head', 0.3).z + 0.03),
                reason: '$why: leans in',
              );
            }
            if (e.id == 'listenDoubt') {
              expect(
                at('handR', 2).y,
                greaterThan(at('handL', 2).y + 0.06),
                reason: '$why: the hand at the chin',
              );
              expect(
                at('handL', 2).z,
                greaterThan(at('hips', 2).z + 0.03),
                reason: why,
              );
            }
            if (e.id == 'talkArgue') {
              // (the weight goes forward with each point made)
              expect(
                at('hips', 1.5).z,
                greaterThan(at('hips', 3.2).z + 0.05),
                reason: why,
              );
              expect(
                at('handR', 1.5).y,
                lessThan(at('handR', 1.3).y - 0.1),
                reason: why,
              );
            }
            if (e.id == 'talkExcited' || e.id == 'talkExplain') {
              for (final j in ['handL', 'handR']) {
                final t = e.id == 'talkExcited' ? 2.4 : 5.8;
                expect(
                  at(j, t).y,
                  greaterThan(at('hips', t).y + 0.02),
                  reason: '$why: $j',
                );
              }
            }
          }
          // Scene beats: each does what its name says.
          if (e.group == 'townBeats') {
            Vector3 at(String j, double t) {
              restPose(c);
              clip.apply(t);
              return _worlds(c)[j]!.getTranslation() / k;
            }

            switch (e.id) {
              case 'pointWay':
                // (the arm out to her left at shoulder height)
                expect(
                  at('handL', 1.6).x,
                  greaterThan(at('upperArmL', 1.6).x + 0.25),
                  reason: why,
                );
                expect(
                  (at('handL', 1.6).y - at('upperArmL', 1.6).y).abs(),
                  lessThan(0.12),
                  reason: why,
                );
              case 'surpriseBack':
                expect(
                  at('footR', 1.0).z,
                  lessThan(at('footR', 0).z - 0.2),
                  reason: why,
                );
                expect(
                  at('hips', 1.0).z,
                  lessThan(at('hips', 0).z - 0.1),
                  reason: why,
                );
                expect(
                  (at('footR', 2.59).z - at('footR', 0).z).abs(),
                  lessThan(0.01),
                  reason: why,
                );
              case 'lookUpHuge':
                expect(
                  at('head', 3.0).z,
                  lessThan(at('head', 0).z - 0.08),
                  reason: why,
                );
              case 'lookDownEdge':
                expect(
                  at('head', 2.4).z,
                  greaterThan(at('head', 0).z + 0.15),
                  reason: why,
                );
                expect(
                  at('hips', 2.4).z,
                  lessThan(at('hips', 0).z),
                  reason: '$why: hips back',
                );
              case 'kneelToChild' || 'kneelChildTalk':
                // (the right knee down by the left foot's height, well
                // under where it is standing)
                final t = e.id == 'kneelToChild' ? e.duration - 0.01 : 1.0;
                restPose(c);
                final stood = _worlds(c)['lowerLegR']!.getTranslation().y / k;
                expect(
                  at('lowerLegR', t).y,
                  lessThan(stood * 0.6),
                  reason: '$why: the knee down',
                );
                expect(
                  at('lowerLegR', t).y,
                  lessThan(at('lowerLegL', t).y - 0.1),
                  reason: '$why: the other knee up',
                );
              case 'kneelChildUp':
                restPose(c);
                final stood = _worlds(c)['lowerLegR']!.getTranslation().y / k;
                expect(
                  at('lowerLegR', 0).y,
                  lessThan(stood * 0.6),
                  reason: why,
                );
                expect(
                  at('lowerLegR', e.duration - 0.01).y,
                  greaterThan(stood * 0.9),
                  reason: why,
                );
              case 'handToHeart':
                expect(
                  at('handR', 1.7).y,
                  greaterThan(at('chest', 1.7).y - 0.06),
                  reason: why,
                );
                expect(
                  at('handR', 1.7).z,
                  greaterThan(at('chest', 1.7).z + 0.03),
                  reason: why,
                );
              case 'lookout' || 'wipeBrow':
                final t = e.id == 'lookout' ? 3.0 : 1.8;
                expect(
                  at('handR', t).y,
                  greaterThan(at('upperArmR', t).y + 0.05),
                  reason: why,
                );
              case 'shiverCold':
                expect(
                  at('handR', 1).x,
                  greaterThan(at('handL', 1).x),
                  reason: '$why: hugged',
                );
              case 'cough':
                expect(
                  (at('handR', 1.2) - at('head', 1.2)).length,
                  // (as near as the arm reaches: the shortest arms with the
                  // biggest head do not get all the way)
                  lessThan((at('handR', 0) - at('head', 0)).length * 0.85),
                  reason: '$why: the fist at the mouth',
                );
                expect(
                  at('head', 1.2).z,
                  greaterThan(at('head', 0).z + 0.04),
                  reason: why,
                );
            }
          }
          // Shops: the hand that stays on the counter is on it; a wave is
          // up over the counter; what is handed over goes out over the far
          // side; the cloth stays at the glass; the spoon is over the pan.
          if (e.group == 'townShop') {
            for (var i = 0; i < n; i++) {
              final t = e.duration * i / n;
              restPose(c);
              clip.apply(t);
              final w = _worlds(c);
              final l = w['handL']!.getTranslation() / k;
              final r = w['handR']!.getTranslation() / k;
              final top = e.furniture.first;
              if (e.id == 'counterBeckon' || e.id == 'counterHand') {
                expect(
                  l.y - top.top,
                  inInclusiveRange(0.0, 0.09),
                  reason: '$why at $t: the left hand on the counter',
                );
              }
              if (e.id == 'wipeGlass') {
                expect((l - r).length, lessThan(0.3), reason: '$why at $t');
                expect(l.y, greaterThan(top.top + 0.05), reason: '$why at $t');
              }
              if (e.id == 'cookStove') {
                final (x, y, z) = e.workAt!;
                expect(r.y, greaterThan(top.top + 0.05), reason: '$why at $t');
                expect(
                  math.sqrt(math.pow(r.x - x, 2) + math.pow(r.z - z, 2)),
                  lessThan(0.3),
                  reason: '$why at $t: the spoon over the pan',
                );
                expect(l.y - y, inInclusiveRange(-0.03, 0.14), reason: why);
              }
            }
            Vector3 right(double t) {
              restPose(c);
              clip.apply(t);
              return _worlds(c)['handR']!.getTranslation() / k;
            }

            if (e.id == 'counterBeckon') {
              final top = e.furniture.first;
              final up = right(1.1);
              expect(up.y, greaterThan(top.top + 0.15), reason: why);
              expect(up.z, greaterThan(top.z - top.d / 2), reason: why);
              // (the fingers are drawn down towards her, then out again)
              double fingersDown(double t) {
                restPose(c);
                clip.apply(t);
                final up = _worlds(c)['handR']!.getRotation().up..normalize();
                return up.y;
              }

              expect(
                fingersDown(1.075),
                greaterThan(fingersDown(0.75) + 0.5),
                reason: '$why: the fingers drawn down',
              );
              expect(
                fingersDown(1.4),
                lessThan(fingersDown(1.075) - 0.5),
                reason: '$why: and out again',
              );
            }
            if (e.id == 'counterHand') {
              final h = e.held.first, top = e.furniture.first;
              final (fx, fy, fz) = h.from!;
              final (tx, ty, tz) = h.to!;
              expect(
                (right(h.take!) - Vector3(fx, fy, fz)).length,
                lessThan(0.2),
                reason: '$why: the hand at the thing as it is taken',
              );
              final give = right(h.release!);
              expect(
                (give - Vector3(tx, ty, tz)).length,
                lessThan(0.22),
                reason: '$why: held out where it is taken',
              );
              expect(
                give.z,
                greaterThan(top.z),
                reason: '$why: over the far side',
              );
            }
          }
          // From the side and the back too: the hands that lie on something
          // are on it, and what is drawn in or up goes where it reads.
          Map<String, Matrix4> posed(double t) {
            restPose(c);
            clip.apply(t);
            return _worlds(c);
          }

          Vector3 joint(Map<String, Matrix4> w, String j) =>
              w[j]!.getTranslation() / k;
          // A hand that belongs at the face says whether it gets there, and
          // the marker tells the truth about the pose: where it says the
          // arm is too short, the arm is at full stretch.
          final fit = (everydayExtras(e.id, c)!['everyday'] as Map)['fit'];
          expect(
            fit != null,
            _atFace.containsKey(e.id) || e.id == 'underCarWork',
            reason: why,
          );
          if (e.id == 'underCarWork') {
            // Whether the head and its hat stay under the vehicle (the top
            // of the head's own shape, by a second way of reading it).
            final under = e.furniture[1];
            var high = double.negativeInfinity;
            for (var t = 0.0; t < e.duration; t += 0.2) {
              final w = posed(t);
              updateSkins(c.root);
              final neck = joint(w, 'neck').z * k;
              for (final n in c.root.children) {
                final p = n.skin == null ? null : n.mesh?.positions;
                for (var i = 0; p != null && i < p.length; i += 3) {
                  // (past the neck, and under the vehicle)
                  if (p[i + 2] > neck &&
                      p[i + 2] < (under.z + under.d / 2) * k &&
                      p[i].abs() < 0.12 * k) {
                    high = math.max(high, p[i + 1]);
                  }
                }
              }
            }
            final over = high - under.top * k;
            final through = (fit as Map)['through'] as double;
            expect(through, closeTo(math.max(0, over), 0.012), reason: why);
            expect(fit['headFitsUnder'], through <= 0.01, reason: why);
            expect(fit['blocks'], isFalse, reason: why);
            final tall = name.startsWith('Mini') || name.endsWith('short');
            expect(fit['marker'], tall ? 'red' : 'green', reason: why);
            expect(fit['conflicts'] != null, tall, reason: why);
          } else if (fit is Map) {
            final w = posed(_atFace[e.id]!);
            double arm(String side) {
              final u = joint(w, 'upperArm$side'),
                  l = joint(w, 'lowerArm$side');
              final h = joint(w, 'hand$side');
              return (h - u).length / ((l - u).length + (h - l).length);
            }

            final short = fit['short'] as double;
            expect(fit['handReachesFace'], short <= 0.01, reason: why);
            expect(fit['blocks'], isFalse, reason: why);
            if (short > 0.01) {
              expect(fit['marker'], 'red', reason: why);
              expect(arm('R'), greaterThan(0.94), reason: '$why: stretched');
            } else if (short == 0) {
              expect(fit['marker'], 'green', reason: why);
              expect(fit['conflicts'], isNull, reason: why);
            }
            // (an ordinary build reaches its own face in all of them)
            if (!name.startsWith('Mini') && !name.endsWith('short')) {
              expect(fit['handReachesFace'], isTrue, reason: why);
            }
          }
          if (e.group == 'townHatch') {
            final rim = e.furniture.first;
            expect(rim.kind, 'hatch', reason: why);
            for (var i = 0; i <= n; i += 2) {
              final t = math.min(e.duration * i / n, e.duration - 1e-5);
              final w = posed(t);
              // Through the opening, never through the deck.
              expect(
                _intoDeck(
                      c,
                      rim.w / 2 * k,
                      (rim.top - 0.05) * k,
                      (rim.top - 0.02) * k,
                    ) /
                    k,
                lessThan(0.005),
                reason: '$why at $t: through the deck',
              );
              if (e.id != 'turretStand') continue;
              for (final j in ['handL', 'handR']) {
                final p = joint(w, j);
                expect(
                  p.y - rim.top,
                  inInclusiveRange(0.0, 0.09),
                  reason: '$why at $t: $j on the rim',
                );
                expect(
                  p.x.abs() - rim.w / 2,
                  inInclusiveRange(-0.05, 0.1),
                  reason: '$why at $t: $j at the side of the opening',
                );
              }
            }
            // The hips never jump (coming off the deck's edge least of all).
            var was = Vector3.zero(), speed = Vector3.zero();
            for (var i = 0; i < (e.duration * 60).floor(); i++) {
              final p = joint(posed(i / 60), 'hips');
              final v = (p - was) * 60;
              if (i > 1) {
                expect(
                  (v - speed).length,
                  lessThan(0.4),
                  reason: '$why at ${i / 60}: the hips jump',
                );
              }
              was = p;
              speed = v;
            }
            // Waist-deep in it, standing on the floor inside.
            final inside = posed(e.id == 'hatchIn' ? e.duration - 1e-5 : 0);
            expect(joint(inside, 'hips').y, lessThan(rim.top), reason: why);
            expect(joint(inside, 'chest').y, greaterThan(rim.top), reason: why);
            restPose(c);
            final stood = _worlds(c);
            for (final j in ['footL', 'footR']) {
              expect(
                joint(inside, j).y,
                closeTo(joint(stood, j).y, 0.01),
                reason: '$why: $j on the floor inside',
              );
            }
            // On the deck it stands where the clip says, and both feet stay
            // there until a leg goes over the rim.
            if (e.startsAt ?? e.endsAt case (final x, final y, final z)?) {
              final into = e.startsAt != null;
              for (final at in [0.0, 0.5, 0.9, 1.2]) {
                final w = posed(into ? at : e.duration - 1e-5 - at);
                for (final j in ['footL', 'footR']) {
                  expect(
                    joint(w, j).y - joint(stood, j).y,
                    closeTo(y, 0.012),
                    reason: '$why at $at: $j on the deck',
                  );
                  expect(
                    joint(w, j).z - joint(stood, j).z,
                    closeTo(z, 0.012),
                    reason: '$why at $at: $j stays',
                  );
                }
                if (at == 0) {
                  expect(joint(w, 'hips').x, closeTo(x, 0.01), reason: why);
                }
              }
            }
            if (e.id == 'turretStand') {
              // (a long look to each side)
              Vector3 nose(double t) =>
                  posed(t)['head']!.getColumn(2).xyz.normalized();
              expect(nose(2.0).x, greaterThan(0.4), reason: '$why: her left');
              expect(nose(5.4).x, lessThan(-0.4), reason: '$why: her right');
            }
          }
          if (e.id == 'beckonCome') {
            for (final (out, near) in [(0.85, 1.15), (1.5, 1.9)]) {
              final a = posed(out), b = posed(near);
              // (the middle of the palm, down the hand's bone)
              Vector3 palm(Map<String, Matrix4> w) =>
                  joint(w, 'handR') -
                  w['handR']!.getColumn(1).xyz.normalized() * 0.08;
              final from = palm(a), to = palm(b);
              expect(to.z, lessThan(from.z - 0.06), reason: '$why: drawn in');
              expect(to.y, greaterThan(from.y + 0.03), reason: '$why: and up');
              expect(
                to.y,
                greaterThan(joint(b, 'upperArmR').y - 0.03),
                reason: '$why: beside the face',
              );
              // (the right hand's palm is its +x side, its fingers run down
              // its bone)
              final open = a['handR']!.getColumn(0).xyz.normalized();
              expect(open.y, greaterThan(0.6), reason: '$why: palm up');
              final fingers = b['handR']!.getColumn(1).xyz.normalized();
              expect(-fingers.y, greaterThan(0.6), reason: '$why: fingers up');
            }
          }
          if (e.id == 'kneelToChild' || e.id == 'kneelChildTalk') {
            final w = posed(e.id == 'kneelToChild' ? e.duration - 0.01 : 0);
            final hand = joint(w, 'handL'), knee = joint(w, 'lowerLegL');
            expect(
              hand.z,
              lessThan(knee.z + 0.02),
              reason: '$why: on the thigh',
            );
            expect(
              hand.y - knee.y,
              inInclusiveRange(0.0, 0.24),
              reason: '$why: the hand lies on the knee',
            );
          }
          if (e.id == 'kneelChildTalk') {
            // The talking hand is up before the chest, not down at the thigh.
            for (final t in [2.4, 2.9, 3.4]) {
              final w = posed(t);
              final hand = joint(w, 'handR');
              final hips = joint(w, 'hips'), arm = joint(w, 'upperArmR');
              expect(
                (hand.y - hips.y) / (arm.y - hips.y),
                greaterThan(0.3),
                reason: '$why at $t: the talking hand is up',
              );
              expect(hand.z, greaterThan(arm.z + 0.08), reason: '$why at $t');
            }
          }
          if (e.id == 'standStretch') {
            final w = posed(2.4);
            final head = joint(w, 'head');
            expect(
              joint(w, 'handL').x - head.x,
              greaterThan(0.08),
              reason: '$why: the left arm beside the head',
            );
            expect(
              head.x - joint(w, 'handR').x,
              greaterThan(0.08),
              reason: '$why: the right arm beside the head',
            );
          }
          if (e.id == 'benchSit' || e.id == 'benchUp') {
            final seat = e.furniture.first;
            for (var i = 0; i <= n; i++) {
              final w = posed(math.min(e.duration * i / n, e.duration - 1e-5));
              for (final j in ['handL', 'handR']) {
                final p = joint(w, j);
                if ((p.z - seat.z).abs() > seat.d / 2) continue;
                expect(
                  p.y,
                  greaterThan(seat.top),
                  reason: '$why: $j goes through the bench',
                );
              }
            }
          }
          if (e.id == 'tableTalk' || e.id == 'tableListen') {
            final table = e.furniture.firstWhere((f) => f.kind == 'table');
            final edge = table.z - table.d / 2;
            for (var i = 0; i < n; i += 3) {
              final w = posed(e.duration * i / n);
              for (final j in ['handL', 'handR']) {
                final p = joint(w, j);
                expect(p.y, greaterThan(table.top), reason: '$why: $j over it');
                expect(p.z, greaterThan(edge - 0.14), reason: '$why: $j at it');
              }
              expect(
                _frontAt(c, (table.top - 0.035) * k, (table.top + 0.01) * k) /
                    k,
                lessThan(edge),
                reason: '$why: the table cuts into the belly',
              );
            }
          }
          if (e.id == 'stoolDrink') {
            // The glass comes to the mouth: the right wrist by the head.
            restPose(c);
            clip.apply(2.5);
            final w = _worlds(c);
            final d =
                (w['handR']!.getTranslation() - w['head']!.getTranslation())
                    .length /
                k;
            expect(d, lessThan(0.3), reason: '$why: the glass at the lips');
          }
          restPose(c);
        }
      });
    }
  }, timeout: const Timeout(Duration(minutes: 30)));

  test('the arm a placed hand leaves free is clear of the body', () async {
    final ids = [
      for (final m in moves)
        if (freeArm(m.id) != null) m.id,
    ];
    expect(
      ids,
      containsAll(['pointWay', 'kneelToChild', 'kneelChildUp', 'vapeCast']),
    );
    for (final (name, c) in await _bases()) {
      await bodyCheck(name, () async {
        restPose(c);
        // (a move with room made in it: the figure is measured)
        buildClip(moveById('walk')!, c);
        for (final id in ids) {
          final free = freeArm(id)!, m = moveById(id)!;
          final placed = 'upperArm${free == 'L' ? 'R' : 'L'}';
          restPose(c);
          final clip = buildClip(m, c);
          var deep = 0.0, most = 0.0;
          Vector3? was;
          final n = (m.duration * 30).ceil();
          for (var i = 0; i <= n; i++) {
            restPose(c);
            clip.apply(math.min(m.duration * i / n, m.duration - 1e-5));
            expect(c.joints[placed], isNotNull);
            deep = math.max(deep, freeArmOverlap(c, free));
            final hand = _worlds(c)['hand$free']!.getTranslation();
            if (was != null) most = math.max(most, (hand - was).length);
            was = hand;
          }
          // (a vape puff's rocking body: its arm swings close by the hip)
          final everyday = everydayById.containsKey(id);
          // (the shortest build's lookout: any room made there is worse at
          // another moment, so it is left as it was: 25 mm in its shorts)
          final left = id == 'lookout' && name.endsWith('short');
          expect(
            deep,
            lessThan(
              left
                  ? 0.026
                  : everyday
                  ? 0.012
                  : 0.035,
            ),
            reason: '$name, $id: the $free arm is in the body or its clothes',
          );
          // (nor does the hand jump from one side of a thigh to the other)
          if (everyday) {
            expect(
              most,
              lessThan(0.06),
              reason: '$name, $id: $free hand jumps',
            );
          }
        }
      });
    }
  }, timeout: const Timeout(Duration(minutes: 15)));

  test('the moves that follow each other join', () async {
    final bases = await _bases();
    for (final (name, c) in [bases[1], bases[7], bases.last]) {
      final k = everydayScale(c);
      for (final (a, b) in _joins) {
        if (everydayById[a] == null || everydayById[b] == null) continue;
        final ca = buildClip(moveById(a)!, c), cb = buildClip(moveById(b)!, c);
        restPose(c);
        ca.apply(ca.duration - 1e-5);
        final wa = _worlds(c);
        restPose(c);
        cb.apply(0);
        final wb = _worlds(c);
        for (final j in ['hips', 'head', 'handL', 'handR', 'footL', 'footR']) {
          expect(
            (wa[j]!.getTranslation() - wb[j]!.getTranslation()).length / k,
            lessThan(0.03),
            reason: '$name: $a to $b, $j',
          );
        }
        restPose(c);
      }
    }
  });

  test('every seated loop has the same hips and feet', () async {
    final bases = await _bases();
    for (final (name, c) in [bases[1], bases[7], bases.last]) {
      final k = everydayScale(c);
      final seated = [
        for (final e in all)
          if (e.group == 'townSeat' && e.loop) e,
      ];
      expect(seated.length, greaterThan(3));
      Map<String, Vector3> at(Everyday e) {
        restPose(c);
        buildClip(moveById(e.id)!, c).apply(0);
        final w = _worlds(c);
        return {
          for (final j in ['hips', 'footL', 'footR']) j: w[j]!.getTranslation(),
        };
      }

      final first = at(seated.first);
      for (final e in seated.skip(1)) {
        final p = at(e);
        for (final j in first.keys) {
          expect(
            (p[j]! - first[j]!).length / k,
            lessThan(j == 'hips' ? 0.03 : 0.012),
            reason: '$name: ${e.id}, $j',
          );
        }
      }
      restPose(c);
    }
  });

  test('a game export says what each move needs', () {
    final model = buildModelJob((junoDesign.toJson(), FacetLook.ps1.index));
    final rig = facetRig(model, skinned: true);
    final k = everydayScale(rig);
    for (final e in all) {
      final x = bakeGlbClip(e.id, rig, use: gameClips[e.id]).extras;
      expect(x['scene'], 'field', reason: e.id);
      // (gear is put away for them: gear_state.dart)
      expect(gearStowed(e.id, Loadout.swordShield), isTrue, reason: e.id);
      // (the walk with a box says how fast the root goes)
      if (e.id == 'boxWalk') {
        expect(x['rootSpeed'] as num, inInclusiveRange(0.4, 1.2));
      }
      final every = x['everyday'] as Map<String, Object?>;
      expect(every['scale'] as num, closeTo(k, 1e-3));
      final furniture = every['furniture'] as List;
      expect(furniture.length, e.furniture.length, reason: e.id);
      for (final (i, f) in e.furniture.indexed) {
        final g = furniture[i] as Map;
        expect(g['kind'], f.kind);
        expect(g.containsKey('arms'), f.kind == 'armchair');
        final at = g['at'] as List, size = g['size'] as List;
        expect(at[0] as num, closeTo(f.x * k, 1e-3));
        expect(at[2] as num, closeTo(f.z * k, 1e-3));
        expect(at[1] as num, closeTo(f.top * k, 1e-3));
        expect(size[0] as num, closeTo(f.w * k, 1e-3));
        expect(size[1] as num, closeTo(f.d * k, 1e-3));
        // (a table drawn in over the knees says where it stands before)
        final out = g['pushedOut'] as List?;
        expect(out == null, f.out == 0, reason: e.id);
        if (out != null) {
          expect(out[2] as num, closeTo((f.z + f.out) * k, 1e-3));
        }
      }
      if (e.seatAt != null) {
        expect((furniture.first as Map)['rests'], isTrue, reason: e.id);
      }
      // Where it stands on a hatch's deck.
      for (final (key, p) in [('startsAt', e.startsAt), ('endsAt', e.endsAt)]) {
        final at = every[key] as List?;
        expect(at == null, p == null, reason: '${e.id}: $key');
        if (p case (final px, final py, final pz)?) {
          expect(at![0] as num, closeTo(px * k, 1e-3), reason: e.id);
          expect(at[1] as num, closeTo(py * k, 1e-3), reason: e.id);
          expect(at[2] as num, closeTo(pz * k, 1e-3), reason: e.id);
        }
      }
      // Where the work is done and when it sounds, to the figure's size.
      if (e.workAt case (final wx, final wy, final wz)?) {
        final at = every['workAt'] as List;
        expect(at[0] as num, closeTo(wx * k, 1e-3), reason: e.id);
        expect(at[1] as num, closeTo(wy * k, 1e-3), reason: e.id);
        expect(at[2] as num, closeTo(wz * k, 1e-3), reason: e.id);
      } else {
        expect(every['workAt'], isNull, reason: e.id);
      }
      expect(
        [
          for (final c in (every['cues'] as List?) ?? const [])
            ((c as Map)['name'], c['at']),
        ],
        e.cues,
        reason: e.id,
      );
      // Asleep: the eyes shut, and open where it wakes, in order, each a
      // picture the file has.
      final faces = (every['faces'] as List?)?.cast<Map>();
      expect(faces != null, e.group == 'townSleep', reason: e.id);
      if (faces != null) {
        expect(faces.first['at'], 0, reason: e.id);
        for (var i = 1; i < faces.length; i++) {
          expect(faces[i]['at'], greaterThan(faces[i - 1]['at'] as num));
          expect(faces[i]['face'], isNot(faces[i - 1]['face']));
        }
        for (final f in faces) {
          final at = (f['at'] as num) + 0.05;
          final shut = e.asleep.any((s) => at >= s.$1 && at < s.$2);
          expect(f['face'], shut ? 'face_blink' : 'face_neutral');
          expect(asleepAt(e.id, at), shut);
        }
      }
      for (final h in e.shapes.entries) {
        expect((x['hands'] as Map)[h.key], h.value, reason: e.id);
      }
      final held = every['held'] as List?;
      expect(held?.length ?? 0, e.held.length, reason: e.id);
      for (final (i, h) in e.held.indexed) {
        final g = held![i] as Map;
        expect(g['item'], h.item);
        expect(g['hand'], h.hand);
        expect(g['attach'], h.hand == 'left' ? 'grip_L' : 'grip_R');
        if (h.size case (final sw, final sh, final sd)?) {
          final size = g['size'] as List;
          expect(size[0] as num, closeTo(sw * k, 1e-3), reason: e.id);
          expect(size[1] as num, closeTo(sh * k, 1e-3), reason: e.id);
          expect(size[2] as num, closeTo(sd * k, 1e-3), reason: e.id);
        }
        if (h.take != null && h.release != null) {
          expect(g['take'] as num, lessThan(g['release'] as num));
        }
        final hands = x['hands'] as Map;
        // (a holding hand is a fist; flat on a box's sides it is not)
        final shape = h.open ? isNot('fist') : equals(h.shape);
        if (h.hand != 'left') expect(hands['R'], shape, reason: e.id);
        if (h.hand != 'right') expect(hands['L'], shape, reason: e.id);
      }
    }
  });

  test('a written .glb says whether the hands reach the face', () {
    final short = equipBases
        .firstWhere((b) => b.$1 == 'Extreme sliders, short')
        .$2;
    Map<String, Map<Object?, Object?>> fits(Map<String, dynamic> design) => {
      for (final a
          in _json(facetGlbJob((design, FacetLook.ps1.index)))['animations']
              as List)
        if ((a as Map)['extras'] case {
          'everyday': {'fit': final Map<Object?, Object?> fit},
        })
          a['name'] as String: fit,
    };
    final yes = fits(junoDesign.toJson()), no = fits(short.toJson());
    // A tall hat (and head) under a vehicle: said for that move.
    final fitsUnder = yes.remove('underCarWork')!;
    expect(fitsUnder['headFitsUnder'], isTrue);
    expect(fitsUnder['marker'], 'green');
    final under = no.remove('underCarWork')!;
    expect(under['headFitsUnder'], isFalse);
    expect(under['marker'], 'red');
    expect(under['blocks'], isFalse);
    expect(under['through'] as num, greaterThan(0.05));
    expect(
      ((under['conflicts'] as List).single as Map)['code'],
      'headThroughVehicle',
    );
    // The arm hanging free in the shorts: said on the lookout.
    expect(
      [
        for (final e in no.entries)
          for (final c in (e.value['conflicts'] as List? ?? const []))
            if ((c as Map)['code'] == 'armInBody') (e.key, c['part']),
      ],
      [('lookout', 'left arm')],
    );
    // Every one of them still exports, on both.
    expect(yes.keys, unorderedEquals(_atFace.keys));
    expect(no.keys, unorderedEquals(_atFace.keys));
    for (final e in yes.entries) {
      expect(e.value['handReachesFace'], isTrue, reason: e.key);
      expect(e.value['marker'], 'green', reason: e.key);
      expect(e.value['short'], 0, reason: e.key);
    }
    for (final (id, into) in [
      ('lookout', 'brow'),
      ('wipeBrow', 'brow'),
      ('standScratchHead', 'head'),
      ('binocularsLook', 'eyes'),
    ]) {
      final f = no[id]!;
      expect(f['handReachesFace'], isFalse, reason: id);
      expect(f['marker'], 'red', reason: id);
      expect(f['blocks'], isFalse, reason: id);
      expect(f['short'] as num, greaterThan(0.03), reason: id);
      final c = (f['conflicts'] as List).first as Map;
      expect(c['code'], 'handShortOfFace', reason: id);
      expect(c['part'], 'right hand', reason: id);
      expect(c['into'], into, reason: id);
      expect(c['says'], contains('mm short'), reason: id);
    }
    expect(no['cough']!['handReachesFace'], isTrue);
  }, timeout: const Timeout(Duration(minutes: 15)));

  test('a written .glb carries them, read back', () async {
    final glb = facetGlbJob((junoDesign.toJson(), FacetLook.ps1.index));
    final json = _json(glb);
    final anims = {
      for (final a in json['animations'] as List)
        (a as Map)['name'] as String: a,
    };
    for (final e in everydayAll) {
      final a = anims[e.id];
      expect(a, isNotNull, reason: e.id);
      final x = a!['extras'] as Map;
      expect(x['moveId'], e.id);
      expect(x['loop'], e.loop);
      expect(x['group'], e.group);
      final every = x['everyday'] as Map;
      expect(
        [for (final f in every['furniture'] as List) (f as Map)['kind']],
        [for (final f in e.furniture) f.kind],
        reason: e.id,
      );
      if (e.id == 'tableTalk' || e.id == 'tableListen') {
        final table = (every['furniture'] as List).last as Map;
        expect((table['pushedOut'] as List).length, 3, reason: e.id);
      }
      expect((every['held'] as List?)?.length ?? 0, e.held.length);
      expect(
        (every['startsAt'] as List?)?.length,
        e.startsAt == null ? null : 3,
      );
      expect((every['endsAt'] as List?)?.length, e.endsAt == null ? null : 3);
      expect((every['workAt'] as List?)?.length, e.workAt == null ? null : 3);
      expect(
        [
          for (final c in (every['cues'] as List?) ?? const [])
            (c as Map)['name'],
        ],
        [for (final (name, _) in e.cues) name],
        reason: e.id,
      );
    }
    // engine3d's own reader loads the clips, and they move the skeleton.
    final model = await loadGltfModel(glb, name: 'juno');
    for (final e in everydayAll) {
      final clip = model.animations[e.id];
      expect(clip, isNotNull, reason: e.id);
      expect(clip!.duration, closeTo(e.duration, 0.04), reason: e.id);
      expect(clip.channels.length, greaterThan(10), reason: e.id);
    }
  }, timeout: const Timeout(Duration(minutes: 15)));
}
