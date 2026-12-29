// A real keyboard plugged in: what it sends, read and played.
import 'dart:io';

import '../controller.dart';
import 'android.dart';
import 'linux.dart';
import 'windows.dart';

/// Puts the bytes one keyboard sends together into messages.
class MidiReader {
  MidiReader(this.onMessage);

  /// The kind and channel (as sent), and the message's one or two values.
  final void Function(int status, int a, int b) onMessage;

  int _status = 0, _first = -1;

  void add(List<int> bytes) {
    for (final b in bytes) {
      // The clock and its like may come in the middle of anything.
      if (b >= 0xf8) continue;
      if (b >= 0x80) {
        // What is for one make of keyboard only (from 0xf0) is skipped.
        _status = b < 0xf0 ? b : 0;
        _first = -1;
        continue;
      }
      if (_status == 0) continue;
      final kind = _status & 0xf0;
      if (kind == 0xc0 || kind == 0xd0) {
        onMessage(_status, b, 0);
      } else if (_first < 0) {
        _first = b;
      } else {
        // The same kind may follow without being named again.
        final a = _first;
        _first = -1;
        onMessage(_status, a, b);
      }
    }
  }
}

/// One keyboard's hands on the instrument.
class MidiHands {
  MidiHands(this.c);

  final SynthController c;
  late final reader = MidiReader(_message);

  /// The keys down, and the channel each was sent on.
  final _down = <int, int>{};

  void _message(int status, int a, int b) {
    final channel = status & 15;
    switch (status & 0xf0) {
      case 0x90 when b > 0:
        _down[a] = channel;
        c.press(a, b / 127);
      case 0x80 || 0x90:
        if (_down.remove(a) != null) c.release(a);
      case 0xe0:
        final v = (a | b << 7) - 8192;
        c.setBend(v < 0 ? v / 8192 : v / 8191);
      case 0xa0:
        if (_down.containsKey(a)) c.slide(a, b / 127);
      case 0xd0:
        for (final k in _down.entries) {
          if (k.value == channel) c.slide(k.key, a / 127);
        }
      case 0xb0:
        switch (a) {
          case 1:
            c.setWheel(b / 127);
          case 64:
            c.setPedal(b >= 64);
          case 120 || 123:
            letGo();
        }
    }
  }

  /// It was unplugged: nothing may hang on.
  void letGo() {
    final all = _down.keys.toList();
    _down.clear();
    all.forEach(c.release);
    c.setPedal(false);
  }
}

/// Where keyboards are plugged in.
abstract class MidiSource {
  /// Calls [bytes] with what each keyboard sends, and [keyboards] with the
  /// names of those there whenever that changes. Each has its own id.
  void open(
    void Function(String id, List<int> bytes) bytes,
    void Function(Map<String, String> names) keyboards,
  );
  void close();

  static MidiSource? here() => switch (Platform.operatingSystem) {
    'android' => AndroidMidi(),
    'windows' => WindowsMidi(),
    'linux' => LinuxMidi(),
    _ => null,
  };
}

/// Plays [c] with every keyboard there is.
class MidiKeyboards {
  MidiKeyboards(this.c, this.source) {
    source.open((id, bytes) => _hands[id]?.reader.add(bytes), (names) {
      for (final id in _hands.keys.toList()) {
        if (!names.containsKey(id)) _hands.remove(id)!.letGo();
      }
      for (final id in names.keys) {
        _hands[id] ??= MidiHands(c);
      }
      c.setKeyboards(names.values.toList());
    });
  }

  final SynthController c;
  final MidiSource source;
  final _hands = <String, MidiHands>{};

  void dispose() => source.close();
}
