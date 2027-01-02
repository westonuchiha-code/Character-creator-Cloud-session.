// Pictures of the cast to pick from (lib/cast.dart), as the game draws them.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     test/cast_sheet_test.dart --dart-define=SHEET=<file>.jpg
// One card each: from the front as they stand waiting, from behind, and the
// face; the name and where they belong under it.
//   --dart-define=ONLY=road1,wood,ollie   those places and people only
//   --dart-define=CHECK=true   for looking for faults instead: a row each,
//     standing, walking and in their other moves from the front, the side
//     and behind
//   --dart-define=SAME=true    nobody has changed since the last time
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:export_assets/cast.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:image/image.dart' as img;

import '../../../lib/src/scene/person_view.dart';

const _sheet = String.fromEnvironment('SHEET');
const _same = bool.fromEnvironment('SAME');
const _check = bool.fromEnvironment('CHECK');
const _only = String.fromEnvironment('ONLY');

const _gap = 24, _tall = 2.1;
const _back = 0xFF5A6368;

void main() => test(
  'the cast on a sheet',
  () async {
    await GpuRenderer.prepare();
    final font = File('../../assets/exports/fonts/dialog.ttf');
    await (FontLoader('Sheet')
          ..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync()))))
        .load();
    final only = _only.split(',');
    final who = [
      for (final c in cast)
        if (_only.isEmpty || only.contains(c.id) || only.contains(c.place.name))
          c,
    ];
    expect(who, isNotEmpty);
    final renderer = GpuRenderer();
    const options = RenderOptions.clean;
    // A card: its pictures' sizes, and the words' room under them.
    final (cell, cells, words, across) = _check
        ? ((300, 500), 11, 60, 1)
        : ((440, 720), 3, 176, 2);
    final cardWide = _check
        ? cells * (cell.$1 + 6)
        : cell.$1 * 2 + 460 + _gap * 2;
    final cardHigh = cell.$2 + words;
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
            ..layout(const ui.ParagraphConstraints(width: 6000));
      expect(p.longestLine, lessThan(cardWide - 24), reason: s);
      canvas.drawParagraph(p, ui.Offset(x, y));
    }

    for (final (i, c) in who.indexed) {
      final design = c.design();
      final made = File('build/cast/${c.id}.glb');
      if (!_same || !made.existsSync()) {
        made
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(
            realisticGlbJob((design.toJson(), c.moves, true, 1024)),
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
        p.stand(0, 0, 0, turn);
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

      /// [seconds] into [move], from the start of it.
      void pose(String move, double seconds) {
        p.advance(0, move: 'idle');
        p.advance(0, move: move);
        for (var k = 0; k < (seconds * 60).round(); k++) {
          p.advance(1 / 60, move: move);
        }
      }

      final x = (_gap + i % across * (cardWide + _gap)).toDouble();
      final y = (_gap + i ~/ across * (cardHigh + _gap)).toDouble();
      final (w, h) = cell;
      const body = _tall / 2 - .06;
      if (_check) {
        var at = 0.0;
        Future<void> put(double turn) async {
          canvas.drawImage(
            await shot(turn, body, _tall, w, h),
            ui.Offset(x + at, y),
            ui.Paint(),
          );
          at += w + 6;
        }

        pose(c.stand, 2);
        for (final turn in [0.0, math.pi / 2, math.pi]) {
          await put(turn);
        }
        // (Two moments of the walk: each leg forward.)
        pose(c.walk, 0.35);
        await put(0);
        await put(math.pi / 2);
        pose(c.walk, 0.85);
        await put(math.pi / 2);
        await put(math.pi);
        pose(c.talk, 1.2);
        await put(0);
        await put(math.pi / 2);
        pose(c.win ?? c.more.firstOrNull ?? 'idle', 1.2);
        await put(0.4);
        pose(c.lose ?? c.more.lastOrNull ?? 'idle', 1.2);
        await put(0.4);
        write(
          '${c.id}: ${design.name} · ${c.stand} · ${c.walk} · ${c.talk} · '
          '${c.win ?? '-'} · ${c.lose ?? '-'}',
          x + 8,
          y + h + 8,
          36,
          0xFFFFFFFF,
        );
      } else {
        pose(c.stand, 2);
        final front = await shot(0, body, _tall, w, h);
        pose('idle', 2);
        final pictures = [
          (0.0, front),
          (w + _gap + 0.0, await shot(math.pi, body, _tall, w, h)),
          ((w + _gap) * 2.0, await shot(0.3, p.height - 0.14, 0.62, 460, h)),
        ];
        for (final (at, image) in pictures) {
          canvas.drawImage(image, ui.Offset(x + at, y), ui.Paint());
        }
        write(design.name, x + 12, y + h + 14, 64, 0xFFFFFFFF);
        write(
          c.place.warden ? 'Warden · ${c.place.label}' : c.place.label,
          x + 12,
          y + h + 96,
          48,
          0xFFE8C46A,
        );
      }
      // ignore: avoid_print
      print('${c.id}: ${design.name}, ${p.height.toStringAsFixed(2)} m');
      p.letGo();
    }
    // (A row at a time: so high a picture in one leaves a line across it.)
    final all = recorder.endRecording();
    final sheet = BytesBuilder(copy: false);
    final band = cardHigh + _gap;
    for (var y = 0; y < high; y += band) {
      final r = ui.PictureRecorder();
      ui.Canvas(r)
        ..translate(0, -y.toDouble())
        ..drawPicture(all);
      final some = math.min(band, high - y);
      final image = await r.endRecording().toImage(wide, some);
      sheet.add((await image.toByteData())!.buffer.asUint8List());
    }
    final picture = img.Image.fromBytes(
      width: wide,
      height: high,
      bytes: sheet.takeBytes().buffer,
      numChannels: 4,
    ).convert(numChannels: 3);
    File(_sheet)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(
        _sheet.endsWith('.png')
            ? img.encodePng(picture)
            : img.encodeJpg(picture, quality: 88),
      );
  },
  skip: _sheet.isEmpty ? 'only a picture: give SHEET' : false,
  timeout: const Timeout(Duration(minutes: 40)),
);
