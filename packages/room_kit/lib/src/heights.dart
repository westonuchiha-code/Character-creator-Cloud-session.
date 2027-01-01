/// Where a room with heights in it (pits, many or high decks, stairs
/// between decks, tall halls) can be walked and where it is solid, as a
/// game's own collision takes it: [roomWalkSurfaces] and [roomSolids],
/// both in the room's .glb (`walk`, `solids`). Worked out from the same
/// numbers the room is built from, so nothing solid stands where nothing
/// is seen and nothing seen is left open.
library;

import 'dart:math' as math;

import 'build.dart';
import 'design.dart';
import 'rules.dart';
import 'vault.dart';

/// The tallest room, and the most and the highest decks, a room had
/// before rooms had heights.
const _plainHeight = 8.0, _plainDecks = 4, _plainDeck = 4.0;

/// Whether [d] is a yard, or an indoor room with pits, a flight from deck to deck,
/// or more, higher decks or a higher ceiling than rooms used to have:
/// its .glb then carries `pits`, `walk` and `solids`.
bool hasHeights(RoomDesign d) =>
    !d.outdoor &&
    (d.openSky ||
        d.pits.isNotEmpty ||
        d.height > _plainHeight ||
        d.decks.length > _plainDecks ||
        d.decks.any(
          (k) =>
              k.height > _plainDeck + 1e-6 || k.stairs.any((s) => s.base > 0),
        ));

typedef _Box = ({
  double x0,
  double y0,
  double z0,
  double x1,
  double y1,
  double z1,
});

/// Every surface of [d] someone can stand on, in metres (room space):
///
/// * `floor`, `deck`, `pit`: `box` (x0, z0, x1, z1) at height `y`; a
///   pit's with `water` (its surface's height) when it stands in some;
/// * `stairs`, `ramp`: `box`, from `from` (the middle of its foot) to
///   `to` (the middle of its top), `width`, and a stair's `steps`,
///   `stepRise` and `stepRun`.
///
/// `of` names the deck or pit it belongs to. Where a pit is bottomless
/// there is none.
List<Map<String, Object?>> roomWalkSurfaces(RoomDesign d) {
  final stairs = stairCells(d), onDecks = deckStairCells(d);
  List<double> box((int, int, int, int) r) => _metres(d, r);
  Map<String, Object?> flight(Map<String, Object?> s, String of) {
    final cells = (s['cells']! as List).cast<List<int>>();
    var r = (1 << 20, 1 << 20, 0, 0);
    for (final c in cells) {
      r = (
        math.min(r.$1, c[0]),
        math.min(r.$2, c[1]),
        math.max(r.$3, c[0] + 1),
        math.max(r.$4, c[1] + 1),
      );
    }
    return {
      'surface': s['kind'],
      'id': s['id'],
      'of': of,
      'box': box(r),
      'from': s['bottom'],
      'to': s['top'],
      'down': s['down'],
      'width': s['width'],
      if (s['steps'] != null) ...{
        'steps': s['steps'],
        'stepRise': s['stepRise'],
        'stepRun': s['stepRun'],
      },
    };
  }

  return [
    for (final r in planRects(
      d,
      (x, z) =>
          d.isGround(x, z) &&
          !stairs.contains((x, z)) &&
          !(d.deckAt(x, z)?.solid ?? false),
    ))
      {'surface': 'floor', 'box': box(r), 'y': 0},
    for (final k in d.decks) ...[
      for (final r in planRects(
        d,
        (x, z) => k.covers(x, z) && !onDecks.contains((x, z)),
      ))
        {
          'surface': 'deck',
          'of': 'deck_${k.id}',
          'box': box(r),
          'y': round4(k.height),
        },
      for (final s in deckInfo(d, k)['stairs']! as List)
        flight((s as Map).cast(), 'deck_${k.id}'),
    ],
    for (final p in d.pits) ...[
      if (!p.bottomless)
        for (final r in planRects(
          d,
          (x, z) =>
              p.covers(x, z) &&
              !p.stairs.any((s) => p.stairCells(s).contains((x, z))),
        ))
          {
            'surface': 'pit',
            'of': 'pit_${p.id}',
            'box': box(r),
            'y': round4(-p.deep),
            if (p.wet) 'water': round4(-p.level),
          },
      for (final s in pitInfo(d, p)['stairs'] as List? ?? const [])
        flight((s as Map).cast(), 'pit_${p.id}'),
    ],
  ];
}

List<double> _metres(RoomDesign d, (int, int, int, int) r) {
  const c = RoomDesign.cell;
  final hw = d.widthM / 2, hd = d.depthM / 2;
  return [
    round4(r.$1 * c - hw),
    round4(r.$2 * c - hd),
    round4(r.$3 * c - hw),
    round4(r.$4 * c - hd),
  ];
}

/// Everything of the room [d] itself that is solid, as boxes in metres
/// (room space): `min` and `max` (x, y, z), and `of`, what it is part
/// of: `ground` (the floor and what is under it, a pit's sides being its
/// sides), `pit_<id>` (its floor), `kerb_<id>`, `wall_...` (doorways and
/// open passages left open), `window_<id>`, `ceiling`, `deck_<id>`. A
/// flight of stairs or a ramp has `shape` `wedge`: its box cut from the
/// top edge on one side to the foot on the other, `down` the way it goes
/// down. The things standing in the room are not in it: each has its own
/// node and `footprint`.
///
/// A rough room's rock stands out from these (its walls up to
/// [roughBulge]): there the drawn walls are the solid.
List<Map<String, Object?>> roomSolids(RoomDesign d) {
  const c = RoomDesign.cell;
  final t = roomWallDepth(d);
  final hw = d.widthM / 2, hd = d.depthM / 2, h = d.height;
  final out = <Map<String, Object?>>[];
  void put(String of, _Box b, [Map<String, Object?> more = const {}]) {
    if (b.x1 - b.x0 < 1e-6 || b.y1 - b.y0 < 1e-6 || b.z1 - b.z0 < 1e-6) return;
    out.add({
      'of': of,
      'min': [round4(b.x0), round4(b.y0), round4(b.z0)],
      'max': [round4(b.x1), round4(b.y1), round4(b.z1)],
      ...more,
    });
  }

  void rect(String of, (int, int, int, int) r, double y0, double y1) {
    final m = _metres(d, r);
    put(of, (x0: m[0], y0: y0, z0: m[1], x1: m[2], y1: y1, z1: m[3]));
  }

  // The ground, as deep as the deepest pit and a little more.
  var most = 0.0;
  for (final p in d.pits) {
    most = math.max(most, p.built);
  }
  final under = -most - 0.5;
  for (final r in planRects(d, d.isGround)) {
    rect('ground', r, under, 0);
  }
  for (final p in d.pits) {
    if (!p.bottomless) {
      rect(
        'pit_${p.id}',
        (p.x, p.z, p.x + p.width, p.z + p.depth),
        under,
        -p.deep,
      );
    }
    // (Its sides under the room's walls: ground there too.)
    for (final side in RoomWall.values) {
      final (a0, a1) = p.edgeSpan(side);
      final l = switch (side) {
        RoomWall.back => p.z - 1,
        RoomWall.front => p.z + p.depth,
        RoomWall.left => p.x - 1,
        RoomWall.right => p.x + p.width,
      };
      int? from;
      for (var a = a0; a <= a1; a++) {
        final off =
            a < a1 && !(side.alongX ? d.isFloor(a, l) : d.isFloor(l, a));
        if (off) from ??= a;
        if (!off && from != null) {
          rect(
            'ground',
            side.alongX ? (from, l, a, l + 1) : (l, from, l + 1, a),
            under,
            0,
          );
          from = null;
        }
      }
    }
    for (final k in _kerbs(d, p)) {
      put('kerb_${p.id}', (
        x0: k.$1,
        y0: 0,
        z0: k.$2,
        x1: k.$3,
        y1: RoomPit.kerbHeight,
        z1: k.$4,
      ));
    }
  }

  // The walls, their doorways open.
  for (final run in d.wallRuns) {
    // (From [a] to [b] metres along the wall's grid line.)
    void piece(String of, double a, double b, double y0, double y1) {
      final l = run.line * c;
      put(of, switch (run.side) {
        RoomWall.back => (
          x0: a - hw, y0: y0, z0: l - hd - t, x1: b - hw, y1: y1, z1: l - hd, //
        ),
        RoomWall.front => (
          x0: a - hw, y0: y0, z0: l - hd, x1: b - hw, y1: y1, z1: l - hd + t, //
        ),
        RoomWall.left => (
          x0: l - hw - t, y0: y0, z0: a - hd, x1: l - hw, y1: y1, z1: b - hd, //
        ),
        RoomWall.right => (
          x0: l - hw, y0: y0, z0: a - hd, x1: l - hw + t, y1: y1, z1: b - hd, //
        ),
      });
    }

    // (A crumbled one's top, stone by stone.)
    final tops = d.crumbled
        ? crumbledTops(d, run)
        : const <(double, double, double)>[];
    void wall(String of, double a, double b, double y0, double y1) {
      if (y1 < h - 1e-6 || tops.every((s) => s.$3 > h - 1e-6)) {
        return piece(of, a, b, y0, y1);
      }
      double topAt(double m) => [
        for (final s in tops)
          if (m > s.$1 && m < s.$2) s.$3,
      ].fold(h, math.min);
      final cuts = {
        a,
        b,
        for (final s in tops)
          for (final e in [s.$1, s.$2])
            if (e > a && e < b) e,
      }.toList()..sort();
      var from = a;
      for (var i = 1; i < cuts.length; i++) {
        final top = topAt((cuts[i - 1] + cuts[i]) / 2);
        if (i + 1 < cuts.length && topAt((cuts[i] + cuts[i + 1]) / 2) == top) {
          continue;
        }
        piece(of, from, cuts[i], y0, top);
        from = cuts[i];
      }
    }

    final holes = [
      for (final o in d.openings)
        if (o.wall == run.side && d.runOf(o) == run) o,
    ]..sort((a, b) => a.at.compareTo(b.at));
    // (A yard's walls have tops to stand on: the corner's square, which
    // the run reaches over, is solid too.)
    final reach = d.openSky && run.convexStart(d) ? t : 0.0;
    final low = run.side == RoomWall.back || run.side == RoomWall.right;
    var from = run.from * c - (low ? reach : 0);
    (double, double) across(RoomOpening o) {
      final inset = openingInsetOf(o);
      return (o.at * c + inset, (o.at + o.width) * c - inset);
    }

    for (var i = 0; i < holes.length;) {
      // (Openings over one another, off a deck and under it: together,
      // piece by piece along the wall.)
      final group = [holes[i]];
      var (a, b) = across(holes[i]);
      for (i++; i < holes.length && across(holes[i]).$1 < b - 1e-6; i++) {
        group.add(holes[i]);
        b = math.max(b, across(holes[i]).$2);
      }
      wall(run.name, from, a, 0, h);
      final cuts = {
        for (final o in group) ...[across(o).$1, across(o).$2],
      }.toList()..sort();
      for (var j = 0; j + 1 < cuts.length; j++) {
        final u0 = cuts[j], u1 = cuts[j + 1], m = (u0 + u1) / 2;
        final here = [
          for (final o in group)
            if (across(o).$1 < m && across(o).$2 > m)
              (o, openingHole(d, o.id)!),
        ]..sort((p, q) => p.$2.bottom.compareTo(q.$2.bottom));
        var y = 0.0;
        for (final (_, g) in here) {
          wall(run.name, u0, u1, y, g.bottom);
          y = g.top;
        }
        wall(run.name, u0, u1, y, h);
        for (final (o, g) in here) {
          if (o.kind == OpeningKind.window) {
            wall('window_${o.id}', u0, u1, g.bottom, g.top);
          }
        }
      }
      from = b;
    }
    wall(run.name, from, run.to * c + (low ? 0 : reach), 0, h);
  }

  // The ceiling: flat, or an arch in strips across its span.
  if (!d.crumbled && !d.openSky) {
    final (alongX, rise) = vaultRise(d);
    for (final r in planRects(d, d.isFloor)) {
      rect('ceiling', r, h, h + 0.2);
      if (rise <= 0) continue;
      final half = alongX ? hd : hw;
      final m = _metres(d, r);
      // (Narrower toward its sides, where it comes down steepest.)
      const n = 48;
      double across(int i) => -half * math.cos(math.pi * i / n);
      for (var i = 0; i < n; i++) {
        final a = across(i), b = across(i + 1);
        // (As low as it comes at the strip's side nearer the crown: it
        // never stands out from the arch that is seen.)
        final e = math.min(a.abs(), b.abs()) / half;
        final y = h - rise + rise * math.sqrt(math.max(0, 1 - e * e));
        final lo = math.max(a, alongX ? m[1] : m[0]);
        final hi = math.min(b, alongX ? m[3] : m[2]);
        if (hi <= lo) continue;
        put(
          'ceiling',
          alongX
              ? (x0: m[0], y0: y, z0: lo, x1: m[2], y1: h, z1: hi)
              : (x0: lo, y0: y, z0: m[1], x1: hi, y1: h, z1: m[3]),
        );
      }
    }
  }

  void wedge(String of, Map<String, Object?> s) {
    var r = (1 << 20, 1 << 20, 0, 0);
    for (final q in (s['cells']! as List).cast<List<int>>()) {
      r = (
        math.min(r.$1, q[0]),
        math.min(r.$2, q[1]),
        math.max(r.$3, q[0] + 1),
        math.max(r.$4, q[1] + 1),
      );
    }
    final m = _metres(d, r);
    put(
      of,
      (
        x0: m[0],
        y0: (s['bottom']! as List<double>)[1],
        z0: m[1],
        x1: m[2],
        y1: (s['top']! as List<double>)[1],
        z1: m[3],
      ),
      {'shape': 'wedge', 'down': s['down'], 'id': s['id']},
    );
  }

  // The decks: slab or ledge, columns, parapets and flights.
  for (final k in d.decks) {
    final of = 'deck_${k.id}';
    final m = _metres(d, (k.x, k.z, k.x + k.width, k.z + k.depth));
    final y0 = k.solid ? 0.0 : k.height - RoomDeck.slab;
    put(of, (x0: m[0], y0: y0, z0: m[1], x1: m[2], y1: k.height, z1: m[3]));
    for (final (x, z) in deckColumnCells(d, k)) {
      final (mx, mz) = d.cellCentre(x, z);
      put(of, (
        x0: mx - deckColumn / 2, y0: 0, z0: mz - deckColumn / 2, //
        x1: mx + deckColumn / 2, y1: y0, z1: mz + deckColumn / 2,
      ));
    }
    const pt = RoomDeck.parapetThickness;
    final top = k.height + k.parapetHeight;
    for (final side in RoomWall.values) {
      final (a0, a1) = k.edgeSpan(side);
      int? from;
      for (var a = a0; a <= a1; a++) {
        final on = a < a1 && parapetAt(d, k, side, a);
        if (on) from ??= a;
        if (on || from == null) continue;
        final (more0, more1) = parapetCorners(d, k, side, from, a);
        final u0 = from * c - (more0 ? pt : 0);
        final u1 = a * c + (more1 ? pt : 0);
        from = null;
        put(
          of,
          switch (side) {
            RoomWall.back => (
              x0: u0 - hw, y0: k.height, z0: m[1], //
              x1: u1 - hw, y1: top, z1: m[1] + pt,
            ),
            RoomWall.front => (
              x0: u0 - hw, y0: k.height, z0: m[3] - pt, //
              x1: u1 - hw, y1: top, z1: m[3],
            ),
            RoomWall.left => (
              x0: m[0], y0: k.height, z0: u0 - hd, //
              x1: m[0] + pt, y1: top, z1: u1 - hd,
            ),
            RoomWall.right => (
              x0: m[2] - pt, y0: k.height, z0: u0 - hd, //
              x1: m[2], y1: top, z1: u1 - hd,
            ),
          },
          {'part': 'parapet'},
        );
      }
    }
    for (final s in deckInfo(d, k)['stairs']! as List) {
      wedge(of, (s as Map).cast());
    }
  }
  for (final p in d.pits) {
    for (final s in pitInfo(d, p)['stairs'] as List? ?? const []) {
      wedge('pit_${p.id}', (s as Map).cast());
    }
  }
  return out;
}

/// The kerb round pit [p] in boxes (metres: x0, z0, x1, z1): where the
/// room is built with one ([pitEdgeAt], [pitEdgeHeight]).
List<(double, double, double, double)> _kerbs(RoomDesign d, RoomPit p) {
  if (p.edge != PitEdge.kerb) return const [];
  const c = RoomDesign.cell, w = RoomPit.edgeWidth;
  final x0 = p.x * c - d.widthM / 2, z0 = p.z * c - d.depthM / 2;
  final x1 = x0 + p.width * c, z1 = z0 + p.depth * c;
  bool on(double x, double z) {
    final cx = ((x + d.widthM / 2) / c).floor();
    final cz = ((z + d.depthM / 2) / c).floor();
    return d.isGround(cx, cz) &&
        pitEdgeAt(d, x, z)?.id == p.id &&
        pitEdgeHeight(d, p, x, z) > 0;
  }

  // (Quarter metres along each side; the corners with the long ones.)
  final out = <(double, double, double, double)>[];
  for (final (lo, hi, az, bz) in [
    (x0 - w, x1 + w, z0 - w, z0),
    (x0 - w, x1 + w, z1, z1 + w),
  ]) {
    double? from;
    for (var u = lo; u < hi + w - 1e-6; u += w) {
      final yes = u < hi - 1e-6 && on(u + w / 2, (az + bz) / 2);
      if (yes) from ??= u;
      if (!yes && from != null) {
        out.add((from, az, u, bz));
        from = null;
      }
    }
  }
  for (final (ax, bx) in [(x0 - w, x0), (x1, x1 + w)]) {
    double? from;
    for (var u = z0; u < z1 + w - 1e-6; u += w) {
      final yes = u < z1 - 1e-6 && on((ax + bx) / 2, u + w / 2);
      if (yes) from ??= u;
      if (!yes && from != null) {
        out.add((ax, from, bx, u));
        from = null;
      }
    }
  }
  return out;
}
