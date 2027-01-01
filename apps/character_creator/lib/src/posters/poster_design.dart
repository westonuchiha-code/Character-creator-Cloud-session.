// A poster's design: its layout, colour theme, the words typed for it,
// who is on it (characters and the pose each is held in), the car, the
// backdrop, a Locker picture and a film or signal look. Plain data, so it
// can be kept in the saved picture's details. Nothing here writes words:
// every word on a poster is one the user typed (the kana can be spelt out
// from the typed title).
import 'dart:ui' show Color;

import 'package:character_kit/facet.dart' show WeaponDesign;

/// The kinds of poster, each from one of the owner's reference photos.
enum PosterLayout {
  bikeTitle(
    'Big title over a vehicle',
    'A pale ground, a car seen from above, a figure walking up to it, '
        'a long skid line, the title stamped big with its kana.',
    cast: 1,
    car: true,
  ),
  filmTitle(
    'Film poster',
    'The title big across the top over one dramatic figure, a worn print.',
    cast: 1,
  ),
  photoCard(
    'Photo card',
    'A group photo on an off-white card, the title and year under it, a few '
        'small lines.',
    cast: 3,
  ),
  cityPop(
    'City-pop print',
    'A kana title band, thin rules and a framed dusk scene, a black frame.',
    cast: 1,
    car: true,
  ),
  carMag(
    'Car magazine',
    'A masthead, cars at angles over a sky with a speed burst, a big title.',
    car: true,
  ),
  bandPhoto(
    'Band photo',
    'A tall condensed title across the top, the band posed before a backdrop.',
    cast: 3,
  ),
  squarePhoto(
    'Square photo',
    'A square photo on a light ground, the title in bold under it.',
    cast: 3,
  ),
  gigFlyer(
    'Gig flyer',
    'Two panels: the art on the left, the nights and acts on the right.',
    cast: 1,
  ),
  burst(
    'Cut-out burst',
    'One figure cut out with a white edge before a radial line burst over '
        'a street, quote lines on top, the title on a colour bar.',
    cast: 1,
  ),
  paintedDuo(
    'Painted duo',
    'Two figures on a flat warm wall over a pale floor, painterly, a thin '
        'black frame, no words.',
    cast: 2,
  ),
  walkOut(
    'Walk-out',
    'Three figures walking out in front of a car, low sun and palms, a '
        'distressed stencil title band, names on top, a tagline.',
    cast: 3,
    car: true,
  ),
  skateMag(
    'Skate magazine',
    'A huge masthead, a skater mid-trick on a big ledge over a city and '
        'bridge, the issue number.',
    cast: 1,
    ride: true,
  ),
  kraftGig(
    'One-colour gig',
    'One ink on brown paper: a hand-lettered name, the performer, a badge '
        'and lines in boxes.',
    cast: 1,
  ),
  adSplash(
    'Ad: splash',
    'A product ad with a loud late-90s can-and-candy look: the product big '
        'on a tilt over a burst and a splash, the brand in fat outlined '
        'letters, flavours on pills, a starburst badge.',
    products: 1,
  ),
  adStudio(
    'Ad: studio',
    'A glossy magazine ad: one to four products standing on a shiny floor '
        'under a spotlight, a flavour under each, the brand spaced wide, '
        'and someone vaping behind them if you like.',
    cast: 1,
    optionalCast: true,
    products: 4,
  ),
  adSpell(
    'Ad: spell',
    'A magic-wand ad: someone draws on the wand and blows a spell across '
        'the page into where it lands, the brand loud over a night glow, the '
        'wand on a card.',
    cast: 1,
    products: 1,
  ),
  adBreath(
    'Ad: inhale / exhale',
    'Two panels: the magic breathed in through the wand, then blown out as '
        'a spell; the brand across the top, a caption on each panel.',
    cast: 1,
    products: 1,
  ),
  foodBurst(
    'Ad: dish on a burst',
    'A restaurant ad: the dish big over a sunburst, its English name loud '
        'across the top, its kana huge along the foot, the price on a '
        'starburst; with a drink picked, the set (first line) on a band '
        'with the drink beside it.',
    dishes: 2,
  ),
  foodTate(
    'Ad: dish, tall kana',
    'A restaurant ad on a traditional pattern: the kana brushed big down '
        'the right side, the dish big beside it (steam off a hot one), the '
        'price in a red seal, the English name and slogan along the foot.',
    dishes: 2,
  ),
  foodSet(
    'Ad: set meal',
    'A café or diner menu card: a header band with the kana and English '
        'name, the dish and the drink side by side on a checked cloth with a '
        'plus between them, the price on a tag, the lines in boxes.',
    dishes: 2,
  ),
  carBonnet(
    'Car: on the bonnet',
    'One person and one car on a flat colour: the car seen from the front '
        'and a little above, its driver sitting on the bonnet (leaning on '
        'the nose of a car that has none), the title small in a corner.',
    cast: 1,
    car: true,
  ),
  carScene(
    'Car: in a place',
    'The car parked in a place made in the Room Creator (the tin garage, '
        'the town street at night), lamps on, its driver leaning on it, '
        'the title big along the foot.',
    cast: 1,
    car: true,
  ),
  carType(
    'Car: big type',
    'The car at an angle with its driver leaning on the door, cut out '
        'with a white edge over the title stacked huge on a two-colour '
        'ground.',
    cast: 1,
    car: true,
  );

  const PosterLayout(
    this.label,
    this.about, {
    this.cast = 0,
    this.car = false,
    this.ride = false,
    this.products = 0,
    this.dishes = 0,
    this.optionalCast = false,
  });

  final String label, about;

  /// How many characters it shows (at most).
  final int cast;

  /// How many products (weapons: vape wands) it shows (at most).
  final int products;

  /// How many dishes (Room Creator food) it shows (at most): the dish,
  /// then a drink or side.
  final int dishes;

  /// Whether its cast may be nobody ([PosterCast.nobody]).
  final bool optionalCast;

  /// Whether it shows a car (car_kit) or a ride (ride_kit).
  final bool car, ride;

  static PosterLayout named(String? id) {
    for (final l in values) {
      if (l.name == id) return l;
    }
    return bikeTitle;
  }
}

/// A poster's colours. Each layout uses them its own way: the ground, the
/// title's ink, an accent (kana, bars, bursts), a bright colour for words
/// over a photo, the paint of the car, a dark and a paper colour.
class PosterTheme {
  const PosterTheme(
    this.id,
    this.label, {
    required this.top,
    required this.bottom,
    required this.ink,
    required this.accent,
    required this.pop,
    required this.paint,
    required this.deep,
    this.paper = const Color(0xFFF1EEE6),
  });

  final String id, label;

  /// The ground, top to bottom.
  final Color top, bottom;
  final Color ink, accent, pop, paint, deep, paper;
}

const posterThemes = <PosterTheme>[
  PosterTheme(
    'redWhite',
    'Red and white',
    top: Color(0xFFFCFDFA),
    bottom: Color(0xFFCDEBE2),
    ink: Color(0xFF141414),
    accent: Color(0xFFD9251D),
    pop: Color(0xFFF2C21B),
    paint: Color(0xFFC81D1B),
    deep: Color(0xFF15131A),
  ),
  PosterTheme(
    'orangeBlue',
    'Orange and blue',
    top: Color(0xFFFBFCFE),
    bottom: Color(0xFFC9DBF0),
    ink: Color(0xFF15357F),
    accent: Color(0xFFF2661A),
    pop: Color(0xFFFF9A2E),
    paint: Color(0xFFEE6A18),
    deep: Color(0xFF0C1733),
  ),
  PosterTheme(
    'blue',
    'Blue',
    top: Color(0xFFFAFCFF),
    bottom: Color(0xFFD2E2F4),
    ink: Color(0xFF0E1C44),
    accent: Color(0xFF1E6BE0),
    pop: Color(0xFF52C8F5),
    paint: Color(0xFF1C5ECC),
    deep: Color(0xFF0A1230),
  ),
  PosterTheme(
    'green',
    'Green',
    top: Color(0xFFFBFDF8),
    bottom: Color(0xFFDCEDD0),
    ink: Color(0xFF12301C),
    accent: Color(0xFF2E9C3A),
    pop: Color(0xFFC6E83A),
    paint: Color(0xFF2A8838),
    deep: Color(0xFF0B1C12),
  ),
  PosterTheme(
    'pink',
    'Pink and purple',
    top: Color(0xFFFFFBFC),
    bottom: Color(0xFFF1D6E8),
    ink: Color(0xFF2C1442),
    accent: Color(0xFFE43C8C),
    pop: Color(0xFFFFD23A),
    paint: Color(0xFFE0408A),
    deep: Color(0xFF1A0C28),
  ),
  PosterTheme(
    'gold',
    'Gold and brown',
    top: Color(0xFFFFFCF4),
    bottom: Color(0xFFEDE0C0),
    ink: Color(0xFF3A2210),
    accent: Color(0xFFE09A18),
    pop: Color(0xFFFFD04A),
    paint: Color(0xFFD8901A),
    deep: Color(0xFF1E140A),
  ),
  PosterTheme(
    'lime',
    'Lime and black',
    top: Color(0xFFF6FFE0),
    bottom: Color(0xFFD4F27A),
    ink: Color(0xFF0E120A),
    accent: Color(0xFF8CF01E),
    pop: Color(0xFFFFE81A),
    paint: Color(0xFF52C81A),
    deep: Color(0xFF0A0F06),
  ),
  PosterTheme(
    'ice',
    'Ice and violet',
    top: Color(0xFFF4FCFF),
    bottom: Color(0xFFBFE6F6),
    ink: Color(0xFF0C1E3A),
    accent: Color(0xFF38C8F0),
    pop: Color(0xFFB07CFF),
    paint: Color(0xFF2EA6D8),
    deep: Color(0xFF060C1E),
  ),
  PosterTheme(
    'inkPaper',
    'Ink on paper',
    top: Color(0xFFF6F4EE),
    bottom: Color(0xFFE4E1D8),
    ink: Color(0xFF141414),
    accent: Color(0xFF8A8A86),
    pop: Color(0xFF141414),
    paint: Color(0xFFF6F4EE),
    deep: Color(0xFFF6F4EE),
  ),
  PosterTheme(
    'noir',
    'Black and gold',
    top: Color(0xFF2A2420),
    bottom: Color(0xFF0C0A08),
    ink: Color(0xFFF2E6C8),
    accent: Color(0xFFD8B050),
    pop: Color(0xFFF6DC8A),
    paint: Color(0xFF8A1E2A),
    deep: Color(0xFF060504),
    paper: Color(0xFF1A1612),
  ),
  PosterTheme(
    'ketchup',
    'Ketchup and mustard',
    top: Color(0xFFFFF4D8),
    bottom: Color(0xFFFFD25A),
    ink: Color(0xFF2A0E08),
    accent: Color(0xFFD8241A),
    pop: Color(0xFFFFC21E),
    paint: Color(0xFFB81810),
    deep: Color(0xFF3A0C08),
    paper: Color(0xFFFFF6E2),
  ),
  PosterTheme(
    'tealCoral',
    'Teal and coral',
    top: Color(0xFFE6FAF6),
    bottom: Color(0xFF7ED8CC),
    ink: Color(0xFF06302E),
    accent: Color(0xFFFF6A4E),
    pop: Color(0xFFFFE07A),
    paint: Color(0xFF14A096),
    deep: Color(0xFF042624),
    paper: Color(0xFFFFF8EE),
  ),
  PosterTheme(
    'marigold',
    'Marigold and teal',
    top: Color(0xFFFFF3CF),
    bottom: Color(0xFFF6C445),
    ink: Color(0xFF2A1C08),
    accent: Color(0xFF0F6E78),
    pop: Color(0xFFE8442E),
    paint: Color(0xFFF2B01E),
    deep: Color(0xFF1E1608),
    paper: Color(0xFFFFF8E6),
  ),
  PosterTheme(
    'indigo',
    'Indigo and vermilion',
    top: Color(0xFF26306A),
    bottom: Color(0xFF0C1030),
    ink: Color(0xFFF6EEDC),
    accent: Color(0xFFE8452A),
    pop: Color(0xFFF2C14A),
    paint: Color(0xFF3A4CA8),
    deep: Color(0xFF070A1E),
    paper: Color(0xFFF4ECDA),
  ),
  PosterTheme(
    'matcha',
    'Matcha and plum',
    top: Color(0xFFF2F4DC),
    bottom: Color(0xFFB8CC7A),
    ink: Color(0xFF1E2A10),
    accent: Color(0xFF8A2A5A),
    pop: Color(0xFFF6D86A),
    paint: Color(0xFF5E8A2A),
    deep: Color(0xFF16200A),
    paper: Color(0xFFF8F4E4),
  ),
  PosterTheme(
    'pastel',
    'Pastel milk',
    top: Color(0xFFFFF8F2),
    bottom: Color(0xFFF6D8E6),
    ink: Color(0xFF4A2A3A),
    accent: Color(0xFFF08CB4),
    pop: Color(0xFF8ED8C0),
    paint: Color(0xFFB88CE0),
    deep: Color(0xFF2A1622),
  ),
];

PosterTheme posterTheme(String? id) => posterThemes.firstWhere(
  (t) => t.id == id,
  orElse: () => posterThemes.first,
);

/// One character on a poster: who (a ref the page resolves: 'current',
/// an origin's name or a saved character's id) and the pose it is held in
/// (a portrait pose's id).
class PosterCast {
  const PosterCast(this.ref, this.pose);
  final String ref, pose;

  /// The ref of nobody (a slot left empty, where a layout allows it).
  static const nobody = 'none';
  bool get isNobody => ref == nobody;

  Map<String, Object?> toJson() => {'ref': ref, 'pose': pose};
  static PosterCast fromJson(Object? j) {
    final m = j is Map ? j : const {};
    return PosterCast(
      (m['ref'] as String?) ?? 'Juno',
      (m['pose'] as String?) ?? 'stand',
    );
  }
}

/// How many small lines a poster can carry.
const posterLineCount = 8;

/// The fonts a poster's title can be lettered in (font_kit ids; ''
/// is the layout's own). Only the ad layouts use it.
const posterLetterings = <(String, String)>[
  ('', "The layout's own"),
  ('arcade', 'Arcade (fat blocks)'),
  ('comic', 'Comic'),
  ('blackletter', 'Blackletter'),
  ('handwriting', 'Handwriting'),
  ('terminal', 'Terminal (tall, thin)'),
  ('dialog', 'Dialog'),
];

/// The product a layout that shows products starts with.
const posterDefaultProduct = WeaponDesign('steelPen');

/// One dish on a food ad: a Room Creator food model ([object], a room_kit
/// type id such as 'fdBurger'), its look (0: the original, 1: the swap,
/// 2 on: the more looks, as the Room Creator counts them) and colourway
/// ('': its own).
class PosterDish {
  const PosterDish(this.object, {this.look = 0, this.colourway = ''});
  final String object;
  final int look;
  final String colourway;

  Map<String, Object?> toJson() => {
    'object': object,
    if (look != 0) 'look': look,
    if (colourway.isNotEmpty) 'colourway': colourway,
  };

  static PosterDish? fromJson(Object? j) {
    if (j is! Map || j['object'] is! String) return null;
    return PosterDish(
      j['object'] as String,
      look: (j['look'] as num?)?.toInt() ?? 0,
      colourway: (j['colourway'] as String?) ?? '',
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PosterDish &&
      other.object == object &&
      other.look == look &&
      other.colourway == colourway;

  @override
  int get hashCode => Object.hash(object, look, colourway);
}

/// The dish a food layout starts with.
const posterDefaultDish = PosterDish('fdHamburg');

class PosterDesign {
  const PosterDesign({
    this.layout = PosterLayout.bikeTitle,
    this.theme = 'redWhite',
    this.title = '',
    this.kana = '',
    this.year = '',
    this.tagline = '',
    this.lines = const [],
    this.cast = const [PosterCast('Juno', 'walk')],
    this.car = '',
    this.backdrop = '',
    this.picture = '',
    this.look = '',
    this.seed = 1,
    this.themeCar = true,
    this.products = const [],
    this.lettering = '',
    this.spell = '',
    this.dishes = const [],
    this.setting = '',
  });

  final PosterLayout layout;
  final String theme;

  /// What was typed: the title, its kana (empty: spelt from the title),
  /// a year or issue number, a tagline and small lines.
  final String title, kana, year, tagline;
  final List<String> lines;

  final List<PosterCast> cast;

  /// The car (a car_kit body id or a saved car's id; empty: the first).
  final String car;

  /// A backdrop's name ('' : the layout's own ground).
  final String backdrop;

  /// A Locker picture's id ('' : none), laid behind the figures in place
  /// of the backdrop.
  final String picture;

  /// A video_kit effect's id over the art ('' : none).
  final String look;

  /// Where the wear and the scratches fall.
  final int seed;

  /// The car painted in the theme's colour (else its own).
  final bool themeCar;

  /// The products an ad shows (weapons: vape wands), in order.
  final List<WeaponDesign> products;

  /// The title's font (a [posterLetterings] id; '': the layout's own).
  final String lettering;

  /// The spell an ad shows (a poster_spell.dart id: fire, ice...; '':
  /// none): the real game effect, blown from the wand.
  final String spell;

  /// The dishes a food ad shows (Room Creator food), in order: the dish,
  /// then a drink or side.
  final List<PosterDish> dishes;

  /// The place a car poster is shot in (a poster_cars.dart setting's id;
  /// '': the layout's own).
  final String setting;

  /// The dishes shown: as chosen (at most the layout's), else one
  /// [posterDefaultDish].
  List<PosterDish> get shownDishes {
    final n = layout.dishes;
    if (n == 0) return const [];
    if (dishes.isEmpty) return const [posterDefaultDish];
    return dishes.take(n).toList();
  }

  /// The products shown: as chosen (at most the layout's), else one
  /// [posterDefaultProduct].
  List<WeaponDesign> get shownProducts {
    final n = layout.products;
    if (n == 0) return const [];
    if (products.isEmpty) return const [posterDefaultProduct];
    return products.take(n).toList();
  }

  /// The small lines that were typed (empty ones left out).
  List<String> get typedLines => [
    for (final l in lines)
      if (l.trim().isNotEmpty) l.trim(),
  ];

  /// The kana shown: as typed, else spelt from the title.
  String get shownKana =>
      kana.trim().isNotEmpty ? kana.trim() : toKatakana(title.trim());

  PosterDesign copyWith({
    PosterLayout? layout,
    String? theme,
    String? title,
    String? kana,
    String? year,
    String? tagline,
    List<String>? lines,
    List<PosterCast>? cast,
    String? car,
    String? backdrop,
    String? picture,
    String? look,
    int? seed,
    bool? themeCar,
    List<WeaponDesign>? products,
    String? lettering,
    String? spell,
    List<PosterDish>? dishes,
    String? setting,
  }) => PosterDesign(
    layout: layout ?? this.layout,
    theme: theme ?? this.theme,
    title: title ?? this.title,
    kana: kana ?? this.kana,
    year: year ?? this.year,
    tagline: tagline ?? this.tagline,
    lines: lines ?? this.lines,
    cast: cast ?? this.cast,
    car: car ?? this.car,
    backdrop: backdrop ?? this.backdrop,
    picture: picture ?? this.picture,
    look: look ?? this.look,
    seed: seed ?? this.seed,
    themeCar: themeCar ?? this.themeCar,
    products: products ?? this.products,
    lettering: lettering ?? this.lettering,
    spell: spell ?? this.spell,
    dishes: dishes ?? this.dishes,
    setting: setting ?? this.setting,
  );

  static const kind = 'poster';

  Map<String, Object?> toJson() => {
    'kind': kind,
    'layout': layout.name,
    'theme': theme,
    'title': title,
    'kana': kana,
    'year': year,
    'tagline': tagline,
    'lines': lines,
    'cast': [for (final c in cast) c.toJson()],
    'car': car,
    'backdrop': backdrop,
    'picture': picture,
    'look': look,
    'seed': seed,
    'themeCar': themeCar,
    if (products.isNotEmpty) 'products': [for (final p in products) p.toJson()],
    if (lettering.isNotEmpty) 'lettering': lettering,
    if (spell.isNotEmpty) 'spell': spell,
    if (dishes.isNotEmpty) 'dishes': [for (final d in dishes) d.toJson()],
    if (setting.isNotEmpty) 'setting': setting,
  };

  static PosterDesign fromJson(Object? j) {
    final m = j is Map ? j : const {};
    String s(String k) => (m[k] as String?) ?? '';
    return PosterDesign(
      layout: PosterLayout.named(m['layout'] as String?),
      theme: posterTheme(m['theme'] as String?).id,
      title: s('title'),
      kana: s('kana'),
      year: s('year'),
      tagline: s('tagline'),
      lines: [for (final l in (m['lines'] as List?) ?? const []) l.toString()],
      cast: [
        for (final c in (m['cast'] as List?) ?? const [])
          PosterCast.fromJson(c),
      ],
      car: s('car'),
      backdrop: s('backdrop'),
      picture: s('picture'),
      look: s('look'),
      seed: (m['seed'] as num?)?.toInt() ?? 1,
      themeCar: m['themeCar'] != false,
      products: [
        for (final p in (m['products'] as List?) ?? const [])
          ?WeaponDesign.fromJson(p),
      ],
      lettering: s('lettering'),
      spell: s('spell'),
      dishes: [
        for (final d in (m['dishes'] as List?) ?? const [])
          ?PosterDish.fromJson(d),
      ],
      setting: s('setting'),
    );
  }
}

// ---------------------------------------------------------------- kana

const _kanaRows = <String, String>{
  'kya': 'キャ',
  'kyu': 'キュ',
  'kyo': 'キョ',
  'sha': 'シャ',
  'shu': 'シュ',
  'sho': 'ショ',
  'she': 'シェ',
  'cha': 'チャ',
  'chu': 'チュ',
  'cho': 'チョ',
  'che': 'チェ',
  'nya': 'ニャ',
  'nyu': 'ニュ',
  'nyo': 'ニョ',
  'hya': 'ヒャ',
  'hyu': 'ヒュ',
  'hyo': 'ヒョ',
  'mya': 'ミャ',
  'myu': 'ミュ',
  'myo': 'ミョ',
  'rya': 'リャ',
  'ryu': 'リュ',
  'ryo': 'リョ',
  'gya': 'ギャ',
  'gyu': 'ギュ',
  'gyo': 'ギョ',
  'bya': 'ビャ',
  'byu': 'ビュ',
  'byo': 'ビョ',
  'pya': 'ピャ',
  'pyu': 'ピュ',
  'pyo': 'ピョ',
  'ja': 'ジャ',
  'ju': 'ジュ',
  'jo': 'ジョ',
  'je': 'ジェ',
  'shi': 'シ',
  'chi': 'チ',
  'tsu': 'ツ',
  'fa': 'ファ',
  'fi': 'フィ',
  'fe': 'フェ',
  'fo': 'フォ',
  'fu': 'フ',
  'ti': 'ティ',
  'di': 'ディ',
  'tu': 'トゥ',
  'wi': 'ウィ',
  'we': 'ウェ',
  'va': 'ヴァ',
  'vi': 'ヴィ',
  'vu': 'ヴ',
  've': 'ヴェ',
  'vo': 'ヴォ',
  'ka': 'カ',
  'ki': 'キ',
  'ku': 'ク',
  'ke': 'ケ',
  'ko': 'コ',
  'ga': 'ガ',
  'gi': 'ギ',
  'gu': 'グ',
  'ge': 'ゲ',
  'go': 'ゴ',
  'sa': 'サ',
  'si': 'シ',
  'su': 'ス',
  'se': 'セ',
  'so': 'ソ',
  'za': 'ザ',
  'zi': 'ジ',
  'ji': 'ジ',
  'zu': 'ズ',
  'ze': 'ゼ',
  'zo': 'ゾ',
  'ta': 'タ',
  'te': 'テ',
  'to': 'ト',
  'da': 'ダ',
  'du': 'ヅ',
  'de': 'デ',
  'do': 'ド',
  'na': 'ナ',
  'ni': 'ニ',
  'nu': 'ヌ',
  'ne': 'ネ',
  'no': 'ノ',
  'ha': 'ハ',
  'hi': 'ヒ',
  'hu': 'フ',
  'he': 'ヘ',
  'ho': 'ホ',
  'ba': 'バ',
  'bi': 'ビ',
  'bu': 'ブ',
  'be': 'ベ',
  'bo': 'ボ',
  'pa': 'パ',
  'pi': 'ピ',
  'pu': 'プ',
  'pe': 'ペ',
  'po': 'ポ',
  'ma': 'マ',
  'mi': 'ミ',
  'mu': 'ム',
  'me': 'メ',
  'mo': 'モ',
  'ya': 'ヤ',
  'yu': 'ユ',
  'yo': 'ヨ',
  'ra': 'ラ',
  'ri': 'リ',
  'ru': 'ル',
  're': 'レ',
  'ro': 'ロ',
  'la': 'ラ',
  'li': 'リ',
  'lu': 'ル',
  'le': 'レ',
  'lo': 'ロ',
  'wa': 'ワ',
  'wo': 'ヲ',
  'a': 'ア',
  'i': 'イ',
  'u': 'ウ',
  'e': 'エ',
  'o': 'オ',
};

/// [text] (typed in Latin letters, romaji) spelt in katakana: Keika is
/// ケイカ. Letters with no kana sound of their own are spelt as near as
/// they go; anything already in kana (or not a letter) is kept.
String toKatakana(String text) {
  final s = text.toLowerCase();
  final out = StringBuffer();
  var i = 0;
  bool vowel(String c) => 'aeiou'.contains(c);
  while (i < s.length) {
    final c = s[i];
    if (!RegExp('[a-z]').hasMatch(c)) {
      out.write(c == ' ' ? '・' : (c == '-' ? 'ー' : text[i]));
      i++;
      continue;
    }
    // A doubled consonant: a small tsu.
    if (i + 1 < s.length && c == s[i + 1] && !vowel(c) && c != 'n') {
      out.write('ッ');
      i++;
      continue;
    }
    var hit = false;
    for (final n in [3, 2, 1]) {
      if (i + n > s.length) continue;
      final k = _kanaRows[s.substring(i, i + n)];
      if (k != null) {
        out.write(k);
        i += n;
        hit = true;
        break;
      }
    }
    if (hit) continue;
    if (c == 'n' || c == 'm') {
      out.write('ン');
    } else {
      // (A consonant with no vowel after it: sounded with a 'u', as
      // loanwords are, or 'o' after t and d.)
      final k =
          _kanaRows['${c == 'c' ? 'k' : c}${'td'.contains(c) ? 'o' : 'u'}'];
      if (k != null) out.write(k);
    }
    i++;
  }
  return out.toString();
}

/// Poster's own colour helpers.
Color mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;
