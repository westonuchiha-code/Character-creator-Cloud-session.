// The rows of the paint and livery review sheets
// (paint_mods_sheet_test.dart): each row is one option dressed in bold
// colours of our own, shown on all nine bodies.

/// A row: [parts] and [colors] on every body. [colorSets]: a colour set
/// per body instead (the row shows the option in many colours);
/// [views]: a view per body ('' : three-quarter front).
class PaintRow {
  const PaintRow(
    this.name,
    this.note,
    this.parts, {
    this.colors = const {},
    this.colorSets = const [],
    this.texts = const {},
    this.views = const [],
    this.view = '',
    this.people = const [],
  });
  final String name, note, view;
  final Map<String, String> parts, texts;
  final Map<String, int> colors;
  final List<Map<String, int>> colorSets;
  final List<String> views;

  /// The cast's characters whose portraits are the wrap's picture, one
  /// per body in turn (empty: no picture).
  final List<String> people;

  Map<String, int> colorsFor(int i) => colorSets.isEmpty
      ? colors
      : {...colors, ...colorSets[i % colorSets.length]};
  String viewFor(int i) => views.isEmpty ? view : views[i % views.length];
}

class PaintSheet {
  const PaintSheet(this.id, this.heading, this.intro, this.rows);
  final String id, heading, intro;
  final List<PaintRow> rows;
}

const _mixed = [
  '',
  'side',
  'rear',
  'top',
  '',
  'rearLeft',
  'side',
  'top',
  'left',
];

const _cast = [
  'Cola',
  'Cherry',
  'Ramune',
  'Volt',
  'Melon',
  'Ginger',
  'Frost',
  'Lagoon',
  'Grape',
];

final paintModSheets = [
  PaintSheet(
    'manga',
    'Car Creator: manga liveries, on all nine bodies',
    'A car drawn as a comic\'s page draws one. The paint is the paper, the '
        'livery\'s first colour the ink and its second the tone or spot '
        'colour: all three recolour like any livery. Painted into the '
        'car\'s texture, so the exported file has them as they look here.',
    [
      PaintRow(
        'Manga ink',
        'Ink outlines along the panels\' edges, the lower body cross-hatched '
            'in shadow. Black on white paper.',
        {'livery': 'mangaInk'},
        colors: {'paint': 0xFFF4F1E6, 'livery1': 0xFF17151C},
        views: ['', 'side', '', 'side', '', 'side', '', 'side', ''],
      ),
      PaintRow(
        'Manga ink, from behind and above',
        'How it runs over the tail and the top.',
        {'livery': 'mangaInk'},
        colors: {'paint': 0xFFF4F1E6, 'livery1': 0xFF17151C},
        views: [
          'rear',
          'top',
          'rear',
          'top',
          'rear',
          'top',
          'rear',
          'top',
          'rear',
        ],
      ),
      PaintRow(
        'Manga screentone',
        'Ink outlines, and screentone dots that grow toward the sills. The '
            'dots take the second colour: grey here.',
        {'livery': 'mangaTone'},
        colors: {
          'paint': 0xFFF4F1E6,
          'livery1': 0xFF17151C,
          'livery2': 0xFF6A6E78,
        },
        views: ['side', '', 'side', '', 'side', '', 'side', '', 'side'],
      ),
      PaintRow(
        'Manga speed lines',
        'Speed lines streaking back along the sides and over the roof, a '
            'few in a second colour.',
        {'livery': 'mangaSpeed'},
        colors: {
          'paint': 0xFFF4F1E6,
          'livery1': 0xFF17151C,
          'livery2': 0xFFE0408C,
        },
        views: ['', 'side', 'rear', 'side', '', 'top', 'side', '', 'side'],
      ),
      PaintRow(
        'Manga burst',
        'Focus lines closing in on a jagged flash in the middle of each '
            'side.',
        {'livery': 'mangaBurst'},
        colors: {
          'paint': 0xFFF4F1E6,
          'livery1': 0xFF17151C,
          'livery2': 0xFFF2D640,
        },
        view: 'side',
      ),
      PaintRow(
        'Manga spot colour',
        'Ink and hatching, the tail in one spot colour that breaks up into '
            'dots toward the nose.',
        {'livery': 'mangaSpot'},
        colors: {
          'paint': 0xFFF4F1E6,
          'livery1': 0xFF17151C,
          'livery2': 0xFFD8302C,
        },
        views: ['side', '', 'rear', 'side', '', 'side', 'top', 'side', ''],
      ),
      PaintRow(
        'Any ink, any paper',
        'The same liveries recoloured: each body in its own paper, ink and '
            'tone.',
        {'livery': 'mangaSpot'},
        colorSets: [
          {'paint': 0xFFFFF4C8, 'livery1': 0xFF1D2B5C, 'livery2': 0xFFE8742A},
          {'paint': 0xFF17151C, 'livery1': 0xFFF4F1E6, 'livery2': 0xFF38C0D8},
          {'paint': 0xFFFFD9EC, 'livery1': 0xFF5A2A8A, 'livery2': 0xFF2BA8A4},
          {'paint': 0xFF9EDFC0, 'livery1': 0xFF14323A, 'livery2': 0xFFFF4FA0},
          {'paint': 0xFFF2D640, 'livery1': 0xFF17151C, 'livery2': 0xFFD8302C},
          {'paint': 0xFF1D2B5C, 'livery1': 0xFFF2D640, 'livery2': 0xFFE0408C},
          {'paint': 0xFFF4F1E6, 'livery1': 0xFFC8302C, 'livery2': 0xFF2A58C8},
          {'paint': 0xFFB8A2E0, 'livery1': 0xFF2A1A4A, 'livery2': 0xFFF2D640},
          {'paint': 0xFFE8742A, 'livery1': 0xFF17151C, 'livery2': 0xFFF4F1E6},
        ],
        view: 'side',
      ),
    ],
  ),
  PaintSheet(
    'paint_finishes',
    'Car Creator: metal-flake and colour-shift paint, on all nine bodies',
    'Two new finishes beside Solid, Metallic, Pearl, Candy, Satin, Matte and '
        'Primer. Both are baked into the car\'s texture and its panels once, '
        'so they are in the exported file as they look here.',
    [
      PaintRow(
        'Metal flake',
        'Big flakes thick in the paint: silver glints and two lights of the '
            'colour\'s own. A different colour on each body.',
        {'paintFinish': 'flake'},
        colorSets: [
          {'paint': 0xFFC8302C},
          {'paint': 0xFF1E8C8A},
          {'paint': 0xFF7848B8},
          {'paint': 0xFFD8A020},
          {'paint': 0xFF2240B0},
          {'paint': 0xFF2E9A54},
          {'paint': 0xFFE0408C},
          {'paint': 0xFF2A2C30},
          {'paint': 0xFFE8742A},
        ],
      ),
      PaintRow(
        'Metal flake, other views',
        'The same paint from the side, behind and above.',
        {'paintFinish': 'flake'},
        colors: {'paint': 0xFF1E5CB8},
        views: _mixed,
      ),
      PaintRow(
        'Colour shift',
        'The body colour low on the sides turns to the shift colour on the '
            'panels that look up. A different pair on each body.',
        {'paintFinish': 'shift'},
        colorSets: [
          {'paint': 0xFF7030B8, 'paintShift': 0xFF20A890},
          {'paint': 0xFF1E8C8A, 'paintShift': 0xFFD8B04A},
          {'paint': 0xFFC8302C, 'paintShift': 0xFFD8A020},
          {'paint': 0xFF2240B0, 'paintShift': 0xFFE0408C},
          {'paint': 0xFF2E9A54, 'paintShift': 0xFF2A62D8},
          {'paint': 0xFFE0408C, 'paintShift': 0xFFE8A030},
          {'paint': 0xFF1D2B5C, 'paintShift': 0xFF38C0D8},
          {'paint': 0xFF8C2A34, 'paintShift': 0xFF5B2E9E},
          {'paint': 0xFFD8A020, 'paintShift': 0xFF58C848},
        ],
      ),
      PaintRow(
        'Colour shift, other views',
        'Purple to teal from the side, behind and above.',
        {'paintFinish': 'shift'},
        colors: {'paint': 0xFF7030B8, 'paintShift': 0xFF20A890},
        views: _mixed,
      ),
    ],
  ),
  PaintSheet(
    'paint_patterns_1',
    'Car Creator: paint patterns on all nine bodies (1 of 3)',
    'A pattern is custom paintwork under the livery, in its own two '
        'colours and in the paint\'s finish. Each is measured from the '
        'body\'s own lines, so it fits every body; all are in the exported '
        'file.',
    [
      PaintRow(
        'Polka dots',
        'Big dots all over.',
        {'pattern': 'polkaDots'},
        colorSets: [
          {'paint': 0xFFE0408C, 'pattern1': 0xFFF4F1E6},
          {'paint': 0xFFF2D640, 'pattern1': 0xFF202226},
          {'paint': 0xFF38C0D8, 'pattern1': 0xFFE8742A},
          {'paint': 0xFFF4F1E6, 'pattern1': 0xFFC8302C},
          {'paint': 0xFF7848B8, 'pattern1': 0xFFB6E04A},
        ],
        views: _mixed,
      ),
      PaintRow(
        'Star field',
        'Stars big and small, scattered.',
        {'pattern': 'starField'},
        colorSets: [
          {'paint': 0xFF1D2B5C, 'pattern1': 0xFFF2D640, 'pattern2': 0xFFF4F1E6},
          {'paint': 0xFFC8302C, 'pattern1': 0xFFF4F1E6, 'pattern2': 0xFFF2D640},
          {'paint': 0xFF202226, 'pattern1': 0xFFE0408C, 'pattern2': 0xFF38C0D8},
        ],
        views: _mixed,
      ),
      PaintRow(
        'Star trail',
        'A big star on the nose (the roof on a body with no bonnet), a '
            'trail shrinking along each side.',
        {'pattern': 'stars'},
        colorSets: [
          {'paint': 0xFFF4F1E6, 'pattern1': 0xFFC8302C, 'pattern2': 0xFF1D2B5C},
          {'paint': 0xFF1E8C8A, 'pattern1': 0xFFF2D640, 'pattern2': 0xFF202226},
          {'paint': 0xFFE8742A, 'pattern1': 0xFFF4F1E6, 'pattern2': 0xFF5B2E5E},
        ],
        views: ['', 'side', 'top', '', 'top', 'side', '', 'top', 'side'],
      ),
      PaintRow(
        'Door slashes',
        'Three leaning stripes across each front door.',
        {'pattern': 'doorSlash'},
        colorSets: [
          {'paint': 0xFFF4F1E6, 'pattern1': 0xFFC8302C, 'pattern2': 0xFF1D2B5C},
          {'paint': 0xFF202226, 'pattern1': 0xFFF2D640, 'pattern2': 0xFFE8742A},
          {'paint': 0xFF2A62D8, 'pattern1': 0xFFF4F1E6, 'pattern2': 0xFFE0408C},
        ],
        views: ['side', '', 'side', '', 'side', '', 'side', '', 'side'],
      ),
      PaintRow(
        'Pinstripes',
        'Coachlines along the shoulder and round the arches, lined panels '
            'on the bonnet and the roof.',
        {'pattern': 'pinstripes'},
        colorSets: [
          {'paint': 0xFF5B1E2A, 'pattern1': 0xFFD8B04A, 'pattern2': 0xFFF4F1E6},
          {'paint': 0xFF202226, 'pattern1': 0xFFC8302C, 'pattern2': 0xFFD8B04A},
          {'paint': 0xFF1E5A4A, 'pattern1': 0xFFF4ECD2, 'pattern2': 0xFFE8742A},
        ],
        views: ['', 'side', 'top', '', 'side', 'top', '', 'side', 'top'],
      ),
    ],
  ),
  PaintSheet(
    'paint_patterns_2',
    'Car Creator: paint patterns on all nine bodies (2 of 3)',
    'The custom-van and show-car paintwork: scallops, lace, wood, '
        'streamline bars.',
    [
      PaintRow(
        'Scallops',
        'Long pointed tongues from the nose, each lined. Here in candy.',
        {'pattern': 'scallops', 'paintFinish': 'candy'},
        colorSets: [
          {'paint': 0xFF7848B8, 'pattern1': 0xFFF2D640, 'pattern2': 0xFFE0408C},
          {'paint': 0xFF202226, 'pattern1': 0xFFC8302C, 'pattern2': 0xFFF2D640},
          {'paint': 0xFF1E8C8A, 'pattern1': 0xFFF4F1E6, 'pattern2': 0xFF2A62D8},
        ],
        views: ['', 'side', 'top', '', 'side', 'top', '', 'side', 'front'],
      ),
      PaintRow(
        'Lace panels',
        'Panels sprayed through lace on the roof, the bonnet and the '
            'sides. Here in candy.',
        {'pattern': 'lace', 'paintFinish': 'candy'},
        colorSets: [
          {'paint': 0xFF2240B0, 'pattern1': 0xFFA8DCF0, 'pattern2': 0xFFD8B04A},
          {'paint': 0xFF8C2A34, 'pattern1': 0xFFF2B8C8, 'pattern2': 0xFFF4F1E6},
          {'paint': 0xFF2E6A3A, 'pattern1': 0xFFD8E8A0, 'pattern2': 0xFFD8B04A},
        ],
        views: ['', 'side', 'top', '', 'side', 'top', '', 'side', 'top'],
      ),
      PaintRow(
        'Woodgrain panels',
        'Wood along the sides and the tail in a pale wood frame, cut '
            'round the arches.',
        {'pattern': 'woodgrain'},
        colorSets: [
          {'paint': 0xFFF4ECD2, 'pattern1': 0xFF7A4A2A, 'pattern2': 0xFFD8B47A},
          {'paint': 0xFF1E6E64, 'pattern1': 0xFF8C5A30, 'pattern2': 0xFFE0C088},
          {'paint': 0xFF8C2A34, 'pattern1': 0xFF5C3A22, 'pattern2': 0xFFC8975E},
        ],
        views: ['', 'side', 'rear', '', 'side', 'rearLeft', '', 'side', 'rear'],
      ),
      PaintRow(
        'Speed lines',
        'Three bright streamline bars from the nose along each side, and '
            'down the bonnet.',
        {'pattern': 'speedLines'},
        colorSets: [
          {'paint': 0xFF1D2B5C, 'pattern1': 0xFFC4C8CC},
          {'paint': 0xFF5B1E2A, 'pattern1': 0xFFD8B04A},
          {'paint': 0xFFF4ECD2, 'pattern1': 0xFF1E8C8A},
        ],
        views: ['', 'side', 'top', '', 'side', 'front', '', 'side', ''],
      ),
    ],
  ),
  PaintSheet(
    'paint_patterns_3',
    'Car Creator: paint patterns and new liveries on all nine bodies (3 of 3)',
    'Waves, sunset bands and two-tone splits (patterns), then three new '
        'liveries: a pattern and a livery can be worn together.',
    [
      PaintRow(
        'Waves',
        'A rolling wave right round the lower body, its crests foaming.',
        {'pattern': 'waves'},
        colorSets: [
          {'paint': 0xFFF4ECD2, 'pattern1': 0xFF2A62D8, 'pattern2': 0xFFF4F1E6},
          {'paint': 0xFFF2B8C8, 'pattern1': 0xFF1E8C8A, 'pattern2': 0xFFF4F1E6},
          {'paint': 0xFF202226, 'pattern1': 0xFFE8742A, 'pattern2': 0xFFF2D640},
        ],
        views: ['', 'side', 'rear', '', 'side', 'front', '', 'side', ''],
      ),
      PaintRow(
        'Sunset bands',
        'Five bands graded from one colour to the other, kicking up over '
            'the tail.',
        {'pattern': 'sunset'},
        colorSets: [
          {'paint': 0xFF5B2E5E, 'pattern1': 0xFFC8302C, 'pattern2': 0xFFF2D640},
          {'paint': 0xFFF4ECD2, 'pattern1': 0xFF7848B8, 'pattern2': 0xFFF07C6C},
          {'paint': 0xFF1D2B5C, 'pattern1': 0xFF1E8C8A, 'pattern2': 0xFFB6E04A},
        ],
        views: ['', 'side', 'rear', '', 'side', 'top', '', 'side', 'rearLeft'],
      ),
      PaintRow(
        'Swoosh two-tone',
        'Everything under a line that rises to the tail, pinstriped.',
        {'pattern': 'swooshSplit'},
        colorSets: [
          {'paint': 0xFFF4F1E6, 'pattern1': 0xFF1E8C8A, 'pattern2': 0xFFE8742A},
          {'paint': 0xFFF2D640, 'pattern1': 0xFF202226, 'pattern2': 0xFFC8302C},
          {'paint': 0xFFA8DCC8, 'pattern1': 0xFF5B2E5E, 'pattern2': 0xFFF4F1E6},
        ],
        views: [
          '',
          'side',
          'rear',
          '',
          'side',
          'front',
          '',
          'side',
          'rearLeft',
        ],
      ),
      PaintRow(
        'V front',
        'A V of colour up the nose and over the bonnet, edged.',
        {'pattern': 'vFront'},
        colorSets: [
          {'paint': 0xFFF4F1E6, 'pattern1': 0xFF202226, 'pattern2': 0xFFC8302C},
          {'paint': 0xFF38C0D8, 'pattern1': 0xFFF4F1E6, 'pattern2': 0xFF1D2B5C},
          {'paint': 0xFFE8742A, 'pattern1': 0xFF5B2E5E, 'pattern2': 0xFFF2D640},
        ],
        views: ['', 'front', 'front', 'top', '', 'front', 'front', '', 'front'],
      ),
      PaintRow(
        'Livery: Lightning',
        'A bolt down each side, edged.',
        {'livery': 'lightning'},
        colorSets: [
          {'paint': 0xFF202226, 'livery1': 0xFFF2D640, 'livery2': 0xFFE8742A},
          {'paint': 0xFF7848B8, 'livery1': 0xFFF4F1E6, 'livery2': 0xFF38C0D8},
          {'paint': 0xFFC8302C, 'livery1': 0xFFF2D640, 'livery2': 0xFF202226},
        ],
        views: ['', 'side', '', 'side', '', 'side', '', 'side', ''],
      ),
      PaintRow(
        'Livery: Diagonal bands',
        'Three wide bands leaning back up each side and over the roof.',
        {'livery': 'diagonalBands'},
        colorSets: [
          {'paint': 0xFFF4F1E6, 'livery1': 0xFFC8302C, 'livery2': 0xFF1D2B5C},
          {'paint': 0xFF202226, 'livery1': 0xFFE0408C, 'livery2': 0xFF38C0D8},
          {'paint': 0xFFF2D640, 'livery1': 0xFF1E8C8A, 'livery2': 0xFFF4F1E6},
        ],
        views: ['', 'side', 'top', '', 'side', 'top', '', 'side', 'top'],
      ),
      PaintRow(
        'Livery: Sunrise',
        "A '70s sun rising from the sill between the wheels, ringed.",
        {'livery': 'sunrise'},
        colorSets: [
          {
            'paint': 0xFF5C4038,
            'livery1': 0xFFF2D640,
            'livery2': 0xFFE8742A,
            'livery3': 0xFFC8302C,
          },
          {
            'paint': 0xFFF4ECD2,
            'livery1': 0xFFE8742A,
            'livery2': 0xFF1E8C8A,
            'livery3': 0xFF5B2E5E,
          },
        ],
        views: ['side', '', 'side', '', 'side', '', 'side', '', 'side'],
      ),
    ],
  ),
  PaintSheet(
    'paint_lettering',
    'Car Creator: race numbers, number boards, side script and signwriting '
        'on all nine bodies',
    'All lettering is in our own pixel fonts and in the words you type '
        '(these are made-up names). Numbers, script and signs are painted '
        'into the car\'s texture, so they are in the exported file; the '
        'words are in its data too.',
    [
      PaintRow(
        'Colour disc numbers, on the bonnet and roof too',
        'A ringed disc in two colours of your own; "Number on top" puts it '
            'on the bonnet (the roof\'s front on a body with none) and the '
            'roof.',
        {'number': 'disc', 'numberTop': 'both', 'livery': 'twinStripes'},
        colorSets: [
          {
            'paint': 0xFF1D2B5C,
            'livery1': 0xFFF4F1E6,
            'livery2': 0xFFC8302C,
            'number1': 0xFFF2D640,
            'number2': 0xFF141418,
          },
          {
            'paint': 0xFFC8302C,
            'livery1': 0xFFF4F1E6,
            'livery2': 0xFF202226,
            'number1': 0xFFF4F1E6,
            'number2': 0xFF1D2B5C,
          },
          {
            'paint': 0xFFF4F1E6,
            'livery1': 0xFF1E8C8A,
            'livery2': 0xFFE8742A,
            'number1': 0xFF202226,
            'number2': 0xFFF2D640,
          },
        ],
        texts: {'number': '36'},
        views: ['', 'top', 'side', 'top', '', 'side', 'top', '', 'top'],
      ),
      PaintRow(
        'Number boards',
        'A square lined board, here with the lightning livery.',
        {'number': 'board', 'numberTop': 'bonnet', 'livery': 'lightning'},
        colorSets: [
          {
            'paint': 0xFF202226,
            'livery1': 0xFFF2D640,
            'livery2': 0xFFE8742A,
            'number1': 0xFFF4F1E6,
            'number2': 0xFF141418,
          },
          {
            'paint': 0xFF7848B8,
            'livery1': 0xFFF4F1E6,
            'livery2': 0xFF38C0D8,
            'number1': 0xFFE0408C,
            'number2': 0xFFF4F1E6,
          },
        ],
        texts: {'number': '8'},
        views: ['side', '', 'top', 'side', '', 'top', 'side', '', 'side'],
      ),
      PaintRow(
        'Shadowed numbers',
        'Big numerals with a drop shadow, over the diagonal bands.',
        {'number': 'shadowed', 'livery': 'diagonalBands'},
        colors: {
          'paint': 0xFFF2D640,
          'livery1': 0xFF1E8C8A,
          'livery2': 0xFFF4F1E6,
          'number1': 0xFFC8302C,
          'number2': 0xFF141418,
        },
        texts: {'number': '71'},
        views: ['side', '', 'side', '', 'side', '', 'side', '', 'side'],
      ),
      PaintRow(
        'Side script: Handwriting',
        'Your words along the sill between the wheels, underlined with a '
            'brush stroke.',
        {'script': 'hand'},
        colorSets: [
          {
            'paint': 0xFF8C2A34,
            'lettering1': 0xFFF4ECD2,
            'lettering2': 0xFF202226,
          },
          {
            'paint': 0xFF1E8C8A,
            'lettering1': 0xFFF2D640,
            'lettering2': 0xFF1D2B5C,
          },
          {
            'paint': 0xFF202226,
            'lettering1': 0xFFE0408C,
            'lettering2': 0xFF5B2E5E,
          },
        ],
        texts: {'script': 'Night Runner'},
        views: ['side', '', 'side', '', 'side', '', 'side', '', 'side'],
      ),
      PaintRow(
        'Side script: Blackletter, Comic, Arcade',
        'The other three script styles, turn about.',
        {'script': 'blackletter'},
        colorSets: [
          {
            'paint': 0xFF202226,
            'lettering1': 0xFFF4F1E6,
            'lettering2': 0xFFC8302C,
          },
        ],
        texts: {'script': 'Moon Drifters'},
        views: ['side', '', 'side', '', 'side', '', 'side', '', 'side'],
      ),
      PaintRow(
        'Side script: Comic',
        'Bold capitals, shadowed.',
        {'script': 'comic'},
        colorSets: [
          {
            'paint': 0xFFF2D640,
            'lettering1': 0xFFC8302C,
            'lettering2': 0xFF202226,
          },
          {
            'paint': 0xFF38C0D8,
            'lettering1': 0xFFF4F1E6,
            'lettering2': 0xFF1D2B5C,
          },
        ],
        texts: {'script': 'Wild Honey'},
        views: ['side', '', 'side', '', 'side', '', 'side', '', 'side'],
      ),
      PaintRow(
        'Side script: Arcade',
        'Chunky capitals, outlined.',
        {'script': 'arcade'},
        colorSets: [
          {
            'paint': 0xFF5B2E5E,
            'lettering1': 0xFFB6E04A,
            'lettering2': 0xFF141418,
          },
          {
            'paint': 0xFFE8742A,
            'lettering1': 0xFFF4F1E6,
            'lettering2': 0xFF202226,
          },
        ],
        texts: {'script': 'Turbo Cats'},
        views: ['side', '', 'side', '', 'side', '', 'side', '', 'side'],
      ),
      PaintRow(
        'Signwriting: Arched name',
        'On the panel behind the doors where a body has one, else on the '
            'front door.',
        {'signwriting': 'arch'},
        colorSets: [
          {
            'paint': 0xFFF4ECD2,
            'lettering1': 0xFF8C2A34,
            'lettering2': 0xFFD8B04A,
          },
          {
            'paint': 0xFF1E5A4A,
            'lettering1': 0xFFF2D640,
            'lettering2': 0xFF202226,
          },
        ],
        texts: {'signName': 'Sunny Bakery', 'signLine': 'FRESH EVERY DAY'},
        views: ['side', '', 'side', '', 'side', '', 'side', '', 'side'],
      ),
      PaintRow(
        'Signwriting: Oval badge',
        'The name and the trade in an oval.',
        {'signwriting': 'oval'},
        colorSets: [
          {
            'paint': 0xFF2A62D8,
            'lettering1': 0xFFF4F1E6,
            'lettering2': 0xFFC8302C,
          },
          {
            'paint': 0xFFF4F1E6,
            'lettering1': 0xFFF2D640,
            'lettering2': 0xFF1E6E64,
          },
        ],
        texts: {'signName': 'Moss & Son', 'signLine': 'PLUMBERS'},
        views: ['side', '', 'side', '', 'side', '', 'side', '', 'side'],
      ),
      PaintRow(
        'Signwriting: Framed panel',
        'A script name over the trade, in a lined frame.',
        {'signwriting': 'panel'},
        colorSets: [
          {
            'paint': 0xFFA8DCC8,
            'lettering1': 0xFFF4ECD2,
            'lettering2': 0xFF5B2E5E,
          },
          {
            'paint': 0xFFE8742A,
            'lettering1': 0xFFF2D640,
            'lettering2': 0xFF202226,
          },
        ],
        texts: {'signName': 'Blue Heron', 'signLine': 'FISH & TACKLE'},
        views: ['side', '', 'side', '', 'side', '', 'side', '', 'side'],
      ),
      PaintRow(
        'Signwriting: Menu board',
        'The name as a heading, then your words one to a line.',
        {'signwriting': 'menu'},
        colorSets: [
          {
            'paint': 0xFFF2B8C8,
            'lettering1': 0xFFF4F1E6,
            'lettering2': 0xFF1E8C8A,
          },
          {
            'paint': 0xFFF4ECD2,
            'lettering1': 0xFFF2D640,
            'lettering2': 0xFFC8302C,
          },
        ],
        texts: {'signName': 'Ices', 'signLine': 'CONE, CUP, FLOAT, SUNDAE'},
        views: ['side', '', 'side', '', 'side', '', 'side', '', 'side'],
      ),
    ],
  ),
  PaintSheet(
    'paint_patina',
    'Car Creator: barn-find patina on all nine bodies',
    'The strongest step of Wear: faded chalky paint, rust through the '
        'panels and in runs under the windows, rusty wheels and a film of '
        'dust. Painted into the car\'s texture, so it is in the exported '
        'file.',
    [
      PaintRow(
        'Barn find',
        'Every colour fades its own way; the rust is where water sat.',
        {'wear': 'barnFind'},
        colorSets: [
          {'paint': 0xFF2E7FB8},
          {'paint': 0xFFC8302C},
          {'paint': 0xFFF2D640},
          {'paint': 0xFF2F7D4F},
          {'paint': 0xFFE8742A},
          {'paint': 0xFFF4ECD2},
          {'paint': 0xFF7030B8},
          {'paint': 0xFF1E8C8A},
          {'paint': 0xFFD86A8C},
        ],
      ),
      PaintRow(
        'Barn find, from the side',
        'The runs under the windows, the sills and the arches.',
        {'wear': 'barnFind'},
        colorSets: [
          {'paint': 0xFF2E7FB8},
          {'paint': 0xFFC8302C},
          {'paint': 0xFFF2D640},
          {'paint': 0xFF2F7D4F},
          {'paint': 0xFFE8742A},
          {'paint': 0xFFF4ECD2},
          {'paint': 0xFF7030B8},
          {'paint': 0xFF1E8C8A},
          {'paint': 0xFFD86A8C},
        ],
        view: 'side',
      ),
      PaintRow(
        'Barn find, from above and behind',
        'Dust and chalk on the roof and bonnet; the tail.',
        {'wear': 'barnFind'},
        colorSets: [
          {'paint': 0xFF2E7FB8},
          {'paint': 0xFFC8302C},
          {'paint': 0xFFF2D640},
          {'paint': 0xFF2F7D4F},
          {'paint': 0xFFE8742A},
          {'paint': 0xFFF4ECD2},
          {'paint': 0xFF7030B8},
          {'paint': 0xFF1E8C8A},
          {'paint': 0xFFD86A8C},
        ],
        views: [
          'top',
          'rear',
          'top',
          'rearLeft',
          'top',
          'rear',
          'top',
          'rearLeft',
          'top',
        ],
      ),
      PaintRow(
        'Barn find over a livery and signwriting',
        'An old works van or racer: the patina goes over everything.',
        {
          'wear': 'barnFind',
          'livery': 'beltStripe',
          'signwriting': 'arch',
          'number': 'roundel',
        },
        colorSets: [
          {'paint': 0xFF2E7FB8},
          {'paint': 0xFFC8302C},
          {'paint': 0xFFF2D640},
          {'paint': 0xFF2F7D4F},
          {'paint': 0xFFE8742A},
          {'paint': 0xFFF4ECD2},
          {'paint': 0xFF7030B8},
          {'paint': 0xFF1E8C8A},
          {'paint': 0xFFD86A8C},
        ],
        texts: {
          'signName': 'Moss & Son',
          'signLine': 'PLUMBERS',
          'number': '7',
        },
        views: ['side', '', 'side', '', 'side', '', 'side', '', 'side'],
      ),
    ],
  ),
  PaintSheet(
    'paint_wrap',
    'Car Creator: itasha wraps on all nine bodies',
    'A printed backdrop in two colours of your own, whole at the tail '
        'and breaking up toward the nose, with a portrait of one of our '
        'own characters die-cut on each side and big on the bonnet (the '
        'roof of a body with none). These are the cast\'s characters.',
    [
      PaintRow(
        'Petal storm',
        'Blossoms on a field of colour, blown loose toward the nose.',
        {'wrap': 'petals'},
        colorSets: [
          {'paint': 0xFFF4F1E6, 'wrap1': 0xFFF8B8D0, 'wrap2': 0xFFD8306C},
          {'paint': 0xFF202226, 'wrap1': 0xFFFFE08A, 'wrap2': 0xFF7030B8},
          {'paint': 0xFF8FD8E8, 'wrap1': 0xFFF4F1E6, 'wrap2': 0xFF1E8C8A},
        ],
        views: ['side', '', 'side', '', 'side', '', 'side', '', 'side'],
        people: _cast,
      ),
      PaintRow(
        'Petal storm, three-quarter',
        'The same from the front corner.',
        {'wrap': 'petals'},
        colorSets: [
          {'paint': 0xFFF4F1E6, 'wrap1': 0xFFF8B8D0, 'wrap2': 0xFFD8306C},
          {'paint': 0xFF202226, 'wrap1': 0xFFFFE08A, 'wrap2': 0xFF7030B8},
          {'paint': 0xFF8FD8E8, 'wrap1': 0xFFF4F1E6, 'wrap2': 0xFF1E8C8A},
        ],
        views: ['', 'side', '', 'side', '', 'side', '', 'side', ''],
        people: _cast,
      ),
      PaintRow(
        'Star burst',
        'Rays from behind the character, sparkles between.',
        {'wrap': 'starburst'},
        colorSets: [
          {'paint': 0xFF1D2B5C, 'wrap1': 0xFFF2D640, 'wrap2': 0xFFE8742A},
          {'paint': 0xFFF4F1E6, 'wrap1': 0xFF40C8E8, 'wrap2': 0xFF2848C8},
          {'paint': 0xFFD8306C, 'wrap1': 0xFFFFE08A, 'wrap2': 0xFF7030B8},
        ],
        views: ['side', '', 'side', '', 'side', '', 'side', '', 'side'],
        people: _cast,
      ),
      PaintRow(
        'Ribbons',
        'Ribbons streaming back, thinning to the nose.',
        {'wrap': 'ribbons'},
        colorSets: [
          {'paint': 0xFFF4F1E6, 'wrap1': 0xFF40C8A0, 'wrap2': 0xFF7030B8},
          {'paint': 0xFF202226, 'wrap1': 0xFFE8742A, 'wrap2': 0xFFD8306C},
          {'paint': 0xFFF2D640, 'wrap1': 0xFF2848C8, 'wrap2': 0xFFC8302C},
        ],
        views: ['', 'side', '', 'side', '', 'side', '', 'side', ''],
        people: _cast,
      ),
      PaintRow(
        'Halftone',
        'A field breaking into printed dots.',
        {'wrap': 'halftone'},
        colorSets: [
          {'paint': 0xFFF4F1E6, 'wrap1': 0xFFF2D640, 'wrap2': 0xFF2848C8},
          {'paint': 0xFF7030B8, 'wrap1': 0xFFF8B8D0, 'wrap2': 0xFF202226},
          {'paint': 0xFFE8742A, 'wrap1': 0xFFF4F1E6, 'wrap2': 0xFF1E8C8A},
        ],
        views: ['side', '', 'side', '', 'side', '', 'side', '', 'side'],
        people: _cast,
      ),
      PaintRow(
        'From above',
        'The portrait on the bonnet or the roof.',
        {'wrap': 'starburst'},
        colorSets: [
          {'paint': 0xFF1D2B5C, 'wrap1': 0xFFF2D640, 'wrap2': 0xFFE8742A},
          {'paint': 0xFFF4F1E6, 'wrap1': 0xFF40C8E8, 'wrap2': 0xFF2848C8},
          {'paint': 0xFFD8306C, 'wrap1': 0xFFFFE08A, 'wrap2': 0xFF7030B8},
        ],
        views: ['top', 'top', 'top', 'top', 'top', 'top', 'top', 'top', 'top'],
        people: _cast,
      ),
    ],
  ),
  PaintSheet(
    'paint_rims',
    'Car Creator: front and back rims in different colours, on all nine '
        'bodies',
    '"Rear rims: Their own colour" gives the back wheels the Rear rims '
        'colour. Painted rims of every style; the tyres, brakes and '
        'polished lips keep their own.',
    [
      PaintRow(
        'Front and back rims, two colours',
        'Each body with its own pair.',
        {'rimRear': 'own', 'rim': 'spoke5'},
        colorSets: [
          {'paint': 0xFFF4F1E6, 'rim': 0xFFE8742A, 'rimRear': 0xFF2848C8},
          {'paint': 0xFF202226, 'rim': 0xFFF2D640, 'rimRear': 0xFFD8306C},
          {'paint': 0xFF2848C8, 'rim': 0xFFF4F1E6, 'rimRear': 0xFFC8302C},
          {'paint': 0xFFD8306C, 'rim': 0xFF40C8A0, 'rimRear': 0xFFF2D640},
          {'paint': 0xFF1E8C8A, 'rim': 0xFFF8B8D0, 'rimRear': 0xFF202226},
          {'paint': 0xFFF2D640, 'rim': 0xFF7030B8, 'rimRear': 0xFF40C8E8},
          {'paint': 0xFFC8302C, 'rim': 0xFFF4F1E6, 'rimRear': 0xFF202226},
          {'paint': 0xFF7030B8, 'rim': 0xFFB6E04A, 'rimRear': 0xFFE8742A},
          {'paint': 0xFF8FD8E8, 'rim': 0xFFC8302C, 'rimRear': 0xFFF4F1E6},
        ],
        view: 'side',
      ),
      for (final (rim, name) in [
        ('steelDome', 'Steel wheels'),
        ('deepDish', 'Deep dish (its lip stays polished)'),
        ('mesh', 'Mesh'),
      ])
        PaintRow(
          name,
          'The same split on another rim.',
          {'rimRear': 'own', 'rim': rim},
          colorSets: [
            {'paint': 0xFFF4F1E6, 'rim': 0xFFD8306C, 'rimRear': 0xFF1E8C8A},
            {'paint': 0xFF202226, 'rim': 0xFFF2D640, 'rimRear': 0xFF40C8E8},
            {'paint': 0xFF2848C8, 'rim': 0xFFE8742A, 'rimRear': 0xFFF4F1E6},
          ],
          views: [
            'side',
            '',
            'side',
            'rearLeft',
            'side',
            '',
            'side',
            'rearLeft',
            'side',
          ],
        ),
    ],
  ),
  PaintSheet(
    'paint_murals',
    'Car Creator: airbrushed murals, a station livery and new decals, on '
        'all nine bodies',
    'Murals are wraps (Livery, Wrap) in two colours of your own. The '
        'picture mural and the back-window mural use the wrap\'s picture: '
        'here the cast\'s characters.',
    [
      PaintRow(
        'Airbrushed flames',
        'Fire from the sills in airbrushed shades, taller toward the tail.',
        {'wrap': 'flameMural'},
        colorSets: [
          {'paint': 0xFF202226, 'wrap1': 0xFFF2D640, 'wrap2': 0xFFC8302C},
          {'paint': 0xFF1D2B5C, 'wrap1': 0xFF8FF0E0, 'wrap2': 0xFF7030B8},
          {'paint': 0xFFF4F1E6, 'wrap1': 0xFFF8B8D0, 'wrap2': 0xFFD8306C},
          {'paint': 0xFF5A1830, 'wrap1': 0xFFFFE08A, 'wrap2': 0xFFE8742A},
          {'paint': 0xFF202226, 'wrap1': 0xFFB6E04A, 'wrap2': 0xFF1E8C8A},
        ],
        views: ['side', '', 'side', '', 'side', '', 'side', '', 'side'],
      ),
      PaintRow(
        'Desert sunset',
        'A scene the length of the car: sky, a low sun, mesas, cactus.',
        {'wrap': 'desertMural'},
        colorSets: [
          {'paint': 0xFFF4F1E6, 'wrap1': 0xFFF2D640, 'wrap2': 0xFFD8306C},
          {'paint': 0xFF202226, 'wrap1': 0xFFE8742A, 'wrap2': 0xFF7030B8},
          {'paint': 0xFF8FD8E8, 'wrap1': 0xFFF8B8D0, 'wrap2': 0xFF2848C8},
          {'paint': 0xFFF2D640, 'wrap1': 0xFFFFE08A, 'wrap2': 0xFF1E8C8A},
        ],
        views: ['side', '', 'side', 'rearLeft', 'side', '', 'side', '', 'side'],
      ),
      PaintRow(
        'Picture mural',
        'Your picture across the doors, misted at its edges.',
        {'wrap': 'mural'},
        colorSets: [
          {'paint': 0xFF202226},
          {'paint': 0xFFF4F1E6},
          {'paint': 0xFF7030B8},
          {'paint': 0xFF1E8C8A},
        ],
        view: 'side',
        people: _cast,
      ),
      PaintRow(
        'Back-window mural',
        'Back window sticker: Your picture.',
        {'wrap': 'mural', 'stickerRear': 'wrapPicture'},
        colorSets: [
          {'paint': 0xFFD8306C},
          {'paint': 0xFF2848C8},
          {'paint': 0xFFF4F1E6},
        ],
        view: 'rearLeft',
        people: _cast,
      ),
      PaintRow(
        'Broadcast livery',
        'A station car: lower body in colour, signal waves at the tail.',
        {'livery': 'broadcast'},
        colorSets: [
          {
            'paint': 0xFFF4F1E6,
            'livery1': 0xFF2848C8,
            'livery2': 0xFFF2D640,
            'livery3': 0xFFC8302C,
          },
          {
            'paint': 0xFFF2D640,
            'livery1': 0xFF202226,
            'livery2': 0xFFF4F1E6,
            'livery3': 0xFFD8306C,
          },
          {
            'paint': 0xFF8FD8E8,
            'livery1': 0xFF7030B8,
            'livery2': 0xFFF4F1E6,
            'livery3': 0xFFE8742A,
          },
        ],
        views: ['side', '', 'side', '', 'side', '', 'side', '', 'side'],
      ),
      for (final (id, name) in [
        ('cone', 'Ice cream cone'),
        ('lolly', 'Ice lolly'),
        ('cherries', 'Cherries'),
        ('sunburst', 'Sunburst'),
      ])
        PaintRow(
          'Decal: $name',
          'On the rear quarters and the bonnet.',
          {'stickerQuarter': id, 'stickerBonnet': id},
          colorSets: [
            {'paint': 0xFFF4F1E6},
            {'paint': 0xFFF8B8D0},
            {'paint': 0xFF8FD8E8},
          ],
          view: 'side',
        ),
    ],
  ),
  PaintSheet(
    'paint_bonnet',
    'Car Creator: the bonnet in the second colour and the second '
        'colour\'s own finish, on all nine bodies',
    'Second colour: Bonnet. The bonnet alone inside its shut lines; a '
        'body with no bonnet gets its nose panel under the windscreen.',
    [
      PaintRow(
        'Black bonnet',
        'The classic: satin black on a bright car.',
        {'twoTone': 'bonnet'},
        colorSets: [
          {'paint': 0xFFE8742A, 'paint2': 0xFF202226},
          {'paint': 0xFFF4F1E6, 'paint2': 0xFF202226},
          {'paint': 0xFFF2D640, 'paint2': 0xFF202226},
          {'paint': 0xFFC8302C, 'paint2': 0xFF202226},
          {'paint': 0xFF40C8A0, 'paint2': 0xFF202226},
        ],
      ),
      PaintRow(
        'Two-tone bonnet',
        'Any second colour.',
        {'twoTone': 'bonnet'},
        colorSets: [
          {'paint': 0xFF2848C8, 'paint2': 0xFFF4F1E6},
          {'paint': 0xFF202226, 'paint2': 0xFFD8306C},
          {'paint': 0xFF8FD8E8, 'paint2': 0xFF7030B8},
          {'paint': 0xFFF8B8D0, 'paint2': 0xFF1E8C8A},
          {'paint': 0xFFF4F1E6, 'paint2': 0xFFE8742A},
        ],
        view: 'top',
      ),
      PaintRow(
        'Carbon bonnet',
        'Second paint finish: Carbon weave, with the bonnet two-tone.',
        {'twoTone': 'bonnet', 'finish2': 'carbon'},
        colorSets: [
          {'paint': 0xFFF4F1E6, 'paint2': 0xFF202226},
          {'paint': 0xFFC8302C, 'paint2': 0xFF202226},
          {'paint': 0xFF2848C8, 'paint2': 0xFF2848C8},
        ],
        view: 'top',
      ),
      PaintRow(
        'Carbon roof',
        'The same weave with the roof two-tone.',
        {'twoTone': 'roof', 'finish2': 'carbon'},
        colorSets: [
          {'paint': 0xFFF2D640, 'paint2': 0xFF202226},
          {'paint': 0xFF40C8A0, 'paint2': 0xFF202226},
          {'paint': 0xFFD8306C, 'paint2': 0xFFD8306C},
        ],
        view: 'top',
      ),
      PaintRow(
        'Satin lower half on a gloss car',
        'Second paint finish: Satin, with the lower-half two-tone.',
        {'twoTone': 'halves', 'finish2': 'satin', 'finish': 'metallic'},
        colorSets: [
          {'paint': 0xFF8FD8E8, 'paint2': 0xFF202226},
          {'paint': 0xFFE8742A, 'paint2': 0xFF5A1830},
        ],
      ),
    ],
  ),
];
