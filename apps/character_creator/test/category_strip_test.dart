// The chosen category's name is whole on every screen, long ones too
// ("Taxi & patrol" was cut off on the small ones).
import 'dart:io';

import 'package:character_creator/src/cars/car_tabs.dart';
import 'package:character_creator/src/chrome.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final (screen, width, big) in [
    ('Retroid', 451.0, false),
    ('desktop', 1280.0, true),
  ]) {
    testWidgets('category names are whole: $screen', (tester) async {
      await tester.runAsync(() async {
        final font = FontLoader('Barlow');
        for (final w in ['600', '700']) {
          font.addFont(
            Future.value(
              ByteData.sublistView(
                File('assets/fonts/Barlow-$w.ttf').readAsBytesSync(),
              ),
            ),
          );
        }
        await font.load();
      });
      final tabs = [for (final c in carCategories) (c.icon, c.label)];
      for (final (i, (_, label)) in tabs.indexed) {
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: SizedBox(
                width: width,
                height: big ? 76 : 50,
                child: Material(
                  child: CategoryStrip(
                    tabs: tabs,
                    selected: i,
                    big: big,
                    onPick: (_) {},
                  ),
                ),
              ),
            ),
          ),
        );
        final name = tester.renderObject<RenderParagraph>(
          find.text(label.toUpperCase()),
        );
        expect(
          name.size.width,
          greaterThanOrEqualTo(name.getMaxIntrinsicWidth(double.infinity)),
          reason: label,
        );
      }
    });
  }
}
