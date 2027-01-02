// The moments' screen parts alone, over a plain stand-in picture: a strip
// of PNGs for each moment of KIND (no 3D, needs only the moments' export).
// flutter test --dart-define=KIND=badge tool/moments_screen_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:creature_collector/src/scene/moments_view.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/files.dart';

void main() {
  const kind = String.fromEnvironment('KIND', defaultValue: 'badge');
  const out = String.fromEnvironment('OUT', defaultValue: 'build/moments');
  const w = 310.0, h = 270.0;

  test('screens', () async {
    final moments = await MomentsView.load(exported);
    Directory(out).createSync(recursive: true);
    for (final name in moments.of(kind)) {
      moments.play(kind, name: name);
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      var n = 0;
      while (moments.busy && n < 40) {
        moments
          ..tick(n == 0 ? 0.001 : 0.1)
          ..look(null, w / h);
        c
          ..save()
          ..translate((n % 10) * w, (n ~/ 10) * h)
          ..clipRect(const ui.Rect.fromLTWH(0, 0, w, h))
          ..drawRect(
            const ui.Rect.fromLTWH(0, 0, w, h),
            ui.Paint()
              ..shader = ui.Gradient.linear(
                ui.Offset.zero,
                const ui.Offset(0, h),
                const [ui.Color(0xFF7090B0), ui.Color(0xFF506040)],
              ),
          );
        MomentsView.paint(c, const ui.Size(w, h));
        c.restore();
        n++;
      }
      moments.clear();
      final img = await rec.endRecording().toImage(
        (w * 10).round(),
        (h * ((n + 9) ~/ 10)).round(),
      );
      final d = await img.toByteData(format: ui.ImageByteFormat.png);
      File(
        '$out/screen_${name.replaceAll(' ', '_')}.png',
      ).writeAsBytesSync(d!.buffer.asUint8List());
    }
  });
}
