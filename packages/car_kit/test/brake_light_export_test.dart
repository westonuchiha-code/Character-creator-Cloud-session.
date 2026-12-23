// Every body's tail lamps, read back from its exported .glb, with every
// taillight style: the lit lamp (its `.lit` node on the lit page) a
// clearly brighter, deeper red than the lamp unlit, never paler (white
// mixed into red reads pink). What a game draws: the texel under each
// face's middle, times its vertex colour (the baked light) and its
// material's colour.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// [n]'s colour as drawn, averaged over its faces: r, g, b (0..1).
Future<List<double>> _drawn(Node n, Map<ui.Image, ByteData> pixels) async {
  final m = n.mesh!, s = n.material!;
  final img = s.texture!;
  final px = pixels[img] ??= (await img.toByteData())!;
  final sum = [0.0, 0.0, 0.0];
  var faces = 0;
  for (var t = 0; t + 2 < m.indices.length; t += 3) {
    var u = 0.0, v = 0.0;
    final c = [0.0, 0.0, 0.0];
    for (var j = 0; j < 3; j++) {
      final i = m.indices[t + j];
      u += m.uvs[i * 2] / 3;
      v += m.uvs[i * 2 + 1] / 3;
      final vc = m.colors?[i] ?? 0xFFFFFFFF;
      for (var k = 0; k < 3; k++) {
        c[k] += (vc >> (16 - 8 * k) & 255) / 255 / 3;
      }
    }
    final x = (u * img.width).floor().clamp(0, img.width - 1);
    final y = (v * img.height).floor().clamp(0, img.height - 1);
    final o = (y * img.width + x) * 4;
    for (var k = 0; k < 3; k++) {
      sum[k] +=
          px.getUint8(o + k) /
          255 *
          c[k] *
          (s.color >> (16 - 8 * k) & 255) /
          255;
    }
    faces++;
  }
  return [for (final x in sum) x / faces];
}

double _lum(List<double> c) => c[0] * 0.3 + c[1] * 0.5 + c[2] * 0.2;

void main() {
  test(
    'every body, every taillight style: the lit tail lamp brighter and redder',
    timeout: const Timeout(Duration(minutes: 20)),
    () async {
      final report = StringBuffer();
      for (final preset in CarKit.presets) {
        for (final style in Taillights.values) {
          final d = CarKit.repair(
            CarDesign(parts: {...preset.parts, Taillights.slot: style.name}),
          );
          final glb = exportCarGlb(buildCarModel(d), look: FacetLook.clean);
          final root = (await loadGltfModel(glb, name: d.body)).node;
          final named = <String, Node>{};
          void walk(Node n) {
            named[n.name] = n;
            n.children.forEach(walk);
          }

          walk(root);
          final pixels = <ui.Image, ByteData>{};
          var lamps = 0;
          for (final side in ['right', 'left']) {
            final off = named['light.tail.$side'];
            final on = named['light.tail.$side.lit'];
            expect(off?.mesh, isNotNull, reason: '${d.body} $style $side');
            expect(on?.mesh, isNotNull, reason: '${d.body} $style $side lit');
            final a = await _drawn(off!, pixels), b = await _drawn(on!, pixels);
            String f(List<double> c) =>
                c.map((x) => x.toStringAsFixed(2)).join(',');
            report.writeln(
              '${d.body} ${style.name} $side off ${f(a)} on ${f(b)}',
            );
            final why = '${d.body} ${style.name} $side: off ${f(a)} on ${f(b)}';
            // Red, bright, deeper than unlit.
            expect(b[0], greaterThan(0.85), reason: why);
            expect(b[1] / b[0], lessThan(0.3), reason: why);
            expect(b[2] / b[0], lessThan(0.25), reason: why);
            // (Never paler than it is unlit.)
            expect(b[1] / b[0], lessThan(a[1] / a[0] + 0.02), reason: why);
            // Brighter: its red well over the unlit lamp's, and no
            // darker overall (a saturated red cannot be much lighter
            // than a paler one without turning pink: its gain is in its
            // red, and at night the unlit lamp darkens with the scene's
            // light while the lit one is drawn unlit).
            // (An LED bar's bars are bright red unlit already: lit, they
            // are no less red.)
            expect(b[0], greaterThan(math.min(a[0] * 1.15, 0.95)), reason: why);
            expect(b[0], greaterThan(a[0] - 0.03), reason: why);
            expect(_lum(b), greaterThanOrEqualTo(_lum(a) * 0.98), reason: why);
            lamps++;
          }
          expect(lamps, 2);
        }
      }
      // ignore: avoid_print
      print(report);
    },
  );
}
