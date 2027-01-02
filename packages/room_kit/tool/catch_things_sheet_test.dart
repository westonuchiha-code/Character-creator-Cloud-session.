// The catching things for review, and their files. For each thing:
//
//   <id>.gif          its four grades caught with: held, thrown, opening,
//                     taking in, three shakes, holding; then breaking
//                     open; then letting out (the move's name under it)
//   <id>_sheet.png    a row a grade: shut, open, the clear colourway, and
//                     its bag picture
//   bag_<id><n>.png   grade n's bag picture (128 px, clear round it)
//   <id><n>.glb       with GLB=true: each grade's file (and its clear
//                     one, <id><n>_<colourway>.glb)
//
//   flutter test tool/catch_things_sheet_test.dart \
//     --dart-define=OUT=../../review/catch \
//     --dart-define=THINGS=ctMatchbox,ctLocket   (none: all)
//     --dart-define=GIF=false                    (only the sheets)
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_kit/pixel_kit.dart' show Frame, Sprite, spriteToGif;
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/catch');
const _things = String.fromEnvironment('THINGS');
const _gif = bool.fromEnvironment('GIF', defaultValue: true);
const _glb = bool.fromEnvironment('GLB');

Future<void> _font() async {
  final f = File('../../apps/character_creator/assets/fonts/Barlow-700.ttf');
  if (!f.existsSync()) return;
  final l = FontLoader('Barlow')
    ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
  await l.load();
}

void _label(
  ui.Canvas c,
  String text,
  double x,
  double y,
  double size, {
  double width = 600,
  bool centre = false,
}) {
  final b =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(
            fontFamily: 'Barlow',
            fontSize: size,
            maxLines: 2,
            textAlign: centre ? ui.TextAlign.center : ui.TextAlign.left,
          ),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF4EEDC)))
        ..addText(text);
  final p = b.build()..layout(ui.ParagraphConstraints(width: width));
  c.drawParagraph(p, ui.Offset(x, y));
}

Scene _scene(Node n, {int sky = 0xFF2E2A3A}) => Scene(
  sky: sky,
  ambient: 0xFF8A8494,
  sunDirection: Vector3(-0.3, -1, -0.5),
  sunColor: 0xFFE8E2D6,
  fogNear: 60,
  fogFar: 90,
)..root.add(n);

/// A camera on [b]'s middle from [yaw] and [pitch], [room] times as far
/// as the box needs (room for it to move in).
Camera _cam(List<double> b, double yaw, double pitch, double room) {
  final tight = flushCamera(b, yaw, pitch);
  final c = Vector3((b[0] + b[3]) / 2, (b[1] + b[4]) / 2, (b[2] + b[5]) / 2);
  final dist = (tight.position - c).length * room;
  return Camera(yaw: yaw, pitch: pitch, fov: 30, near: dist * 0.02)
    ..position = c - tight.forward * dist;
}

/// The 255 most used colours of a picture (at 5 bits a channel), the rest
/// to the nearest of them.
Uint32List _fewer(Uint8List px) {
  final out = Uint32List(px.length ~/ 4), used = <int, int>{};
  for (var p = 0; p < out.length; p++) {
    final c =
        0xFF000000 |
        (px[p * 4] & 0xF8) << 16 |
        (px[p * 4 + 1] & 0xF8) << 8 |
        (px[p * 4 + 2] & 0xF8);
    out[p] = c;
    used[c] = (used[c] ?? 0) + 1;
  }
  final kept =
      (used.keys.toList()..sort((a, b) => used[b]!.compareTo(used[a]!)))
          .take(255)
          .toList();
  final near = {for (final c in kept) c: c};
  int far(int a, int b) {
    var d = 0;
    for (final s in const [16, 8, 0]) {
      final e = (a >> s & 255) - (b >> s & 255);
      d += e * e;
    }
    return d;
  }

  for (var p = 0; p < out.length; p++) {
    final c = out[p];
    out[p] = near[c] ??= kept.reduce((a, b) => far(b, c) < far(a, c) ? b : a);
  }
  return out;
}

const _names = {
  catchHeld: 'in the hand',
  catchThrown: 'thrown',
  catchSetDown: 'set down',
  catchOpen: 'opening',
  catchTakeIn: 'taking it in',
  catchShake1: 'shake 1',
  catchShake2: 'shake 2',
  catchShake3: 'shake 3',
  catchHold: 'caught: holding shut',
  catchBreakOpen: 'breaking open',
  catchLetOut: 'letting it out',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final wanted = _things.isEmpty ? null : _things.split(',').toSet();
  for (final thing in catchThings) {
    if (wanted != null && !wanted.contains(thing.id)) continue;
    test('${thing.id}: sheet, bag pictures, gif', () async {
      await _font();
      Directory(_out).createSync(recursive: true);
      final r = Renderer();
      const opts = RenderOptions(wobble: false);
      final types = [
        for (var g = 0; g < catchGrades; g++) roomObjectType(thing.typeId(g))!,
      ];

      // ------------------------------------------------------- sheet
      const cell = 250.0, head = 46.0;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      canvas.drawRect(
        const ui.Rect.fromLTWH(0, 0, cell * 4, head + cell * 4),
        ui.Paint()..color = const ui.Color(0xFF1E1A26),
      );
      _label(canvas, thing.label, 10, 6, 30);
      for (var g = 0; g < catchGrades; g++) {
        final t = types[g];
        final clear = colourwaysOf(t).firstWhere((w) => w.isClear);
        final open = thing.clip(g, catchOpen);
        for (var col = 0; col < 4; col++) {
          final n = objectNode(t, colourway: col == 2 ? clear.id : null);
          final bounds = visibleBounds(n)!;
          if (col == 1) poseCatchThing(n, t.id, open, open.seconds);
          final cam = col == 3
              ? _cam(bounds, 0.5, -0.5, 1.05)
              : _cam(
                  bounds,
                  col == 1 ? 0.7 : 0.45,
                  -0.42,
                  col == 1 ? 1.5 : 1.1,
                );
          canvas.save();
          canvas.translate(col * cell, head + g * cell);
          canvas.clipRect(const ui.Rect.fromLTWH(0, 0, cell - 4, cell - 4));
          canvas.drawRect(
            const ui.Rect.fromLTWH(0, 0, cell - 4, cell - 4),
            ui.Paint()..color = const ui.Color(0xFF3A3448),
          );
          r.paint(
            canvas,
            const ui.Size(cell - 4, cell - 4),
            _scene(n, sky: 0xFF3A3448),
            cam,
            opts,
          );
          _label(
            canvas,
            switch (col) {
              0 => '${g + 1}  ${thing.grades[g]}',
              1 => 'open',
              2 => 'clear',
              _ => 'in the bag',
            },
            8,
            4,
            19,
          );
          canvas.restore();
        }
        // Its bag picture on its own.
        final n = objectNode(t);
        final brec = ui.PictureRecorder();
        final bc = ui.Canvas(brec);
        r.paint(
          bc,
          const ui.Size(128, 128),
          _scene(n, sky: 0x00000000),
          _cam(visibleBounds(n)!, 0.5, -0.5, 1.05),
          opts,
        );
        final bag = await brec.endRecording().toImage(128, 128);
        final png = await bag.toByteData(format: ui.ImageByteFormat.png);
        File('$_out/bag_${t.id}.png')
            .writeAsBytesSync(Uint8List.sublistView(png!));
      }
      final img = await rec.endRecording().toImage(
        (cell * 4).round(),
        (head + cell * 4).round(),
      );
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/${thing.id}_sheet.png')
          .writeAsBytesSync(Uint8List.sublistView(png!));

      // ------------------------------------------------------- files
      if (_glb) {
        for (final t in types) {
          File('$_out/${t.id}.glb').writeAsBytesSync(catchThingGlb(t.id));
          final clear = colourwaysOf(t).firstWhere((w) => w.isClear);
          File('$_out/${t.id}_${clear.id}.glb')
              .writeAsBytesSync(catchThingGlb(t.id, colourway: clear.id));
        }
      }
      if (!_gif) return;

      // --------------------------------------------------------- gif
      // (What the game does: the thing comes in along an arc while its
      // thrown move plays, and stands still for the rest.)
      final plays = <(String, double)>[
        (catchHeld, 0),
        (thing.delivered, 0.15),
        (catchOpen, 0.1),
        (catchTakeIn, 0.15),
        (catchShake1, 0.25),
        (catchShake2, 0.25),
        (catchShake3, 0.25),
        (catchHold, 0.7),
        (catchShake1, 0.1),
        (catchBreakOpen, 0.8),
        (catchLetOut, 0.8),
      ];
      const gc = 200, top = 30, foot = 26, step = 0.08;
      final nodes = [for (final t in types) objectNode(t)];
      final big = visibleBounds(nodes[3])!;
      final cam = _cam(big, 0.5, -0.4, 2.3);
      final span = math.max(big[3] - big[0], big[5] - big[2]);
      final sprite = Sprite.blank(gc * 2, top + gc * 2 + foot)..frames.clear();
      for (final (name, rest) in plays) {
        for (var time = 0.0; ; time += step) {
          final grec = ui.PictureRecorder();
          final c = ui.Canvas(grec);
          c.drawRect(
            ui.Rect.fromLTWH(0, 0, gc * 2.0, top + gc * 2.0 + foot),
            ui.Paint()..color = const ui.Color(0xFF1E1A26),
          );
          _label(c, thing.label, 8, 2, 21);
          _label(
            c,
            _names[name] ?? name,
            0,
            top + gc * 2.0 + 1,
            19,
            width: gc * 2.0,
            centre: true,
          );
          for (var g = 0; g < catchGrades; g++) {
            final clip = thing.clip(g, name);
            final at = math.min(time, clip.seconds);
            var home = Vector3.zero();
            if (name == catchThrown) {
              final land = clip.marks['land'] ?? clip.seconds;
              final k = (1 - at / land).clamp(0.0, 1.0);
              home = Vector3(-span * 2.2 * k, span * 1.6 * k * (1.6 - k), 0);
            }
            poseCatchThing(nodes[g], types[g].id, clip, at, home: home);
            c.save();
            c.translate((g % 2) * gc + 0.0, top + (g ~/ 2) * gc + 0.0);
            c.clipRect(const ui.Rect.fromLTWH(0, 0, gc - 2, gc - 2));
            c.drawRect(
              const ui.Rect.fromLTWH(0, 0, gc - 2, gc - 2),
              ui.Paint()..color = const ui.Color(0xFF3A3448),
            );
            r.paint(
              c,
              const ui.Size(gc - 2, gc - 2),
              _scene(nodes[g], sky: 0xFF3A3448),
              cam,
              opts,
            );
            _label(c, '${g + 1}', 6, 2, 17);
            c.restore();
          }
          final whole = await grec.endRecording().toImage(
            gc * 2,
            top + gc * 2 + foot,
          );
          final px = (await whole.toByteData())!.buffer.asUint8List();
          final longest = [
            for (var g = 0; g < catchGrades; g++) thing.clip(g, name).seconds,
          ].reduce(math.max);
          final last = time >= longest;
          sprite.frames.add(
            Frame([
              _fewer(px),
            ], durationMs: last ? (step * 1000 + rest * 1000).round() : 80),
          );
          whole.dispose();
          if (last) break;
        }
      }
      final bytes = spriteToGif(sprite);
      File('$_out/${thing.id}.gif').writeAsBytesSync(bytes);
      // ignore: avoid_print
      print(
        '-> $_out/${thing.id}.gif  ${(bytes.length / 1024).round()} KB, '
        '${sprite.frames.length} frames',
      );
    }, timeout: Timeout.none);
  }
}
