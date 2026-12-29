part of 'world_export.dart';

/// A big area ([RoomLimits.big]) made to be looked at, a tile at a time
/// (the Room Creator's stage and walk mode): each tile as it is close to
/// ([near]), each as it is from far off ([far]: the world files' own far
/// version, `buildFarTile`), and the whole of it roughly, at once
/// ([rough]). All in the area's own metres, so they stand side by side in
/// one scene. The same parts the exporter writes: a tile is cut and its
/// things are given to it as in the files.
///
/// What is worked out from the design alone (the roads as driven, their
/// ribbons) is kept from one tile to the next.
class WorldTiles {
  WorldTiles(
    this.design, {
    int tileSize = worldTileSize,
    this.look = FacetLook.ps1,
  }) : grid = WorldGrid(design.widthM, design.depthM, tileSize.toDouble());

  final RoomDesign design;
  final WorldGrid grid;
  final FacetLook look;
  late final _Area _area = _Area(design);

  /// Tile [i] as it is close to, with the lights standing in it, and as
  /// it is from far off.
  ({RoomModel near, RoomModel far}) tile(int i) {
    final w = _World(design, grid, look, _area, only: i, allLooks: false);
    return (near: _near(w, i), far: _far(w, i));
  }

  RoomModel _near(_World w, int i) {
    final parts = [for (final (_, p) in w._parts[i]) p];
    return RoomModel(
      design,
      _standing('tile_${grid.id(i)}', i, parts),
      _usedBy(parts, w.model.textures),
      [
        for (final l in w.model.lights)
          if (grid.tileAt(l.position.x, l.position.z) == i) l,
      ],
      items: w.model.items,
    );
  }

  /// Tile [i] from far off: a few hundred triangles, its colours in its
  /// corners (its pictures' own colour from far off with them).
  RoomModel far(int i) =>
      _far(_World(design, grid, look, _area, only: i, allLooks: false), i);

  RoomModel _far(_World w, int i) {
    final parts = [for (final p in w.far(i).parts) _tinted(p)];
    return RoomModel(
      design,
      _standing('far_${grid.id(i)}', i, parts),
      _usedBy(parts, w.model.textures),
      const [],
    );
  }

  RoomPart _standing(String name, int i, List<RoomPart> parts) => RoomPart(
    design.name,
    children: [RoomPart(name, position: grid.at(i), children: parts)],
  );

  static Map<String, (RoomFinish, Uint32List)> _usedBy(
    List<RoomPart> parts,
    Map<String, (RoomFinish, Uint32List)> textures,
  ) {
    final used = {
      for (final p in parts)
        for (final q in p.all) q.material,
    };
    return {
      for (final e in textures.entries)
        if (used.contains(e.key)) e.key: e.value,
    };
  }

  /// [p] with its pictures' colours in its corners' (the files keep the
  /// two apart, [glbTints]).
  static RoomPart _tinted(RoomPart p) {
    final mesh = p.mesh;
    final tints = mesh == null ? null : glbTints[mesh];
    final cols = mesh?.colors;
    if (tints == null || cols == null) return p;
    int both(int c, int t) {
      int ch(int s) => ((c >> s & 0xFF) * (t >> s & 0xFF) / 255).round();
      return c & 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
    }

    return RoomPart(
      p.name,
      material: p.material,
      extras: p.extras,
      mesh: Mesh(
        positions: mesh!.positions,
        normals: mesh.normals,
        uvs: mesh.uvs,
        indices: mesh.indices,
        colors: Uint32List.fromList([
          for (var i = 0; i < cols.length; i++) both(cols[i], tints[i]),
        ]),
      ),
    );
  }

  /// The whole area roughly, quick to make: its backdrop and its sky as
  /// they are, and for each tile a node `rough_<id>` with its land every
  /// [step] metres in its grounds' colours, its roads as ribbons and its
  /// buildings as plain blocks. What shows until a tile's own version is
  /// made.
  RoomModel rough({double step = 16}) {
    final d = design;
    final (round, colours) = areaSurroundings(d);
    final blocks = <int, List<BuildingPiece>>{};
    for (final b in d.buildings) {
      for (final p in buildingPieces(b)) {
        final (x0, z0, x1, z1) = buildingRect(d, p.body);
        (blocks[grid.tileAt((x0 + x1) / 2, (z0 + z1) / 2)] ??= []).add(p);
      }
    }
    // (Each style's roads in its own colours: a corner's colour in
    // [FarRoads] says which strip it is of.)
    final ribbons = <Mesh>[];
    for (final style in StreetStyle.values) {
      final ids = {
        for (final s in d.streets)
          if (s.style == style) s.id,
      };
      if (ids.isEmpty) continue;
      final m = FarRoads(d, [
        for (final r in _area.roads)
          if (ids.contains(r['id'])) r,
      ]).fine;
      if (m == null) continue;
      final (road, walk, kerb, _, _) = streetFinishes(style);
      final of = [colours(walk), colours(road), colours(walk), colours(kerb)];
      ribbons.add(
        Mesh(
          positions: m.positions,
          normals: m.normals,
          uvs: m.uvs,
          indices: m.indices,
          colors: Uint32List.fromList([
            for (final c in m.colors!) of[(c & 0xFFFFFF).clamp(0, 3)],
          ]),
        ),
      );
    }
    final cuts = [for (final m in ribbons) cutMesh(m, grid)];
    for (var i = 0; i < grid.count; i++) {
      round.root.children.add(
        RoomPart(
          'rough_${grid.id(i)}',
          position: grid.at(i),
          children: [
            RoomPart('rough_land', mesh: _roughLand(i, step, colours)),
            for (final c in cuts)
              if (c[i] case final m?)
                // (Shown over the land's coarser squares.)
                RoomPart('rough_roads', mesh: m, extras: {'depthBias': 1.5}),
            if (blocks[i] case final b?)
              RoomPart('rough_blocks', mesh: _roughBlocks(i, b)),
          ],
        ),
      );
    }
    return round;
  }

  /// Tile [i]'s land every [step] metres, let down a little (what lies
  /// beside it is closer to the truth), a skirt down all round it.
  Mesh _roughLand(int i, double step, int Function(String) colours) {
    final d = design, at = grid.at(i), h = grid.tileSize / 2;
    final x1 = math.min(grid.box(i).$3, grid.width / 2) - at.x;
    final z1 = math.min(grid.box(i).$4, grid.depth / 2) - at.z;
    final nx = math.max(1, ((x1 + h) / step).round());
    final nz = math.max(1, ((z1 + h) / step).round());
    final t = d.terrain;
    int groundAt(double x, double z) {
      const c = RoomDesign.cell;
      final gx = (x + d.widthM / 2) / c, gz = (z + d.depthM / 2) / c;
      if (t == null) {
        return colours(
          groundFinishAt(
            d,
            gx.floor().clamp(0, d.width - 1),
            gz.floor().clamp(0, d.depth - 1),
          ),
        );
      }
      final pi = (gx / d.width * (t.nx - 1)).round();
      final pj = (gz / d.depth * (t.nz - 1)).round();
      final sum = [0.0, 0.0, 0.0];
      for (var g = -1; g < t.grounds.length; g++) {
        final w = t.weight(g, pi, pj) / 255;
        if (w == 0) continue;
        final col = colours(g < 0 ? d.floor : t.grounds[g]);
        for (var k = 0; k < 3; k++) {
          sum[k] += (col >> (16 - 8 * k) & 0xFF) * w;
        }
      }
      int ch(int k) => sum[k].round().clamp(0, 255);
      return 0xFF000000 | ch(0) << 16 | ch(1) << 8 | ch(2);
    }

    final m = _Rough();
    double px(int a) => -h + (x1 + h) * a / nx;
    double pz(int b) => -h + (z1 + h) * b / nz;
    final ys = [
      for (var b = 0; b <= nz; b++)
        for (var a = 0; a <= nx; a++)
          landAtGrid(
                d,
                (px(a) + at.x + d.widthM / 2) / RoomDesign.cell,
                (pz(b) + at.z + d.depthM / 2) / RoomDesign.cell,
              ) -
              0.15,
    ];
    double y(int a, int b) => ys[b * (nx + 1) + a];
    final top = [
      for (var b = 0; b <= nz; b++)
        for (var a = 0; a <= nx; a++)
          m.corner(
            Vector3(px(a), y(a, b), pz(b)),
            // (By the points either side of it.)
            Vector3(
              (y(math.max(0, a - 1), b) - y(math.min(nx, a + 1), b)) /
                  (px(math.min(nx, a + 1)) - px(math.max(0, a - 1))),
              1,
              (y(a, math.max(0, b - 1)) - y(a, math.min(nz, b + 1))) /
                  (pz(math.min(nz, b + 1)) - pz(math.max(0, b - 1))),
            )..normalize(),
            groundAt(px(a) + at.x, pz(b) + at.z),
          ),
    ];
    for (var b = 0; b < nz; b++) {
      for (var a = 0; a < nx; a++) {
        final p = top[b * (nx + 1) + a], q = top[b * (nx + 1) + a + 1];
        final r = top[(b + 1) * (nx + 1) + a];
        final s = top[(b + 1) * (nx + 1) + a + 1];
        m.idx.addAll([p, r, q, q, r, s]);
      }
    }
    // (The skirt: both its sides, seen from wherever it is seen from.)
    void skirt(int a0, int b0, int a1, int b1) {
      final p = top[b0 * (nx + 1) + a0], q = top[b1 * (nx + 1) + a1];
      final low = [
        for (final (a, b, k) in [(a0, b0, p), (a1, b1, q)])
          m.corner(
            Vector3(px(a), y(a, b) - 4, pz(b)),
            Vector3(0, 1, 0),
            m.col[k],
          ),
      ];
      m.idx.addAll([p, q, low[0], q, low[1], low[0]]);
      m.idx.addAll([p, low[0], q, q, low[0], low[1]]);
    }

    for (var a = 0; a < nx; a++) {
      skirt(a, 0, a + 1, 0);
      skirt(a, nz, a + 1, nz);
    }
    for (var b = 0; b < nz; b++) {
      skirt(0, b, 0, b + 1);
      skirt(nx, b, nx, b + 1);
    }
    return m.mesh();
  }

  /// Buildings [pieces] of tile [i] as blocks in their walls' and roofs'
  /// colours.
  Mesh _roughBlocks(int i, List<BuildingPiece> pieces) {
    final at = grid.at(i);
    final m = _Rough();
    for (final p in pieces) {
      final b = p.body;
      final (x0, z0, x1, z1) = buildingRect(design, b);
      final (base, low) = buildingBase(design, b);
      final top = base + BuildingPlan(b).wallTop;
      m.box(
        Vector3(x0 - at.x, low, z0 - at.z),
        Vector3(x1 - at.x, top, z1 - at.z),
        b.colour | 0xFF000000,
        b.roofColour | 0xFF000000,
      );
    }
    return m.mesh();
  }
}

/// A plain coloured mesh being made.
class _Rough {
  final pos = <double>[], nrm = <double>[];
  final col = <int>[], idx = <int>[];

  int corner(Vector3 p, Vector3 n, int c) {
    pos.addAll([p.x, p.y, p.z]);
    nrm.addAll([n.x, n.y, n.z]);
    col.add(c);
    return col.length - 1;
  }

  /// A box from [a] to [b]: its sides [wall], its top [roof].
  void box(Vector3 a, Vector3 b, int wall, int roof) {
    void face(Vector3 o, Vector3 u, Vector3 v, int c) {
      final n = u.cross(v)..normalize();
      final k = [
        for (final p in [o, o + u, o + u + v, o + v]) corner(p, n, c),
      ];
      idx.addAll([k[0], k[1], k[2], k[0], k[2], k[3]]);
    }

    final x = Vector3(b.x - a.x, 0, 0);
    final y = Vector3(0, b.y - a.y, 0);
    final z = Vector3(0, 0, b.z - a.z);
    face(Vector3(a.x, a.y, b.z), x, y, wall);
    face(Vector3(b.x, a.y, a.z), -x, y, wall);
    face(Vector3(b.x, a.y, b.z), -z, y, wall);
    face(Vector3(a.x, a.y, a.z), z, y, wall);
    face(Vector3(a.x, b.y, b.z), x, -z, roof);
  }

  Mesh mesh() => Mesh(
    positions: Float32List.fromList(pos),
    normals: Float32List.fromList(nrm),
    uvs: Float32List(col.length * 2),
    indices: Uint32List.fromList(idx),
    colors: Uint32List.fromList(col),
  );
}
