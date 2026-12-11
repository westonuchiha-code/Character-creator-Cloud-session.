import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Types [text] into the open name box and finishes it ([ask] false:
/// just lets the save in progress finish), letting the real file
/// writes catch up.
Future<void> answerName(
  WidgetTester tester,
  String text, {
  bool ask = true,
}) async {
  if (ask) {
    await tester.enterText(find.byKey(const Key('askText')), text);
    await tester.testTextInput.receiveAction(TextInputAction.done);
  }
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump(const Duration(milliseconds: 40));
  }
}

/// Lets a save finish: [done] true, or 25 rounds at least.
Future<void> settleSave(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 100 && (!done() || i < 25); i++) {
    await answerName(tester, '', ask: false);
  }
}
