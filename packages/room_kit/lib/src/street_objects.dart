/// Street and outdoor objects (master list step 10): lamps, signs, bins,
/// a bus stop and the other things that stand along a town's streets,
/// as plain Room Creator models with colourways ([streetSlots],
/// [streetColourways]: colourways.dart reads them), group `Street`. The
/// beach town set (step 10b, beach_props.dart and beach_shore.dart:
/// [beachObjects], group `Beach`) and the snowy town's (step 10c,
/// winter_props.dart: [winterObjects], group `Winter`) are built the same
/// way.
///
/// What each one is (its parts, its size) comes from pictures: the Photo
/// World repo's street scenes and its model library pictures
/// (westonuchiha-code/Photo-game: shots/98, 101, 102, 109, 110,
/// docs/library131-147) and the owner's own hydrant photos. The look is
/// the suite's own: chunky low-poly shapes, our colours, the owner's photo
/// tiles (enamel, steel, rubber, concrete) tinted by the part's colour so
/// a colourway keeps the grain. No words, logos or numbers anywhere: signs
/// carry shapes only (arrows, bars, bands).
///
/// Everything stands on y = 0 with its front +z (the side people use; a
/// lamp's arm and a traffic light's arm reach +z, over the road when the
/// front faces it). Posts are lathes, one piece from foot to top, so
/// nothing cuts through anything; layers stand at least 2 mm apart
/// (docs/MODEL_RULES.md).
library;

import 'dart:convert' show base64Decode;
import 'dart:io' show zlib;
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart'
    show AgGeo, AgP, agCap, agCcw, agLathe, agPrism, agRR, agTop, agTube;
import 'catalogue.dart';
import 'colourways.dart';
import 'design.dart' show RoomDesign;
import 'low_detail.dart' show buildingLowDetail;
import 'road_hill.dart' show HillPoint;
import 'nature_photos.dart' show naturePhotoOf;
import 'nature_shapes.dart';
import 'photo_tiles.dart' show photoTexId;
import 'scrap_parts.g.dart';
import 'skater_art.dart' show RoomTexture;

part 'street_signs.dart';
part 'street_bins.dart';
part 'street_kerbside.dart';
part 'street_utility.dart';
part 'beach_props.dart';
part 'beach_shore.dart';
part 'winter_props.dart';
part 'track_props.dart';
part 'arena_props.dart';
part 'dark_woods.dart';
part 'fence_props.dart';
part 'stunt_props.dart';
part 'garage_tools.dart';
part 'garage_kit.dart';
part 'forest_linings.dart';
part 'pole_wires.dart';
part 'forest_masses.dart';
part 'forest_props.dart';
part 'industrial_props.dart';
part 'scrap_props.dart';
part 'scrap_heaps.g.dart';

// ------------------------------------------------------------- helpers

/// The photo tile or concrete texture of [id] (a nature photo texture,
/// `np_...`, as it is).
String _tex(String id) => id == 'concrete'
    ? 'np_concrete'
    : id.startsWith('np_')
    ? id
    : photoTexId(id);

/// A lathe round the y axis ([profile]: (height, radius) from the bottom
/// up), tinted [tile].
void _lathe(
  ShapeKit k,
  List<AgP> profile,
  int c,
  String tile, {
  int seg = 8,
  double a0 = 0,
  String group = 'body',
  Matrix4? at,
  Set<int>? looks,
}) => _geo(
  k,
  agLathe(_cut(profile), seg: seg, rep: 0.4, a0: a0),
  (at ?? Matrix4.identity()) * Matrix4.rotationX(-math.pi / 2),
  c,
  tile,
  group: group,
  looks: looks,
);

/// [profile] with every step longer than 0.3 m cut into even pieces: a
/// tall post's faces sort at their own middles, never one long face
/// against a small ring or bracket on it (docs/MODEL_RULES.md).
List<AgP> _cut(List<AgP> profile) => [
  for (var i = 0; i < profile.length; i++) ...[
    if (i > 0)
      for (
        var s = 1,
            n = math.max(
              1,
              (math.sqrt(
                        math.pow(profile[i].$1 - profile[i - 1].$1, 2) +
                            math.pow(profile[i].$2 - profile[i - 1].$2, 2),
                      ) /
                      0.3)
                  .ceil(),
            );
        s < n;
        s++
      )
        (
          profile[i - 1].$1 + (profile[i].$1 - profile[i - 1].$1) * s / n,
          profile[i - 1].$2 + (profile[i].$2 - profile[i - 1].$2) * s / n,
        ),
    profile[i],
  ],
];

/// A flat mark (outline [o] in its own x, y) facing its own +z, placed
/// by [m]: one face, no sides, set 2 mm off what it is painted on (a
/// sign's arrow, a band), so from behind or edge-on there is nothing of
/// it to sort.
void _mark(ShapeKit k, List<AgP> o, Matrix4 m, int c, {Set<int>? looks}) {
  final g = AgGeo();
  agCap(g, agCcw(o), 0, Vector3(0, 0, 1), null, 0.4);
  k.mesh(g.build(m), c, inLooks: looks);
}

/// A rectangle [w] by [h] round ([x], [y]), for [_mark].
List<AgP> _rect(double x, double y, double w, double h) => [
  (x - w / 2, y - h / 2),
  (x + w / 2, y - h / 2),
  (x + w / 2, y + h / 2),
  (x - w / 2, y + h / 2),
];

/// Triangles [g] moved by [m], tinted [tile]; shown only in looks
/// [looks] (null: every look).
void _geo(
  ShapeKit k,
  AgGeo g,
  Matrix4 m,
  int c,
  String tile, {
  String group = 'body',
  Set<int>? looks,
}) => k.mesh(
  g.build(m),
  c,
  group: group,
  tex: _tex(tile),
  map: const TexMap.mesh(),
  inLooks: looks,
);

/// A box of [tile] (none: plain), its texture [rep] metres a repeat.
void _box(
  ShapeKit k,
  double w,
  double h,
  double d,
  int c,
  double x,
  double y,
  double z, {
  String? tile,
  double rep = 0.4,
  String group = 'body',
  double turnY = 0,
  double turnX = 0,
  double turnZ = 0,
  bool lit = false,
}) => k.box(
  w,
  h,
  d,
  c,
  x,
  y,
  z,
  group: group,
  turnY: turnY,
  turnX: turnX,
  turnZ: turnZ,
  tex: tile == null ? null : _tex(tile),
  map: tile == null ? null : TexMap(rep, rep),
  lit: lit,
);

/// A tube along [path] (radius [r], [sides] round), tinted [tile].
void _tube(
  ShapeKit k,
  List<Vector3> path,
  double r,
  int c,
  String tile, {
  int sides = 6,
  bool caps = true,
  bool capStart = true,
  String group = 'body',
}) {
  final g = agTube(path, r, sides: sides, caps: caps, capStart: capStart);
  k.mesh(
    g.build(Matrix4.identity()),
    c,
    group: group,
    tex: _tex(tile),
    map: const TexMap.mesh(),
  );
}

/// Points along a quarter-ish bend from [a] to [b], leaving [a] along
/// [da] and arriving at [b] along [db] ([n] steps).
List<Vector3> _bend(Vector3 a, Vector3 da, Vector3 b, Vector3 db, int n) {
  final c1 = a + da, c2 = b - db;
  return [
    for (var i = 0; i <= n; i++)
      () {
        final t = i / n, u = 1 - t;
        return a * (u * u * u) +
            c1 * (3 * u * u * t) +
            c2 * (3 * u * t * t) +
            b * (t * t * t);
      }(),
  ];
}

/// An object's own colour in each slot it has.
class _Cols {
  const _Cols({required this.body, this.trim, this.accent, this.metal});
  final int body;
  final int? trim, accent, metal;
  Map<String, int> get bySlot => {
    'body': body,
    'trim': ?trim,
    'accent': ?accent,
    'metal': ?metal,
  };
}

RoomColourway _way(
  String id,
  String label, {
  required int body,
  int? trim,
  int? accent,
  int? metal,
  bool muted = false,
}) => RoomColourway(
  id,
  label,
  colours: {'body': body, 'trim': ?trim, 'accent': ?accent, 'metal': ?metal},
  muted: muted,
);

/// Lit glass: a lamp's warm light.
const _glow = 0xFFFFF0C8;
const _concrete = 0xFFB8B2A6;

// ------------------------------------------------------------- lamps

const _lPole = 0xFF2F6F86, _lHead = 0xFFE9E1CC, _lDark = 0xFF33363C;

/// The tall street lamp (98_street, 101_crossing, 102_phone_street: a
/// tall pole by the kerb, its arm curving out over the road to a long
/// flat head lit underneath): a concrete footing, the pole flaring to
/// its foot with a door band, the arm and the head with its lens.
void _lampTall(ShapeKit k) {
  _box(k, 0.36, 0.1, 0.36, _concrete, 0, 0.05, 0, tile: 'concrete');
  const top = 5.7;
  _lathe(
    k,
    const [
      (0.1, 0),
      (0.1, 0.15),
      (0.3, 0.15),
      (0.42, 0.11),
      (0.62, 0.11),
      (0.74, 0.075),
      (top, 0.055),
      (top, 0),
    ],
    _lPole,
    'enamel',
  );
  // (The door band round the foot: a ring standing off the pole.)
  _lathe(
    k,
    const [(0.48, 0.11), (0.48, 0.118), (0.56, 0.118), (0.56, 0.11)],
    _lDark,
    'rubber',
  );
  // The arm: up out of the pole's top, curving over to +z.
  final arm = _bend(
    Vector3(0, top, 0),
    Vector3(0, 0.45, 0),
    Vector3(0, top + 0.5, 1.2),
    Vector3(0, 0, 0.5),
    8,
  );
  _tube(k, arm, 0.045, _lPole, 'enamel', caps: false);
  // The head: a long flat box, a dark visor ring and the lens under it.
  const hz = 1.2 + 0.34, hy = top + 0.5;
  _box(k, 0.3, 0.13, 0.68, _lHead, 0, hy, hz, tile: 'enamel');
  _box(k, 0.24, 0.04, 0.6, _lDark, 0, hy - 0.085, hz, tile: 'rubber');
  _box(k, 0.2, 0.03, 0.52, _glow, 0, hy - 0.12, hz, group: 'glow');
}

const _pPost = 0xFF2B2E36, _pRoof = 0xFF2B2E36, _pBand = 0xFFD9A23A;

/// The lantern post (110_old_street, 108_plaza_mural: lantern lamps on
/// short posts along an old street and a plaza): a stepped foot, the
/// post with a band, a cap, the four-sided lantern of warm glass and its
/// roof with a knob.
void _lampPost(ShapeKit k) {
  const cap = 3.0;
  _lathe(
    k,
    const [
      (0, 0),
      (0, 0.2),
      (0.08, 0.2),
      (0.1, 0.16),
      (0.42, 0.13),
      (0.55, 0.085),
      (0.75, 0.065),
      (cap - 0.1, 0.06),
      (cap - 0.06, 0.1),
      // (Open on top: the lantern's wider glass foot closes it.)
      (cap, 0.1),
    ],
    _pPost,
    'gunmetal',
  );
  _lathe(
    k,
    const [(1.1, 0.065), (1.1, 0.075), (1.2, 0.075), (1.2, 0.065)],
    _pBand,
    'brass',
  );
  // The lantern: glass widening up, standing on the cap.
  _lathe(
    k,
    // (Open on top: the roof's underside closes it.)
    const [(cap, 0), (cap, 0.13), (cap + 0.46, 0.2)],
    _glow,
    'acrylic',
    seg: 4,
    a0: math.pi / 4,
    group: 'glow',
  );
  _lathe(
    k,
    const [
      (cap + 0.46, 0),
      (cap + 0.46, 0.27),
      (cap + 0.5, 0.27),
      // (Open on top: the knob carries on from its rim.)
      (cap + 0.68, 0.05),
    ],
    _pRoof,
    'gunmetal',
    seg: 4,
    a0: math.pi / 4,
  );
  _lathe(
    k,
    const [(cap + 0.68, 0.05), (cap + 0.74, 0.045), (cap + 0.8, 0)],
    _pBand,
    'brass',
    seg: 6,
  );
}

const _hPole = 0xFF3F7A4E, _hShade = 0xFF3F7A4E, _hInside = 0xFFF2E6C4;

/// The park lamp (library145 "car park lamp"; 109_pocket_park: a slim
/// pole bending over at the top into a bell shade): the foot, the pole,
/// the hook and the shade with its bulb.
void _lampHook(ShapeKit k) {
  const top = 3.1;
  _lathe(
    k,
    const [
      (0, 0),
      (0, 0.15),
      (0.12, 0.15),
      (0.2, 0.09),
      (0.4, 0.06),
      (top, 0.045),
      (top, 0),
    ],
    _hPole,
    'enamel',
  );
  // The hook: up, over and down to the shade.
  final hook = _bend(
    Vector3(0, top, 0),
    Vector3(0, 0.35, 0),
    Vector3(0, top + 0.05, 0.5),
    Vector3(0, -0.3, 0),
    8,
  );
  _tube(k, hook, 0.035, _hPole, 'enamel', caps: false);
  // The shade: a bell hanging from the hook's end, open underneath (its
  // inside lit), the bulb in it.
  const sy = top + 0.05;
  final at = Matrix4.translation(Vector3(0, sy - 0.3, 0.5));
  _lathe(
    k,
    const [
      (0, 0.248),
      (0, 0.26),
      (0.04, 0.24),
      (0.22, 0.12),
      (0.3, 0.035),
      (0.3, 0),
    ],
    _hShade,
    'enamel',
    seg: 10,
    at: at,
  );
  // (Its inside: a cone a centimetre in, run top to bottom so it faces
  // down and in.)
  _lathe(
    k,
    const [(0.29, 0), (0.21, 0.11), (0.04, 0.228), (0, 0.248)],
    _hInside,
    'enamel',
    seg: 10,
    at: at,
  );
  _lathe(
    k,
    const [(0.12, 0), (0.12, 0.07), (0.2, 0.07), (0.24, 0)],
    _glow,
    'acrylic',
    seg: 6,
    group: 'glow',
    at: at,
  );
}

// ------------------------------------------------------------- registry

/// Every street object.
final streetObjects = <RoomObjectType>[
  RoomObjectType(
    'sfLampTall',
    'Street lamp',
    'Street',
    1,
    1,
    6.27,
    _lampTall,
    crown: const RoomCrown(-0.2, -0.25, 0.2, 1.9, 5.2),
    // (A road lamp: from its height it reaches farther than a lantern,
    // so its pool is clear on dark asphalt.)
    tags: const RoomTags(light: LightTag(0, 6.05, 1.54, range: 20)),
  ),
  RoomObjectType(
    'sfLampPost',
    'Lantern post',
    'Street',
    1,
    1,
    3.8,
    _lampPost,
    tags: const RoomTags(light: LightTag(0, 3.25, 0, range: 6)),
  ),
  RoomObjectType(
    'sfLampHook',
    'Park lamp',
    'Street',
    1,
    1,
    3.4,
    _lampHook,
    crown: const RoomCrown(-0.27, -0.25, 0.27, 0.8, 2.8),
    tags: const RoomTags(light: LightTag(0, 2.95, 0.5, range: 7)),
  ),
  _signBladeType(),
  _signPostType(),
  _binSlatType(),
  _binSquareType(),
  _binBagsType(),
  _busStopType(),
  _benchType(),
  _hydrantType(),
  _bollardType(),
  _bollardStoneType(),
  _coneType(),
  _meterType(),
  _trafficLightType(),
  _utilityPoleType(),
  _postBoxType(),
  _barricadeType(),
  _signRoadType(),
];

const _cols = <String, _Cols>{
  'sfLampTall': _Cols(body: _lPole, trim: _lHead, accent: _lDark),
  'sfLampPost': _Cols(body: _pPost, accent: _pBand),
  'sfLampHook': _Cols(body: _hPole, trim: _hInside),
  ..._signCols,
  ..._binCols,
  ..._kerbCols,
  ..._utilityCols,
  ..._trackCols,
  ..._arenaCols,
  ..._fenceCols,
  ..._stuntCols,
};

/// Each model's colour slots: every part painted in a slot's colour
/// takes the colourway's (glass, light and concrete keep their own).
final streetSlots = <String, List<ColourSlot>>{
  for (final e in _cols.entries)
    e.key: [
      for (final s in colourSlots)
        if (e.value.bySlot[s] case final c?) ColourSlot(s, [c]),
    ],
  ..._gtSlots,
  ..._forestSlots,
  ..._forestMassSlots,
  ..._darkWoodsSlots,
  ..._industrialSlots,
  ..._scrapSlots,
};

/// The colourways after each model's own look: bold pairings in the
/// town's palette, one muted each.
final streetColourways = <String, List<RoomColourway>>{
  'sfLampTall': [
    _way(
      'tangerine',
      'Tangerine, white head',
      body: 0xFFE8742A,
      trim: 0xFFF4F0E6,
      accent: 0xFF3A2A4A,
    ),
    _way(
      'grape',
      'Grape, mint head',
      body: 0xFF6A4AB8,
      trim: 0xFF9EE6C8,
      accent: 0xFF2A2240,
    ),
    _way(
      'cherry',
      'Cherry, cream head',
      body: 0xFFC8344A,
      trim: 0xFFF2E4C4,
      accent: 0xFF2E2A30,
    ),
    _way(
      'galvanised',
      'Galvanised',
      body: 0xFF9AA0A6,
      trim: 0xFFB8BCC0,
      accent: 0xFF4A4E54,
      muted: true,
    ),
  ],
  'sfLampPost': [
    _way('emerald', 'Emerald, gold band', body: 0xFF1E6A52, accent: 0xFFE2B84A),
    _way('navy', 'Navy, red band', body: 0xFF243A6E, accent: 0xFFE0483A),
    _way('pink', 'Hot pink, teal band', body: 0xFFD8508E, accent: 0xFF3AC0C0),
    _way('iron', 'Old iron', body: 0xFF4A4642, accent: 0xFF7A7064, muted: true),
  ],
  'sfLampHook': [
    _way('sky', 'Sky blue, white bell', body: 0xFF4AA0D8, trim: 0xFFF4F4EE),
    _way('lemon', 'Lemon, orange bell', body: 0xFFE8C83A, trim: 0xFFF08A3A),
    _way('plum', 'Plum, pink bell', body: 0xFF6A2E5E, trim: 0xFFF2A8C8),
    _way(
      'slate',
      'Slate grey',
      body: 0xFF5A6068,
      trim: 0xFFD8D4CC,
      muted: true,
    ),
  ],
  ..._signWays,
  ..._binWays,
  ..._kerbWays,
  ..._utilityWays,
  ..._trackWays,
  ..._arenaWays,
  ..._fenceWays,
  ..._stuntWays,
  ..._gtWays,
  ..._forestWays,
  ..._darkWoodsWays,
  ..._forestMassWays,
  ..._industrialWays,
  ..._scrapWays,
};
