/// Tyre tracks in snow by what lies under it: a thin fall of snow (a few
/// centimetres) on asphalt, concrete, brick, wood, dirt, grass, gravel or
/// sand, which a tyre presses through to the ground, and the two hard
/// winter grounds, packed snow and ice. (Deep snow, where a tyre never
/// reaches the ground, is the `snow` set; churned grey slush is `slush`.)
///
/// Where the tread pressed hardest the ground shows, wet; its grooves
/// leave snow standing, squeezed grey-blue; the snow it pushed aside lies
/// heaped beside it. A locked or spinning wheel clears its whole width,
/// and on soft ground it digs that ground up into the snow.
part of 'marks.dart';

/// The snow tracks' sets, by the ground under the snow.
const snowSets = <SkidSet>[
  SkidSet(
    'snowAsphalt',
    'Snow on asphalt',
    'Thin snow on a road, pressed through to the wet black asphalt',
    _hard,
    margin: 8,
  ),
  SkidSet(
    'snowConcrete',
    'Snow on concrete',
    'Thin snow on concrete, paving or stone, pressed through to the wet '
        'grey',
    _hard,
    margin: 8,
  ),
  SkidSet(
    'snowBrick',
    'Snow on brick',
    'Thin snow on brick or red tiles, pressed through to the wet red',
    _hard,
    margin: 8,
  ),
  SkidSet(
    'snowWood',
    'Snow on wood',
    'Thin snow on boards, pressed through to the wet wood',
    _hard,
    margin: 8,
  ),
  SkidSet(
    'snowDirt',
    'Snow on dirt',
    'Thin snow on earth: brown ruts, mud dug up into the snow beside them',
    _softMarks,
    margin: 8,
  ),
  SkidSet(
    'snowGrass',
    'Snow on grass',
    'Thin snow on grass: flattened winter grass as it rolls, torn to the '
        'dirt when it skids',
    _softMarks,
    margin: 8,
  ),
  SkidSet(
    'snowGravel',
    'Snow on gravel',
    'Thin snow on gravel: the wet stones showing, some thrown onto the '
        'snow',
    _softMarks,
    margin: 8,
  ),
  SkidSet(
    'snowSand',
    'Snow on sand',
    'Thin snow on sand: damp brown sand showing in the ruts',
    _softMarks,
    margin: 8,
  ),
  SkidSet(
    'snowPacked',
    'Packed snow',
    'Hard trodden snow: a shallow print, polished to a blue shine where a '
        'wheel slides',
    _hard,
    margin: 8,
  ),
  SkidSet(
    'ice',
    'Ice',
    'Ice: a print in powdery frost, white scrapes and scratches where a '
        'wheel slides',
    _hard,
  ),
];

final _snowTones = <String, _Tones>{
  'snowAsphalt': (f, x, y, m) =>
      _snowOver(f, x, y, m, ground: const [0x24272E, 0x30343C, 0x454A54]),
  'snowConcrete': (f, x, y, m) =>
      _snowOver(f, x, y, m, ground: const [0x6A6C70, 0x7E8084, 0x929498]),
  'snowBrick': (f, x, y, m) =>
      _snowOver(f, x, y, m, ground: const [0x6A3228, 0x824034, 0x985040]),
  'snowWood': (f, x, y, m) =>
      _snowOver(f, x, y, m, ground: const [0x4C3626, 0x624630, 0x78583C]),
  'snowDirt': (f, x, y, m) => _snowOver(
    f,
    x,
    y,
    m,
    ground: const [0x35261B, 0x4C3628, 0x644834],
    dug: const [0x4C3628, 0x6E5036],
  ),
  'snowGrass': (f, x, y, m) => m == SkidMark.print || m == SkidMark.flat
      ? _snowOver(f, x, y, m, ground: const [0x3C4A28, 0x506034, 0x6C7844])
      : _snowOver(
          f,
          x,
          y,
          m,
          ground: const [0x3E2C1E, 0x563C28, 0x505A30],
          dug: const [0x563C28, 0x4C5A2E],
        ),
  'snowGravel': (f, x, y, m) => _snowOver(
    f,
    x,
    y,
    m,
    ground: const [0x4A463F, 0x6E685E, 0x9A948A],
    dug: const [0x5A5650, 0x8A847A],
    stony: true,
  ),
  'snowSand': (f, x, y, m) => _snowOver(
    f,
    x,
    y,
    m,
    ground: const [0x6E5838, 0x86704A, 0x9E885E],
    dug: const [0x86704A, 0xA89068],
  ),
  'snowPacked': (f, x, y, m) {
    if (!f.track) {
      if (f.bit) return _argb(0xFFFFFF, 0.9);
      return f.pile > 0.55 ? _argb(0xF6F9FE, 0.7) : 0;
    }
    if (f.press <= 0.02) return 0;
    // (A sliding wheel polishes it.)
    final slid = m != SkidMark.print && m != SkidMark.flat;
    final k = _pick(f.press, 4, x, y);
    if (m == SkidMark.rimScrape) {
      return k >= 2 ? _argb(0x6E86A8, 0.75) : _argb(0xFFFFFF, 0.6);
    }
    if (slid && k == 3 && _vnoise(x, y, 16, 2, 171) > 0.74) {
      return _argb(0xF4FAFF, 0.85);
    }
    return switch (k) {
      0 => _argb(0xF2F6FC, 0.35),
      1 => _argb(0xB4C2DA, 0.5),
      2 => _argb(slid ? 0x94AACA : 0xA0B0CC, 0.6),
      _ => _argb(slid ? 0x7E9AC0 : 0x8A9CBC, 0.72),
    };
  },
  'ice': (f, x, y, m) {
    if (!f.track) return f.bit ? _argb(0xF6FBFF, 0.9) : 0;
    if (f.press <= 0.04) return 0;
    final k = _pick(f.press, 4, x, y);
    if (m == SkidMark.print || m == SkidMark.scuff || m == SkidMark.flat) {
      // (The tread's print in the frost on it.)
      return k == 0 ? 0 : _argb(0xEAF4FC, const [0.0, 0.3, 0.45, 0.62][k]);
    }
    if (m == SkidMark.rimScrape) {
      return k >= 3
          ? _argb(0xFFFFFF, 0.95)
          : k == 2
          ? _argb(0x5E9CC0, 0.7)
          : _argb(0xEAF4FC, 0.6);
    }
    // (Scraped: fine white scratches along it, melted clear between.)
    final line = _hash(0, y, 173) * 0.6 + _vnoise(x, y, 16, 1, 175) * 0.4;
    if (line > 0.62 - 0.12 * k) return _argb(0xFFFFFF, 0.45 + 0.13 * k);
    return k == 0 ? 0 : _argb(0x6CAACC, 0.12 + 0.1 * k);
  },
};

/// Thin snow's tones over a [ground] (dark, body, light, all wet): what
/// the tyre cleared, what it squeezed and what it heaped beside itself.
/// [dug]: what a slipping wheel throws up out of a soft ground.
int _snowOver(
  _Mark f,
  int x,
  int y,
  SkidMark mark, {
  required List<int> ground,
  List<int>? dug,
  bool stony = false,
}) {
  final slid = mark != SkidMark.print && mark != SkidMark.scuff;
  int bare() {
    // (The ground's own grain.)
    final n = stony
        ? _hash(x ~/ 2, y ~/ 2, 177)
        : 0.6 * _vnoise(x, y, 4, 3, 179) + 0.4 * _hash(x, y, 181);
    return ground[n < 0.36
        ? 0
        : n < 0.72
        ? 1
        : 2];
  }

  if (f.track) {
    if (f.press <= 0.02) return 0;
    final k = _pick(f.press, 4, x, y);
    if (k == 0) return _argb(0xD0DAEA, 0.75);
    // (Snow left squeezed grey in the shallower parts, and in scraps in
    // the rest.)
    final left = _vnoise(x, y, 8, 3, 183);
    if (k == 1) {
      return left > 0.42 ? _argb(0xA8B4C8, 0.9) : _argb(bare(), 0.85);
    }
    if (left > (slid ? 0.9 : 0.84)) return _argb(0xBCC6D6, 0.9);
    return _argb(bare(), k == 2 ? 0.88 : 0.96);
  }
  if (f.bit) {
    if (dug != null && _hash(x, y, 185) < (slid ? 0.75 : 0.3)) {
      return _argb(dug[_hash(x, y, 187) < 0.5 ? 0 : 1], 1);
    }
    return _argb(_hash(x, y, 189) < 0.6 ? 0xFFFFFF : 0xD4DEEE, 1);
  }
  if (f.pile <= 0.08) return 0;
  // (A slipping wheel's heap has the ground in it.)
  if (dug != null && slid && f.pile > 0.2 && _vnoise(x, y, 4, 3, 191) > 0.66) {
    return _argb(dug[_hash(x, y, 187) < 0.5 ? 0 : 1], 0.95);
  }
  return switch (_pick(f.pile, 3, x, y)) {
    0 => 0,
    1 => _argb(0xA8B6D2, 0.7),
    _ => _argb(0xFFFFFF, 0.92),
  };
}
