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
  // A loud twin-slot wand on a candy splash: the Y2K soda-can ad.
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
    products: [adWand('twinSlot', 'candy')],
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
    products: [adWand('clearBox', 'candy', glass: 5)],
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

/// The food ads, by id: restaurant posters for the Room Creator's food
/// (no restaurant names), the dish's name in katakana and in English, a
/// yen price, and on some a set with a drink (the first line).
final foodAds = <String, PosterDesign>{
  // The burger-shop poster: a cheeseburger with a paper-cup drink set.
  'cheeseBurger': const PosterDesign(
    layout: PosterLayout.foodBurst,
    theme: 'ketchup',
    title: 'Cheese Burger',
    kana: 'チーズバーガー',
    tagline: 'Melty and juicy',
    year: '¥390',
    lines: ['ドリンクセット ¥590', 'Prices include tax'],
    dishes: [PosterDish('fdBurger'), PosterDish('fdDrink', look: 2)],
    cast: [],
  ),
  // A hot dog and a drink, teal and coral.
  'hotDog': const PosterDesign(
    layout: PosterLayout.foodBurst,
    theme: 'tealCoral',
    title: 'Hot Dog',
    kana: 'ホットドッグ',
    tagline: 'Snap into it',
    year: '¥250',
    lines: ['ドリンクセット ¥400'],
    dishes: [PosterDish('fdBurger', look: 3), PosterDish('fdDrink', look: 2)],
    cast: [],
  ),
  // Fried chicken and fries with a beer, at night.
  'friedChicken': const PosterDesign(
    layout: PosterLayout.foodBurst,
    theme: 'indigo',
    title: 'Fried Chicken',
    kana: 'フライドチキン',
    tagline: 'Hot and crispy',
    year: '¥480',
    lines: ['ドリンクセット ¥780'],
    dishes: [PosterDish('fdFries', look: 1), PosterDish('fdDrink')],
    cast: [],
  ),
  // A tempura bowl that comes with miso soup.
  'tendon': const PosterDesign(
    layout: PosterLayout.foodBurst,
    theme: 'orangeBlue',
    title: 'Tendon',
    kana: 'テンドン',
    tagline: 'Tempura rice bowl',
    year: '¥890',
    lines: ['Miso soup included'],
    dishes: [PosterDish('fdDonburi', look: 1), PosterDish('fdMiso')],
    cast: [],
  ),
  // The premium burger: its kana brushed down the side.
  'baconEggBurger': const PosterDesign(
    layout: PosterLayout.foodTate,
    theme: 'gold',
    lettering: 'arcade',
    title: 'Bacon Egg Burger',
    kana: 'ベーコンエッグバーガー',
    tagline: 'Premium',
    year: '¥480',
    lines: ['For a limited time'],
    dishes: [PosterDish('fdBurger', look: 1)],
    cast: [],
  ),
  // Late-night ramen, steam rising off the bowl.
  'ramen': const PosterDesign(
    layout: PosterLayout.foodTate,
    theme: 'indigo',
    title: 'Ramen',
    kana: 'ラーメン',
    tagline: 'Rich pork broth',
    year: '¥750',
    lines: ['Extra egg ¥100', 'Open until 2 AM'],
    dishes: [PosterDish('fdNoodles')],
    cast: [],
  ),
  // Curry hamburg with an iced-coffee set, black and gold.
  'curryHamburg': const PosterDesign(
    layout: PosterLayout.foodTate,
    theme: 'noir',
    title: 'Curry Hamburg',
    kana: 'カレーハンバーグ',
    tagline: 'Slow-cooked curry',
    year: '¥1,080',
    lines: ['ドリンクセット +¥200', 'With rice and salad'],
    dishes: [PosterDish('fdHamburg', look: 4), PosterDish('fdDrink', look: 1)],
    cast: [],
  ),
  // Cold soba on a bamboo tray for summer.
  'moriSoba': const PosterDesign(
    layout: PosterLayout.foodTate,
    theme: 'ice',
    title: 'Mori Soba',
    kana: 'モリソバ',
    tagline: 'Chilled noodles',
    year: '¥680',
    lines: ['Summer only'],
    dishes: [PosterDish('fdNoodles', look: 2)],
    cast: [],
  ),
  // The café morning set: cheese toast and iced coffee.
  'morningSet': const PosterDesign(
    layout: PosterLayout.foodSet,
    theme: 'redWhite',
    title: 'Cheese Toast',
    kana: 'チーズトースト',
    tagline: 'Morning set',
    year: '¥550',
    lines: ['ドリンクつき', 'Served 7 to 11 AM', 'Boiled egg included'],
    dishes: [PosterDish('fdToast'), PosterDish('fdDrink', look: 1)],
    cast: [],
  ),
  // The family-restaurant hamburg with a drink.
  'eggHamburg': const PosterDesign(
    layout: PosterLayout.foodSet,
    theme: 'tealCoral',
    title: 'Egg Hamburg',
    kana: 'エッグハンバーグ',
    tagline: 'Family favorite',
    year: '¥980',
    lines: ['ドリンクセット +¥200', 'Rice and salad included'],
    dishes: [
      PosterDish('fdHamburg', look: 1),
      PosterDish('fdDrink', look: 1, colourway: 'pink'),
    ],
    cast: [],
  ),
  // The tonkatsu set meal and a beer.
  'tonkatsu': const PosterDesign(
    layout: PosterLayout.foodSet,
    theme: 'matcha',
    lettering: 'comic',
    title: 'Tonkatsu Set',
    kana: 'トンカツ',
    tagline: 'Crispy pork cutlet',
    year: '¥1,200',
    lines: ['ドリンクセット +¥380', 'Free cabbage refills'],
    dishes: [PosterDish('fdSetTray'), PosterDish('fdDrink')],
    cast: [],
  ),
};

/// Every ready-made ad: its name and design.
List<(String, PosterDesign)> get posterPresets => [
  for (final d in [...vapeAds.values, ...magicAds.values, ...foodAds.values])
    (d.title, d),
];
