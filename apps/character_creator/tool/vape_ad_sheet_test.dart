// Fake advertisement posters for the vape wands and their juice
// cartridges (review/vape_ads/): made-up brands, each in one of the
// poster maker's ad layouts with the Weapon Creator's wands as the
// product. MODE=<brand id> makes one, MODE=all every one and a sheet.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/portraits.dart';
import 'package:character_creator/src/posters/poster_design.dart';
import 'package:character_creator/src/posters/poster_render.dart';
import 'package:character_creator/src/posters/poster_shoot.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = '../../review/vape_ads';
final _mode = Platform.environment['MODE'] ?? 'all';

CharacterDesign _who(String ref) => [
  ...facetBaseDesigns,
  ...castDesigns,
].firstWhere((d) => d.name == ref, orElse: () => junoDesign);

final _sources = PosterSources(
  character: _who,
  car: (_) => CarKit.presets.first,
);

/// A wand of [type] in [colourway] with its cartridge glass [glass]
/// (the Glass choice's index; null: as made).
WeaponDesign _wand(String type, String colourway, {int? glass}) {
  final d = WeaponDesign(type, colourway);
  return glass == null
      ? d
      : WeaponDesign(type, colourway, '', const {}, {
          'cart.glass': glass.toDouble(),
        });
}

/// The brands, by id.
final ads = <String, PosterDesign>{
  // A loud ray-gun wand on a candy splash: the Y2K soda-can ad.
  'zappo': PosterDesign(
    layout: PosterLayout.adSplash,
    theme: 'pink',
    title: 'Zappo',
    kana: 'ザッポ',
    tagline: 'Blast off flavor',
    year: 'New',
    lines: const [
      'Atomic Apple',
      'Laser Lime',
      'Ion Grape',
      'Rocket Pop',
      'Cartridges sold separately. Adults 18+ only.',
    ],
    products: [_wand('rayGun', 'candy')],
    cast: const [],
  ),
  // Late-night luxury: a gold pen, black and gold, someone blowing a
  // cloud behind the counter.
  'velvetHaze': PosterDesign(
    layout: PosterLayout.adStudio,
    theme: 'noir',
    lettering: 'dialog',
    title: 'Velvet Haze',
    kana: 'ベルベット・ヘイズ',
    tagline: 'Smooth after midnight',
    year: 'Gold Series',
    lines: const [
      'Black Cherry Reserve',
      'Refill cartridges in three reserve blends. Adults 18+ only.',
    ],
    products: [_wand('steelPen', 'gold', glass: 4)],
    cast: const [PosterCast('Midnight', 'standVape')],
  ),
  // Cold, clean tech: one clear box in three shells, a flavour each.
  'polarCircuit': PosterDesign(
    layout: PosterLayout.adStudio,
    theme: 'ice',
    title: 'Polar Circuit',
    kana: 'ポーラー・サーキット',
    tagline: 'Cold. Clean. Connected.',
    year: 'Y2K Ready',
    lines: const [
      'Glacier Mint',
      'Polar Berry',
      'Arctic Melon',
      'Clear-shell box mod with a live battery display.',
    ],
    products: [
      _wand('clearBox', 'steel', glass: 0),
      _wand('clearBox', 'ocean', glass: 7),
      _wand('clearBox', 'pearl', glass: 8),
    ],
    cast: const [],
  ),
  // The juice cartridges: four pens, one per flavour, each cartridge in
  // its own coloured glass.
  'fruitwave': PosterDesign(
    layout: PosterLayout.adStudio,
    theme: 'orangeBlue',
    lettering: 'comic',
    title: 'Fruitwave Carts',
    kana: 'フルーツウェーブ',
    tagline: 'Catch the flavor wave',
    year: '4 New Carts',
    lines: const [
      'Grape Rush',
      'Kiwi Splash',
      'Blue Razz',
      'Tango Mango',
      'Fits every slim pen. Cartridges sold separately. Adults 18+ only.',
    ],
    products: [
      _wand('steelPen', 'pearl', glass: 7),
      _wand('steelPen', 'pearl', glass: 8),
      _wand('steelPen', 'pearl', glass: 9),
      _wand('steelPen', 'pearl', glass: 10),
    ],
    cast: const [],
  ),
  // Bubble tea you puff: the boba cup on a pastel milk splash.
  'tapiocaCloud': PosterDesign(
    layout: PosterLayout.adSplash,
    theme: 'pastel',
    lettering: 'handwriting',
    title: 'Tapioca Cloud',
    kana: 'タピオカ・クラウド',
    tagline: 'Bubble tea you can puff',
    year: '¥980',
    lines: const [
      'Taro Milk',
      'Mango Pearl',
      'Brown Sugar',
      'Matcha Latte',
      'Straw mouthpiece included. Adults 18+ only.',
    ],
    products: [_wand('bobaCup', 'candy')],
    cast: const [],
  ),
  // Heavy metal: the skull box on a toxic lime splash.
  'boneyard': PosterDesign(
    layout: PosterLayout.adSplash,
    theme: 'lime',
    lettering: 'blackletter',
    title: 'Boneyard',
    kana: 'ボーンヤード',
    tagline: 'Flavor to die for',
    year: 'Rest in Peach',
    lines: const [
      'Grave Grape',
      'Crypt Cola',
      'Bone Dry Lime',
      'Rest in Peach',
      'Skull cartridge sold separately. Adults 18+ only.',
    ],
    products: [_wand('skullBox', 'gunmetal')],
    cast: const [],
  ),
};

Future<void> _save(ui.Image img, String name) async {
  Directory(_out).createSync(recursive: true);
  File('$_out/$name').writeAsBytesSync(await pngOf(img));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final models = PosterModels(inline: true);

  test('vape ads: $_mode', () async {
    final ids = _mode == 'all' ? ads.keys.toList() : [_mode];
    for (final id in ids) {
      final img = await renderPoster(ads[id]!, _sources, models, inline: true);
      await _save(img, '$id.png');
      img.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
