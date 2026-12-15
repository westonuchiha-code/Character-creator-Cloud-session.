// A poster's design: its layout, colour theme, the words typed for it,
// who is on it (characters and the pose each is held in), the car, the
// backdrop, a Locker picture and a film or signal look. Plain data, so it
// can be kept in the saved picture's details. Nothing here writes words:
// every word on a poster is one the user typed (the kana can be spelt out
// from the typed title).
import 'dart:ui' show Color;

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
  );

  const PosterLayout(
    this.label,
    this.about, {
    this.cast = 0,
    this.car = false,
    this.ride = false,
  });

  final String label, about;

  /// How many characters it shows (at most).
  final int cast;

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
