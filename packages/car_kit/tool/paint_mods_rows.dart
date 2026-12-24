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
];
