import 'dart:io' show Platform;

import 'package:app_shell/app_shell.dart' show runInBackground;
import 'package:room_kit/room_kit.dart' show RoomDesign, roomSamples;

/// The ready-made rooms, made once, away from the UI: laying out the big
/// outdoor ones takes seconds, and the picture stood still meanwhile.
class ReadyRooms {
  ReadyRooms._();

  /// Makes them (a top-level function: it is sent to the background).
  static List<RoomDesign> Function(int) make = _make;

  /// Whether they are made here and at once (tests).
  static bool inline = Platform.environment.containsKey('FLUTTER_TEST');

  /// The rooms once they are made; none until then.
  static List<RoomDesign> get now =>
      _made ?? (inline ? _keep(make(0)) : const []);
  static List<RoomDesign>? _made;
  static Future<List<RoomDesign>>? _work;

  static List<RoomDesign> _keep(List<RoomDesign> l) => _made = l;

  /// The rooms, as soon as they are made.
  static Future<List<RoomDesign>> load() {
    final made = _made;
    if (made != null) return Future.value(made);
    if (inline) return Future.value(_keep(make(0)));
    return _work ??= runInBackground(
      make,
      0,
    ).then(_keep).whenComplete(() => _work = null);
  }

  /// Forgets them (tests).
  static void forget() {
    _made = null;
    _work = null;
  }
}

List<RoomDesign> _make(int _) => roomSamples;
