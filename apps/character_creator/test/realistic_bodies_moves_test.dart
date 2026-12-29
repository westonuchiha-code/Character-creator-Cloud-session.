// The moves on the ten low-poly body types (skinny, average, athletic,
// stocky / curvy, heavy / plus), read back from the exported file: hands and
// arms out of the head, the trunk and each other. Every body gets the moves
// that went wrong on them.
//
// One body at a time: --dart-define=WHO=man_stocky
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/move_fit.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

const _who = String.fromEnvironment('WHO');

/// How deep (mm) each kind may be, by move. A kind not named is not limited
/// here (a hand resting on a thigh, a loose seam).
const _most = {
  'wipeBrow': {'armHead': 22, 'armTrunk': 42},
  'ropeClimb': {'armHead': 10, 'armTrunk': 10},
  'wallClimb': {'armHead': 10, 'armTrunk': 10, 'armLeg': 10},
  'ladderClimb': {'armHead': 10, 'armTrunk': 10, 'armLeg': 10},
  'emoUnimpressed': {'hands': 35, 'armTrunk': 20},
  'poseArmsFoldedMirror': {'hands': 40, 'armTrunk': 20},
  'leanWall': {'hands': 40, 'armTrunk': 30},
  'talkWhisper': {'armLeg': 20, 'armTrunk': 20},
};

const _bodies = r'''
{"man_skinny":{"body":"male","proportions":{"legs":1.05,"shoulders":1.0,"build":1.0,"height":0.97},"tweaks":{"torsoWidth":-0.3,"torsoLength":0.2,"hips":0.3,"armWidth":-0.3,"legWidth":0.4,"neckWidth":-0.1,"belly":-0.7,"muscle":-0.3,"feet":0.2},"shape":{"waist":0.0,"seat":-0.3,"thighs":-0.8,"calves":-0.1,"abs":-0.2,"tone":-0.5,"shoulderHeight":-0.2}},
"man_average":{"body":"male","proportions":{"legs":0.96,"shoulders":0.99,"build":1.08,"height":1.03},"tweaks":{"torsoWidth":-0.5,"torsoLength":-0.3,"hips":0.1,"armWidth":-0.1,"legWidth":0.0,"neckWidth":-0.1,"belly":0.0,"muscle":0.0,"feet":0.2},"shape":{"waist":-0.1,"seat":-0.3,"thighs":-0.2,"calves":0.1,"abs":-0.5,"tone":-0.2,"shoulderHeight":0.0}},
"man_athletic":{"body":"male","proportions":{"legs":0.91,"shoulders":1.13,"build":1.08,"height":1.09},"tweaks":{"torsoWidth":-0.8,"torsoLength":-0.8,"hips":0.0,"armWidth":0.2,"legWidth":0.0,"neckWidth":0.5,"belly":-0.6,"muscle":0.0,"feet":0.2},"shape":{"waist":0.0,"seat":-0.3,"thighs":0.0,"calves":0.2,"abs":0.4,"tone":0.6,"shoulderHeight":0.4}},
"man_stocky":{"body":"male","proportions":{"legs":0.89,"shoulders":0.92,"build":1.08,"height":1.08},"tweaks":{"torsoWidth":0.0,"torsoLength":-0.5,"hips":0.3,"armWidth":0.2,"legWidth":0.6,"neckWidth":0.7,"belly":0.4,"muscle":0.1,"feet":0.2},"shape":{"waist":-0.1,"seat":-0.3,"thighs":-0.8,"calves":0.0,"abs":-0.8,"tone":0.0,"shoulderHeight":0.3}},
"man_heavy":{"body":"male","proportions":{"legs":0.85,"shoulders":0.85,"build":1.09,"height":1.13},"tweaks":{"torsoWidth":0.3,"torsoLength":-0.9,"hips":0.3,"armWidth":0.1,"legWidth":0.3,"neckWidth":0.3,"belly":0.6,"muscle":0.0,"feet":0.2},"shape":{"waist":1.0,"seat":-0.3,"thighs":-0.3,"calves":0.1,"abs":-1.0,"tone":-0.7,"shoulderHeight":-0.3}},
"woman_skinny":{"body":"female","proportions":{"legs":0.99,"shoulders":0.94,"build":1.0,"height":0.99,"head":1.04},"tweaks":{"torsoWidth":0.0,"torsoLength":0.6,"hips":-0.2,"armWidth":-0.1,"legWidth":0.2,"neckWidth":-0.1,"belly":-0.1,"muscle":0.0,"bust":-0.5},"shape":{"waist":0.5,"seat":0.0,"thighs":-0.9,"calves":0.2,"abs":0.0,"tone":-0.3,"shoulderHeight":0.0}},
"woman_average":{"body":"female","proportions":{"legs":0.95,"shoulders":0.94,"build":1.1,"height":1.01,"head":1.04},"tweaks":{"torsoWidth":-0.2,"torsoLength":0.5,"hips":-0.1,"armWidth":0.1,"legWidth":0.0,"neckWidth":0.0,"belly":0.3,"muscle":0.0,"bust":0.1},"shape":{"waist":0.0,"seat":0.0,"thighs":-0.4,"calves":0.3,"abs":-0.4,"tone":-0.3,"shoulderHeight":-0.4}},
"woman_athletic":{"body":"female","proportions":{"legs":0.98,"shoulders":1.03,"build":1.08,"height":0.99,"head":1.04},"tweaks":{"torsoWidth":-0.3,"torsoLength":0.6,"hips":-0.2,"armWidth":0.6,"legWidth":0.4,"neckWidth":0.9,"belly":0.0,"muscle":0.0,"bust":-0.1},"shape":{"waist":0.7,"seat":0.0,"thighs":-0.3,"calves":0.4,"abs":0.7,"tone":0.8,"shoulderHeight":0.4}},
"woman_curvy":{"body":"female","proportions":{"legs":0.91,"shoulders":1.02,"build":1.12,"height":1.05,"head":1.04},"tweaks":{"torsoWidth":-0.8,"torsoLength":0.1,"hips":0.1,"armWidth":0.0,"legWidth":0.0,"neckWidth":-0.4,"belly":0.3,"muscle":0.0,"bust":0.7},"shape":{"waist":-0.2,"seat":0.0,"thighs":-0.4,"calves":0.2,"abs":-0.6,"tone":-0.5,"shoulderHeight":-0.3}},
"woman_plus":{"body":"female","proportions":{"legs":0.91,"shoulders":0.94,"build":1.14,"height":1.04,"head":1.04},"tweaks":{"torsoWidth":0.3,"torsoLength":0.3,"hips":0.3,"armWidth":0.6,"legWidth":0.8,"neckWidth":1.0,"belly":1.0,"muscle":0.0,"bust":0.9},"shape":{"waist":0.4,"seat":0.0,"thighs":-0.6,"calves":0.2,"abs":-1.0,"tone":-0.8,"shoulderHeight":-0.6}}}
''';

/// The file's figure with the hand shapes a clip asks for, as a game swaps
/// them (EXPORTS.md, "Hands").
class _Handed {
  _Handed(this._glb) {
    final long = ByteData.sublistView(_glb).getUint32(12, Endian.little);
    _json = utf8.decode(Uint8List.sublistView(_glb, 20, 20 + long));
    _rest = Uint8List.sublistView(_glb, 20 + long);
    for (final a in (jsonDecode(_json) as Map)['animations'] as List) {
      _extras[(a as Map)['name'] as String] = a['extras'] as Map;
    }
  }

  final Uint8List _glb;
  late final String _json;
  late final Uint8List _rest;
  final _extras = <String, Map>{};
  final models = <String, GltfModel>{};

  List<Map> _changes(String id) =>
      (_extras[id]!['handChanges'] as List? ?? const []).cast<Map>();

  /// Which shapes the hands have at [t] seconds of [id]: 'left|right'.
  String at(String id, double t) {
    final h = <Object?, Object?>{
      'L': 'open',
      'R': 'open',
      ...?(_extras[id]!['hands'] as Map?),
    };
    for (final c in _changes(id)) {
      if ((c['at'] as num) <= t + 1e-6) h[c['hand']] = c['shape'];
    }
    return '${h['L']}|${h['R']}';
  }

  Set<String> all(String id) => {
    at(id, 0),
    for (final c in _changes(id)) at(id, (c['at'] as num).toDouble()),
  };

  Future<GltfModel> model(String shapes) async {
    if (models[shapes] case final m?) return m;
    final [l, r] = shapes.split('|');
    final want = {'mesh_hand_L_$l', 'mesh_hand_R_$r'};
    final json = jsonDecode(_json) as Map<String, Object?>;
    for (final n in (json['nodes'] as List).cast<Map>()) {
      if (!'${n['name']}'.startsWith('mesh_hand_')) continue;
      if (want.contains(n['name'])) {
        n.remove('extensions');
        n['skin'] = 0;
      } else {
        n['extensions'] = {
          'KHR_node_visibility': {'visible': false},
        };
      }
    }
    final text = utf8.encode(jsonEncode(json));
    final b = [...text, for (var i = text.length; i % 4 != 0; i++) 32];
    Uint8List u32(int v) =>
        (ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List();
    final out = BytesBuilder()
      ..add(Uint8List.sublistView(_glb, 0, 8))
      ..add(u32(20 + b.length + _rest.length))
      ..add(u32(b.length))
      ..add(Uint8List.sublistView(_glb, 16, 20))
      ..add(b)
      ..add(_rest);
    final m = await loadGltfModel(out.takeBytes(), name: shapes);
    expect({
      for (final x in _shown(m.node))
        if (x.name.startsWith('mesh_hand_')) x.name,
    }, want);
    return models[shapes] = m;
  }
}

List<Node> _shown(Node n) => [
  if (n.visible) n,
  if (n.visible)
    for (final c in n.children) ..._shown(c),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final bodies = (jsonDecode(_bodies) as Map).cast<String, Map>();
  for (final MapEntry(key: name, value: body) in bodies.entries) {
    if (_who.isNotEmpty && !_who.split(',').contains(name)) continue;
    test(
      '$name: arms and hands out of the body in the exported file',
      () async {
        final d = RealisticDesign.fromJson({
          ...RealisticDesign.dressed(
            sex: body['body'] == 'male'
                ? RealisticSex.male
                : RealisticSex.female,
          ).toJson(),
          ...body.cast<String, Object?>(),
          'top': 'low_tank_ribbed',
          'bottom': 'low_jeans_straight',
        });
        final ids = ['idle', ..._most.keys];
        final file = _Handed(realisticGlbJob((d.toJson(), ids, false, 64)));
        final size = RealisticBody.build(d).spec.hipsY / FacetCharacter.liftRef;
        final figures = <String, MoveFitBody>{};
        final wrong = <String>[];
        // (the hand is on the brow, so the file does not call the arm short)
        final fit =
            (file._extras['wipeBrow']!['everyday'] as Map)['fit'] as Map;
        if (fit['handReachesFace'] != true || fit['short'] as num > 0.01) {
          wrong.add('wipeBrow marked short of the face: $fit');
        }
        for (final id in _most.keys) {
          for (final shapes in file.all(id)) {
            if (figures.containsKey(shapes)) continue;
            final m = await file.model(shapes);
            final f = figures[shapes] = MoveFitBody(m.node, size: size);
            m.animations['idle']!.apply(0);
            f.rest = f.measure();
          }
          final long = file.models[file.at(id, 0)]!.animations[id]!.duration;
          final n = (long * 10).ceil();
          final deep = <String, double>{}, when = <String, double>{};
          for (var i = 0; i <= n; i++) {
            final t = long * i / n - (i == n ? 1e-5 : 0);
            final shapes = file.at(id, t);
            file.models[shapes]!.animations[id]!.apply(t);
            final hits = figures[shapes]!.measure();
            for (final (k, kind) in moveFitKinds.indexed) {
              if (hits[k].depth <= (deep[kind] ?? 0)) continue;
              deep[kind] = hits[k].depth;
              when[kind] = t;
            }
          }
          for (final MapEntry(key: kind, value: most) in _most[id]!.entries) {
            final mm = ((deep[kind] ?? 0) * 1000).round();
            if (mm > most) {
              wrong.add(
                '$id $kind $mm mm (at most $most) '
                'at ${when[kind]!.toStringAsFixed(2)} s',
              );
            }
          }
        }
        expect(wrong, isEmpty);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
}
