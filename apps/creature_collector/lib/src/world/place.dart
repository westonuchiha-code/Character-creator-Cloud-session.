/// A place read from the Room Creator's file, nothing drawn: what is solid,
/// what stands in it and its doors. Pure Dart.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../exports/glb.dart';
import 'banks.dart';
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

/// A water's outline, and how high it lies.
typedef Water = ({List<(double, double)> round, double surface});

class Place {
  Place._(
    this.id,
    this.solids,
    this.leaves,
    this.trees,
    this.things,
    this.spots,
    this.waters,
    this.tall,
    this.extras,
    this.banks, {
    this.whole = true,
  });

  /// Whether all of it has been read, not only its [marks].
  final bool whole;

  /// The town's land goes on past where one walks (INSIDES.md).
  static const _walked = {
    'town': (60.0, 70.0),
    'road_1': (52.0, 98.0),
    'town_2': (66.0, 68.0),
  };

  factory Place.read(String id, Uint8List bytes) =>
      Place.of(id, GlbFile.parse(bytes));

  /// Only what others must know of a place they are not in ([marks]): its
  /// name, its spots and where its ways out lead. Nothing in it is solid.
  factory Place.marked(String id, Json marks) => Place._(
    id,
    Solids(),
    Solids(),
    const [],
    const [],
    [
      for (final s in (marks['spots']! as List).cast<Json>())
        Spot(
          s['name']! as String,
          jsonDouble(s['x'], id),
          jsonDouble(s['y'], id),
          jsonDouble(s['z'], id),
          jsonDouble(s['dx'], id),
          jsonDouble(s['dz'], id),
          s['to'] as String?,
        ),
    ],
    const [],
    const [],
    {'room': marks['room'], 'outdoor': marks['outdoor']},
    const [],
    whole: false,
  );

  Json get marks => {
    'room': called,
    'outdoor': outdoor,
    'spots': [
      for (final s in spots)
        {
          'name': s.name,
          'x': s.x,
          'y': s.y,
          'z': s.z,
          'dx': s.dx,
          'dz': s.dz,
          'to': ?s.to,
        },
    ],
  };

  factory Place.of(String id, GlbFile glb) {
    final solids = Solids()..most = _walked[id], leaves = Solids();
    final trees = <String>[];
    // (A camera is never higher over a tree's foot than this.)
    const high = 5.5;
    void branches(int node, double foot) {
      if (glb.hidden(node)) return;
      if (glb.nameOf(node).endsWith('needle')) {
        final (w, d) = _walked[id] ?? (double.infinity, double.infinity);
        glb.forEachTriangle(node, (_, ax, ay, az, bx, by, bz, cx, cy, cz) {
          if (math.min(ay, math.min(by, cy)) > foot + high) return;
          if (ax.abs() > w + 5 || az.abs() > d + 5) return;
          leaves.add(ax, ay, az, bx, by, bz, cx, cy, cz);
        });
      }
      for (final c in glb.childrenOf(node)) {
        branches(c, foot);
      }
    }

    final things = <Thing>[];
    final spots = <Spot>[];
    final waters = <Water>[];
    final tall = <(double, double, double)>[];
    final outdoor = glb.extras['outdoor'] == true;
    void walk(int node, List<double>? box) {
      final name = glb.nameOf(node), e = glb.extrasOf(node);
      if (glb.hidden(node) || e['sky'] != null) return;
      // (A cut-away wall's stub stands where the wall does.)
      if (e['stub'] == true || name.endsWith('_shadow')) return;
      // (A lamp's lit twin lies on the plain one; ground that something lights
      // is cut out of the rest, and is all there is there.)
      if (e['litOf'] != null && e['lamp'] != null) return;
      if (e['edge'] != null || e['wires'] == true) {
        return;
      }
      // A building's front door: the way in, and where one comes out.
      if (outdoor && e['door'] != null) {
        final (x, y, z) = glb.positionOf(node);
        final m = glb.worldMatrices[node];
        final id = name.endsWith('_door')
            ? name.substring(0, name.length - 5)
            : name;
        final dx = m[8], dz = m[10], wide = (e['width']! as num) / 2;
        spots
          ..add(
            Spot(
              id,
              x + dx * 0.3,
              y,
              z + dz * 0.3,
              -dx,
              -dz,
              // (One that leads nowhere yet: to nothing.)
              e['room'] as String?,
            ),
          )
          ..add(Spot('${id}_out', x + dx * 1.1, y, z + dz * 1.1, dx, dz, null));
        if (e['room'] == null) {
          final across = wide * dz.abs() + 0.15, deep = wide * dx.abs() + 0.15;
          things.add(
            Thing(
              id,
              'door',
              x - across,
              z - deep,
              x + across,
              z + deep,
              y,
              y + 2,
            ),
          );
        }
        return;
      }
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
      // (A steel fence and its gate are open bars.)
      final bars = object is String && object.startsWith('fcMetal');
      // Out of doors a thing says itself how much of it is solid.
      if (outdoor) {
        if (e['area'] != null) return;
        if (e['water'] is Map) {
          final high = [
            for (final v in (e['surface'] as List? ?? const []).cast<num>())
              v.toDouble(),
          ];
          void add(int i, List<Object?> round) => waters.add((
            round: _round(round),
            surface: high.length > i ? high[i] : high.firstOrNull ?? 0,
          ));
          for (final (i, o) in (e['outline'] as List? ?? const []).indexed) {
            // (One outline, or one for each stretch of it.)
            if (o is! List || o.isEmpty) continue;
            if (o.first is List) {
              add(i, o);
            } else {
              if (i == 0) add(0, e['outline']! as List);
              break;
            }
          }
          return;
        }
        // Gates stand open.
        if (e['states'] case final List<Object?> l when l.contains('open')) {
          void whole(int n) {
            glb.forEachTriangle(n, (_, ax, ay, az, bx, by, bz, cx, cy, cz) {
              solids.add(ax, ay, az, bx, by, bz, cx, cy, cz);
            });
            glb.childrenOf(n).forEach(whole);
          }

          solids.part = bars ? Solids.bars : 0;
          for (final c in glb.childrenOf(node)) {
            final its = glb.extrasOf(c)['shownIn'] as List?;
            if (its == null || its.contains('open')) whole(c);
          }
          solids.part = 0;
          return;
        }
        if (object is String && object.startsWith('ntdGrass')) {
          final (x, _, z) = glb.positionOf(node);
          // (Its footprint is in half metres.)
          tall.add((x, z, ((e['footprint']! as List)[0]! as num) / 4));
        }
        final own = e['solids'];
        if (own is List) {
          leaves.part = trees.length;
          final had = leaves.count;
          branches(node, glb.worldMatrices[node][13]);
          if (leaves.count > had) trees.add(name);
        }
        if (own is List || e['walkThrough'] == true) {
          solids.part = bars ? Solids.bars : 0;
          final m = glb.worldMatrices[node];
          final box = [
            for (var k = 0; k < 3; k++) double.infinity,
            for (var k = 0; k < 3; k++) double.negativeInfinity,
          ];
          for (final s in (own as List? ?? const []).cast<Json>()) {
            final low = (s['bottom']! as num) + m[13];
            final high = (s['top']! as num) + m[13];
            final round = [
              for (final (x, z) in _round(s['outline']! as List))
                (m[0] * x + m[8] * z + m[12], m[2] * x + m[10] * z + m[14]),
            ];
            solids.prism(round, low, high);
            // (Only what is in reach is looked at.)
            if (low > m[13] + 2.2) continue;
            for (final (x, z) in round) {
              box[0] = math.min(box[0], x);
              box[1] = math.min(box[1], low);
              box[2] = math.min(box[2], z);
              box[3] = math.max(box[3], x);
              box[4] = math.max(box[4], high);
              box[5] = math.max(box[5], z);
            }
          }
          solids.part = 0;
          if (object is String && box[0].isFinite) {
            things.add(
              Thing(
                (e['id'] as String?) ?? name,
                object,
                box[0],
                box[2],
                box[3],
                box[5],
                box[1],
                box[4],
              ),
            );
          }
          for (final c in glb.childrenOf(node)) {
            if (glb.extrasOf(c)['door'] != null) walk(c, null);
          }
          return;
        }
        // (The woods round it: their trunks.)
        if (e['lining'] != null) {
          for (final c in glb.childrenOf(node)) {
            if (glb.nameOf(c).endsWith('bark')) walk(c, null);
          }
          return;
        }
      }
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
    _woods(glb.extras, solids);
    final banks = Bank.of(glb.extras, solids);
    solids.packed();
    leaves.packed();
    return Place._(
      id,
      solids,
      leaves,
      trees,
      things,
      spots,
      waters,
      tall,
      glb.extras,
      banks,
    );
  }

  /// A wall of trees holds one back all along its foot, not only where its
  /// trunks are. (The banks see to themselves.)
  static void _woods(Json extras, Solids solids) {
    for (final l in (extras['linings'] as List? ?? const []).cast<Json>()) {
      if (l['solid'] != true || l['kind'] == 'bank') continue;
      final high = (l['height']! as num).toDouble();
      for (final s in (l['spans']! as List).cast<Json>()) {
        final line = [
          for (final p in (s['line']! as List).cast<List<Object?>>())
            [for (final v in p) (v! as num).toDouble()],
        ];
        for (var i = 1; i < line.length; i++) {
          final [ax, ay, az] = line[i - 1];
          final [bx, by, bz] = line[i];
          if ((bx - ax).abs() + (bz - az).abs() < 1e-3) continue;
          solids
            ..add(ax, ay - 0.5, az, bx, by - 0.5, bz, bx, by + high, bz)
            ..add(ax, ay - 0.5, az, bx, by + high, bz, ax, ay + high, az);
        }
      }
    }
  }

  static List<(double, double)> _round(List<Object?> l) => [
    for (final p in l.cast<List<Object?>>())
      ((p[0]! as num).toDouble(), (p[1]! as num).toDouble()),
  ];

  final String id;
  final Solids solids;

  /// The trees' branches: one walks through them, but a camera among them sees
  /// nothing else.
  final Solids leaves;

  /// The names of the trees, by [leaves]' parts.
  final List<String> trees;
  final List<Thing> things;
  final List<Spot> spots;

  /// Its waters.
  final List<Water> waters;
  final Json extras;

  /// The banks one jumps down.
  final List<Bank> banks;

  bool get outdoor => extras['outdoor'] == true;

  /// The patches of tall grass: the middle of each, and how far it goes.
  final List<(double, double, double)> tall;

  bool inGrass(double x, double z) =>
      tall.any((g) => (x - g.$1).abs() <= g.$3 && (z - g.$2).abs() <= g.$3);

  /// Where near ([x], [high], [z]) there is room for a fight.
  (double, double) roomBy(double x, double high, double z) {
    for (var far = 0.0; far < 7; far += 0.7) {
      for (var i = 0; i < (far == 0 ? 1 : 12); i++) {
        final a = i * math.pi / 6;
        final px = x + math.cos(a) * far, pz = z + math.sin(a) * far;
        final y = solids.floorBelow(px, pz, high + 1.2)?.y;
        if (y == null || y < high - 0.8 || deep(px, y, pz)) continue;
        if (solids.within(px, pz, 1.7) != (px, pz)) continue;
        final (ox, oz) = solids.pushOut(px, pz, 1.7, y + 0.3, y + 1.6);
        if ((ox - px).abs() + (oz - pz).abs() < 1e-6) return (px, pz);
      }
    }
    return (x, z);
  }

  /// How deep one wades, metres: into the second town's pond not at all (the
  /// small tree is the only way to its far side).
  double get _wades => id == 'town_2' ? 0 : 0.305;

  /// Whether ground at ([x], [y], [z]) is under water too deep to wade.
  bool deep(double x, double y, double z) {
    for (final (:round, :surface) in waters) {
      if (y > surface - _wades) continue;
      var inside = false;
      for (var i = 0, k = round.length - 1; i < round.length; k = i++) {
        final (ax, az) = round[i];
        final (bx, bz) = round[k];
        if ((az > z) != (bz > z) && x < (bx - ax) * (z - az) / (bz - az) + ax) {
          inside = !inside;
        }
      }
      if (inside) return true;
    }
    return false;
  }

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
