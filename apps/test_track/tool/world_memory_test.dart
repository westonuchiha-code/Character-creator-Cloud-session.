// Memory while the big world is drawn on a long drive: the stand-in
// world driven end to end and back several times at 1.5 times the
// fastest car's top speed on the GPU renderer, every frame drawn and
// read back (so the card has finished it), in the test runner (debug
// mode; the graphics card is whatever the test runner has). After the
// first there-and-back everything that will ever be loaded has been
// loaded once: from then on memory must stay where it is.
//
//   flutter test tool/world_memory_test.dart --enable-impeller \
//     --enable-flutter-gpu [--dart-define=CLEAR=<triangles>]
//
// FOLDER=<folder> MAP=<map file> drive another world (a real exported
// folder) in place of the stand-in; HOUR=<hour> starts the clock there
// and DAY=<seconds> is how long a game day takes (14; 0: the clock
// stands, so HOUR=0 DAY=0 is a drive at night); NOFAR=<metres> is how
// far tiles without a light version are kept (180: a small world is
// then all there at once; less, and its tiles come and go).
// NEAR=<metres> how far tiles are in full; LEGS=<n> how many times across.
// EVERY=<frames> prints a line every so many frames. CLEAR=<triangles>
// switches the guard on see-through pieces on (WorldBudgets'
// clearTriangles, with 3000 draws a frame), to see what they cost.
import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/exports/world_source.dart';
import 'package:test_track/src/scene/world/world_streamer.dart';

import '../test/support/standin.dart';
import 'standin_world.dart';

final class _MallInfo extends ffi.Struct {
  @ffi.Size()
  external int arena, ordblks, smblks, hblks, hblkhd;
  @ffi.Size()
  external int usmblks, fsmblks, uordblks, fordblks, keepcost;
}

/// Megabytes handed out by the C allocator (the graphics card's
/// buffers, in the test runner's software card; Linux only: -1
/// elsewhere).
int _allocated() {
  try {
    final info = ffi.DynamicLibrary.process()
        .lookupFunction<_MallInfo Function(), _MallInfo Function()>(
          'mallinfo2',
        )();
    return (info.uordblks + info.hblkhd) >> 20;
  } on Object {
    return -1;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const clear = int.fromEnvironment('CLEAR', defaultValue: -1);
  const every = int.fromEnvironment('EVERY');
  const folder = String.fromEnvironment('FOLDER');
  const mapFile = String.fromEnvironment('MAP');
  const hour = String.fromEnvironment('HOUR');
  const day = int.fromEnvironment('DAY', defaultValue: 14);
  const near = int.fromEnvironment('NEAR');
  const noFar = int.fromEnvironment('NOFAR', defaultValue: 180);

  test('memory on a long drawn drive', () async {
    if (folder.isEmpty) await standinMap();
    await GpuRenderer.prepare();
    final gpu = GpuRenderer.enabled && GpuRenderer.available;
    const defaults = WorldBudgets();
    final s = await WorldStreamer.open(
      folder.isEmpty ? standinSource : const FolderSource(folder),
      folder.isEmpty ? '$standinName.world.json' : mapFile,
      gpu: gpu,
      hour: hour.isEmpty ? null : double.parse(hour),
      budgets: WorldBudgets(
        nearRadius: near == 0 ? defaults.nearRadius : near.toDouble(),
        noFarRadius: noFar.toDouble(),
        clearTriangles: clear < 0 ? defaults.clearTriangles : clear,
        frameDraws: clear < 0 ? defaults.frameDraws : 3000,
        clearStart: clear < 0 ? defaults.clearStart : 1500,
      ),
    );
    // The clock runs too: a game day every two legs.
    s.clock.hoursPerSecond = day == 0 ? 0 : 24 / day;
    final r = GpuRenderer();
    final scene = Scene()..root.add(s.root);
    final camera = Camera();
    final options = RenderOptions.clean.copyWith(
      drawDistance: s.budgets.drawDistance,
    );
    const w = 480, h = 240, speed = 69.0, dt = 1 / 30;
    // (Along the stand-in's street; through another world's middle.)
    final z = folder.isEmpty ? -51.5 : 1.5;
    final edge = s.map.width / 2 - 10;
    await s.settle(-edge, z);
    var x = -edge, frames = 0, draws = 0, seeThrough = 0;
    var seen = '';
    Future<void> frame(double dir) async {
      s.update(dt, x, z, dir * speed, 0);
      camera
        ..position = Vector3(x - dir * 6, 2.2, z)
        // (A camera looks down -Z at yaw 0.)
        ..yaw = -dir * math.pi / 2;
      s.drew(r.stats.drawCalls);
      s.show(scene, camera, w / h);
      final rec = ui.PictureRecorder();
      r.paint(
        ui.Canvas(rec),
        const ui.Size(w * 1.0, h * 1.0),
        scene,
        camera,
        options,
      );
      final picture = rec.endRecording();
      final image = await picture.toImage(w, h);
      // (Reading a pixel back waits for the card.)
      await image.toByteData();
      image.dispose();
      picture.dispose();
      frames++;
      // (As the app's frames do: pictures let go are disposed of some
      // frames later, and in the test runner no frame comes by itself.)
      ImageReleaser.instance.frame();
      if (r.stats.drawCalls > draws) {
        draws = r.stats.drawCalls;
        // What is see-through in this view, by material.
        final by = <String, int>{};
        void go(Node n) {
          if (!n.visible) return;
          final m = n.mesh, c = n.material;
          if (m != null && c?.clear != null) {
            by[c!.name] = (by[c.name] ?? 0) + m.triangleCount;
          }
          n.children.forEach(go);
        }

        go(scene.root);
        seen = '$by at hour ${s.clock.hour.toStringAsFixed(1)}';
      }
      seeThrough = math.max(seeThrough, s.shownClearTriangles);
      if (s.groundReady(x, z, dir * speed, 0)) x += dir * speed * dt;
      if (every > 0 && frames % every == 0) {
        // ignore: avoid_print
        print(
          'frame $frames at ${x.round()} m: ${r.stats.drawCalls} draws, '
          '${s.shownClearTriangles} see-through triangles, '
          '${s.warmer.lastSent} vertices sent, ${ProcessInfo.currentRss >> 20} '
          'MB in use, ${_allocated()} MB from the allocator',
        );
      }
    }

    final rss = <int>[], allocated = <int>[];
    const legs = int.fromEnvironment('LEGS', defaultValue: 6);
    for (var leg = 0; leg < legs; leg++) {
      final dir = leg.isEven ? 1.0 : -1.0;
      while (dir > 0 ? x < edge : x > -edge) {
        await frame(dir);
      }
      rss.add(ProcessInfo.currentRss >> 20);
      allocated.add(_allocated());
      // ignore: avoid_print
      print(
        'leg ${leg + 1}: $frames frames so far, ${rss.last} MB in use, '
        '${allocated.last} MB from the allocator; ${s.measure()}; '
        '${s.stats.loads} loads, ${s.stats.drops} drops; '
        '${ImageReleaser.instance.pending} pictures let go and waiting to '
        'be disposed of (${ImageReleaser.instance.bytes >> 20} MB)',
      );
    }
    // ignore: avoid_print
    print(
      'drawn drive of ${(legs * 2 * edge / 1000).toStringAsFixed(1)} km: '
      '$frames frames (${r.onGpu ? 'GPU' : 'Classic'} at ${w}x$h), at most '
      '$draws draws and $seeThrough see-through triangles in a frame '
      '(${s.clearLeftOut} left out in all; see-through triangles by '
      'material in the frame of most draws: $seen); in use after each leg: '
      '$rss MB; from the allocator: $allocated MB',
    );
    s.dispose();
    // From the end of the first there-and-back on, it holds: the last
    // leg's end against the second's (the same place, facing the same
    // way).
    expect(rss.last - rss[1], lessThan(150));
    if (allocated.last >= 0) {
      expect(allocated.last - allocated[1], lessThan(150));
    }
  }, timeout: const Timeout(Duration(minutes: 40)));
}
