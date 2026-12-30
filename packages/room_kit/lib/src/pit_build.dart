part of 'build.dart';

// The indoor floor of a room with pits (pits.dart): the floor with its
// holes, each hole's edge, and the pits under them. All of it is cut
// along one set of lines, so the floor, the edges, the pits' sides and
// their floors share their corners and no crack opens between them. The
// pits draw under the floor (layer -3, the floor -2): seen from the
// room, whatever of a pit the floor hides is drawn over.

/// The layer a pit's inside is drawn on: under the floor.
const pitLayer = -3;

/// How far a rough room's pit's sides bulge in at most.
const roughPit = 0.25;

/// What [_pitFloor] knows of one square of its grid.
class _PitSquare {
  _PitSquare(this.pit, this.height, {this.edge});

  /// The pit it is the floor of (null: the room's floor or an edge).
  final RoomPit? pit;
  final double height;

  /// The pit whose edge it is in.
  final RoomPit? edge;
}

/// A mesh whose corners are shared by their key, with colours.
class _SharedMesh {
  final b = MeshBuilder();
  final colours = <int>[];
  final _at = <Object, int>{};

  int vertex(Object key, List<double> v, int Function() colour) =>
      _at[key] ??= () {
        colours.add(colour());
        return b.vertex(v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7]);
      }();

  void quad(int a, int bb, int c, int d) {
    b
      ..triangle(a, bb, c)
      ..triangle(a, c, d);
  }

  bool get isEmpty => colours.isEmpty;

  Mesh build() {
    final m = b.build();
    return Mesh(
      positions: m.positions,
      normals: m.normals,
      uvs: m.uvs,
      indices: m.indices,
      colors: Uint32List.fromList(colours),
    );
  }
}

int _grey(double k) {
  final v = (255 * k).round().clamp(0, 255);
  return 0xFF000000 | v << 16 | v << 8 | v;
}

/// The colour a pit's edge has when none is chosen: stone, light on a
/// dark floor and dark on a light one, so the edge reads from afar.
int pitEdgeColour(RoomPit p, RoomFinish floor) {
  if (p.edgeColour case final c?) return c;
  final c = floor.colour;
  final light =
      (0.3 * (c >> 16 & 0xFF) + 0.59 * (c >> 8 & 0xFF) + 0.11 * (c & 0xFF)) /
      255;
  return light > 0.5 ? 0xFF565058 : 0xFFCDC3AE;
}

/// The finish [id] of a pit's side or floor: a wall's or a floor's.
RoomFinish _pitFinish(String id) {
  final w = roomFinish(id, FinishUse.walls);
  return w.id == id ? w : roomFinish(id, FinishUse.floor);
}

/// How high pit [p]'s edge stands at ([x], [z]): a kerb's, 0 where a
/// border is or a flight goes down through it.
double pitEdgeHeight(RoomDesign d, RoomPit p, double x, double z) {
  if (p.edge != PitEdge.kerb) return 0;
  const c = RoomDesign.cell;
  final hw = d.widthM / 2, hd = d.depthM / 2;
  for (final s in p.stairs) {
    final along = s.side.alongX ? x + hw : z + hd;
    if (along < s.at * c || along > (s.at + s.width) * c) continue;
    final out = switch (s.side) {
      RoomWall.back => p.z * c - (z + hd),
      RoomWall.front => z + hd - (p.z + p.depth) * c,
      RoomWall.left => p.x * c - (x + hw),
      RoomWall.right => x + hw - (p.x + p.width) * c,
    };
    if (out > 0 && out < RoomPit.edgeWidth + 1e-6) return 0;
  }
  return RoomPit.kerbHeight;
}

/// The pit whose edge covers ([x], [z]) (floor): the nearest one with an
/// edge within [RoomPit.edgeWidth]; null: plain floor.
RoomPit? pitEdgeAt(RoomDesign d, double x, double z) {
  const c = RoomDesign.cell;
  RoomPit? best;
  var bestD = RoomPit.edgeWidth + 1e-6;
  for (final p in d.pits) {
    if (p.edge == PitEdge.none) continue;
    final x0 = p.x * c - d.widthM / 2, z0 = p.z * c - d.depthM / 2;
    final x1 = x0 + p.width * c, z1 = z0 + p.depth * c;
    final dx = x < x0 ? x0 - x : (x > x1 ? x - x1 : 0.0);
    final dz = z < z0 ? z0 - z : (z > z1 ? z - z1 : 0.0);
    final off = math.max(dx, dz);
    if (off < bestD) (best, bestD) = (p, off);
  }
  return best;
}

/// The lines a room with pits is cut along on one axis (metres): its
/// plan's, the pits' and their edges', no two more than [most] apart.
List<double> _pitLines(RoomDesign d, bool alongX, double most) {
  const c = RoomDesign.cell;
  final half = (alongX ? d.widthM : d.depthM) / 2;
  final size = (alongX ? d.width : d.depth) * c;
  final at = <int>{0, (size * 1000).round()};
  void add(double v) => at.add((v.clamp(0.0, size) * 1000).round());
  if (!d.rectangular) {
    for (final (x0, z0, x1, z1) in floorRects(d)) {
      add((alongX ? x0 : z0) + half);
      add((alongX ? x1 : z1) + half);
    }
  }
  for (final p in d.pits) {
    final a = (alongX ? p.x : p.z) * c;
    final b = a + (alongX ? p.width : p.depth) * c;
    add(a);
    add(b);
    if (p.edge != PitEdge.none) {
      add(a - RoomPit.edgeWidth);
      add(b + RoomPit.edgeWidth);
    }
    for (final s in p.stairs) {
      if (s.side.alongX != alongX) continue;
      add(s.at * c);
      add((s.at + s.width) * c);
    }
  }
  final hard = at.toList()..sort();
  final out = <double>[hard.first / 1000 - half];
  for (var i = 1; i < hard.length; i++) {
    final a = hard[i - 1] / 1000, b = hard[i] / 1000;
    final n = math.max(1, ((b - a) / most - 1e-6).ceil());
    for (var k = 1; k <= n; k++) {
      out.add(a + (b - a) * k / n - half);
    }
  }
  return out;
}

/// The heights (metres, from the kerb's top down) a pit's sides are cut
/// at: close under the floor, farther apart deeper, and at every pit's
/// floor (so pits that open into each other share their corners).
List<double> _pitRows(RoomDesign d) {
  var most = 0.0;
  final at = <double>{RoomPit.kerbHeight, 0};
  for (final p in d.pits) {
    most = math.max(most, p.built);
    at.add(-p.built);
  }
  final step = d.rough ? 0.5 : 1.0;
  for (var y = 0.0; y < most;) {
    y += y < 1 ? 0.5 : (y < 6 ? step : step * 2);
    if (y < most) at.add(-y);
  }
  final out = at.toList()..sort((a, b) => b.compareTo(a));
  // (No sliver of a row by a pit's floor.)
  final floors = {for (final p in d.pits) -p.built};
  return [
    for (final (i, y) in out.indexed)
      if (i < 2 ||
          floors.contains(y) ||
          !floors.any((f) => (f - y).abs() < 0.2))
        y,
  ];
}

/// The floor of [d] with its holes, its pits' edges, and each pit
/// (`pit_<id>`, its extras [pitInfo]: its sides, floor, liquid and
/// flights under it). The finishes it uses go in [textures].
List<RoomPart> _pitFloor(
  RoomDesign d,
  RoomFinish floor,
  RoomFinish walls,
  double g,
  Map<String, (RoomFinish, Uint32List)> textures,
) {
  const c = RoomDesign.cell;
  final hw = d.widthM / 2, hd = d.depthM / 2;
  final xs = _pitLines(d, true, 0.5 * g), zs = _pitLines(d, false, 0.5 * g);
  final rows = _pitRows(d);
  final nx = xs.length - 1, nz = zs.length - 1;

  // What each square is (null: no floor there).
  final squares = List<_PitSquare?>.filled(nx * nz, null);
  _PitSquare? at(int i, int j) =>
      i < 0 || j < 0 || i >= nx || j >= nz ? null : squares[j * nx + i];
  for (var j = 0; j < nz; j++) {
    for (var i = 0; i < nx; i++) {
      final mx = (xs[i] + xs[i + 1]) / 2, mz = (zs[j] + zs[j + 1]) / 2;
      final cx = ((mx + hw) / c).floor(), cz = ((mz + hd) / c).floor();
      if (!d.isFloor(cx, cz)) continue;
      final p = d.pitAt(cx, cz);
      if (p != null) {
        squares[j * nx + i] = _PitSquare(p, -p.built);
        continue;
      }
      final e = pitEdgeAt(d, mx, mz);
      squares[j * nx + i] = _PitSquare(
        null,
        e == null ? 0 : pitEdgeHeight(d, e, mx, mz),
        edge: e,
      );
    }
  }

  // Finishes by key, each in the room's textures once.
  String put(String key, RoomFinish f) {
    textures[key] ??= (f, f.pixels());
    return key;
  }

  final main = _SharedMesh();
  final edges = {for (final p in d.pits) p.id: _SharedMesh()};
  final sides = {for (final p in d.pits) p.id: _SharedMesh()};
  final floors = {for (final p in d.pits) p.id: _SharedMesh()};
  final water = {for (final p in d.pits) p.id: _SharedMesh()};
  final sideFinish = {
    for (final p in d.pits)
      p.id: p.walls == null ? walls : _pitFinish(p.walls!),
  };
  final floorFinish = {
    for (final p in d.pits)
      p.id: p.floor == null ? floor : _pitFinish(p.floor!),
  };
  final cap = {
    for (final p in d.pits) p.id: copingFinish(pitEdgeColour(p, floor)),
  };

  // Whether a corner of pit [p]'s floor is against one of its sides.
  bool cornered(RoomPit p, int i, int j) {
    for (final (a, b) in [(i - 1, j - 1), (i, j - 1), (i - 1, j), (i, j)]) {
      final s = at(a, b);
      if (s == null || s.height > -p.built + 1e-6) return true;
    }
    return false;
  }

  void flat(
    _SharedMesh m,
    int i,
    int j,
    double y,
    double metres,
    int Function(int i, int j) colour, {
    bool down = false,
  }) {
    int v(int a, int b) => m.vertex(
      (a, b, y, down),
      [
        xs[a],
        y,
        zs[b],
        0,
        down ? -1.0 : 1.0,
        0,
        xs[a] / metres,
        1 + zs[b] / metres,
      ],
      () => colour(a, b),
    );
    final a = v(i, j), b = v(i + 1, j), e = v(i + 1, j + 1), f = v(i, j + 1);
    down ? m.quad(a, b, e, f) : m.quad(a, f, e, b);
  }

  for (var j = 0; j < nz; j++) {
    for (var i = 0; i < nx; i++) {
      final s = at(i, j);
      if (s == null) continue;
      if (s.pit case final p?) {
        // (Darker along the foot of its sides.)
        final k = p.bottomless ? 0.0 : pitLight(p, p.deep);
        flat(
          floors[p.id]!,
          i,
          j,
          s.height,
          floorFinish[p.id]!.metres,
          (a, b) => _grey(cornered(p, a, b) ? k * 0.75 : k),
        );
        if (p.wet) {
          // (As a lake's: darker where deeper; its underside too, for a
          // camera under it.)
          final v = _grey(1 - math.min(3, p.liquidDepth) * 0.12);
          final under = _grey(0.7 * (1 - math.min(3, p.liquidDepth) * 0.12));
          flat(water[p.id]!, i, j, -p.level, 2, (_, _) => v);
          flat(water[p.id]!, i, j, -p.level, 2, (_, _) => under, down: true);
        }
        continue;
      }
      if (s.edge case final e?) {
        flat(
          edges[e.id]!,
          i,
          j,
          s.height,
          cap[e.id]!.metres,
          (_, _) => 0xFFFFFFFF,
        );
      } else {
        flat(main, i, j, 0, floor.metres, (_, _) => 0xFFFFFFFF);
      }
    }
  }

  // An upright face on the line between a square and a lower one: from
  // [top] down to [low], facing the lower.
  void upright(int i, int j, RoomWall side, double top, _PitSquare low) {
    // (Its two corners, left to right as seen from the lower square.)
    final (a, b, nxx, nzz) = switch (side) {
      // (The higher square is behind the lower: facing +z.)
      RoomWall.back => ((i, j), (i + 1, j), 0.0, 1.0),
      RoomWall.front => ((i + 1, j + 1), (i, j + 1), 0.0, -1.0),
      RoomWall.left => ((i, j + 1), (i, j), 1.0, 0.0),
      RoomWall.right => ((i + 1, j), (i + 1, j + 1), -1.0, 0.0),
    };
    final ys = [
      for (final y in rows)
        if (y <= top + 1e-6 && y >= low.height - 1e-6) y,
    ];
    for (var r = 0; r + 1 < ys.length; r++) {
      final y0 = ys[r], y1 = ys[r + 1];
      // (Over the floor: the kerb's stone; under it, the pit's side.)
      final stone = y0 > 1e-6;
      final own = low.pit;
      final kerb = own == null || stone;
      final edge = !kerb
          ? null
          : (low.edge ??
                at(
                  i +
                      (side == RoomWall.left
                          ? -1
                          : side == RoomWall.right
                          ? 1
                          : 0),
                  j +
                      (side == RoomWall.back
                          ? -1
                          : side == RoomWall.front
                          ? 1
                          : 0),
                )?.edge);
      if (kerb && edge == null) continue;
      final m = kerb ? edges[edge!.id]! : sides[own.id]!;
      final metres = kerb ? cap[edge!.id]!.metres : sideFinish[own.id]!.metres;
      int v((int, int) q, double y) => m.vertex(
        (q, y, side),
        [
          xs[q.$1],
          y,
          zs[q.$2],
          nxx,
          0,
          nzz,
          (nzz * xs[q.$1] - nxx * zs[q.$2]) / metres,
          1 - y / metres,
        ],
        () => kerb ? 0xFFE4E4E4 : _grey(_sideLight(own, -y)),
      );
      m.quad(v(a, y1), v(b, y1), v(b, y0), v(a, y0));
    }
  }

  for (var j = 0; j < nz; j++) {
    for (var i = 0; i < nx; i++) {
      final low = at(i, j);
      if (low == null) continue;
      for (final (side, di, dj) in const [
        (RoomWall.back, 0, -1),
        (RoomWall.front, 0, 1),
        (RoomWall.left, -1, 0),
        (RoomWall.right, 1, 0),
      ]) {
        final o = at(i + di, j + dj);
        // (Against a room wall: up to the wall's foot.)
        final top = o == null ? 0.0 : o.height;
        if (top > low.height + 1e-6) upright(i, j, side, top, low);
      }
    }
  }

  // The floor goes on a little under the walls (not through a doorway),
  // so no speck of what is behind shows where a wall's foot, cut in
  // lengths of its own, meets it.
  const tuck = 0.06;
  final doorways = {
    for (final o in d.openings)
      if (o.kind == OpeningKind.door) ...[
        for (final q in openingCells(d, o)) (o.wall, q),
      ],
  };
  for (var j = 0; j < nz; j++) {
    for (var i = 0; i < nx; i++) {
      final square = at(i, j);
      if (square == null) continue;
      // (Over a pit: its sides', which meet the wall there.)
      final pit = square.pit;
      final m = pit == null ? main : sides[pit.id]!;
      final metres = (pit == null ? floor : sideFinish[pit.id]!).metres;
      final colour = pit == null ? 0xFFFFFFFF : _grey(_sideLight(pit, 0));
      final cx = (((xs[i] + xs[i + 1]) / 2 + hw) / c).floor();
      final cz = (((zs[j] + zs[j + 1]) / 2 + hd) / c).floor();
      for (final (side, di, dj) in const [
        (RoomWall.back, 0, -1),
        (RoomWall.front, 0, 1),
        (RoomWall.left, -1, 0),
        (RoomWall.right, 1, 0),
      ]) {
        if (at(i + di, j + dj) != null) continue;
        if (doorways.contains((side, (cx, cz)))) continue;
        final x0 = di > 0 ? xs[i + 1] : xs[i] - (di < 0 ? tuck : 0);
        final x1 = di < 0 ? xs[i] : xs[i + 1] + (di > 0 ? tuck : 0);
        final z0 = dj > 0 ? zs[j + 1] : zs[j] - (dj < 0 ? tuck : 0);
        final z1 = dj < 0 ? zs[j] : zs[j + 1] + (dj > 0 ? tuck : 0);
        int v(double x, double z) => m.vertex(
          (x, z, 'tuck'),
          [x, 0, z, 0, 1, 0, x / metres, 1 + z / metres],
          () => colour,
        );
        m.quad(v(x0, z0), v(x0, z1), v(x1, z1), v(x1, z0));
      }
    }
  }

  final out = <RoomPart>[
    RoomPart('floor', mesh: main.build(), material: 'floor', layer: -2),
  ];
  for (final p in d.pits) {
    final kit = ShapeKit();
    for (final s in p.stairs) {
      final (k, f) = p.flight(s);
      _stairs(d, k, f, kit);
    }
    final side = sides[p.id]!, bed = floors[p.id]!, top = water[p.id]!;
    final sideKey = p.walls == null
        ? 'walls'
        : put('pit:${p.walls}', sideFinish[p.id]!);
    final bedKey = p.floor == null
        ? 'floor'
        : put('pit:${p.floor}', floorFinish[p.id]!);
    out.add(
      RoomPart(
        'pit_${p.id}',
        extras: pitInfo(d, p),
        children: [
          if (!edges[p.id]!.isEmpty)
            RoomPart(
              'pit_${p.id}_edge',
              mesh: edges[p.id]!.build(),
              material: put('pit:${cap[p.id]!.id}', cap[p.id]!),
              layer: -2,
            ),
          if (!side.isEmpty)
            RoomPart(
              'pit_${p.id}_sides',
              mesh: d.rough ? _roughPitSides(side.build(), d) : side.build(),
              material: sideKey,
              layer: pitLayer,
            ),
          RoomPart(
            'pit_${p.id}_floor',
            mesh: bed.build(),
            material: bedKey,
            layer: pitLayer,
          ),
          if (kit.parts.isNotEmpty)
            RoomPart(
              'pit_${p.id}_build',
              mesh: _inPitLight(p, _merge(kit.parts, all: kit.parts)),
              layer: pitLayer,
            ),
          if (!top.isEmpty)
            RoomPart(
              'pit_${p.id}_liquid',
              mesh: top.build(),
              material: put(
                'water:${waterFinish(p.liquidColour).id.substring(6)}',
                waterFinish(p.liquidColour),
              ),
              layer: pitLayer,
            ),
        ],
      ),
    );
  }
  return out;
}

/// How light pit [p]'s side is [down] metres under the floor: in the
/// shade from its very top.
double _sideLight(RoomPit p, double down) =>
    p.bottomless ? pitLight(p, math.max(0.02, down)) : pitLight(p, down) * 0.92;

/// [m] (blocks in pit [p], room space) in the light it gets there.
Mesh _inPitLight(RoomPit p, Mesh m) => _recoloured(
  m,
  Uint32List.fromList([
    for (var i = 0; i < m.vertexCount; i++)
      shade(m.colors![i], pitLight(p, -m.positions[i * 3 + 1])),
  ]),
);

/// A rough room's pits' sides ([m], room space): bulging into the pit in
/// lumps, true along the top, by the flights and at corners shared with
/// the floor.
Mesh _roughPitSides(Mesh m, RoomDesign d) {
  const c = RoomDesign.cell;
  final p = Float32List.fromList(m.positions);
  // (Every way each corner's faces face: where two sides meet it moves
  // out from both, so they stay joined.)
  final ways = <(int, int, int), Set<(int, int)>>{};
  (int, int, int) key(int i) => (
    (m.positions[i] * 1000).round(),
    (m.positions[i + 1] * 1000).round(),
    (m.positions[i + 2] * 1000).round(),
  );
  for (var i = 0; i + 2 < p.length; i += 3) {
    (ways[key(i)] ??= {}).add((m.normals[i].round(), m.normals[i + 2].round()));
  }
  final flights = [
    for (final q in d.pits)
      for (final s in q.stairs)
        for (final (x, z) in q.stairCells(s))
          (x * c - d.widthM / 2, z * c - d.depthM / 2),
  ];
  for (var i = 0; i + 2 < p.length; i += 3) {
    final x = p[i], y = p[i + 1], z = p[i + 2];
    var fade = (-y / 0.5).clamp(0.0, 1.0);
    for (final (x0, z0) in flights) {
      final dx = x < x0 ? x0 - x : (x > x0 + c ? x - x0 - c : 0.0);
      final dz = z < z0 ? z0 - z : (z > z0 + c ? z - z0 - c : 0.0);
      fade = math.min(
        fade,
        (math.sqrt(dx * dx + dz * dz) / 0.4).clamp(0.0, 1.0),
      );
    }
    final a = roughPit * (0.1 + 0.9 * _rockField(x + 5, y, z + 13)) * fade;
    for (final (ox, oz) in ways[key(i)]!) {
      // (A corner that sticks out into the pit faces two opposite ways of
      // no wall: never so for a pit's upright sides.)
      p[i] += ox * a;
      p[i + 2] += oz * a;
    }
  }
  return _faceted(p, m);
}

/// What a game needs of pit [p]: its id, where it is (cells and metres),
/// what someone falling in meets, how deep it is, its edge as a loop on
/// the floor, its liquid's surface and depth, and its flights.
Map<String, Object?> pitInfo(RoomDesign d, RoomPit p) {
  const c = RoomDesign.cell;
  final x0 = round4(p.x * c - d.widthM / 2);
  final z0 = round4(p.z * c - d.depthM / 2);
  final x1 = round4(x0 + p.width * c), z1 = round4(z0 + p.depth * c);
  return {
    'pit': p.id,
    'cells': [p.x, p.z, p.width, p.depth],
    'area': [x0, z0, x1, z1],
    'kind': p.lands,
    // (A bottomless one's is how far down it is drawn: no floor there.)
    'depth': round4(p.built),
    if (p.bottomless) 'bottomless': true else 'floorY': round4(-p.deep),
    'edge': {
      'style': p.edge.name,
      if (p.edge != PitEdge.none) 'width': RoomPit.edgeWidth,
      if (p.edge == PitEdge.kerb) 'height': RoomPit.kerbHeight,
      'loop': [
        [x0, 0, z0],
        [x1, 0, z0],
        [x1, 0, z1],
        [x0, 0, z1],
      ],
      // (Its sides that open into another pit: no floor there.)
      'opensInto': [
        for (final o in d.pits)
          if (o.id != p.id && p.touches(o)) o.id,
      ],
    },
    if (p.wet)
      'liquid': {
        'kind': p.liquid!.name,
        'colour': colourHex(p.liquidColour),
        'surfaceY': round4(-p.level),
        'depth': round4(p.liquidDepth),
        'swim': p.liquidDepth >= RoomPit.swimDepth,
        'node': 'pit_${p.id}_liquid',
      },
    if (p.stairs.isNotEmpty)
      'stairs': [
        for (final s in p.stairs)
          () {
            final (k, f) = p.flight(s);
            // (Its side as the pit's own, not the floor's beside it.)
            return {..._stairs(d, k, f, null), 'side': s.side.name};
          }(),
      ],
  };
}
