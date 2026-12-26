// Field effects (MASTER_LIST step 18): every one exports in 2D and in
// voxels, the files read back, loops have no seam, weather tiles.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pixel_kit/pixel_kit.dart';
import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

int _diff(FxImage a, FxImage b) {
  var n = 0;
  for (var i = 0; i < a.rgba.length; i += 4) {
    if (a.rgba[i] != b.rgba[i] ||
        a.rgba[i + 1] != b.rgba[i + 1] ||
        a.rgba[i + 2] != b.rgba[i + 2] ||
        a.rgba[i + 3] != b.rgba[i + 3]) {
      n++;
    }
  }
  return n;
}

Set<String> _cells(VoxelFrame f) => {
  for (var n = 0; n < f.length; n++)
    '${f.ijk[n * 3]},${f.ijk[n * 3 + 1]},${f.ijk[n * 3 + 2]},${f.colours[n]}',
};

int _voxDiff(VoxelFrame a, VoxelFrame b) =>
    _cells(a).difference(_cells(b)).length +
    _cells(b).difference(_cells(a)).length;

void main() {
  test('the field set: names, in the library, voxel versions, tints', () {
    expect(fieldVoxelEffects.map((e) => e.name), [
      'rain',
      'rain_splashes',
      'snow',
      'save_point_glow',
      'treasure_sparkle',
      'exit_arrows',
      'exit_column',
      'exit_edge',
    ]);
    final names = {for (final fx in vfxLibrary) fx.name};
    final voxels = {for (final fx in voxelEffects) fx.name};
    for (final fx in fieldVoxelEffects) {
      expect(names, contains(fx.name));
      expect(voxels, contains(fx.name));
      expect(fx.loop, isTrue, reason: fx.name);
      expect(fx.seamless, isTrue, reason: fx.name);
    }
    expect(fieldTintable, {'exit_arrows', 'exit_column', 'exit_edge'});
    for (final n in fieldTintable) {
      expect(vfxLibrary.firstWhere((e) => e.name == n).tint, exitTint);
    }
    // The splash strip keeps in step with the rain.
    expect(rainSplashes.duration, rain.duration);
    expect(rainSplashes.billboardMetres, rain.billboardMetres);
    expect(rainSplashes.pixelScale, rain.pixelScale);
    expect(rain.tileVolume && snow.tileVolume, isTrue);
    expect(rainSplashes.tile && rainSplashes.strip, isTrue);
  });

  for (final fx in fieldVoxelEffects) {
    group(fx.name, () {
      test('exports in 2D and voxels; every file reads back', () {
        final dir = Directory.systemTemp.createTempSync('field_fx');
        try {
          exportEffect(fx, dir.path);
          exportVoxelEffect(fx, dir.path);
          // 2D: the sheet and its sidecar.
          final pic = decodePicture(
            File('${dir.path}/${fx.name}.png').readAsBytesSync(),
          )!;
          expect(pic.width, exportFrameSize(fx) * fx.frames);
          expect(pic.height, exportFrameSize(fx));
          final side = jsonDecode(
            File('${dir.path}/${fx.name}.vfx.json').readAsStringSync(),
          ) as Map<String, dynamic>;
          expect(side['format'], 'vfx-flipbook/1');
          expect(side['loop'], isTrue);
          expect(side['seamless'], isTrue);
          expect(side['frameCount'], fx.frames);
          expect(side['anchor'], 'feet');
          final back = VfxEffect.fromJson(
            (side['effect'] as Map).cast<String, Object?>(),
          );
          expect(jsonEncode(back.toJson()), jsonEncode(fx.toJson()));
          expect(back.tile, fx.tile);
          expect(back.strip, fx.strip);
          if (fx.tile) {
            final t = side['tile'] as Map;
            expect(t['metres'], [fx.billboardMetres, fx.billboardMetres]);
            expect(t['wraps'], startsWith(fx.strip ? 'x:' : 'x and y'));
          } else {
            expect(side.containsKey('tile'), isFalse);
          }
          // Voxels: the sidecar, the glb and the vox.
          final vs = jsonDecode(
            File('${dir.path}/${fx.name}.voxel.json').readAsStringSync(),
          ) as Map<String, dynamic>;
          expect(vs['format'], 'vfx-voxel/1');
          expect(vs['loop'], isTrue);
          expect(vs['seamless'], isTrue);
          expect(vs['frameCount'], fx.frames);
          if (fx.tile) {
            final t = vs['tile'] as Map;
            expect(t['cells'], 64 ~/ fx.pixelScale);
            expect(t['metres'], closeTo(fx.billboardMetres, 1e-9));
          }
          final glb = File('${dir.path}/${fx.name}.voxel.glb')
              .readAsBytesSync();
          final bd = ByteData.sublistView(glb);
          expect(bd.getUint32(0, Endian.little), 0x46546C67);
          expect(bd.getUint32(8, Endian.little), glb.length);
          final jl = bd.getUint32(12, Endian.little);
          final gj = jsonDecode(utf8.decode(glb.sublist(20, 20 + jl))) as Map;
          expect((gj['nodes'] as List).length, fx.frames + 1);
          final root = (gj['nodes'] as List).first as Map;
          expect((root['extras'] as Map)['seamless'], isTrue);
          final vox = File('${dir.path}/${fx.name}.vox').readAsBytesSync();
          expect(ascii.decode(vox.sublist(0, 4)), 'VOX ');
        } finally {
          dir.deleteSync(recursive: true);
        }
      });

      test('the last frame runs into the first like any other frame', () {
        final f = renderFrames(fx);
        var most = 0;
        for (var i = 0; i + 1 < f.length; i++) {
          most = math.max(most, _diff(f[i], f[i + 1]));
        }
        expect(_diff(f.last, f.first), lessThanOrEqualTo(most));
        final v = voxelFrames(fx);
        var vmost = 0;
        for (var i = 0; i + 1 < v.length; i++) {
          vmost = math.max(vmost, _voxDiff(v[i], v[i + 1]));
        }
        expect(_voxDiff(v.last, v.first), lessThanOrEqualTo(vmost));
        // Every particle lives at most two loops: the frames hold exactly
        // what the endless loop shows.
        for (final e in fx.emitters) {
          expect(e.lifeMax, lessThanOrEqualTo(2 * fx.duration));
        }
      });
    });
  }

  for (final fx in [rain, snow]) {
    test('${fx.name}: each particle is always there once and moves on '
        'smoothly round the loop and across the tile edges', () {
      final b = fx.billboardMetres;
      double wrapped(double d) => d - b * (d / b).round();
      final frames = [
        for (var i = 0; i < fx.frames; i++) particlesAt(fx, i / fx.fps),
      ];
      final ids = {for (final p in frames.first) p.index};
      final step = fx.emitters
          .map(
            (e) => (e.speedMax + 2 * math.pi * e.curl * e.curlHz * 2) / fx.fps,
          )
          .reduce(math.max);
      for (var i = 0; i < fx.frames; i++) {
        final a = {for (final p in frames[i]) p.index: p};
        final c = {for (final p in frames[(i + 1) % fx.frames]) p.index: p};
        expect(a.keys.toSet(), ids);
        expect(a.length, frames[i].length, reason: 'each once');
        for (final id in ids) {
          final dx = wrapped(c[id]!.x - a[id]!.x);
          final dy = wrapped(c[id]!.y - a[id]!.y);
          expect(
            math.sqrt(dx * dx + dy * dy),
            lessThanOrEqualTo(step * 1.05 + 1e-6),
            reason: 'particle $id, frame $i',
          );
          // Inside the tile.
          expect(a[id]!.x, inInclusiveRange(-b / 2, b / 2));
          expect(a[id]!.y, inInclusiveRange(0, b));
        }
      }
    });
  }

  test('weather tiles: 2D edges meet, voxels stay in their cube', () {
    for (final fx in [rain, rainSplashes, snow]) {
      final (lo, n) = voxelTileCells(fx);
      for (final f in voxelFrames(fx)) {
        for (var k = 0; k < f.length; k++) {
          for (final a in [0, if (!fx.strip) 1, 2]) {
            expect(
              f.ijk[k * 3 + a] - lo[a],
              inInclusiveRange(0, n - 1),
              reason: fx.name,
            );
          }
        }
      }
    }
  });

  for (final fx in [rain, rainSplashes, snow]) {
    test('${fx.name}: moved half a tile, the picture rolls round its edges '
        '(so tiles meet without seams)', () {
      VfxEffect moved(double dx, double dy) => VfxEffect.fromJson({
        ...fx.toJson(),
        'emitters': [
          for (final e in fx.emitters)
            {
              ...e.toJson(),
              'offset': [e.offsetX + dx, e.offsetY + dy],
            },
        ],
      });
      FxImage roll(FxImage a, int dx, int dy) {
        final o = FxImage(64, 64);
        for (var y = 0; y < 64; y++) {
          for (var x = 0; x < 64; x++) {
            final s = (y * 64 + x) * 4;
            final d = (((y + dy) % 64) * 64 + (x + dx) % 64) * 4;
            o.rgba.setRange(d, d + 4, a.rgba, s);
          }
        }
        return o;
      }

      final half = fx.billboardMetres / 2;
      for (final t in [0.0, 5 / fx.fps]) {
        final a = renderFrame(fx, t);
        expect(_diff(renderFrame(moved(half, 0), t), roll(a, 32, 0)), 0);
        if (!fx.strip) {
          // Up half a tile: rows move up (towards 0).
          expect(_diff(renderFrame(moved(0, half), t), roll(a, 0, -32)), 0);
        }
      }
    });
  }
}
