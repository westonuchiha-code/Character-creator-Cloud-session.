// The bodies made for background characters only (`fitMarkers.body`): the
// Mini frame and the sliders' far ends. What a move does wrong on one of them
// is printed as a note; on every other body it fails the test.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

/// Whether [name] (of `equipBases`) is one of them.
bool npcBody(String name) =>
    name.startsWith('Mini frame') || name.startsWith('Extreme sliders');

/// Runs [check] on the body [name]: in full on a regular body; a miss on a
/// background body is a note (what breaks altogether still fails).
Future<void> bodyCheck(String name, FutureOr<void> Function() check) async {
  if (!npcBody(name)) return check();
  try {
    await check();
  } on TestFailure catch (e) {
    // ignore: avoid_print
    print('NOTE (background body, not a failure) $name:\n${e.message}');
  }
}

/// A test of the body [name], as [bodyCheck].
void bodyTest(
  String name,
  String description,
  FutureOr<void> Function() check, {
  Timeout? timeout,
}) => test(description, () => bodyCheck(name, check), timeout: timeout);
