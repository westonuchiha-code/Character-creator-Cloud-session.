// The paint and livery work of the car-culture list: each new finish,
// pattern and livery on all nine bodies, in the built car and in its
// exported file (read back).
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/geometry.dart' show Tex;
import 'package:car_kit/src/paint/page.dart';
import 'package:car_kit/src/paint/tiles.dart' show mix;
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

  group('paint patterns', () {
    const paint = 0xFF2BA8A4, one = 0xFFF2D640, two = 0xFF5B2E5E;
    const regions = [
      Atlas.sideR,
      Atlas.sideL,
      Atlas.top,
      Atlas.front,
      Atlas.back,
    ];
    bool inRegions(int x, int y) => regions.any(
      (t) => x >= t.x && x < t.x + t.w && y >= t.y && y < t.y + t.h,
    );

    test('are a slot under Paint with two colours of their own', () {
      final slot = CarKit.slot('pattern')!;
      expect(slot.area, 'paint');
      expect(slot.start, 'none');
      expect(
        slot.options.map((o) => o.id),
        BodyPattern.values.map((p) => p.name),
      );
      for (final c in ['pattern1', 'pattern2']) {
        expect(CarKit.channel(c)!.area, 'paint');
      }
      expect(BodyPattern.of(CarKit.start), BodyPattern.none);
      for (final b in carBodies) {
        for (final o in slot.options) {
          expect(CarKit.fitProblem(o, b), isNull, reason: '${b.id} ${o.id}');
        }
      }
    });

    test('a five-pointed star: a point up, notches between', () {
      expect(inStar(0, 0.9, 1), isTrue);
      expect(inStar(0, -0.6, 1), isFalse);
      expect(inStar(0, -0.3, 1), isTrue);
      expect(inStar(0.9, 0.9, 1), isFalse);
    });

    for (final b in carBodies) {
      test('${b.id}: every pattern is on the car, the same both sides, '
          'in its own colours, and in the file', () {
        final plain = buildCarModel(
          _car(b.id, const {}, colors: const {'paint': paint}),
        ).page!;
        final frame = modelledBodies[b.id]!.livery;
        for (final p in BodyPattern.values.skip(1)) {
          final why = '${b.id} ${p.name}';
          final d = _car(
            b.id,
            {'pattern': p.name},
            colors: const {'paint': paint, 'pattern1': one, 'pattern2': two},
          );
          expect(CarKit.validate(d), isEmpty, reason: why);
          final m = buildCarModel(d);
          // It changes the body's paint, and nothing else on the page.
          var changed = 0;
          for (var y = 0; y < pageTexels; y++) {
            for (var x = 0; x < pageTexels; x++) {
              final i = y * pageTexels + x;
              if (m.page![i] == plain[i]) continue;
              expect(inRegions(x, y), isTrue, reason: '$why $x,$y');
              changed++;
            }
          }
          expect(changed, greaterThan(120), reason: why);
          // Each colour it says it uses is on the car; the sides match.
          final paintOf = PatternPaint(p, frame, const [
            one,
            two,
          ], PaintFinish.solid);
          final used = <int>{};
          for (final face in PanelFace.values) {
            for (var u = 0.003; u < 1; u += 0.006) {
              for (var v = 0.004; v < 1; v += 0.011) {
                final (s, h, z) = frame.at(face, u, v);
                final k = paintOf.channel(face, s, h, z);
                used.add(k);
                if (face == PanelFace.sideR) {
                  expect(
                    paintOf.channel(PanelFace.sideL, s, h, -z),
                    k,
                    reason: '$why $s $h',
                  );
                }
              }
            }
          }
          expect(
            used.where((k) => k != 0).length,
            greaterThanOrEqualTo(p.colours),
            reason: why,
          );
          // The pattern's own colour is on the page.
          final near = [for (final t in regions) ..._texels(m.page!, t)]
              .where((c) => _dist(c, one) < 70)
              .length;
          if (p != BodyPattern.woodgrain) {
            expect(near, greaterThan(40), reason: why);
          }
          // The file: the page as built; the pattern named, its colours.
          final glb = exportCarGlb(m);
          _expectPageExported(m, glb, why);
          final livery = glbGameData(glb)['livery']! as Map;
          expect(livery['pattern'], p.name, reason: why);
          expect(
            livery['patternColors'],
            [one, two].take(p.colours),
            reason: why,
          );
        }
      });
    }

    test('a livery goes over a pattern; a pattern over the two-tone', () {
      final both = CarKit.liveryOf(
        _car('keiVan', const {'pattern': 'polkaDots', 'livery': 'beltStripe'}),
      );
      final frame = modelledBodies['keiVan']!.livery;
      final p = LiveryPaint(both, frame);
      var stripe = 0, dots = 0;
      for (var u = 0.003; u < 1; u += 0.006) {
        for (var v = 0.004; v < 1; v += 0.011) {
          final (s, h, z) = frame.at(PanelFace.sideR, u, v);
          final inStripe = p.channel(PanelFace.sideR, s, h, z, 0, 0) != 0;
          final c = p.coat(PanelFace.sideR, s, h, z, 0, 0);
          if (inStripe) {
            stripe++;
            expect(c!.color, isNot(both.patternColors[0]));
          } else if (c != null) {
            dots++;
            expect(c.color, both.patternColors[0] | 0xFF000000);
          }
        }
      }
      expect(stripe, greaterThan(50));
      expect(dots, greaterThan(50));
    });

    test('a shuffle of the paint is valid and often plain', () {
      var plainOnes = 0;
      final seen = <String>{};
      for (var seed = 0; seed < 60; seed++) {
        final d = CarKit.shuffle(CarKit.start, 'paint', seed);
        expect(CarKit.validate(d), isEmpty, reason: '$seed');
        if (d.parts['pattern'] == 'none') plainOnes++;
        seen.add(d.parts['pattern']!);
      }
      expect(plainOnes, greaterThan(15));
      expect(seen.length, greaterThan(5));
    });
  });

  group('numbers, script and signwriting', () {
    const ink = 0xFFE02090, ground = 0xFF20D0C0;

    /// Texels of [t] on [page] that differ from [plain]'s.
    int changed(Uint32List page, Uint32List plain, Tex t) {
      var n = 0;
      final was = _texels(plain, t).iterator;
      for (final c in _texels(page, t)) {
        was.moveNext();
        if (c != was.current) n++;
      }
      return n;
    }

    test('are livery slots with their own colours and words', () {
      for (final id in ['numberTop', 'script', 'signwriting']) {
        expect(CarKit.slot(id)!.area, 'livery', reason: id);
      }
      for (final c in ['number1', 'number2', 'lettering1', 'lettering2']) {
        expect(CarKit.channel(c)!.area, 'livery', reason: c);
      }
      // The owner's words keep their small letters; a new car's are
      // real words.
      expect(CarKit.text('script')!.clean('Night Runner'), 'Night Runner');
      final spec = CarKit.liveryOf(CarKit.start);
      expect(spec.script, ScriptStyle.none);
      expect(spec.sign, SignStyle.none);
      expect(spec.numberTop, NumberTop.none);
      expect(spec.scriptText, isNotEmpty);
      expect(spec.signName, isNotEmpty);
    });

    test('every sign keeps to its room, however long the words', () {
      for (final style in SignStyle.values.skip(1)) {
        for (final maxW in [30, 44, 64]) {
          for (final maxH in [14, 22, 40]) {
            final d = signArt(
              style,
              'Sunny Bakery and Sons',
              'FRESH EVERY DAY, BREAD, BUNS, PIES',
              ink,
              ground,
              maxW: maxW,
              maxH: maxH,
            )!;
            expect(d.w, lessThanOrEqualTo(maxW), reason: '$style $maxW');
          }
        }
        expect(signArt(style, ' ', 'x', ink, ground), isNull);
      }
      for (final style in ScriptStyle.values.skip(1)) {
        final d = scriptArt(style, 'Night Runner', ink, ground, maxW: 60)!;
        expect(d.w, lessThanOrEqualTo(60), reason: '$style');
        expect(scriptArt(style, '', ink, ground), isNull);
      }
    });

    for (final b in carBodies) {
      test('${b.id}: numbers, script and signs are on the car, both '
          'sides, and in the file', () {
        const colors = {
          'number1': ink,
          'number2': ground,
          'lettering1': ink,
          'lettering2': ground,
        };
        final plain = buildCarModel(_car(b.id, const {})).page!;
        final sides = [Atlas.sideR, Atlas.sideL];
        // The numbers in colours of the owner's.
        for (final style in ['disc', 'board', 'shadowed']) {
          final why = '${b.id} $style';
          final m = buildCarModel(
            _car(
              b.id,
              {'number': style, 'numberTop': 'both'},
              colors: colors,
              texts: const {'number': '38'},
            ),
          );
          for (final t in sides) {
            expect(changed(m.page!, plain, t), greaterThan(60), reason: why);
            expect(
              _texels(m.page!, t).where((c) => _dist(c, ink) < 40).length,
              greaterThan(20),
              reason: why,
            );
          }
          expect(
            changed(m.page!, plain, Atlas.sideR),
            changed(m.page!, plain, Atlas.sideL),
            reason: why,
          );
          // On the top too, and more there than a doors-only number.
          expect(
            changed(m.page!, plain, Atlas.top),
            greaterThan(100),
            reason: why,
          );
          final doors = buildCarModel(
            _car(b.id, {'number': style}, colors: colors),
          );
          expect(changed(doors.page!, plain, Atlas.top), 0, reason: why);
          final glb = exportCarGlb(m);
          _expectPageExported(m, glb, why);
          final livery = glbGameData(glb)['livery']! as Map;
          expect(livery['number'], '38', reason: why);
          expect(livery['numberStyle'], style, reason: why);
          expect(livery['numberTop'], 'both', reason: why);
          expect(livery['numberColors'], [ink, ground], reason: why);
        }
        for (final style in ScriptStyle.values.skip(1)) {
          final why = '${b.id} script ${style.name}';
          final m = buildCarModel(
            _car(
              b.id,
              {'script': style.name},
              colors: colors,
              texts: const {'script': 'Night Runner'},
            ),
          );
          for (final t in sides) {
            expect(changed(m.page!, plain, t), greaterThan(60), reason: why);
          }
          expect(changed(m.page!, plain, Atlas.top), 0, reason: why);
          final glb = exportCarGlb(m);
          _expectPageExported(m, glb, why);
          final livery = glbGameData(glb)['livery']! as Map;
          expect(livery['script'], 'Night Runner', reason: why);
          expect(livery['letterColors'], [ink, ground], reason: why);
        }
        for (final style in SignStyle.values.skip(1)) {
          final why = '${b.id} sign ${style.name}';
          final m = buildCarModel(
            _car(
              b.id,
              {'signwriting': style.name},
              colors: colors,
              texts: const {'signName': 'Moss & Son', 'signLine': 'PLUMBERS'},
            ),
          );
          for (final t in sides) {
            expect(changed(m.page!, plain, t), greaterThan(80), reason: why);
          }
          expect(
            changed(m.page!, plain, Atlas.sideR),
            changed(m.page!, plain, Atlas.sideL),
            reason: why,
          );
          final glb = exportCarGlb(m);
          _expectPageExported(m, glb, why);
          final sign = (glbGameData(glb)['livery']! as Map)['sign']! as Map;
          expect(sign['style'], style.name, reason: why);
          expect(sign['name'], 'Moss & Son', reason: why);
          expect(sign['line'], 'PLUMBERS', reason: why);
        }
        // A sign keeps clear of the wheel arches and the windows: its
        // place is inside the side, between its low and high lines.
        final f = modelledBodies[b.id]!.livery;
        final (s, room, low, top) = signSpot(f);
        expect(room, greaterThan(0.5), reason: b.id);
        expect(top - low, greaterThan(0.25), reason: b.id);
        expect(s - room / 2, greaterThan(0), reason: b.id);
        expect(s + room / 2, lessThan(b.length), reason: b.id);
      });
    }
  });

  group('barn-find patina', () {
    const paint = 0xFF2E7FB8;
    int sat(int c) {
      final r = c >> 16 & 255, g = c >> 8 & 255, b = c & 255;
      final hi = [r, g, b].reduce((a, b) => a > b ? a : b);
      final lo = [r, g, b].reduce((a, b) => a < b ? a : b);
      return hi - lo;
    }

    // (Rust: red well over green, green over blue.)
    bool rust(int c) {
      final r = c >> 16 & 255, g = c >> 8 & 255, b = c & 255;
      return r > g + 25 && g > b + 12 && r > 60;
    }

    test('is the strongest wear, after Rusty', () {
      final ids = [for (final o in CarKit.slot('wear')!.options) o.id];
      expect(ids, contains('barnFind'));
      expect(ids.indexOf('barnFind'), ids.indexOf('rusty') + 1);
    });

    for (final b in carBodies) {
      test('${b.id}: faded, rusted through on every face, rusty wheels, '
          'in the file', () {
        Uint32List page(String wear) => buildCarModel(
          _car(b.id, {'wear': wear}, colors: const {'paint': paint}),
        ).page!;
        final clean = page('showroom'), rusty = page('rusty');
        final m = buildCarModel(
          _car(
            b.id,
            const {'wear': 'barnFind'},
            colors: const {'paint': paint},
          ),
        );
        final barn = m.page!;
        for (final t in [
          Atlas.sideR,
          Atlas.sideL,
          Atlas.top,
          Atlas.front,
          Atlas.back,
        ]) {
          final why = '${b.id} $t';
          final n = t.w * t.h;
          // More rust than Rusty has, but the paint still most of it.
          final r = _texels(barn, t).where(rust).length;
          expect(r, greaterThan(n * 0.04), reason: why);
          expect(r, lessThan(n * 0.5), reason: why);
          expect(
            r,
            greaterThan(_texels(rusty, t).where(rust).length),
            reason: why,
          );
          // The paint has lost its colour.
          int total(Uint32List p) => _texels(
            p,
            t,
          ).where((c) => !rust(c)).fold<int>(0, (a, c) => a + sat(c));
          expect(total(barn), lessThan(total(clean) * 0.8), reason: why);
        }
        // The wheels: the rim rusty, the tyre still a tyre.
        const w = Atlas.wheel;
        int at(Uint32List p, double u, double v) =>
            p[(w.y + v * w.h).floor() * pageTexels + (w.x + u * w.w).floor()];
        var rimRust = 0, rimAll = 0;
        for (var u = 0.38; u < 0.62; u += 0.02) {
          for (var v = 0.38; v < 0.62; v += 0.02) {
            rimAll++;
            if (rust(at(barn, u, v))) rimRust++;
          }
        }
        expect(rimRust, greaterThan(rimAll * 0.6), reason: b.id);
        expect(rust(at(barn, 0.5, 0.03)), isFalse, reason: b.id);
        expect(rust(at(clean, 0.5, 0.5)), isFalse, reason: b.id);
        // The small paint tiles fade with the body.
        expect(
          _texels(barn, Atlas.jamb).fold<int>(0, (a, c) => a + sat(c)),
          lessThan(
            _texels(clean, Atlas.jamb).fold<int>(0, (a, c) => a + sat(c)),
          ),
          reason: b.id,
        );
        final glb = exportCarGlb(m);
        _expectPageExported(m, glb, b.id);
        expect((glbGameData(glb)['livery']! as Map)['wear'], 'barnFind');
      });
    }

    test('goes over a livery and lettering, which still show', () {
      final parts = {
        'livery': 'beltStripe',
        'signwriting': 'arch',
        'wear': 'barnFind',
      };
      final worn = buildCarModel(_car('keiVan', parts)).page!;
      final bare = buildCarModel(_car('keiVan', const {'wear': 'barnFind'}))
          .page!;
      var differ = 0;
      for (var i = 0; i < worn.length; i++) {
        if (worn[i] != bare[i]) differ++;
      }
      expect(differ, greaterThan(400));
    });
  });

  group('itasha wrap', () {
    const one = 0xFF40C8E8, two = 0xFF7030B8;
    const skin = 0xFFE09060, hair = 0xFF20A040;

    /// A made-up portrait: a round head under a cap of hair, cut out.
    CarPicture portrait([int w = 48, int h = 48]) {
      final px = Uint32List(w * h);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final dx = (x + 0.5 - w / 2) / (w * 0.4);
          final dy = (y + 0.5 - h / 2) / (h * 0.46);
          if (dx * dx + dy * dy < 1) px[y * w + x] = dy < -0.35 ? hair : skin;
        }
      }
      return CarPicture(w, h, px);
    }

    CarDesign wrapped(String body, String style, {CarPicture? pic}) => _car(
      body,
      {'wrap': style},
      colors: const {'wrap1': one, 'wrap2': two, 'paint': 0xFFF4F1E6},
    ).withPicture('wrap', pic);

    test('a picture is saved with the car and survives its JSON', () {
      final d = wrapped('hotHatch', 'petals', pic: portrait(40, 56));
      final back = CarDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
      expect(back, d);
      expect(back.pictures['wrap']!.w, 40);
      expect(back.pictures['wrap']!.h, 56);
      expect(CarKit.validate(d), isEmpty);
      expect(CarKit.repair(d).pictures['wrap'], d.pictures['wrap']);
      // One the kit does not know is named and dropped; a broken one in
      // a file is left off.
      final odd = d.withPicture('poster', portrait());
      expect(CarKit.validate(odd), hasLength(1));
      expect(CarKit.repair(odd).pictures.keys, ['wrap']);
      final json = d.toJson();
      (json['pictures']! as Map)['wrap'] = {'w': 4, 'h': 4, 'argb': 'AAAA'};
      expect(CarDesign.fromJson(json).pictures, isEmpty);
      expect(d.withPicture('wrap', null).pictures, isEmpty);
      expect(d.withPicture('wrap', null), isNot(d));
    });

    test('a picture is made small, cut where it was clear', () {
      const w = 192, h = 96;
      final rgba = Uint8List(w * h * 4);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final o = (y * w + x) * 4;
          if (x < w ~/ 2) {
            rgba[o] = 200;
            rgba[o + 1] = 40;
            rgba[o + 2] = 20;
            rgba[o + 3] = 255;
          }
        }
      }
      final p = CarPicture.fromRgba(rgba, w, h);
      expect((p.w, p.h), (64, 32));
      expect(p.at(5, 5), 0xFFC82814);
      expect(p.at(60, 5), 0);
      expect(p.cover, closeTo(0.5, 0.02));
    });

    test('the wrap is a livery slot with two colours; a new car has none', () {
      expect(CarKit.slot('wrap')!.area, 'livery');
      for (final c in ['wrap1', 'wrap2']) {
        expect(CarKit.channel(c)!.area, 'livery');
      }
      expect(CarKit.liveryOf(CarKit.start).wrap, WrapStyle.none);
    });

    for (final b in carBodies) {
      test('${b.id}: every backdrop and the character are on the car, '
          'both sides and the top, and in the file', () {
        final plain = buildCarModel(wrapped(b.id, 'none')).page!;
        int changed(Uint32List page, Tex t) {
          var n = 0;
          final was = _texels(plain, t).iterator;
          for (final c in _texels(page, t)) {
            was.moveNext();
            if (c != was.current) n++;
          }
          return n;
        }

        int near(Uint32List page, Tex t, int c) =>
            _texels(page, t).where((q) => _dist(q, c) < 60).length;

        final pic = portrait();
        // A picture with no wrap chosen is not painted.
        expect(
          buildCarModel(wrapped(b.id, 'none', pic: pic)).page,
          plain,
          reason: b.id,
        );
        for (final style in const [
          WrapStyle.petals,
          WrapStyle.starburst,
          WrapStyle.ribbons,
          WrapStyle.halftone,
          WrapStyle.picture,
        ]) {
          final why = '${b.id} ${style.name}';
          final bare = buildCarModel(wrapped(b.id, style.name)).page!;
          final m = buildCarModel(wrapped(b.id, style.name, pic: pic));
          final page = m.page!;
          if (style == WrapStyle.picture) {
            expect(bare, plain, reason: why);
          } else {
            for (final t in [Atlas.sideR, Atlas.sideL]) {
              // The backdrop: both colours on each side, most of it
              // behind the middle, the nose's end left to the paint.
              expect(near(bare, t, two), greaterThan(150), reason: why);
              expect(near(bare, t, one), greaterThan(60), reason: why);
              final frontThird = Tex(t.x, t.y, t.w * 0.14, t.h);
              final backThird = Tex(t.x + t.w * 0.6, t.y, t.w * 0.3, t.h);
              expect(
                changed(bare, backThird),
                greaterThan(changed(bare, frontThird) * 3),
                reason: why,
              );
            }
            // The same on both sides: point for point in the wrap, and
            // on the page but for what only one side has (a filler flap,
            // a door the other side has not).
            final frame = modelledBodies[b.id]!.livery;
            final paint = WrapPaint(style, frame, const [one, two]);
            for (var u = 0.01; u < 1; u += 0.02) {
              for (var v = 0.02; v < 1; v += 0.04) {
                final (s, h, z) = frame.at(PanelFace.sideR, u, v);
                expect(
                  paint.channel(PanelFace.sideR, s, h, z),
                  paint.channel(PanelFace.sideL, s, h, -z),
                  reason: why,
                );
              }
            }
            expect(
              changed(bare, Atlas.sideR),
              closeTo(changed(bare, Atlas.sideL), 140),
              reason: why,
            );
            expect(changed(bare, Atlas.front), 0, reason: why);
          }
          // The character: its colours on each side and on the top, with
          // its white die-cut edge; the same size both sides.
          for (final t in [Atlas.sideR, Atlas.sideL, Atlas.top]) {
            expect(
              near(page, t, skin) - near(bare, t, skin),
              greaterThan(t == Atlas.top ? 250 : 60),
              reason: why,
            );
            expect(
              near(page, t, hair) - near(bare, t, hair),
              greaterThan(10),
              reason: why,
            );
          }
          expect(
            near(page, Atlas.sideR, skin),
            near(page, Atlas.sideL, skin),
            reason: why,
          );
          final glb = exportCarGlb(m);
          _expectPageExported(m, glb, why);
          final wrap = (glbGameData(glb)['livery']! as Map)['wrap']! as Map;
          expect(wrap['style'], style.name, reason: why);
          expect(wrap['colors'], [one, two], reason: why);
          expect(wrap['picture'], isTrue, reason: why);
        }
        expect(
          (glbGameData(
                    exportCarGlb(buildCarModel(wrapped(b.id, 'none'))),
                  )['livery']!
                  as Map)
              .containsKey('wrap'),
          isFalse,
        );
      });
    }
  });

  group('front and back rim colours', () {
    const front = 0xFFE8742A, rear = 0xFF2848C8;

    /// The mean colour a wheel piece's rim shows: its vertex colours
    /// times the page under them, over the faces in the middle of the
    /// wheel's round picture.
    (double, double, double) rimColour(CarModel m, String piece) {
      final p = m.pieces.firstWhere((p) => p.name == piece);
      final mesh = p.mesh;
      const w = Atlas.wheel;
      var r = 0.0, g = 0.0, b = 0.0, n = 0;
      for (var v = 0; v < mesh.colors!.length; v++) {
        final u = mesh.uvs[v * 2] * pageTexels;
        final t = mesh.uvs[v * 2 + 1] * pageTexels;
        final dx = (u - w.x) / w.w - 0.5, dy = (t - w.y) / w.h - 0.5;
        final rho = dx * dx + dy * dy;
        if (u < w.x || u > w.x + w.w || t < w.y || t > w.y + w.h) continue;
        // (The spokes' ring: outside the cap, inside the lip.)
        if (rho > 0.2 * 0.2 || rho < 0.08 * 0.08) continue;
        final c = mesh.colors![v];
        final x = u.floor().clamp(0, pageTexels - 1);
        final y = t.floor().clamp(0, pageTexels - 1);
        final px = m.page![y * pageTexels + x];
        r += (c >> 16 & 255) * (px >> 16 & 255) / 255;
        g += (c >> 8 & 255) * (px >> 8 & 255) / 255;
        b += (c & 255) * (px & 255) / 255;
        n++;
      }
      expect(n, greaterThan(8), reason: piece);
      return (r / n, g / n, b / n);
    }

    test('the rear rims are a wheels slot and a colour; off on a new car', () {
      expect(CarKit.slot('rimRear')!.area, 'wheels');
      expect(CarKit.channel('rimRear')!.area, 'wheels');
      expect(RimSplit.of(CarKit.start), RimSplit.match);
      expect(rimBase(0xFF204080, 0xFF802010), 0xFF804080);
    });

    for (final b in carBodies) {
      test('${b.id}: the front rims one colour, the rear another, in the '
          'file; no split, no change', () {
        CarDesign car(Map<String, String> parts) => _car(
          b.id,
          {'rim': 'spoke5', 'rimFinish': 'painted', ...parts},
          colors: const {'rim': front, 'rimRear': rear},
        );
        final plain = buildCarModel(car(const {}));
        final split = buildCarModel(car(const {'rimRear': 'own'}));
        // Without the split the wheels are as they were: plain grey
        // light in their vertices, the rims' colour in the page.
        for (final p in plain.pieces.where((p) => p.wheel)) {
          for (final c in p.mesh.colors!) {
            expect(c >> 16 & 255, c & 255, reason: '${b.id} ${p.name}');
          }
        }
        final (pr, pg, pb) = rimColour(plain, 'wheel.rear.left');
        expect(pr, greaterThan(pb * 1.6), reason: b.id);
        // With it: the front wheels show the front colour (orange: red
        // over blue), the rear the rear's (blue over red), both sides.
        for (final side in ['left', 'right']) {
          final (fr, fg, fb) = rimColour(split, 'wheel.front.$side');
          expect(fr, greaterThan(fb * 1.6), reason: '${b.id} front $side');
          expect(fr, greaterThan(fg), reason: '${b.id} front $side');
          final (rr, rg, rb) = rimColour(split, 'wheel.rear.$side');
          expect(rb, greaterThan(rr * 1.6), reason: '${b.id} rear $side');
          // (As bright as the same colour on all four would be.)
          final all = buildCarModel(
            _car(
              b.id,
              const {'rim': 'spoke5', 'rimFinish': 'painted'},
              colors: const {'rim': rear},
            ),
          );
          final (ar, ag, ab) = rimColour(all, 'wheel.rear.$side');
          expect(rb, closeTo(ab, 14), reason: '${b.id} rear $side');
          expect(rr, closeTo(ar, 14), reason: '${b.id} rear $side');
          expect(rg, closeTo(ag, 14), reason: '${b.id} rear $side');
        }
        // The tyres stay black on both.
        for (final p in split.pieces.where((p) => p.wheel)) {
          final mesh = p.mesh;
          var grey = 0;
          for (final c in mesh.colors!) {
            if ((c >> 16 & 255) == (c & 255)) grey++;
          }
          expect(grey, greaterThan(mesh.colors!.length ~/ 4), reason: p.name);
        }
        // The file: the wheels' own colours in it, the two named.
        final glb = exportCarGlb(split);
        _expectPageExported(split, glb, b.id);
        final rims = glbGameData(glb)['rims']! as Map;
        expect(rims['front'], front);
        expect(rims['rear'], rear);
        expect(rims['finish'], 'painted');
        final (json, _) = glbParts(glb);
        final nodes = (json['nodes']! as List).cast<Map>();
        final meshes = (json['meshes']! as List).cast<Map>();
        for (final axle in ['front', 'rear']) {
          final node = nodes.firstWhere((n) => n['name'] == 'wheel.$axle.left');
          final prim =
              ((meshes[node['mesh'] as int]['primitives'] as List).first
                  as Map);
          expect(
            (prim['attributes'] as Map).containsKey('COLOR_0'),
            isTrue,
            reason: '${b.id} $axle',
          );
        }
        final same = glbGameData(exportCarGlb(plain))['rims']! as Map;
        expect(same['front'], front);
        expect(same['rear'], front);
      });
    }

    test('a metal finish and a barn find are one colour all round', () {
      for (final parts in [
        const {'rimRear': 'own', 'rimFinish': 'chrome'},
        const {'rimRear': 'own', 'rimFinish': 'painted', 'wear': 'barnFind'},
      ]) {
        final m = buildCarModel(
          _car(
            'hotHatch',
            parts,
            colors: const {'rim': front, 'rimRear': rear},
          ),
        );
        for (final p in m.pieces.where((p) => p.wheel)) {
          for (final c in p.mesh.colors!) {
            expect(c >> 16 & 255, c & 255, reason: '$parts ${p.name}');
          }
        }
      }
    });
  });

  group('murals, the broadcast livery and the new decals', () {
    const one = 0xFFF2D640, two = 0xFFC8302C;
    const sea = 0xFF2060E0, sand = 0xFFE0B040;

    /// A wide made-up scene: sand under a sea, no clear part.
    CarPicture scene() {
      const w = 96, h = 32;
      final px = Uint32List(w * h);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          px[y * w + x] = y < h ~/ 2 ? sea : sand;
        }
      }
      return CarPicture(w, h, px);
    }

    CarDesign car(String body, Map<String, String> parts, {CarPicture? pic}) =>
        _car(
          body,
          parts,
          colors: const {'wrap1': one, 'wrap2': two, 'paint': 0xFF202226},
        ).withPicture('wrap', pic);

    int near(Uint32List page, Tex t, int c, [int d = 60]) =>
        _texels(page, t).where((q) => _dist(q, c) < d).length;

    test('they are choices of the wrap, the livery and the stickers', () {
      final wraps = CarKit.slot('wrap')!.options.map((o) => o.id);
      expect(wraps, containsAll(['flameMural', 'desertMural', 'mural']));
      expect(CarKit.slot('livery')!.option('broadcast'), isNotNull);
      for (final slot in ['stickerQuarter', 'stickerBonnet']) {
        for (final id in ['cone', 'lolly', 'cherries', 'sunburst']) {
          expect(CarKit.slot(slot)!.option(id), isNotNull, reason: '$slot $id');
        }
      }
      expect(CarKit.slot('stickerRear')!.option('wrapPicture'), isNotNull);
      // (The new decals: drawn, cut out round their shapes.)
      for (final id in ['cone', 'lolly', 'cherries', 'sunburst']) {
        final art = stickerIn(sceneStickers, id)!.art;
        final clear = art.px.where((c) => c == 0).length;
        expect(clear, greaterThan(art.px.length ~/ 12), reason: id);
        expect(clear, lessThan(art.px.length * 3 ~/ 4), reason: id);
      }
    });

    for (final b in carBodies) {
      test('${b.id}: the murals, the station livery and the decals are on '
          'the car, both sides, and in the file', () {
        final plain = buildCarModel(car(b.id, const {})).page!;
        int changed(Uint32List page, Tex t) {
          var n = 0;
          final was = _texels(plain, t).iterator;
          for (final c in _texels(page, t)) {
            was.moveNext();
            if (c != was.current) n++;
          }
          return n;
        }

        // The airbrushed flames and the desert: on both sides alike and
        // across the back, in shades from one colour to the other; the
        // front and the top left to the paint.
        for (final style in [WrapStyle.flameMural, WrapStyle.desertMural]) {
          final why = '${b.id} ${style.name}';
          final m = buildCarModel(car(b.id, {'wrap': style.name}));
          final page = m.page!;
          for (final t in [Atlas.sideR, Atlas.sideL]) {
            expect(changed(page, t), greaterThan(900), reason: why);
            expect(near(page, t, one, 100), greaterThan(40), reason: why);
            expect(near(page, t, two, 40), greaterThan(40), reason: why);
            // A shade between the two: sprayed, not two flat colours.
            final mid = mix(one, two, 0.5);
            expect(near(page, t, mid, 70), greaterThan(40), reason: why);
          }
          expect(
            changed(page, Atlas.sideR),
            closeTo(changed(page, Atlas.sideL), 160),
            reason: why,
          );
          expect(changed(page, Atlas.back), greaterThan(100), reason: why);
          expect(changed(page, Atlas.front), 0, reason: why);
          expect(changed(page, Atlas.top), 0, reason: why);
          final frame = modelledBodies[b.id]!.livery;
          final paint = WrapPaint(style, frame, const [one, two]);
          for (var u = 0.01; u < 1; u += 0.02) {
            for (var v = 0.02; v < 1; v += 0.04) {
              final (s, h, z) = frame.at(PanelFace.sideR, u, v);
              expect(
                paint.channel(PanelFace.sideR, s, h, z, 1, 2),
                paint.channel(PanelFace.sideL, s, h, -z, 1, 2),
                reason: why,
              );
            }
          }
          final glb = exportCarGlb(m);
          _expectPageExported(m, glb, why);
          final wrap = (glbGameData(glb)['livery']! as Map)['wrap']! as Map;
          expect(wrap['style'], style.name);
          expect(wrap['colors'], [one, two]);
        }

        // The picture mural: nothing without a picture; with one, the
        // scene wide across each side, both sides the same.
        expect(buildCarModel(car(b.id, const {'wrap': 'mural'})).page, plain);
        final m = buildCarModel(
          car(b.id, const {'wrap': 'mural'}, pic: scene()),
        );
        for (final t in [Atlas.sideR, Atlas.sideL]) {
          expect(near(m.page!, t, sea), greaterThan(250), reason: b.id);
          expect(near(m.page!, t, sand), greaterThan(250), reason: b.id);
        }
        expect(
          near(m.page!, Atlas.sideR, sea),
          near(m.page!, Atlas.sideL, sea),
          reason: b.id,
        );
        final glb = exportCarGlb(m);
        _expectPageExported(m, glb, b.id);
        final wrap = (glbGameData(glb)['livery']! as Map)['wrap']! as Map;
        expect(wrap['style'], 'mural');
        expect(wrap['picture'], isTrue);

        // The back-window mural: the picture on its tile, a piece of
        // its own in the file, wider than a sticker's.
        final rear = buildCarModel(
          car(b.id, const {'stickerRear': 'wrapPicture'}, pic: scene()),
        );
        const tile = Tex(224, 160, 32, 12);
        expect(near(rear.page!, tile, sea), greaterThan(120), reason: b.id);
        expect(near(rear.page!, tile, sand), greaterThan(120), reason: b.id);
        double width(CarModel m) {
          final p = m.pieces.firstWhere((p) => p.name == 'sticker.rear');
          var lo = double.infinity, hi = -double.infinity;
          for (var i = 2; i < p.mesh.positions.length; i += 3) {
            lo = math.min(lo, p.mesh.positions[i]);
            hi = math.max(hi, p.mesh.positions[i]);
          }
          return hi - lo;
        }

        final small = buildCarModel(car(b.id, const {'stickerRear': 'star'}));
        expect(width(rear), greaterThan(width(small) * 1.8), reason: b.id);
        expect(width(rear), lessThan(1.2), reason: b.id);
        final (json, _) = glbParts(exportCarGlb(rear));
        expect(
          (json['nodes']! as List).any(
            (n) => (n as Map)['name'] == 'sticker.rear',
          ),
          isTrue,
          reason: b.id,
        );
        // No picture: no piece.
        expect(
          buildCarModel(car(b.id, const {'stickerRear': 'wrapPicture'})).pieces
              .any((p) => p.name == 'sticker.rear'),
          isFalse,
          reason: b.id,
        );

        // The station livery: its three colours on each side.
        const c1 = 0xFF2848C8, c2 = 0xFFF2D640, c3 = 0xFFD8306C;
        final station = buildCarModel(
          _car(
            b.id,
            const {'livery': 'broadcast'},
            colors: const {
              'paint': 0xFFF4F1E6,
              'livery1': c1,
              'livery2': c2,
              'livery3': c3,
            },
          ),
        );
        for (final t in [Atlas.sideR, Atlas.sideL]) {
          expect(near(station.page!, t, c1), greaterThan(400), reason: b.id);
          expect(near(station.page!, t, c2), greaterThan(40), reason: b.id);
          expect(near(station.page!, t, c3), greaterThan(12), reason: b.id);
        }
        _expectPageExported(station, exportCarGlb(station), b.id);

        // The new decals: on both rear quarters.
        for (final id in ['cone', 'lolly', 'cherries', 'sunburst']) {
          final d = buildCarModel(car(b.id, {'stickerQuarter': id}));
          for (final t in [Atlas.sideR, Atlas.sideL]) {
            expect(changed(d.page!, t), greaterThan(40), reason: '${b.id} $id');
          }
        }
      });
    }
  });

  group('the bonnet in the second colour', () {
    const body = 0xFFF2D640, second = 0xFF2848C8;
    int near(Uint32List page, Tex t, int c) =>
        _texels(page, t).where((q) => _dist(q, c) < 90).length;

    test('it is a choice of the second colour', () {
      expect(CarKit.slot('twoTone')!.option('bonnet'), isNotNull);
    });

    for (final b in carBodies) {
      test('${b.id}: the bonnet (or the nose panel) alone takes the second '
          'colour, and the file has it', () {
        CarDesign car(String tone) => CarKit.repair(
          CarDesign(
            parts: {'body': b.id, 'twoTone': tone},
            colors: const {'paint': body, 'paint2': second},
          ),
        );
        final mono = buildCarModel(car('mono')).page!;
        final m = buildCarModel(car('bonnet'));
        final page = m.page!;
        // The sides and the back are as with one colour.
        for (final t in [Atlas.sideR, Atlas.sideL, Atlas.back]) {
          expect(near(page, t, second), near(mono, t, second), reason: b.id);
        }
        // A bonnet: on the top's front, its sides alike, the roof left;
        // none: the nose panel on the front.
        final front = near(page, Atlas.front, second);
        final top = near(page, Atlas.top, second);
        if (b.bonnet) {
          expect(top, greaterThan(500), reason: b.id);
          expect(front, near(mono, Atlas.front, second), reason: b.id);
          const t = Atlas.top;
          final behind = Tex(t.x + t.w * 0.45, t.y, t.w * 0.55, t.h);
          expect(near(page, behind, second), 0, reason: b.id);
          final half = Tex(t.x, t.y, t.w, t.h / 2);
          final other = Tex(t.x, t.y + t.h / 2, t.w, t.h / 2);
          expect(
            near(page, half, second),
            closeTo(near(page, other, second), 40),
            reason: b.id,
          );
        } else {
          expect(front, greaterThan(250), reason: b.id);
          expect(top, near(mono, Atlas.top, second), reason: b.id);
        }
        final glb = exportCarGlb(m);
        _expectPageExported(m, glb, b.id);
        final paint = glbGameData(glb)['paint']! as Map;
        expect(paint['twoTone'], 'bonnet');
        expect(paint['second'], second);
      });
    }
  });

  group('the second colour\'s own finish', () {
    test('it is a paint slot; a new car has the paint\'s own', () {
      expect(CarKit.slot('finish2')!.area, 'paint');
      expect(SecondFinish.of(CarKit.start), SecondFinish.same);
      // The weave: three shades of the tint, stepping along each row.
      final c = CarbonCoat(0xFF202226);
      final row = [for (var x = 0; x < 8; x++) c.at(x, 0, 0)];
      expect(row.toSet(), hasLength(3));
      expect(row.sublist(0, 4), row.sublist(4));
      expect(c.at(1, 0, 0), c.at(0, 1, 0));
    });

    for (final b in carBodies) {
      test('${b.id}: a carbon, satin or matte second colour is painted '
          'where the two-tone puts it and nowhere else, and is in the '
          'file', () {
        CarDesign car(String finish2, [String tone = 'roof']) => CarKit.repair(
          CarDesign(
            parts: {
              'body': b.id,
              'twoTone': tone,
              'finish': 'metallic',
              'finish2': finish2,
            },
            colors: const {'paint': 0xFFF2D640, 'paint2': 0xFF2848C8},
          ),
        );
        final same = buildCarModel(car('same')).page!;
        for (final f in SecondFinish.values.skip(1)) {
          final why = '${b.id} ${f.name}';
          final m = buildCarModel(car(f.name));
          final page = m.page!;
          // The roof changes; the doors' foot between the wheels does
          // not.
          var top = 0;
          final was = _texels(same, Atlas.top).iterator;
          for (final c in _texels(page, Atlas.top)) {
            was.moveNext();
            if (c != was.current) top++;
          }
          expect(top, greaterThan(150), reason: why);
          const t = Atlas.sideR;
          final low = Tex(
            t.x + t.w * 0.42,
            t.y + t.h * 0.7,
            t.w * 0.16,
            t.h * 0.1,
          );
          expect(
            _texels(page, low).toList(),
            _texels(same, low).toList(),
            reason: why,
          );
          // One colour all over: the second finish is not used.
          expect(
            buildCarModel(car(f.name, 'mono')).page,
            buildCarModel(car('same', 'mono')).page,
            reason: why,
          );
          final glb = exportCarGlb(m);
          _expectPageExported(m, glb, why);
          expect((glbGameData(glb)['paint']! as Map)['secondFinish'], f.name);
        }
        expect(
          (buildCarModel(car('same')).gameData['paint']! as Map).containsKey(
            'secondFinish',
          ),
          isFalse,
        );
      });
    }
  });
  group('manga liveries', () {
    const paper = 0xFFF4F1E6, ink = 0xFF17151C, tone = 0xFFD8302C;
    const ids = [
      'mangaInk',
      'mangaTone',
      'mangaSpeed',
      'mangaBurst',
      'mangaSpot',
    ];
    const colors = {'paint': paper, 'livery1': ink, 'livery2': tone};

    test('are liveries, the ink and the tone the livery\'s colours', () {
      final all = [for (final o in CarKit.slot('livery')!.options) o.id];
      expect(all, containsAll(ids));
      for (final id in ids) {
        final d = _car('roadster', {'livery': id}, colors: colors);
        expect(CarKit.validate(d), isEmpty, reason: id);
        expect(CarDesign.fromJson(jsonDecode(jsonEncode(d.toJson()))), d);
      }
    });

    for (final b in carBodies) {
      test('${b.id}: each inks the paper, and is in the exported file', () {
        final plain = buildCarModel(_car(b.id, const {}, colors: colors)).page!;
        final pages = <String, Uint32List>{};
        for (final id in ids) {
          final why = '${b.id} $id';
          final m = buildCarModel(_car(b.id, {'livery': id}, colors: colors));
          final page = pages[id] = m.page!;
          // Ink on both sides, the same amount (they are painted alike),
          // and the paper still showing between the strokes: a drawing,
          // not a coat.
          var inked = 0, toned = 0, left = 0, all = 0, same = 0;
          for (final t in [Atlas.sideR, Atlas.sideL]) {
            final a = _texels(page, t).toList(), p = _texels(plain, t).toList();
            for (var i = 0; i < a.length; i++) {
              if (p[i] >>> 24 != 255) continue;
              all++;
              if (a[i] == p[i]) {
                same++;
                continue;
              }
              final toInk = _dist(a[i], ink), toTone = _dist(a[i], tone);
              if (toInk < toTone && toInk < _dist(a[i], paper)) {
                inked++;
                if (t == Atlas.sideL) left++;
              } else if (toTone < _dist(a[i], paper)) {
                toned++;
              }
            }
          }
          expect(inked, greaterThan(250), reason: why);
          expect(left, closeTo(inked / 2, inked * 0.04 + 6), reason: why);
          expect(same, greaterThan(all * 0.3), reason: why);
          // (All but the plain ink have their second colour.)
          if (id != 'mangaInk') expect(toned, greaterThan(60), reason: why);
          final glb = exportCarGlb(m);
          _expectPageExported(m, glb, why);
          final livery = glbGameData(glb)['livery']! as Map;
          expect(livery['livery'], id, reason: why);
          expect(
            livery['colors'],
            id == 'mangaInk' ? [ink] : [ink, tone],
            reason: why,
          );
        }
        // Each is its own drawing.
        for (final a in ids) {
          for (final c in ids) {
            if (a.compareTo(c) >= 0) continue;
            var diff = 0;
            for (var i = 0; i < plain.length; i++) {
              if (pages[a]![i] != pages[c]![i]) diff++;
            }
            expect(diff, greaterThan(300), reason: '${b.id} $a / $c');
          }
        }
      });
    }

    test('the outlines follow each body\'s own panels', () {
      // The same livery on two bodies is not the same drawing: the belt,
      // the arches and the doors' cuts are where that body has them.
      final pages = [
        for (final b in carBodies)
          buildCarModel(
            _car(b.id, const {'livery': 'mangaInk'}, colors: colors),
          ).page!,
      ];
      final plains = [
        for (final b in carBodies)
          buildCarModel(_car(b.id, const {}, colors: colors)).page!,
      ];
      Set<int> inkAt(int i) => {
        for (
          var y = Atlas.sideR.y.toInt();
          y < Atlas.sideR.y + Atlas.sideR.h;
          y++
        )
          for (
            var x = Atlas.sideR.x.toInt();
            x < Atlas.sideR.x + Atlas.sideR.w;
            x++
          )
            if (pages[i][y * pageTexels + x] != plains[i][y * pageTexels + x])
              y * pageTexels + x,
      };
      final inks = [for (var i = 0; i < pages.length; i++) inkAt(i)];
      for (var i = 0; i < inks.length; i++) {
        for (var j = i + 1; j < inks.length; j++) {
          final onlyOne =
              inks[i].difference(inks[j]).length +
              inks[j].difference(inks[i]).length;
          expect(
            onlyOne,
            greaterThan(200),
            reason: '${carBodies[i].id} / ${carBodies[j].id}',
          );
        }
      }
    });

    test('they wear and get dirty like any paint', () {
      for (final b in carBodies) {
        Uint32List page(Map<String, String> more) => buildCarModel(
          _car(b.id, {'livery': 'mangaSpot', ...more}, colors: colors),
        ).page!;
        final clean = page(const {});
        for (final more in const [
          {'wear': 'barnFind'},
          {'dirt': 'muddy'},
        ]) {
          final worn = page(more);
          var changed = 0;
          for (final t in [Atlas.sideR, Atlas.sideL, Atlas.top]) {
            final a = _texels(clean, t).toList(), w = _texels(worn, t).toList();
            for (var i = 0; i < a.length; i++) {
              if (a[i] != w[i]) changed++;
            }
          }
          expect(changed, greaterThan(400), reason: '${b.id} $more');
        }
      }
    });
  });
}
