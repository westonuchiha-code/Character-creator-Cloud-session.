part of 'street_objects.dart';

// The scrapyard's junk (group `Industrial`), four plain models with
// colourways, made of the Car Creator's own parts (scrap_parts.g.dart:
// its door, bonnet, wing, bumper and wheel, written by car_kit's
// tool/scrap_parts_test.dart):
//
//   spHeapBig   a heap of scrapped car parts, 9 x 6 m, near 5 m high
//   spHeap      a smaller one, 4 x 4 m, over a person's head
//   spPanels    doors and bonnets sorted in piles, more leaning on them
//   spTyres     stacks of old tyres, the tallest over a person's head
//
// Three paints a model (body, trim, accent), bare steel (metal) and
// rubber; the tyres are all bare rubber until a colourway paints them.
// A heap is a dark mound with parts lying all over it, so there is no
// hole to see through and nothing hangs in the air. The two heaps are
// kept ready made (scrap_heaps.g.dart): tool/scrap_heaps_test.dart piles
// them up, cuts the parts where they run through each other and leaves
// out what never shows.

const _spA = 0xFFE0A81E, _spB = 0xFF2A8C86, _spC = 0xFFB8443A;
const _spSteel = 0xFF8E9298, _spPale = 0xFFD8D4C8;
const _spRubber = 0xFF26262A, _spCore = 0xFF3E3632;

/// The stacks' tyres that a colourway can paint: rubber like the rest (a
/// hair off, so that each is a colour of its own to change).
const _spRubberB = 0xFF26262B, _spRubberC = 0xFF27262A;

/// Loose triangles by colour, made into one mesh a colour (tool/
/// scrap_heaps_test.dart builds the heaps with it too).
class ScrapPile {
  final _pos = <int, List<double>>{};

  /// Each colour's corners (x y z, nine numbers a triangle).
  Map<int, List<double>> get corners => _pos;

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

/// The turn that takes [from] to [to] (unit vectors).
Quaternion scrapArc(Vector3 from, Vector3 to) {
  final c = from.cross(to), d = from.dot(to);
  if (c.length < 1e-6) {
    return d > 0
        ? Quaternion.identity()
        : Quaternion.axisAngle(Vector3(1, 0, 0), math.pi);
  }
  return Quaternion.axisAngle(c.normalized(), math.atan2(c.length, d));
}

/// The paints, steel, pale plastic, rubber and the mound's dark, as
/// scrap_heaps.g.dart numbers them.
const scrapColours = [_spA, _spB, _spC, _spSteel, _spPale, _spRubber, _spCore];

/// A heap as its tool made it.
void _spStored(ShapeKit k, List<(int, String)> heap) {
  final out = ScrapPile();
  for (final (c, packed) in heap) {
    final v = zlib.decode(base64Decode(packed));
    // (Hundredths of a millimetre, 24 bits with a sign.)
    double at(int i) {
      final n = v[i * 3] | v[i * 3 + 1] << 8 | v[i * 3 + 2] << 16;
      return (n >= 0x800000 ? n - 0x1000000 : n) / 100000;
    }

    Vector3 corner(int i) => Vector3(at(i), at(i + 1), at(i + 2));
    for (var i = 0; i < v.length ~/ 3; i += 9) {
      out.tri(scrapColours[c], corner(i), corner(i + 3), corner(i + 6));
    }
  }
  out.into(k);
}

void _spHeapBig(ShapeKit k) => _spStored(k, scrapHeapBig);
void _spHeap(ShapeKit k) => _spStored(k, scrapHeap);

/// Bonnets in one pile, doors in another, a few more leaning on them.
void _spPanels(ShapeKit k) {
  final rnd = math.Random(3);
  final out = ScrapPile();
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
  final out = ScrapPile();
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
    4.9,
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

const _scrapSlots = <String, List<ColourSlot>>{
  'spHeapBig': _spSlots,
  'spHeap': _spSlots,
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
