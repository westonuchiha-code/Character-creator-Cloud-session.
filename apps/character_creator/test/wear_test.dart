import 'package:character_creator/src/catalog.dart';
import 'package:character_creator/src/catalog_wear.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/tabs.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

import 'every_option_walk.dart' show printOf;

void main() {
  test('every colour a part takes has a name', () {
    for (final slot in PartSlot.values) {
      for (final p in FacetParts.inSlot(slot)) {
        for (final ch in p.channels) {
          final name = channelLabel(ch);
          expect(name, isNot(ch), reason: '${p.id}: $ch');
          expect(name[0], name[0].toUpperCase());
        }
      }
    }
    expect(wearChannelLabel('hatBand2'), 'Hat band 2');
  });

  test('every extra and jewel can be worn', () {
    for (final base in facetBaseDesigns) {
      for (final slot in [...shuffledWear, ...shuffledJewels]) {
        for (final p in FacetParts.fitting(slot, base.body)) {
          if (p.id == necklacesPartId) continue;
          final d = wearing(base, slot, p.id);
          expect(d.validate(), isEmpty, reason: '${base.name} ${p.id}');
          expect(d.accessories[slot], p.id);
          expect(wearing(d, slot, null).accessories[slot], isNull);
        }
      }
    }
  });

  test('a set and your own necklaces take turns at the neck', () {
    final own = withNecklaces(
      wearing(junoDesign, PartSlot.neck, 'neck_peace'),
      [
        const Necklace(),
        const Necklace(chain: NecklaceChain.rope, pendant: 'peace'),
      ],
    );
    expect(own.accessories[PartSlot.neck], isNull);
    expect(own.validate(), isEmpty);
    expect(necklaceName(own.necklaces[1]), 'Rope chain, Peace sign');
    final set = wearing(own, PartSlot.neck, 'neck_dog_tags');
    expect(set.necklaces, isEmpty);
    expect(set.validate(), isEmpty);
    expect(
      neckSets(junoDesign).map((p) => p.id),
      isNot(contains(necklacesPartId)),
    );
  });

  test('a part\'s colours reset, and go across the outfit', () {
    final hat = FacetParts.find(PartSlot.head, 'hat_bucket_soft')!;
    var d = wearing(junoDesign, PartSlot.head, hat.id);
    d = withColorway(d, hat.colorways.first);
    expect(colourwayOf(d, hat), hat.colorways.first);
    expect(hasOwnColours(d, hat), isTrue);
    final (main, _) = mainColours(d, hat);
    final all = copyColoursAcross(d, hat);
    expect(all.validate(), isEmpty);
    expect(all.colors[ColorChannel.top], main);
    expect(all.colors[ColorChannel.bottom], main);
    expect(all.colors[ColorChannel.skin], d.colors[ColorChannel.skin]);
    expect(all.colors[ColorChannel.hair], d.colors[ColorChannel.hair]);
    expect(colourwayOf(all, hat), hat.colorways.first);
    final back = resetColours(d, hat);
    expect(hasOwnColours(back, hat), isFalse);
    expect(back.validate(), isEmpty);
    final mask = FacetParts.find(PartSlot.face, 'mask_face_pleated')!;
    expect(partChannelLabel(mask, ColorChannel.frame), 'Cloth');
  });

  test('glasses and masks split the face parts between them', () {
    final face = FacetParts.inSlot(PartSlot.face);
    expect(face.where(isMask), isNotEmpty);
    expect(face.where((p) => !isMask(p)), isNotEmpty);
  });

  test('shuffling the extras keeps the clothes', () {
    var worn = 0;
    for (var seed = 1; seed <= 20; seed++) {
      final d = shuffle(keiDesign, Shuffle.extras, seed);
      expect(d.validate(), isEmpty, reason: '$seed');
      expect(d.top, keiDesign.top);
      expect(d.hair, keiDesign.hair);
      worn += d.accessories.length;
    }
    expect(worn, greaterThan(10));
  });

  test('shuffling the jewels keeps hats and clothes', () {
    final start = wearing(keiDesign, PartSlot.head, 'hat_bucket_soft');
    final slots = <PartSlot>{};
    for (var seed = 1; seed <= 30; seed++) {
      final d = shuffle(start, Shuffle.jewels, seed);
      expect(d.validate(), isEmpty, reason: '$seed');
      expect(d.top, start.top);
      expect(d.accessories[PartSlot.head], 'hat_bucket_soft');
      slots.addAll(d.accessories.keys);
      expect(d.accessories[PartSlot.locks], isNull);
    }
    // (On hair that takes them, hair jewels come up too.)
    final locs = start.copyWith(hair: 'locsLong');
    expect([
      for (var seed = 1; seed <= 30; seed++)
        ?shuffle(locs, Shuffle.jewels, seed).accessories[PartSlot.locks],
    ], isNotEmpty);
    expect(
      slots,
      containsAll([PartSlot.ears, PartSlot.wrists, PartSlot.hands]),
    );
  });

  test('no hair style has trim colours of its own: its bows, clips and '
      'bands are accessories now', () {
    final hairs = FacetParts.inSlot(PartSlot.hair);
    expect(
      hairs.where((h) => h.channels.contains(ColorChannel.jewel)),
      isEmpty,
    );
  });

  test('locs, box braids and twists take hair jewels, and every one is in '
      'the exported file', () {
    final takes = [
      for (final h in FacetParts.inSlot(PartSlot.hair))
        if (takesHairJewels(junoDesign.copyWith(hair: h.id))) h.id,
    ];
    expect(takes, [
      'locsLong',
      'locsShort',
      'locsGoddess',
      'locsHighTop',
      'boxBraids',
      'twistsFade',
      'twistsSpiky',
    ]);
    int file(CharacterDesign d) =>
        printOf(exportFacetGlb(FacetModel.build(d.toSpec())));
    for (final id in takes) {
      final bare = repair(junoDesign.copyWith(hair: id));
      final seen = {file(bare)};
      for (final j in FacetParts.inSlot(PartSlot.locks)) {
        final d = wearing(bare, PartSlot.locks, j.id);
        expect(d.validate(), isEmpty, reason: '${j.id} on $id');
        expect(seen.add(file(d)), isTrue, reason: '${j.id} on $id');
      }
    }
  });

  test('the Extras and Jewels categories are in the bar, once', () {
    expect(categories.where((c) => c.id == 'extras'), hasLength(1));
    expect(categories.where((c) => c.id == 'jewels'), hasLength(1));
    expect(categories.map((c) => c.id).toSet(), hasLength(categories.length));
  });

  test('prints go only where the top shows them', () {
    final tee = repair(junoDesign.copyWith(top: 'tee_boxy_oversized'));
    expect(topTakesAllOver(tee.top), isTrue);
    expect(topTakesTreatment(tee.top), isTrue);
    expect(topTakesSleevePrint(tee.top), isFalse);
    expect(topTakesSleevePrint('tee_long_pocket'), isTrue);
    expect(topTakesSleevePrint('knit_crewneck_chunky'), isTrue);
    expect(topTakesAllOver('jersey_hockey'), isFalse);
    for (final id in frontPrintsFor(tee)) {
      expect(printGroups.map((g) => g.$1), contains(printGroup(id)));
    }
    expect(printGroup(chestPrints.first.id), 'small');
    expect(allOverIds.where(isKnitPattern), isNotEmpty);
    expect(treatmentLabel(Treatment.tieDye), 'Tie-dye');
  });

  test('a word goes on the chest in letters there are', () {
    final tee = repair(junoDesign.copyWith(top: 'tee_boxy_oversized'));
    final d = withWord(tee, 'river ~rats');
    expect(wordOf(d.print), 'RIVER RATS');
    expect(d.validate(), isEmpty);
    expect(d.toSpec, returnsNormally);
    expect(withWord(d, '  ').print, isNull);
    expect(wordOf('grin_skull'), isNull);
  });

  test('a jacket goes over any top, zipped over a bulky one', () {
    for (final base in facetBaseDesigns) {
      for (final top in partsFor(base, PartSlot.top)) {
        final d = repair(base.withoutOuter.copyWith(top: top.id));
        for (final j in outerwearFor(d)) {
          final worn = withJacket(d, j.id);
          expect(worn.validate(), isEmpty, reason: '${top.id} ${j.id}');
          expect(worn.top, top.id);
          // (A see-through jacket is fine open over anything: the top
          // is whole under it either way.)
          if (!topGoesUnderOpen(d) && !j.isClear) {
            expect(worn.outerOpen, isFalse);
          }
          if (j.isClear) expect(topGoesUnderOpen(worn), isTrue);
        }
      }
    }
    expect(withJacket(junoDesign, null).outer, isNull);
  });

  test('shuffled prints can be built, and keep the clothes', () {
    for (final base in facetBaseDesigns) {
      for (final top in partsFor(base, PartSlot.top)) {
        final start = repair(base.copyWith(top: top.id));
        for (var seed = 1; seed <= 6; seed++) {
          final d = shuffle(start, Shuffle.prints, seed);
          expect(d.validate(), isEmpty, reason: '${top.id} $seed');
          expect(d.top, start.top);
          expect(d.toSpec, returnsNormally);
        }
      }
    }
  });

  test('the accessories listed as looking like their first colourway do, '
      'and no others', () async {
    final f = ModelFactory(inline: true);
    int h(Iterable<int> xs) {
      var a = 0x811C9DC5;
      for (final x in xs) {
        a = ((a ^ x) * 0x01000193) & 0xFFFFFFFF;
      }
      return a;
    }

    String pages(FacetModel m) =>
        '${h(m.bodyPage)} ${m.gearPage == null ? 0 : h(m.gearPage!)}';
    final same = <String>{};
    for (final slot in [
      ...shuffledWear,
      ...shuffledJewels,
      PartSlot.back,
      PartSlot.waist,
    ]) {
      for (final p in partsFor(junoDesign, slot)) {
        if (p.colorways.isEmpty) continue;
        final worn = wearing(junoDesign, slot, p.id);
        final own = await f.build(worn, FacetLook.ps1);
        final first = await f.build(
          withColorway(worn, p.colorways.first),
          FacetLook.ps1,
        );
        if (pages(own) == pages(first)) same.add(p.id);
      }
    }
    expect(same, ownLooksLikeFirstColourway);
  });

  test('the Finish row is offered only where the finish shows', () {
    final none = <String>{};
    for (final (slot, key) in [
      (PartSlot.top, 'top'),
      (PartSlot.bottom, 'bottom'),
      (PartSlot.shoes, 'shoes'),
    ]) {
      for (final part in FacetParts.inSlot(slot)) {
        if (!wardrobeParts.contains(part) &&
            part.defaultFinish == FabricFinish.painted) {
          continue;
        }
        final base = [
          junoDesign,
          keiDesign,
          boDesign,
        ].firstWhere((b) => partsFor(b, slot).contains(part));
        final d = switch (slot) {
          PartSlot.top => base.copyWith(top: part.id),
          PartSlot.bottom => base.copyWith(bottom: part.id),
          _ => base.copyWith(shoes: part.id),
        };
        final looks = {
          for (final f in FabricFinish.values)
            FacetModel.build(d.copyWith(finishes: {key: f}).toSpec()).bodyPage
                .join(','),
        };
        if (looks.length == 1) none.add(part.id);
      }
    }
    expect(none, paintedOnly);
  });

  test('the Jacket page offers a Finish row where the jacket\'s shows', () {
    for (final j in FacetParts.inSlot(PartSlot.top)) {
      if (j is! TopPart || !j.isOuter || j.isClear || j.overTop) continue;
      final base = [
        junoDesign,
        keiDesign,
        boDesign,
      ].firstWhere((b) => outerwearFor(b).contains(j));
      final d = withJacket(base.copyWith(top: 'tee_long_pocket'), j.id);
      final looks = {
        for (final f in FabricFinish.values)
          FacetModel.build(d.copyWith(finishes: {'outer': f}).toSpec()).bodyPage
              .join(','),
      };
      expect(hasFinish(j), looks.length > 1, reason: j.id);
    }
  });

  test('armour in glass and back to metal', () {
    final base = facetBaseDesigns.first.copyWith(top: 'tee_long_pocket');
    final cobalt = clearTint('glass.cobalt')!;
    for (final steel in armourGlassOf.keys) {
      // (Worn as a jacket where it can be, and as the top itself.)
      for (final top in [false, true]) {
        if (!top && !FacetParts.top(steel)!.isOuter) continue;
        final why = '$steel ${top ? 'top' : 'jacket'}';
        final worn = top ? withTop(base, steel) : withJacket(base, steel);
        expect(armourInGlassOf(worn, top: top), steel, reason: why);
        final glass = withArmourGlass(worn, cobalt, top: top);
        expect(top ? glass.top : glass.outer, armourGlassOf[steel]);
        expect(wearsGlassArmour(glass, top: top), isTrue, reason: why);
        expect(glass.clearAt(CharacterDesign.outerClear), cobalt);
        expect(glass.validate(), isEmpty, reason: why);
        expect(top ? glass.outer : glass.top, top ? worn.outer : worn.top);
        final back = withArmourGlass(glass, null, top: top);
        expect(back.outer, worn.outer, reason: why);
        expect(back.top, worn.top, reason: why);
        expect(back.clearAt(CharacterDesign.outerClear), isNull);
      }
    }
    expect(glassTints, isNotEmpty);
    expect(glassTints.every((t) => t.kind == ClearKind.glass), isTrue);
  });
}
