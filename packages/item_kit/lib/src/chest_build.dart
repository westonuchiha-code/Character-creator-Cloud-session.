/// Builds a chest (a treasure chest, trunk, coffer, crate or barrel)
/// standing on Y = 0, its front toward +Z, and paints its page from the
/// owner's photo tiles (`chest_tiles.g.dart`: wood grain, old boards, end
/// grain, iron, sheet steel, rust; the lining is the leather tile).
///
/// Its pieces: `body` (with its trim and lock plate), `lid` (built shut
/// round its hinge, the piece's place; turned open by the piece's
/// rotation, so a game turns the same node), `padlock` (its own node: a
/// game can take it off) and `loot` (gold and gems on the floor inside).
/// Every part is a closed solid standing [_gap] clear of the next: none
/// run into each other or lie flat on each other (docs/MODEL_RULES.md).
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show FacetLook, PhotoTile, mixColor, photoTile;
import 'package:engine3d/engine3d.dart';

import 'chest_tiles.g.dart';
import 'design.dart';
import 'geometry.dart';
import 'kit_build.dart';
import 'model.dart';
import 'paint.dart' show pageTexels;
import 'registry.dart';

/// How far apart parts stand (metal off wood, a lid off its body).
const _gap = 0.0015;

/// The page's places.
abstract final class ChestAtlas {
  /// Boards across the front, back and ends (planks along X).
  static const side = Tex(0, 0, 128, 96);

  /// Boards over the lid and under the body.
  static const top = Tex(128, 0, 128, 96);
  static const lining = Tex(0, 96, 64, 64);

  /// A log's end grain (a barrel's head, a crate's board ends).
  static const ends = Tex(64, 96, 64, 64);

  /// Straps and hoops.
  static const strap = Tex(128, 96, 64, 64);

  /// Riveted metal: corners, plates, the padlock.
  static const riveted = Tex(192, 96, 64, 64);
  static const keyhole = Tex(0, 160, 32, 32);
  static const gold = Tex(32, 160, 64, 64);
  static Tex gem(int i) => Tex(96 + (i % 2) * 16, 160 + (i ~/ 2) * 16, 16, 16);
  static const dark = Tex(112, 176, 16, 16);

  /// A barrel's staves (round it across, up it down).
  static const staves = Tex(128, 160, 128, 96);

  /// Bare boards inside (a crate, a barrel, a steel trunk).
  static const inside = Tex(0, 224, 128, 32);

  /// The bands round the frame: a crate's battens.
  static const batten = Tex(96, 192, 32, 32);
}

typedef _P2 = (double, double);

/// What a chest is made of, sized.
class ChestPlan {
  ChestPlan(GameItemDesign d)
    : spec = chestOf(d.part('chestType', 'treasure')),
      lid = d.part('chestLid', 'flat'),
      state = d.part('chestState', 'closed'),
      loot = d.part('chestLoot', 'empty'),
      body = d.part('chestBody', 'wood'),
      trim = d.part('chestTrim', 'none'),
      metal = d.part('chestMetal', 'iron'),
      lock = d.part('chestLock', 'none'),
      wear = ItemKit.slider('chestWear')!.valueIn(d) {
    double s(String id) => 1 + 0.3 * ItemKit.slider(id)!.valueIn(d);
    w = spec.w * s('chestWidth');
    h = spec.h * s('chestHeight');
    dp = spec.barrel ? w : spec.d * s('chestDepth');
    lidH =
        spec.lidH * (spec.barrel || spec.id == 'crate' ? 1 : s('chestHeight'));
  }
  final ChestSpec spec;
  final String lid, state, loot, body, trim, metal, lock;
  final double wear;
  late final double w, h, dp, lidH;

  bool get bands => trim == 'bands' || trim == 'both';
  bool get corners => trim == 'corners' || trim == 'both';
  double get angleDeg => chestLidAngles[state] ?? 0;
}

/// [d] (a chest) as a model.
ItemModel buildChest(GameItemDesign d, FacetLook look) {
  final b = _Chest(ChestPlan(d));
  b.build();
  return b.finish(d, look);
}

class _Chest {
  _Chest(this.p);
  final ChestPlan p;
  final body = Facets(pageTexels.toDouble());
  final lid = Facets(pageTexels.toDouble());
  final padlock = Facets(pageTexels.toDouble());
  final loot = Facets(pageTexels.toDouble());
  final points = <String, Vector3>{};
  late Vector3 pivot;
  late double y0, yTop, e;
  late _P2 lootLo, lootHi;
  late Vector3 lootSpot;
  double lootTop = 0;

  // ---------------------------------------------------------- the frame

  /// A strap's thickness and width, a corner's reach.
  double get t => p.spec.id == 'coffer' ? 0.003 : 0.005;
  double get bw => math.max(0.012, 0.05 * p.w);
  double get cr => 0.13 * p.w;

  /// A corner's reach along the ends (short of a trunk's handle plates).
  double get crz => math.min(
    cr,
    p.spec.id == 'trunk' ? p.dp / 2 - _handleZ - 0.012 : 0.28 * p.dp,
  );

  /// A trunk's handle plate's half length.
  double get _handleZ => math.min(0.075, 0.2 * p.dp);
  double get ls => (p.h / 0.30).clamp(0.5, 1.3).toDouble();

  void build() {
    if (p.spec.barrel) {
      _barrel();
    } else {
      _box();
    }
  }

  // ---------------------------------------------------------- box kinds

  void _box() {
    final w = p.w, h = p.h, d = p.dp;
    final crate = p.spec.id == 'crate';
    e = p.spec.id == 'coffer' ? 0.010 : 0.018;
    y0 = p.bands ? _gap + t : 0;
    yTop = y0 + h;
    final side = _boardsUv(ChestAtlas.side, w, h, d);
    final inner = _innerUv(w, h, d);
    _hollow(
      body,
      [(d / 2, yTop), (d / 2, y0), (-d / 2, y0), (-d / 2, yTop)],
      [
        (d / 2 - e, yTop),
        (d / 2 - e, y0 + e),
        (-d / 2 + e, y0 + e),
        (-d / 2 + e, yTop),
      ],
      -w / 2,
      w / 2,
      e,
      rimUp: true,
      outerUv: (top) => top ? _planar(ChestAtlas.top, w, d, xz: true) : side,
      capUv: _endUv(ChestAtlas.side, d, h),
      innerUv: inner,
      rimUv: flat(ChestAtlas.ends),
    );
    // The lid, built shut in its own frame: its hinge at the origin (the
    // body's back top edge), its front toward +Z.
    // (Its axis stands behind the back as far as anything on the back
    // stands out, so a lid swung open never meets the body: all of the
    // lid stays behind the axis, all of the body in front of it.)
    final hb =
        (crate ? _gap + 0.012 : (p.bands || p.corners ? _gap + t : 0)) + _gap;
    pivot = Vector3(0, yTop + _gap, -d / 2 - hb);
    lid.transform = (q) => Vector3(q.x, q.y, q.z + d / 2 + hb);
    final lh = p.lidH;
    final lip = p.lid == 'dome' ? lh * 0.3 : lh;
    final outer = <_P2>[], inn = <_P2>[];
    if (crate) {
      lid.box(
        Vector3(-w / 2, 0, -d / 2),
        Vector3(w / 2, lh, d / 2),
        _planar(ChestAtlas.top, w, d, xz: true),
      );
      // Two cleats across the boards.
      for (final sx in [-1.0, 1.0]) {
        final x = sx * (w / 2 - 0.07);
        lid.box(
          Vector3(x - 0.025, lh + _gap, -d / 2 + 0.01),
          Vector3(x + 0.025, lh + _gap + 0.014, d / 2 - 0.01),
          flat(ChestAtlas.batten),
        );
      }
    } else {
      final le = math.min(e, lh * 0.35);
      if (p.lid == 'dome') {
        outer.add((d / 2, 0));
        inn.add((d / 2 - le, 0));
        for (var k = 0; k <= 8; k++) {
          final a = math.pi * k / 8;
          outer.add((d / 2 * math.cos(a), lip + (lh - lip) * math.sin(a)));
          inn.add((
            (d / 2 - le) * math.cos(a),
            lip + (lh - lip - le) * math.sin(a),
          ));
        }
        outer.add((-d / 2, 0));
        inn.add((-d / 2 + le, 0));
      } else {
        outer.addAll([(d / 2, 0), (d / 2, lh), (-d / 2, lh), (-d / 2, 0)]);
        inn.addAll([
          (d / 2 - le, 0),
          (d / 2 - le, lh - le),
          (-d / 2 + le, lh - le),
          (-d / 2 + le, 0),
        ]);
      }
      _hollow(
        lid,
        outer,
        inn,
        -w / 2,
        w / 2,
        le,
        rimUp: false,
        outerUv: (top) => top
            ? _planar(ChestAtlas.top, w, d, xz: true)
            : _boardsUv(ChestAtlas.side, w, lh, d, y0: 0),
        capUv: _endUv(ChestAtlas.side, d, lh, y0: 0),
        innerUv: p.spec.lined
            ? _planar(ChestAtlas.lining, w, d, xz: true)
            : flat(ChestAtlas.inside),
        rimUv: flat(ChestAtlas.ends),
      );
    }
    final strap = _planar(ChestAtlas.strap, w, h, xz: false);
    // Straps: round the body under and up, and over the lid.
    if (p.bands) {
      for (final sx in [-1.0, 1.0]) {
        final x = sx * 0.28 * w;
        _strip(
          body,
          [
            (d / 2, yTop - 0.004),
            (d / 2, y0),
            (-d / 2, y0),
            (-d / 2, yTop - 0.004),
          ],
          _gap,
          _gap + t,
          x - bw / 2,
          x + bw / 2,
          (a, b, s) => Vector3(s, b, a),
          (0, y0 + h / 2),
          strap,
        );
        if (!crate) {
          _strip(
            lid,
            [
              (outer.first.$1, 0.004),
              ...outer.sublist(1, outer.length - 1),
              (outer.last.$1, 0.004),
            ],
            _gap,
            _gap + t,
            x - bw / 2,
            x + bw / 2,
            (a, b, s) => Vector3(s, b, a),
            _centre(outer),
            strap,
          );
        }
      }
    }
    // A crate's frame: battens round each face.
    final out = crate ? _gap + 0.012 : 0.0;
    if (crate) _battens(w, d);
    if (p.corners) {
      final riv = flat(ChestAtlas.riveted);
      final g0 = crate ? out + _gap : _gap;
      for (final sx in [-1.0, 1.0]) {
        for (final sz in [-1.0, 1.0]) {
          _strip(
            body,
            [
              (sx * (w / 2 - cr), sz * d / 2),
              (sx * w / 2, sz * d / 2),
              (sx * w / 2, sz * (d / 2 - crz)),
            ],
            g0,
            g0 + t,
            y0 + 0.006,
            yTop - 0.012,
            (a, b, s) => Vector3(a, s, b),
            (0, 0),
            _planar(ChestAtlas.riveted, w, h, xz: false),
          );
        }
        if (!crate) {
          // The lid's ends: a band round each.
          final x0 = sx > 0 ? w / 2 - cr * 0.7 : -w / 2 + 0.004;
          final x1 = sx > 0 ? w / 2 - 0.004 : -w / 2 + cr * 0.7;
          _strip(
            lid,
            [
              (outer.first.$1, 0.004),
              ...outer.sublist(1, outer.length - 1),
              (outer.last.$1, 0.004),
            ],
            _gap,
            _gap + t,
            x0,
            x1,
            (a, b, s) => Vector3(s, b, a),
            _centre(outer),
            riv,
          );
        }
      }
    }
    if (p.spec.id == 'trunk') _handles(w, h);
    _lock(d / 2 + out, lip);
    // What is inside.
    final ax = (w / 2 - e - _gap) * 0.9, az = (d / 2 - e - _gap) * 0.9;
    lootLo = (-w / 2 + e, -d / 2 + e);
    lootHi = (w / 2 - e, d / 2 - e);
    _heap(ax, az, y0 + e + _gap, (h - e) * 0.55, sides: 10);
  }

  void _battens(double w, double d) {
    final bt = 0.012, bb = math.min(0.06, p.h * 0.14);
    final uv = flat(ChestAtlas.batten);
    for (final sz in [-1.0, 1.0]) {
      final z0 = sz * (d / 2 + _gap), z1 = sz * (d / 2 + _gap + bt);
      body.box(Vector3(-w / 2, yTop - bb, z0), Vector3(w / 2, yTop, z1), uv);
      body.box(Vector3(-w / 2, y0, z0), Vector3(w / 2, y0 + bb, z1), uv);
      for (final sx in [-1.0, 1.0]) {
        final xa = sx * w / 2, xb = sx * (w / 2 - bb);
        body.box(
          Vector3(xa, y0 + bb + _gap, z0),
          Vector3(xb, yTop - bb - _gap, z1),
          uv,
        );
      }
    }
    for (final sx in [-1.0, 1.0]) {
      final x0 = sx * (w / 2 + _gap), x1 = sx * (w / 2 + _gap + bt);
      body.box(Vector3(x0, yTop - bb, -d / 2), Vector3(x1, yTop, d / 2), uv);
      body.box(Vector3(x0, y0, -d / 2), Vector3(x1, y0 + bb, d / 2), uv);
      for (final sz in [-1.0, 1.0]) {
        final za = sz * d / 2, zb = sz * (d / 2 - bb);
        body.box(
          Vector3(x0, y0 + bb + _gap, za),
          Vector3(x1, yTop - bb - _gap, zb),
          uv,
        );
      }
    }
  }

  void _handles(double w, double h) {
    final ym = y0 + h * 0.62;
    final riv = flat(ChestAtlas.riveted);
    for (final sx in [-1.0, 1.0]) {
      final xa = sx * (w / 2 + _gap), xb = sx * (w / 2 + _gap + 0.006);
      body.box(
        Vector3(xa, ym - 0.03, -_handleZ),
        Vector3(xb, ym + 0.03, _handleZ),
        riv,
      );
      final x = sx * (w / 2 + 2 * _gap + 0.006 + 0.006);
      body.tube(
        [
          Vector3(x, ym + 0.012, -0.05),
          Vector3(x, ym - 0.035, -0.05),
          Vector3(x, ym - 0.05, -0.03),
          Vector3(x, ym - 0.05, 0.03),
          Vector3(x, ym - 0.035, 0.05),
          Vector3(x, ym + 0.012, 0.05),
        ],
        0.012,
        flat(ChestAtlas.strap),
        sides: 4,
        plane: Vector3(1, 0, 0),
      );
    }
  }

  /// The lock on the body's front ([front]: its face) and the lid's hasp
  /// ([lip]: the lid's front is upright that high).
  void _lock(double front, double lip) {
    if (p.lock == 'none') return;
    final s = ls;
    final pt = 0.004 * s, pw = 0.035 * s;
    final y1 = yTop - 0.008 * s, ya = yTop - 0.075 * s;
    final z0 = front + _gap, z1 = z0 + pt;
    body.box(
      Vector3(-pw, ya, z0),
      Vector3(pw, y1, z1),
      p.lock == 'plate'
          ? (q) => ChestAtlas.keyhole.at(
              (q.x + pw) / (2 * pw),
              (y1 - q.y) / (y1 - ya),
            )
          : flat(ChestAtlas.riveted),
    );
    points['keyhole'] = Vector3(0, (ya + y1) / 2, z1);
    if (p.lock != 'padlock') return;
    // The hasp hangs from the lid's front over the plate.
    final hz0 = z1 + _gap, hz1 = hz0 + 0.004 * s, hw = 0.02 * s;
    lid.box(
      Vector3(-hw, -0.035 * s, hz0),
      Vector3(hw, math.max(0.004, lip - 0.003), hz1),
      flat(ChestAtlas.riveted),
    );
    // The padlock in front of it, below the hasp.
    final pz0 = hz1 + _gap, pz1 = pz0 + 0.018 * s;
    final py1 = yTop - 0.05 * s, py0 = py1 - 0.045 * s;
    padlock.box(
      Vector3(-0.022 * s, py0, pz0),
      Vector3(0.022 * s, py1, pz1),
      flat(ChestAtlas.riveted),
    );
    final pzm = (pz0 + pz1) / 2, sx = 0.013 * s, top = py1 + 0.028 * s;
    padlock.tube(
      [
        Vector3(-sx, py1 + _gap, pzm),
        Vector3(-sx, top - 0.008 * s, pzm),
        Vector3(-sx * 0.5, top, pzm),
        Vector3(sx * 0.5, top, pzm),
        Vector3(sx, top - 0.008 * s, pzm),
        Vector3(sx, py1 + _gap, pzm),
      ],
      0.006 * s,
      flat(ChestAtlas.strap),
      sides: 4,
      plane: Vector3(0, 0, 1),
    );
  }

  // ---------------------------------------------------------- the barrel

  void _barrel() {
    final r = p.w / 2, h = p.h;
    final steel = p.body == 'steel';
    e = 0.016;
    y0 = 0;
    yTop = h;
    final ends = steel ? 0.97 : 0.84;
    final knots = <_P2>[
      (0, r * ends),
      (0.22 * h, r * (steel ? 0.985 : 0.95)),
      (0.5 * h, r),
      (0.78 * h, r * (steel ? 0.985 : 0.95)),
      (h, r * ends),
    ];
    double rAt(double y) {
      for (var i = 0; i + 1 < knots.length; i++) {
        final (ya, ra) = knots[i];
        final (yb, rb) = knots[i + 1];
        if (y <= yb) return ra + (rb - ra) * ((y - ya) / (yb - ya));
      }
      return knots.last.$2;
    }

    const sec = Section(sides: 14);
    // Each face on its own place on the page: a point where two meet is
    // given twice (the face between the two is empty), once for each.
    final maps = Map<Pt, (double, double) Function(double u)>.identity();
    Pt pt(double r, double y, (double, double) Function(double u) m) {
      final q = Pt(r, y);
      maps[q] = m;
      return q;
    }

    (double, double) Function(double) grain(double r) => (u) {
      final a = 2 * math.pi * u, k = 0.46 * r / (p.w / 2);
      return ChestAtlas.ends.at(0.5 + k * math.sin(a), 0.5 + k * math.cos(a));
    };
    (double, double) Function(double) staves(double y) =>
        (u) => ChestAtlas.staves.at(u, 1 - y / h);
    (double, double) Function(double) inside(double y) =>
        (u) => ChestAtlas.inside.at(u, 1 - y / h);
    final (y0k, r0k) = knots.first;
    final (yTk, rTk) = knots.last;
    final outline = [
      pt(0, 0, grain(0)),
      pt(r0k, y0k, grain(r0k)),
      for (final (y, rr) in knots) pt(rr, y, staves(y)),
      pt(rTk - e, yTk, staves(yTk)),
      for (final (y, rr) in knots.reversed)
        pt(rr - e, y == 0 ? e : y, inside(y)),
      pt(r0k - e, e, grain(r0k - e)),
      pt(0, e, grain(0)),
    ];
    lathe(body, outline, sec, (u, q) => maps[q]!(u));
    // Hoops (a drum: rolling rings).
    final hoopH = steel ? 0.014 : 0.03;
    final at = steel ? [0.34, 0.66] : [0.1, 0.3, 0.7, 0.9];
    for (final f in at) {
      final ya = math.max(0.004, f * h - hoopH / 2);
      final yb = math.min(h - 0.004, f * h + hoopH / 2);
      var most = math.max(rAt(ya), rAt(yb));
      for (final (y, rr) in knots) {
        if (y > ya && y < yb) most = math.max(most, rr);
      }
      final rIn = most + _gap, rOut = rIn + (steel ? 0.007 : 0.004);
      lathe(
        body,
        [Pt(rIn, ya), Pt(rOut, ya), Pt(rOut, yb), Pt(rIn, yb)],
        sec,
        (u, q) => ChestAtlas.strap.at(u, (q.y - ya) / (yb - ya)),
      );
    }
    // The lid: a round head on its hinge at the back.
    final rt = r * ends, lt = p.lidH;
    // A real hinge at the back: a pin (its knuckle on the hinge's axis),
    // a leaf down the staves and a leaf over the head. The axis stands
    // behind the head's edge band and the knuckle, so the head swung open
    // stays behind it and never meets the barrel.
    const rk = 0.008;
    final hb = rk + 2 * _gap + (p.bands && !steel ? 0.004 + _gap : 0);
    pivot = Vector3(0, h + _gap, -rt - hb);
    lid.transform = (q) => Vector3(q.x, q.y, q.z + rt + hb);
    final head = Pt(0, lt);
    // (The head's end grain on its faces, centred; its thin edge the
    // grain's outer ring.)
    lathe(lid, [Pt(0, 0), Pt(rt, 0), Pt(rt, lt), head], sec, (u, q) {
      final a = 2 * math.pi * u, k = 0.46 * q.r / rt;
      return ChestAtlas.ends.at(0.5 + k * math.sin(a), 0.5 + k * math.cos(a));
    });
    if (p.bands && !steel) {
      // A ring round the head's edge.
      lathe(
        lid,
        [
          Pt(rt + _gap, 0.003),
          Pt(rt + _gap + 0.004, 0.003),
          Pt(rt + _gap + 0.004, lt - 0.003),
          Pt(rt + _gap, lt - 0.003),
        ],
        sec,
        (u, q) => ChestAtlas.strap.at(u, q.y / lt),
      );
    }
    _barrelHinge(rt, hb, rk, lt, steel ? null : hoopH, rAt);
    final a = (r * ends - e) * 0.86;
    // (The room: round, the circle inside the floor's ring.)
    final room = (r * ends - e) * math.cos(math.pi / sec.sides);
    lootLo = (-room, -room);
    lootHi = (room, room);
    _heap(a, a, e + _gap, h * 0.62, sides: 10);
  }

  /// The barrel's hinge: the knuckle round the axis (on the lid, so it
  /// turns in place), a leaf from it up and over the head, and a leaf
  /// down the staves below it ([hoop]: a wooden barrel's hoop height).
  void _barrelHinge(
    double rt,
    double hb,
    double rk,
    double lt,
    double? hoop,
    double Function(double y) rAt,
  ) {
    final h = p.h, riv = flat(ChestAtlas.riveted);
    // (In the lid's frame before its turn: the axis at z = -rt - hb.)
    final az = -rt - hb, hw = 0.04;
    lid.tube(
      [Vector3(-hw, 0, az), Vector3(hw, 0, az)],
      2 * rk,
      flat(ChestAtlas.strap),
      sides: 6,
      plane: Vector3(0, 1, 0),
    );
    lid.box(
      Vector3(-hw * 0.8, rk + _gap, az - 0.003),
      Vector3(hw * 0.8, lt, az + 0.001),
      riv,
    );
    lid.box(
      Vector3(-hw * 0.8, lt + _gap, az - 0.003),
      Vector3(hw * 0.8, lt + _gap + 0.004, az + hb + 0.07),
      riv,
    );
    // The leaf on the barrel: below the knuckle, above the top hoop.
    final y1 = h - 0.012;
    var y0 = h - 0.045;
    if (hoop != null) y0 = math.max(y0, 0.9 * h + hoop / 2 + _gap);
    var most = math.max(rAt(y0), rAt(y1));
    most = math.max(most, rt);
    body.box(
      Vector3(-hw * 0.8, y0, -(most + _gap + 0.004)),
      Vector3(hw * 0.8, y1, -(most + _gap)),
      riv,
    );
  }

  // ---------------------------------------------------------- the loot

  /// A heap of gold [ax] by [az] across from [base], [hh] high, gems on
  /// it if asked for.
  void _heap(double ax, double az, double base, double hh, {int sides = 10}) {
    lootSpot = Vector3(0, base, 0);
    if (p.loot == 'empty') return;
    const prof = <_P2>[(1, 0), (0.86, 0.42), (0.52, 0.84), (0, 1)];
    final outline = [
      Pt(0, base),
      for (final (rr, yy) in prof) Pt(rr, base + yy * hh),
    ];
    lathe(loot, outline, Section(sides: sides, sx: ax, sz: az), (u, q) {
      final a = 2 * math.pi * u;
      return ChestAtlas.gold.at(
        0.5 + 0.48 * q.r * math.sin(a),
        0.5 + 0.48 * q.r * math.cos(a),
      );
    });
    lootTop = base + hh;
    lootSpot = Vector3(0, lootTop, 0);
    if (p.loot != 'gems') return;
    double heightAt(double rho) {
      rho = rho.clamp(0.0, 1.0);
      for (var i = 0; i + 1 < prof.length; i++) {
        final (ra, ya) = prof[i];
        final (rb, yb) = prof[i + 1];
        if (rho >= rb) return ya + (yb - ya) * (ra - rho) / (ra - rb);
      }
      return 1;
    }

    final rg = 0.2 * math.min(ax, az);
    const spots = <(double, double)>[
      (0, 0),
      (0.5, 0.6),
      (0.5, 3.0),
      (0.55, 4.6),
    ];
    for (var i = 0; i < spots.length; i++) {
      final (rho, ang) = spots[i];
      final x = rho * ax * math.sin(ang), z = rho * az * math.cos(ang);
      final y = base + heightAt(rho - rg / math.min(ax, az)) * hh + _gap + rg;
      loot.ball(
        Vector3(x, y, z),
        rg,
        flat(ChestAtlas.gem(i % 3)),
        sides: 4,
        bands: 2,
      );
    }
  }

  // ---------------------------------------------------------- solids

  static _P2 _centre(List<_P2> pts) {
    var a = 0.0, b = 0.0;
    for (final (x, y) in pts) {
      a += x;
      b += y;
    }
    return (a / pts.length, b / pts.length);
  }

  /// A solid with a hollow: [outer] and [inner] profiles (z, y; convex,
  /// from one rim point round to the other, the rim at their ends'
  /// height) between [x0] and [x1]; the hollow is [e] in from the ends
  /// and open at the rim ([rimUp]: the rim faces up, a body; down, a lid).
  void _hollow(
    Facets f,
    List<_P2> outer,
    List<_P2> inner,
    double x0,
    double x1,
    double e, {
    required bool rimUp,
    required UvMap Function(bool top) outerUv,
    required UvMap capUv,
    required UvMap innerUv,
    required UvMap rimUv,
  }) {
    Vector3 v(double x, _P2 q) => Vector3(x, q.$2, q.$1);
    final xm = (x0 + x1) / 2, xi0 = x0 + e, xi1 = x1 - e;
    final c = _centre(outer), ci = _centre(inner);
    for (var i = 0; i + 1 < outer.length; i++) {
      final a = outer[i], b = outer[i + 1];
      final top = (b.$1 - a.$1).abs() > (b.$2 - a.$2).abs();
      f.face(
        [v(x0, a), v(x1, a), v(x1, b), v(x0, b)],
        outerUv(top),
        inside: v(xm, c),
      );
    }
    f.face([for (final q in outer) v(x0, q)], capUv, inside: v(xm, c));
    f.face([for (final q in outer) v(x1, q)], capUv, inside: v(xm, c));
    for (var i = 0; i + 1 < inner.length; i++) {
      final a = inner[i], b = inner[i + 1];
      final m = ((a.$1 + b.$1) / 2, (a.$2 + b.$2) / 2);
      final dz = m.$1 - ci.$1, dy = m.$2 - ci.$2;
      final l = math.max(1e-9, math.sqrt(dz * dz + dy * dy));
      final out = (m.$1 + dz / l * e / 2, m.$2 + dy / l * e / 2);
      f.face(
        [v(xi0, a), v(xi1, a), v(xi1, b), v(xi0, b)],
        innerUv,
        inside: v(xm, out),
      );
    }
    f.face(
      [for (final q in inner) v(xi0, q)],
      innerUv,
      inside: v(xi0 - e / 2, ci),
    );
    f.face(
      [for (final q in inner) v(xi1, q)],
      innerUv,
      inside: v(xi1 + e / 2, ci),
    );
    final a = outer.first, b = outer.last, ai = inner.first, bi = inner.last;
    final down = Vector3(0, rimUp ? -0.001 : 0.001, 0);
    for (final q in [
      [v(x0, a), v(x1, a), v(xi1, ai), v(xi0, ai)],
      [v(x0, b), v(x1, b), v(xi1, bi), v(xi0, bi)],
      [v(x0, a), v(xi0, ai), v(xi0, bi), v(x0, b)],
      [v(x1, a), v(xi1, ai), v(xi1, bi), v(x1, b)],
    ]) {
      final m = q.fold(Vector3.zero(), (s, o) => s + o) / 4;
      f.face(q, rimUv, inside: m + down);
    }
  }

  /// A band of [path] (a, b: a profile; convex round [centre]) stood
  /// [off0]..[off1] out from it, from [s0] to [s1] along the third axis
  /// ([at] places a, b, s in the model).
  void _strip(
    Facets f,
    List<_P2> path,
    double off0,
    double off1,
    double s0,
    double s1,
    Vector3 Function(double a, double b, double s) at,
    _P2 centre,
    UvMap uv,
  ) {
    final n = path.length;
    _P2 segN(int i) {
      final (pa, pb) = path[i];
      final (qa, qb) = path[i + 1];
      var na = -(qb - pb), nb = qa - pa;
      final l = math.max(1e-12, math.sqrt(na * na + nb * nb));
      na /= l;
      nb /= l;
      final ma = (pa + qa) / 2 - centre.$1, mb = (pb + qb) / 2 - centre.$2;
      if (na * ma + nb * mb < 0) {
        na = -na;
        nb = -nb;
      }
      return (na, nb);
    }

    List<_P2> offset(double off) => [
      for (var i = 0; i < n; i++)
        () {
          final n1 = segN(math.max(0, i - 1)), n2 = segN(math.min(n - 2, i));
          var ma = n1.$1 + n2.$1, mb = n1.$2 + n2.$2;
          final l = math.max(1e-12, math.sqrt(ma * ma + mb * mb));
          ma /= l;
          mb /= l;
          final k = off / math.max(0.3, ma * n1.$1 + mb * n1.$2);
          return (path[i].$1 + ma * k, path[i].$2 + mb * k);
        }(),
    ];
    final ins = offset(off0), out = offset(off1);
    final sm = (s0 + s1) / 2;
    Vector3 v(_P2 q, double s) => at(q.$1, q.$2, s);
    _P2 mid(_P2 a, _P2 b) => ((a.$1 + b.$1) / 2, (a.$2 + b.$2) / 2);
    for (var i = 0; i + 1 < n; i++) {
      f.face(
        [v(out[i], s0), v(out[i + 1], s0), v(out[i + 1], s1), v(out[i], s1)],
        uv,
        inside: v(mid(ins[i], ins[i + 1]), sm),
      );
      f.face(
        [v(ins[i], s0), v(ins[i + 1], s0), v(ins[i + 1], s1), v(ins[i], s1)],
        uv,
        inside: v(mid(out[i], out[i + 1]), sm),
      );
      final c = mid(mid(ins[i], ins[i + 1]), mid(out[i], out[i + 1]));
      for (final s in [s0, s1]) {
        f.face(
          [v(ins[i], s), v(out[i], s), v(out[i + 1], s), v(ins[i + 1], s)],
          uv,
          inside: v(c, sm),
        );
      }
    }
    for (final (i, j) in [(0, 1), (n - 1, n - 2)]) {
      final c = mid(mid(ins[i], out[i]), mid(ins[j], out[j]));
      f.face(
        [v(ins[i], s0), v(out[i], s0), v(out[i], s1), v(ins[i], s1)],
        uv,
        inside: v(c, sm),
      );
    }
  }

  // ---------------------------------------------------------- maps

  /// Boards across a face: x along them, y down them (a box's front and
  /// back; [y0] its foot).
  UvMap _boardsUv(Tex t, double w, double h, double d, {double? y0}) {
    final b = y0 ?? this.y0;
    return (q) => t.at((q.x + w / 2) / w, 1 - (q.y - b) / h);
  }

  /// The ends: z along the boards.
  UvMap _endUv(Tex t, double d, double h, {double? y0}) {
    final b = y0 ?? this.y0;
    return (q) => t.at((q.z + d / 2) / d, 1 - (q.y - b) / h);
  }

  UvMap _planar(Tex t, double w, double d, {required bool xz}) => xz
      ? (q) => t.at((q.x + w / 2) / w, (q.z + d / 2) / d)
      : (q) => t.at((q.x + w / 2) / w, 1 - (q.y - y0) / math.max(1e-6, d));

  UvMap _innerUv(double w, double h, double d) {
    if (p.spec.lined) {
      final t = ChestAtlas.lining;
      return (q) =>
          t.at((q.x + w / 2) / w, ((q.z + d / 2) / d + (q.y - y0) / h) * 0.5);
    }
    final t = ChestAtlas.inside;
    return (q) => t.at((q.x + w / 2) / w, 1 - (q.y - y0) / h);
  }

  // ---------------------------------------------------------- the model

  ItemModel finish(GameItemDesign d, FacetLook look) {
    final angle = p.angleDeg * math.pi / 180;
    final rot = Quaternion.axisAngle(Vector3(1, 0, 0), angle);
    final pieces = <ItemPiece>[
      ItemPiece('body', body.build(), Surf.solid),
      ItemPiece('lid', lid.build(), Surf.solid, position: pivot, rotation: rot),
      if (!padlock.isEmpty) ItemPiece('padlock', padlock.build(), Surf.solid),
      if (!loot.isEmpty) ItemPiece('loot', loot.build(), Surf.solid),
    ];
    var lo = Vector3.all(double.infinity), hi = Vector3.all(-double.infinity);
    for (final pc in pieces) {
      final ps = pc.mesh.positions;
      for (var i = 0; i < ps.length; i += 3) {
        var v = Vector3(ps[i], ps[i + 1], ps[i + 2]);
        // (As the node turns it: vector_math's `rotated` turns the other
        // way.)
        if (pc.rotation != null) {
          v = pc.rotation!.asRotationMatrix().transformed(v);
        }
        v += pc.position;
        lo = Vector3(
          math.min(lo.x, v.x),
          math.min(lo.y, v.y),
          math.min(lo.z, v.z),
        );
        hi = Vector3(
          math.max(hi.x, v.x),
          math.max(hi.y, v.y),
          math.max(hi.z, v.z),
        );
      }
    }
    final size = hi - lo;
    final big = math.max(size.x, math.max(size.y, size.z));
    final inside = Vector3(0, yTop * 0.6, 0);
    final shots = {
      ...shotsOf(
        lo,
        hi,
        lo,
        hi,
        detail: (Vector3(0, yTop * 0.85, hi.z), big * 0.5),
        end: (inside, big * 0.9),
      ),
      'inside': ItemShot(inside, big * 0.95, -0.85, 0.45),
    };
    final front = Vector3(0, yTop / 2, p.spec.barrel ? p.w / 2 : p.dp / 2);
    points['front'] = front;
    points['lootSpot'] = lootSpot;
    List<double> r3(Vector3 v) => [
      for (final c in [v.x, v.y, v.z]) (c * 10000).round() / 10000,
    ];
    final info = ItemInfo(
      family: 'chest',
      material: p.body,
      hold: Vector3(0, yTop, 0),
      bounds: (lo, hi),
      points: points,
      game: {
        'itemKind': p.spec.id,
        'use': 'container',
        'lidShape': p.lid,
        'body': p.body,
        'trim': p.trim,
        'metal': p.metal,
        'state': p.state,
        'contents': p.loot,
        'lid': {
          'node': 'lid',
          'pivot': r3(pivot),
          'axis': [1, 0, 0],
          'angleDeg': p.angleDeg,
          'closedAngleDeg': 0,
          'openAngleDeg': chestLidAngles['open'],
          'angles': chestLidAngles,
          'note':
              'The lid node is built shut round its hinge: turn it about '
              'its local X axis by angleDeg (0 shut, negative opens).',
        },
        'lock': {
          'kind': p.lock,
          'node': p.lock == 'padlock' ? 'padlock' : null,
          'keyhole': points['keyhole'] == null ? null : r3(points['keyhole']!),
        },
        'loot': {
          'node': loot.isEmpty ? null : 'loot',
          'point': r3(lootSpot),
          'floorY': (lootSpot.y * 10000).round() / 10000,
          'room': {
            'min': r3(Vector3(lootLo.$1, y0 + e, lootLo.$2)),
            'max': r3(Vector3(lootHi.$1, yTop, lootHi.$2)),
            // (A barrel's is round: the circle in this box.)
            'shape': p.spec.barrel ? 'round' : 'box',
          },
        },
        'wear': (p.wear * 100).round() / 100,
        'restsOn': 'floor',
      },
    );
    return assemble(
      d: d,
      look: look,
      pieces: pieces,
      page: premultiplied(paintChestPage(d, p, look.textureScale)),
      info: info,
      shots: shots,
    );
  }
}

// ------------------------------------------------------------ the page

final _tiles = <String, (int, int, Uint8List)>{};
(int, int, Uint8List) _tile(String id) => _tiles.putIfAbsent(id, () {
  final (w, h, s) = chestTileData[id]!;
  return (w, h, base64Decode(s));
});

/// Tile [id]'s grain at ([x], [y]) (repeating): -1..1.
double _grain(String id, int x, int y) {
  final (w, h, g) = _tile(id);
  return ((g[(y % h) * w + x % w] - 128) / 128).clamp(-1.0, 1.0);
}

int _lift(int c, double k) => k < 0
    ? mixColor(c, 0xFF000000, (-k).clamp(0.0, 1.0) * 0.6)
    : mixColor(c, 0xFFFFFFFF, k.clamp(0.0, 1.0) * 0.6);

double _hash(int x, int y, int s) {
  var h = (x * 374761393 + y * 668265263 + s * 144665) & 0xFFFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF;
  return ((h ^ (h >> 16)) & 0xFFFF) / 0xFFFF;
}

/// Smooth noise 0..1 ([x], [y] in cells).
double _noise(double x, double y, int s) {
  final ix = x.floor(), iy = y.floor();
  double f(double t) => t * t * (3 - 2 * t);
  final fx = f(x - ix), fy = f(y - iy);
  double l(double a, double b, double t) => a + (b - a) * t;
  return l(
    l(_hash(ix, iy, s), _hash(ix + 1, iy, s), fx),
    l(_hash(ix, iy + 1, s), _hash(ix + 1, iy + 1, s), fx),
    fy,
  );
}

final PhotoTile _leather = photoTile('leather')!;

/// [d]'s page ([pageTexels] square, then [scale] times finer).
Uint32List paintChestPage(GameItemDesign d, ChestPlan p, int scale) {
  const n = pageTexels;
  final px = Uint32List(n * n)..fillRange(0, n * n, 0xFF2A211A);
  int col(String id) => ItemKit.channel(id)!.valueIn(d);
  final wood = col('chestWood'), metal = col('chestMetalColour');
  final lining = col('chestLining');
  final wear = p.wear;
  void fill(Tex t, int Function(int x, int y, double u, double v) f) {
    for (var y = t.y.toInt(); y < (t.y + t.h).toInt(); y++) {
      for (var x = t.x.toInt(); x < (t.x + t.w).toInt(); x++) {
        px[y * n + x] = f(x, y, (x - t.x) / t.w, (y - t.y) / t.h);
      }
    }
  }

  // Bare wood (under paint chips, and the body if it is wood).
  const bare = 0xFF9A7452;
  int boardColour(int base, int x, int y, int plank, bool along) {
    // (along: the grain runs across the page, x; else down it, y.)
    final gx = along ? y + plank * 11 : x + plank * 11;
    final gy = along ? x : y;
    final vary = (_hash(plank, 7, 3) - 0.5) * 0.14;
    switch (p.body) {
      case 'oldWood':
        final c = mixColor(base, 0xFF9A938A, 0.35);
        return _lift(_lift(c, vary), _grain('old', gx, gy) * 0.6);
      case 'painted':
        final chip = _noise(x / 5, y / 5, 11 + plank) > 1 - wear * 0.32;
        if (chip) return _lift(bare, _grain('grain', gx, gy) * 0.6);
        return _lift(_lift(base, vary * 0.4), _grain('grain', gx, gy) * 0.22);
      case 'steel':
        return _lift(base, _grain('plate', x, y) * 0.35);
      default:
        return _lift(_lift(base, vary), _grain('grain', gx, gy) * 0.6);
    }
  }

  int weathered(int c, double u, double v, int x, int y) {
    final edge = math.min(math.min(u, 1 - u), math.min(v, 1 - v));
    var k = edge < 0.06 ? -wear * 0.35 * (1 - edge / 0.06) : 0.0;
    if (_noise(x / 9, y / 9, 5) > 1 - wear * 0.25) k -= 0.12;
    return _lift(c, k);
  }

  void boards(Tex t, int count, {bool down = false, double shade = 0}) {
    fill(t, (x, y, u, v) {
      final a = down ? u : v;
      final plank = (a * count).floor();
      var c = boardColour(wood, x, y, plank, !down);
      if (p.body == 'steel') {
        // Rivets along the panel's edges.
        final rx = (x - t.x).toInt(), ry = (y - t.y).toInt();
        final w = t.w.toInt(), h = t.h.toInt();
        final onEdge = rx == 3 || ry == 3 || rx == w - 4 || ry == h - 4;
        if (onEdge && (rx + ry) % 8 == 0) c = _lift(c, 0.45);
        if (onEdge && (rx + ry) % 8 == 1) c = _lift(c, -0.4);
      } else {
        final within = a * count - plank;
        final edgeTexels = (down ? t.w : t.h) / count;
        if (within * edgeTexels < 1) c = _lift(c, -0.55);
        // A nail at each board's ends.
        final b = down ? v : u;
        if ((b < 0.05 || b > 0.95) && (within - 0.5).abs() < 0.12) {
          c = _lift(0xFF3A3A40, 0.2);
        }
      }
      return _lift(weathered(c, u, v, x, y), shade);
    });
  }

  final boardsN = p.spec.id == 'coffer' ? 3 : (p.spec.id == 'crate' ? 5 : 4);
  boards(ChestAtlas.side, boardsN);
  boards(ChestAtlas.top, boardsN + 1, shade: 0.04);
  boards(ChestAtlas.staves, 12, down: true);
  boards(ChestAtlas.inside, 3, shade: -0.25);
  fill(ChestAtlas.batten, (x, y, u, v) {
    final c = boardColour(wood, x, y, 9, true);
    return weathered(_lift(c, -0.08), u, v, x, y);
  });
  // End grain.
  fill(ChestAtlas.ends, (x, y, u, v) {
    final base = p.body == 'steel'
        ? _lift(wood, _grain('plate', x, y) * 0.3)
        : _lift(
            p.body == 'painted' ? mixColor(wood, bare, 0.5) : wood,
            _grain('rings', x, y) * 0.7,
          );
    return weathered(_lift(base, -0.06), u, v, x, y);
  });
  // The lining: soft velvet.
  fill(ChestAtlas.lining, (x, y, u, v) {
    final c = _leather.texel(lining, x, y, gain: 0.3);
    return _lift(c, -0.1 * (1 - math.min(1.0, math.min(u, 1 - u) * 8)));
  });
  // Metal.
  int metalAt(int x, int y, double u, double v) {
    switch (p.metal) {
      case 'polished':
        var c = _lift(metal, _grain('plate', x, y) * 0.22);
        final band = (v - 0.3).abs();
        if (band < 0.12) c = _lift(c, 0.35 * (1 - band / 0.12));
        return c;
      case 'rusty':
        final c = _lift(_lift(metal, -0.15), _grain('iron', x, y) * 0.55);
        final rust = _noise(x / 6, y / 6, 21) + _grain('rust', x, y) * 0.2;
        if (rust > 0.62 - wear * 0.25) {
          return _lift(0xFF8B3A1E, _grain('rust', x, y) * 0.6);
        }
        return c;
      default:
        return _lift(_lift(metal, -0.12), _grain('iron', x, y) * 0.6);
    }
  }

  fill(ChestAtlas.strap, (x, y, u, v) {
    var c = metalAt(x, y, u, v);
    if (((y - ChestAtlas.strap.y) % 16) == 8 &&
        ((x - ChestAtlas.strap.x) % 32) < 2) {
      c = _lift(c, 0.4);
    }
    return c;
  });
  fill(ChestAtlas.riveted, (x, y, u, v) {
    var c = metalAt(x, y, u, v);
    final rx = (x - ChestAtlas.riveted.x).toInt() % 16;
    final ry = (y - ChestAtlas.riveted.y).toInt() % 16;
    if ((rx - 8).abs() <= 1 && (ry - 8).abs() <= 1) {
      c = _lift(c, rx <= 8 && ry <= 8 ? 0.45 : -0.35);
    }
    return c;
  });
  fill(ChestAtlas.keyhole, (x, y, u, v) {
    var c = metalAt(x, y, u, v);
    final dx = u - 0.5, dy = v - 0.38;
    final hole =
        dx * dx + dy * dy < 0.012 ||
        (v > 0.38 && v < 0.72 && dx.abs() < 0.03 + (v - 0.38) * 0.14);
    if (hole) return 0xFF120D0A;
    if (u < 0.08 || u > 0.92 || v < 0.06 || v > 0.94) c = _lift(c, -0.3);
    return c;
  });
  // Gold coins in a heap.
  fill(ChestAtlas.gold, (x, y, u, v) {
    const gold = 0xFFD4A21F;
    var c = _lift(gold, (_noise(x / 3, y / 3, 41) - 0.5) * 0.5);
    final cx = (x / 5).floor(), cy = (y / 5).floor();
    for (var j = -1; j <= 1; j++) {
      for (var i = -1; i <= 1; i++) {
        final ox = (cx + i) * 5 + _hash(cx + i, cy + j, 8) * 5;
        final oy = (cy + j) * 5 + _hash(cx + i, cy + j, 9) * 5;
        final dd = math.sqrt((x - ox) * (x - ox) + (y - oy) * (y - oy));
        if (dd < 2.6) {
          c = dd > 1.8 ? _lift(gold, -0.35) : _lift(0xFFF2D25A, 0.1);
        }
      }
    }
    return c;
  });
  const gems = [0xFFFF3EA5, 0xFF19D3F0, 0xFFA8E61D];
  for (var i = 0; i < 3; i++) {
    fill(ChestAtlas.gem(i), (x, y, u, v) {
      final k = 0.5 - (u + v) * 0.5;
      return _lift(gems[i], k * 0.9);
    });
  }
  fill(ChestAtlas.dark, (x, y, u, v) => 0xFF14100C);

  final side = n * scale;
  final out = Uint32List(side * side);
  for (var y = 0; y < side; y++) {
    for (var x = 0; x < side; x++) {
      out[y * side + x] = px[(y ~/ scale) * n + x ~/ scale];
    }
  }
  return out;
}
