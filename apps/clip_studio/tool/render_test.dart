// Renders clip recipes to vertical MP4s, headless (needs ffmpeg):
//   flutter test tool/render_test.dart --dart-define=RECIPE=<recipe.json>
//   flutter test tool/render_test.dart --dart-define=RECIPE=<folder>
// A folder renders every .json recipe in it, one after another.
// [--dart-define=FRAMES=<dir>] also writes a contact sheet of the shots
// there (one PNG per recipe) to look at without playing the video.
// Scene recipes (skits, with a shot list) render the same way; their
// sheet has every shot.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:clip_studio/clip_studio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const recipe = String.fromEnvironment('RECIPE');
  const frames = String.fromEnvironment('FRAMES');
  // (--dart-define=NOVIDEO=true: only the contact sheets.)
  const noVideo = bool.fromEnvironment('NOVIDEO');

  test('render clips', () async {
    if (recipe.isEmpty) fail('Give --dart-define=RECIPE=<file or folder>');
    final files = recipeFiles(recipe);
    if (files.isEmpty) fail('No recipes in $recipe');
    final failed = <String>[];
    for (final f in files) {
      try {
        if (SceneRecipe.isSceneFile(f)) {
          final job = await SceneJob.prepare(SceneRecipe.load(f), log: _log);
          if (frames.isNotEmpty) {
            final name = p.basenameWithoutExtension(f);
            await job.contactSheet(p.join(frames, '${name}_shots.png'));
          }
          if (!noVideo) await job.render(log: _log);
          job.dispose();
          continue;
        }
        final job = await ClipJob.prepare(Recipe.load(f), log: _log);
        if (frames.isNotEmpty) await _sheet(job, frames);
        await job.render(log: _log);
      } catch (e, st) {
        failed.add(f);
        _log('FAILED $f: $e\n$st');
      }
    }
    if (failed.isNotEmpty) fail('Failed: ${failed.join(', ')}');
  }, timeout: const Timeout(Duration(hours: 6)));
}

void _log(String s) => stdout.writeln(s);

/// One frame from the middle of each of the first 12 shots, small.
Future<void> _sheet(ClipJob job, String dir) async {
  Directory(dir).createSync(recursive: true);
  const cols = 6, cw = 180;
  final ch = cw * job.renderH ~/ job.renderW;
  final shots = job.movie.shots.take(12).toList();
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  for (final (k, s) in shots.indexed) {
    final next = k + 1 < job.movie.shots.length
        ? job.movie.shots[k + 1].time
        : job.map.seconds;
    final i = ((s.time + next) / 2 * job.recipe.fps).floor();
    final px = await job.frame(i);
    final img = await _image(px, job.renderW, job.renderH);
    canvas.drawImageRect(
      img,
      ui.Rect.fromLTWH(0, 0, job.renderW * 1.0, job.renderH * 1.0),
      ui.Rect.fromLTWH(
        (k % cols) * cw * 1.0,
        (k ~/ cols) * ch * 1.0,
        cw * 1.0,
        ch * 1.0,
      ),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
  }
  final rows = (shots.length / cols).ceil();
  final sheet = await rec.endRecording().toImage(cw * cols, ch * rows);
  final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
  final name = p.basenameWithoutExtension(job.recipe.path);
  File(p.join(dir, '${name}_shots.png'))
      .writeAsBytesSync(png!.buffer.asUint8List());
}

Future<ui.Image> _image(Uint8List rgba, int w, int h) async {
  final buf = await ui.ImmutableBuffer.fromUint8List(rgba);
  final desc = ui.ImageDescriptor.raw(
    buf,
    width: w,
    height: h,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final codec = await desc.instantiateCodec();
  return (await codec.getNextFrame()).image;
}
