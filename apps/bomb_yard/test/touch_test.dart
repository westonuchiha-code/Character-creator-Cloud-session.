import 'package:bomb_yard/src/game/input.dart';
import 'package:bomb_yard/src/game/touch.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pad_input/pad_input.dart';

import 'support/files.dart';

/// A phone, a small phone, the handheld, a tablet, a phone upright.
const screens = [
  (Size(915, 412), 2.625),
  (Size(640, 360), 2.0),
  (Size(450.9, 392.7), 2.75),
  (Size(1280, 800), 2.0),
  (Size(412, 915), 2.625),
];

void main() {
  test('controllers and keys walk, put bombs down and pause', () {
    var a = askedByPad({PadButton.left, PadButton.south}, PadAxes.zero);
    expect((a.x, a.z, a.bomb, a.pause), (-1, 0, true, false));
    a = askedByPad({PadButton.start}, const PadAxes(ly: 1));
    expect((a.z, a.pause), (-1, true));
    a = askedByKeys({
      LogicalKeyboardKey.keyS,
      LogicalKeyboardKey.space,
    }, android: false);
    expect((a.z, a.bomb), (1, true));
  });

  if (!haveExports) return;

  test('the touch controls fit every screen, laid out as a pad', () async {
    final t = await TouchControls.load(exported);
    for (final (size, ratio) in screens) {
      t.lay(size, ratio);
      for (final c in TouchControl.values) {
        final m = t.centreOf(c), r = t.radiusOf(c), why = '$size $c';
        final all = Offset.zero & size;
        expect(all.contains(m - Offset(r, r)), true, reason: why);
        expect(all.contains(m + Offset(r, r)), true, reason: why);
        expect(t.at(m), c, reason: why);
        for (final o in TouchControl.values) {
          if (o == c) continue;
          expect(
            (t.centreOf(o) - m).distance,
            greaterThan(r + t.radiusOf(o)),
            reason: '$why $o',
          );
        }
      }
      final [b, r, l, u] = [
        for (final c in const [
          TouchControl.bomb, TouchControl.right, //
          TouchControl.left, TouchControl.top,
        ])
          t.centreOf(c),
      ];
      expect(b.dy > r.dy && r.dy > u.dy && l.dx < b.dx && b.dx < r.dx, true);
    }
  });

  test('stick and button at once; a quick tap is not lost', () async {
    final t = await TouchControls.load(exported)
      ..lay(screens[0].$1, screens[0].$2);
    t
      ..down(1, t.centreOf(TouchControl.stick))
      ..move(1, t.centreOf(TouchControl.stick) + const Offset(100, 0))
      ..down(2, t.centreOf(TouchControl.bomb))
      ..up(2);
    var a = t.ask();
    expect((a.x, a.z, a.bomb), (1, 0, true));
    a = t.ask();
    expect((a.x, a.bomb), (1, false));
    t.up(1);
    expect(t.ask().any, false);
  });
}
