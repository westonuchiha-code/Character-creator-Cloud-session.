// The preview's own background worker. A fresh isolate for every change
// had to work out everything the bodies share (tables, faces, moves)
// again each time, which took far longer than the change itself; this one
// stays while the creator is open and keeps what it worked out.
import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'realistic_jobs.dart';

/// Builds preview files one after another in one isolate that stays
/// until [close].
class RealisticWorker {
  Future<SendPort>? _port;
  Isolate? _isolate;
  bool _closed = false;
  final _waiting = <int, Completer<Uint8List>>{};
  int _next = 0;

  /// [design]'s preview file ([realisticPreviewJob]).
  Future<Uint8List> preview(Map<String, Object?> design) async {
    if (_closed) throw StateError('closed');
    final port = await (_port ??= _start());
    if (_closed) throw StateError('closed');
    final id = _next++;
    final done = _waiting[id] = Completer<Uint8List>();
    port.send((id, design));
    return done.future;
  }

  Future<SendPort> _start() async {
    final inbox = ReceivePort();
    final ready = Completer<SendPort>();
    inbox.listen((message) {
      switch (message) {
        case final SendPort port:
          ready.complete(port);
        case (final int id, final TransferableTypedData file):
          _waiting.remove(id)?.complete(file.materialize().asUint8List());
        case (final int id, final String error):
          _waiting.remove(id)?.completeError(StateError(error));
        default:
          // The isolate ended (null) or died (an error and its trace):
          // the next change starts another.
          _port = null;
          inbox.close();
          _fail('The preview stopped: $message');
          if (!ready.isCompleted) ready.completeError(StateError('$message'));
      }
    });
    final isolate = await Isolate.spawn(
      _work,
      inbox.sendPort,
      onExit: inbox.sendPort,
      onError: inbox.sendPort,
    );
    if (_closed) {
      isolate.kill();
    } else {
      _isolate = isolate;
    }
    return ready.future;
  }

  void _fail(String why) {
    final all = _waiting.values.toList();
    _waiting.clear();
    for (final c in all) {
      c.completeError(StateError(why));
    }
  }

  /// Ends the worker (what it was still building is dropped).
  void close() {
    _closed = true;
    _isolate?.kill();
    _fail('closed');
  }
}

void _work(SendPort out) {
  final inbox = ReceivePort();
  out.send(inbox.sendPort);
  inbox.listen((message) {
    final (id, design) = message as (int, Map<String, Object?>);
    try {
      final glb = realisticPreviewJob(design);
      out.send((id, TransferableTypedData.fromList([glb])));
    } catch (e, st) {
      out.send((id, '$e\n$st'));
    }
  });
}
