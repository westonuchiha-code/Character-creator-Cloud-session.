def ed(p,pairs):
    s=open(p).read()
    for a,b in pairs:
        assert s.count(a)==1,(p,a,s.count(a)); s=s.replace(a,b)
    open(p,'w').write(s)
K='packages/room_kit/lib/src/'
ed(K+'nature_photos.dart',[
("/// logs, painted ([_logWall]).\n","/// logs, painted ([_logWall]); `plaster`: smooth painted plaster, even all\n/// over, `plasterWear`: it with faint marks run down from the picture's top\n/// edge, gone by its foot, and `paint`: one flat colour ([_evenWall]).\n"),
("  if (name == 'logs') return _logWall(colour);\n","  if (name == 'logs') return _logWall(colour);\n  if (evenWalls.contains(name)) return _evenWall(name, colour);\n"),
("/// A log wall in [colour]: five","""/// The building finishes that are painted even, not photo tiles.
const evenWalls = {'plaster', 'plasterWear', 'paint'};

/// An even wall in [colour] (see [buildingFinish]).
RoomFinish _evenWall(String name, int colour) {
  final rgb = (colour & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
  const n = 64;
  return RoomFinish(
    'bd_${name}_$rgb',
    name,
    const {FinishUse.walls},
    0xFF000000 | colour,
    (_) {},
    metres: 2,
    size: n,
    source: () {
      final c = 0xFF000000 | colour;
      final px = Uint32List(n * n)..fillRange(0, n * n, to15(c));
      if (name != 'plasterWear') return px;
      // (Each column its own length of mark, neighbours alike.)
      double wave(int x, int k, double by) =>
          math.sin((x / n * k + by) * 2 * math.pi);
      for (var x = 0; x < n; x++) {
        final long =
            0.45 +
            0.2 * wave(x, 3, 0.1) +
            0.15 * wave(x, 7, 0.4) +
            0.12 * wave(x, 13, 0.7);
        for (var y = 0; y < n; y++) {
          final k = (1 - y / (n * math.max(0.12, long))).clamp(0.0, 1.0);
          if (k == 0) continue;
          px[y * n + x] = to15(mixColor(c, 0xFF8C8478, k * 0.26));
        }
      }
      return px;
    },
  );
}

/// A log wall in [colour]: five"""),
])
ed(K+'buildings.dart',[
("  logs('Logs', 0xFF9A6238);","  logs('Logs', 0xFF9A6238),\n\n  /// Smooth plaster, painted even, with only faint marks under the window\n  /// sills and along its foot: its picture painted, not a photo tile.\n  plaster('Smooth plaster', 0xFFFBF4E2);"),
("        wall: WallFinish.stucco,\n        wallColour: () => 0xFFF4ECD8,\n        trim: 0xFFFFFFFF,","        wall: WallFinish.plaster,\n        trim: 0xFFFFFFFF,"),
])
ed(K+'building_build.dart',[
("  final trim = fin('stucco', b.trim);","  // (Smooth plaster: its trim painted as even.)\n  final even = b.wall == WallFinish.plaster;\n  final trim = fin(even ? 'paint' : 'stucco', b.trim);"),
("fin('stucco', 0xFFFFFDF4)","fin('paint', 0xFFFFFFFF)"),
("""      for (final q in openings) ...[q.v0, q.v1],
    }.toList()..sort();""","""      for (final q in openings) ...[q.v0, q.v1],
      if (worn) ...[
        for (final q in openings)
          if (sill(q) && q.v0 - wearDeep > v0) q.v0 - wearDeep,
        if (footWorn) ...[wearFoot, wearFoot + wearDeep],
      ],
    }.toList()..sort();"""),
("    final us = {\n      0.0,\n      len,\n      for (final q in openings) ...[q.u0, q.u1],","""    // (Smooth plaster's faint marks: under each window sill, and along the
    // wall's foot over its plinth. Pieces of the wall itself, in a picture
    // that ends in the wall's own colour.)
    const wearDeep = 0.5, wearFoot = 0.25;
    final worn = even && clip == null;
    final footWorn = v0 < 0 && v1 > wearFoot + wearDeep;
    bool sill(_Opening q) =>
        q.kind == 'window' || q.kind == 'band' || q.kind == 'class';
    final wear = worn ? fin('plasterWear', wallCol) : null;
    bool wornPiece(double ua, double ub, double va, double vb) {
      if (wear == null) return false;
      final um = (ua + ub) / 2, vm = (va + vb) / 2;
      double? from;
      var down = true;
      for (final q in openings) {
        if (!sill(q) || um < q.u0 || um > q.u1) continue;
        if (vm < q.v0 && vm > q.v0 - wearDeep) from = q.v0;
      }
      if (from == null &&
          footWorn &&
          vm > wearFoot &&
          vm < wearFoot + wearDeep) {
        from = wearFoot;
        down = false;
      }
      if (from == null) return false;
      // (Down the picture from its marked edge, short of its ends.)
      double t(double v) =>
          (0.02 + 0.96 * (down ? from! - v : v - from!) / wearDeep).clamp(
            0.02,
            0.98,
          );
      wear.face(
        [at(ua, va), at(ub, va), at(ub, vb), at(ua, vb)],
        n,
        uv: [
          (ua / 2, t(va)),
          (ub / 2, t(va)),
          (ub / 2, t(vb)),
          (ua / 2, t(vb)),
        ],
      );
      return true;
    }

    final us = {
      0.0,
      len,
      for (final q in openings) ...[q.u0, q.u1],"""),
("        piece([at(ua, va), at(ub, va), at(ub, vb), at(ua, vb)]);","        if (wornPiece(ua, ub, va, vb)) continue;\n        piece([at(ua, va), at(ub, va), at(ub, vb), at(ua, vb)]);"),
])
ed('apps/character_creator/tool/school_building_sheet_test.dart',[
("        final v = await instantiateRoom(\n          buildRoomModel(clean ? d.copyWith(style: RoomStyle.realistic) : d),\n        );","        final v = await instantiateRoom(\n          buildRoomModel(\n            name == 'realistic' ? d.copyWith(style: RoomStyle.realistic) : d,\n          ),\n        );"),
("        ('clean', [33, 1.7, 42], [30, 5.2, 18], open, DayTime.day, true),","        // (Full resolution, no fog: the look the games use.)\n        ('clean', [31, 1.5, 36], [30, 5.0, 18], open, DayTime.day, true),\n        ('clean_doors', [32, 1.5, 26], [29.8, 1.8, 18], open, DayTime.day, true),\n        ('clean_side', [57, 1.5, 34], [36, 5, 14], shut, DayTime.day, true),\n        ('realistic', [33, 1.7, 42], [30, 5.2, 18], open, DayTime.day, true),"),
("            look: clean ? FacetLook.clean : FacetLook.ps1,","            look: name == 'realistic' ? FacetLook.clean : FacetLook.ps1,"),
("RenderOptions.clean.copyWith(drawDistance: 170)","RenderOptions.clean.copyWith(drawDistance: 170, fog: false)"),
])
