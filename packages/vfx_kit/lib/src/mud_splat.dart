// Mud splatter textures (EXPORTS.md, Effects: Mud splatter): every one
// of the paint splatters again as mud, by the same number.
//
// Mud is not paint: it lands in lumps, holds no strings (they break into
// crumbs), its water runs out of it in thin trails and leaves grit, it
// throws specks all round, and it dries pale and cracks where it is
// thick. The recipes are the paint's (paint_library.dart); [_Pad.mud]
// makes them behave so.
part of 'spatter.dart';

/// The kinds of mud splatter: the paint's, in mud's words.
const mudGroupLabels = {
  PaintGroup.blob: 'Clods and drops',
  PaintGroup.string: 'Trails of crumbs',
  PaintGroup.web: 'Broken-up throws',
  PaintGroup.run: 'Slumps and muddy runs',
  PaintGroup.burst: 'Splashes',
  PaintGroup.drive: 'Driven through: sheets and side throws',
  PaintGroup.wheel: 'Off a wheel, and tyre tracks',
  PaintGroup.wind: 'Drawn back by the wind',
  PaintGroup.pool: 'Puddles',
  PaintGroup.toon: 'Cartoon',
};

const _mudLabels = [
  'One fat clod', 'Clod dropped from high up', 'Two clods run together',
  'Handful of clods', 'Drops, big and small', 'Fine specks',
  'Slap of mud thrown flat', //
  'Long trail of crumbs', 'Trail curling in loops', 'Whipped S of mud',
  'Trail of lumps', 'Tangle of flicked trails',
  'Three flicks side by side', //
  'Splash broken up all round', 'Torn sheet, more holes than mud',
  'Crumbs between two clods', 'Broken-up throw one way',
  'Fine crumbs over drops', //
  'One long muddy run', 'Row of short runs', 'Curtain of mud coming down',
  'Splash on a wall, running', 'Clods, each with its own run',
  'Runs that met on the way down', 'Thrown line of mud, dripping', //
  'Mud hole burst: a coat, then clods', 'Mud hole burst to one side',
  'Big round splash', 'Splash with long arms', 'Ring left round a hole',
  'Far edge of a splash: clods alone', 'Two splashes, one over the other', //
  'Hit head on: a coat driven back',
  'Thrown up along the side, off the '
      'front wheel',
  'Sheet thrown up, torn into fingers',
  'Slopped over a bonnet and drawn back', 'Mud hole driven through',
  'Low wash along a sill', //
  'Fan thrown up behind a wheel', 'Flung round a wheel arch',
  'Spun off a wheel, all round', 'Streaks thrown straight back',
  'Muddy tyre track',
  'Muddy tyre track running out',
  'Tyre skidded '
      'through mud', //
  'Clod drawn back in one tail', 'Clod drawn back in rivulets',
  'Drops all streaking back', 'Wet coat combed back',
  'Drops creeping back, leaving crumbs', 'Spread up a windscreen in a fan', //
  'Mud puddle',
  'Slopped out, spreading one way',
  'Thick mud, folded on '
      'itself',
  'Puddle with arms finding their way out', //
  'Cartoon mud splat', 'Cartoon mud burst with fat arms',
  'Cartoon mud drops', 'Cartoon mud dripping down',
  'Cartoon mud thrown one way', 'Cartoon mud puddle',
];

/// Every mud splatter: number n is paint splatter n in mud.
final List<PaintSplat> mudLibrary = [
  for (final (i, s) in paintLibrary.indexed)
    PaintSplat._(
      s.id.replaceFirst('paint_', 'mud_'),
      s.group,
      _mudLabels[i],
      s.surfaces,
      s._paint,
      width: s.width,
      height: s.height,
      across: s.across,
      lay: s.lay,
      mud: true,
    ),
];

/// The mud splatter with the id [id].
PaintSplat mudSplatNamed(String id) => mudLibrary.firstWhere((s) => s.id == id);

/// The built-in muds, by name: wet, dark with a little shine; dried, pale
/// and dusty.
const mudColours = [
  PaintTones(
    name: 'brown',
    thin: 0x5A432F,
    light: 0x6E5239,
    body: 0x4E3826,
    shade: 0x30211A,
    shine: 0xA08C74,
    outline: 0x1C130E,
    driedThin: 0x9A8260,
    driedLight: 0xB89E78,
    driedBody: 0x967C5A,
    driedShade: 0x6C563C,
  ),
  PaintTones(
    name: 'black',
    thin: 0x3A342E,
    light: 0x4A433B,
    body: 0x2E2924,
    shade: 0x1A1714,
    shine: 0x8C8880,
    outline: 0x0E0C0A,
    driedThin: 0x6E675C,
    driedLight: 0x888072,
    driedBody: 0x686154,
    driedShade: 0x464037,
  ),
  PaintTones(
    name: 'red',
    thin: 0x8A4426,
    light: 0xA8542E,
    body: 0x7E3A1E,
    shade: 0x542412,
    shine: 0xD8A080,
    outline: 0x2E130A,
    driedThin: 0xB87850,
    driedLight: 0xD09468,
    driedBody: 0xB06E46,
    driedShade: 0x824A2C,
  ),
  PaintTones(
    name: 'grey',
    thin: 0x66645C,
    light: 0x7C7A70,
    body: 0x5A5850,
    shade: 0x3C3A34,
    shine: 0xB4B4AC,
    outline: 0x201F1B,
    driedThin: 0xA6A294,
    driedLight: 0xC2BEB0,
    driedBody: 0xA09C8E,
    driedShade: 0x74705F,
  ),
];

/// [tones] dried: cracked where the mud lies thick, the cracks in
/// [PaintTone.outline].
Uint8List _cracked(PaintSplat s, Uint8List tones) {
  final w = s.width, h = s.height, out = Uint8List.fromList(tones);
  final seed = _seedOf(s.id) + 77, cell = math.min(w, h) >= 128 ? 11.0 : 9.0;
  bool thick(int x, int y) {
    for (final (ox, oy) in const [(0, 0), (-2, 0), (2, 0), (0, -2), (0, 2)]) {
      final xx = x + ox, yy = y + oy;
      if (xx < 0 || yy < 0 || xx >= w || yy >= h) continue;
      if (tones[yy * w + xx] < PaintTone.light) return false;
    }
    return true;
  }

  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (!thick(x, y)) continue;
      // (Not everywhere: where it was wettest and lies deepest.)
      if (_noise(x / 22, y / 22, seed) < 0.36) continue;
      final gx = x / cell, gy = y / cell;
      final cx = gx.floor(), cy = gy.floor();
      var f1 = 9.0, f2 = 9.0;
      for (var oy = -1; oy <= 1; oy++) {
        for (var ox = -1; ox <= 1; ox++) {
          final px = cx + ox + 0.14 + 0.72 * _hash2(cx + ox, cy + oy, seed + 3);
          final py = cy + oy + 0.14 + 0.72 * _hash2(cx + ox, cy + oy, seed + 5);
          final d = math.sqrt((gx - px) * (gx - px) + (gy - py) * (gy - py));
          if (d < f1) {
            f2 = f1;
            f1 = d;
          } else if (d < f2) {
            f2 = d;
          }
        }
      }
      if (f2 - f1 < 0.09) out[y * w + x] = PaintTone.outline;
    }
  }
  return out;
}

/// How mud moves and what it leaves, in millimetres, metres and metres a
/// second: what a layer of mud on a car or a wall can be laid by.
///
/// What mud holds runs from under 1 Pa (muddy water) to 500 Pa (stiff):
/// two of them here, the thick mud that sticks and the watery part that
/// runs out of it. The tables are judged by eye, not measured.
abstract final class MudFlow {
  /// kg/m3, and the stress each holds without moving, in Pa.
  static const density = 1700.0, holds = 60.0;
  static const wateryDensity = 1200.0, wateryHolds = 3.0;

  /// The thickest coat that stays put on a face leaning [slope] degrees
  /// (90: upright), in mm. Thicker slumps ([watery]: runs).
  static double stays([double slope = 90, bool watery = false]) =>
      (watery ? wateryHolds : holds) /
      ((watery ? wateryDensity : density) *
          9.81 *
          math.max(0.02, math.sin(slope * math.pi / 180))) *
      1000;

  /// How many times wider than the clod its mark is: a clod of thick mud
  /// landing at [speed] m/s. (It hardly spreads when it is slow.)
  static double spreads(double speed) =>
      (0.6 * math.pow(density * speed * speed / holds, 0.2)).toDouble().clamp(
        1.2,
        4.0,
      );

  /// How thick the mark of a clod [mm] across lies, in mm.
  static double liesThick(double mm, double speed) {
    final b = spreads(speed);
    return 2 / 3 * mm / (b * b);
  }

  /// The biggest clods off a tyre turning at [speed] m/s, in mm (the
  /// specks among them are 1 to 4 mm).
  static double offTyre(double speed) =>
      (250 / math.max(1, speed)).clamp(5, 50).toDouble();

  /// How high a wheel turning at [speed] m/s could throw it, in metres,
  /// with nothing in the way.
  static double throws(double speed) => speed * speed / (2 * 9.81);

  /// Mud thinner than this dries whole; thicker it cracks into pieces
  /// about [crackTimes] its thickness across (mm).
  static const cracksFrom = 2.0, crackTimes = 3.0;

  /// What lies up a car's side beside and behind a wheel, by height above
  /// the ground (`metres`): `cover` (the share of the surface muddy),
  /// `thick` (mm) and `clod` (mm across, smallest and biggest).
  static const layBy = [
    (metres: 0.2, cover: 0.95, thick: 4.0, clod: (15, 60)),
    (metres: 0.4, cover: 0.7, thick: 2.5, clod: (8, 45)),
    (metres: 0.6, cover: 0.4, thick: 1.5, clod: (5, 30)),
    (metres: 0.8, cover: 0.2, thick: 0.8, clod: (3, 18)),
    (metres: 1.0, cover: 0.08, thick: 0.4, clod: (2, 10)),
    (metres: 1.3, cover: 0.02, thick: 0.2, clod: (1, 5)),
    (metres: 1.6, cover: 0.0, thick: 0.0, clod: (0, 0)),
  ];

  /// How much of that is left this far behind the wheel (metres).
  static const behind = [(0.0, 1.0), (0.5, 0.8), (1.0, 0.5), (2.0, 0.2)];

  /// The cover (0..1) and thickness (mm) [metres] above the ground.
  static ({double cover, double thick}) layAt(double metres) {
    for (var i = 0; i + 1 < layBy.length; i++) {
      final a = layBy[i], b = layBy[i + 1];
      if (metres > b.metres) continue;
      final f = ((metres - a.metres) / (b.metres - a.metres)).clamp(0.0, 1.0);
      return (
        cover: a.cover + (b.cover - a.cover) * f,
        thick: a.thick + (b.thick - a.thick) * f,
      );
    }
    return (cover: 0, thick: 0);
  }

  static Map<String, Object?> toJson() => {
    'about':
        'worked out for thick mud and the muddy water that runs out of it, '
        'and judged by eye; lengths in mm unless they say metres',
    for (final (name, watery) in [
      ('staysThick', false),
      ('wateryStaysThick', true),
    ])
      name: {
        for (final d in [90, 60, 30, 10])
          '$d': PaintFlow._r(stays(d.toDouble(), watery)),
      },
    'marks': [
      for (final mm in [10.0, 30.0, 50.0])
        for (final v in [5.0, 10.0, 20.0])
          {
            'clod': mm,
            'speed': v,
            'across': PaintFlow._r(mm * spreads(v)),
            'thick': PaintFlow._r(liesThick(mm, v)),
          },
    ],
    'offTyre': [
      for (final v in [5.0, 10.0, 20.0, 30.0])
        {'speed': v, 'clod': PaintFlow._r(offTyre(v))},
    ],
    'cracks': {'from': cracksFrom, 'timesThick': crackTimes},
    'upASide': [
      for (final l in layBy)
        {
          'metres': l.metres,
          'cover': l.cover,
          'thick': l.thick,
          'clod': [l.clod.$1, l.clod.$2],
        },
    ],
    'behindWheel': [
      for (final (m, k) in behind) {'metres': m, 'times': k},
    ],
  };
}

// ------------------------------------------------------------- export

/// The data file's name in a folder of mud splatters.
const mudDataFile = 'mud_splatter.json';

/// What the data file says (EXPORTS.md, Effects: Mud splatter).
Map<String, Object?> mudJson({List<PaintTones>? colours}) => _splatJson(
  'mud-splatter/1',
  mudLibrary,
  colours ?? mudColours,
  (g) => mudGroupLabels[g]!,
  MudFlow.toJson(),
);

/// Every file of the mud set, by name, as [paintFiles] gives the paint's.
Map<String, List<int>> mudFiles(
  List<int> Function(FxImage) png, {
  List<PaintTones>? colours,
  List<int> Function(String json)? text,
}) => {
  ..._splatFiles(mudLibrary, colours ?? mudColours, png),
  mudDataFile: (text ?? (String j) => j.codeUnits)(
    _encode(mudJson(colours: colours)),
  ),
};
