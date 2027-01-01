/// A big area on a stage (the Room page's, walk mode's) without building
/// it whole: past [bigAreaSpan] metres a town takes minutes and more
/// memory than a phone has. Its tiles (96 m squares, as the files') are
/// built close to only round the place looked at, the rest as from far
/// off, nearest first; before a tile has either, the rough view stands
/// there (its land, roads and buildings as plain shapes), made at once
/// for the whole area. After a change only the tiles it reaches are built
/// again, the one looked at first; the old ones stay until then.
library;

import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart' show RoomCars, attachRoomCars;
import 'package:engine3d/engine3d.dart';
import 'package:flutter/foundation.dart' show FlutterError, FlutterErrorDetails;
import 'package:room_kit/room_kit.dart';

import '../graphics_safety.dart';
import 'room_builder.dart';

/// An outdoor area wider or deeper than this (metres) is shown by tiles.
const bigAreaSpan = 200.0;

/// Whether [d] is shown by tiles.
bool shownByTiles(RoomDesign d) =>
    d.outdoor && math.max(d.widthM, d.depthM) > bigAreaSpan;

/// One tile on show, and which change it was built after.
class _Tile {
  _Tile(this.view, this.cars, this.design, this.stamp);
  final RoomView view;
  final RoomCars? cars;

  /// What it was built from.
  final RoomDesign design;
  int stamp;
  Node get root => view.root;
  void dispose() {
    cars?.dispose();
    view.dispose();
  }
}

class BigAreaView {
  BigAreaView({required this.onChanged, this.close = 40, this.farToo = true})
    : _key = _keys++;
  static var _keys = 0;
  final int _key;

  /// Called when what is on show changed: the lights to put on the scene
  /// are [lights] now.
  final void Function() onChanged;

  /// Tiles nearer than this (metres) to the place looked at are built
  /// close to.
  final double close;

  /// Whether the far tiles are made (else only the rough view stands past
  /// the near ones: a walk in fog).
  final bool farToo;

  /// The far tiles are made nearest first, up to this many; past them the
  /// rough view stands.
  static final int farCount = Platform.isAndroid ? 36 : 120;

  /// This many of the nearest are built close to in the end (once those
  /// within [close] are there), and drawn so.
  static const nearCount = 4;

  /// The near tiles kept (one gone back to is there at once).
  static final int nearKept = Platform.isAndroid ? 5 : 8;

  /// From the camera, how far off a tile is still drawn close to.
  static const nearDrawn = 260.0;

  /// Everything, for the scene.
  final Node root = Node(name: 'bigArea');

  RoomDesign? _design;
  WorldGrid? _grid;
  var _stamps = <int>[];
  var _change = 0;

  /// The design whose changes the stamps count.
  RoomDesign? _counted;
  RoomView? _rough;

  /// What the rough view was made of.
  RoomDesign? _roughOf;
  final _roughTiles = <int, Node>{};

  /// Done when there is a rough view, or no more work toward one.
  var _firstRough = Completer<void>();
  void _roughDone() {
    if (!_firstRough.isCompleted) _firstRough.complete();
  }

  final _near = <int, _Tile>{}, _far = <int, _Tile>{};
  double _x = 0, _z = 0;
  Vector3? _eye;
  bool _disposed = false;
  Future<void>? _nearWork, _backWork;

  /// The lights of the tiles built close to.
  List<PointLight> get lights => [
    for (final t in _near.values) ...t.view.lights,
  ];

  /// The rough view (its sky too); null: nothing yet.
  RoomView? get base => _rough;

  /// The grid it is shown by (null: nothing yet).
  WorldGrid? get grid => _grid;

  /// The tiles on show close to and from far off, by their ids.
  Set<String> get nearTiles => {for (final i in _near.keys) _grid!.id(i)};
  Set<String> get farTiles => {for (final i in _far.keys) _grid!.id(i)};

  /// How many tiles were built close to (for the test).
  int nearBuilds = 0;

  /// Whether what is near is not the design as it is now yet.
  bool get busy =>
      _nearWork != null ||
      !identical(_counted, _design) ||
      _making.any((i) => _from(i, _x, _z) <= close);

  /// Done when the rough view is there (or nothing could be made).
  Future<void> get somethingShown async {
    if (_rough == null && _nearWork != null) await _firstRough.future;
  }

  /// Done when what is near is the design's as it is now.
  Future<void> get settled async {
    while (!_disposed && busy) {
      final work = _nearWork ?? _backWork;
      if (work == null) return;
      await work;
    }
  }

  /// The far tiles too.
  Future<void> get farSettled async {
    while (!_disposed && (_nearWork != null || _backWork != null)) {
      await (_nearWork ?? _backWork);
    }
  }

  /// Shows [d] from now on.
  void show(RoomDesign d) {
    if (d == _design) return;
    final was = _design;
    _design = d;
    if (was == null || !_fits(was)) {
      _clear();
      final g = _grid = WorldGrid(d.widthM, d.depthM, worldTileSize.toDouble());
      _stamps = List.filled(g.count, 0);
    } else {
      // (The tile looked at is built again at once: finding what else a
      // change to the land or a road reaches can take seconds.)
      _stamps[_grid!.tileAt(_x, _z)] = ++_change;
    }
    _pumpNear();
    _pumpBack();
  }

  /// The place looked at (the area's metres).
  void lookAt(double x, double z) {
    if ((x - _x).abs() + (z - _z).abs() < 0.5) return;
    _x = x;
    _z = z;
    if (_design == null) return;
    if (_nearWork == null && _nextNear() != null) _pumpNear();
    if (_backWork == null) _pumpBack();
  }

  /// How far tile [i]'s square is from ([x], [z]).
  double _from(int i, double x, double z) {
    final (x0, z0, x1, z1) = _grid!.box(i);
    final dx = math.max(0.0, math.max(x0 - x, x - x1));
    final dz = math.max(0.0, math.max(z0 - z, z - z1));
    return math.sqrt(dx * dx + dz * dz);
  }

  List<int> _byNearness() {
    final n = _stamps.length;
    final far = [for (var i = 0; i < n; i++) _from(i, _x, _z)];
    return List.generate(n, (i) => i)..sort((a, b) => far[a].compareTo(far[b]));
  }

  /// The next tile to build close to (null: all are as they should be).
  int? _nextNear() {
    int? best;
    var at = double.infinity;
    for (var i = 0; i < _stamps.length; i++) {
      if (_near[i]?.stamp == _stamps[i] || _making.contains(i)) continue;
      final f = _from(i, _x, _z);
      if (f <= close && f < at) {
        at = f;
        best = i;
      }
    }
    return best;
  }

  /// The next of the [nearCount] nearest to build close to.
  int? _nextNearToo() {
    if (!RoomBuilder.useWorker && !farOnThisThread) return null;
    for (final i in _byNearness().take(nearCount)) {
      if (_near[i]?.stamp != _stamps[i] && !_making.contains(i)) return i;
    }
    return null;
  }

  /// The next to make from far off. (Without a worker they would be
  /// built on the page's own thread: the rough view stands there.)
  int? _nextFar() {
    if (!farToo || (!RoomBuilder.useWorker && !farOnThisThread)) return null;
    for (final i in _byNearness().take(farCount)) {
      if (_far[i]?.stamp != _stamps[i] && !_making.contains(i)) return i;
    }
    return null;
  }

  /// Far tiles even with no worker to make them (the tests).
  static bool farOnThisThread = false;

  void _pumpNear() {
    _nearWork ??= _guard(_nearLoop()).whenComplete(() {
      _nearWork = null;
      _roughDone();
    });
  }

  void _pumpBack() {
    _backWork ??= _guard(_backLoop()).whenComplete(() => _backWork = null);
  }

  Future<void> _guard(Future<void> work) async {
    try {
      await work;
    } on Object catch (e, st) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: st));
    }
  }

  /// What is seen first: the rough view when there is none, then the
  /// tiles round the place looked at.
  Future<void> _nearLoop() async {
    final builder = RoomBuilder.instance;
    // (After the caller is done: what it does next counts too.)
    await Future<void>.value();
    RoomDesign? sent;
    while (!_disposed) {
      final d = _design!;
      if (!identical(d, sent)) {
        await builder.setWorld(_key, d);
        sent = d;
      } else if (_rough == null) {
        await _makeRough(builder, d);
      } else if (_nextNear() case final i?) {
        await _makeNear(builder, d, i);
      } else {
        return;
      }
    }
  }

  /// Behind it: what each change reaches, the rough view again, a few
  /// more tiles close to, the far tiles.
  Future<void> _backLoop() async {
    final builder = RoomBuilder.far;
    await Future<void>.value();
    RoomDesign? sent;
    while (!_disposed) {
      final d = _design!;
      if (!identical(d, sent)) {
        await builder.setWorld(_key, d);
        sent = d;
      } else if (!identical(d, _counted)) {
        final changed = await builder.worldChanges(_key, d);
        if (_disposed || !_fits(d)) continue;
        _count(d, changed);
        _pumpNear();
      } else if (_rough != null && !_sameRound(_roughOf!, d)) {
        await _makeRough(builder, d);
      } else if (_nearWork != null && _rough != null) {
        // (What is near has the machine to itself.)
        await _nearWork;
      } else if (_nextNearToo() case final i?) {
        await _makeNear(builder, d, i);
      } else if (_nextFar() case final i?) {
        await _makeFar(builder, d, i);
      } else {
        return;
      }
    }
  }

  /// Counts the change to [d]: [changed] tiles (null: all) are to be built
  /// again, but for those built from it already.
  void _count(RoomDesign d, Set<String>? changed) {
    final first = _counted == null;
    _counted = d;
    if (first) return;
    final next = ++_change, g = _grid!;
    for (var i = 0; i < _stamps.length; i++) {
      if (changed != null && !changed.contains(g.id(i))) continue;
      _stamps[i] = next;
      for (final t in [_near[i], _far[i]]) {
        if (t != null && identical(t.design, d)) t.stamp = next;
      }
    }
  }

  Future<void> _makeRough(RoomBuilder builder, RoomDesign d) async {
    final m = await builder.rough(_key, d);
    if (_disposed) return;
    final v = await GraphicsSafety.gpuWork(() => instantiateRoom(m));
    if (_disposed) {
      v.dispose();
      return;
    }
    if (!_fits(d)) {
      v.dispose();
      return;
    }
    final old = _rough;
    if (old != null) root.children.remove(old.root);
    _rough = v;
    _roughOf = d;
    _roughTiles.clear();
    final g = _grid!;
    for (var i = 0; i < _stamps.length; i++) {
      final n = v.root.children
          .where((n) => n.name == 'rough_${g.id(i)}')
          .firstOrNull;
      if (n != null) _roughTiles[i] = n;
    }
    root.children.insert(0, v.root);
    old?.dispose();
    _roughDone();
    _shown();
  }

  /// Whether the rough views of [a] and [b] are the same (their things
  /// are not in it).
  static bool _sameRound(RoomDesign a, RoomDesign b) =>
      identical(a, b) ||
      identical(a.land, b.land) &&
          a.time == b.time &&
          a.backdrop == b.backdrop &&
          a.style == b.style;

  /// Whether [d] is as wide and deep as what is shown now.
  bool _fits(RoomDesign d) =>
      _design!.widthM == d.widthM && _design!.depthM == d.depthM;

  /// The tiles being built close to (by the one builder or the other).
  final _making = <int>{};

  Future<void> _makeNear(RoomBuilder builder, RoomDesign d, int i) async {
    _making.add(i);
    try {
      await _makeNearNow(builder, d, i);
    } finally {
      _making.remove(i);
    }
    // (Changed again while the other builder had it.)
    if (!_disposed && _nearWork == null && _nextNear() != null) _pumpNear();
  }

  Future<void> _makeNearNow(RoomBuilder builder, RoomDesign d, int i) async {
    final stamp = _stamps[i];
    final m = await builder.tile(_key, d, i);
    if (_disposed) return;
    final v = await GraphicsSafety.gpuWork(() => instantiateRoom(m.near));
    final cars = await GraphicsSafety.gpuWork(() => attachRoomCars(v, d));
    final f = await GraphicsSafety.gpuWork(() => instantiateRoom(m.far));
    final near = _Tile(v, cars, d, stamp), far = _Tile(f, null, d, stamp);
    if (_disposed || !_fits(d)) {
      near.dispose();
      far.dispose();
      return;
    }
    nearBuilds++;
    _put(_near, i, near);
    _put(_far, i, far);
    // (The farthest let go.)
    final kept = _near.keys.toList()
      ..sort((a, b) => _from(a, _x, _z).compareTo(_from(b, _x, _z)));
    for (final k in kept.skip(nearKept)) {
      if (_from(k, _x, _z) > close) _take(_near, k);
    }
    _shown();
  }

  Future<void> _makeFar(RoomBuilder builder, RoomDesign d, int i) async {
    final stamp = _stamps[i];
    final m = await builder.farTile(_key, d, i);
    if (_disposed) return;
    final v = await GraphicsSafety.gpuWork(() => instantiateRoom(m));
    if (_disposed || !_fits(d)) {
      v.dispose();
      return;
    }
    _put(_far, i, _Tile(v, null, d, stamp));
    onFar?.call();
  }

  /// Called when a far tile came (the picture's cache).
  void Function()? onFar;

  void _put(Map<int, _Tile> to, int i, _Tile t) {
    _take(to, i);
    to[i] = t;
    root.children.add(t.root);
    if (_eye case final e?) _see(e);
  }

  void _take(Map<int, _Tile> from, int i) {
    final t = from.remove(i);
    if (t == null) return;
    root.children.remove(t.root);
    t.dispose();
  }

  void _shown() {
    if (_eye case final e?) _see(e);
    onChanged();
  }

  /// Which version of each tile a camera at [eye] sees.
  void _see(Vector3 eye) {
    _eye = eye;
    // (Of those built close to, the nearest to the place looked at.)
    final drawn =
        (_near.keys.toList()
              ..sort((a, b) => _from(a, _x, _z).compareTo(_from(b, _x, _z))))
            .take(nearCount)
            .toSet();
    for (var i = 0; i < _stamps.length; i++) {
      final near = _near[i], far = _far[i];
      final d = _from(i, eye.x, eye.z);
      final close =
          near != null &&
          (far == null ||
              drawn.contains(i) &&
                  d * d + eye.y * eye.y < nearDrawn * nearDrawn);
      near?.root.visible = close;
      far?.root.visible = !close;
      _roughTiles[i]?.visible = near == null && far == null;
    }
  }

  /// Before each picture from [eye]: the sky round it, and what is far
  /// from it as from far off.
  void ready(Vector3 eye, double drawDistance) {
    _rough?.skyAt(eye, drawDistance);
    _see(eye.clone());
  }

  // ---------------------------------------- as a room on show ([RoomView])

  void animateRides(double t) {
    for (final n in _near.values) {
      if (n.root.visible) n.view.animateRides(t);
    }
  }

  /// The moving platforms, as [RoomView] has them.
  void animatePlatforms(double t, {bool riders = false}) {
    for (final n in _near.values) {
      n.view.animatePlatforms(t, riders: riders);
    }
  }

  void showPlatforms(Iterable<WalkPlatform> platforms) {
    for (final n in _near.values) {
      n.view.showPlatforms(platforms);
    }
  }

  void restPlatforms() {
    for (final n in _near.values) {
      n.view.restPlatforms();
    }
  }

  bool _any(bool Function(RoomView v) does) {
    var any = false;
    for (final t in _near.values) {
      if (does(t.view)) any = true;
    }
    return any;
  }

  bool setLight(String id, bool on) => _any((v) => v.setLight(id, on));
  bool setState(String id, String? value) => _any((v) => v.setState(id, value));
  bool setOpen(String id, double k) => _any((v) => v.setOpen(id, k));
  bool setDoor(String id, double k) => _any((v) => v.setDoor(id, k));

  void _clear() {
    for (final i in [..._near.keys]) {
      _take(_near, i);
    }
    for (final i in [..._far.keys]) {
      _take(_far, i);
    }
    if (_rough case final v?) {
      root.children.remove(v.root);
      v.dispose();
    }
    _rough = null;
    _roughTiles.clear();
    _roughOf = null;
    _roughDone();
    _firstRough = Completer();
    _counted = null;
  }

  void dispose() {
    _disposed = true;
    _clear();
    RoomBuilder.instance.dropWorld(_key);
    RoomBuilder.far.dropWorld(_key);
  }
}
