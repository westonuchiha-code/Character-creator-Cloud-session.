import re
f='lib/src/terrain_build.dart'
s=open(f).read()
a=s.index("      if (pure != null) {\n        final f = finishes[pure];")
b=s.index("  for (final e in tops.entries) {\n    final id = ids[e.key];")
new='''      void plain(int l, int i0, int j0, int i1, int j1) {
        final f = finishes[l];
        (tops[l] ??= _TerrainMesh()).squares(
          pos,
          nor,
          shade,
          at,
          i0,
          i1,
          j0,
          j1,
          (p) {
            final x = pos[p * 3], z = pos[p * 3 + 2];
            return (x / f.metres, z / f.metres);
          },
          hide,
          fine,
        );
      }

      if (pure != null) {
        plain(pure, i0, j0, i1, j1);
        continue;
      }
      // (Grounds meet in it: its squares that still show one ground are
      // that ground's; the rest are their block's, below.)
      for (final (l, a0, b0, a1, b1) in _rectangles(
        i0,
        j0,
        i1,
        j1,
        blends.plainAt,
      )) {
        plain(l, a0, b0, a1, b1);
      }
    }
  }
  // Where grounds meet: each block's border squares, on its one picture.
  for (var bj = cj0 * terrainChunk ~/ blends.side; ; bj++) {
    if (bj * blends.side >= pj1) break;
    for (var bi = ci0 * terrainChunk ~/ blends.side; ; bi++) {
      if (bi * blends.side >= pi1) break;
      final b = blends.block(bi, bj, hide, fine);
      if (b == null) continue;
      final m = _TerrainMesh();
      for (final r in b.pieces) {
        // (Only what is built of it.)
        final i0 = math.max(r.i0, pi0), i1 = math.min(r.i1, pi1);
        final j0 = math.max(r.j0, pj0), j1 = math.min(r.j1, pj1);
        if (i0 >= i1 || j0 >= j1) continue;
        m.squares(
          pos,
          nor,
          shade,
          at,
          i0,
          i1,
          j0,
          j1,
          (p) {
            final i = p % row + pi0, j = p ~/ row + pj0;
            return (
              (r.u + (i - r.i0) * terrainTexels) / b.size,
              (r.v + (j - r.j0) * terrainTexels) / b.size,
            );
          },
          hide,
          fine,
        );
      }
      if (m._i.isEmpty) continue;
      final px = blends.picture(b);
      final name = 'terrain:${bi}_$bj';
      textures[name] = (
        RoomFinish(
          'terrain_${bi}_$bj',
          'Terrain',
          const {FinishUse.floor},
          finishes[b.grounds.first].colour,
          (_) {},
          metres: b.size / terrainTexels,
          size: b.size,
          source: () => px,
          // (The terrain's own blend: it follows the land.)
          bends: true,
        ),
        px,
      );
      parts.add(
        RoomPart(
          'terrain_${bi}_$bj',
          mesh: m.build(sortBack: terrainSortBack),
          material: name,
          layer: -2,
          extras: {
            'ground': [for (final l in b.grounds) ids[l]],
          },
        ),
      );
    }
  }
'''
s=s[:a]+new+s[b:]
s=s.replace("  final tops = <int, _TerrainMesh>{};\n","  final tops = <int, _TerrainMesh>{};\n  final blends = _Blends(d, t, w, finishes, sheets);\n",1)
a=s.index("final _bakeCache = <String, Uint32List>{};")
while s[s.rfind("\n",0,a-1)+1:a].startswith("//"): a=s.rfind("\n",0,a-1)+1
b=s.index("/// 0..1 from whole numbers ([a], [b]) and a [seed]")
s=s[:a]+"part2;\n"+s[b:]
open(f,'w').write(s)
