/// A design's objects by where they are, so whether one fits somewhere
/// (rules.dart) is asked only of those near it, however many there are.
library;

import 'dart:math' as math;

import 'catalogue.dart';
import 'design.dart';
import 'rules.dart' show crownCells, objectCells;

/// See the library comment. Objects come back in the order they were
/// added.
class ObjectIndex {
  ObjectIndex([Iterable<PlacedObject> objects = const []]) {
    objects.forEach(add);
  }

  /// [objects]' own (a list is never changed once a design has it).
  factory ObjectIndex.of(List<PlacedObject> objects) =>
      _of[objects] ??= ObjectIndex(objects);
  static final _of = Expando<ObjectIndex>('objects near');

  static const _square = 16;
  final _all = <PlacedObject>[];
  final _squares = <(int, int), List<int>>{};
  final _walls = <PlacedObject>[];

  /// All of them, as they were added.
  List<PlacedObject> get objects => _all;

  /// How many there are.
  int get length => _all.length;

  /// The things on walls.
  List<PlacedObject> get onWalls => _walls;

  void add(PlacedObject o) {
    final n = _all.length;
    _all.add(o);
    final t = roomObjectType(o.type);
    if (t == null) return;
    if (t.mount == RoomMount.wall) _walls.add(o);
    final (x0, z0, x1, z1) = _box([
      ...objectCells(o),
      ...crownCells(t, o.x, o.z, o.turn),
    ]);
    for (var j = z0 ~/ _square; j <= z1 ~/ _square; j++) {
      for (var i = x0 ~/ _square; i <= x1 ~/ _square; i++) {
        (_squares[(i, j)] ??= []).add(n);
      }
    }
  }

  static (int, int, int, int) _box(Iterable<(int, int)> cells) {
    var (x0, z0) = cells.first;
    var (x1, z1) = (x0, z0);
    for (final (x, z) in cells) {
      x0 = math.min(x0, x);
      z0 = math.min(z0, z);
      x1 = math.max(x1, x);
      z1 = math.max(z1, z);
    }
    return (x0, z0, x1, z1);
  }

  /// Every object standing in, or whose crown reaches over, the box
  /// round [cells], and some near it; without the one called [but].
  List<PlacedObject> near(Iterable<(int, int)> cells, {String? but}) {
    if (cells.isEmpty) return const [];
    final (x0, z0, x1, z1) = _box(cells);
    final found = <int>{};
    for (var j = z0 ~/ _square; j <= z1 ~/ _square; j++) {
      for (var i = x0 ~/ _square; i <= x1 ~/ _square; i++) {
        found.addAll(_squares[(i, j)] ?? const []);
      }
    }
    return [
      for (final k in found.toList()..sort())
        if (_all[k].id != but) _all[k],
    ];
  }
}
