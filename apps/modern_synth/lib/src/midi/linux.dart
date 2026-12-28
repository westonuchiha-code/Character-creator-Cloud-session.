import 'dart:async';
import 'dart:io';

import 'midi.dart';

/// The kernel's keyboards, /dev/snd/midi*, looked for now and then.
class LinuxMidi implements MidiSource {
  LinuxMidi({
    this.folder = '/dev/snd',
    this.cards = '/proc/asound',
    this.every = const Duration(seconds: 2),
  });

  final String folder, cards;
  final Duration every;
  static final _device = RegExp(r'^midiC(\d+)D\d+$');
  final _open = <String, StreamSubscription<List<int>>>{};
  final _names = <String, String>{};
  Timer? _look;

  @override
  void open(
    void Function(String id, List<int> bytes) bytes,
    void Function(Map<String, String> names) keyboards,
  ) {
    void look() {
      final here = <String, String>{};
      try {
        for (final f in Directory(folder).listSync()) {
          final m = _device.firstMatch(f.uri.pathSegments.last);
          if (m != null) here[f.path] = _name(m[1]!);
        }
      } on FileSystemException {
        // No sound devices at all.
      }
      var changed = false;
      for (final path in _open.keys.toList()) {
        if (here.containsKey(path)) continue;
        unawaited(_open.remove(path)!.cancel());
        _names.remove(path);
        changed = true;
      }
      for (final MapEntry(key: path, value: name) in here.entries) {
        if (_open.containsKey(path)) continue;
        _names[path] = name;
        changed = true;
        void gone() {
          // Kept in [_open], so that it isn't tried again until it is
          // plugged in again.
          if (_names.remove(path) != null) keyboards(Map.of(_names));
        }

        _open[path] = File(path).openRead().listen(
          (b) => bytes(path, b),
          onError: (Object _) => gone(),
          onDone: gone,
        );
      }
      if (changed) keyboards(Map.of(_names));
    }

    look();
    _look = Timer.periodic(every, (_) => look());
  }

  String _name(String card) {
    try {
      return File('$cards/card$card/id').readAsStringSync().trim();
    } on FileSystemException {
      return 'Keyboard';
    }
  }

  @override
  void close() {
    _look?.cancel();
    for (final s in _open.values) {
      unawaited(s.cancel());
    }
    _open.clear();
  }
}
