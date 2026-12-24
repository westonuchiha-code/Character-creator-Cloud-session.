// The paint and livery work of the car-culture list: each new finish,
// pattern and livery on all nine bodies, in the built car and in its
// exported file (read back).
import 'dart:convert';
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/geometry.dart' show Tex;
import 'package:car_kit/src/paint/page.dart';
import 'package:flutter_test/flutter_test.dart';

import 'paint_mods_read.dart';

CarDesign _car(
  String body,
  Map<String, String> parts, {
  Map<String, int> colors = const {},
  Map<String, String> texts = const {},
}) => CarKit.repair(
  CarDesign(
    parts: {'body': body, 'twoTone': 'mono', ...parts},
    colors: colors,
    texts: texts,
  ),
);

int _dist(int a, int b) =>
    ((a >> 16 & 255) - (b >> 16 & 255)).abs() +
    ((a >> 8 & 255) - (b >> 8 & 255)).abs() +
    ((a & 255) - (b & 255)).abs();

int _sum(int c) => (c >> 16 & 255) + (c >> 8 & 255) + (c & 255);

/// The texels of [t] on [page].
Iterable<int> _texels(Uint32List page, Tex t) sync* {
  for (var y = t.y.toInt(); y < t.y + t.h; y++) {
    for (var x = t.x.toInt(); x < t.x + t.w; x++) {
      yield page[y * pageTexels + x];
    }
  }
}

/// The exported file's body picture is the built car's page, texel for
/// texel.
void _expectPageExported(CarModel m, Uint8List glb, String why) {
  final (px, w) = glbTexture(glb, 'car')!;
  expect(w, pageTexels, reason: why);
  for (var i = 0; i < px.length; i++) {
    if (m.page![i] >>> 24 != 255) continue;
    expect(px[i], m.page![i] | 0xFF000000, reason: '$why texel $i');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('metal flake and colour shift', () {
    const purple = 0xFF7030B8, teal = 0xFF20A890;

    test('are finishes, with the shift colour a paint colour', () {
      final ids = CarKit.slot('paintFinish')!.options.map((o) => o.id);
      expect(ids, containsAll(['flake', 'shift']));
      expect(CarKit.channel('paintShift')!.area, 'paint');
      final d = _car(
        'keiVan',
        const {'paintFinish': 'shift'},
        colors: const {'paint': purple, 'paintShift': teal},
      );
      expect(CarKit.validate(d), isEmpty);
      final back = CarDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
      expect(back, d);
    });

    for (final b in carBodies) {
      test('${b.id}: flake glints, shift turns; both are in the file', () {
        final solid = buildCarModel(
          _car(b.id, const {}, colors: const {'paint': purple}),
        ).page!;
        // Flake: glints well lighter than the paint, thick but never most
        // of a face, on every painted face.
        final flake = buildCarModel(
          _car(
            b.id,
            const {'paintFinish': 'flake'},
            colors: const {'paint': purple},
          ),
        );
        for (final t in [Atlas.sideR, Atlas.sideL, Atlas.top]) {
          var changed = 0, n = 0;
          final plain = _texels(solid, t).iterator;
          for (final c in _texels(flake.page!, t)) {
            plain.moveNext();
            n++;
            if (_sum(c) - _sum(plain.current) > 60) changed++;
          }
          expect(changed / n, greaterThan(0.04), reason: '${b.id} flake');
          expect(changed / n, lessThan(0.25), reason: '${b.id} flake');
        }
        // Shift: the roof is the shift colour's, the sills the paint's.
        final shift = buildCarModel(
          _car(
            b.id,
            const {'paintFinish': 'shift'},
            colors: const {'paint': purple, 'paintShift': teal},
          ),
        );
        int near(Iterable<int> px, int a, int than) =>
            px.where((c) => _dist(c, a) < _dist(c, than)).length;
        final top = _texels(shift.page!, Atlas.top).toList();
        expect(near(top, teal, purple) / top.length, greaterThan(0.5));
        // (The lowest rows of the side that are paint.)
        const low = Tex(40, 60, 110, 6);
        final sills = _texels(shift.page!, low).toList();
        expect(near(sills, purple, teal) / sills.length, greaterThan(0.5));
        // The panels' own colours turn too (the bake).
        expect(
          shift.pieces.any(
            (p) => p.mesh.colors!.any((c) {
              final r = c >> 16 & 255, g = c >> 8 & 255, bl = c & 255;
              return r != g || g != bl;
            }),
          ),
          isTrue,
        );
        for (final m in [flake, shift]) {
          final glb = exportCarGlb(m);
          _expectPageExported(m, glb, b.id);
          final paint = glbGameData(glb)['paint']! as Map;
          expect(paint['finish'], PaintFinish.of(m.design).name);
          expect(paint['color'], purple);
          if (m == shift) expect(paint['shift'], [purple, teal]);
        }
      });
    }
  });
}
