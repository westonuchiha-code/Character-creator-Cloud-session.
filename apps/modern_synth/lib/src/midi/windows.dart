import 'dart:async';
import 'dart:ffi';

import 'package:ffi/ffi.dart';

import 'midi.dart';

typedef _Heard = Void Function(IntPtr, Uint32, IntPtr, IntPtr, IntPtr);

/// MIDIINCAPSW.
final class _Caps extends Struct {
  @Uint16()
  external int maker;
  @Uint16()
  external int product;
  @Uint32()
  external int driver;
  @Array(32)
  external Array<Uint16> name;
  @Uint32()
  external int support;
}

/// Windows' keyboards (winmm), looked for now and then.
class WindowsMidi implements MidiSource {
  static const _data = 0x3c3, _byFunction = 0x30000;

  final _handles = <int>[];
  var _names = <String, String>{};
  bool _looked = false;
  Timer? _look;
  NativeCallable<_Heard>? _heard;

  late final _lib = DynamicLibrary.open('winmm.dll');
  late final _count = _lib.lookupFunction<Uint32 Function(), int Function()>(
    'midiInGetNumDevs',
  );
  late final _caps = _lib
      .lookupFunction<
        Uint32 Function(IntPtr, Pointer<_Caps>, Uint32),
        int Function(int, Pointer<_Caps>, int)
      >('midiInGetDevCapsW');
  late final _openIn = _lib
      .lookupFunction<
        Uint32 Function(
          Pointer<IntPtr>,
          Uint32,
          Pointer<NativeFunction<_Heard>>,
          IntPtr,
          Uint32,
        ),
        int Function(
          Pointer<IntPtr>,
          int,
          Pointer<NativeFunction<_Heard>>,
          int,
          int,
        )
      >('midiInOpen');
  late final _start = _on('midiInStart');
  late final _reset = _on('midiInReset');
  late final _closeIn = _on('midiInClose');

  int Function(int) _on(String name) =>
      _lib.lookupFunction<Uint32 Function(IntPtr), int Function(int)>(name);

  @override
  void open(
    void Function(String id, List<int> bytes) bytes,
    void Function(Map<String, String> names) keyboards,
  ) {
    _heard = NativeCallable<_Heard>.listener((
      int handle,
      int message,
      int id,
      int data,
      int time,
    ) {
      if (message != _data) return;
      final status = data & 0xff, kind = status & 0xf0;
      if (status >= 0xf0) return;
      bytes('$id', [
        status,
        data >> 8 & 0x7f,
        if (kind != 0xc0 && kind != 0xd0) data >> 16 & 0x7f,
      ]);
    })..keepIsolateAlive = false;

    void look() {
      final here = _list();
      if (_looked && _same(here, _names)) return;
      _looked = true;
      _shut();
      // One that another program has taken doesn't open.
      _names = {
        for (final MapEntry(:key, :value) in here.entries)
          if (_listen(int.parse(key))) key: value,
      };
      keyboards(Map.of(_names));
      _names = here;
    }

    look();
    _look = Timer.periodic(const Duration(seconds: 2), (_) => look());
  }

  static bool _same(Map<String, String> a, Map<String, String> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

  Map<String, String> _list() {
    final p = calloc<_Caps>();
    try {
      return {
        for (var i = 0; i < _count(); i++)
          if (_caps(i, p, sizeOf<_Caps>()) == 0)
            '$i': String.fromCharCodes([
              for (var k = 0; k < 32 && p.ref.name[k] != 0; k++) p.ref.name[k],
            ]),
      };
    } finally {
      calloc.free(p);
    }
  }

  bool _listen(int i) {
    final p = calloc<IntPtr>();
    try {
      if (_openIn(p, i, _heard!.nativeFunction, i, _byFunction) != 0) {
        return false;
      }
      _handles.add(p.value);
      return _start(p.value) == 0;
    } finally {
      calloc.free(p);
    }
  }

  void _shut() {
    for (final h in _handles) {
      _reset(h);
      _closeIn(h);
    }
    _handles.clear();
  }

  @override
  void close() {
    _look?.cancel();
    _shut();
    _heard?.close();
  }
}
