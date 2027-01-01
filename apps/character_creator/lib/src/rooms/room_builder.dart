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
import 'dart:typed_data';

import 'package:item_kit/item_kit.dart' show ItemModel;
import 'package:room_kit/room_kit.dart';

/// The room builder's worker (see the library comment).
class RoomBuilder {
  RoomBuilder._(this._name);
  final String _name;

  /// The one worker every Room Creator stage shares.
  static final instance = RoomBuilder._('room builder');

  /// A second one for a big area's far tiles, so what is near never waits
  /// for them (a phone has the one).
  static final far = Platform.isAndroid
      ? instance
      : RoomBuilder._('far tiles builder');

  /// False: build on the calling thread (the fallback if the worker
  /// cannot start; and under `flutter test`, whose pumped frames do not
  /// wait for another isolate: test/room_builder_test.dart turns it on).
  static bool useWorker = !Platform.environment.containsKey('FLUTTER_TEST');

  /// How many builds the worker has sent back (for the test).
  int workerBuilds = 0;

  SendPort? _to;
  Future<SendPort>? _starting;
  final _waiting = <int, Completer<Object?>>{};
  var _next = 0;

  /// [d] built (buildRoomModel), in the worker when it can be.
  Future<RoomModel> build(RoomDesign d) =>
      _ask<RoomModel>((_Ask.whole, d), () => buildRoomModel(d));

  // ------------------------------------------------ a big area, by tiles

  // (The areas held here, when there is no worker.)
  final _here = <int, _Area>{};

  /// Makes [d] the big area [key] builds tiles of from now on.
  Future<void> setWorld(int key, RoomDesign d) =>
      _ask<void>((_Ask.world, key, d), () => _setWorld(_here, key, d));

  /// The tiles of area [key] that are not what they were in the design it
  /// had when this was last asked (null: every one, or there was none).
  Future<Set<String>?> worldChanges(int key, RoomDesign d) =>
      _ask<Set<String>?>((_Ask.changes, key), () {
        _setWorld(_here, key, d);
        return _changes(_here[key]!);
      });

  /// The whole of area [key] roughly ([WorldTiles.rough]).
  Future<RoomModel> rough(int key, RoomDesign d) => _model(key, d, null);

  /// Tile [i] of area [key], close to and from far off.
  Future<({RoomModel near, RoomModel far})> tile(
    int key,
    RoomDesign d,
    int i,
  ) async {
    final (near, far) = await _ask<(_Built, _Built)>((_Ask.tile, key, i), () {
      final t = _setWorld(_here, key, d).tile(i);
      return (_builtOf(t.near), _builtOf(t.far));
    });
    return (near: _modelOf(d, near), far: _modelOf(d, far));
  }

  /// Tile [i] of area [key] from far off only.
  Future<RoomModel> farTile(int key, RoomDesign d, int i) => _model(key, d, i);

  Future<RoomModel> _model(int key, RoomDesign d, int? i) async => _modelOf(
    d,
    await _ask<_Built>((i == null ? _Ask.rough : _Ask.far, key, i ?? 0), () {
      final w = _setWorld(_here, key, d);
      return _builtOf(i == null ? w.rough() : w.far(i));
    }),
  );

  /// Lets area [key] go.
  void dropWorld(int key) {
    _here.remove(key);
    _to?.send((-1, (_Ask.drop, key)));
  }

  /// [ask] of the worker, or [here] when there is none or it could not.
  Future<T> _ask<T>(Object ask, T Function() here) async {
    if (!useWorker) return here();
    final SendPort to;
    try {
      to = _to ?? await (_starting ??= _start());
    } on Object {
      useWorker = false;
      return here();
    }
    final id = _next++;
    final done = _waiting[id] = Completer<Object?>();
    to.send((id, ask));
    try {
      return await done.future as T;
    } on Object {
      // (Something in it would not cross: built here instead.)
      return here();
    }
  }

  Future<SendPort> _start() async {
    final from = ReceivePort();
    final ready = Completer<SendPort>();
    from.listen((m) {
      switch (m) {
        case SendPort p:
          ready.complete(p);
        case (int id, _Failed error):
          _waiting.remove(id)?.completeError(StateError(error.what));
        case (int id, final Object? built):
          workerBuilds++;
          _waiting.remove(id)?.complete(built);
      }
    });
    await Isolate.spawn(roomBuilderMain, from.sendPort, debugName: _name);
    return _to = await ready.future;
  }
}

enum _Ask { whole, world, changes, rough, tile, far, drop }

class _Failed {
  const _Failed(this.what);
  final String what;
}

/// A model without its design: a big area's is many megabytes, and the
/// page has it already.
typedef _Built = (
  RoomPart root,
  Map<String, (RoomFinish, Uint32List)> textures,
  List<RoomLight> lights,
  Map<String, ItemModel> items,
);
_Built _builtOf(RoomModel m) => (m.root, m.textures, m.lights, m.items);
RoomModel _modelOf(RoomDesign d, _Built b) =>
    RoomModel(d, b.$1, b.$2, b.$3, items: b.$4);

/// A big area held by a builder: its tiles' maker, and the design its
/// changes were last looked for in.
class _Area {
  _Area(this.given) : tiles = WorldTiles(given);
  RoomDesign given;
  WorldTiles tiles;
  RoomDesign? looked;
}

WorldTiles _setWorld(Map<int, _Area> areas, int key, RoomDesign d) {
  final a = areas[key] ??= _Area(d);
  if (!identical(a.given, d)) {
    a.given = d;
    // (On the land it had, where that is the same: what is worked out for
    // it is kept.)
    a.tiles = WorldTiles(d.keptFrom(a.tiles.design));
  }
  return a.tiles;
}

Set<String>? _changes(_Area a) {
  final was = a.looked, now = a.looked = a.tiles.design;
  // (The land looked at less often than for the files: this is only to
  // look at, and quick.)
  return was == null ? null : worldTilesChanged(was, now, landStep: 8);
}

/// The worker: answers each thing asked of it, in order.
void roomBuilderMain(SendPort back) {
  final inbox = ReceivePort();
  back.send(inbox.sendPort);
  final areas = <int, _Area>{};
  WorldTiles of(int key) => areas[key]!.tiles;
  inbox.listen((m) {
    final (int id, Object ask) = m as (int, Object);
    try {
      back.send((
        id,
        switch (ask) {
          (_Ask.whole, final RoomDesign d) => buildRoomModel(d),
          (_Ask.world, final int key, final RoomDesign d) => () {
            _setWorld(areas, key, d);
          }(),
          (_Ask.changes, final int key) => _changes(areas[key]!),
          (_Ask.rough, final int key, int _) => _builtOf(of(key).rough()),
          (_Ask.tile, final int key, final int i) => () {
            final t = of(key).tile(i);
            return (_builtOf(t.near), _builtOf(t.far));
          }(),
          (_Ask.far, final int key, final int i) => _builtOf(of(key).far(i)),
          (_Ask.drop, final int key) => () {
            areas.remove(key);
          }(),
          _ => throw StateError('asked of the room builder: $ask'),
        },
      ));
    } on Object catch (e, st) {
      back.send((id, _Failed('$e\n$st')));
    }
  });
}
