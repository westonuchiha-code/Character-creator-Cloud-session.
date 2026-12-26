// The names under the pictures of an option grid are read whole: two
// things ("Handheld game, carded", "Handheld game on a stand") never both
// end as "Handheld game...".
import 'dart:io';

import 'package:character_creator/src/row_panel.dart';
import 'package:character_creator/src/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  setUpAll(() async {
    final l = FontLoader('Barlow');
    for (final f in const ['Barlow-600.ttf', 'Barlow-700.ttf']) {
      final b = File('assets/fonts/$f').readAsBytesSync();
      l.addFont(Future.value(ByteData.sublistView(b)));
    }
    await l.load();
  });

  testWidgets('every thing\'s name fits its card', (tester) async {
    late BuildContext at;
    await tester.pumpWidget(
      MaterialApp(
        theme: Cc.theme(),
        home: Material(
          child: Builder(
            builder: (c) {
              at = c;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    final names = {for (final t in roomObjects) t.label};
    expect(names.length, greaterThan(500));
    // (The narrowest card, the phone's; and a big one.)
    for (final (room, small, height) in const [
      (72.0, true, 32.0),
      (104.0, false, 40.0),
    ]) {
      final cut = <String>[];
      for (final name in names) {
        final (points, lines) = cardNameSize(at, name, room, small);
        final p = TextPainter(
          textDirection: TextDirection.ltr,
          maxLines: lines,
          text: TextSpan(
            text: name,
            style: Cc.label(points).copyWith(height: cardNameSpacing(lines)),
          ),
        )..layout(maxWidth: room);
        if (p.didExceedMaxLines || p.height > height) cut.add(name);
        p.dispose();
      }
      expect(cut, isEmpty, reason: 'in $room');
    }
  });
}
