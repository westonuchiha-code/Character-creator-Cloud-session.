import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/portraits.dart' show pngOf;
import 'package:character_creator/src/posters/poster_ads.dart'
    show flavourColor;
import 'package:character_creator/src/posters/poster_design.dart';
import 'package:character_creator/src/posters/poster_page.dart';
import 'package:character_creator/src/posters/poster_presets.dart';
import 'package:character_creator/src/posters/poster_render.dart';
import 'package:character_creator/src/posters/poster_shoot.dart';
import 'package:character_creator/src/posters/poster_spell.dart';
import 'package:character_creator/src/posters/poster_type.dart';
import 'package:character_creator/src/theme.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:room_kit/room_kit.dart' show foodLookNames, foodObjects;

CharacterDesign _who(String ref) =>
    facetBaseDesigns.firstWhere((d) => d.name == ref, orElse: () => junoDesign);

CarDesign _car(String ref) => CarKit.presets.firstWhere(
  (d) => d.body == ref,
  orElse: () => CarKit.presets.first,
);

final _sources = PosterSources(
  character: _who,
  car: _car,
  otherCars: CarKit.presets,
);

/// [d] with every cast slot its layout has filled with [who].
PosterDesign _cast(PosterDesign d, String who) {
  final x = withLayout(d.copyWith(cast: const []), d.layout);
  return x.copyWith(cast: [for (final c in x.cast) PosterCast(who, c.pose)]);
}

/// How many different colours [img] has (sampled).
Future<int> _colours(ui.Image img) async {
  final px = (await img.toByteData())!;
  final seen = <int>{};
  for (var i = 0; i < px.lengthInBytes; i += 4 * 37) {
    seen.add(px.getUint32(i));
  }
  return seen.length;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final models = PosterModels(inline: true);

  test('kana is spelt from typed romaji', () {
    expect(toKatakana('Keika'), 'ケイカ');
    expect(toKatakana('sakura'), 'サクラ');
    expect(toKatakana('tokyo'), 'トキョ');
    expect(toKatakana('kitto'), 'キット');
    expect(toKatakana('shin'), 'シン');
    expect(toKatakana('ケイカ'), 'ケイカ');
    expect(const PosterDesign(title: 'Keika').shownKana, 'ケイカ');
    expect(const PosterDesign(title: 'Keika', kana: 'けいか').shownKana, 'けいか');
  });

  test('a design keeps everything through JSON', () {
    const d = PosterDesign(
      layout: PosterLayout.kraftGig,
      theme: 'green',
      title: 'Keika',
      kana: 'ケイカ',
      year: '1997',
      tagline: 'Live',
      lines: ['One', 'Two'],
      cast: [PosterCast('Kei', 'mic')],
      car: 'roadster',
      backdrop: 'arcade',
      look: 'vhs',
      seed: 7,
      themeCar: false,
    );
    final e = PosterDesign.fromJson(d.toJson());
    expect(e.toJson(), d.toJson());
    expect(PosterDesign.fromJson(null).layout, PosterLayout.bikeTitle);
  });

  test('an ad keeps its products and lettering through JSON', () {
    const d = PosterDesign(
      layout: PosterLayout.adStudio,
      lettering: 'comic',
      spell: 'fire',
      products: [WeaponDesign('twinSlot', 'candy'), WeaponDesign('pebble')],
      cast: [PosterCast(PosterCast.nobody, 'standVape')],
    );
    final e = PosterDesign.fromJson(d.toJson());
    expect(e.toJson(), d.toJson());
    expect(e.shownProducts.length, 2);
    expect(e.cast.single.isNobody, isTrue);
    // (A layout with no products shows none; an ad with none picked
    // shows the first wand.)
    expect(e.copyWith(layout: PosterLayout.bikeTitle).shownProducts, isEmpty);
    expect(
      const PosterDesign(layout: PosterLayout.adSplash).shownProducts.single,
      posterDefaultProduct,
    );
  });

  test('an ad starts with nobody on it, and flavours have colours', () {
    final d = withLayout(const PosterDesign(cast: []), PosterLayout.adStudio);
    expect(d.cast.single.isNobody, isTrue);
    expect(flavourColor('Laser Lime'), flavourColor('lime'));
    expect(flavourColor('Black Cherry Reserve'), flavourColor('cherry'));
    expect(flavourColor('Grape Rush'), isNot(flavourColor('Laser Lime')));
    expect(flavourColor('Adults 18+ only'), isNull);
  });

  // Every vape wand stands as a product in both ad layouts, with or
  // without someone vaping it.
  test('every vape wand is drawn in every ad layout', () async {
    final wands = [
      for (final t in weaponTypes)
        if (t.kind == WeaponKind.vape) WeaponDesign(t.id),
    ];
    for (final w in wands) {
      final cut = await shootProduct(
        w,
        FacetLook.ps1,
        const ShotView(0.4, -0.1),
        size: 160,
      );
      expect(cut.image.width, greaterThan(10), reason: w.type);
      expect(cut.marks['tip'], isNotNull, reason: '${w.type}: its mouthpiece');
      cut.image.dispose();
    }
    for (final l in PosterLayout.values.where((l) => l.products > 0)) {
      final base = PosterDesign(
        layout: l,
        title: 'Zappo',
        cast: const [PosterCast(PosterCast.nobody, 'standVape')],
      );
      final one = await renderPoster(
        base,
        _sources,
        models,
        width: 120,
        inline: true,
      );
      final all = await renderPoster(
        base.copyWith(products: wands.reversed.take(l.products).toList()),
        _sources,
        models,
        width: 120,
        inline: true,
      );
      expect(await _colours(all), greaterThan(20), reason: l.name);
      expect(
        (await all.toByteData())!.buffer.asUint8List(),
        isNot(equals((await one.toByteData())!.buffer.asUint8List())),
        reason: '${l.name}: the products picked are drawn',
      );
      one.dispose();
      all.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  // Every spell is shot (its cast and its impact drawn), and shows in
  // every ad layout; the inhale / exhale ad shows one person twice.
  test('every spell is drawn in every ad layout', () async {
    expect(posterSpell(''), isNull);
    for (final s in posterSpells) {
      final shot = (await shootSpell(s.id, size: 128))!;
      expect(shot.cast.image.width, greaterThan(8), reason: s.id);
      expect(shot.impact.image.width, greaterThan(8), reason: s.id);
      shot.dispose();
    }
    final breath = withLayout(const PosterDesign(), PosterLayout.adBreath);
    expect(breath.cast.length, 1, reason: 'one Who: shown twice');
    for (final l in PosterLayout.values.where((l) => l.products > 0)) {
      final base = PosterDesign(
        layout: l,
        title: 'Hexhale',
        cast: const [PosterCast('Juno', 'standVape')],
      );
      final plain = await renderPoster(
        base,
        _sources,
        models,
        width: 120,
        inline: true,
      );
      final bytes = (await plain.toByteData())!.buffer.asUint8List();
      plain.dispose();
      for (final id in ['fire', 'dark']) {
        final img = await renderPoster(
          base.copyWith(spell: id),
          _sources,
          models,
          width: 120,
          inline: true,
        );
        expect(
          (await img.toByteData())!.buffer.asUint8List(),
          isNot(equals(bytes)),
          reason: '${l.name}: the $id spell is drawn',
        );
        img.dispose();
      }
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  // The ready-made ads (12 wand ads, 11 food ads): each keeps through
  // JSON, shows a product or a dish and only names people the poster
  // maker offers.
  test('the ready-made ads are all there', () {
    expect(posterPresets.length, 23);
    expect({for (final p in posterPresets) p.$1}.length, 23);
    final who = {
      for (final d in [...facetBaseDesigns, ...castDesigns]) d.name,
    };
    for (final (name, d) in posterPresets) {
      // (Wand options left at their default are dropped on reading.)
      final once = PosterDesign.fromJson(d.toJson());
      expect(PosterDesign.fromJson(once.toJson()).toJson(), once.toJson());
      expect(once.shownProducts.length, d.shownProducts.length);
      expect(once.shownDishes, d.shownDishes, reason: name);
      expect(d.layout.products + d.layout.dishes, greaterThan(0), reason: name);
      for (final c in d.cast) {
        expect(who.contains(c.ref), isTrue, reason: '$name: ${c.ref}');
      }
    }
  });

  test('a food ad keeps its dishes through JSON', () {
    const d = PosterDesign(
      layout: PosterLayout.foodSet,
      dishes: [
        PosterDish('fdBurger', look: 3),
        PosterDish('fdDrink', look: 1, colourway: 'pink'),
      ],
      cast: [],
    );
    final e = PosterDesign.fromJson(d.toJson());
    expect(e.toJson(), d.toJson());
    expect(e.shownDishes, d.dishes);
    expect(e.copyWith(layout: PosterLayout.adSplash).shownDishes, isEmpty);
    expect(
      const PosterDesign(layout: PosterLayout.foodBurst).shownDishes.single,
      posterDefaultDish,
    );
    // (Every food model, in every look, is on offer.)
    final choices = posterDishChoices();
    for (final t in foodObjects) {
      expect(
        choices.where((c) => c.$2.object == t.id).length,
        math.max(1, foodLookNames[t.id]!.length),
        reason: t.id,
      );
    }
  });

  // Every food model in every look is shot, and the food layouts draw the
  // dish and the drink picked.
  test('every food model is drawn in every food layout', () async {
    for (final (name, dish) in posterDishChoices()) {
      final cut = await shootDish(
        dish,
        FacetLook.ps1,
        const ShotView(0.35, -0.6),
        size: 140,
      );
      expect(cut.image.width, greaterThan(10), reason: name);
      expect(cut.marks['top'], isNotNull, reason: name);
      cut.image.dispose();
    }
    for (final l in PosterLayout.values.where((l) => l.dishes > 0)) {
      final base = PosterDesign(
        layout: l,
        title: 'Hot Dog',
        kana: 'ホットドッグ',
        year: '¥250',
        lines: const ['ドリンクセット ¥400'],
        cast: const [],
      );
      Future<Uint8List> px(PosterDesign d) async {
        final img = await renderPoster(
          d,
          _sources,
          models,
          width: 120,
          inline: true,
        );
        final b = (await img.toByteData())!.buffer.asUint8List();
        expect(await _colours(img), greaterThan(20), reason: l.name);
        img.dispose();
        return b;
      }

      final one = await px(base);
      final dog = await px(
        base.copyWith(dishes: const [PosterDish('fdBurger', look: 3)]),
      );
      final set = await px(
        base.copyWith(
          dishes: const [
            PosterDish('fdBurger', look: 3),
            PosterDish('fdDrink', look: 2),
          ],
        ),
      );
      expect(dog, isNot(equals(one)), reason: '${l.name}: the dish picked');
      expect(set, isNot(equals(dog)), reason: '${l.name}: the drink drawn');
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  // The food ads' Japanese is all in the fonts (Dialog has every kana and
  // the yen sign; the layouts fall back to it), and none of their kana
  // is one the fonts draw so it reads as another (ゲ, ル).
  test('the food ads letter only kana the fonts draw well', () {
    final dialog = PosterFonts.dialog;
    for (final d in foodAds.values) {
      for (final s in [d.kana, d.year, ...d.lines]) {
        for (final r in s.runes) {
          if (r == 0x20) continue;
          expect(dialog.has(r), isTrue, reason: '${d.title}: "$s"');
        }
        expect(s.contains(RegExp('[ゲル]')), isFalse, reason: d.title);
      }
      expect(d.kana, isNotEmpty, reason: d.title);
      expect(d.year.startsWith('¥'), isTrue, reason: '${d.title}: a price');
    }
  });

  test('switching layout puts its cast in its own poses', () {
    final d = withLayout(const PosterDesign(), PosterLayout.paintedDuo);
    expect(d.cast.length, 2);
    expect(d.cast.first.ref, 'Juno');
    final s = withLayout(d, PosterLayout.skateMag);
    expect(s.cast.length, 1, reason: 'the rider');
  });

  // Every layout with every body (slim, lean, kid): it renders, shows
  // something, and the characters are on it.
  for (final l in PosterLayout.values) {
    test('${l.name}: renders with every body', () async {
      final base = const PosterDesign(title: 'Keika').copyWith(layout: l);
      final empty = await renderPoster(
        base.copyWith(cast: const []),
        _sources,
        models,
        width: 120,
        inline: true,
      );
      final emptyPx = (await empty.toByteData())!.buffer.asUint8List();
      for (final who in ['Juno', 'Kei', 'Bo']) {
        final img = await renderPoster(
          _cast(base, who),
          _sources,
          models,
          width: 120,
          inline: true,
        );
        expect((img.width, img.height), (120, 180));
        expect(await _colours(img), greaterThan(20), reason: '$who: not blank');
        final px = (await img.toByteData())!.buffer.asUint8List();
        if (l.cast > 0 || l.ride) {
          expect(px, isNot(equals(emptyPx)), reason: '$who is on it');
        }
        img.dispose();
      }
      empty.dispose();
    }, timeout: const Timeout(Duration(minutes: 3)));
  }

  // Every car body in each layout that shows a car.
  test('every modelled car body is drawn, in every car layout', () async {
    for (final body in modelledBodies.keys) {
      final cut = await shootCar(
        models,
        _car(body),
        FacetLook.ps1,
        const ShotView(1.45, -0.82),
        size: 200,
      );
      expect(cut.image.width, greaterThan(40), reason: body);
      expect(cut.image.height, greaterThan(20), reason: body);
      cut.image.dispose();
      for (final l in PosterLayout.values.where((l) => l.car)) {
        final d = PosterDesign(layout: l, car: body, cast: const []);
        final img = await renderPoster(
          d,
          _sources,
          models,
          width: 90,
          inline: true,
        );
        expect(await _colours(img), greaterThan(10), reason: '$body ${l.name}');
        img.dispose();
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  // Only typed words are drawn.
  test('nothing is lettered that was not typed', () async {
    for (final l in PosterLayout.values) {
      // Nothing typed: no lettering at all.
      typeLog = [];
      final none = await renderPoster(
        _cast(PosterDesign(layout: l), 'Juno'),
        _sources,
        models,
        width: 90,
        inline: true,
      );
      none.dispose();
      expect(typeLog, isEmpty, reason: '${l.name}: drew ${typeLog!.toSet()}');
      // Everything typed: only those words (any case; the kana spelt from
      // the title).
      const typed = PosterDesign(
        title: 'Moon Rally',
        year: '1998',
        tagline: 'Tonight',
        lines: ['North Hall', 'Doors Nine'],
      );
      typeLog = [];
      final d = _cast(typed.copyWith(layout: l), 'Kei');
      final img = await renderPoster(
        d,
        _sources,
        models,
        width: 90,
        inline: true,
      );
      img.dispose();
      final words = [
        d.title,
        d.shownKana,
        d.year,
        d.tagline,
        ...d.lines,
      ].map((s) => s.toUpperCase()).toList();
      for (final s in typeLog!) {
        // (Typed lines may share a line, three spaces apart.)
        for (final part in s.toUpperCase().split('   ')) {
          final u = part.trim();
          if (u.isEmpty) continue;
          expect(
            words.any((w) => w.contains(u)),
            isTrue,
            reason: '${l.name} drew "$s"',
          );
        }
      }
      if (l != PosterLayout.paintedDuo) {
        expect(typeLog, isNotEmpty, reason: '${l.name} shows its title');
      } else {
        expect(typeLog, isEmpty, reason: 'the painted duo has no words');
      }
    }
    typeLog = null;
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('a poster is saved to the Locker as a picture', () async {
    final dir = await Directory.systemTemp.createTemp('posters');
    try {
      final locker = AssetLocker.atDirectory('test', dir);
      if (!locker.ready) await locker.connect();
      final d = withLayout(
        const PosterDesign(title: 'Keika'),
        PosterLayout.bikeTitle,
      ).copyWith(cast: const [PosterCast('Juno', 'walk')]);
      final img = await renderPoster(
        d,
        _sources,
        models,
        width: 200,
        inline: true,
      );
      expect(img.height, 300, reason: 'portrait, 2:3');
      final png = await pngOf(img);
      img.dispose();
      final info = await savePoster(locker, d, png);
      expect(info.type, AssetType.picture);
      expect(info.name, 'Keika');
      final all = await locker.list(type: AssetType.picture);
      expect(all.map((a) => a.id), contains(info.id));
      final back = await locker.read(info);
      expect(back, png);
      expect(PosterDesign.fromJson(info.extra['poster']).title, 'Keika');
    } finally {
      await dir.delete(recursive: true);
    }
  });

  // The page fits a desktop window, a phone and the Retroid.
  for (final size in const [Size(1280, 800), Size(400, 820), Size(450, 390)]) {
    testWidgets('the page lays out at $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: Cc.theme(),
          home: PosterPage(current: junoDesign, preview: false),
        ),
      );
      await t.pump();
      expect(t.takeException(), isNull);
      expect(find.text('Poster maker'), findsOneWidget);
      // Step to every layout: each lays out its own controls.
      for (var i = 0; i < PosterLayout.values.length; i++) {
        await t.tap(find.byTooltip('Next').first);
        await t.pump();
        expect(t.takeException(), isNull);
      }
    });
  }
}
