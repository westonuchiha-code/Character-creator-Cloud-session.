/// The background workers a world's files are read and made ready in:
/// a few isolates that live as long as the world is open. Each has the
/// map file itself, so a job is a few words ([TileRequest]) and starting
/// one costs the UI thread nothing to speak of (a new isolate a job,
/// with the tile's roads copied to it each time, took milliseconds).
/// What a worker sends back is copied on its own thread.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import '../../exports/world_files.dart';
import '../../exports/world_source.dart';
import 'tile_prepare.dart';

typedef _Init = (SendPort port, WorldSource source, String mapFile);

/// A worker's main: answers each `(id, what, payload)` with
/// `(id, result, error)`.
Future<void> _worker(_Init init) async {
  final (port, source, mapFile) = init;
  final inbox = ReceivePort();
  WorldMap? map;
  Object? failed;
  try {
    map = WorldMap.parse(
      utf8.decode(await source.read(mapFile)),
      file: mapFile,
    );
  } on Object catch (e) {
    failed = e;
  }
  port.send(inbox.sendPort);
  await for (final message in inbox) {
    if (message == null) break;
    final (id, what, payload) = message as (int, int, Object?);
    try {
      if (map == null) throw failed!;
      final Object result = switch (what) {
        0 => await prepareTile(
          tileJobFor(map, source, payload! as TileRequest),
        ),
        1 => await prepareTimeTable((
          source: source,
          file: (payload! as (String, ColourLayout)).$1,
          layout: (payload as (String, ColourLayout)).$2,
        )),
        _ => await readWorldFiles((source, payload! as List<String>)),
      };
      port.send((id, result, null));
    } on Object catch (e) {
      port.send((id, null, e is FormatException ? e.message : '$e'));
    }
  }
  inbox.close();
}

class _Worker {
  _Worker(this.isolate, this.results);
  final Isolate isolate;
  final ReceivePort results;
  late final SendPort port;
  int busy = 0;
}

class TileWorkers {
  TileWorkers._(this._workers);

  /// Starts [count] workers on the world whose map file is [mapFile] in
  /// [source].
  static Future<TileWorkers> start(
    WorldSource source,
    String mapFile, {
    int count = 3,
  }) async {
    final pool = TileWorkers._([]);
    await Future.wait([
      for (var i = 0; i < count; i++)
        () async {
          final results = ReceivePort();
          final isolate = await Isolate.spawn(_worker, (
            results.sendPort,
            source,
            mapFile,
          ), debugName: 'world worker $i');
          final w = _Worker(isolate, results);
          final ready = Completer<void>();
          results.listen((message) {
            if (message is SendPort) {
              w.port = message;
              ready.complete();
              return;
            }
            final (id, result, error) = message as (int, Object?, String?);
            w.busy--;
            final waiting = pool._waiting.remove(id);
            if (waiting == null) return;
            if (error != null) {
              waiting.completeError(FormatException(error));
            } else {
              waiting.complete(result);
            }
          });
          await ready.future;
          pool._workers.add(w);
        }(),
    ]);
    return pool;
  }

  final List<_Worker> _workers;
  final _waiting = <int, Completer<Object?>>{};
  int _next = 0;
  bool _closed = false;

  int get count => _workers.length;

  Future<T> _ask<T>(int what, Object payload, {bool last = false}) {
    if (_closed) return Future.error(StateError('the world was left'));
    // (The least busy; [last]: small jobs go to the last worker, which
    // tiles use only when the others are busy.)
    var w = last ? _workers.last : _workers.first;
    if (!last) {
      for (final o in _workers) {
        if (o.busy < w.busy) w = o;
      }
    }
    final id = _next++;
    final c = Completer<Object?>();
    _waiting[id] = c;
    w.busy++;
    w.port.send((id, what, payload));
    return c.future.then((r) => r as T);
  }

  /// A tile, its far version, the sky or the backdrop made ready.
  Future<PreparedTile> tile(TileRequest request) => _ask(0, request);

  /// Another time's colours for a file already loaded
  /// ([prepareTimeTable]).
  Future<List<(int, Uint32List)>> table(String file, ColourLayout layout) =>
      _ask(1, (file, layout), last: true);

  /// The bytes of [files].
  Future<List<Uint8List>> files(List<String> files) =>
      _ask(2, files, last: true);

  /// Stops the workers (what they were doing is dropped).
  void close() {
    _closed = true;
    for (final w in _workers) {
      w.port.send(null);
      w.results.close();
      w.isolate.kill(priority: Isolate.beforeNextEvent);
    }
    for (final c in _waiting.values) {
      c.completeError(StateError('the world was left'));
    }
    _waiting.clear();
  }
}
