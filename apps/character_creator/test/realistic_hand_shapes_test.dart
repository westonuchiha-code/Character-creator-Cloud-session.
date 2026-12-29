// The low-poly figures' hands in their moves, read back from the exported
// file: a closed hand is its own shape (a fist, a grip), never the straight
// one squashed; every shape a clip names is a piece in the file; and the
// two arms do not go through each other where one swings past the other.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart' show clipUse;
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

const _moves = [
  'idle', 'emoResolve', 'battleIdle', 'battleIdleEase', 'guard', //
  'ladderClimb', 'ropeClimb', 'ledgeDrop', 'doorOpen', 'giveItem',
  'drinkPotion', 'limitStarfall', 'limitSteelRush', 'swordCut',
];

void main() {
  for (final sex in RealisticSex.values) {
    test('${sex.label}: hands close by changing shape', () async {
      final glb = realisticGlbJob((
        RealisticDesign.dressed(sex: sex).toJson(),
        _moves,
        false,
        64,
      ));
      final length = ByteData.sublistView(glb).getUint32(12, Endian.little);
      final json = jsonDecode(
        utf8.decode(Uint8List.sublistView(glb, 20, 20 + length)),
      ) as Map<String, Object?>;
      final nodes = (json['nodes'] as List).cast<Map<String, Object?>>();
      final set = ((json['asset'] as Map)['extras'] ?? json['extras']) as Map?;
      expect(set, isNotNull);
      final names = {for (final n in nodes) n['name']};
      final clips = {
        for (final a in (json['animations'] as List).cast<Map>())
          a['name'] as String: a,
      };
      for (final id in _moves) {
        final a = clips[id]!, e = a['extras'] as Map;
        // What a game plays it for, as in every other character's file.
        expect(
          (e['scene'], e['group']),
          (clipUse(id)!.scene, clipUse(id)!.group),
          reason: id,
        );
        for (final c in (a['channels'] as List).cast<Map>()) {
          final t = c['target'] as Map;
          if (t['path'] != 'scale') continue;
          expect(
            nodes[t['node'] as int]['name'],
            isNot(startsWith('hand')),
            reason: '$id squashes a hand',
          );
        }
        final shapes = [
          for (final h in (e['hands'] as Map).entries) (h.key, h.value),
          for (final h in (e['handChanges'] as List? ?? const []).cast<Map>())
            (h['hand'], h['shape']),
        ];
        for (final (side, shape) in shapes) {
          expect(names, contains('mesh_hand_${side}_$shape'), reason: id);
        }
        var last = 0.0;
        for (final h in (e['handChanges'] as List? ?? const []).cast<Map>()) {
          final at = (h['at'] as num).toDouble();
          expect(at, inInclusiveRange(last, (e['duration'] as num) + 1e-3));
          last = at;
        }
      }
      Map hands(String id) => (clips[id]!['extras'] as Map)['hands'] as Map;
      List then(String id) =>
          (clips[id]!['extras'] as Map)['handChanges'] as List? ?? const [];
      expect(hands('idle'), {'L': 'open', 'R': 'open'});
      expect(hands('emoResolve'), {'L': 'fist', 'R': 'fist'});
      expect(hands('guard'), {'L': 'fist', 'R': 'fist'});
      expect(hands('battleIdleEase'), {'L': 'relaxed', 'R': 'relaxed'});
      expect(hands('drinkPotion'), {'L': 'open', 'R': 'fist'});
      expect([
        for (final h in then('ladderClimb')) h['shape'],
      ], contains('grip'));
      expect(hands('ledgeDrop')['R'], 'grab');
      expect([for (final h in then('ledgeDrop')) h['shape']], contains('open'));
      expect(then('idle'), isEmpty);

      // Where the arms pass: fore arm to fore arm, elbow to finger tips.
      final file = await loadGltfModel(glb, name: sex.name);
      for (final id in ['limitStarfall', 'limitSteelRush', 'swordCut']) {
        final clip = file.animations[id]!;
        for (var t = 0.0; t < clip.duration; t += 1 / 30) {
          clip.apply(t);
          final w = <String, Matrix4>{};
          file.node.visit(Matrix4.identity(), (n, m) => w[n.name] = m.clone());
          List<Vector3> arm(String s) {
            final a = w['lowerArm$s']!.getTranslation();
            final b = w['hand$s']!.transformed3(Vector3(0, -0.09, 0));
            return [for (var i = 0; i <= 12; i++) a + (b - a) * (i / 12)];
          }

          var near = double.infinity;
          for (final p in arm('L')) {
            for (final q in arm('R')) {
              if (p.distanceTo(q) < near) near = p.distanceTo(q);
            }
          }
          expect(
            near,
            greaterThan(0.075),
            reason: '$id: the arms meet at ${t.toStringAsFixed(2)} s',
          );
        }
      }
    });
  }
}
