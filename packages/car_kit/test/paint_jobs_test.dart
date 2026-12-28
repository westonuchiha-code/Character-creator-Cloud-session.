// The show paint jobs (the owner's photos of painted cars, 2026-12-27):
// every one on all nine bodies, plain and with a body kit on, in the built
// car and in its exported file (read back), in the colours it was given.
import 'dart:convert';
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/geometry.dart' show Tex;
import 'package:car_kit/src/paint/page.dart';
import 'package:flutter_test/flutter_test.dart';

import 'paint_mods_read.dart';

final _jobs = [
  for (final l in Livery.values)
    if (l.job) l,
];

const _colors = {
  'paint': 0xFFE8DCC0,
  'livery1': 0xFFC02040,
  'livery2': 0xFF205890,
  'livery3': 0xFFF0A020,
};

/// Colours far from [_colors], to recolour one at a time.
const _other = {
  'livery1': 0xFF20C060,
  'livery2': 0xFFE060C0,
  'livery3': 0xFF6030C0,
};

const _kit = {
  'bumperF': 'aero',
  'bumperR': 'diffuser',
  'skirts': 'aero',
  'overfenders': 'box',
};

CarDesign _car(
  String body,
  Map<String, String> parts, [
  Map<String, int> more = const {},
]) => CarKit.repair(
  CarDesign(
    parts: {'body': body, 'twoTone': 'mono', ...parts},
    colors: {..._colors, ...more},
  ),
);

Iterable<int> _texels(Uint32List page, Tex t) sync* {
  for (var y = t.y.toInt(); y < t.y + t.h; y++) {
    for (var x = t.x.toInt(); x < t.x + t.w; x++) {
      yield page[y * pageTexels + x];
    }
  }
}

int _changed(Uint32List a, Uint32List b, Tex t) {
  final p = _texels(a, t).toList(), q = _texels(b, t).toList();
  var n = 0;
  for (var i = 0; i < p.length; i++) {
    if (p[i] != q[i]) n++;
  }
  return n;
}

const _regions = [Atlas.sideR, Atlas.sideL, Atlas.top, Atlas.front, Atlas.back];

int _all(Uint32List a, Uint32List b) =>
    _regions.fold(0, (n, t) => n + _changed(a, b, t));

void _exported(CarModel m, Uint8List glb, String why) {
  final (px, w) = glbTexture(glb, 'car')!;
  expect(w, pageTexels, reason: why);
  for (var i = 0; i < px.length; i++) {
    if (m.page![i] >>> 24 != 255) continue;
    expect(px[i], m.page![i] | 0xFF000000, reason: '$why texel $i');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('nineteen, each a choice of the livery with a look of its own', () {
    expect(_jobs.length, 19);
    final ids = [for (final o in CarKit.slot('livery')!.options) o.id];
    expect(ids, containsAll([for (final j in _jobs) j.name]));
    expect(
      [for (final w in paintJobLooks) w.parts['livery']],
      [for (final j in _jobs) j.name],
    );
    expect({for (final w in paintJobLooks) w.label}.length, 19);
    for (final b in carBodies) {
      for (final w in paintJobLooks) {
        final d = CarKit.repair(w.applyTo(_car(b.id, const {})));
        final why = '${b.id} ${w.label}';
        expect(CarKit.validate(d), isEmpty, reason: why);
        expect(d.parts['livery'], w.parts['livery'], reason: why);
        expect(CarDesign.fromJson(jsonDecode(jsonEncode(d.toJson()))), d);
      }
    }
  });

  for (final b in carBodies) {
    test('${b.id}: each is on the car and in its file, in its colours', () {
      final plain = buildCarModel(_car(b.id, const {})).page!;
      final pages = <Livery, Uint32List>{};
      for (final j in _jobs) {
        final why = '${b.id} ${j.name}';
        final m = buildCarModel(_car(b.id, {'livery': j.name}));
        final page = pages[j] = m.page!;
        // On both sides, the same amount.
        final right = _changed(plain, page, Atlas.sideR);
        final left = _changed(plain, page, Atlas.sideL);
        expect(right, greaterThan(150), reason: why);
        expect(left, closeTo(right, right * 0.04 + 6), reason: why);
        // In the file, picture and data.
        final glb = exportCarGlb(m);
        _exported(m, glb, why);
        final livery = glbGameData(glb)['livery']! as Map;
        expect(livery['livery'], j.name, reason: why);
        expect(livery['colors'], [
          for (var i = 1; i <= j.colours; i++) _colors['livery$i'],
        ], reason: why);
        // Every colour it offers shows: change it and the paint changes.
        for (var i = 1; i <= j.colours; i++) {
          final c = 'livery$i';
          final again = buildCarModel(
            _car(b.id, {'livery': j.name}, {c: _other[c]!}),
          ).page!;
          expect(_all(page, again), greaterThan(40), reason: '$why $c');
        }
      }
      for (final x in _jobs) {
        for (final y in _jobs) {
          if (x.index >= y.index) continue;
          expect(
            _all(pages[x]!, pages[y]!),
            greaterThan(1000),
            reason: '${b.id} ${x.name} / ${y.name}',
          );
        }
      }
    });

    test('${b.id}: each goes on with a body kit, and exports so', () {
      final plain = buildCarModel(_car(b.id, _kit));
      for (final j in _jobs) {
        final why = '${b.id} ${j.name} kit';
        final m = buildCarModel(_car(b.id, {..._kit, 'livery': j.name}));
        expect(_all(plain.page!, m.page!), greaterThan(300), reason: why);
        expect(m.triangleCount, plain.triangleCount, reason: why);
        _exported(m, exportCarGlb(m), why);
      }
    });
  }

  test('a livery runs on over the Roadster\'s and the Gullwing\'s rear '
      'deck', () {
    for (final body in ['roadster', 'gullwing']) {
      final id = carBodies.firstWhere((b) => b.id.startsWith(body)).id;
      final plain = buildCarModel(_car(id, const {})).page!;
      for (final j in [Livery.serape, Livery.colourGrid, Livery.pixels]) {
        final page = buildCarModel(_car(id, {'livery': j.name})).page!;
        // (The page's top runs nose to tail: the last quarter.)
        const t = Atlas.top;
        for (final deck in [
          Tex(t.x, t.y, t.w * 0.22, t.h),
          Tex(t.x + t.w * 0.78, t.y, t.w * 0.22, t.h),
        ]) {
          final n = _changed(plain, page, deck);
          expect(n, greaterThan(500), reason: '$id ${j.name}');
        }
      }
    }
  });
}
