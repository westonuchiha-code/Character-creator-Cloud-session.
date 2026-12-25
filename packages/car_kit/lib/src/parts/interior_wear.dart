/// The interior's condition, from like new (as made, or renovated) to
/// wrecked (been in an accident: torn, broken and smoked), as the outside
/// has its damage: for a game where a car is bought tired and done up.
/// Every stage is made from the cabin as built, on every body and with
/// whatever seats, cover, dash and back it has: the same pieces skinned
/// from that stage's own page (interior_wear_paint.dart: faded, grubby,
/// smoky), a few faces given a tile of their own (the driver's bolster
/// worn through, a split seam with the foam showing, stains, a little
/// char, the dash top cracked, a worn mat), the passenger's backrest
/// broken and flopped back where there is room behind it, and the door
/// cards laid over with their own (scuffed, torn). Nothing gross: common
/// sense wear. The .glb carries every stage, switched as one
/// (EXPORTS.md, Cars: Interior condition). Pure: no Flutter.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Mesh, Quaternion, Vector3;

import '../damage/damage.dart' show DamageStage;
import '../design.dart';
import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/cabin_page.dart';
import '../paint/page.dart';
import '../seating.dart' show backAt;
import 'interior.dart';
import 'interior_wear_paint.dart';

/// How worn the inside is.
enum InteriorWear {
  likeNew('Like new', 'Clean and fresh: as made, or renovated'),
  used(
    'Used',
    "A daily driver: a little faded, the driver's seat worn in, a faint "
        'stain',
  ),
  worn(
    'Worn',
    'Heavily used: faded and grubby, a split seam, stains, a cracked dash '
        'top, knobs missing',
  ),
  wrecked(
    'Wrecked',
    'Been in an accident: torn seats, a broken backrest, the stereo gone, '
        'smoke and a little char',
  );

  const InteriorWear(this.label, this.note);
  final String label, note;
  static const slot = 'interiorWear';

  /// The stage [d] asks for.
  static InteriorWear of(CarDesign d) => named(d.parts[slot]);

  /// The stage called [name] (like new if none is).
  static InteriorWear named(String? name) =>
      values.firstWhere((s) => s.name == name, orElse: () => likeNew);

  /// The stage that goes with the outside's [damage] (a design's: part id
  /// to stage name), for a game that has the inside follow the outside:
  /// the worst part's stage, good to like new, beat up to used, damaged to
  /// worn, wrecked to wrecked (EXPORTS.md, Cars: Interior condition).
  static InteriorWear followingDamage(Map<String, String> damage) {
    var worst = 0;
    for (final v in damage.values) {
      worst = math.max(worst, DamageStage.of(v).index);
    }
    return values[worst];
  }
}

/// The back's pieces a stage wears (what is soft or lines the back
/// inside: not the things in it).
const _softBack = {
  'back.floor',
  'back.sides',
  'back.couch',
  'back.arms',
  'back.cushions',
  'back.pillows',
  'back.mattress',
  'back.blanket',
};

/// The body's own cabin pieces (on its page): copied onto the stage's
/// page.
const _bodyCabin = {'cabin', 'headliner', 'dash'};

/// Whether [p] (a piece of a car as built) has a version at each stage.
/// [backInside]: what fills the back is in the cabin (not a truck's bed).
bool wearsWithInterior(CarPiece p, {bool backInside = true}) {
  if (p.engine ||
      p.bay ||
      p.ground ||
      p.picture ||
      p.glass ||
      p.plastic ||
      p.wheel ||
      p.room != null ||
      p.lamp != null ||
      p.wear > 0) {
    return false;
  }
  if (p.cabin) {
    if (p.name.startsWith('back.') || p.name.startsWith('light.')) {
      return backInside && _softBack.contains(p.name);
    }
    return p.mover == null;
  }
  return _bodyCabin.contains(p.name) &&
      p.mover == null &&
      p.stage == 0 &&
      p.damagePart == null;
}

/// The body's page regions its cabin pieces show, and where each is
/// copied on a stage's page.
const _bodyTiles = <(Tex, Tex)>[
  (Atlas.carpet, WearAtlas.carpet),
  (Atlas.headliner, WearAtlas.liner),
  (Atlas.dash, WearAtlas.dash),
  // (The swatches are looked up after the regions above: none overlap.)
];

/// The body page's swatches a cabin piece may show (looked up by place:
/// they are not constants).
List<(Tex, Tex)> get _bodySwatches => [
  (Atlas.dark, WearAtlas.dark),
  (Atlas.plastic, WearAtlas.plastic),
  (Atlas.jamb, WearAtlas.jamb),
  (Atlas.trim, WearAtlas.trim),
];

/// Where on a stage's page the body page's tile [t] is copied
/// (interior_wear_paint.dart), each region with its copy.
List<(Tex, Tex)> get bodyTileCopies => [..._bodyTiles, ..._bodySwatches];

bool _inTex(Tex t, double u, double v) =>
    u >= t.x && u < t.x + t.w && v >= t.y && v < t.y + t.h;

/// What every stage is made from: the car's pieces as built (like new),
/// its pages, its cabin and seats, and how far back a broken backrest may
/// fall.
class InteriorWearSource {
  InteriorWearSource({
    required this.pieces,
    required this.cabinPage,
    required this.bodyPage,
    required this.spec,
    required this.cabin,
    required this.seats,
    this.backInside = true,
    this.backFrontX,
    this.lift = 0,
  });

  /// The car's pieces with the inside like new (the outside at any
  /// damage: only the cabin's pieces and the doors are read).
  final List<CarPiece> pieces;

  /// The interior parts' page and the body's (null: a grey box's).
  final Uint32List cabinPage;
  final Uint32List? bodyPage;
  final InteriorSpec spec;

  /// The cabin mount (where the body has it: [lift] lower than the
  /// pieces), and the seats as built (where the pieces are).
  final CabinMount cabin;
  final double lift;
  final List<CarSeat> seats;

  /// Whether the back's fill is inside (not in a bed), and the front of
  /// what fills it (car space; null: nothing there).
  final bool backInside;
  final double? backFrontX;

  /// The pieces that have a version at each stage, in order.
  late final List<CarPiece> wearing = [
    for (final p in pieces)
      if (wearsWithInterior(p, backInside: backInside)) p,
  ];

  final _pages = <int, Uint32List>{};

  /// Stage [stage]'s page (1..3).
  Uint32List page(int stage) => _pages[stage] ??= interiorWearPage(
    cabin: cabinPage,
    body: bodyPage,
    stage: stage,
    spec: spec,
  );

  /// The driver's side: 1 right, -1 left.
  double get _d => cabin.driverSide.sign;

  late final _faces = <CarPiece, List<_Face>>{
    for (final p in wearing) p: _facesOf(p),
  };

  /// The front passenger's backrest that breaks at wrecked, and how far
  /// it flops back (null: none can: a bench, a fixed back, no room).
  late final (CarSeat, double)? broken = () {
    for (final seat in seats) {
      if (seat.driver || seat.row != 0 || seat.back == null) continue;
      if (seats.where((s) => s.back == seat.back).length > 1) continue;
      final back = wearing.where((p) => p.name == seat.back).firstOrNull;
      final pivot = seat.pivot;
      if (back == null || pivot == null) continue;
      final most = math.min(seat.maxRecline - seat.recline, 0.42);
      // What is behind it: the rear seat's front, the cab's back, a cage's
      // hoop, what fills the back.
      final c = cabin, rear = rearRow(c);
      var limit = rear.isEmpty ? c.rearX : rear.first.hip.x + seatAhead;
      if (spec.cage != RollCage.none) limit = math.max(limit, hoopX(c));
      if (backFrontX case final x?) limit = math.max(limit, x);
      final m = back.mesh;
      for (var a = most; a >= 0.12; a -= 0.03) {
        final turn = Quaternion.axisAngle(Vector3(0, 0, 1), -a);
        var low = double.infinity;
        for (var i = 0; i < m.vertexCount; i++) {
          final v = turn.rotated(
            Vector3(
              m.positions[i * 3],
              m.positions[i * 3 + 1],
              m.positions[i * 3 + 2],
            ),
          );
          // (Clear of the back glass, or the cab's back, at its height.)
          final p = v + back.position;
          low = math.min(low, p.x - math.max(limit, backAt(c, p.y - lift)));
        }
        if (low >= 0.02) return (seat, a);
      }
      return null;
    }
    return null;
  }();

  /// The pieces at [stage] (0..3), in [wearing]'s order: like new, the
  /// pieces themselves; else each a copy skinned from the stage's page,
  /// named by [name] (as they are: the creator's; `<name>.wear.<stage>`:
  /// the file's).
  List<CarPiece> stagePieces(int stage, {String Function(String)? name}) {
    if (stage == 0) return wearing;
    return [for (final p in wearing) _copy(p, stage, name?.call(p.name))];
  }

  CarPiece _copy(CarPiece p, int stage, String? name) {
    final m = p.mesh;
    final uvs = Float32List.fromList(m.uvs);
    var positions = m.positions, normals = m.normals;
    var colors = m.colors == null ? null : Uint32List.fromList(m.colors!);
    for (final f in _faces[p]!) {
      final to = _tileFor(p, f, stage);
      final from = f.tile;
      if (to == null && identical(from, f.target)) continue;
      final dest = to ?? f.target;
      if (to != null && to.w != from.w) {
        // A tile of another size: laid again on the face.
        final pts = [for (final i in f.verts) f.point(i)];
        final t = fittedTexels(pts, f.normal, Fitted(dest, density: 60));
        for (final (k, i) in f.verts.indexed) {
          uvs[i * 2] = t[k].$1 / cabinTexels;
          uvs[i * 2 + 1] = t[k].$2 / cabinTexels;
        }
        continue;
      }
      final du = (dest.x - from.x) / cabinTexels;
      final dv = (dest.y - from.y) / cabinTexels;
      for (final i in f.verts) {
        uvs[i * 2] = f.uv(i).$1 + du;
        uvs[i * 2 + 1] = f.uv(i).$2 + dv;
      }
    }
    // The broken backrest: flopped back about its hinge (its own origin).
    if (stage == 3 && broken?.$1.back == p.name) {
      final turn = Quaternion.axisAngle(Vector3(0, 0, 1), -broken!.$2);
      positions = Float32List.fromList(m.positions);
      normals = Float32List.fromList(m.normals);
      for (var i = 0; i < m.vertexCount; i++) {
        final v = turn.rotated(
          Vector3(positions[i * 3], positions[i * 3 + 1], positions[i * 3 + 2]),
        );
        final n = turn.rotated(
          Vector3(normals[i * 3], normals[i * 3 + 1], normals[i * 3 + 2]),
        );
        positions
          ..[i * 3] = v.x
          ..[i * 3 + 1] = v.y
          ..[i * 3 + 2] = v.z;
        normals
          ..[i * 3] = n.x
          ..[i * 3 + 1] = n.y
          ..[i * 3 + 2] = n.z;
      }
      if (colors != null) {
        final built = Uint32List.fromList(colors);
        final turned = Mesh(
          positions: positions,
          normals: m.normals,
          uvs: uvs,
          indices: m.indices,
          colors: colors,
        );
        rebake(turned, built, turn);
      }
    }
    return CarPiece(
      name ?? p.name,
      Mesh(
        positions: positions,
        normals: normals,
        uvs: uvs,
        indices: m.indices,
        colors: colors,
        sortOffsets: m.sortOffsets,
      ),
      position: p.position.clone(),
      mover: p.mover,
      extra: p.extra,
      cabin: true,
      wear: stage,
      base: name == null ? null : p.name,
    );
  }

  /// [p]'s faces (each fan of triangles round its first corner).
  List<_Face> _facesOf(CarPiece p) {
    final m = p.mesh, idx = m.indices;
    final out = <_Face>[];
    var t = 0;
    while (t + 2 < idx.length) {
      final first = idx[t];
      var last = first;
      var e = t;
      while (e + 2 < idx.length && idx[e] == first) {
        last = math.max(last, math.max(idx[e + 1], idx[e + 2]));
        e += 3;
      }
      out.add(_Face(p, [for (var i = first; i <= last; i++) i]));
      t = e;
    }
    return out;
  }

  // ---- which faces get a tile of their own.

  /// The faces chosen across pieces: the roof lining's above the front
  /// seats, the carpet's in the passenger's footwell.
  late final _Face? _linerFace = _nearest(
    (p, f) => p.name == 'headliner' && identical(f.target, WearAtlas.liner),
    _frontMid + Vector3(-0.1, 0.8, 0),
  );
  late final _Face? _carpetFace = _nearest(
    (p, f) =>
        p.name == 'cabin' &&
        identical(f.target, WearAtlas.carpet) &&
        f.normal.y > 0.7,
    _passenger + Vector3(0.35, -0.3, 0),
  );

  Vector3 get _frontMid {
    final row = [
      for (final s in seats)
        if (s.row == 0) s.hip,
    ];
    if (row.isEmpty) return Vector3.zero();
    return row.fold(Vector3.zero(), (a, b) => a + b) / row.length.toDouble();
  }

  Vector3 get _passenger {
    for (final s in seats) {
      if (s.row == 0 && !s.driver) return s.hip;
    }
    return _frontMid;
  }

  _Face? _nearest(bool Function(CarPiece, _Face) take, Vector3 to) {
    _Face? best;
    var bd = double.infinity;
    for (final e in _faces.entries) {
      for (final f in e.value) {
        if (!take(e.key, f)) continue;
        final d = (f.centre - to).length2;
        if (d < bd) {
          bd = d;
          best = f;
        }
      }
    }
    return best;
  }

  /// The tile [f] (of [p]) shows at [stage] instead of its own (null: its
  /// own, or its copy's).
  Tex? _tileFor(CarPiece p, _Face f, int stage) {
    if (identical(f, _linerFace) && stage >= 2) return WearAtlas.linerStain;
    if (identical(f, _carpetFace)) return WearAtlas.carpetStain;
    final n = p.name;
    if (n == 'mats' &&
        identical(f.tile, CabinAtlas.mat) &&
        f.normal.y > 0.5 &&
        f.centre.z * _d > 0) {
      return WearAtlas.matWorn;
    }
    if (n == 'dash' &&
        stage >= 2 &&
        f.normal.y > 0.6 &&
        (identical(f.target, WearAtlas.dark) ||
            identical(f.tile, CabinAtlas.dark))) {
      return WearAtlas.dashTop;
    }
    final isSeat = n.startsWith('seat.') || n.startsWith('seatback.');
    if (!isSeat) return null;
    final id = n.substring(n.indexOf('.') + 1);
    final row = id.startsWith('front') ? 0 : 1;
    final c = f.centre;
    final driver = row == 0 && c.z * _d > 0;
    final insert = identical(f.tile, CabinAtlas.insert);
    final side = identical(f.tile, CabinAtlas.seat);
    // (A fixed back is in the cushion's piece: told by the way it faces.)
    final back = n.startsWith('seatback.') || f.normal.y < 0.5;
    if (insert) {
      final pick = switch ((row, driver, back)) {
        (0, true, false) => [null, _worn, _torn, _torn],
        (0, false, false) => [null, _stain, _stain, _stain],
        (0, true, true) => [null, _worn, _worn, _char],
        (0, false, true) => [null, _worn, _worn, _torn],
        (_, _, false) => [null, _stain, _worn, c.z > 0 ? _char : _torn],
        _ => [null, null, null, _stain],
      };
      return pick[stage];
    }
    if (side) {
      // (Its seat's middle across: the nearest hips.)
      var mid = 0.0, bd = double.infinity;
      for (final s in seats) {
        if (s.row != row) continue;
        final d = (s.hip.z - c.z).abs();
        if (d < bd) {
          bd = d;
          mid = s.hip.z;
        }
      }
      final out = mid.abs() < 0.05 ? 0.0 : mid.sign;
      final outer = out != 0 && (c.z - mid) * out > 0.06;
      // The top of a backrest: smoke rises.
      if (stage == 3 && back && f.normal.y > 0.6 && row == 0) {
        return WearAtlas.seatChar;
      }
      if (!outer) return null;
      final faces = back ? f.normal.x > 0.3 : f.normal.y > 0.3;
      if (!faces) return null;
      if (driver) {
        return [
          null,
          WearAtlas.seatWorn,
          WearAtlas.seatTorn,
          WearAtlas.seatTorn,
        ][stage];
      }
      if (row == 0) {
        return [null, null, WearAtlas.seatWorn, WearAtlas.seatWorn][stage];
      }
    }
    return null;
  }

  static const _worn = WearAtlas.insertWorn, _stain = WearAtlas.insertStain;
  static const _torn = WearAtlas.insertTorn, _char = WearAtlas.insertChar;

  // ---- the door cards.

  /// Each door card of [doors] (a door's pieces at any damage stage) at
  /// [stage] (1..3): its triangles laid over the card a finger inside it,
  /// skinned from the stage's page, moving with the door. Named by
  /// [name] (the door, its damage stage).
  List<CarPiece> doorCards(
    List<CarPiece> doors,
    int stage, {
    required String Function(String door, int damage) name,
  }) {
    final out = <CarPiece>[];
    for (final p in doors) {
      final door = p.mover;
      if (door == null || !door.startsWith('door.') || p.cabin || p.glass) {
        continue;
      }
      // (A part on the door drawn from a picture of its own, a painted
      // art panel: none of it is the card.)
      if (p.room != null) continue;
      final m = p.mesh;
      final pos = <double>[], nor = <double>[], uv = <double>[];
      final col = <int>[];
      final r = Atlas.doorCard;
      for (var t = 0; t + 2 < m.indices.length; t += 3) {
        final ids = [m.indices[t], m.indices[t + 1], m.indices[t + 2]];
        var u = 0.0, v = 0.0;
        for (final i in ids) {
          u += m.uvs[i * 2] * pageTexels / 3;
          v += m.uvs[i * 2 + 1] * pageTexels / 3;
        }
        if (!_inTex(r, u, v)) continue;
        Vector3 at(int i) => Vector3(
          m.positions[i * 3],
          m.positions[i * 3 + 1],
          m.positions[i * 3 + 2],
        );
        final a = at(ids[0]), b = at(ids[1]), c = at(ids[2]);
        var n = (b - a).cross(c - a);
        if (n.length < 1e-12) continue;
        n.normalize();
        final stored = Vector3(
          m.normals[ids[0] * 3],
          m.normals[ids[0] * 3 + 1],
          m.normals[ids[0] * 3 + 2],
        );
        if (n.dot(stored) < 0) n = -n;
        for (final i in ids) {
          final q = at(i) + n * flushGap;
          pos.addAll([q.x, q.y, q.z]);
          nor.addAll([n.x, n.y, n.z]);
          uv.addAll([
            (m.uvs[i * 2] * pageTexels - r.x + WearAtlas.doorCard.x) /
                cabinTexels,
            (m.uvs[i * 2 + 1] * pageTexels - r.y + WearAtlas.doorCard.y) /
                cabinTexels,
          ]);
          col.add(m.colors?[i] ?? 0xFFFFFFFF);
        }
      }
      if (pos.isEmpty) continue;
      out.add(
        CarPiece(
          name(door, p.stage),
          Mesh(
            positions: Float32List.fromList(pos),
            normals: Float32List.fromList(nor),
            uvs: Float32List.fromList(uv),
            indices: Uint32List.fromList([
              for (var i = 0; i < pos.length ~/ 3; i++) i,
            ]),
            colors: Uint32List.fromList(col),
          ),
          position: p.position.clone(),
          mover: door,
          cabin: true,
          wear: stage,
          damagePart: door,
          stage: p.stage,
        ),
      );
    }
    return out;
  }

  /// What a game needs to know of the stages ([InteriorWear]): the
  /// backrest that breaks.
  Map<String, Object?> brokenJson() => {
    if (broken case (final seat, final a))
      'wrecked': {
        'seat': seat.id,
        'back': seat.back,
        'leansBackBy': (a * 1000).round() / 1000,
        // (Sitting someone there: the backrest leans back this much more
        // than its recline says; a game may leave the seat empty.)
        'sitter': 'leans back with it',
      },
  };
}

/// A face of a piece: its corners (vertex numbers), where it is, which
/// way it faces and the tile it shows (on its own page, and where that
/// tile is on a stage's page).
class _Face {
  _Face(this.piece, this.verts) {
    final m = piece.mesh;
    var u = 0.0, v = 0.0;
    final c = Vector3.zero();
    for (final i in verts) {
      u += m.uvs[i * 2];
      v += m.uvs[i * 2 + 1];
      c.add(point(i));
    }
    final size = piece.cabin ? cabinTexels : pageTexels;
    u = u / verts.length * size;
    v = v / verts.length * size;
    centre = c / verts.length.toDouble() + piece.position;
    final i = verts.first;
    normal = Vector3(
      m.normals[i * 3],
      m.normals[i * 3 + 1],
      m.normals[i * 3 + 2],
    );
    if (piece.cabin) {
      tile =
          _cabinTile(u, v) ?? Tex(u.floorToDouble(), v.floorToDouble(), 1, 1);
      target = tile;
    } else {
      final hit = bodyTileCopies.where((e) => _inTex(e.$1, u, v)).firstOrNull;
      if (hit == null) {
        throw StateError(
          'The ${piece.name} shows the body page at (${u.round()}, '
          '${v.round()}): no stage copies that tile',
        );
      }
      // (Moved onto the cabin page: its place there.)
      tile = Tex(hit.$1.x, hit.$1.y, hit.$1.w, hit.$1.h);
      target = hit.$2;
    }
  }
  final CarPiece piece;
  final List<int> verts;
  late final Vector3 centre, normal;

  /// The tile it shows as built (on its own page), and where that is on
  /// a stage's page.
  late final Tex tile, target;

  Vector3 point(int i) => Vector3(
    piece.mesh.positions[i * 3],
    piece.mesh.positions[i * 3 + 1],
    piece.mesh.positions[i * 3 + 2],
  );

  /// Its UV at corner [i] on the cabin page's scale (a body piece's moved
  /// onto it: the same texel, the cabin page's size).
  (double, double) uv(int i) {
    final m = piece.mesh;
    if (piece.cabin) return (m.uvs[i * 2], m.uvs[i * 2 + 1]);
    final k = pageTexels / cabinTexels;
    return (m.uvs[i * 2] * k, m.uvs[i * 2 + 1] * k);
  }
}

const _cabinTiles = [
  CabinAtlas.seat,
  CabinAtlas.insert,
  CabinAtlas.mat,
  CabinAtlas.dark,
];

Tex? _cabinTile(double u, double v) {
  for (final t in _cabinTiles) {
    if (_inTex(t, u, v)) return t;
  }
  return null;
}
