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
  Thing(this.node, this.type, this.x0, this.z0, this.x1, this.z1, this.top);
  final String node, type;
  final double x0, z0, x1, z1, top;

  double get x => (x0 + x1) / 2;
  double get z => (z0 + z1) / 2;

  /// How far ([px], [pz]) is from it.
  double from(double px, double pz) {
    final dx = math.max(0.0, math.max(x0 - px, px - x1));
    final dz = math.max(0.0, math.max(z0 - pz, pz - z1));
    return math.sqrt(dx * dx + dz * dz);
  }
}

/// A way out: the middle of the doorway, and the way into the room from it.
class Doorway {
  Doorway(this.id, this.x, this.z, this.inX, this.inZ, this.wide);
  final String id;
  final double x, z, inX, inZ, wide;

  /// Whether someone at ([px], [pz]) is in it.
  bool holds(double px, double pz) {
    final dx = px - x, dz = pz - z;
    final into = dx * inX + dz * inZ, along = (dx * inZ - dz * inX).abs();
    return into < 0.3 && into > -1 && along < wide / 2;
  }
}

class Place {
  Place._(this.id, this.solids, this.things, this.doors, this.extras);

  factory Place.read(String id, Uint8List bytes) {
    final glb = GlbFile.parse(bytes);
    final solids = Solids();
    final things = <Thing>[];
    final doors = <Doorway>[];
    void walk(int node, List<double>? box) {
      final name = glb.nameOf(node), e = glb.extrasOf(node);
      if (glb.hidden(node) || e['sky'] != null) return;
      // (A cut-away wall's stub stands where the wall does.)
      if (e['stub'] == true || name.endsWith('_shadow')) return;
      // (Doors stand open: their leaf is no hindrance.)
      if (e['door'] != null) return;
      if (e['wall'] is String && e['inward'] is List) {
        final i = (e['inward']! as List).cast<num>();
        for (final c in glb.childrenOf(node)) {
          if (!glb.nameOf(c).startsWith('doorway_')) continue;
          // (A doorway without a leaf is as wide as a door.)
          var wide = 1.0;
          for (final l in glb.childrenOf(c)) {
            if (glb.extrasOf(l)['door'] case final Json d) {
              wide = (d['width']! as num).toDouble();
            }
          }
          final (x, _, z) = glb.positionOf(c);
          doors.add(
            Doorway(
              glb.nameOf(c).substring('doorway_'.length),
              x,
              z,
              i[0].toDouble(),
              i[2].toDouble(),
              wide,
            ),
          );
        }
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
        things.add(Thing(name, object, own[0], own[2], own[3], own[5], own[4]));
      }
    }

    for (final n in glb.roots) {
      walk(n, null);
    }
    return Place._(id, solids, things, doors, glb.extras);
  }

  final String id;
  final Solids solids;
  final List<Thing> things;
  final List<Doorway> doors;
  final Json extras;

  Thing? thing(String type) {
    for (final t in things) {
      if (t.type == type) return t;
    }
    return null;
  }

  /// What someone at ([x], [z]), turned [facing], is looking at, of those
  /// [that] will do: right before them, the thing on top first.
  Thing? before(double x, double z, double facing, bool Function(Thing) that) {
    final lx = x + math.sin(facing) * 0.5, lz = z + math.cos(facing) * 0.5;
    Thing? best;
    var least = double.infinity;
    for (final t in things) {
      if (!that(t)) continue;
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
