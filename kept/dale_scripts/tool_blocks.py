s=open('tool/standin_world.dart').read()
def rep(old,new,cnt=1):
    global s
    assert s.count(old)>=1, old
    s=s.replace(old,new,cnt)
i=s.index("_Doc _farTile(Area area, int tint) {")
j=s.index("  final data = BytesBuilder(copy: false);", i)
s=s[:i]+'''_Doc _farTile(Area area, int tint) => _farGrid(
  _tile,
  _tile,
  20,
  20,
  (x, z) => _groundAt(area, x, z, _tile / 2),
  tint,
  area.boundsMin.y,
  area.boundsMax.y,
);

/// The lowest ground of [area] at ([x], [z]) (kept [half] - 5 cm from
/// its middle at most: its edge is still its own) and whether it is
/// road.
(double, bool) _groundAt(Area area, double x, double z, double half) {
  final hit = GroundHit();
  final qx = x.clamp(-half + 0.05, half - 0.05);
  final qz = z.clamp(-half + 0.05, half - 0.05);
  // (The lowest ground there: not a bridge's deck.)
  final heights = area.heightsAt(qx, qz);
  final y = heights.isEmpty ? 0.0 : heights.first;
  return (y, area.surfaceBelow(qx, qz, y + 0.2, hit) && hit.surface.road);
}

/// A grid of [nx] by [nz] squares, [width] by [depth] metres round its
/// own zero; [at] gives the ground's height at a point of it and
/// whether it is road.
_Doc _farGrid(
  double width,
  double depth,
  int nx,
  int nz,
  (double, bool) Function(double x, double z) at,
  int tint,
  double lowest,
  double highest,
) {
  final count = (nx + 1) * (nz + 1);
  final pos = Float32List(count * 3);
  final nor = Float32List(count * 3);
  final col = Uint16List(count * 4);
  for (var r = 0; r <= nz; r++) {
    for (var c = 0; c <= nx; c++) {
      final i = r * (nx + 1) + c;
      final x = -width / 2 + c * width / nx, z = -depth / 2 + r * depth / nz;
      final (y, road) = at(x, z);
      pos
        ..[i * 3] = x
        ..[i * 3 + 1] = y
        ..[i * 3 + 2] = z;
      nor[i * 3 + 1] = 1;
      final rgb = road ? const [96, 96, 100] : const [92, 128, 78];
      for (var k = 0; k < 3; k++) {
        final t = (tint >> (16 - 8 * k)) & 255;
        col[i * 4 + k] = _linear16((rgb[k] * t / 255).round());
      }
      col[i * 4 + 3] = 65535;
    }
  }
  final idx = Uint16List(nx * nz * 6);
  var k = 0;
  for (var r = 0; r < nz; r++) {
    for (var c = 0; c < nx; c++) {
      final a = r * (nx + 1) + c, b = a + 1, d = a + nx + 1, e = d + 1;
      idx.setAll(k, [a, d, b, b, d, e]);
      k += 6;
    }
  }
'''+s[j:]
rep("  final count = (n + 1) * (n + 1);\n  final bin = data.toBytes();","  final bin = data.toBytes();")
rep("        'min': [-_tile / 2, area.boundsMin.y, -_tile / 2],\n        'max': [_tile / 2, area.boundsMax.y, _tile / 2],","        'min': [-width / 2, lowest, -depth / 2],\n        'max': [width / 2, highest, depth / 2],")
rep("'triangles': n * n * 2}","'triangles': nx * nz * 2}")
rep("  for (final sub in const ['pictures', 'tiles']) {","  for (final sub in const ['pictures', 'tiles', 'far']) {")
rep("    final area = Area.fromGlb('far $l', GlbFile.parse(day.encode()));","    final area = Area.fromGlb('far $l', GlbFile.parse(day.encode()));\n    areas[l] = area;")
rep("  final lightsOn = <String, bool>{};","  final lightsOn = <String, bool>{};\n  final areas = <String, Area>{};")
rep("""  for (final e in pictures.entries) {
    file('pictures/${e.key}').writeAsBytesSync(e.value);
  }""","""  for (final e in pictures.entries) {
    file('pictures/${e.key}').writeAsBytesSync(e.value);
  }

  // The far blocks: one light file for each 4 x 4 tiles, a square of
  // the grid every 20 m.
  const span = 4;
  final blocks = <Json>[];
  for (var br = 0; br * span < rows; br++) {
    for (var bc = 0; bc * span < columns; bc++) {
      final c1 = math.min(columns, (bc + 1) * span);
      final r1 = math.min(rows, (br + 1) * span);
      final nc = c1 - bc * span, nr = r1 - br * span;
      final x0 = bc * span * _tile - wide / 2, z0 = br * span * _tile - deep / 2;
      final w = nc * _tile, d = nr * _tile;
      (double, bool) at(double x, double z) {
        // (In the tile the point is in.)
        final wx = (x + w / 2).clamp(0.0, w - 0.01);
        final wz = (z + d / 2).clamp(0.0, d - 0.01);
        final c = bc * span + wx ~/ _tile, r = br * span + wz ~/ _tile;
        return _groundAt(
          areas[standinLayout[r][c]]!,
          wx % _tile - _tile / 2,
          wz % _tile - _tile / 2,
          _tile / 2,
        );
      }

      _Doc grid(int tint) => _farGrid(w, d, nc * 5, nr * 5, at, tint, lowest, highest);
      int tint(String time) {
        final name = time.split('.').first;
        for (final look in (looks!['looks']! as List).cast<Json>()) {
          if (look['name'] == name) {
            return hexColour((look['onThings'] as Json?)?['multiply']) ??
                0xFFFFFFFF;
          }
        }
        return 0xFFFFFFFF;
      }

      final id = '${bc}_$br';
      final day = grid(0xFFFFFFFF);
      Json written(String name, _Doc doc) {
        file(name).writeAsBytesSync(doc.encode());
        return {'file': name, 'bytes': file(name).lengthSync()};
      }

      blocks.add({
        'id': id,
        ...written('far/$id.glb', day),
        'triangles': day.extras['triangles'],
        'at': [x0 + w / 2, 0, z0 + d / 2],
        'tiles': [
          for (var r = br * span; r < r1; r++)
            for (var c = bc * span; c < c1; c++) '${c}_$r',
        ],
        'times': {
          for (final t in times.values.first.keys)
            t: written(
              'far/$id.$t.glb',
              _timeFile(day, grid(tint(t)), t, lightsOn[t.split('.').first]! && !t.endsWith(lightsOffSuffix)),
            ),
        },
      });
    }
  }""")
rep("      'backdrop': backdrop,","      'backdrop': backdrop,\n      'farBlocks': blocks,")
rep("const standinVersion = 1;","const standinVersion = 2;")
open('tool/standin_world.dart','w').write(s)

s=open('test/support/standin.dart').read()
old="""      'roads': <Object?>[],"""
assert old in s
s=s.replace(old,"""      'roads': <Object?>[],
      // (Every block of 4 x 4 tiles drawn with the stand-in's first
      // block's file: what it shows is beside the point here.)
      'farBlocks': [
        if (!bare && (raw['farBlocks'] as List?)?.isNotEmpty == true)
          for (var r = 0; r * 4 < rows; r++)
            for (var c = 0; c * 4 < columns; c++)
              {
                ...((raw['farBlocks']! as List)[0] as Map<String, Object?>),
                'id': '${c}_$r',
                'at': [
                  (c * 4 + math.min(columns, c * 4 + 4)) / 2 * size - wide / 2,
                  0,
                  (r * 4 + math.min(rows, r * 4 + 4)) / 2 * size - deep / 2,
                ],
                'tiles': [
                  for (var tr = r * 4; tr < math.min(rows, r * 4 + 4); tr++)
                    for (var tc = c * 4; tc < math.min(columns, c * 4 + 4); tc++)
                      '${tc}_$tr',
                ],
              },
      ],""")
s=s.replace("import 'dart:io';","import 'dart:io';\nimport 'dart:math' as math;")
s=s.replace("  for (final sub in const ['tiles', 'pictures']) {","  for (final sub in const ['tiles', 'pictures', 'far']) {")
open('test/support/standin.dart','w').write(s)
