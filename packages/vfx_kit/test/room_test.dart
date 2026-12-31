// The room round a drawing (room.dart): no effect's picture is cut off at
// its frame's side, and giving one room changed nothing else about it.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:pixel_kit/pixel_kit.dart' show decodePicture;
import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

/// Meant to run out of their frame: weather and ground laid side by side,
/// the speed lines and the splash over a whole screen, a length of tyre
/// mark, a row blast's fire going on in the next square (its shut sides are
/// held by more_test.dart).
bool _fills(VfxEffect fx) =>
    fx.tile ||
    rowBlastSides(fx.name) != null ||
    fx.name.startsWith('speed_lines') ||
    fx.name.startsWith('blood_screen') ||
    fx.name.startsWith('skid_mark');

void main() {
  test('no effect is cut off at the side of its frame', () {
    const more = 128;
    for (final fx in vfxLibrary) {
      if (_fills(fx)) continue;
      // Drawn again with much more room than its frame has: what stands
      // outside the frame is what the frame cuts off.
      final n = drawnFrameSize(fx), size = exportFrameSize(fx);
      final (l, t, _) = fx.frameRoom.cells(n);
      final wide = VfxEffect.fromJson({
        ...fx.toJson(),
        'room': [
          n,
          l + more,
          t + more,
          size - n - l + more,
          size - n - t + more,
        ],
      });
      final w = size + 2 * more, end = more + size;
      // The most pixels in a line of the picture beyond the frame: solid
      // ones, and any that can be seen (a glow's faint edge cut straight
      // shows too).
      var solid = 0, faint = 0;
      for (final f in renderFrames(wide, size: n, room: true)) {
        expect(f.width, w);
        for (final over in [100, 12]) {
          final rows = List.filled(w, 0), columns = List.filled(w, 0);
          for (var y = 0; y < w; y++) {
            for (var x = 0; x < w; x++) {
              if (f.rgba[(y * w + x) * 4 + 3] < over) continue;
              rows[y]++;
              columns[x]++;
            }
          }
          var worst = 0;
          for (var k = 0; k < w; k++) {
            if (k >= more && k < end) continue;
            worst = math.max(worst, math.max(rows[k], columns[k]));
          }
          over == 100
              ? solid = math.max(solid, worst)
              : faint = math.max(faint, worst);
        }
      }
      // (A stray chip or a fleck at most.)
      expect(solid, lessThan((n / 24).ceil()), reason: fx.name);
      expect(faint, lessThan((n / 12).ceil()), reason: '${fx.name} faint');
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('with room: the same drawing, pixel for pixel, on the same point, '
      'in the files too', () {
    final dir = Directory.systemTemp.createTempSync('vfx_room');
    addTearDown(() => dir.deleteSync(recursive: true));
    final byName = {for (final fx in vfxLibrary) fx.name: fx};
    for (final name in vfxRooms.keys) {
      final fx = byName[name]!;
      final n = drawnFrameSize(fx), size = exportFrameSize(fx);
      final room = fx.frameRoom;
      expect(room.of, n, reason: '$name: measured at its export size');
      expect(size, greaterThan(n), reason: name);
      // (Whole dither cells, or the dither would fall otherwise.)
      for (final side in [room.left, room.top, room.right, room.bottom]) {
        expect(side % (4 * fx.pixelScale), 0, reason: name);
      }
      final before = renderFrames(fx, size: n);

      final png = decodePicture(exportEffect(fx, dir.path).readAsBytesSync())!;
      final j = jsonDecode(
        File('${dir.path}/$name.vfx.json').readAsStringSync(),
      ) as Map<String, Object?>;
      expect(j['frameWidth'], size, reason: name);
      expect(j['frameHeight'], size, reason: name);
      expect(j['frameCount'], before.length, reason: name);
      expect(j['fps'], fx.fps, reason: name);
      final cols = j['columns']! as int, rows = j['rows']! as int;
      expect(cols * rows, greaterThanOrEqualTo(fx.frames), reason: name);
      expect((png.width, png.height), (size * cols, size * rows), reason: name);
      // As big on screen as it was: the same pixels a metre.
      final metres = (j['billboardMetres']! as num).toDouble();
      expect(size / metres, closeTo(n / fx.billboardMetres, 1e-9));
      // Its anchor on the same drawn point.
      final pivot = (j['pivot']! as List).cast<num>();
      final left = pivot[0] * size - fx.pivotX * n;
      final top = pivot[1] * size - fx.pivotY * n;
      expect(left, closeTo(room.left, 1e-9), reason: name);
      expect(top, closeTo(room.top, 1e-9), reason: name);
      // And from there, every old pixel.
      final x0 = left.round(), y0 = top.round();
      var changed = 0;
      for (final (k, f) in before.indexed) {
        for (var y = 0; y < n; y++) {
          for (var x = 0; x < n; x++) {
            final a = (y * n + x) * 4;
            final b =
                (k ~/ cols * size + y + y0) * png.width +
                k % cols * size +
                x +
                x0;
            final p = f.rgba;
            final was = p[a + 3] << 24 | p[a] << 16 | p[a + 1] << 8 | p[a + 2];
            // (Clear pixels have no colour to keep.)
            if (was >>> 24 == 0 && png.pixels[b] >>> 24 == 0) continue;
            if (png.pixels[b] == was) continue;
            // (An outline used to stop short at the old side: there,
            // one low-res pixel deep, it now goes on round what was cut
            // off. Nothing further in may differ.)
            final deep = math.min(
              math.min(x, y),
              math.min(n - 1 - x, n - 1 - y),
            );
            if (fx.edge > 0 && deep < fx.pixelScale) continue;
            changed++;
          }
        }
      }
      expect(changed, 0, reason: name);
      if (fx.edge > 0) {
        // Without its outline: not one pixel, right up to the side.
        final plain = fx.withEdge(0);
        final a = renderFrames(plain, size: n);
        final b = renderFrames(plain, size: n, room: true);
        for (final (k, f) in a.indexed) {
          for (var y = 0; y < n; y++) {
            final from = ((y + y0) * size + x0) * 4;
            expect(
              b[k].rgba.sublist(from, from + n * 4),
              f.rgba.sublist(y * n * 4, (y + 1) * n * 4),
              reason: name,
            );
          }
        }
      }
      // The effect in the file draws the same frame again.
      final back = VfxEffect.fromJson(
        (j['effect']! as Map).cast<String, Object?>(),
      );
      expect(back.toJson(), fx.toJson(), reason: name);
      expect(renderSheet(back, drawnSize: n).rgba, renderSheet(fx).rgba);
    }
  });

  test('a recoloured effect keeps the room of its own', () {
    for (final name in vfxRooms.keys) {
      final fx = vfxLibrary.firstWhere((e) => e.name == name);
      final red = fx.withTint(0xFFFF4040, suffix: 'test');
      expect(red.frameRoom.toJson(), fx.frameRoom.toJson(), reason: name);
      expect(sidecar(red)['pivot'], sidecar(fx)['pivot'], reason: name);
    }
    for (final v in [...shootingVariants(), ...wastelandVariants()]) {
      for (final name in vfxRooms.keys) {
        if (!v.name.startsWith('${name}_')) continue;
        if (vfxLibrary.any((e) => e.name == v.name)) continue;
        expect(v.frameRoom.toJson(), vfxRooms[name]!.toJson(), reason: v.name);
        expect(exportFrameSize(v), greaterThan(drawnFrameSize(v)));
      }
    }
  });
}
