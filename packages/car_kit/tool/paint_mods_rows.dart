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
  });
  final String name, note, view;
  final Map<String, String> parts, texts;
  final Map<String, int> colors;
  final List<Map<String, int>> colorSets;
  final List<String> views;

  Map<String, int> colorsFor(int i) =>
      colorSets.isEmpty ? colors : {...colors, ...colorSets[i % colorSets.length]};
  String viewFor(int i) => views.isEmpty ? view : views[i % views.length];
}

class PaintSheet {
  const PaintSheet(this.id, this.heading, this.intro, this.rows);
  final String id, heading, intro;
  final List<PaintRow> rows;
}

const _mixed = ['', 'side', 'rear', 'top', '', 'rearLeft', 'side', 'top', 'left'];

const paintModSheets = [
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
        views: ['', 'side', 'rear', '', 'side', 'front', '', 'side', 'rearLeft'],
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
];
