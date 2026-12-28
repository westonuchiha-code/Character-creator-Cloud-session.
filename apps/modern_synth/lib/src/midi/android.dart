import 'dart:async';

import 'package:flutter/services.dart';

import 'midi.dart';

/// Android's own list of keyboards (MainActivity.kt sends it here).
class AndroidMidi implements MidiSource {
  static const channel = EventChannel('modern_synth/midi');
  StreamSubscription<Object?>? _in;

  @override
  void open(
    void Function(String id, List<int> bytes) bytes,
    void Function(Map<String, String> names) keyboards,
  ) {
    _in = channel.receiveBroadcastStream().listen((e) {
      switch (e) {
        case [final String id, final Uint8List sent]:
          bytes(id, sent);
        case final Map<Object?, Object?> names:
          keyboards(names.cast<String, String>());
      }
      // A device without any: the screen's keys are all there is.
    }, onError: (Object _) {});
  }

  @override
  void close() => unawaited(_in?.cancel());
}
