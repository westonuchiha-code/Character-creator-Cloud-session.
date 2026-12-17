// The ready-made ads (Poster maker, "Ready-made"): made-up brands selling
// the Weapon Creator's vape wands, first as vapes (their juice
// cartridges), then as magic wands (breathe the magic in, blow it out as
// a spell). Each is a plain poster design, so any of them can be pulled
// up, changed and saved again.
import 'package:character_kit/facet.dart';

import 'poster_design.dart';

/// A wand of [type] in [colourway], its cartridge glass [glass] (the
/// Glass choice's index) and its picture [decal] (null: as made).
WeaponDesign adWand(String type, String colourway, {int? glass, int? decal}) =>
    WeaponDesign(type, colourway, '', const {}, {
      if (glass != null) 'cart.glass': glass.toDouble(),
      if (decal != null) 'cart.decal': decal.toDouble(),
    });

/// The vape ads, by id.
final vapeAds = <String, PosterDesign>{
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
    products: [adWand('rayGun', 'candy')],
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
    products: [adWand('steelPen', 'gold', glass: 4)],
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
      adWand('clearBox', 'steel', glass: 0),
      adWand('clearBox', 'ocean', glass: 7),
      adWand('clearBox', 'pearl', glass: 8),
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
      adWand('steelPen', 'pearl', glass: 7),
      adWand('steelPen', 'pearl', glass: 8),
      adWand('steelPen', 'pearl', glass: 9),
      adWand('steelPen', 'pearl', glass: 10),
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
    products: [adWand('bobaCup', 'candy')],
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
    products: [adWand('skullBox', 'gunmetal')],
    cast: const [],
  ),
};

/// The magic-wand ads, by id.
final magicAds = <String, PosterDesign>{
  // A fire spell blown across a night sky: the battle-poster ad.
  'dragonDraw': PosterDesign(
    layout: PosterLayout.adSpell,
    theme: 'noir',
    lettering: 'comic',
    spell: 'fire',
    title: 'Dragon Draw',
    kana: 'ドラゴン・ドロー',
    tagline: 'Inhale the ember. Exhale the dragon.',
    year: 'New',
    lines: const [
      'Fire Breath',
      'Flame cartridge included. Spell power varies by caster.',
    ],
    products: [adWand('axeWand', 'gunmetal', glass: 4, decal: 4)],
    cast: const [PosterCast('Redline', 'standVape')],
  ),
  // Breathe in the storm, breathe out the bolt: the two-panel ad.
  'voltPuff': PosterDesign(
    layout: PosterLayout.adBreath,
    theme: 'blue',
    lettering: 'arcade',
    spell: 'lightning',
    title: 'Volt Puff',
    kana: 'ボルト・パフ',
    tagline: 'Charged to the last puff',
    year: '1000 Volts',
    lines: const [
      'Inhale the storm',
      'Exhale the bolt',
      'Thunder cartridge included. Keep away from metal roofs.',
    ],
    products: [adWand('rayGun', 'candy', glass: 5)],
    cast: const [PosterCast('Volt', 'drawVape')],
  ),
  // Dark magic, gothic letters.
  'hexhale': PosterDesign(
    layout: PosterLayout.adSpell,
    theme: 'pink',
    lettering: 'blackletter',
    spell: 'dark',
    title: 'Hexhale',
    kana: 'ヘクスヘイル',
    tagline: 'Every breath a curse',
    year: 'Limited',
    lines: const [
      'Shadow Hex',
      'Not for use on party members. Curses wear off after battle.',
    ],
    products: [adWand('skullBox', 'gunmetal')],
    cast: const [PosterCast('Midnight', 'standVape')],
  ),
  // The ice wand on its own, a frost burst behind it: the splash ad.
  'frostbite': PosterDesign(
    layout: PosterLayout.adSplash,
    theme: 'ice',
    lettering: 'comic',
    spell: 'ice',
    title: 'Frostbite',
    kana: 'フロストバイト',
    tagline: 'Breathe out the blizzard',
    year: 'Sub Zero',
    lines: const [
      'Ice Shard',
      'Glacier Mint',
      'Snow Veil',
      'Frost Nova',
      'Four ice spells in every cartridge.',
    ],
    products: [adWand('clearBox', 'ocean', glass: 9)],
    cast: const [],
  ),
  // One wand for every element: the studio ad, someone casting behind.
  'manaMist': PosterDesign(
    layout: PosterLayout.adStudio,
    theme: 'gold',
    lettering: 'dialog',
    spell: 'water',
    title: 'Mana Mist',
    kana: 'マナ・ミスト',
    tagline: 'Four elements. One breath.',
    year: '4 Spells',
    lines: const [
      'Fire',
      'Frost',
      'Storm',
      'Tide',
      'One wand, four spell cartridges. Refill at any inn.',
    ],
    products: [
      adWand('steelPen', 'gold', glass: 4),
      adWand('steelPen', 'gold', glass: 0),
      adWand('steelPen', 'gold', glass: 5),
      adWand('steelPen', 'gold', glass: 2),
    ],
    cast: const [PosterCast('Crystal', 'standVape')],
  ),
  // Holy light, breathed in and out: the two-panel ad in pastels.
  'haloPuff': PosterDesign(
    layout: PosterLayout.adBreath,
    theme: 'pastel',
    lettering: 'handwriting',
    spell: 'holy',
    title: 'Halo Puff',
    kana: 'ハロー・パフ',
    tagline: 'Breathe like an angel',
    year: '¥1200',
    lines: const [
      'Breathe in the light',
      'Breathe out a blessing',
      'Halo ring sold separately.',
    ],
    products: [adWand('pebble', 'pearl', glass: 0, decal: 2)],
    cast: const [PosterCast('Cream', 'drawVape')],
  ),
};

/// Every ready-made ad: its name and design.
List<(String, PosterDesign)> get posterPresets => [
  for (final d in [...vapeAds.values, ...magicAds.values]) (d.title, d),
];
