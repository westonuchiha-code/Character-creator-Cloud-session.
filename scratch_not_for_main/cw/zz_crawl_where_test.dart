// The crawls (moves_crawl.dart), read back from the exported file: carried
// along at the clip's own speed, the knee, elbow or palm that is down stands
// still on the floor, nothing of the figure goes into it, no joint jumps
// and the loop closes.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_crawl.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/hands_shown.dart';
import 'equip_fit_common.dart' show equipBases;

void main() {
  test('the crawls are listed for games', () {
    for (final id in crawlIds) {
      expect(moveById(id)?.loop, isTrue, reason: id);
      expect(gameClips[id]?.group, 'locomotion', reason: id);
      expect(glbMoveIds(), contains(id));
    }
  });

  final files = <String, Uint8List Function()>{
    for (final sex in RealisticSex.values)
      sex.label: () => realisticGlbJob((
        RealisticDesign.dressed(sex: sex).toJson(),
        crawlIds,
        false,
        64,
      )),
    for (final (name, d) in equipBases)
      // (the smallest and the far ends of the sliders are for people who
      // do a few simple things: EXPORTS.md, `fitMarkers.body`)
      if (!name.startsWith('Mini') && !name.startsWith('Extreme'))
        name: () => facetGlbJob((d.toJson(), FacetLook.ps1.index)),
  };
  for (final e in files.entries) {
    test('${e.key}: what is down stays put on the floor', () async {
      final glb = e.value();
      final length = ByteData.sublistView(glb).getUint32(12, Endian.little);
      final json = jsonDecode(
        utf8.decode(Uint8List.sublistView(glb, 20, 20 + length)),
      ) as Map;
      // (each clip with the hands it says it is done with)
      final shown = <String, GltfModel>{};
      final bad = <String>[];
      for (final a in (json['animations'] as List).cast<Map>()) {
        final id = a['name'] as String;
        if (!crawlIds.contains(id)) continue;
        final v = ((a['extras'] as Map)['rootSpeed'] as num).toDouble();
        final hands = handsAt(glb, id, 0);
        expect(hands, crawlHands[id], reason: '${e.key} $id');
        final file = shown['$hands'] ??= await loadGltfModel(
          withHands(glb, hands),
          name: e.key,
        );
        final clip = file.animations[id]!, d = clip.duration;
        final n = (d * 30).round();
        var most = 0.0, under = 0.0, over = 0.0, jump = 0.0;
        // Each corner that rests on the floor from one picture to the next:
        // the stillest of them has not moved.
        var was = <int, Vector3>{}; var deep = '';
        Map<String, Quaternion>? turned, first;
        for (var i = 0; i <= n; i++) {
          final t = d * i / n;
          clip.apply(math.min(t, d - 1e-6));
          updateSkins(file.node);
          final now = <int, Vector3>{}, q = <String, Quaternion>{};
          var low = double.infinity, mesh = 0;
          file.node.visit(Matrix4.identity(), (node, w) {
            if (facetJoints.contains(node.name)) {
              q[node.name] = node.rotation.clone()..normalize();
            }
            // (long hair hangs down past a low face: it is not the body)
            if (node.skin == null ||
                !node.visible ||
                node.name.contains('hair')) {
              return;
            }
            mesh++;
            final p = node.mesh!.positions;
            for (var k = 0; k < p.length; k += 3) {
              if (p[k + 1] < low && -p[k + 1] > under) {
                final sk = node.skin!, v = k ~/ 3;
                var b = 0;
                for (var j = 1; j < 4; j++) {
                  if (sk.weights[v * 4 + j] > sk.weights[v * 4 + b]) b = j;
                }
                final q = sk.bindPositions;
                deep = '${node.name}/${sk.joints[sk.jointIndices[v * 4 + b]].name} at ${(t / d).toStringAsFixed(2)} bind ${q[k].toStringAsFixed(3)} ${q[k+1].toStringAsFixed(3)} ${q[k+2].toStringAsFixed(3)}';
              }
              low = math.min(low, p[k + 1]);
              if (p[k + 1] < 0.012) {
                now[mesh * 1000000 + k] = Vector3(
                  p[k],
                  p[k + 1],
                  p[k + 2] + v * t,
                );
              }
            }
          });
          under = math.max(under, -low);
          over = math.max(over, low);
          var still = double.infinity;
          for (final c in now.entries) {
            final o = was[c.key];
            if (o != null) still = math.min(still, (c.value - o).length);
          }
          if (still.isFinite) most = math.max(most, still);
          was = now;
          double off(Map<String, Quaternion> x) => q.entries
              .map((j) {
                final o = x[j.key]!, b = j.value;
                double far(double way) => math.sqrt(
                  math.pow(o.x - way * b.x, 2) +
                      math.pow(o.y - way * b.y, 2) +
                      math.pow(o.z - way * b.z, 2) +
                      math.pow(o.w - way * b.w, 2),
                );
                final c = math.min(far(1), far(-1)) / 2;
                return 4 * math.asin(math.min(1, c)) * 180 / math.pi;
              })
              .reduce(math.max);
          if (turned != null) jump = math.max(jump, off(turned));
          turned = q;
          first ??= q;
          if (i == n && off(first) > 1) bad.add('$id does not close');
        }
        String mm(double x) => (x * 1000).toStringAsFixed(1);
        print(
          '${e.key} $id: slides ${mm(most)} mm a picture, over ${mm(over)}, '
          'under ${mm(under)}, turns ${jump.toStringAsFixed(0)} degrees | $deep',
        );
        if (most > 0.004) bad.add('$id slides');
        if (over > 0.012) bad.add('$id floats');
        if (under > 0.012) bad.add('$id sinks');
        if (jump > 40) bad.add('$id jumps');
      }
      expect(bad, isEmpty);
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
