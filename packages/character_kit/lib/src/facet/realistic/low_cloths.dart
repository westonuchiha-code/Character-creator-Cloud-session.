// The creator's own painted cloths for trousers (skirts, tops and
// shoes have their own lists): pictures on the template (`LowPanels`), any of them for any pair, in any colour. A
// garment names the one it is made of (`LowPart.picture`); a design's
// `pictures` may name another, [LowCloths.plain] for the garment's paint
// without a picture, [LowCloths.finer] for its finer one, or hold a
// picture of the owner's own.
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

  /// The garment's own paint in finer denim, for a pair that has one
  /// (`LowPart.hasFiner`; any other pair: its own paint). Painted on the
  /// figure as the plain one is, no picture on the template.
  static const finer = 'finer_denim';

  /// What a creator calls it.
  static const finerName = 'Finer denim';

  static const _all = {
    'jeans_dark': ('Dark denim', lowClothJeansDark),
    'jeans_mid': ('Faded denim', lowClothJeansMid),
    'jeans_light': ('Worn light denim', lowClothJeansLight),
    'jeans_black': ('Smooth denim', lowClothJeansBlack),
    'cargo': ('Cargo twill', lowClothCargo),
    'track': ('Track nylon, striped', lowClothTrack),
    'leather': ('Leather', lowClothLeather),
  };

  // Skirts' own, on `LowSkirtStrip`.
  static const _skirts = <String, (String, String)>{};

  // Tops' and jackets' own, on `LowTopStrip`.
  static const _tops = <String, (String, String)>{};

  /// Tops' names, and what a creator calls each.
  static Map<String, String> get tops => {
    for (final e in _tops.entries) e.key: e.value.$1,
  };

  // Shoes' and boots' own, on `LowShoeStrip`.
  static const _shoes = <String, (String, String)>{};

  /// Shoes' names, and what a creator calls each.
  static Map<String, String> get shoes => {
    for (final e in _shoes.entries) e.key: e.value.$1,
  };

  /// The key of a design's `pictures` a skirt's is under (trousers' is
  /// their slot's name): a character keeps one of each.
  static const skirt = 'skirt';

  /// Skirts' names, and what a creator calls each.
  static Map<String, String> get skirts => {
    for (final e in _skirts.entries) e.key: e.value.$1,
  };

  /// Trousers' names, and what a creator calls each.
  static Map<String, String> get names => {
    for (final e in _all.entries) e.key: e.value.$1,
  };

  /// Whether [value] (of a design's `pictures`) is a picture of its own.
  static bool isOwn(String? value) =>
      value != null &&
      value != plain &&
      value != finer &&
      !_all.containsKey(value) &&
      !_skirts.containsKey(value) &&
      !_tops.containsKey(value) &&
      !_shoes.containsKey(value);

  /// The packed picture [value] stands for (null: none).
  static String? of(String? value) => value == plain || value == finer
      ? null
      : _all[value]?.$2 ??
            _skirts[value]?.$2 ??
            _tops[value]?.$2 ??
            _shoes[value]?.$2 ??
            value;
}
