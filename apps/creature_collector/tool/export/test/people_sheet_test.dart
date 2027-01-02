// One picture of everybody made for the game: front, back and face, all in
// the same light and at the same scale. Whoever is in lib/people.dart is on
// it; where you meet them is a line in [_meet].
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     test/people_sheet_test.dart --dart-define=SHEET=<file>.png
// (--dart-define=SAME=true: nobody has changed since the last time.
// --dart-define=ONLY=you,rival: just those.)
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/realistic.dart' show RealisticDesign;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:export_assets/people.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:image/image.dart' as img;

import '../../../lib/src/scene/person_view.dart';

const _sheet = String.fromEnvironment('SHEET');
const _same = bool.fromEnvironment('SAME');
const _only = String.fromEnvironment('ONLY');

/// Where you meet them.
const _meet = {
  'road_warden_1': 'A Warden beside the first road',
  'road_warden_2': 'A Warden beside the first road',
  'road_warden_3': 'A Warden beside the first road',
  'road_warden_4': 'A Warden beside the first road',
  'road_warden_5': 'A Warden beside the first road',
  'you': 'The player: you start in your bedroom',
  'professor': 'The lab, first town',
  'rival': 'The lab, first town',
  'rival_sister': "The rival's house, first town",
  'road_walker': 'The first road, on the log',
  'road_jumper': 'The first road, past the tall grass',
  'lab_bench': 'The lab, at the bench',
  'lab_tubes': 'The lab, at the tubes',
  'town_fence': 'First town, by the corner of your fence',
  'town_lower': 'First town, on the way to the lake',
  'town2_sleeper': "Second town, asleep across the road",
  'town2_kin': "Second town, beside the old man",
  'town2_hall': "Second town, at the big hall's door",
  'town2_pond': "Second town, at the edge of the pond",
  'town2_far_side': "Second town, far side of the pond",
  'town2_healer': "Second town, outside the healing house",
  'heal_keeper': 'The healing house, behind the counter',
  'heal_friends': "The healing house, the second counter",
  'heal_bench': 'The healing house, on the bench',
  'heal_visitor': 'The healing house, passing through',
  'shop_clerk': 'The shop, behind the counter',
  'shop_customer': 'The shop, at the shelves',
  'ochre_sitter': 'The ochre house, at the table',
  'ochre_keeper': 'The ochre house, by the sofa',
  'plum_sewer': 'The plum house, sewing',
  'plum_sitter': 'The plum house, at the table',
};

/// Pixels: a body's picture (2.1 m high) and a face's.
const _wide = 440, _high = 720, _faceWide = 460, _gap = 24, _words = 176;
const _tall = 2.1;
const _back = 0xFF5A6368;

void main() => test(
  'everybody on one sheet',
  () async {
    await GpuRenderer.prepare();
    final font = File('../../assets/exports/fonts/dialog.ttf');
    await (FontLoader('Sheet')
          ..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync()))))
        .load();
    final who = {
      for (final MapEntry(:key, :value) in people.entries)
        key: RealisticDesign.fromJson(value.$1),
      for (final MapEntry(:key, :value) in townspeople.entries)
        if (!people.containsKey(key))
          key: RealisticDesign.fromJson(value().toJson()),
    };
    if (_only.isNotEmpty) {
      who.removeWhere((id, _) => !_only.split(',').contains(id));
    }
    final renderer = GpuRenderer();
    const options = RenderOptions.clean;
    // (Two: the words stay big enough for a phone.)
    const across = 2;
    const cardWide = _wide * 2 + _faceWide + _gap * 2;
    const cardHigh = _high + _words;
    final wide = across * (cardWide + _gap) + _gap;
    final high = (who.length / across).ceil() * (cardHigh + _gap) + _gap;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)
      ..drawColor(const ui.Color(0xFF2B3033), ui.BlendMode.src);
    void write(String s, double x, double y, double size, int color) {
      final p =
          (ui.ParagraphBuilder(
                  ui.ParagraphStyle(fontFamily: 'Sheet', fontSize: size),
                )
                ..pushStyle(ui.TextStyle(color: ui.Color(color)))
                ..addText(s))
              .build()
            ..layout(const ui.ParagraphConstraints(width: 4000));
      expect(p.longestLine, lessThan(cardWide - 32), reason: s);
      canvas.drawParagraph(p, ui.Offset(x, y));
    }

    for (final (i, MapEntry(key: id, value: design)) in who.entries.indexed) {
      final made = File('build/people/$id.glb');
      if (!_same || !made.existsSync()) {
        made
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(
            realisticGlbJob((design.toJson(), const ['idle'], true, 1024)),
          );
      }
      final p = await PersonView.load(made.readAsBytesSync());
      final scene = Scene(sky: _back, ambient: 0xFF909090)..root.add(p.root);
      Future<ui.Image> shot(
        double turn,
        double middle,
        double span,
        int w,
        int h,
      ) {
        p
          ..stand(0, 0, 0, turn)
          ..advance(0, move: 'idle');
        // (From far off, so near and far parts keep their size.)
        const from = 9.0;
        return renderer.renderImage(
          scene,
          Camera(
            fov: 2 * math.atan(span / 2 / from) * 180 / math.pi,
            position: Vector3(0, middle, from),
          ),
          options.copyWith(drawDistance: 60, fog: false),
          width: w,
          height: h,
        );
      }

      // (Settled in the pose.)
      for (var i = 0; i < 120; i++) {
        p.advance(1 / 60, move: 'idle');
      }
      final x = (_gap + i % across * (cardWide + _gap)).toDouble();
      final y = (_gap + i ~/ across * (cardHigh + _gap)).toDouble();
      final face = p.height - 0.14;
      final pictures = [
        (0.0, await shot(0, _tall / 2 - .06, _tall, _wide, _high)),
        (
          _wide + _gap + 0.0,
          await shot(math.pi, _tall / 2 - .06, _tall, _wide, _high),
        ),
        ((_wide + _gap) * 2.0, await shot(0.3, face, 0.62, _faceWide, _high)),
      ];
      for (final (at, image) in pictures) {
        canvas.drawImage(image, ui.Offset(x + at, y), ui.Paint());
      }
      write(design.name, x + 12, y + _high + 14, 64, 0xFFFFFFFF);
      write(
        _meet[id] ?? 'Not in the game yet',
        x + 12,
        y + _high + 96,
        48,
        0xFFE8C46A,
      );
      // ignore: avoid_print
      print('$id: ${design.name}, ${p.height.toStringAsFixed(2)} m');
    }
    // (A row at a time: so high a picture in one leaves a line across it.)
    final all = recorder.endRecording();
    final sheet = BytesBuilder(copy: false);
    const band = cardHigh + _gap;
    for (var y = 0; y < high; y += band) {
      final r = ui.PictureRecorder();
      ui.Canvas(r)
        ..translate(0, -y.toDouble())
        ..drawPicture(all);
      final some = math.min(band, high - y);
      final image = await r.endRecording().toImage(wide, some);
      sheet.add((await image.toByteData())!.buffer.asUint8List());
    }
    File(_sheet)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(
        img.encodePng(
          img.Image.fromBytes(
            width: wide,
            height: high,
            bytes: sheet.takeBytes().buffer,
            numChannels: 4,
          ).convert(numChannels: 3),
        ),
      );
  },
  skip: _sheet.isEmpty ? 'only a picture: give SHEET' : false,
  timeout: const Timeout(Duration(minutes: 20)),
);
