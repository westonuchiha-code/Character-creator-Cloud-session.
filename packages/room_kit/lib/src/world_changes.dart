/// Which of a world's tiles a change to its area touches, so that only
/// those are exported again (world_export.dart's `only`).
///
/// What was changed is found two ways: each entry of the design's lists
/// that is not as it was, where it was and where it is now; and what
/// comes of the change further off, by comparing what is worked out from
/// the two designs (the land as graded, the roads, the lights, the wires
/// between poles). A tile's own build looks [regionRound] metres past its
/// square, so that much is added round each. What cannot be placed on the
/// ground this way (the area's size, its sky, its wet ground, a race
/// track) touches every tile.
library;

import 'dart:convert';
import 'dart:math' as math;

import 'build.dart';
import 'catalogue.dart';
import 'design.dart';
import 'region.dart';
import 'world_cut.dart';
import 'world_export.dart';
import 'world_far.dart' show farBlockSpread;

/// The lists of a design whose entries are placed on the ground.
const _placed = {
  'objects',
  'buildings',
  'streets',
  'paths',
  'waters',
  'marks',
  'decks',
  'areas',
  'landforms',
  'fenceRuns',
  'closures',
  'linings',
};

/// The tiles ([tileSize] metres a side) of [now] whose files are not what
/// they were when the area was [was], by their ids (WORLD_FORMAT.md:
/// some tiles again). Null: every tile. Empty: nothing was changed.
///
/// It may name a tile that comes out the same; it never leaves out one
/// that does not.
///
/// [landStep]: how far apart (metres) the land as graded is compared; as
/// sculpted and painted it is compared at every point. What grades it (a
/// road, a plot, a level) reaches metres round itself, so nothing slips
/// between.
Set<String>? worldTilesChanged(
  RoomDesign was,
  RoomDesign now, {
  int tileSize = worldTileSize,
  int landStep = 4,
}) {
  // (A land of a million points is long to write out: not when it is the
  // very same.)
  final land = !identical(was.terrain, now.terrain);
  Map<String, Object?> written(RoomDesign d) =>
      (land ? d : d.copyWith(terrain: () => null)).toJson();
  final a = written(was), b = written(now);
  final keys = {
    for (final k in {...a.keys, ...b.keys})
      if (jsonEncode(a[k]) != jsonEncode(b[k])) k,
  };
  if (keys.isEmpty) return const {};
  // (An area up to 100 m is built whole whatever is asked of it.)
  if (!now.limits.big || !was.limits.big) return null;
  if (keys.difference({..._placed, 'terrain'}).isNotEmpty) return null;
  if (terrainGraded(was) != terrainGraded(now)) return null;
  // (The open sea goes all round the area, from any of its tiles' shores.)
  if (seaOf(was) != null || seaOf(now) != null) {
    if (keys.contains('waters') || keys.contains('terrain')) return null;
  }

  final grid = WorldGrid(now.widthM, now.depthM, tileSize.toDouble());
  final out = <String>{};
  void mark(double x, double z, double round) {
    final r = round + regionRound;
    out.addAll(
      worldTilesIn(now, tileSize, RoomRegion(x - r, z - r, x + r, z + r)),
    );
  }

  // A line, [round] metres either side of it: its corners and every few
  // metres between them.
  void markLine(List<(double, double)> pts, double round) {
    for (var i = 0; i < pts.length; i++) {
      final (x, z) = pts[i];
      mark(x, z, round);
      if (i == 0) continue;
      final (px, pz) = pts[i - 1];
      final far = math.max((x - px).abs(), (z - pz).abs());
      final n = (far / 16).ceil();
      for (var k = 1; k < n; k++) {
        mark(px + (x - px) * k / n, pz + (z - pz) * k / n, round);
      }
    }
  }

  // The roads: their lines as a game drives them, at their heights.
  final roadsToo = keys.any(
    const {
      'streets',
      'paths',
      'terrain',
      'landforms',
      'buildings',
      'waters',
      'areas',
      'closures',
    }.contains,
  );
  Map<String, Map<String, Object?>> roadsOf(RoomDesign d) => {
    for (final r in streetGameData(d)) r['id']! as String: r,
  };
  final roadsWas = roadsToo ? roadsOf(was) : const <String, Never>{};
  final roadsNow = roadsToo ? roadsOf(now) : const <String, Never>{};
  void markRoad(String id) {
    for (final roads in [roadsWas, roadsNow]) {
      if (roads[id] case final r?) markLine(_roadLine(r), _roadRound(r));
    }
  }

  for (final id in {...roadsWas.keys, ...roadsNow.keys}) {
    final w = roadsWas[id], n = roadsNow[id];
    if (jsonEncode(w) == jsonEncode(n)) continue;
    // (Laid as it was, only higher or lower somewhere, or met by another
    // at an end: those stretches of it.)
    if (w == null || n == null || !_laidTheSame(w, n)) {
      markRoad(id);
      continue;
    }
    final from = _roadLine(w), to = _roadLine(n);
    final ys = [
      for (final r in [w, n]) _roadPoints(r),
    ];
    for (var k = 0; k < to.length; k++) {
      if (jsonEncode(ys[0][k]) == jsonEncode(ys[1][k])) continue;
      mark(from[k].$1, from[k].$2, _roadRound(w));
      mark(to[k].$1, to[k].$2, _roadRound(n));
    }
    if (jsonEncode(w['ends']) != jsonEncode(n['ends'])) {
      for (final (x, z) in [to.first, to.last]) {
        mark(x, z, _roadRound(n));
      }
    }
  }

  // Each entry that is not as it was, there and here.
  const cell = RoomDesign.cell;
  final hw = now.widthM / 2, hd = now.depthM / 2;
  for (final key in keys.intersection(_placed)) {
    final before = _entries(a[key]), after = _entries(b[key]);
    // (In another order: what is drawn over what may change.)
    final kept = [
      for (final id in before.keys)
        if (after.containsKey(id)) id,
    ];
    final still = [
      for (final id in after.keys)
        if (before.containsKey(id)) id,
    ];
    if (jsonEncode(kept) != jsonEncode(still)) return null;
    for (final id in {...before.keys, ...after.keys}) {
      if (jsonEncode(before[id]) == jsonEncode(after[id])) continue;
      for (final (d, e) in [(was, before[id]), (now, after[id])]) {
        if (e == null) continue;
        if (!_mark(key, d, e, hw, hd, cell, mark, markLine, markRoad)) {
          return null;
        }
      }
    }
  }

  // The lights: a tile's build takes in each that is nearer than four
  // times as far as it shines, and 8 m (build.dart); a far block's land
  // in each that is as near to what it takes the mean of.
  final wide = math.max(8.0, farBlockSpread(tileSize.toDouble()));
  Map<String, (String, RoomLight)> lightsOf(RoomDesign d) => {
    for (final l in worldLights(d)) l.objectId: (_told(l), l),
  };
  final lit = lightsOf(was), litNow = lightsOf(now);
  for (final id in {...lit.keys, ...litNow.keys}) {
    if (lit[id]?.$1 == litNow[id]?.$1) continue;
    for (final l in [lit[id]?.$2, litNow[id]?.$2]) {
      if (l == null) continue;
      final round = math.max(0.0, 4 * l.tag.range + wide - regionRound);
      mark(l.position.x, l.position.z, round);
    }
  }

  // The wires, from pole to pole.
  if (was.wires || now.wires) {
    Map<String, List<(double, double)>> wiresOf(RoomDesign d) => {
      if (d.wires)
        for (final ((p, q), runs) in poleWireLinks(d))
          '$p $q ${runs.join()}': [
            for (final run in runs)
              for (final v in run) (v.x, v.z),
          ],
    };
    final w = wiresOf(was), n = wiresOf(now);
    for (final (one, other) in [(w, n), (n, w)]) {
      for (final e in one.entries) {
        if (!other.containsKey(e.key)) markLine(e.value, 0);
      }
    }
  }

  // The land: as sculpted and painted, at every point of it.
  if (keys.contains('terrain')) {
    final a = was.terrain, b = now.terrain;
    final paint = _paintChanged(a, b);
    if (paint == null) return null;
    final stepX = now.widthM / (b!.nx - 1), stepZ = now.depthM / (b.nz - 1);
    for (var j = 0; j < b.nz; j++) {
      for (var i = 0; i < b.nx; i++) {
        final p = j * b.nx + i;
        if (!paint[p] && a!.heights[p] == b.heights[p]) continue;
        mark(i * stepX - hw, j * stepZ - hd, RoomTerrain.spacing);
      }
    }
  }
  // And as graded.
  if (roadsToo) {
    final nx = (now.widthM / landStep).ceil();
    final nz = (now.depthM / landStep).ceil();
    for (var j = 0; j <= nz; j++) {
      for (var i = 0; i <= nx; i++) {
        final gx = i * now.width / nx, gz = j * now.depth / nz;
        if (landAtGrid(was, gx, gz) == landAtGrid(now, gx, gz)) continue;
        mark(gx * cell - hw, gz * cell - hd, landStep.toDouble());
      }
    }
  }

  // (The files there are once go with the first tile.)
  if (out.isNotEmpty) out.add(grid.id(0));
  return out;
}

/// What there is to a light.
String _told(RoomLight l) {
  final t = l.tag, b = t.beam;
  return '${l.position} ${l.on} ${t.colour} ${t.range} ${t.power} $b';
}

/// The entries of a list in a design's file by their ids (a mark has
/// none: by its place).
Map<String, Map<String, Object?>> _entries(Object? list) => {
  if (list is List)
    for (final e in list.cast<Map<String, Object?>>())
      (e['id'] ?? '${e['kind']} ${e['x']} ${e['z']} ${e['facing']}').toString():
          e,
};

/// A road's middle line, every couple of metres, as a game drives it.
List<List<Object?>> _roadPoints(Map<String, Object?> road) =>
    ((road['centreLine']! as Map)['points']! as List).cast<List<Object?>>();

List<(double, double)> _roadLine(Map<String, Object?> road) => [
  for (final p in _roadPoints(road))
    ((p[0]! as num).toDouble(), (p[2]! as num).toDouble()),
];

/// How far from its middle line a road and what stands along it reach.
double _roadRound(Map<String, Object?> road) =>
    (road['width']! as num) + 2 * (road['walk']! as num).toDouble() + 4;

/// Whether two states of a road differ at most in the heights and places
/// of its points and in what its ends meet.
bool _laidTheSame(Map<String, Object?> a, Map<String, Object?> b) {
  if (_roadPoints(a).length != _roadPoints(b).length) return false;
  Map<String, Object?> rest(Map<String, Object?> r) => {
    for (final e in r.entries)
      if (!const {'centreLine', 'lanes', 'ends'}.contains(e.key))
        e.key: e.value,
    'at': (r['centreLine']! as Map)['s'],
    'lanes': [for (final l in r['lanes']! as List) (l as Map)['id']],
  };
  return jsonEncode(rest(a)) == jsonEncode(rest(b));
}

/// All the widths, depths and lengths in [e], in cells: no part of it is
/// further from its place than that.
double _sizes(Object? e) => switch (e) {
  final Map<Object?, Object?> m => m.entries.fold(
    0,
    (n, f) =>
        n +
        (f.value is num && const {'width', 'depth', 'length'}.contains(f.key)
            ? (f.value! as num).abs().toDouble()
            : f.key == 'wings'
            ? _sizes(f.value)
            : 0),
  ),
  final List<Object?> l => l.fold(0, (n, v) => n + _sizes(v)),
  _ => 0,
};

/// Marks where the entry [e] of [d]'s list [key] is; false: no telling.
bool _mark(
  String key,
  RoomDesign d,
  Map<String, Object?> e,
  double hw,
  double hd,
  double cell,
  void Function(double x, double z, double round) mark,
  void Function(List<(double, double)> pts, double round) markLine,
  void Function(String id) markRoad,
) {
  double m(Object? v) => (v! as num) * cell;
  // (A street's own line is its road's: made of pieces, it has no
  // points of its own.)
  if (key == 'streets') {
    markRoad(e['id']! as String);
    return true;
  }
  if (e['street'] case final String s) {
    if (!d.streets.any((x) => x.id == s)) return true;
    markRoad(s);
    // (The road's data is only made when something under it changed.)
    if (key == 'closures') return true;
    for (final r in streetGameData(d)) {
      if (r['id'] == s) markLine(_roadLine(r), _roadRound(r) + _sizes(e));
    }
    return true;
  }
  if (e['building'] case final String id) {
    for (final b in d.buildings) {
      if (b.id != id) continue;
      final j = b.toJson();
      // (Its yard stands off from its walls.)
      final yard = e['yard'];
      mark(
        m(j['x']) - hw,
        m(j['z']) - hd,
        _sizes(j) * cell + (yard is num ? yard.toDouble() : 0),
      );
    }
    return true;
  }
  if (e['points'] case final List<Object?> pts when pts.isNotEmpty) {
    markLine([
      for (final p in pts.cast<List<Object?>>()) (m(p[0]) - hw, m(p[1]) - hd),
    ], _sizes(e) * cell);
    return true;
  }
  if (e['x'] is! num || e['z'] is! num) return false;
  var round = _sizes(e) * cell;
  if (key == 'objects') {
    final t = roomObjectType(e['type']! as String);
    if (t != null) round += (t.w + t.d) * cell;
  }
  mark(m(e['x']) - hw, m(e['z']) - hd, round);
  return true;
}

/// Whether each point of the land is painted otherwise in [b] than in
/// [a] (null: not to be compared point by point).
List<bool>? _paintChanged(RoomTerrain? a, RoomTerrain? b) {
  if (a == null || b == null || a.nx != b.nx || a.nz != b.nz) return null;
  // (Its first ground lies under all the others, and their order is how
  // they lie over each other.)
  if (jsonEncode(a.grounds) != jsonEncode(b.grounds)) return null;
  final n = a.nx * a.nz;
  return List.generate(n, (p) {
    for (var l = 0; l < a.grounds.length; l++) {
      if (a.paint[l * n + p] != b.paint[l * n + p]) return true;
    }
    return false;
  });
}
