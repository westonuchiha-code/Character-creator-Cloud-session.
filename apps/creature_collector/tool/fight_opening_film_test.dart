/// Pictures of the fight openings as the game draws them: each played over
/// a picture of walking, then of a fight.
/// flutter test tool/fight_opening_film_test.dart --dart-define=OUT=dir
///   --dart-define=FROM=dir   where fight_openings.json and its sheets are
///                            (default: assets/exports)
///   --dart-define=WALK=a.png --dart-define=FIGHT=b.png   the two pictures
///                            (default: plain stand-ins)
///   --dart-define=W=620 --dart-define=H=540   the screen's shape
/// Writes `<out>/<name>/f_000.png`..., 24 a second.
library;

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:creature_collector/src/game/fight_opening_view.dart';
import 'package:creature_collector/src/game/play_page.dart' show tinted;
import 'package:flutter_test/flutter_test.dart';

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'build/openings');
  const from = String.fromEnvironment('FROM', defaultValue: 'assets/exports');
  const walk = String.fromEnvironment('WALK');
  const fight = String.fromEnvironment('FIGHT');
  const only = String.fromEnvironment('ONLY');
  const w = int.fromEnvironment('W', defaultValue: 620);
  const h = int.fromEnvironment('H', defaultValue: 540);
  const scale = 480 / w;

  Future<ui.Image> read(String path) async {
    final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
    return (await codec.getNextFrame()).image;
  }

  /// A plain picture to stand in: a road by day, or a fight's ground.
  Future<ui.Image> standIn(bool fighting) {
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    final area = ui.Rect.fromLTWH(0, 0, w * 1.0, h * 1.0);
    ui.Paint p(int colour) => ui.Paint()..color = ui.Color(colour);
    if (fighting) {
      c
        ..drawRect(area, p(0xFF3A3158))
        ..drawRect(
          ui.Rect.fromLTWH(0, h * 0.55, w * 1.0, h * 0.45),
          p(0xFF5A6A48),
        )
        ..drawOval(
          ui.Rect.fromLTWH(w * 0.1, h * 0.5, w * 0.3, h * 0.3),
          p(0xFFD06030),
        )
        ..drawOval(
          ui.Rect.fromLTWH(w * 0.62, h * 0.2, w * 0.22, h * 0.24),
          p(0xFF3090C0),
        )
        ..drawRect(
          ui.Rect.fromLTWH(0, h * 0.82, w * 1.0, h * 0.18),
          p(0xFF18182A),
        );
    } else {
      c
        ..drawRect(area, p(0xFF8CC8F0))
        ..drawRect(
          ui.Rect.fromLTWH(0, h * 0.45, w * 1.0, h * 0.55),
          p(0xFF6AA850),
        )
        ..drawRect(
          ui.Rect.fromLTWH(w * 0.38, h * 0.45, w * 0.24, h * 0.55),
          p(0xFFC8B088),
        )
        ..drawRect(
          ui.Rect.fromLTWH(w * 0.46, h * 0.5, w * 0.08, h * 0.22),
          p(0xFF303040),
        );
    }
    return rec.endRecording().toImage(w, h);
  }

  test('film', () async {
    Future<Uint8List> file(String path) async =>
        File('$from/$path').readAsBytesSync();
    final view = (await FightOpeningView.load(file, picks: const {}))!;
    final walking = walk.isEmpty ? await standIn(false) : await read(walk);
    final fighting = fight.isEmpty ? await standIn(true) : await read(fight);
    final size = ui.Size(w * 1.0, h * 1.0);
    final names = only.isEmpty ? view.all.names : only.split(',');
    for (final name in names) {
      await view.choose('it', name);
      final dir = Directory('$out/$name')..createSync(recursive: true);
      var n = 0;
      Future<void> shot(ui.Image under) async {
        final rec = ui.PictureRecorder();
        final c = ui.Canvas(rec)
          ..scale(scale)
          ..drawRect(ui.Offset.zero & size, ui.Paint())
          ..save()
          ..transform(view.moved(size).storage)
          ..drawImageRect(
            under,
            ui.Rect.fromLTWH(0, 0, under.width * 1.0, under.height * 1.0),
            ui.Offset.zero & size,
            ui.Paint()
              ..colorFilter = tinted(view.multiply)
              ..filterQuality = ui.FilterQuality.medium,
          )
          ..restore();
        view.paint(c, size);
        final img = await rec.endRecording().toImage(
          (w * scale).round(),
          (h * scale).round(),
        );
        final d = await img.toByteData(format: ui.ImageByteFormat.png);
        File('${dir.path}/f_${'${n++}'.padLeft(3, '0')}.png')
            .writeAsBytesSync(d!.buffer.asUint8List());
      }

      for (var i = 0; i < 8; i++) {
        await shot(walking);
      }
      var swapped = view.covered('it');
      while (view.playing) {
        await shot(swapped ? fighting : walking);
        view.advance(1 / 24);
        swapped = swapped || !view.playing || view.covered('it');
      }
      for (var i = 0; i < 12; i++) {
        await shot(fighting);
      }
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
