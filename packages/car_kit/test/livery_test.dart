// The livery, the stickers, the plates and the wear (step 10): the
// registry's slots, colours and typed words; how a livery runs on over
// the page's regions; where the stickers go and that they read true on
// both sides; plates; wear and dirt; JSON, the game data and the
// triangle budget.
import 'dart:convert';
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/bodies/hot_hatch_livery.dart';
import 'package:car_kit/src/geometry.dart' show Tex;
import 'package:car_kit/src/paint/page.dart';
import 'package:car_kit/src/paint/tiles.dart' show to15;
import 'package:flutter_test/flutter_test.dart';

import 'support/car_cache.dart';

CarDesign _car(
  Map<String, String> parts, {
  String body = 'hotHatch',
  Map<String, int> colors = const {},
  Map<String, String> texts = const {},
}) => CarKit.repair(
  CarDesign(
    parts: {'body': body, 'twoTone': 'mono', ...parts},
    colors: colors,
    texts: texts,
  ),
);

Uint32List _page(
  Map<String, String> parts, {
  Map<String, String> texts = const {},
}) => sharedCarModel(_car(parts, texts: texts)).page!;

/// The texels of [t] that differ between two pages.
int _diff(Uint32List a, Uint32List b, Tex t) {
  var n = 0;
  for (var y = t.y.toInt(); y < t.y + t.h; y++) {
    for (var x = t.x.toInt(); x < t.x + t.w; x++) {
      if (a[y * pageTexels + x] != b[y * pageTexels + x]) n++;
    }
  }
  return n;
}

const _paintRegions = [
  Atlas.sideR,
  Atlas.sideL,
  Atlas.top,
  Atlas.front,
  Atlas.back,
];

/// The texels that differ outside the body's paint and [but].
int _diffElsewhere(Uint32List a, Uint32List b, [List<Tex> but = const []]) {
  bool inside(Tex t, int x, int y) =>
      x >= t.x && x < t.x + t.w && y >= t.y && y < t.y + t.h;
  var n = 0;
  for (var y = 0; y < pageTexels; y++) {
    for (var x = 0; x < pageTexels; x++) {
      if (a[y * pageTexels + x] == b[y * pageTexels + x]) continue;
      if ([..._paintRegions, ...but].any((t) => inside(t, x, y))) continue;
      n++;
    }
  }
  return n;
}

int _dist(int a, int b) =>
    ((a >> 16 & 255) - (b >> 16 & 255)).abs() +
    ((a >> 8 & 255) - (b >> 8 & 255)).abs() +
    ((a & 255) - (b & 255)).abs();

void main() {
  const f = hatchLiveryFrame;
  final plain = _page(const {});

  group('registry', () {
    test('the livery area has its slots, colours and words', () {
      expect(CarKit.areas.map((a) => a.id), contains('livery'));
      expect(
        [for (final s in CarKit.liverySlots) s.id],
        [
          'livery',
          'wrap',
          'number',
          'numberTop',
          'script',
          'signwriting',
          'stickerDoor',
          'stickerQuarter',
          'stickerBonnet',
          'banner',
          'stickerRear',
          'stickerWindow',
          'plate',
          'plateFront',
          'wear',
          'dirt',
        ],
      );
      for (final s in CarKit.liverySlots) {
        expect(s.area, 'livery');
        expect(CarKit.slot(s.id), same(s));
        expect({for (final o in s.options) o.id}.length, s.options.length);
      }
      for (final c in ['livery1', 'livery2', 'livery3']) {
        expect(CarKit.channel(c)!.area, 'livery');
      }
      expect(
        [for (final t in CarKit.texts) t.id],
        // (And the sign board's words, test/show_truck_test.dart.)
        ['plate', 'number', 'banner', 'sign', 'script', 'signName', 'signLine'],
      );
    });

    test('a new car is plain: no livery, no stickers, clean', () {
      final spec = CarKit.liveryOf(CarKit.start);
      expect(spec.livery, Livery.none);
      expect(spec.number, RaceNumber.none);
      expect([
        spec.door,
        spec.quarter,
        spec.bonnet,
        spec.banner,
        spec.rear,
      ], everyElement('none'));
      expect(spec.wear, Wear.showroom);
      expect(spec.dirt, Dirt.clean);
      expect(spec.plateText, '58-21');
    });

    test('every option builds on every body', () {
      for (final b in carBodies) {
        for (final s in CarKit.liverySlots) {
          for (final o in s.options) {
            expect(CarKit.fitProblem(o, b), isNull, reason: '${b.id} ${o.id}');
          }
        }
        // (A grey box carries the choices; its page shows none yet.)
        final d = _car(const {
          'livery': 'twinStripes',
          'number': 'roundel',
          'banner': 'text',
          'stickerRear': 'stripYellow',
          'wear': 'rusty',
          'dirt': 'muddy',
        }, body: b.id);
        expect(CarKit.validate(d), isEmpty, reason: b.id);
        expect(sharedCarModel(d).triangleCount, greaterThan(0));
      }
    });

    test('stickers are our own: unique ids, each drawn, none blank', () {
      final all = [...sceneStickers, ...makerStickers, ...rearStickers];
      expect({for (final s in all) s.id}.length, all.length);
      for (final s in all) {
        final ink = s.art.px.where((c) => c != 0).length;
        expect(ink, greaterThan(20), reason: s.id);
        // Every inked texel is solid.
        expect(
          s.art.px.every((c) => c == 0 || c >> 24 == 255),
          isTrue,
          reason: s.id,
        );
      }
      for (final s in sceneStickers) {
        // (They fit a side window's tile and the back window's.)
        expect(s.art.w, lessThanOrEqualTo(19), reason: s.id);
        expect(s.art.h, lessThanOrEqualTo(16), reason: s.id);
      }
      for (final s in rearStickers) {
        expect(s.art.w, lessThanOrEqualTo(Atlas.rearSticker.w), reason: s.id);
        expect(s.art.h, lessThanOrEqualTo(Atlas.rearSticker.h), reason: s.id);
      }
      for (final row in makerRows.values) {
        expect(row.$2.length, 3);
        // (The third goes before the rear arch: the short one.)
        expect(makerArt(row.$2.last).w, lessThanOrEqualTo(30));
      }
    });
  });

  group("the stickers' words are the owner's", () {
    // Every sticker with a word on it, and the word it carries.
    final worded = [...makerStickers, ...rearStickers];

    test('all thirteen, each once, spelled and cased as given', () {
      expect(stickerWords, [
        'Best',
        'よかった',
        'ウエスト',
        'yama',
        'Okay',
        'Fart',
        'butt',
        'kill',
        'take',
        'bong',
        'wang',
        'ding',
        'Bean',
      ]);
      expect(
        [for (final s in worded) s.label]..sort(),
        [...stickerWords]..sort(),
      );
      // The lists a car's maker picks from name them by those words
      // and nothing else.
      for (final row in [...makerRows.values, ...makerStacks.values]) {
        for (final word in row.$1.split(RegExp(', | over '))) {
          expect(stickerWords, contains(word), reason: row.$1);
        }
      }
      for (final id in bannerIds.skip(2)) {
        expect(stickerWords, contains(bannerLabels[id]!.$1), reason: id);
        // (A banner carries its sticker's word.)
        expect(
          stickerIn(rearStickers, id)!.label,
          bannerLabels[id]!.$1,
          reason: id,
        );
      }
    });

    test('each word is really drawn on its sticker, kana too', () {
      // The word typed alone, as ink or not.
      List<String> typed(String word) {
        final (lo, hi) = typedRows(word);
        final d = Decal(typedWidth(word), hi - lo + 1);
        typeOn(d, word, 0, -lo, 0xFF000000);
        // (Cut to its ink: a font's cell has room after a letter.)
        var x1 = 0;
        for (var y = 0; y < d.h; y++) {
          for (var x = 0; x < d.w; x++) {
            if (d.at(x, y) != 0 && x > x1) x1 = x;
          }
        }
        return [
          for (var y = 0; y < d.h; y++)
            [for (var x = 0; x <= x1; x++) d.at(x, y) == 0 ? '.' : '#'].join(),
        ];
      }

      for (final s in worded) {
        final word = typed(s.label);
        // (Somewhere on the sticker, the word's own texels in one ink
        // on one paper.)
        final a = s.art;
        var found = false;
        for (var y0 = 0; y0 + word.length <= a.h && !found; y0++) {
          for (var x0 = 0; x0 + word.first.length <= a.w && !found; x0++) {
            int? ink, paper;
            var ok = true;
            for (var y = 0; y < word.length && ok; y++) {
              for (var x = 0; x < word.first.length && ok; x++) {
                final c = a.at(x0 + x, y0 + y);
                if (word[y][x] == '#') {
                  ink ??= c;
                  ok = c == ink;
                } else {
                  paper ??= c;
                  ok = c == paper;
                }
              }
            }
            found = ok && ink != null && ink != paper;
          }
        }
        expect(found, isTrue, reason: '${s.id}: "${s.label}"');
      }
      // Kana are letters, not the boxes a font without them draws: the
      // two words differ, and no glyph is a plain frame.
      final yo = typed('よかった'), ue = typed('ウエスト');
      expect(yo.join(), isNot(ue.join()));
      for (final ch in 'よかったウエスト'.split('')) {
        final g = typed(ch);
        final ink = g.join().split('').where((c) => c == '#').length;
        // (A box: its top and bottom rows solid, its sides between.)
        final box =
            !g.first.contains('.') &&
            !g.last.contains('.') &&
            g.every((r) => r.startsWith('#') && r.endsWith('#'));
        expect(box, isFalse, reason: ch);
        expect(ink, greaterThan(8), reason: ch);
      }
      // A word keeps its capitals and small letters: Best is not BEST.
      expect(typed('Best').join(), isNot(typed('BEST').join()));
    });

    test('a car saved with a sticker\'s first id loads with that design', () {
      for (final slot in renamedStickers.entries) {
        for (final e in slot.value.entries) {
          final old = jsonDecode(jsonEncode(_car(const {}).toJson())) as Map;
          (old['parts'] as Map)[slot.key] = e.key;
          final d = CarDesign.fromJson(old);
          expect(d.parts[slot.key], e.value, reason: e.key);
          expect(CarKit.validate(d), isEmpty, reason: e.key);
          final ids = {for (final o in CarKit.slot(slot.key)!.options) o.id};
          expect(ids, contains(e.value), reason: e.key);
          // No option is named by a first id any more.
          expect(ids, isNot(contains(e.key)), reason: e.key);
        }
      }
    });
  });

  group('typed words', () {
    test('are cleaned to what can be typed', () {
      final plate = CarKit.text('plate')!;
      expect(plate.clean('ab-12'), 'AB-12');
      expect(plate.clean('12-34-56-78'), '12-34');
      expect(plate.clean('1!2?3'), '123');
      expect(plate.clean(''), '');
      final number = CarKit.text('number')!;
      expect(number.clean('123'), '12');
      expect(number.clean('x'), '7');
      expect(number.clean('08'), '08');
      final banner = CarKit.text('banner')!;
      expect(banner.clean('nite run'), 'NITE RUN');
      expect(typedWidth(banner.clean('A' * 40)), lessThanOrEqualTo(60));
    });

    test('validate names what cannot be typed; repair cleans it', () {
      final d = CarKit.start.copyWith(
        texts: {'plate': 'far too long', 'number': '7', 'motto': 'x'},
      );
      final problems = CarKit.validate(d);
      expect(problems.where((p) => p.contains('plate')), hasLength(1));
      expect(problems.where((p) => p.contains('motto')), hasLength(1));
      final r = CarKit.repair(d);
      expect(CarKit.validate(r), isEmpty);
      expect(
        r.texts.keys,
        unorderedEquals([
          'plate',
          'number',
          'banner',
          'sign',
          'script',
          'signName',
          'signLine',
        ]),
      );
      expect(r.texts['plate'], CarKit.text('plate')!.clean('far too long'));
    });

    test('are saved with the car', () {
      final d = _car(
        const {'livery': 'zigzag', 'number': 'panel', 'banner': 'text'},
        colors: const {'livery1': 0xFF38C0D8},
        texts: const {'plate': 'KEI-8', 'number': '86', 'banner': 'NITE RUN'},
      );
      final back = CarDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
      expect(back, d);
      expect(back.texts['banner'], 'NITE RUN');
      expect(back.parts['livery'], 'zigzag');
      expect(back.colors['livery1'], 0xFF38C0D8);
      // A car saved before there were words still loads.
      final old = d.toJson()..remove('texts');
      final loaded = CarDesign.fromJson(jsonDecode(jsonEncode(old)));
      expect(loaded.texts, isEmpty);
      expect(CarKit.repair(loaded).texts['plate'], '58-21');
      expect(d == d.withText('plate', '1'), isFalse);
    });
  });

  group('liveries', () {
    LiveryPaint paint(Livery l) =>
        LiveryPaint(LiverySpec(livery: l), hatchLiveryFrame);
    final ss = [for (var s = 0.02; s < f.length; s += 0.031) s];
    final hs = [for (var h = f.base + 0.01; h < 1.38; h += 0.023) h];
    final zs = [for (var z = -f.w2 + 0.01; z < f.w2; z += 0.019) z];

    test('each paints the page in its own colours', () {
      for (final l in Livery.values.skip(1)) {
        final spec = LiverySpec(livery: l);
        final page = _page({'livery': l.name});
        final changed = _paintRegions.fold(
          0,
          (n, t) => n + _diff(plain, page, t),
        );
        expect(changed, greaterThan(150), reason: l.name);
        // Nothing but the body's paint.
        expect(_diffElsewhere(plain, page), 0, reason: l.name);
        // Each colour it says it uses is on the car.
        final p = paint(l);
        final used = <int>{};
        for (final face in PanelFace.values) {
          for (var u = 0.002; u < 1; u += 0.005) {
            for (var v = 0.002; v < 1; v += 0.005) {
              final (s, h, z) = f.at(face, u, v);
              used.add(p.channel(face, s, h, z, 0, 0));
            }
          }
        }
        expect(used.where((k) => k != 0).toSet(), {
          for (var k = 1; k <= l.colours; k++) k,
        }, reason: l.name);
        expect(spec.gameData['colors'], hasLength(l.colours));
      }
    });

    test('a stripe is the livery\'s colour, not the paint\'s', () {
      final page = sharedCarModel(
        _car(
          const {'livery': 'centreStripe'},
          colors: const {'paint': 0xFFF2D640, 'livery1': 0xFF1D2B5C},
        ),
      ).page!;
      int at(PanelFace face, double a, double b) {
        final (x, y) = f.texel(face, a, b);
        return page[y * pageTexels + x];
      }

      // The bonnet's and the roof's middle are in the stripe; beside it
      // they are the paint.
      for (final s in [0.4, 2.2]) {
        final mid = at(PanelFace.top, s, 0.0);
        final off = at(PanelFace.top, s, 0.45);
        expect(_dist(mid, 0xFF1D2B5C), lessThan(_dist(mid, 0xFFF2D640)));
        expect(_dist(off, 0xFFF2D640), lessThan(_dist(off, 0xFF1D2B5C)));
      }
    });

    test('the two sides match', () {
      for (final l in Livery.values) {
        final p = paint(l);
        for (final s in ss) {
          for (final h in hs) {
            expect(
              p.channel(PanelFace.sideL, s, h, -f.w2, 3, 5),
              p.channel(PanelFace.sideR, s, h, f.w2, 3, 5),
              reason: '${l.name} $s $h',
            );
          }
        }
      }
    });

    test('stripes over the top run on down the nose and the tail', () {
      for (final l in [
        Livery.twinStripes,
        Livery.centreStripe,
        Livery.offsetStripe,
      ]) {
        final p = paint(l);
        var painted = 0;
        for (final z in zs) {
          final top = p.channel(PanelFace.top, 1.0, 1.0, z, 0, 0);
          if (top != 0) painted++;
          expect(p.channel(PanelFace.front, 0, 0.4, z, 0, 0), top);
          expect(p.channel(PanelFace.back, f.length, 0.7, z, 0, 0), top);
          expect(p.channel(PanelFace.top, 2.6, 1.38, z, 0, 0), top);
        }
        expect(painted, greaterThan(4), reason: l.name);
        // (Not on the sides.)
        for (final h in hs) {
          expect(p.channel(PanelFace.sideR, 1.5, h, f.w2, 0, 0), 0);
        }
      }
    });

    test('bands round the car meet at the corners', () {
      for (final l in [
        Livery.beltStripe,
        Livery.speedBlocks,
        Livery.zigzag,
        Livery.swoosh,
        Livery.fadeUp,
        Livery.heritage,
        Livery.rallySplit,
        Livery.fadeBack,
      ]) {
        final p = paint(l);
        for (final h in hs) {
          for (final k in [1.0, -1.0]) {
            final side = k > 0 ? PanelFace.sideR : PanelFace.sideL;
            expect(
              p.channel(PanelFace.front, 0, h, k * f.w2, 2, 2),
              p.channel(side, 0, h, k * f.w2, 2, 2),
              reason: '${l.name} nose $h',
            );
            expect(
              p.channel(PanelFace.back, f.length, h, k * f.w2, 2, 2),
              p.channel(side, f.length, h, k * f.w2, 2, 2),
              reason: '${l.name} tail $h',
            );
          }
        }
      }
    });

    test('a split or a fade crosses the roof where it leaves the sides', () {
      for (final l in [Livery.rallySplit, Livery.fadeBack, Livery.heritage]) {
        final p = paint(l);
        var painted = 0;
        for (final s in ss) {
          // (Along the roof's edge, behind the windscreen.)
          if (s < 1.5) continue;
          final (_, top, _) = f.at(PanelFace.top, s / f.length, 0.99);
          final a = p.channel(PanelFace.sideR, s, top, f.w2, 1, 1);
          final b = p.channel(PanelFace.top, s, top, f.w2, 1, 1);
          expect(a, b, reason: '${l.name} $s');
          if (b != 0) painted++;
        }
        expect(painted, greaterThan(2), reason: l.name);
      }
    });

    test('a kit\'s bumper carries the livery on', () {
      // (Kit parts painted with the body are mapped over the same
      // regions: the page is the same but for the kit's own marks.)
      final stock = _page(const {'livery': 'beltStripe'});
      final kit = _page(const {'livery': 'beltStripe', 'bumperF': 'lip'});
      expect(_diff(stock, kit, Atlas.sideR), 0);
      expect(_diff(stock, kit, Atlas.top), 0);
    });

    test('the lit page carries the livery too', () {
      final m = sharedCarModel(_car(const {'livery': 'flames'}));
      for (final t in [Atlas.sideR, Atlas.top]) {
        expect(_diff(m.page!, m.litPage!, t), 0);
      }
      expect(_diff(plain, m.litPage!, Atlas.sideR), greaterThan(100));
      expect(m.pageSize, pageTexels);
    });
  });

  group('stickers', () {
    test('a number reads true on both sides', () {
      final page = _page(
        const {'number': 'panel'},
        texts: const {'number': '23'},
      );
      final art = numberArt(RaceNumber.panel, '23');
      // (Metres back on the Hot Hatch as built, at full kei size.)
      final (rx, ry) = f.texel(PanelFace.sideR, 1.463, 0.612);
      final (lx, ly) = f.texel(PanelFace.sideL, 1.463, 0.612);
      expect(hatchDecalSpots.number, (1.463, 0.612));
      final x0 = -(art.w ~/ 2), y0 = -(art.h ~/ 2);
      var inked = 0;
      for (var j = 0; j < art.h; j++) {
        for (var i = 0; i < art.w; i++) {
          final c = art.at(i, j);
          if (c == 0) continue;
          inked++;
          // The left side as drawn; the right side's region is seen
          // mirrored, so it is painted left to right.
          expect(page[(ly + y0 + j) * pageTexels + lx + x0 + i], to15(c));
          expect(
            page[(ry + y0 + j) * pageTexels + rx + x0 + art.w - 1 - i],
            to15(c),
          );
        }
      }
      expect(inked, greaterThan(300));
    });

    test('each place takes its stickers, and only there', () {
      // (Texels of the page each place may paint.)
      Tex box(PanelFace face, double a, double b, int w, int h) {
        final (x, y) = f.texel(face, a, b);
        return Tex(x - w / 2 - 1, y - h / 2 - 1, w + 2.0, h + 2.0);
      }

      const spots = hatchDecalSpots;
      for (final s in CarKit.slot(StickerSlots.quarter)!.options.skip(1)) {
        final page = _page({StickerSlots.quarter: s.id});
        for (final face in [PanelFace.sideR, PanelFace.sideL]) {
          final t = box(face, spots.quarter.$1, spots.quarter.$2, 32, 18);
          final all = _diff(plain, page, LiveryFrame.region(face));
          expect(all, greaterThan(30), reason: s.id);
          expect(_diff(plain, page, t), all, reason: s.id);
        }
        expect(_diff(plain, page, Atlas.top), 0);
      }
      for (final s in CarKit.slot(StickerSlots.bonnet)!.options.skip(1)) {
        final page = _page({StickerSlots.bonnet: s.id});
        final t = box(PanelFace.top, spots.bonnet.$1, spots.bonnet.$2, 18, 18);
        final all = _diff(plain, page, Atlas.top);
        expect(all, greaterThan(30), reason: s.id);
        expect(_diff(plain, page, t), all, reason: s.id);
        expect(_diff(plain, page, Atlas.sideR), 0);
      }
      for (final s in CarKit.slot(StickerSlots.door)!.options.skip(1)) {
        final page = _page({StickerSlots.door: s.id});
        for (final face in [PanelFace.sideR, PanelFace.sideL]) {
          var inBoxes = 0;
          for (final (i, at) in spots.doorRow.indexed) {
            final w = makerArt(makerRows[s.id]!.$2[i]).w;
            inBoxes += _diff(plain, page, box(face, at.$1, at.$2, w - 2, 9));
          }
          final all = _diff(plain, page, LiveryFrame.region(face));
          expect(all, greaterThan(300), reason: s.id);
          expect(inBoxes, all, reason: s.id);
        }
      }
    });

    test('labels and a number keep off each other and off the arches', () {
      const spots = hatchDecalSpots;
      // (The car as built: its drawing stretched to full kei size.)
      const texel = HatchShape.builtLength / 192;
      const texelUp = (HatchShape.height - HatchShape.base) / 72;
      const ks = HatchShape.ks;
      final number = numberArt(RaceNumber.roundel, '88');
      final labelTop = spots.doorRow.first.$2 + 4.5 * texelUp;
      expect(spots.number.$2 - number.h / 2 * texelUp, greaterThan(labelTop));
      // The two on the door are on the door; the third clears the arch.
      for (final row in makerRows.values) {
        for (final (i, id) in row.$2.indexed) {
          final half = makerArt(id).w / 2 * texel;
          final s = spots.doorRow[i].$1;
          if (i < 2) {
            expect(s - half, greaterThan(HatchShape.doorS0 * ks), reason: id);
            expect(s + half, lessThan(HatchShape.doorS1 * ks), reason: id);
          } else {
            expect(s - half, greaterThan(HatchShape.doorS1 * ks), reason: id);
            expect(
              s + half,
              lessThan(HatchShape.rearAxle * ks - HatchShape.archR),
              reason: id,
            );
          }
        }
        final a = makerArt(row.$2[0]).w / 2 * texel;
        final b = makerArt(row.$2[1]).w / 2 * texel;
        expect(
          spots.doorRow[0].$1 + a,
          lessThan(spots.doorRow[1].$1 - b),
          reason: row.$1,
        );
      }
    });

    test('stickers keep their own colours whatever the car\'s', () {
      Uint32List page(int paint, int livery) => sharedCarModel(
        _car(
          const {'stickerQuarter': 'cat', 'stickerDoor': 'rowTurbo'},
          colors: {'paint': paint, 'livery1': livery, 'accent': livery},
        ),
      ).page!;
      final a = page(0xFFF0F0EC, 0xFFC8302C), b = page(0xFF1D2B5C, 0xFF38C0D8);
      final (x, y) = f.texel(PanelFace.sideL, 2.37, 0.675);
      final art = stickerIn(sceneStickers, 'cat')!.art;
      for (var j = 0; j < art.h; j++) {
        for (var i = 0; i < art.w; i++) {
          if (art.at(i, j) == 0) continue;
          final k = (y - art.h ~/ 2 + j) * pageTexels + x - art.w ~/ 2 + i;
          expect(a[k], to15(art.at(i, j)));
          expect(b[k], a[k]);
        }
      }
    });

    test('window stickers are faces of their own, just off the glass', () {
      final stock = sharedCarModel(_car(const {}));
      final m = sharedCarModel(
        _car(const {
          'banner': 'text',
          'stickerRear': 'stripYellow',
          'stickerWindow': 'cat',
        }),
      );
      final names = [
        'sticker.banner',
        'sticker.rear',
        'sticker.window.right',
        'sticker.window.left',
      ];
      final pieces = {for (final p in m.pieces) p.name: p};
      for (final n in names) {
        expect(pieces[n], isNotNull, reason: n);
        expect(pieces[n]!.mesh.triangleCount, 2);
        expect(pieces[n]!.glass, isFalse);
        expect(stock.pieces.any((p) => p.name == n), isFalse);
      }
      // The back window's lifts with the hatch.
      expect(pieces['sticker.rear']!.mover, 'hatch');
      expect(m.triangleCount, stock.triangleCount + 8);
      // Each shows its own tile, and only its picture's part of it.
      void shows(String name, Tex t, Decal art) {
        final uv = pieces[name]!.mesh.uvs;
        for (var v = 0; v < uv.length ~/ 2; v++) {
          final x = uv[v * 2] * pageTexels, y = uv[v * 2 + 1] * pageTexels;
          expect(x, inInclusiveRange(t.x, t.x + art.w), reason: name);
          expect(y, inInclusiveRange(t.y, t.y + art.h), reason: name);
        }
      }

      shows('sticker.banner', Atlas.banner, m.livery.bannerArt!);
      shows('sticker.rear', Atlas.rearSticker, m.livery.rearArt!);
      shows('sticker.window.left', Atlas.windowSticker, m.livery.windowArt!);
      // Their tiles are painted; nothing else changes.
      expect(_diff(plain, m.page!, Atlas.banner), greaterThan(100));
      expect(_diff(plain, m.page!, Atlas.rearSticker), greaterThan(100));
      expect(_diff(plain, m.page!, Atlas.windowSticker), greaterThan(50));
      expect(
        _diffElsewhere(plain, m.page!, const [
          Atlas.banner,
          Atlas.rearSticker,
          Atlas.windowSticker,
        ]),
        0,
      );
      // The owner's words are on the banner.
      final a = _page(const {'banner': 'text'}, texts: const {'banner': 'AB'});
      final b = _page(const {'banner': 'text'}, texts: const {'banner': 'XY'});
      expect(_diff(a, b, Atlas.banner), greaterThan(4));
    });

    test('the page\'s tiles do not overlap', () {
      const tiles = [
        Atlas.plate,
        Atlas.banner,
        Atlas.rearSticker,
        Atlas.windowSticker,
        Atlas.wheel,
        Atlas.tread,
        Atlas.carpet,
        Atlas.headliner,
        Atlas.doorCard,
        Atlas.dash,
        Atlas.aero,
        Atlas.rivet,
        Atlas.glowTube,
        Atlas.glowFade,
        Atlas.accent,
        Atlas.tread8,
        Atlas.bar,
        Atlas.heat,
        ...Atlas.free,
        ..._paintRegions,
      ];
      final swatches = [Atlas.trim, Atlas.mirror, Atlas.chrome, Atlas.caliper];
      final all = [...tiles, ...swatches];
      for (var i = 0; i < all.length; i++) {
        for (var j = i + 1; j < all.length; j++) {
          final a = all[i], b = all[j];
          final apart =
              a.x + a.w <= b.x ||
              b.x + b.w <= a.x ||
              a.y + a.h <= b.y ||
              b.y + b.h <= a.y;
          expect(apart, isTrue, reason: '$i $j');
        }
      }
    });
  });

  group('plates', () {
    test('each style is its own colours; the text is typed on it', () {
      final seen = <int>{};
      for (final p in PlateStyle.values) {
        final a = _page({'plate': p.name});
        final b = _page({'plate': p.name}, texts: const {'plate': '12-34'});
        expect(_diff(a, b, Atlas.plate), inInclusiveRange(8, 90));
        expect(_diffElsewhere(a, b, const [Atlas.plate]), 0);
        // (The plate's middle left: its paper.)
        final x = Atlas.plate.x.toInt() + 28, y = Atlas.plate.y.toInt() + 13;
        seen.add(a[y * pageTexels + x] & 0xFFF0F0F0);
      }
      expect(seen.length, greaterThanOrEqualTo(4));
      // A blank plate has no ink.
      final blank = _page(const {}, texts: const {'plate': ''});
      expect(_diff(plain, blank, Atlas.plate), greaterThan(20));
    });

    test('front and rear show the same plate; the front one comes off', () {
      final m = sharedCarModel(_car(const {}));
      final front = m.pieces.firstWhere((p) => p.name == 'plate.front');
      final rear = m.pieces.firstWhere((p) => p.name == 'plate.rear');
      for (final p in [front, rear]) {
        for (var v = 0; v < 4; v++) {
          final x = p.mesh.uvs[v * 2] * pageTexels;
          final y = p.mesh.uvs[v * 2 + 1] * pageTexels;
          expect(x, inInclusiveRange(Atlas.plate.x, Atlas.plate.x + 32));
          expect(y, inInclusiveRange(Atlas.plate.y, Atlas.plate.y + 16));
        }
      }
      final off = sharedCarModel(_car(const {'plateFront': 'none'}));
      expect(off.pieces.any((p) => p.name == 'plate.front'), isFalse);
      expect(off.pieces.any((p) => p.name == 'plate.rear'), isTrue);
      expect(off.triangleCount, m.triangleCount - 2);
      expect((off.gameData['livery']! as Map)['plate'], {
        'style': 'white',
        'text': '58-21',
        'front': false,
      });
    });
  });

  group('wear and dirt', () {
    test('showroom and clean leave the paint alone', () {
      final page = _page(const {'wear': 'showroom', 'dirt': 'clean'});
      expect(page, plain);
    });

    test('each level paints only the body\'s paint, and not evenly', () {
      /// The changed texels of the right side's top and bottom thirds.
      (int, int) split(Uint32List page) {
        const t = Atlas.sideR;
        return (
          _diff(plain, page, Tex(t.x, t.y, t.w, 24)),
          _diff(plain, page, Tex(t.x, t.y + 48, t.w, 24)),
        );
      }

      // (A barn find is the one wear that is all over the car, its
      // wheels and small paint tiles too: paint_mods_test.dart.)
      for (final w in Wear.values.skip(1)) {
        if (w == Wear.barnFind) continue;
        final page = _page({'wear': w.name});
        final n = _paintRegions.fold(0, (n, t) => n + _diff(plain, page, t));
        expect(n, greaterThan(60), reason: w.name);
        // (Well under the whole paint: wear has its places.)
        expect(n, lessThan(9000), reason: w.name);
        expect(_diffElsewhere(plain, page), 0, reason: w.name);
      }
      for (final d in Dirt.values.skip(1)) {
        final page = _page({'dirt': d.name});
        expect(_diffElsewhere(plain, page), 0, reason: d.name);
        final (high, low) = split(page);
        expect(low, greaterThan(high * 3), reason: d.name);
        expect(low, greaterThan(800), reason: d.name);
      }
      // Rust gathers at the rear arch and the sill, not on the door's
      // middle.
      final rusty = _page(const {'wear': 'rusty'});
      Tex at(double s, double h, int w, int hh) {
        final (x, y) = f.texel(PanelFace.sideR, s, h);
        return Tex(x - w / 2, y - hh / 2, w.toDouble(), hh.toDouble());
      }

      expect(_diff(plain, rusty, at(2.885, 0.6, 30, 8)), greaterThan(25));
      expect(_diff(plain, rusty, at(1.45, 0.62, 30, 8)), 0);
      // Mud is thrown up behind the wheels; the roof stays clean.
      final muddy = _page(const {'dirt': 'muddy'});
      expect(_diff(plain, muddy, Atlas.top), 0);
      expect(
        _diff(plain, muddy, at(1.05, 0.32, 16, 8)),
        greaterThan(_diff(plain, muddy, at(1.75, 0.6, 16, 8))),
      );
      // A primer door is one door: the left.
      final primer = _page(const {'wear': 'primerDoor'});
      expect(_diff(plain, primer, Atlas.sideL), greaterThan(1200));
      expect(_diff(plain, primer, Atlas.sideR), lessThan(200));
    });

    test('dirt goes over stickers; they go over the livery', () {
      final sticker = _page(const {
        'livery': 'checker',
        'stickerDoor': 'rowTurbo',
      });
      final checker = _page(const {'livery': 'checker'});
      final (x, y) = f.texel(PanelFace.sideL, 1.2, 0.335);
      final t = Tex(x - 8, y - 3, 16, 6);
      expect(_diff(sticker, checker, t), greaterThan(60));
      final dirty = _page(const {
        'livery': 'checker',
        'stickerDoor': 'rowTurbo',
        'dirt': 'muddy',
      });
      expect(_diff(sticker, dirty, t), greaterThan(20));
    });
  });

  group('budget, game data, shuffle', () {
    test('a fully dressed car is the stock car and eight triangles', () {
      final stock = sharedCarModel(_car(const {})).triangleCount;
      final all = sharedCarModel(
        _car(const {
          'livery': 'heritage',
          'number': 'roundel',
          'stickerDoor': 'rowTurbo',
          'stickerQuarter': 'star',
          'stickerBonnet': 'bolt',
          'banner': 'shopGreen',
          'stickerRear': 'bearYellow',
          'stickerWindow': 'die',
          'wear': 'rusty',
          'dirt': 'muddy',
        }),
      );
      expect(all.triangleCount, stock + 8);
      expect(all.triangleCount, lessThan(3000));
      expect(all.pageSize, pageTexels);
      expect(all.page!.length, pageTexels * pageTexels);
    });

    test('the game data says what the car wears', () {
      final m = sharedCarModel(
        _car(
          const {
            'livery': 'rallySplit',
            'number': 'panel',
            'plate': 'yellow',
            'wear': 'scratched',
            'dirt': 'dusty',
          },
          colors: const {'livery1': 0xFF1E8C8A},
          texts: const {'number': '86', 'plate': '86-11'},
        ),
      );
      final data = jsonDecode(jsonEncode(m.gameData['livery'])) as Map;
      expect(data['livery'], 'rallySplit');
      expect(data['colors'], hasLength(3));
      expect(data['colors'][0], 0xFF1E8C8A);
      expect(data['number'], '86');
      expect(data['plate'], {
        'style': 'yellow',
        'text': '86-11',
        'front': true,
      });
      expect(data['wear'], 'scratched');
      expect(data['dirt'], 'dusty');
      final none = sharedCarModel(_car(const {})).gameData['livery']! as Map;
      expect(none['number'], isNull);
      expect(none['colors'], isEmpty);
    });

    test('the same design builds the same page', () {
      final parts = {
        'livery': 'fadeBack',
        'wear': 'rusty',
        'dirt': 'muddy',
        'stickerQuarter': 'stackTurbo',
      };
      expect(_page(parts), _page(parts));
    });

    test('a shuffle is valid, the same for a seed, and often plain', () {
      var plainOnes = 0, numbers = <String>{}, liveries = <String>{};
      for (var seed = 0; seed < 60; seed++) {
        final d = CarKit.shuffle(CarKit.start, 'livery', seed);
        expect(CarKit.validate(d), isEmpty, reason: '$seed');
        expect(d, CarKit.shuffle(CarKit.start, 'livery', seed));
        // (Only the livery's area.)
        expect(d.parts['bumperF'], CarKit.start.parts['bumperF']);
        expect(d.colors['paint'], CarKit.start.colors['paint']);
        if (d.parts['livery'] == 'none') plainOnes++;
        liveries.add(d.parts['livery']!);
        numbers.add(d.texts['number']!);
        expect(d.texts['plate'], matches(RegExp(r'^\d\d-\d\d$')));
      }
      expect(plainOnes, inInclusiveRange(20, 45));
      expect(liveries.length, greaterThan(8));
      expect(numbers.length, greaterThan(20));
      final whole = CarKit.shuffle(CarKit.start, null, 4);
      expect(CarKit.validate(whole), isEmpty);
      expect(whole.texts.keys, containsAll(['plate', 'number', 'banner']));
    });
  });
}
