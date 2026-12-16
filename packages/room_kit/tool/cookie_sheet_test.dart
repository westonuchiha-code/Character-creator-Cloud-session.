// The cookies for review: a row per cookie, its reference photo, three
// views, a pile and a row of them, then its colourways; one sheet
// (cookies_sheet.png). The photos are read from REFS (never committed).
//
//   flutter test tool/cookie_sheet_test.dart \
//     --dart-define=OUT=../../review/cookies --dart-define=REFS=../../review/refs/cookies
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/cookies');
const refs = String.fromEnvironment('REFS');

/// Each cookie's photo (by the start of its file name).
const _photos = {
  'ckSandwich': 'e70002ab',
  'ckPlate': 'c82e8566',
  'ckChip': '4b5a0ac2',
  'ckFridgeCake': '274c8325',
  'ckCoated': '048cdb6c',
};

Future<ui.Image?> _photo(String id) async {
  if (refs.isEmpty) return null;
  final dir = Directory(refs);
  if (!dir.existsSync()) return null;
  for (final f in dir.listSync().whereType<File>()) {
    if (f.uri.pathSegments.last.startsWith(_photos[id]!)) {
      final codec = await ui.instantiateImageCodec(f.readAsBytesSync());
      return (await codec.getNextFrame()).image;
    }
  }
  return null;
}

/// [n] of [t] piled up (each turned and shifted a little) or in a row.
Node _group(RoomObjectType t, int n, {required bool pile, String? way}) {
  final g = Node();
  final b = visibleBounds(objectNode(t))!;
  final w = b[3] - b[0];
  for (var i = 0; i < n; i++) {
    final c = objectNode(t, colourway: way);
    if (pile) {
      c.position = Vector3(
        0.004 * math.sin(i * 2.1),
        i * t.height,
        0.004 * math.cos(i * 1.7),
      );
      c.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), i * 0.5);
    } else {
      c.position = Vector3((i - (n - 1) / 2) * (w + 0.006), 0, 0);
    }
    g.add(c);
  }
  return g;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('cookie sheet', () async {
    const cell = 240.0, cols = 9;
    final r = Renderer();
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final bg = ui.Paint()..color = const ui.Color(0xFF3A3448);
    for (final (row, t) in cookieObjects.indexed) {
      final ways = colourwaysOf(t);
      final big = t.id == 'ckFridgeCake';
      final views = <(Node Function(), double, double)>[
        (() => objectNode(t), 0.5, -0.35),
        (() => objectNode(t), -2.2, -0.25),
        (() => objectNode(t), 0.2, -1.2),
        (() => _group(t, big ? 2 : 5, pile: true), 0.6, -0.3),
        (() => _group(t, big ? 2 : 4, pile: false), 0.3, -0.45),
        for (final w in ways.skip(1))
          (() => objectNode(t, colourway: w.id), 0.5, -0.45),
      ];
      canvas.save();
      canvas.translate(0, row * cell);
      canvas.drawRect(const ui.Rect.fromLTWH(0, 0, cell - 4, cell - 4), bg);
      final img = await _photo(t.id);
      if (img != null) {
        final s = math.min((cell - 4) / img.width, (cell - 4) / img.height);
        final dw = img.width * s, dh = img.height * s;
        canvas.drawImageRect(
          img,
          ui.Rect.fromLTWH(0, 0, img.width + 0.0, img.height + 0.0),
          ui.Rect.fromLTWH((cell - 4 - dw) / 2, (cell - 4 - dh) / 2, dw, dh),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
      }
      canvas.restore();
      for (final (i, (make, yaw, pitch)) in views.indexed) {
        final n = make();
        final scene = Scene(
          sky: 0xFF2E2A3A,
          ambient: 0xFF8A8494,
          sunDirection: Vector3(-0.3, -1, -0.5),
          sunColor: 0xFFE8E2D6,
          fogNear: 60,
          fogFar: 90,
        )..root.add(n);
        final cam = flushCamera(visibleBounds(n)!, yaw, pitch);
        canvas.save();
        canvas.translate((i + 1) * cell, row * cell);
        canvas.clipRect(const ui.Rect.fromLTWH(0, 0, cell - 4, cell - 4));
        canvas.drawRect(const ui.Rect.fromLTWH(0, 0, cell - 4, cell - 4), bg);
        r.paint(
          canvas,
          const ui.Size(cell - 4, cell - 4),
          scene,
          cam,
          const RenderOptions(wobble: false),
        );
        canvas.restore();
      }
    }
    final img = await rec.endRecording().toImage(
      (cell * cols).round(),
      (cell * cookieObjects.length).round(),
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/cookies_sheet.png')
        .writeAsBytesSync(Uint8List.sublistView(png!));
  });
}
