/// Road signs of North America, Europe and Japan: one sign system. A
/// sign is a line in a list here: its name, its plate's shape and what is
/// painted on it, all drawn by our own code (road_sign_paint.dart).
///
/// The signs stand in the catalogue as a few objects, one a region and a
/// kind ([roadSignObjects], group `Road signs`); which sign it is is its
/// look (`look` 0 the first), so a game can turn a placed sign into any
/// other of its kind, and every one of them is in the exported file
/// ([RoadSignTag] says which look is which sign).
///
/// Shapes, colours and symbols follow each region's own standard (the
/// United States' with Canada's and Mexico's differences; the Vienna
/// convention most of Europe keeps; Japan's). Places, road numbers and
/// distances are made up. Sizes in metres; a plate's own units are
/// [RsPaint]'s: 1 is half its shorter side.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart' show AgGeo, AgP, agCcw, agInset, agLathe;
import 'catalogue.dart';
import 'colourways.dart';
import 'photo_tiles.dart' show photoTexId;
import 'road_sign_paint.dart';
import 'skater_art.dart' show RoomTexture;

part 'road_signs_na.dart';
part 'road_signs_eu.dart';
part 'road_signs_jp.dart';

// ------------------------------------------------------------ the paint

const _white = 0xFFF4F4EC, _black = 0xFF1C1C20, _yellow = 0xFFF8BC1C;
const _red = 0xFFC8242C, _blue = 0xFF1C50A8, _green = 0xFF0C6C48;
const _orange = 0xFFF48420, _brown = 0xFF70482C, _lime = 0xFFCCE428;
const _grey = 0xFF8C9094;

typedef SignDraw = void Function(RsPaint p);

// ----------------------------------------------------------- the plates

/// A plate: [w] by [h] metres, its corners in its own units, rounded by
/// [round].
class SignPlate {
  const SignPlate(this.w, this.h, this.corners, {this.round = 0.06});
  final double w, h, round;
  final List<RsPt> corners;

  double get unit => math.min(w, h) / 2;

  /// Its outline [by] in from the edge, in its own units; [steps] a
  /// corner's pieces.
  List<RsPt> outline({double by = 0, int steps = 4}) {
    final o = by == 0 ? agCcw(corners) : agInset(agCcw(corners), by);
    final r = math.max(0.0, round - by * 0.6);
    if (r < 0.005) return o;
    RsPt along(RsPt a, RsPt b, double d) {
      final x = b.$1 - a.$1, y = b.$2 - a.$2;
      final l = math.sqrt(x * x + y * y);
      final k = math.min(d, l * 0.45) / l;
      return (a.$1 + x * k, a.$2 + y * k);
    }

    return [
      for (var i = 0; i < o.length; i++)
        ...() {
          final p = o[i];
          final a = along(p, o[(i - 1 + o.length) % o.length], r);
          final b = along(p, o[(i + 1) % o.length], r);
          return [
            for (var s = 0; s <= steps; s++)
              () {
                final t = s / steps, u = 1 - t;
                return (
                  u * u * a.$1 + 2 * u * t * p.$1 + t * t * b.$1,
                  u * u * a.$2 + 2 * u * t * p.$2 + t * t * b.$2,
                );
              }(),
          ];
        }(),
    ];
  }
}

SignPlate _regular(double size, int n, {double turn = 0}) {
  // (Measured across its flats; a plate stood on a corner across them.)
  final r = turn == 0 && n == 4 ? 1.0 : 1 / math.cos(math.pi / n);
  return SignPlate(size, size, [
    for (var i = 0; i < n; i++)
      (
        r * math.cos(turn + i * 2 * math.pi / n),
        r * math.sin(turn + i * 2 * math.pi / n),
      ),
  ], round: n > 12 ? 0 : 0.06);
}

SignPlate _round(double size) => SignPlate(size, size, [
  for (var i = 0; i < 24; i++)
    (math.cos(i * math.pi / 12), math.sin(i * math.pi / 12)),
], round: 0);

SignPlate _board(double w, double h, {double round = 0.1}) {
  final u = math.min(w, h) / 2;
  final x = w / 2 / u, y = h / 2 / u;
  return SignPlate(w, h, [(-x, -y), (x, -y), (x, y), (-x, y)], round: round);
}

const _t3 = 0.8660254;

/// Three corners, [side] metres a side, one up ([down]: one down). Its
/// middle in units: [_triMid] (up: a third of the way up).
SignPlate _tri(double side, {bool down = false}) {
  final h = side * _t3, x = side / h;
  return SignPlate(
    side,
    h,
    down ? [(-x, 1), (0, -1), (x, 1)] : [(-x, -1), (x, -1), (0, 1)],
    round: 0.16,
  );
}

const _triMid = -1 / 3;

/// A board pointing right ([left]: left).
SignPlate _pointer(double w, double h, {bool left = false}) {
  final x = w / h, s = left ? -1.0 : 1.0;
  return SignPlate(w, h, [
    (-x * s, -1),
    ((x - 0.6) * s, -1),
    (x * s, 0),
    ((x - 0.6) * s, 1),
    (-x * s, 1),
  ]);
}

// ------------------------------------------------------------- the list

/// A road sign: its [id] (kept: files name it), what it is called and
/// [means] to a driver, its plate and what is painted on it. [value] is
/// its number, if it says one (a speed limit's), in [unit].
class RoadSign {
  const RoadSign(
    this.id,
    this.label,
    this.plate,
    this.draw, {
    this.value,
    this.unit,
  });
  final String id, label;
  final SignPlate plate;
  final SignDraw draw;
  final num? value;
  final String? unit;

  Map<String, Object?> toJson() => {
    'sign': id,
    'label': label,
    'width': plate.w,
    'height': plate.h,
    'value': ?value,
    'unit': ?unit,
  };
}

/// The signs of one [region] (`north_america`, `europe`, `japan`) and
/// one [kind] (`rules`, `warning`...): one object of the catalogue.
class RoadSignSet {
  const RoadSignSet(
    this.object,
    this.region,
    this.kind,
    this.label,
    this.signs, {
    this.top = 2.9,
    this.post = SignPost.round,
  });
  final String object, region, kind, label;
  final List<RoadSign> signs;

  /// How high every plate's top edge is, and what it stands on.
  final double top;
  final SignPost post;

  String texture(RoadSign s) => 'road_sign_${object.substring(2)}_${s.id}';
}

enum SignPost { square, round, pair }

/// Left and right of one sign ([draw] shows right).
List<RoadSign> _both(
  String id,
  String label,
  SignPlate plate,
  SignDraw Function(bool left) draw,
) => [
  for (final left in const [false, true])
    RoadSign(
      '${id}_${left ? 'left' : 'right'}',
      '$label ${left ? 'left' : 'right'}',
      plate,
      draw(left),
    ),
];

/// Paints a whole plate: [edge] at its edge, then each (how far in,
/// colour) of [bands].
void _plate(RsPaint p, SignPlate s, int edge, List<(double, int)> bands) {
  p.fill(edge);
  for (final (by, c) in bands) {
    p.poly(s.outline(by: by, steps: 6), c);
  }
}

/// Every sign set, in the order of the catalogue.
final roadSignSets = <RoadSignSet>[..._naSets, ..._euSets, ..._jpSets];

/// The signs' pictures, by texture id: 80 texels a plate's shorter side.
final roadSignTextures = <String, RoomTexture>{
  for (final set in roadSignSets)
    for (final s in set.signs)
      set.texture(s): () {
        const short = 80;
        final k = short / math.min(s.plate.w, s.plate.h);
        final w = (s.plate.w * k).round(), h = (s.plate.h * k).round();
        return RoomTexture.made(set.texture(s), w, h, () {
          final p = RsPaint(w, h);
          s.draw(p);
          return p.pixels();
        });
      }(),
};

// ----------------------------------------------------------- the models

const _postMetal = 0xFFA8AEB4, _backMetal = 0xFF8E949A;

/// The plate of [s], its top edge at [top]: its picture in front, plain
/// metal behind; [look] the look it is shown in.
void _putPlate(ShapeKit k, RoadSignSet set, RoadSign s, int look) {
  final u = s.plate.unit;
  final outline = [
    for (final (x, y) in s.plate.outline(steps: 2)) (x * u, y * u),
  ];
  final (hw, hh) = (s.plate.w / 2, s.plate.h / 2);
  final front = AgGeo(), back = AgGeo();
  const z = 0.012;
  for (var i = 0; i < outline.length; i++) {
    final a = outline[i], b = outline[(i + 1) % outline.length];
    AgP uv(AgP p) => (
      (0.5 + p.$1 / hw / 2).clamp(0.002, 0.998),
      (0.5 - p.$2 / hh / 2).clamp(0.002, 0.998),
    );
    Vector3 at(AgP p, double z) => Vector3(p.$1, p.$2, z);
    front.tri(
      Vector3(0, 0, z),
      at(a, z),
      at(b, z),
      uv((0, 0)),
      uv(a),
      uv(b),
      Vector3(0, 0, 1),
    );
    back
      ..tri(
        Vector3.zero(),
        at(a, 0),
        at(b, 0),
        const (0, 0),
        (a.$1 / 0.4, a.$2 / 0.4),
        (b.$1 / 0.4, b.$2 / 0.4),
        Vector3(0, 0, -1),
      )
      ..quad(
        at(a, 0),
        at(b, 0),
        at(b, z),
        at(a, z),
        const (0, 0),
        const (0.1, 0),
        const (0.1, 0.03),
        const (0, 0.03),
        Vector3(b.$2 - a.$2, a.$1 - b.$1, 0),
      );
  }
  // (Its highest point at the top: a cross's arms end below its square.)
  final up = outline.map((p) => p.$2).reduce(math.max);
  final m = Matrix4.translationValues(0, set.top - up, 0.045);
  k
    ..mesh(
      front.build(m),
      0xFFFFFFFF,
      tex: set.texture(s),
      map: const TexMap.mesh(),
      inLooks: {look},
    )
    ..mesh(
      back.build(m),
      _backMetal,
      tex: photoTexId('enamel'),
      map: const TexMap.mesh(),
      inLooks: {look},
    );
}

double _pairX(RoadSignSet set) =>
    set.signs.map((s) => s.plate.w).reduce(math.min) * 0.3;

void _model(ShapeKit k, RoadSignSet set) {
  final small = set.signs.map((s) => s.plate.h).reduce(math.min);
  // (Up behind the smallest plate, never over its edge.)
  final up = set.top - small * 0.3;
  for (final x
      in set.post == SignPost.pair ? [-_pairX(set), _pairX(set)] : [0.0]) {
    // (Cut every 30 cm: a long face sorts badly against a plate.)
    final n = (up / 0.3).ceil();
    k.mesh(
      agLathe(
        [
          (0.0, 0.0),
          for (var i = 0; i <= n; i++)
            (up * i / n, set.post == SignPost.square ? 0.042 : 0.036),
          (up, 0.0),
        ],
        seg: set.post == SignPost.square ? 4 : 8,
        rep: 0.4,
        a0: set.post == SignPost.square ? math.pi / 4 : 0,
      ).build(
        Matrix4.translationValues(x, 0, 0) * Matrix4.rotationX(-math.pi / 2),
      ),
      _postMetal,
      tex: photoTexId('enamel'),
      map: const TexMap.mesh(),
    );
  }
  for (final (i, s) in set.signs.indexed) {
    _putPlate(k, set, s, i);
  }
}

/// The road signs of the catalogue.
final roadSignObjects = <RoomObjectType>[
  for (final set in roadSignSets)
    () {
      final wide = set.signs.map((s) => s.plate.w).reduce(math.max) / 2;
      final tall = set.signs.map((s) => s.plate.h).reduce(math.max);
      final feet = set.post == SignPost.pair ? _pairX(set) + 0.05 : 0.05;
      final cells = (feet * 4).ceil();
      return RoomObjectType(
        set.object,
        set.label,
        'Road signs',
        cells,
        1,
        set.top,
        (k) => _model(k, set),
        crown: wide > cells * 0.25
            ? RoomCrown(-wide, -0.05, wide, 0.06, set.top - tall)
            : null,
        tags: RoomTags(
          swap: set.signs[1].label,
          looks: [for (final s in set.signs.skip(2)) s.label],
          breaks: const BreakTag('knocks', speed: 6, mass: 25),
          sign: RoadSignTag(set.region, set.kind, [
            for (final s in set.signs) s.toJson(),
          ]),
        ),
      );
    }(),
];

/// Their colour slots: the post and the plate's back (what is painted on
/// a sign means something: a colourway leaves it alone).
final roadSignSlots = <String, List<ColourSlot>>{
  for (final set in roadSignSets)
    set.object: const [
      ColourSlot('body', [_postMetal]),
      ColourSlot('trim', [_backMetal]),
    ],
};

final roadSignColourways = <String, List<RoomColourway>>{
  for (final set in roadSignSets) set.object: _ways,
};

const _ways = <RoomColourway>[
  RoomColourway(
    'white',
    'White post',
    colours: {'body': 0xFFECECE4, 'trim': 0xFFB4B8BC},
  ),
  RoomColourway(
    'teal',
    'Teal post, plum back',
    colours: {'body': 0xFF20807C, 'trim': 0xFF5A3A68},
  ),
  RoomColourway(
    'tangerine',
    'Tangerine post, navy back',
    colours: {'body': 0xFFE8742A, 'trim': 0xFF28305C},
  ),
  RoomColourway(
    'rust',
    'Rusty post',
    colours: {'body': 0xFF7C4C34, 'trim': 0xFF6C6460},
    muted: true,
  ),
];
