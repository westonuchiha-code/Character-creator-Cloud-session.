part of 'street_objects.dart';

// The scrapyard's junk (group `Industrial`), four plain models with
// colourways, made of the Car Creator's own parts:
//
//   spHeapBig   scrapped cars and their parts in a heap, 9 x 6 m, 3.5 m
//               high
//   spHeap      a smaller one over one flattened car, 4 x 4 m, over a
//               person's head
//   spPanels    doors and bonnets sorted in piles, more leaning on them
//   spTyres     stacks of old tyres, the tallest over a person's head
//
// The heaps are piled up by car_kit's tool/scrap_heaps_test.dart from
// nine cars, each in its own paint, beat up, damaged or wrecked, every
// part lying on what is under it, with its own painted picture: dents,
// scrapes, rust and dirt (scrap_heaps.g.dart). A colourway repaints six
// of the nine.
//
// The panels are plain coloured shapes (scrap_parts.g.dart, written by
// car_kit's tool/scrap_parts_test.dart) in three paints (body, trim,
// accent), bare steel (metal) and rubber; the tyres are all bare rubber
// until a colourway paints them.

const _spEarth = 0xFF5E4833;
const _spA = 0xFFE0A81E, _spB = 0xFF2A8C86, _spC = 0xFFB8443A;
const _spSteel = 0xFF8E9298, _spPale = 0xFFD8D4C8;
const _spRubber = 0xFF26262A, _spCore = 0xFF3E3632;

/// The stacks' tyres that a colourway can paint: rubber like the rest (a
/// hair off, so that each is a colour of its own to change).
const _spRubberB = 0xFF26262B, _spRubberC = 0xFF27262A;

/// Loose triangles by colour, made into one mesh a colour.
class _Scrap {
  final _pos = <int, List<double>>{};

  void tri(int c, Vector3 a, Vector3 b, Vector3 d) =>
      (_pos[c] ??= []).addAll([a.x, a.y, a.z, b.x, b.y, b.z, d.x, d.y, d.z]);

  /// Car part [kind] in [paint], turned by [q], its middle at [at].
  void part(String kind, int paint, Vector3 at, Quaternion q) {
    final (corners, faces) = scrapParts[kind]!;
    final m = Matrix4.compose(at, q, Vector3.all(1));
    final v = [
      for (var i = 0; i < corners.length; i += 3)
        m.transform3(
          Vector3(
            corners[i] / 1000,
            corners[i + 1] / 1000,
            corners[i + 2] / 1000,
          ),
        ),
    ];
    final colours = [paint, _spRubber, _spSteel, _spPale];
    for (final (s, idx) in faces.indexed) {
      for (var i = 0; i < idx.length; i += 3) {
        tri(colours[s], v[idx[i]], v[idx[i + 1]], v[idx[i + 2]]);
      }
    }
  }

  /// A tyre without its wheel, its axle along [q]'s y, its middle at
  /// [at].
  /// [under]: another lies on it in a stack, so its inside and its
  /// underside are never seen.
  void tyre(
    Vector3 at,
    Quaternion q, {
    double r = 0.31,
    double w = 0.2,
    bool under = false,
    int c = _spRubber,
  }) {
    const n = 10;
    final m = Matrix4.compose(at, q, Vector3.all(1));
    Vector3 p(int i, double rr, double y) {
      final a = i * 2 * math.pi / n;
      return m.transform3(Vector3(math.cos(a) * rr, y, math.sin(a) * rr));
    }

    // (Round its section: tread, side, inside, side.)
    final ring = [
      (r - 0.045, -w / 2),
      (r, -w / 2 + 0.045),
      (r, w / 2 - 0.045),
      (r - 0.045, w / 2),
      (r * 0.6, w / 2),
      (r * 0.6, -w / 2),
    ];
    for (var i = 0; i < n; i++) {
      for (var k = 0; k < (under ? 4 : 6); k++) {
        final (r0, y0) = ring[k];
        final (r1, y1) = ring[(k + 1) % 6];
        final a = p(i, r0, y0), b = p(i, r1, y1);
        final e = p(i + 1, r1, y1), d = p(i + 1, r0, y0);
        tri(c, a, b, e);
        tri(c, a, e, d);
      }
    }
  }

  void into(ShapeKit k) {
    for (final e in _pos.entries) {
      final p = e.value, n = p.length ~/ 3;
      final nor = Float32List(p.length), uv = Float32List(n * 2);
      for (var t = 0; t < p.length; t += 9) {
        Vector3 at(int i) => Vector3(p[t + i], p[t + i + 1], p[t + i + 2]);
        final a = at(0);
        final f = (at(3) - a).cross(at(6) - a);
        if (f.length > 1e-12) f.normalize();
        for (var i = 0; i < 3; i++) {
          final o = t + i * 3;
          nor[o] = f.x;
          nor[o + 1] = f.y;
          nor[o + 2] = f.z;
          // (Laid on from the side it faces most.)
          final (u, v) = f.y.abs() > f.x.abs() && f.y.abs() > f.z.abs()
              ? (p[o], p[o + 2])
              : f.x.abs() > f.z.abs()
              ? (p[o + 2], p[o + 1])
              : (p[o], p[o + 1]);
          uv[o ~/ 3 * 2] = u / 0.6;
          uv[o ~/ 3 * 2 + 1] = v / 0.6;
        }
      }
      k.mesh(
        Mesh(
          positions: Float32List.fromList(p),
          normals: nor,
          uvs: uv,
          indices: Uint32List.fromList([for (var i = 0; i < n; i++) i]),
        ),
        e.key,
        tex: _tex(
          const {_spRubber, _spRubberB, _spRubberC}.contains(e.key)
              ? 'rubber'
              : e.key == _spSteel || e.key == _spCore
              ? 'gunmetal'
              : 'enamel',
        ),
        map: const TexMap.mesh(),
      );
    }
  }
}

/// A heap of real scrapped car parts (scrap_heaps.g.dart, written by
/// car_kit's tool/scrap_heaps_test.dart): its pictures, one a car's paint
/// and one for all the rest, each with the triangles on it, and the bare
/// earth it lies on.
class ScrapHeap {
  ScrapHeap(this.pages, this.earth);

  /// Width, height, texels (15-bit) and triangles (a corner: x, y, z in
  /// fifths of a millimetre, then its place on the picture in 32nds of a
  /// texel; both zlib, then base64), by picture.
  final List<(int, int, String, String)> pages;

  /// Millimetres, nine a triangle.
  final List<int> earth;

  static Uint8List _open(String data) =>
      Uint8List.fromList(zlib.decode(base64Decode(data)));

  /// Its pictures by id, [name] first.
  Map<String, RoomTexture> textures(String name) => {
    for (final (i, (w, h, px, _)) in pages.indexed)
      '$name$i': RoomTexture.made('$name$i', w, h, () {
        final c = _open(px).buffer.asUint16List();
        int up(int v) => (v & 31) * 255 ~/ 31;
        return Uint32List.fromList([
          for (final v in c)
            0xFF000000 | up(v >> 10) << 16 | up(v >> 5) << 8 | up(v),
        ]);
      }),
  };

  void into(ShapeKit k, String name) {
    for (final (i, (w, h, _, data)) in pages.indexed) {
      final d = _open(data).buffer.asInt16List();
      final n = d.length ~/ 5;
      final pos = Float32List(n * 3), uv = Float32List(n * 2);
      for (var c = 0; c < n; c++) {
        for (var a = 0; a < 3; a++) {
          pos[c * 3 + a] = d[c * 5 + a] / 5000;
        }
        uv[c * 2] = d[c * 5 + 3] / 32 / w;
        uv[c * 2 + 1] = d[c * 5 + 4] / 32 / h;
      }
      k.mesh(
        _flatMesh(pos, uv),
        0xFFFFFFFF,
        tex: '$name$i',
        map: const TexMap.mesh(),
      );
    }
    final pos = Float32List.fromList([for (final v in earth) v / 1000]);
    k.mesh(
      _flatMesh(
        pos,
        Float32List.fromList([
          for (var c = 0; c < pos.length; c += 3) ...[pos[c], pos[c + 2]],
        ]),
      ),
      _spEarth,
      tex: _tex('np_rock'),
      map: const TexMap.mesh(),
    );
  }
}

/// Loose triangles, each with its own flat normal.
Mesh _flatMesh(Float32List pos, Float32List uv) {
  final nor = Float32List(pos.length);
  for (var t = 0; t < pos.length; t += 9) {
    Vector3 at(int i) => Vector3(pos[t + i], pos[t + i + 1], pos[t + i + 2]);
    final f = (at(3) - at(0)).cross(at(6) - at(0));
    if (f.length > 1e-12) f.normalize();
    for (var i = 0; i < 9; i += 3) {
      nor[t + i] = f.x;
      nor[t + i + 1] = f.y;
      nor[t + i + 2] = f.z;
    }
  }
  return Mesh(
    positions: pos,
    normals: nor,
    uvs: uv,
    indices: Uint32List.fromList([for (var i = 0; i < pos.length ~/ 3; i++) i]),
  );
}

/// The heaps' pictures (spread into roomTextures).
final scrapTextures = <String, RoomTexture>{
  ..._heapBig.textures('sp_big'),
  ..._heapSmall.textures('sp_small'),
};

void _spHeapBig(ShapeKit k) => _heapBig.into(k, 'sp_big');
void _spHeap(ShapeKit k) => _heapSmall.into(k, 'sp_small');

/// Bonnets in one pile, doors in another, a few more leaning on them.
void _spPanels(ShapeKit k) {
  final rnd = math.Random(3);
  final out = _Scrap();
  final flat = Quaternion.axisAngle(Vector3(1, 0, 0), -math.pi / 2);
  const paints = [_spA, _spC, _spB, _spPale, _spA, _spSteel, _spB, _spC];
  Quaternion askew() =>
      Quaternion.axisAngle(Vector3(0, 1, 0), (rnd.nextDouble() - 0.5) * 0.3);
  for (var i = 0; i < 13; i++) {
    out.part(
      'bonnet',
      paints[i % 8],
      Vector3(-0.85, 0.1 + i * 0.075, -0.05),
      askew(),
    );
  }
  for (var i = 0; i < 7; i++) {
    out.part(
      'door',
      paints[(i + 3) % 8],
      Vector3(0.55, 0.08 + i * 0.16, -0.05),
      askew() * flat,
    );
  }
  // (Leaning on the doors' pile from the right, their feet on the
  // ground.)
  for (var i = 0; i < 2; i++) {
    const lean = 0.3;
    out.part(
      'door',
      i == 0 ? _spC : _spA,
      Vector3(1.27 + i * 0.17 - 0.0, 0.565, -0.05 + i * 0.06),
      Quaternion.axisAngle(Vector3(0, 0, 1), lean) *
          Quaternion.axisAngle(Vector3(0, 1, 0), math.pi / 2),
    );
  }
  out.into(k);
}

/// Four stacks of old tyres, each a little crooked, one against them.
void _spTyres(ShapeKit k) {
  final rnd = math.Random(8);
  final out = _Scrap();
  // (Painted in no strict order, as they were thrown on.)
  const paints = [_spRubber, _spRubberB, _spRubber, _spRubberC, _spRubberB];
  var on = 0;
  for (final (x, z, n) in const [
    (-0.62, -0.33, 11),
    (0.04, -0.36, 9),
    (0.68, -0.32, 10),
    (-0.3, 0.3, 6),
  ]) {
    for (var i = 0; i < n; i++) {
      out.tyre(
        Vector3(
          x + (rnd.nextDouble() - 0.5) * 0.06,
          0.1 + i * 0.203,
          z + (rnd.nextDouble() - 0.5) * 0.06,
        ),
        Quaternion.axisAngle(Vector3(0, 1, 0), rnd.nextDouble()),
        under: i < n - 1,
        c: paints[on++ % paints.length],
      );
    }
    // (Dark down the hole: the one below the top is shut.)
    final y = (n - 1) * 0.203;
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4, b = a + math.pi / 4;
      out.tri(
        _spCore,
        Vector3(x, y, z),
        Vector3(x + math.cos(b) * 0.22, y, z + math.sin(b) * 0.22),
        Vector3(x + math.cos(a) * 0.22, y, z + math.sin(a) * 0.22),
      );
    }
  }
  out.tyre(
    Vector3(0.56, 0.31, 0.22),
    Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2 - 0.22),
    c: _spRubberC,
  );
  out.into(k);
}

/// The scrapyard's junk (see the top of scrap_props.dart).
final scrapObjects = <RoomObjectType>[
  RoomObjectType(
    'spHeapBig',
    'Scrap heap, big',
    'Industrial',
    18,
    12,
    3.5,
    _spHeapBig,
  ),
  RoomObjectType('spHeap', 'Scrap heap', 'Industrial', 8, 8, 2.2, _spHeap),
  RoomObjectType(
    'spPanels',
    'Piles of car panels',
    'Industrial',
    7,
    3,
    1.15,
    _spPanels,
  ),
  RoomObjectType(
    'spTyres',
    'Stacks of old tyres',
    'Industrial',
    4,
    3,
    2.3,
    _spTyres,
  ),
];

const _spSlots = <ColourSlot>[
  ColourSlot('body', [_spA]),
  ColourSlot('trim', [_spB]),
  ColourSlot('accent', [_spC]),
  ColourSlot('metal', [_spSteel]),
];

/// A heap's nine paints, three cars a slot: a colourway paints the first
/// three slots and leaves the rest of the cars as they came.
List<ColourSlot> _heapSlots(String name) => [
  for (final (slot, cars) in const [
    ('body', [2, 5]),
    ('trim', [1, 8]),
    ('accent', [0, 3]),
    ('metal', [4, 6, 7]),
  ])
    ColourSlot(
      slot,
      const [_spSteel],
      textures: {for (final c in cars) '$name$c'},
    ),
];

final _scrapSlots = <String, List<ColourSlot>>{
  'spHeapBig': _heapSlots('sp_big'),
  'spHeap': _heapSlots('sp_small'),
  'spPanels': _spSlots,
  'spTyres': [
    ColourSlot('body', [_spRubber]),
    ColourSlot('trim', [_spRubberB]),
    ColourSlot('accent', [_spRubberC]),
  ],
};

final _spWays = [
  _way(
    'grape',
    'Grape, lime and pink',
    body: 0xFF6A48A8,
    trim: 0xFF8ACC2E,
    accent: 0xFFE0508C,
    metal: _spSteel,
  ),
  _way(
    'cobalt',
    'Cobalt, orange and cream',
    body: 0xFF2E5CC8,
    trim: 0xFFE8742A,
    accent: 0xFFE8DCC0,
    metal: _spSteel,
  ),
  _way(
    'rusted',
    'Rusted through',
    body: 0xFF8A4A30,
    trim: 0xFF6A5A4A,
    accent: 0xFFA8643A,
    metal: 0xFF7A6A60,
    muted: true,
  ),
];

final _scrapWays = <String, List<RoomColourway>>{
  'spHeapBig': _spWays,
  'spHeap': _spWays,
  'spPanels': _spWays,
  'spTyres': [
    _way(
      'trackside',
      'Painted for the track: red and white',
      body: _spRubber,
      trim: 0xFFF2EEE2,
      accent: 0xFFE0342E,
    ),
    _way(
      'playground',
      'Turquoise, hot pink and lemon',
      body: 0xFF1FA8A4,
      trim: 0xFFF05A9C,
      accent: 0xFFF6D83C,
    ),
    _way(
      'grape',
      'Grape and lime on black',
      body: _spRubber,
      trim: 0xFF7A4CC0,
      accent: 0xFF9ADA34,
    ),
    _way(
      'dusty',
      'Dusty',
      body: 0xFF4A4642,
      trim: 0xFF4A4642,
      accent: 0xFF4A4642,
      muted: true,
    ),
  ],
};
