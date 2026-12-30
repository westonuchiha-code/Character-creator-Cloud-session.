import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

/// The effects that have voxel versions so far.
final _voxelled = voxelEffects;

void main() {
  for (final fx in _voxelled) {
    group('${fx.name} voxels', () {
      final frames = voxelFrames(fx);
      final meshes = [for (final f in frames) voxelMesh(f)];

      test(
        'a frame each, at least half of them filled, under 256 cells across',
        () {
          expect(frames, hasLength(fx.frames));
          final filled = frames.where((f) => f.length > 0).length;
          expect(filled, greaterThanOrEqualTo(fx.frames ~/ 2));
          for (final f in frames) {
            expect(f.ijk.length, f.length * 3);
            for (var a = 0; a < 3; a++) {
              final v = [for (var n = 0; n < f.length; n++) f.ijk[n * 3 + a]];
              if (v.isEmpty) continue;
              final span =
                  v.reduce((x, y) => x > y ? x : y) -
                  v.reduce((x, y) => x < y ? x : y);
              expect(span, lessThan(256));
            }
          }
        },
      );

      test('the same every time (time-based, no hidden state)', () {
        final again = voxelFrame(fx, 3 / fx.fps);
        expect(again.ijk, frames[3].ijk);
        expect(again.colours, frames[3].colours);
      });

      test('meshes: merged faces, outward winding, sane indices', () {
        var tris = 0, cubes = 0;
        for (final (i, m) in meshes.indexed) {
          tris += m.triangleCount;
          cubes += frames[i].length;
          final verts = m.positions.length ~/ 3;
          expect(m.normals.length, m.positions.length);
          expect(m.colours.length, verts);
          for (final ix in m.indices) {
            expect(ix, lessThan(verts));
          }
          final p = m.positions, nr = m.normals, ix = m.indices;
          for (var t = 0; t < ix.length; t += 3) {
            final a = ix[t] * 3, b = ix[t + 1] * 3, c = ix[t + 2] * 3;
            final ux = p[b] - p[a], uy = p[b + 1] - p[a + 1];
            final uz = p[b + 2] - p[a + 2];
            final vx = p[c] - p[a], vy = p[c + 1] - p[a + 1];
            final vz = p[c + 2] - p[a + 2];
            final d =
                (uy * vz - uz * vy) * nr[a] +
                (uz * vx - ux * vz) * nr[a + 1] +
                (ux * vy - uy * vx) * nr[a + 2];
            expect(d, greaterThan(0));
          }
        }
        // Fewer triangles than one cube of 12 for every voxel.
        expect(tris, lessThan(cubes * 12 * 0.8));
      });

      test('glb: valid header, unlit, a node and a stepped key per frame', () {
        final glb = encodeVoxelGlb(fx, meshes);
        final bd = ByteData.sublistView(glb);
        expect(bd.getUint32(0, Endian.little), 0x46546C67);
        expect(bd.getUint32(4, Endian.little), 2);
        expect(bd.getUint32(8, Endian.little), glb.length);
        final jl = bd.getUint32(12, Endian.little);
        expect(bd.getUint32(16, Endian.little), 0x4E4F534A);
        final j = jsonDecode(
          utf8.decode(glb.sublist(20, 20 + jl)),
        ) as Map<String, dynamic>;
        final binLen = bd.getUint32(20 + jl, Endian.little);
        expect(20 + jl + 8 + binLen, glb.length);
        expect(j['extensionsUsed'], contains('KHR_materials_unlit'));
        expect((j['nodes'] as List).length, fx.frames + 1);
        final anim = (j['animations'] as List).single as Map;
        expect((anim['channels'] as List).length, fx.frames);
        for (final s in anim['samplers'] as List) {
          expect((s as Map)['interpolation'], 'STEP');
        }
        for (final v in j['bufferViews'] as List) {
          final m = v as Map;
          expect(
            (m['byteOffset'] as int) + (m['byteLength'] as int),
            lessThanOrEqualTo(binLen),
          );
        }
      });

      test('glb: COLOR_0 linear, 16 bits, back to the voxels\' colours', () {
        // (glTF vertex colours are linear; 8 bits of linear lose dark
        // colours in steps.)
        final glb = encodeVoxelGlb(fx, meshes);
        final bd = ByteData.sublistView(glb);
        final jl = bd.getUint32(12, Endian.little);
        final j = jsonDecode(utf8.decode(glb.sublist(20, 20 + jl))) as Map;
        final bin = 20 + jl + 8;
        final accessors = (j['accessors'] as List).cast<Map>();
        final views = (j['bufferViews'] as List).cast<Map>();
        final drawn = [
          for (final m in meshes)
            if (m.vertexCount > 0) m,
        ];
        // (One primitive a mesh, or two over the same vertices where only
        // part of it glows; together all its faces.)
        final prims = [
          for (final mesh in (j['meshes'] as List).cast<Map>())
            (mesh['primitives'] as List).cast<Map>(),
        ];
        expect(prims, hasLength(drawn.length));
        for (var k = 0; k < prims.length; k++) {
          final of = {for (final p in prims[k]) '${p['attributes']}'};
          expect(of, hasLength(1));
          expect(prims[k], hasLength(inInclusiveRange(1, 2)));
          expect({
            for (final p in prims[k]) p['material'],
          }, hasLength(prims[k].length));
          final faces = [
            for (final p in prims[k]) accessors[p['indices']]['count'] as int,
          ];
          expect(faces, everyElement(greaterThan(0)));
          expect(faces.reduce((a, b) => a + b), drawn[k].indices.length);
          final a = accessors[(prims[k].first['attributes'] as Map)['COLOR_0']];
          expect(a['componentType'], 5123);
          expect(a['normalized'], isTrue);
          final at = bin + (views[a['bufferView']]['byteOffset'] as int);
          final want = drawn[k].colours;
          expect(a['count'], want.length);
          for (var v = 0; v < want.length; v++) {
            for (final (c, s) in [(0, 16), (1, 8), (2, 0)]) {
              final l = bd.getUint16(at + (v * 4 + c) * 2, Endian.little);
              final w = (want[v] >> s) & 0xFF;
              expect(_srgb(l / 65535), w, reason: 'vertex $v');
            }
            final al = bd.getUint16(at + (v * 4 + 3) * 2, Endian.little);
            expect(al / 65535 * 255, closeTo(want[v] >>> 24, 1e-6));
          }
        }
      });

      test('vox: MagicaVoxel chunks, a model per frame', () {
        final vox = encodeVox(fx, frames);
        expect(ascii.decode(vox.sublist(0, 4)), 'VOX ');
        final bd = ByteData.sublistView(vox);
        expect(ascii.decode(vox.sublist(8, 12)), 'MAIN');
        expect(20 + bd.getInt32(16, Endian.little), vox.length);
        final ids = <String>[];
        var o = 20;
        while (o < vox.length) {
          ids.add(ascii.decode(vox.sublist(o, o + 4)));
          o += 12 + bd.getInt32(o + 4, Endian.little);
        }
        expect(o, vox.length);
        expect(ids.where((s) => s == 'XYZI').length, fx.frames);
        expect(ids.where((s) => s == 'nSHP').length, fx.frames);
        expect(ids.last, 'RGBA');
      });
    });
  }

  test('export writes the glb, vox and sidecar', () {
    final dir = Directory.systemTemp.createTempSync('voxel_export');
    try {
      final fx = magicEffects.first;
      exportVoxelEffect(fx, dir.path);
      for (final ext in ['voxel.glb', 'vox', 'voxel.json']) {
        expect(File('${dir.path}/${fx.name}.$ext').existsSync(), isTrue);
      }
      final side = jsonDecode(
        File('${dir.path}/${fx.name}.voxel.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect(side['format'], 'vfx-voxel/1');
      expect(side['frameCount'], fx.frames);
      expect(side['fps'], fx.fps);
      expect(side['anchor'], fx.anchorName);
    } finally {
      dir.deleteSync(recursive: true);
    }
  });
}

/// A linear channel back to an sRGB byte.
int _srgb(double l) =>
    ((l <= 0.0031308 ? 12.92 * l : 1.055 * math.pow(l, 1 / 2.4) - 0.055) * 255)
        .round();
