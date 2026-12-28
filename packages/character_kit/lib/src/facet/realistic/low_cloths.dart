// The creator's own painted cloths for trousers: pictures on the
// template (`LowPanels`), any of them for any pair, in any colour. A
// garment names the one it is made of (`LowPart.picture`); a design's
// `pictures` may name another, [LowCloths.plain] for the garment's paint
// without a picture, or hold a picture of the owner's own.
import 'low_cloth_cargo.g.dart';
import 'low_cloth_jeans_black.g.dart';
import 'low_cloth_jeans_dark.g.dart';
import 'low_cloth_jeans_light.g.dart';
import 'low_cloth_jeans_mid.g.dart';
import 'low_cloth_leather.g.dart';
import 'low_cloth_track.g.dart';

abstract final class LowCloths {
  /// The garment's own paint, whatever picture it comes in.
  static const plain = 'plain';

  static const _all = {
    'jeans_dark': ('Dark denim', lowClothJeansDark),
    'jeans_mid': ('Faded denim', lowClothJeansMid),
    'jeans_light': ('Worn light denim', lowClothJeansLight),
    'jeans_black': ('Smooth denim', lowClothJeansBlack),
    'cargo': ('Cargo twill', lowClothCargo),
    'track': ('Track nylon, striped', lowClothTrack),
    'leather': ('Leather', lowClothLeather),
  };

  /// Their names, and what a creator calls each.
  static Map<String, String> get names => {
    for (final e in _all.entries) e.key: e.value.$1,
  };

  /// Whether [value] (of a design's `pictures`) is a picture of its own.
  static bool isOwn(String? value) =>
      value != null && value != plain && !_all.containsKey(value);

  /// The packed picture [value] stands for (null: none).
  static String? of(String? value) =>
      value == plain ? null : _all[value]?.$2 ?? value;
}
