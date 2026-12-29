/// Plays the sound library's exported effects.
library;

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

class Sounds {
  final _takes = <String, List<AudioSource>>{};
  final _going = <String, SoundHandle>{};
  final _random = math.Random();

  /// Loads them all; a device without sound plays silently.
  Future<void> load() async {
    const dir = 'assets/exports/sounds';
    try {
      final s = SoLoud.instance;
      if (!s.isInitialized) await s.init(bufferSize: 1024);
      final list = jsonDecode(await rootBundle.loadString('$dir/sounds.json'));
      for (final e in (list as List).cast<Map<String, Object?>>()) {
        _takes[e['name']! as String] = [
          for (final v in (e['variations']! as List).cast<Map>())
            await s.loadAsset('$dir/${(v['file'] as String).split('/').last}'),
        ];
      }
    } catch (_) {
      _takes.clear();
    }
  }

  void play(String name) {
    final t = _takes[name];
    if (t == null || t.isEmpty) return;
    try {
      final loops = name.endsWith('_loop');
      if (loops) hush(name);
      final h = SoLoud.instance.play(
        t[_random.nextInt(t.length)],
        looping: loops,
      );
      if (loops) _going[name] = h;
    } catch (_) {}
  }

  /// Ends a looping one, quickly faded.
  void hush(String name) {
    final h = _going.remove(name);
    if (h == null) return;
    try {
      const fade = Duration(milliseconds: 120);
      SoLoud.instance
        ..fadeVolume(h, 0, fade)
        ..scheduleStop(h, fade);
    } catch (_) {}
  }

  void dispose() {
    for (final a in _takes.values.expand((t) => t)) {
      SoLoud.instance.disposeSource(a).ignore();
    }
    _takes.clear();
  }
}
