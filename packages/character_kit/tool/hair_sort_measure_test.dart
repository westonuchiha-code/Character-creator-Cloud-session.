// Measures draw-order errors on the head for every hair style: each style
// on Juno, Kei, Bo and Rookie 2, ears on and off, from 16 turns at 3
// heights, drawn the engine's way with and without its exact order
// (Renderer.exactSort) and compared with a depth-buffered drawing of the
// same triangles (lib/sort_check.dart). Writes hair_sort.csv to OUT.
//
//   flutter test tool/hair_sort_measure_test.dart --dart-define=OUT=/dir
//       (--dart-define=ONLY=bob,spikes  --dart-define=SIZE=128)
import 'dart:io';

import 'package:character_kit/facet.dart';
import 'package:character_kit/sort_check.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

CharacterDesign withEars(CharacterDesign d, bool on) =>
    d.copyWith(face: FaceDesign.fromJson({...d.face.toJson(), 'ears': on}));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const size = int.fromEnvironment('SIZE', defaultValue: 128);
  const onlyArg = String.fromEnvironment('ONLY');
  final only = onlyArg.isEmpty ? null : onlyArg.split(',');
  test('hair sort measure', () async {
    final styles = [
      for (final p in FacetParts.inSlot(PartSlot.hair))
        if (only == null || only.contains(p.id)) p.id,
    ];
    final people = [junoDesign, keiDesign, boDesign, sortCheckRookie2];
    final lines = <String>[
      'style,person,ears,headPx,beforeWrong,afterWrong,beforeWorst,afterWorst,'
          'beforeCross,afterCross',
    ];
    final r = Renderer();
    final watch = Stopwatch()..start();
    var exactMs = 0, frames = 0;
    final pb = <String, int>{}, pa = <String, int>{};
    for (final s in styles) {
      for (final person in people) {
        for (final ears in const [false, true]) {
          final d = withEars(person.copyWith(hair: s), ears);
          final spec = d.toSpec();
          final c = await instantiateFacet(FacetModel.build(spec));
          c.restPose();
          final scene = Scene(sky: 0xFF000000, fogNear: 50, fogFar: 90)
            ..root.add(c.root);
          var px = 0, wb = 0, wa = 0, cb = 0, ca = 0;
          var worstB = 0.0, worstA = 0.0;
          for (final (yaw, pitch) in sortCheckViews) {
            final cam = sortCheckCamera(spec, yaw, pitch);
            Renderer.exactSort = false;
            final b = sortCheckFrame(r, scene, cam, size);
            Renderer.exactSort = true;
            final t0 = watch.elapsedMicroseconds;
            final a = sortCheckFrame(r, scene, cam, size);
            exactMs += watch.elapsedMicroseconds - t0;
            frames++;
            px += a.headPx;
            wb += b.wrongPx;
            wa += a.wrongPx;
            cb += b.crossPx;
            b.pairs.forEach((k, v) => pb[k] = (pb[k] ?? 0) + v);
            a.pairs.forEach((k, v) => pa[k] = (pa[k] ?? 0) + v);
            ca += a.crossPx;
            if (b.per10k > worstB) worstB = b.per10k;
            if (a.per10k > worstA) worstA = a.per10k;
          }
          lines.add(
            '$s,${person.name},$ears,$px,$wb,$wa,'
            '${worstB.toStringAsFixed(1)},${worstA.toStringAsFixed(1)},$cb,$ca',
          );
          r.clearCache();
          c.dispose();
        }
      }
      // ignore: avoid_print
      print('$s done ${watch.elapsed.inSeconds}s');
    }
    Renderer.exactSort = true;
    String top(Map<String, int> m) =>
        (m.entries.toList()..sort((x, y) => y.value - x.value))
            .take(12)
            .map((e) => '${e.key}: ${e.value}')
            .join('\n');
    // ignore: avoid_print
    print('BEFORE pairs\n${top(pb)}\nAFTER pairs\n${top(pa)}');
    File('$out/hair_sort.csv').writeAsStringSync('${lines.join('\n')}\n');
    // ignore: avoid_print
    print(
      'frames $frames, exact-order frame ${exactMs / frames / 1000} ms '
      '(incl. reference raster)',
    );
  }, timeout: const Timeout(Duration(hours: 2)));
}
