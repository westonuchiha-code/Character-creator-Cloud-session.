// An effect stood in an area at night: its smoke goes dark with the
// place, its fire stays as bright (vfx_kit's light.dart).
import 'dart:ui' as ui;

import 'package:clip_studio/src/drive.dart' show roadsideArea;
import 'package:clip_studio/src/fx_stage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:vfx_kit/vfx_kit.dart' show vfxLibrary;

/// The brightest and the mean light of a middle frame of [name].
Future<(int, double)> _frame(String name, int light) async {
  final fx = vfxLibrary.firstWhere((f) => f.name == name);
  final book = await FxBook.load(fx, size: 96, light: light);
  final img = book.frames[book.frames.length ~/ 2].texture!;
  final px = (await img.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!
      .buffer
      .asUint8List();
  var top = 0, sum = 0.0, seen = 0;
  for (var i = 0; i < px.length; i += 4) {
    if (px[i + 3] < 128) continue;
    final v = px[i] + px[i + 1] + px[i + 2];
    if (v > top) top = v;
    sum += v;
    seen++;
  }
  return (top, sum / seen);
}

void main() {
  testWidgets('an area at night darkens smoke, not fire', (t) async {
    await t.runAsync(() async {
      final day = fxLightIn(withTimeOfDay(roadsideArea(0), DayTime.day));
      final night = fxLightIn(withTimeOfDay(roadsideArea(0), DayTime.night));
      expect(day & 0xFFFFFF, 0xFFFFFF);
      expect(night & 0xFF, lessThan(0x90));
      final (smokeDay, _) = await _frame('tyre_smoke_heavy', day);
      final (smokeNight, _) = await _frame('tyre_smoke_heavy', night);
      expect(smokeNight, lessThan(smokeDay * 0.6));
      expect(await _frame('hit_spark', night), await _frame('hit_spark', day));
      final (fireDay, allDay) = await _frame('fire_engine_medium', day);
      final (fireNight, allNight) = await _frame('fire_engine_medium', night);
      expect(fireNight, closeTo(fireDay, 30));
      expect(allNight, lessThan(allDay));
    });
  });
}
