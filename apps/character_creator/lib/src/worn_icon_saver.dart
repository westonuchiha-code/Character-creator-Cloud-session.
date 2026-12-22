// "Make inventory icons" for a character (Save page): the inventory icon
// of each thing it wears (worn_icons.dart), as its equip set has them,
// saved to the Asset Locker's Pictures, the way a weapon's or an item's
// icon is.
import 'dart:convert';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:character_kit/facet.dart';

import 'game_pack/equip_set.dart';

/// The Locker name of the icon of [label] (a garment's) worn by
/// [character].
String wornIconName(String character, String label) {
  final who = character.trim();
  return who.isEmpty ? label : '$who: $label';
}

/// The worn things of [d] (its own outfit's equip set items) and their
/// icons, in [look]: (slot, label, PNG) each.
Future<List<(String, String, Uint8List)>> wornIconsOf(
  CharacterDesign d,
  FacetLook look, {
  Future<Map<String, Uint8List>> Function(EquipSetJob job) make =
      equipSetInBackground,
}) async {
  final files = await make((d.toJson(), const [], null, look.index, null));
  final index = jsonDecode(utf8.decode(files[equipSetFile]!)) as Map;
  return [
    for (final item in (index['items']! as List).cast<Map>())
      if (files[(item['icon'] as Map?)?['file']] case final png?)
        (item['slot']! as String, (item['id']! as String).split('/').last, png),
  ];
}

/// Saves the icon of each thing [d] wears to [locker]'s Pictures; how
/// many.
Future<int> saveWornIcons(
  AssetLocker locker,
  CharacterDesign d,
  FacetLook look,
) async {
  final icons = await wornIconsOf(d, look);
  for (final (slot, label, png) in icons) {
    await locker.save(
      type: AssetType.picture,
      name: wornIconName(d.name, label),
      bytes: png,
      extension: 'png',
      tags: ['worn', slot, 'character creator', 'icon'],
      thumbnail: png,
      extra: {'icon': 'worn', 'slot': slot, 'character': d.name},
    );
  }
  return icons.length;
}
