// Inventory icons of worn things (master list step 4; EXPORTS.md, "Equip
// set"): every item an equip set lists (each garment and accessory) has
// its icon beside its piece, named after it, listed on its line of
// equip.json with its size and bytes, at the icon size, the thing filling
// it and nothing cut off. On every body and size, with a jacket and a
// thing in every accessory slot; and a game pack's equip set carries them.
// Things that state their own view are seen from it; shorts leave no bits
// of knee.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/src/game_pack/equip_set.dart';
import 'package:character_creator/src/game_pack/game_pack.dart';
import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/icons.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/worn_icon_saver.dart';
import 'package:character_creator/src/worn_icons.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

import 'inventory_icon_test.dart' show checkIcon;

/// Every body at small, its own and big size, and two with every slider
/// at its end (as character_kit's equip tests have them).
List<(String, CharacterDesign)> _bases() => [
  for (final base in facetBaseDesigns)
    for (final (size, p) in const [
      ('small', Proportions(height: 0.88, build: 0.88)),
      ('default', Proportions()),
      ('big', Proportions(height: 1.1, build: 1.15)),
    ])
      ('${base.body} $size', base.copyWith(proportions: p)),
  (
    'lean extreme',
    keiDesign.copyWith(
      proportions: const Proportions(
        height: Proportions.max,
        head: Proportions.min,
        legs: Proportions.max,
        shoulders: Proportions.max,
        build: Proportions.min,
      ),
      tweaks: const BodyTweaks(
        torsoWidth: 1,
        torsoLength: 1,
        hips: -1,
        armWidth: -1,
        armLength: 1,
        hands: 1,
        legWidth: -1,
        feet: 1,
        neckLength: 1,
        neckWidth: -1,
      ),
    ),
  ),
  (
    'kid extreme',
    boDesign.copyWith(
      proportions: const Proportions(
        height: Proportions.min,
        head: Proportions.max,
        legs: Proportions.min,
        shoulders: Proportions.min,
        build: Proportions.max,
      ),
      tweaks: const BodyTweaks(
        torsoWidth: -1,
        torsoLength: -1,
        hips: 1,
        armWidth: 1,
        armLength: -1,
        hands: -1,
        legWidth: 1,
        feet: -1,
        neckLength: -1,
        neckWidth: 1,
      ),
    ),
  ),
];

/// [d] with a jacket over its top and the first thing that fits in every
/// accessory slot that makes a piece.
CharacterDesign _dressed(CharacterDesign d) {
  var out = d;
  final jacket = FacetParts.fitting(
    PartSlot.top,
    d.body,
  ).whereType<TopPart>().where((t) => t.isOuter && !t.isClear).firstOrNull;
  if (jacket != null) {
    // (Its own top may be one that cannot go under a jacket: then the
    // first top that can.)
    final under = [
      d.top,
      for (final t in FacetParts.fitting(PartSlot.top, d.body))
        if (t is TopPart && !t.isOuter) t.id,
    ];
    for (final top in under) {
      final w = out.copyWith(top: top, outer: jacket.id, outerOpen: true);
      if (w.validate().isEmpty) {
        out = w;
        break;
      }
    }
  }
  for (final slot in pieceAccessorySlots) {
    for (final a in FacetParts.fitting(slot, d.body)) {
      if (a.id == necklacesPartId) continue;
      final w = out.copyWith(accessories: {...out.accessories, slot: a.id});
      if (w.validate().isNotEmpty) continue;
      out = w;
      break;
    }
  }
  return out.copyWith(name: 'Dressed');
}

/// Checks [files] (an equip set's) has an icon for every item it lists.
Future<void> _checkIcons(Map<String, Uint8List> files, String why) async {
  final index = jsonDecode(utf8.decode(files[equipSetFile]!)) as Map;
  expect(index['iconSize'], inventoryIconSize, reason: why);
  final items = (index['items']! as List).cast<Map>();
  expect(items, isNotEmpty, reason: why);
  for (final item in items) {
    final what = '${item['id']} ($why)';
    final icon = item['icon'] as Map?;
    expect(icon, isNotNull, reason: '$what: listed');
    expect(icon!['file'], wornIconFile(item['id'] as String), reason: what);
    final png = files[icon['file']];
    expect(png, isNotNull, reason: '$what: in the set');
    expect(icon['bytes'], png!.length, reason: what);
    expect(icon['size'], inventoryIconSize, reason: what);
    await checkIcon(what, png, minFill: 0.75);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final render = GraphicsSafety.stage(FacetLook.ps1);

  for (final (name, d) in _bases()) {
    test('every item of an equip set has its icon: $name', () async {
      final set = exportEquipSet(d, outfits: [_dressed(d)]);
      final files = await addWornIcons(set.files, render);
      final index = jsonDecode(utf8.decode(files[equipSetFile]!)) as Map;
      final slots = {
        for (final i in (index['items']! as List).cast<Map>()) i['slot'],
      };
      // (The outfit's jacket and accessories are in it, not only clothes.)
      expect(slots, containsAll([pieceTop, pieceBottoms, pieceFeet, 'head']));
      await _checkIcons(files, name);
    }, timeout: const Timeout(Duration(minutes: 10)));
  }

  // (A ring with a face, its swirl plate: seen face on, not edge on from
  // the side of its finger, where it is a thin bar.)
  for (final base in facetBaseDesigns) {
    test('a ring\'s icon shows its face: ${base.body}', () async {
      final d = base.copyWith(
        accessories: {...base.accessories, PartSlot.hands: 'ring_swirl'},
      );
      final files = await addWornIcons(exportEquipSet(d).files, render);
      final index = jsonDecode(utf8.decode(files[equipSetFile]!)) as Map;
      final ring = (index['items']! as List).cast<Map>().firstWhere(
        (i) => i['part'] == 'ring_swirl',
      );
      final png = files[(ring['icon']! as Map)['file']]!;
      final codec = await ui.instantiateImageCodec(png);
      final img = (await codec.getNextFrame()).image;
      final px = (await img.toByteData())!;
      final n = img.width * img.height;
      img.dispose();
      var shown = 0;
      for (var i = 0; i < n; i++) {
        if (px.getUint8(i * 4 + 3) > 0) shown++;
      }
      expect(shown / n, greaterThan(0.45), reason: '${base.body}: face on');
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  // (Things whose face their slot's angle misses state their own:
  // equip.json lists it on the item, and its icon is seen from there.)
  for (final (slot, id) in const [
    (PartSlot.head, 'clip_claw'),
    (PartSlot.head, 'band_printed'),
    (PartSlot.hands, 'ring_chunky'),
  ]) {
    test('$id\'s icon is seen from its own view', () async {
      final base = facetBaseDesigns.first;
      final d = base.copyWith(accessories: {...base.accessories, slot: id});
      final set = exportEquipSet(d);
      final files = await addWornIcons(set.files, render);
      final index = jsonDecode(utf8.decode(files[equipSetFile]!)) as Map;
      final item = (index['items']! as List).cast<Map>().firstWhere(
        (i) => i['part'] == id,
      );
      final part = FacetParts.find(slot, id)! as AccessoryPart;
      final own = part.iconView!;
      expect(item['iconView'], {'yaw': own.yaw, 'pitch': own.pitch});
      expect(item['iconBothSides'], part.iconBothSides ? true : isNull);
      final skin = await bareSkinColours(
        files[(index['body']! as Map)['file']]!,
      );
      final png = await wornIconPng(
        files[item['file']]!,
        slot.name,
        render,
        skin: skin,
        view: own,
        bothSides: part.iconBothSides,
      );
      expect(files[(item['icon']! as Map)['file']], png);
      await checkIcon(id, png, minFill: 0.75);
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  // (Shorts over bare knees: the leg's skin, shaded a step darker or
  // lighter by the hem, is left out too, not left as slivers.)
  for (final base in facetBaseDesigns) {
    test('shorts\' icons have no bits of knee: ${base.body}', () async {
      final d = base.copyWith(bottom: 'shorts_skater_baggy');
      if (d.validate().isNotEmpty) return;
      final files = await addWornIcons(exportEquipSet(d).files, render);
      final index = jsonDecode(utf8.decode(files[equipSetFile]!)) as Map;
      final item = (index['items']! as List).cast<Map>().firstWhere(
        (i) => i['slot'] == pieceBottoms,
      );
      final png = files[(item['icon']! as Map)['file']]!;
      expect(await iconBits(png), 1, reason: '${base.body}: one piece');
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  test('a game pack\'s equip set carries the icons', () async {
    final tmp = await Directory.systemTemp.createTemp('worn_icons');
    addTearDown(() => tmp.delete(recursive: true));
    final juno = (
      name: 'Juno',
      kind: 'character',
      design: Uint8List.fromList(characterBytes(junoDesign)),
    );
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Icon pack',
      things: const [],
      equipSets: [juno],
      look: FacetLook.ps1,
      buildEquip: (j) async => withWornIcons(j, equipSetJob(j)),
    );
    expect(r.failed, isEmpty);
    final dir = Directory('${tmp.path}/Icon pack/equip/Juno equip');
    final files = <String, Uint8List>{
      for (final f in dir.listSync(recursive: true).whereType<File>())
        f.path.substring(dir.path.length + 1).replaceAll('\\', '/'): f
            .readAsBytesSync(),
    };
    await _checkIcons(files, 'game pack');
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('the Save page\'s icons are those of what it wears', () async {
    final icons = await wornIconsOf(
      junoDesign,
      FacetLook.ps1,
      make: (j) async => withWornIcons(j, equipSetJob(j)),
    );
    expect({
      for (final (slot, _, _) in icons) slot,
    }, containsAll([pieceTop, pieceBottoms, pieceFeet]));
    for (final (slot, label, png) in icons) {
      await checkIcon('$slot/$label', png, minFill: 0.75);
    }
    expect(wornIconName('Juno', 'Bucket hat'), 'Juno: Bucket hat');
  }, timeout: const Timeout(Duration(minutes: 10)));
}

/// How many bits (shown pixels joined side or corner) [png] has.
Future<int> iconBits(Uint8List png) async {
  final codec = await ui.instantiateImageCodec(png);
  final img = (await codec.getNextFrame()).image;
  final px = (await img.toByteData())!;
  final w = img.width, h = img.height;
  img.dispose();
  final seen = List<bool>.filled(w * h, false);
  var bits = 0;
  for (var i = 0; i < w * h; i++) {
    if (seen[i] || px.getUint8(i * 4 + 3) == 0) continue;
    bits++;
    seen[i] = true;
    final todo = [i];
    while (todo.isNotEmpty) {
      final j = todo.removeLast();
      final x = j % w, y = j ~/ w;
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          final nx = x + dx, ny = y + dy;
          if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
          final k = ny * w + nx;
          if (seen[k] || px.getUint8(k * 4 + 3) == 0) continue;
          seen[k] = true;
          todo.add(k);
        }
      }
    }
  }
  return bits;
}
