import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:creature_collector/main.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

void main() {
  testWidgets('starts and loads without a fault', (tester) async {
    final dir = Directory.systemTemp.createTempSync('creature_collector_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => const PlayPage(file: exported, android: false),
      ),
    );
    final page = tester.state<PlayPageState>(find.byType(PlayPage));
    for (var i = 0; i < 900 && page.session == null; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
    expect(tester.takeException(), isNull);
    expect(find.textContaining('rror'), findsNothing);
    expect(page.session, isNotNull);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  }, skip: !haveExports);
}
