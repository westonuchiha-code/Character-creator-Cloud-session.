// Contact sheets of the sets, one PNG per set, from a recipe's cast:
//   flutter test tool/set_sheets_test.dart --dart-define=RECIPE=<recipe.json>
//     --dart-define=OUT=<dir> [--dart-define=SETS=street,park]
//     [--dart-define=AT=8.5] [--dart-define=TW=270] (tile width)
// Each sheet: the clip tool's wide, low, side and close shots, then three
// consecutive frames of the recipe's own camera (to catch flicker).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:clip_studio/clip_studio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:puppet_stage/clip_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const recipe = String.fromEnvironment('RECIPE');
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const sets = String.fromEnvironment(
    'SETS',
    defaultValue: 'street,rooftop,park,studio',
  );
  final at = double.parse(
    const String.fromEnvironment('AT', defaultValue: '8.5'),
  );

  test('set sheets', () async {
    if (recipe.isEmpty) fail('Give --dart-define=RECIPE=<recipe.json>');
    Directory(out).createSync(recursive: true);
    final json = (jsonDecode(File(recipe).readAsStringSync()) as Map)
        .cast<String, Object?>();
    for (final set in sets.split(',')) {
      final r = Recipe.fromJson({...json, 'set': set}, recipe);
      final job = await ClipJob.prepare(r);
      final tiles = <Uint8List>[];
      // Three consecutive frames of the recipe's camera.
      final f0 = (at * r.fps).round();
      final moving = [for (var i = 0; i < 3; i++) await job.frame(f0 + i)];
      // The clip tool's framings (plan.dart), on still cameras.
      final xs = job.dancers.map((d) => d.actor.x).toList();
      final h = job.dancers.map((d) => d.height).reduce(math.max);
      final star = job.dancers.first;
      final aspect = job.renderW / job.renderH;
      final shots = [
        _shot(xs, h, aspect, h * 0.6, h * 0.5, h * 1.22, 44, 6, wide: true),
        _shot(xs, h, aspect, 0.3, h * 0.58, h * 1.3, 68, 12),
        _shot(xs, h, aspect, h * 0.6, h * 0.52, h * 1.15, 44, 42),
        _shot(
          [star.actor.x],
          star.height,
          aspect,
          star.height * 0.9,
          star.height * 0.86,
          star.height * 0.36,
          38,
          5,
        ),
      ];
      job.movie.shots
        ..clear()
        ..addAll([
          for (final (k, s) in shots.indexed)
            Shot(k * 1.0, s.$1, s.$2, s.$3, s.$4, s.$5, fov: s.$6),
        ]);
      for (var k = 0; k < shots.length; k++) {
        tiles.add(await job.frame((k * r.fps + r.fps ~/ 2)));
      }
      tiles.addAll(moving);
      await _sheet(tiles, job.renderW, job.renderH, p.join(out, '$set.png'));
      job.dispose();
      stdout.writeln('sheet $set');
    }
  }, timeout: const Timeout(Duration(hours: 1)));
}

(double, double, double, double, double, double) _shot(
  List<double> xs,
  double h,
  double aspect,
  double cy,
  double ty,
  double fill,
  double fov,
  double ang, {
  bool wide = false,
}) {
  final sx = (xs.reduce(math.min) + xs.reduce(math.max)) / 2;
  final span = xs.reduce(math.max) - xs.reduce(math.min) + 1.4;
  final tanV = math.tan(fov * math.pi / 360);
  var dist = (fill / 2) / tanV;
  if (wide) dist = math.max(dist, (span / 2) / (tanV * aspect));
  final a = ang * math.pi / 180;
  final x = sx + math.sin(a) * dist, z = math.cos(a) * dist;
  final (yaw, pitch) = aim((
    x: x,
    y: cy,
    z: z,
    tx: sx,
    ty: ty,
    tz: 0,
    fov: fov,
  ));
  return (x, cy, z, yaw, pitch, fov);
}

Future<void> _sheet(List<Uint8List> tiles, int w, int h, String file) async {
  final tw = int.parse(const String.fromEnvironment('TW', defaultValue: '270'));
  final th = tw * h ~/ w;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  for (final (k, px) in tiles.indexed) {
    final buf = await ui.ImmutableBuffer.fromUint8List(px);
    final desc = ui.ImageDescriptor.raw(
      buf,
      width: w,
      height: h,
      pixelFormat: ui.PixelFormat.rgba8888,
    );
    final img = (await (await desc.instantiateCodec()).getNextFrame()).image;
    canvas.drawImageRect(
      img,
      ui.Rect.fromLTWH(0, 0, w * 1.0, h * 1.0),
      ui.Rect.fromLTWH(k * tw * 1.0, 0, tw * 1.0, th * 1.0),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
  }
  final sheet = await rec.endRecording().toImage(tw * tiles.length, th);
  final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
  File(file).writeAsBytesSync(png!.buffer.asUint8List());
}
