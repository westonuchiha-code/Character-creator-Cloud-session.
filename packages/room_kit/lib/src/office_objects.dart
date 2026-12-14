/// Office objects as plain models ([officeObjects]) with their colour
/// slots and colourways ([officeSlots], [officeColourways]: colourways.dart
/// reads them): cubicle panels (a straight one and a corner), a
/// boat-shaped meeting table alone and set with six office chairs, a
/// whiteboard on the wall and one on a mobile stand (drawings as swaps),
/// a top-load water cooler, a photocopier (its panel's screen as a swap)
/// and a reception desk, straight and corner.
///
/// Our own shapes in a late-'80s to early-2000s office, no make or logo.
/// Cloth, wood, laminate, plastic and metal are the owner's photo tiles
/// (and the pictures of office_art.dart and home_art.dart over them)
/// tinted by the slot's colour, so a colourway keeps the grain. Only the
/// water cooler is made in clear plastic (opt-in colourways showing its
/// tanks, coil and compressor); its bottle is always clear. The
/// furniture stays solid.
///
/// True sizes (a cubicle panel 1.4 m tall, a meeting table 2.4 m, a
/// whiteboard 1.8 × 1.2 m, a counter 1.1 m high). Blocks are boxes where
/// they can be (the room's merge carves what lies inside another box),
/// round things lathes; big faces are cut into slabs, and layers stand
/// at least 2 mm apart (no depth buffer: docs/MODEL_RULES.md). Front is
/// +z; the wall whiteboard has the wall's face at z = 0.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'apartment_objects.dart' show apartmentObjects;
import 'audio_geo.dart' show AgGeo, AgP, agLathe, agTop, agTube;
import 'catalogue.dart';
import 'colourways.dart';
import 'photo_tiles.dart' show photoTexId;

part 'office_models.dart';

Vector3 _v(double x, double y, double z) => Vector3(x, y, z);

/// A colour picture's tint (it keeps its own colours).
const _pic = 0xFFFFFFFF;

/// Photo tile [id]'s texture and its repeat (40 texels a metre).
String _ph(String id) => photoTexId(id);
TexMap _phMap(String id) {
  final s = const {'paper': 0.8, 'leather': 0.8, 'board': 0.8}[id] ?? 0.4;
  return TexMap(s, s);
}

/// Our own pictures' repeats (40 texels a metre).
const _woodMap = TexMap(1.6, 1.6), _map32 = TexMap(0.8, 0.8);
const _shellMap = TexMap(0.4, 0.4);

// ------------------------------------------------------------- blocks

/// A box with its picture: [grainUp] lays the picture's rows up the box
/// by turning it a quarter about z. With [cut] a big panel is built of
/// pieces no more than 0.26 m across and up (their touching faces
/// carved away by the room's merge, their pictures lined up), so no
/// long face sorts against a small one.
void _bx(
  ShapeKit k,
  double w,
  double h,
  double d,
  int c,
  double x,
  double y,
  double z, {
  String? tex,
  TexMap? map,
  String? alt,
  bool grainUp = false,
  bool cut = false,
  String group = 'body',
  bool inside = false,
  bool solid = false,
}) {
  final nx = cut ? math.max(1, (w / 0.26).ceil()) : 1;
  final ny = cut ? math.max(1, (h / 0.26).ceil()) : 1;
  final base = tex == null ? null : map ?? const TexMap(0.5, 0.5);
  for (var i = 0; i < nx; i++) {
    for (var j = 0; j < ny; j++) {
      final ox = -w / 2 + w * (i + 0.5) / nx;
      final oy = -h / 2 + h * (j + 0.5) / ny;
      final (lx, ly) = grainUp ? (oy, -ox) : (ox, oy);
      final m = base == null || (nx == 1 && ny == 1)
          ? base
          : TexMap(
              base.metresU,
              base.metresV,
              u0: base.u0 - lx,
              v0: base.v0 - ly,
            );
      k.box(
        grainUp ? h / ny : w / nx,
        grainUp ? w / nx : h / ny,
        d,
        c,
        x + ox,
        y + oy,
        z,
        turnZ: grainUp ? math.pi / 2 : 0,
        tex: tex,
        map: m,
        alt: alt,
        group: group,
        inside: inside,
        solid: solid,
      );
    }
  }
}

/// Triangles [g] as a part of [k] (their own uvs).
void _geo(
  ShapeKit k,
  AgGeo g,
  int c, {
  String? tex,
  String? alt,
  List<String>? looks,
  String group = 'body',
  bool inside = false,
  bool solid = false,
}) {
  if (g.tris.isEmpty) return;
  k.mesh(
    g.build(Matrix4.identity()),
    c,
    group: group,
    tex: tex,
    alt: alt,
    looks: looks,
    map: tex == null ? null : const TexMap.mesh(),
    inside: inside,
    solid: solid,
  );
}

/// A box placer: (w, h, d, colour, x, y, z) and the box's picture. A run
/// of furniture is built in its own frame through one, so the same run
/// can be turned a quarter ([_turned]).
typedef _Put = void Function(
  double w,
  double h,
  double d,
  int c,
  double x,
  double y,
  double z, {
  String? tex,
  TexMap? map,
  bool grainUp,
  bool cut,
  String group,
});

/// Boxes straight into [k], moved by ([ox], [oz]).
_Put _straight(ShapeKit k, {double ox = 0, double oz = 0}) =>
    (
      w,
      h,
      d,
      c,
      x,
      y,
      z, {
      tex,
      map,
      grainUp = false,
      cut = false,
      group = 'body',
    }) => _bx(
      k,
      w,
      h,
      d,
      c,
      x + ox,
      y,
      z + oz,
      tex: tex,
      map: map,
      grainUp: grainUp,
      cut: cut,
      group: group,
    );

/// Boxes into [k] turned a quarter: the frame's front (+z) faces -x, its
/// +x runs along +z; then moved by ([ox], [oz]).
_Put _turned(ShapeKit k, {double ox = 0, double oz = 0}) =>
    (
      w,
      h,
      d,
      c,
      x,
      y,
      z, {
      tex,
      map,
      grainUp = false,
      cut = false,
      group = 'body',
    }) {
      // (Cut along the run before turning, so the pieces stay short.)
      final n = cut ? math.max(1, (w / 0.26).ceil()) : 1;
      for (var i = 0; i < n; i++) {
        final lx = x - w / 2 + w * (i + 0.5) / n;
        final m = map == null || n == 1
            ? map
            : TexMap(
                map.metresU,
                map.metresV,
                u0: map.u0 - (lx - x),
                v0: map.v0,
              );
        _bx(
          k,
          d,
          h,
          w / n,
          c,
          -z + ox,
          y,
          lx + oz,
          tex: tex,
          map: m,
          grainUp: grainUp,
          cut: cut,
          group: group,
        );
      }
    };

// ------------------------------------------------------------- placing

Matrix4 _at(double x, double y, double z) => Matrix4.translation(_v(x, y, z));

/// A piece built along +z turned to point along +y, at ([x], [y], [z]).
Matrix4 _upAt(double x, double y, double z) =>
    _at(x, y, z) * Matrix4.rotationX(-math.pi / 2);

/// A piece built along +z turned to point along +x.
Matrix4 _rightAt(double x, double y, double z) =>
    _at(x, y, z) * Matrix4.rotationY(math.pi / 2);

/// A lathe round the z axis ([profile]: (z, r) from the back out), moved
/// by [m].
AgGeo _lathe(List<AgP> profile, Matrix4 m, {int seg = 12, double rep = 0.4}) =>
    agLathe(profile, seg: seg, rep: rep).moved(m);

// ------------------------------------------------------------- shapes

/// A picture laid once over the rectangle ([x0], [y0])-([x1], [y1]) at
/// depth [z], facing +z (or -z: [back], the picture read from behind),
/// cut into [nx] × [ny] cells (no big face sorting against small ones).
AgGeo _picture(
  double x0,
  double y0,
  double x1,
  double y1,
  double z, {
  int nx = 6,
  int ny = 4,
  bool back = false,
}) {
  final g = AgGeo();
  final out = _v(0, 0, back ? -1 : 1);
  for (var j = 0; j < ny; j++) {
    for (var i = 0; i < nx; i++) {
      final u0 = i / nx, u1 = (i + 1) / nx;
      final v0 = j / ny, v1 = (j + 1) / ny;
      // (From behind, the picture's left is on +x.)
      double xAt(double u) => back ? x1 - (x1 - x0) * u : x0 + (x1 - x0) * u;
      double yAt(double v) => y1 - (y1 - y0) * v;
      g.quad(
        _v(xAt(u0), yAt(v0), z),
        _v(xAt(u1), yAt(v0), z),
        _v(xAt(u1), yAt(v1), z),
        _v(xAt(u0), yAt(v1), z),
        (u0, v0),
        (u1, v0),
        (u1, v1),
        (u0, v1),
        out,
      );
    }
  }
  return g;
}

/// [o] (x, z) with points no more than [step] apart.
List<AgP> _dense(List<AgP> o, double step) {
  final out = <AgP>[];
  for (var i = 0; i < o.length; i++) {
    final a = o[i], b = o[(i + 1) % o.length];
    final l = math.sqrt(
      (b.$1 - a.$1) * (b.$1 - a.$1) + (b.$2 - a.$2) * (b.$2 - a.$2),
    );
    final n = math.max(1, (l / step).ceil());
    for (var k = 0; k < n; k++) {
      out.add((a.$1 + (b.$1 - a.$1) * k / n, a.$2 + (b.$2 - a.$2) * k / n));
    }
  }
  return out;
}

/// [o] (x, z, convex, round its middle) shrunk toward its middle by [by]
/// along each point's own direction out.
List<AgP> _shrunk(List<AgP> o, double by) {
  var cx = 0.0, cz = 0.0;
  for (final (x, z) in o) {
    cx += x / o.length;
    cz += z / o.length;
  }
  return [
    for (final (x, z) in o)
      () {
        final dx = x - cx, dz = z - cz;
        final l = math.sqrt(dx * dx + dz * dz);
        return (x - dx / l * by, z - dz / l * by);
      }(),
  ];
}

/// A flat face over convex outline [o] (x, z) at height [y], facing up
/// ([up]) or down, cut in rings toward its middle (no long fan
/// triangles). Tiled [rep] metres a repeat.
AgGeo _flatY(List<AgP> o, double y, {bool up = true, double rep = 0.4}) {
  final g = AgGeo();
  final n = o.length;
  var cx = 0.0, cz = 0.0;
  for (final (x, z) in o) {
    cx += x / n;
    cz += z / n;
  }
  List<AgP> at(double s) => [
    for (final (x, z) in o) (cx + (x - cx) * s, cz + (z - cz) * s),
  ];
  final out = _v(0, up ? 1 : -1, 0);
  AgP uv(AgP p) => (p.$1 / rep, p.$2 / rep);
  const scales = [1.0, 0.78, 0.56, 0.34, 0.14];
  for (var j = 0; j + 1 < scales.length; j++) {
    final a = at(scales[j]), b = at(scales[j + 1]);
    for (var i = 0; i < n; i++) {
      final p = a[i], q = a[(i + 1) % n], r = b[(i + 1) % n], s = b[i];
      g.quad(
        _v(p.$1, y, p.$2),
        _v(q.$1, y, q.$2),
        _v(r.$1, y, r.$2),
        _v(s.$1, y, s.$2),
        uv(p),
        uv(q),
        uv(r),
        uv(s),
        out,
      );
    }
  }
  final inner = at(scales.last);
  for (var i = 0; i < n; i++) {
    final p = inner[i], q = inner[(i + 1) % n];
    g.tri(
      _v(cx, y, cz),
      _v(p.$1, y, p.$2),
      _v(q.$1, y, q.$2),
      uv((cx, cz)),
      uv(p),
      uv(q),
      out,
    );
  }
  return g;
}

/// The upright band round outline [o] (x, z) from [y0] to [y1], facing
/// out. Tiled [rep] metres a repeat.
AgGeo _bandY(List<AgP> o, double y0, double y1, {double rep = 0.4}) {
  final g = AgGeo();
  final n = o.length;
  var cx = 0.0, cz = 0.0;
  for (final (x, z) in o) {
    cx += x / n;
    cz += z / n;
  }
  var s = 0.0;
  for (var i = 0; i < n; i++) {
    final a = o[i], b = o[(i + 1) % n];
    final l = math.sqrt(
      (b.$1 - a.$1) * (b.$1 - a.$1) + (b.$2 - a.$2) * (b.$2 - a.$2),
    );
    final mx = (a.$1 + b.$1) / 2 - cx, mz = (a.$2 + b.$2) / 2 - cz;
    g.quad(
      _v(a.$1, y0, a.$2),
      _v(b.$1, y0, b.$2),
      _v(b.$1, y1, b.$2),
      _v(a.$1, y1, a.$2),
      (s / rep, y0 / rep),
      ((s + l) / rep, y0 / rep),
      ((s + l) / rep, y1 / rep),
      (s / rep, y1 / rep),
      _v(mx, 0, mz),
    );
    s += l;
  }
  return g;
}

/// A flat ring between outlines [a] and [b] (the same count) at height
/// [y], facing up.
AgGeo _ringY(List<AgP> a, List<AgP> b, double y, {double rep = 0.4}) {
  final g = AgGeo();
  final n = a.length;
  AgP uv(AgP p) => (p.$1 / rep, p.$2 / rep);
  for (var i = 0; i < n; i++) {
    final p = a[i], q = a[(i + 1) % n], r = b[(i + 1) % n], s = b[i];
    g.quad(
      _v(p.$1, y, p.$2),
      _v(q.$1, y, q.$2),
      _v(r.$1, y, r.$2),
      _v(s.$1, y, s.$2),
      uv(p),
      uv(q),
      uv(r),
      uv(s),
      _v(0, 1, 0),
    );
  }
  return g;
}

// ---------------------------------------------------------- catalogue

RoomObjectType _type(
  String id,
  String label,
  int w,
  int d,
  void Function(ShapeKit k) f, {
  String? swap,
  List<String>? looks,
  RoomMount mount = RoomMount.floor,
  double? surface,
  String? container,
  List<SeatSpot> seats = const [],
}) => RoomObjectType(
  id,
  label,
  'Office',
  w,
  d,
  agTop(f),
  f,
  mount: mount,
  tags: RoomTags(
    swap: swap,
    looks: looks,
    surfaceTop: surface,
    container: container,
    seats: seats,
  ),
);

/// The whiteboards' drawings after the plain board: the swap, then the
/// more looks.
const _wbSwap = 'Flow chart';
const _wbLooks = ['Bar chart', 'Brainstorm'];

/// The office objects: cubicle panels, meeting tables, whiteboards, a
/// water cooler, a photocopier and reception desks.
final officeObjects = <RoomObjectType>[
  _type('ofCubicle', 'Cubicle panel', 3, 1, _cubicleStraight),
  _type('ofCubicleCorner', 'Cubicle panels, corner', 3, 3, _cubicleCorner),
  _type(
    'ofMeetingTable',
    'Meeting table',
    5,
    3,
    (k) => _meetingTable(k, chairs: false),
    surface: 0.745,
  ),
  _type(
    'ofMeetingSet',
    'Meeting table with chairs',
    5,
    5,
    (k) => _meetingTable(k, chairs: true),
    surface: 0.745,
    seats: [
      for (final x in _chairXs) ...[
        SeatSpot(x, 0.51, _chairZ - 0.03, facing: math.pi),
        SeatSpot(x, 0.51, -_chairZ + 0.03),
      ],
    ],
  ),
  _type(
    'ofWhiteboard',
    'Whiteboard',
    4,
    1,
    _whiteboardWall,
    swap: _wbSwap,
    looks: _wbLooks,
    mount: RoomMount.wall,
  ),
  _type(
    'ofWhiteboardStand',
    'Whiteboard on a stand',
    4,
    2,
    _whiteboardStand,
    swap: _wbSwap,
    looks: _wbLooks,
  ),
  _type('ofWaterCooler', 'Water cooler', 1, 1, _waterCooler),
  _type(
    'ofCopier',
    'Photocopier',
    2,
    2,
    _copier,
    swap: 'Out of paper',
    container: 'drawer',
  ),
  _type(
    'ofReception',
    'Reception desk',
    4,
    2,
    _receptionStraight,
    surface: 1.125,
  ),
  _type(
    'ofReceptionCorner',
    'Reception desk, corner',
    4,
    3,
    _receptionCorner,
    surface: 1.125,
  ),
];

/// A model's colours by slot (the slots it has: [colourSlots]' names).
class _Cols {
  const _Cols({
    required this.body,
    this.trim,
    this.accent,
    this.fabric,
    this.metal,
  });
  final int body;
  final int? trim, accent, fabric, metal;

  Map<String, int> get bySlot => {
    'body': body,
    'trim': ?trim,
    'accent': ?accent,
    'fabric': ?fabric,
    'metal': ?metal,
  };
}

const _cubeCols = _Cols(
  body: 0xFF3A3A42,
  fabric: 0xFF2E8A8C,
  accent: 0xFF7A3A6A,
  metal: 0xFF8A8E96,
);
const _tableCols = _Cols(
  body: 0xFFA0482E,
  trim: 0xFF26242A,
  accent: 0xFFD8B060,
  metal: 0xFF5A5C64,
);

/// The reused office chair's seat and back (apartment_objects.dart's
/// teal), in the meeting set's fabric slot.
const _chairTeal = 0xFF2EA8B0;
const _setCols = _Cols(
  body: 0xFFA0482E,
  trim: 0xFF26242A,
  accent: 0xFFD8B060,
  metal: 0xFF5A5C64,
  fabric: _chairTeal,
);
const _boardCols = _Cols(
  body: 0xFFE8E8E4,
  metal: 0xFFC0C4CA,
  trim: 0xFF2A2A30,
  accent: 0xFF2A6AD8,
);
const _coolerCols = _Cols(
  body: 0xFFEDE6D6,
  trim: 0xFF7A7E88,
  metal: 0xFF3A3C42,
);
const _copierCols = _Cols(
  body: 0xFFE4E0D4,
  trim: 0xFF6A6E78,
  accent: 0xFF2A6AD8,
  metal: 0xFF2A2A30,
);
const _deskCols = _Cols(
  body: 0xFFC8884E,
  trim: 0xFF2A2A30,
  accent: 0xFFD8B060,
  metal: 0xFFC0C4CA,
);

final _colsOf = <String, _Cols>{
  'ofCubicle': _cubeCols,
  'ofCubicleCorner': _cubeCols,
  'ofMeetingTable': _tableCols,
  'ofMeetingSet': _setCols,
  'ofWhiteboard': _boardCols,
  'ofWhiteboardStand': _boardCols,
  'ofWaterCooler': _coolerCols,
  'ofCopier': _copierCols,
  'ofReception': _deskCols,
  'ofReceptionCorner': _deskCols,
};

/// Each model's colour slots. Each part is plain or a grey picture
/// tinted by its colour, so a colourway keeps the grain (cloth, wood,
/// laminate, plastic, metal) and turns the colour.
final officeSlots = <String, List<ColourSlot>>{
  for (final e in _colsOf.entries)
    e.key: [
      for (final s in colourSlots)
        if (e.value.bySlot[s] case final c?) ColourSlot(s, [c]),
    ],
};

RoomColourway _way(
  String id,
  String label, {
  required int body,
  int? trim,
  int? accent,
  int? fabric,
  int? metal,
  bool muted = false,
  Set<String> clear = const {},
}) => RoomColourway(
  id,
  label,
  colours: {
    'body': body,
    'trim': ?trim,
    'accent': ?accent,
    'fabric': ?fabric,
    'metal': ?metal,
  },
  muted: muted,
  clear: clear,
);

/// The colourways after each model's own look: bold pairings and era
/// palettes, clear ones only for the water cooler; at most one muted.
final officeColourways = <String, List<RoomColourway>>{
  'ofCubicle': _cubeWays,
  'ofCubicleCorner': _cubeWays,
  'ofMeetingTable': _tableWays(chairs: false),
  'ofMeetingSet': _tableWays(chairs: true),
  'ofWhiteboard': _boardWays,
  'ofWhiteboardStand': _boardWays,
  'ofWaterCooler': [
    _way(
      'clearIce',
      'Clear ice',
      body: 0xFFC8E4F4,
      trim: 0xFF3A7AE0,
      metal: 0xFF3A3C42,
      clear: const {'body'},
    ),
    _way(
      'clearGrape',
      'Clear grape',
      body: 0xFFB89AE8,
      trim: 0xFF2A2A30,
      metal: 0xFF2A2A30,
      clear: const {'body'},
    ),
    _way(
      'tealBlack',
      'Teal and black',
      body: 0xFF2A8A8E,
      trim: 0xFF1E1E22,
      metal: 0xFF2A2A30,
    ),
    _way(
      'coralGrape',
      'Coral and grape',
      body: 0xFFF08A6A,
      trim: 0xFF5A2E8A,
      metal: 0xFF3A3C42,
    ),
  ],
  'ofCopier': [
    _way(
      'charcoalRed',
      'Charcoal, red stripe',
      body: 0xFF3A3A42,
      trim: 0xFF22222A,
      accent: 0xFFD83A34,
      metal: 0xFF141418,
    ),
    _way(
      'mintTangerine',
      'Mint and tangerine',
      body: 0xFFC8E8D8,
      trim: 0xFF2A7A7A,
      accent: 0xFFF07A3A,
      metal: 0xFF2A2A30,
    ),
    _way(
      'lilacNavy',
      'Lilac and navy',
      body: 0xFFD8CCF0,
      trim: 0xFF2A306A,
      accent: 0xFFF0C030,
      metal: 0xFF2A2A30,
    ),
  ],
  'ofReception': _deskWays,
  'ofReceptionCorner': _deskWays,
};

final _cubeWays = [
  _way(
    'cobaltSun',
    'Cobalt and sunflower',
    body: 0xFF1E1E26,
    fabric: 0xFF2A48B0,
    accent: 0xFFF0C030,
    metal: 0xFF5A5C64,
  ),
  _way(
    'tomatoMint',
    'Tomato and mint',
    body: 0xFFF0ECE2,
    fabric: 0xFFD84A3A,
    accent: 0xFF8AD8B8,
    metal: 0xFFC0C4CA,
  ),
  _way(
    'grapeLime',
    'Grape and lime',
    body: 0xFF2A2A30,
    fabric: 0xFF5A2E8A,
    accent: 0xFFB4E04C,
    metal: 0xFF4A4A52,
  ),
  _way(
    'mauveDove',
    'Mauve and dove grey',
    body: 0xFF5A5660,
    fabric: 0xFF9A7A8E,
    accent: 0xFFB8B4BC,
    metal: 0xFF8A8E96,
    muted: true,
  ),
];

List<RoomColourway> _tableWays({required bool chairs}) => [
  _way(
    'ashTeal',
    chairs ? 'Black ash, pink chairs' : 'Black ash, teal inlay',
    body: 0xFF3A3436,
    trim: 0xFF1E1E22,
    accent: 0xFF2AB0A8,
    metal: 0xFF2A2A30,
    fabric: chairs ? 0xFFE84A8A : null,
  ),
  _way(
    'whiteRed',
    'White lacquer, red edge',
    body: 0xFFF0EEE8,
    trim: 0xFFD8302E,
    accent: 0xFF2A2A30,
    metal: 0xFFC0C4CA,
    fabric: chairs ? 0xFF2A2A30 : null,
  ),
  _way(
    'jadeGold',
    'Jade and gold',
    body: 0xFF2E7A5E,
    trim: 0xFF1E2A24,
    accent: 0xFFE0C060,
    metal: 0xFFD0B060,
    fabric: chairs ? 0xFFE0C060 : null,
  ),
  _way(
    'oakNavy',
    'Pale oak and navy',
    body: 0xFFD8B888,
    trim: 0xFF24306A,
    accent: 0xFFB8A888,
    metal: 0xFF8A8E96,
    fabric: chairs ? 0xFF24306A : null,
    muted: true,
  ),
];

final _boardWays = [
  _way(
    'redCaps',
    'Red caps, yellow eraser',
    body: 0xFFE8E8E4,
    metal: 0xFFC0C4CA,
    trim: 0xFFD8342E,
    accent: 0xFFF0D040,
  ),
  _way(
    'brassTeal',
    'Brass frame, teal caps',
    body: 0xFFE8E8E4,
    metal: 0xFFD0B060,
    trim: 0xFF1E8A8A,
    accent: 0xFFE85A9A,
  ),
  _way(
    'blackLime',
    'Black frame, lime caps',
    body: 0xFFE8E8E4,
    metal: 0xFF2A2A30,
    trim: 0xFFB4E04C,
    accent: 0xFF5A2E8A,
  ),
  _way(
    'dove',
    'White and dove grey',
    body: 0xFFE8E8E4,
    metal: 0xFFE8E6E0,
    trim: 0xFF8A8A90,
    accent: 0xFFB8B4AC,
    muted: true,
  ),
];

final _deskWays = [
  _way(
    'whiteTeal',
    'White and teal',
    body: 0xFFF0EEE8,
    trim: 0xFF1E8A8A,
    accent: 0xFFC8CCD4,
    metal: 0xFFC8CCD4,
  ),
  _way(
    'roseCharcoal',
    'Rose and charcoal',
    body: 0xFFE8A0A8,
    trim: 0xFF3A3A44,
    accent: 0xFFC8CCD4,
    metal: 0xFFC8CCD4,
  ),
  _way(
    'blackGold',
    'Black and gold',
    body: 0xFF2E2C30,
    trim: 0xFFD8B060,
    accent: 0xFFD8B060,
    metal: 0xFFD8B060,
  ),
  _way(
    'beechGrey',
    'Beech and grey',
    body: 0xFFE0C49A,
    trim: 0xFF8A8A90,
    accent: 0xFFB8BCC2,
    metal: 0xFFB8BCC2,
    muted: true,
  ),
];
