import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show SizedBox;
import 'package:battle_test/main.dart';
import 'package:battle_test/src/look.dart';

void main() {
  testWidgets('the fight starts loading', (tester) async {
    final dir = Directory.systemTemp.createTempSync('battle_test_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    // (The pixel fonts first: loading them later relays the screen out.)
    await tester.runAsync(loadFonts);
    await tester.pump();
    await tester.pumpWidget(
      ShellApp(services: services, home: (_) => const HomePage()),
    );
    expect(find.text('Getting the fight ready'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
