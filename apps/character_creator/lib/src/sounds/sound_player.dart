import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_soloud/flutter_soloud.dart';

/// Plays one WAV file at a time for the Sound effects page (tests put
/// their own in its place).
class SoundPlayer {
  AudioSource? _source;
  int _count = 0;

  /// Plays [wav] in place of what was playing ([loop]: round and round
  /// until stopped). Throws if sound cannot start on this device.
  Future<void> play(Uint8List wav, {bool loop = false}) async {
    final s = SoLoud.instance;
    final mine = ++_count;
    if (!s.isInitialized) await s.init(bufferSize: 2048);
    final source = await s.loadMem('sound effect $mine.wav', wav);
    if (mine != _count) {
      // (Another was asked for, or it was stopped, meanwhile.)
      await s.disposeSource(source);
      return;
    }
    final old = _source;
    _source = source;
    if (old != null) await s.disposeSource(old);
    if (mine == _count) s.play(source, looping: loop);
  }

  void stop() {
    _count++;
    final old = _source;
    _source = null;
    if (old == null) return;
    try {
      unawaited(SoLoud.instance.disposeSource(old).catchError((Object _) {}));
    } catch (_) {}
  }
}
