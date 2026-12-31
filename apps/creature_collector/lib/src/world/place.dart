/// A place read from the Room Creator's file, nothing drawn: what is solid,
/// what stands in it and its doors. Pure Dart.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../exports/glb.dart';
import 'solids.dart';

/// Something in a place: the Room Creator's name for it, where it stands
/// and what room it takes on the floor.
class Thing {
  Thing(
    this.name,
    this.type,
    this.x0,
    this.z0,
    this.x1,
    this.z1,
    this.foot,
    this.top,
  );

  /// The room's own name for it, and the Room Creator's for its kind.
  final String name, type;
  final double x0, z0, x1, z1, foot, top;

  double get x => (x0 + x1) / 2;
  double get z => (z0 + z1) / 2;

  /// How far ([px], [pz]) is from it.
  double from(double px, double pz) {
    final dx = math.max(0.0, math.max(x0 - px, px - x1));
    final dz = math.max(0.0, math.max(z0 - pz, pz - z1));
    return math.sqrt(dx * dx + dz * dz);
  }
}

/// A spot the room is marked with: where one stands, the way one faces.
class Spot {
  Spot(this.name, this.x, this.y, this.z, this.dx, this.dz, this.to);
  final String name;
  final double x, y, z, dx, dz;

  /// The room a way out leads to, by its name (null: no way out).
  final String? to;

  double get facing => math.atan2(dx, dz);

  /// Whether someone at ([px], [py], [pz]) is on the way out here.
  bool holds(double px, double py, double pz) {
    final x1 = px - x, z1 = pz - z;
    final on = x1 * dx + z1 * dz, beside = (x1 * dz - z1 * dx).abs();
    return on > -0.3 && on < 1 && beside < 0.75 && (py - y).abs() < 1;
  }
}

class Place {
  Place._(this.id, this.solids, this.things, this.spots, this.extras);

  factory Place.read(String id, Uint8List bytes) {
    final glb = GlbFile.parse(bytes);
    final solids = Solids();
    final things = <Thing>[];
    final spots = <Spot>[];
    void walk(int node, List<double>? box) {
      final name = glb.nameOf(node), e = glb.extrasOf(node);
      if (glb.hidden(node) || e['sky'] != null) return;
      // (A cut-away wall's stub stands where the wall does.)
      if (e['stub'] == true || name.endsWith('_shadow')) return;
      // (Doors stand open: their leaf is no hindrance.)
      if (e['door'] != null) return;
      if (e['mark'] is String) {
        final (x, y, z) = glb.positionOf(node);
        final f = (e['facing']! as List).cast<num>();
        spots.add(
          Spot(
            e['name']! as String,
            x,
            y,
            z,
            f[0].toDouble(),
            f[1].toDouble(),
            e['to'] as String?,
          ),
        );
        return;
      }
      final object = e['object'];
      final own = object is String
          ? [
              for (var k = 0; k < 3; k++) double.infinity,
              for (var k = 0; k < 3; k++) double.negativeInfinity,
            ]
          : box;
      glb.forEachTriangle(node, (_, ax, ay, az, bx, by, bz, cx, cy, cz) {
        solids.add(ax, ay, az, bx, by, bz, cx, cy, cz);
        if (own == null) return;
        for (final (k, v) in [ax, ay, az, bx, by, bz, cx, cy, cz].indexed) {
          own[k % 3] = math.min(own[k % 3], v);
          own[k % 3 + 3] = math.max(own[k % 3 + 3], v);
        }
      });
      for (final c in glb.childrenOf(node)) {
        walk(c, own);
      }
      if (object is String && own![0].isFinite) {
        things.add(
          Thing(
            (e['id'] as String?) ?? name,
            object,
            own[0],
            own[2],
            own[3],
            own[5],
            own[1],
            own[4],
          ),
        );
      }
    }

    for (final n in glb.roots) {
      walk(n, null);
    }
    return Place._(id, solids, things, spots, glb.extras);
  }

  final String id;
  final Solids solids;
  final List<Thing> things;
  final List<Spot> spots;
  final Json extras;

  /// The room's name, as other rooms' ways out give it.
  String get called => extras['room']! as String;

  /// It has a storey you can climb to.
  bool get climbs => (extras['decks'] as List?)?.isNotEmpty ?? false;

  Spot? spot(String name) => spots.where((s) => s.name == name).firstOrNull;

  Thing? thing(String name) {
    for (final t in things) {
      if (t.name == name) return t;
    }
    return null;
  }

  /// What someone at ([x], [z]), turned [facing], is looking at, of those
  /// [that] will do: right before them, the thing on top first.
  Thing? before(
    double x,
    double y,
    double z,
    double facing,
    bool Function(Thing) that,
  ) {
    final lx = x + math.sin(facing) * 0.5, lz = z + math.cos(facing) * 0.5;
    Thing? best;
    var least = double.infinity;
    for (final t in things) {
      if (!that(t) || t.foot > y + 2.2 || t.top < y - 0.1) continue;
      final d = t.from(lx, lz);
      if (d > 0.32) continue;
      // (Between a thing and what stands on it, the one on it.)
      final worth = d - t.top * 0.05;
      if (worth < least) {
        least = worth;
        best = t;
      }
    }
    return best;
  }
}
