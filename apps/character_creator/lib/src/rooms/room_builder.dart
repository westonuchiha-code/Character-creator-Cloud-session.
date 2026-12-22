/// Builds rooms off the UI thread: one worker isolate that stays up, so
/// its caches (the terrain's baked chunks, the grounds' varied sheets)
/// carry from one build to the next. A terrain brush dab then costs the
/// worker only the chunks it changed, and the UI thread only uploads the
/// pictures (instantiateRoom).
///
/// A fresh isolate a build (runInBackground) would start every build
/// cold: about a second for a big terrain against tens of milliseconds
/// warm, so the worker is kept. Its entry point is top-level, and only
/// the design goes in and the built model comes back.
library;

import 'dart:async';
import 'dart:io' show Platform;
import 'dart:isolate';

import 'package:room_kit/room_kit.dart';

/// The room builder's worker (see the library comment).
class RoomBuilder {
  RoomBuilder._();

  /// The one worker every Room Creator stage shares.
  static final instance = RoomBuilder._();

  /// False: build on the calling thread (the fallback if the worker
  /// cannot start; and under `flutter test`, whose pumped frames do not
  /// wait for another isolate: test/room_builder_test.dart turns it on).
  static bool useWorker = !Platform.environment.containsKey('FLUTTER_TEST');

  /// How many builds the worker has sent back (for the test).
  int workerBuilds = 0;

  SendPort? _to;
  Future<SendPort>? _starting;
  final _waiting = <int, Completer<RoomModel>>{};
  var _next = 0;

  /// [d] built (buildRoomModel), in the worker when it can be.
  Future<RoomModel> build(RoomDesign d) async {
    if (!useWorker) return buildRoomModel(d);
    final SendPort to;
    try {
      to = _to ?? await (_starting ??= _start());
    } on Object {
      useWorker = false;
      return buildRoomModel(d);
    }
    final id = _next++;
    final done = _waiting[id] = Completer<RoomModel>();
    to.send((id, d));
    try {
      return await done.future;
    } on Object {
      // (Something in it would not cross: built here instead.)
      return buildRoomModel(d);
    }
  }

  Future<SendPort> _start() async {
    final from = ReceivePort();
    final ready = Completer<SendPort>();
    from.listen((m) {
      switch (m) {
        case SendPort p:
          ready.complete(p);
        case (int id, RoomModel model):
          workerBuilds++;
          _waiting.remove(id)?.complete(model);
        case (int id, String error):
          _waiting.remove(id)?.completeError(StateError(error));
      }
    });
    await Isolate.spawn(
      roomBuilderMain,
      from.sendPort,
      debugName: 'room builder',
    );
    return _to = await ready.future;
  }
}

/// The worker: builds each design it is sent and sends the model back.
void roomBuilderMain(SendPort back) {
  final inbox = ReceivePort();
  back.send(inbox.sendPort);
  inbox.listen((m) {
    final (int id, RoomDesign d) = m as (int, RoomDesign);
    try {
      back.send((id, buildRoomModel(d)));
    } on Object catch (e, st) {
      back.send((id, '$e\n$st'));
    }
  });
}
