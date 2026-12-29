import 'dart:convert';
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/geometry.dart' show rebake;
import 'package:engine3d/engine3d.dart' show Quaternion, Vector3;
import 'package:flutter_test/flutter_test.dart';

CarDesign _hatch([
  Map<String, String> parts = const {},
  Map<String, int> colors = const {},
]) => CarKit.repair(
  CarDesign(parts: {'body': 'hotHatch', ...parts}, colors: colors),
);

/// How many texels of the page's right side differ between [a] and [b].
int _sideDiff(Uint32List a, Uint32List b) {
  var n = 0;
  for (var y = 0; y < 72; y++) {
    for (var x = 0; x < 192; x++) {
      if (a[y * pageTexels + x] != b[y * pageTexels + x]) n++;
    }
  }
  return n;
}

void main() {
  group('paint slots', () {
    test('finish, two-tone and trim are slots under Paint', () {
      for (final id in ['paintFinish', 'twoTone', 'trimStyle']) {
        final s = CarKit.slot(id);
        expect(s, isNotNull, reason: id);
        expect(s!.area, 'paint');
      }
      expect(
        CarKit.slot('paintFinish')!.options.map((o) => o.id),
        PaintFinish.values.map((f) => f.name),
      );
      expect(CarKit.slot('twoTone')!.options.length, TwoTone.values.length);
      expect(CarKit.slot('trimStyle')!.options.map((o) => o.id), [
        'plastic',
        'chrome',
        'body',
      ]);
    });

    test('colour channels: body, second, accent, trim, rim, calliper, '
        'interior, the seats and their inserts, the back\'s lining and '
        'fit-out, the engine cover and the plug leads, the glow, a high '
        'lift\'s suspension, three '
        'for the livery, the taxi sign and its mark, the beacons, weapons, '
        'armour, splattered paint', () {
      expect(CarKit.channels.map((c) => c.id).toSet(), {
        'paint',
        'paint2',
        'paintShift',
        'pattern1',
        'pattern2',
        'accent',
        'trim',
        'rim',
        'rimRear',
        'caliper',
        'interior',
        'seat',
        'seat2',
        'seat3',
        'curtain',
        'back',
        'back2',
        'camCover',
        'plugLeads',
        'glow',
        'suspension',
        'livery1',
        'livery2',
        'livery3',
        'wrap1',
        'wrap2',
        'number1',
        'number2',
        'lettering1',
        'lettering2',
        'sign',
        'signMark',
        'beacon',
        'beacon2',
        'weaponPaint',
        'armour',
        'paintSplash',
      });
    });

    test(
      'a new car is solid, dark sills, plastic trim (the approved look)',
      () {
        final d = CarKit.start;
        expect(PaintFinish.of(d), PaintFinish.solid);
        expect(TwoTone.of(d), TwoTone.sills);
        expect(TrimStyle.of(d), TrimStyle.plastic);
      },
    );
  });

  group('validate, repair, shuffle, JSON', () {
    test('unknown paint choices are named and repaired', () {
      final bad = CarDesign(
        parts: {
          'body': 'hotHatch',
          'paintFinish': 'glitter',
          'twoTone': 'stripes',
          'trimStyle': 'gold',
        },
        colors: const {'accent': 0x7FFF0000},
      );
      final problems = CarKit.validate(bad);
      expect(problems, hasLength(4), reason: problems.join('\n'));
      final fixed = CarKit.repair(bad);
      expect(CarKit.validate(fixed), isEmpty);
      expect(fixed.parts['paintFinish'], 'solid');
      expect(fixed.parts['twoTone'], 'sills');
      expect(fixed.parts['trimStyle'], 'plastic');
      expect(fixed.colors['accent'], 0xFFFF0000);
    });

    test('shuffling the paint changes only the paint', () {
      final d = _hatch({'rim': 'mesh'});
      final seen = <String>{};
      for (var seed = 0; seed < 40; seed++) {
        final s = CarKit.shuffle(d, 'paint', seed);
        expect(CarKit.validate(s), isEmpty);
        expect(s.parts['rim'], 'mesh');
        expect(s.body, 'hotHatch');
        seen.add(s.parts['paintFinish']!);
      }
      expect(seen.length, greaterThan(4));
      expect(CarKit.shuffle(d, 'paint', 3), CarKit.shuffle(d, 'paint', 3));
    });

    test('every finish, two-tone and trim round-trips through JSON', () {
      for (final f in PaintFinish.values) {
        for (final t in TwoTone.values) {
          for (final tr in TrimStyle.values) {
            final d = _hatch(
              {'paintFinish': f.name, 'twoTone': t.name, 'trimStyle': tr.name},
              {'accent': 0xFFE0408C, 'paint2': 0xFF1D2B5C},
            );
            final back = CarDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
            expect(back, d);
            expect(PaintFinish.of(back), f);
            expect(TwoTone.of(back), t);
            expect(TrimStyle.of(back), tr);
          }
        }
      }
    });
  });

  group('colourways', () {
    test('the Hot Hatch has 8-12 of its own, one faithful, all valid', () {
      final ways = CarKit.colorwaysFor('hotHatch');
      expect(ways.length, inInclusiveRange(8, 12));
      expect(ways.where((w) => w.faithful), hasLength(1));
      expect(ways.map((w) => w.label).toSet(), hasLength(ways.length));
      for (final w in ways) {
        final d = CarKit.repair(w.applyTo(_hatch()));
        expect(CarKit.validate(d), isEmpty, reason: w.label);
        for (final e in w.parts.entries) {
          expect(d.parts[e.key], e.value, reason: '${w.label} ${e.key}');
        }
      }
      // Bold: most use a finish other than plain solid or a two-tone.
      expect(
        ways.where((w) => w.parts['paintFinish'] != 'solid').length,
        greaterThan(ways.length ~/ 2),
      );
    });

    test('the grey-box bodies get the generic set, and it applies', () {
      for (final b in carBodies.skip(1)) {
        final ways = CarKit.colorwaysFor(b.id);
        expect(ways, same(CarKit.colorways));
        for (final w in ways) {
          final d = CarKit.repair(w.applyTo(CarDesign(parts: {'body': b.id})));
          expect(CarKit.validate(d), isEmpty, reason: '${b.id} ${w.label}');
          expect(d.colors['paint'], w.colors['paint']);
        }
      }
    });
  });

  group('finish bake', () {
    test('metallic and pearl differ from solid; the bake is the same '
        'every time', () {
      const cobalt = {'paint': 0xFF2E58C8};
      Uint32List page(PaintFinish f) => buildCarModel(
        _hatch({'paintFinish': f.name, 'twoTone': 'mono'}, cobalt),
      ).page!;
      final solid = page(PaintFinish.solid);
      for (final f in PaintFinish.values.skip(1)) {
        final a = page(f), b = page(f);
        expect(a, b, reason: '${f.name} is deterministic');
        expect(
          _sideDiff(a, solid),
          greaterThan(192 * 72 ~/ 4),
          reason: '${f.name} differs from solid',
        );
      }
    });

    test('metallic flake is fine and sparse: no texel far from the paint', () {
      final c = Coat(PaintFinish.metallic, 0xFF2E58C8);
      var bright = 0;
      for (var y = 0; y < 64; y++) {
        for (var x = 0; x < 64; x++) {
          final r = c.at(x, y, 0.5) >> 16 & 255;
          expect(r, lessThan(0x2E + 80));
          if (r > 0x2E + 24) bright++;
        }
      }
      expect(bright, inInclusiveRange(1, 64 * 64 ~/ 10));
    });

    test('pearl shifts colour with facing; solid does not', () {
      final pearl = Coat(PaintFinish.pearl, 0xFF2E58C8);
      final side = pearl.facing(Vector3(0, 0, 1));
      final top = pearl.facing(Vector3(0, 1, 0));
      expect(top, isNot(side));
      // A hue shift: the channels change by different amounts.
      final dr = (side >> 16 & 255) - (top >> 16 & 255);
      final dg = (side >> 8 & 255) - (top >> 8 & 255);
      expect(dr, isNot(dg));
      final solid = Coat(PaintFinish.solid, 0xFF2E58C8);
      expect(solid.facing(Vector3(0, 1, 0)), 0xFFFFFFFF);
      expect(solid.facing(Vector3(0, 0, 1)), 0xFFFFFFFF);
    });

    test('a finish tints only painted faces, and opening a door keeps it', () {
      final m = buildCarModel(
        _hatch(
          {'paintFinish': 'pearl', 'twoTone': 'mono'},
          {'paint': 0xFF2E58C8},
        ),
      );
      var tinted = 0;
      for (final p in m.pieces) {
        final c = p.mesh.colors!;
        for (var v = 0; v < c.length; v++) {
          final r = c[v] >> 16 & 255, g = c[v] >> 8 & 255, b = c[v] & 255;
          if (r == g && g == b) continue;
          tinted++;
          expect(
            isPaintTexel(
              p.mesh.uvs[v * 2] * pageTexels,
              p.mesh.uvs[v * 2 + 1] * pageTexels,
            ),
            isTrue,
            reason: p.name,
          );
        }
      }
      expect(tinted, greaterThan(100));
      // Rebaking a tinted face unturned gives back its colour.
      final door = m.pieces.firstWhere((p) => p.mover == 'door.right');
      final built = Uint32List.fromList(door.mesh.colors!);
      rebake(door.mesh, built, Quaternion.identity());
      for (var v = 0; v < built.length; v++) {
        final a = built[v], b = door.mesh.colors![v];
        for (final s in [16, 8, 0]) {
          expect(((a >> s & 255) - (b >> s & 255)).abs(), lessThanOrEqualTo(1));
        }
      }
    });
  });
}
