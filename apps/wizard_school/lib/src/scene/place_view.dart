/// A place of the game read from the Room Creator's export: what is
/// drawn, what is solid, where she starts, its sky.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart';
import '../sim/hero.dart' show Drop;
import '../sim/moving.dart';
import '../sim/platform_motion.dart';
import '../sim/solids.dart';
import '../sim/workings.dart';

/// Something in a place that breaks (a crate): its node, which part of
/// the solids it is, and the middle of it.
class Breakable {
  Breakable(this.node, this.part, this.x, this.y, this.z);
  final String node;
  final int part;
  final double x, y, z;
}

/// Something in a place that moves (a gate, a crate to push, a tile): its
/// moving node, which object it is part of, where it rests and its whole
/// travel (in the place), and its box among the solids.
class Mover {
  Mover(
    this.node,
    this.object,
    this.id,
    this.box,
    this.slide,
    this.turnOfObject,
  ) : restX = box.x,
      restY = box.y,
      restZ = box.z;
  final String node, object, id;
  final MovingBox box;
  final (double, double, double) slide;
  final double restX, restY, restZ;

  /// How its object stands turned about its upright.
  final double turnOfObject;

  /// Puts it [t] (0 to 1) along its travel.
  void pose(double t) {
    box
      ..x = restX + slide.$1 * t
      ..y = restY + slide.$2 * t
      ..z = restZ + slide.$3 * t;
  }
}

/// A platform that moves by itself: its node, how it moves (the file's
/// own numbers) and its box among the solids.
class PlatformMover extends Rider {
  PlatformMover(
    this.node,
    super.motion,
    super.box, {
    required super.x,
    required super.y,
    required super.z,
    required super.turn,
    required this.rest,
  });
  final String node;

  /// Where its node stands with no offset, in its object. (In the file it
  /// stands where its loop starts: `rest` and its phase's offset.)
  final Vector3 rest;
}

/// A building's door: the middle of its threshold, which way it looks out
/// (0: +Z) and how wide it is.
class Doorway {
  const Doorway(this.name, this.x, this.y, this.z, this.facing, this.width);
  final String name;
  final double x, y, z, facing, width;

  /// How far in through it ([x], [z]) is (below 0: outside), and how far to
  /// the side of its middle.
  (double, double) within(double x, double z) {
    final dx = x - this.x, dz = z - this.z;
    final s = math.sin(facing), c = math.cos(facing);
    return (-(dx * s + dz * c), (dx * c - dz * s).abs());
  }
}

/// The solid part of a place's file (nothing drawn: pure data).
class PlaceData {
  PlaceData(
    this.solids,
    this.startX,
    this.startZ,
    this.startFacing,
    this.extras,
    this.breakables, [
    this.movers = const [],
    this.drops = const [],
    List<PlatformMover>? platforms,
    this.doors = const [],
  ]) : platforms = platforms ?? [];

  factory PlaceData.read(Uint8List bytes) {
    final glb = GlbFile.parse(bytes);
    final solids = Solids();
    var x = 0.0, z = 0.0, facing = 0.0;
    // Which part each node is of: those that break are their own.
    final parts = <int, int>{};
    final names = <String>[];
    void own(int node, int part) {
      parts[node] = part;
      for (final c in glb.childrenOf(node)) {
        own(c, part);
      }
    }

    for (final b in (glb.extras['breakables'] as List?) ?? const []) {
      final name = (b as Json)['node']! as String;
      names.add(name);
      own(glb.nodeNamed(name)!, names.length);
    }
    // What moves is no part of what stands still: a box of its own.
    final moving = <int, int>{};
    final whose = <int, int>{};
    final unseen = <int>{};
    // (What moves by itself, and the object that says how.)
    final gliding = <String, int>{};
    void walk(int node, int? mover, int? object, bool hidden) {
      final e = glb.extrasOf(node);
      if (e['motion'] case final Json m) gliding[m['node']! as String] = node;
      // (Its doors stand in its doorways, not in its list.)
      if (e['object'] is String || e['door'] is Map) object = node;
      if (e['moves'] != null && e['slide'] != null) mover = node;
      if (gliding.containsKey(glb.nameOf(node))) mover = node;
      if (hidden || glb.hidden(node)) {
        hidden = true;
        unseen.add(node);
      }
      if (mover != null) moving[node] = mover;
      if (object != null) whose[node] = object;
      for (final c in glb.childrenOf(node)) {
        walk(c, mover, object, hidden);
      }
    }

    for (final n in glb.roots) {
      walk(n, null, null, false);
    }
    // A walled yard or a hall lists what is solid of itself.
    final listed = glb.extras['solids'] as List?;
    for (final b in listed ?? const []) {
      final f = b as Json;
      if (f['shape'] == 'wedge') {
        throw UnsupportedError('stairs (${f['of']}): not read yet');
      }
      final lo = (f['min']! as List).cast<num>();
      final hi = (f['max']! as List).cast<num>();
      solids.box(
        lo[0].toDouble(),
        lo[1].toDouble(),
        lo[2].toDouble(),
        hi[0].toDouble(),
        hi[1].toDouble(),
        hi[2].toDouble(),
      );
    }
    final sizes = <int, List<double>>{};
    final tops = List.filled(names.length, double.negativeInfinity);
    for (var i = 0; i < glb.nodes.length; i++) {
      final e = glb.extrasOf(i);
      if (e['mark'] == 'start') {
        final p = glb.positionOf(i);
        x = p.$1;
        z = p.$3;
        final f = (e['facing']! as List).cast<num>();
        facing = math.atan2(f[0], f[1]);
      }
      // Raised blocks are solid all through, as the file lists them, however
      // their drawn faces meet.
      for (final l in (e['landforms'] as List?) ?? const []) {
        final f = l as Json;
        if (f['kind'] != 'level' || f['edge'] != 'wall') continue;
        final r = (f['rect']! as List).cast<num>();
        final top = (f['height']! as num).toDouble();
        solids.box(
          r[0].toDouble(),
          math.min(0, top) - 1,
          r[1].toDouble(),
          r[2].toDouble(),
          top,
          r[3].toDouble(),
        );
      }
      // (The sky is not solid, nor is what the file hides.)
      if (e['sky'] != null || unseen.contains(i)) continue;
      if (listed != null && !whose.containsKey(i)) continue;
      final part = parts[i] ?? 0;
      // (A shadow painted on the ground is nothing to stand on.)
      if (glb.nameOf(i).endsWith('_shadow')) continue;
      if (moving[i] case final int m) {
        final s = sizes[m] ??= [
          for (var k = 0; k < 3; k++) double.infinity,
          for (var k = 0; k < 3; k++) double.negativeInfinity,
        ];
        glb.forEachTriangle(i, (_, ax, ay, az, bx, by, bz, cx, cy, cz) {
          for (final (k, v) in [ax, ay, az, bx, by, bz, cx, cy, cz].indexed) {
            s[k % 3] = math.min(s[k % 3], v);
            s[k % 3 + 3] = math.max(s[k % 3 + 3], v);
          }
        });
        continue;
      }
      solids.part = part;
      glb.forEachTriangle(i, (_, ax, ay, az, bx, by, bz, cx, cy, cz) {
        solids.add(ax, ay, az, bx, by, bz, cx, cy, cz);
        if (part > 0) {
          tops[part - 1] = [tops[part - 1], ay, by, cy].reduce(math.max);
        }
      });
    }
    solids.part = 0;
    // (A building's doors: a point on each threshold.)
    final doors = [
      for (var i = 0; i < glb.nodes.length; i++)
        if (glb.extrasOf(i) case {
          'door': final String _,
          'kind': final String _,
          'width': final num wide,
        })
          () {
            final m = glb.worldMatrices[i];
            return Doorway(
              glb.nameOf(i),
              m[12],
              m[13],
              m[14],
              math.atan2(m[8], m[10]),
              wide.toDouble(),
            );
          }(),
    ];
    final breakables = [
      for (final (k, name) in names.indexed)
        () {
          final (bx, by, bz) = glb.positionOf(glb.nodeNamed(name)!);
          return Breakable(name, k + 1, bx, (by + tops[k]) / 2, bz);
        }(),
    ];
    final movers = [
      for (final MapEntry(key: node, value: s) in sizes.entries)
        if (!gliding.containsKey(glb.nameOf(node)))
          () {
            final m = glb.worldMatrices[node];
            final l = (glb.extrasOf(node)['slide']! as List).cast<num>();
            double way(int k) =>
                m[k] * l[0] + m[4 + k] * l[1] + m[8 + k] * l[2];
            final object = whose[node]!;
            return Mover(
              glb.nameOf(node),
              glb.extrasOf(object)['object']! as String,
              glb.nameOf(object).replaceFirst('obj_', ''),
              MovingBox(
                halfX: (s[3] - s[0]) / 2,
                halfZ: (s[5] - s[2]) / 2,
                low: s[1] - m[13],
                high: s[4] - m[13],
                x: (s[0] + s[3]) / 2,
                y: m[13],
                z: (s[2] + s[5]) / 2,
              ),
              (way(0), way(1), way(2)),
              math.atan2(m[8], m[10]),
            );
          }(),
    ];
    final platforms = [
      for (final MapEntry(key: node, value: object) in gliding.entries)
        () {
          final f = glb.extrasOf(object)['motion']! as Json;
          final box = f['solid']! as Json;
          final lo = (box['min']! as List).cast<num>();
          final hi = (box['max']! as List).cast<num>();
          final m = glb.worldMatrices[object];
          final r = (f['rest']! as List).cast<num>();
          final rest = Vector3(
            r[0].toDouble(),
            r[1].toDouble(),
            r[2].toDouble(),
          );
          return PlatformMover(
            node,
            PlatformMotion.fromJson(f)!,
            MovingBox(
              halfX: (hi[0] - lo[0]) / 2,
              halfZ: (hi[2] - lo[2]) / 2,
              low: lo[1].toDouble(),
              high: hi[1].toDouble(),
              round: box['round'] == true,
            ),
            x: m[12],
            rest: rest,
            y: m[13] + rest.y,
            z: m[14],
            turn: math.atan2(m[8], m[10]),
          );
        }(),
    ];
    solids.moving
      ..addAll(movers.map((m) => m.box))
      ..addAll(platforms.map((m) => m.box));
    final drops = [
      for (final p in (glb.extras['pits'] as List?) ?? const [])
        () {
          final f = p as Json;
          final a = (f['area']! as List).cast<num>();
          final water = f['liquid'] as Json?;
          // (Into water to her waist; into a dry pit two metres.)
          final y = water == null
              ? -2.0
              : (water['surfaceY']! as num).toDouble() - 0.8;
          return Drop(
            a[0].toDouble(),
            a[1].toDouble(),
            a[2].toDouble(),
            a[3].toDouble(),
            y,
            water: water != null,
          );
        }(),
    ];
    return PlaceData(
      solids,
      x,
      z,
      facing,
      glb.extras,
      breakables,
      movers,
      drops,
      platforms,
      doors,
    );
  }

  final Solids solids;
  final double startX, startZ, startFacing;
  final Json extras;
  final List<Breakable> breakables;
  final List<Mover> movers;
  final List<Drop> drops;
  final List<PlatformMover> platforms;

  /// The doors of its buildings.
  final List<Doorway> doors;
}

class PlaceView {
  PlaceView(this.data, this.root) : _skies = [] {
    root.visit(Matrix4.identity(), (n, _) {
      if (n.name == 'area_sky') _skies.add(n);
    });
  }

  static Future<PlaceView> load(Uint8List bytes) async =>
      PlaceView(PlaceData.read(bytes), await loadGltf(bytes, name: 'place'));

  final PlaceData data;
  final Node root;
  final List<Node> _skies;
  late final _moving = [
    for (final m in data.movers)
      if (root.find(m.node) case final Node n) (m, n, n.position.clone()),
  ];

  late final _gliding = [
    for (final p in data.platforms)
      if (root.find(p.node) case final Node n) (p, n, p.rest),
  ];

  /// What moves, drawn where it now is.
  void show() {
    for (final (p, n, rest) in _gliding) {
      final (x, y, z) = p.now.offset;
      final (sx, sz) = p.now.shake;
      n
        ..position = Vector3(rest.x + x + sx, rest.y + y, rest.z + z + sz)
        ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), p.now.turn)
        ..visible = p.now.shown;
    }
    for (final (m, n, rest) in _moving) {
      final b = m.box;
      // (Its own space is turned as its object is: by quarter turns.)
      final t = m.turnOfObject;
      final dx = b.x - m.restX, dz = b.z - m.restZ;
      final c = math.cos(t), s = math.sin(t);
      n.position = Vector3(
        rest.x + dx * c - dz * s,
        rest.y + b.y - m.restY,
        rest.z + dx * s + dz * c,
      );
    }
  }

  /// Broken: no longer drawn, no longer solid.
  void smash(Breakable b) {
    root.find(b.node)?.visible = false;
    data.solids.gone.add(b.part);
  }

  /// Everything broken whole again.
  void mend() {
    for (final b in data.breakables) {
      root.find(b.node)?.visible = true;
      data.solids.gone.remove(b.part);
    }
  }

  void light(Scene scene) {
    final sky = data.extras['sky'];
    if (sky is String && sky.length == 7) {
      scene.sky = 0xFF000000 | int.parse(sky.substring(1), radix: 16);
    }
  }

  /// The sky goes along with the camera (as its file asks).
  void follow(Camera c) {
    for (final s in _skies) {
      s.position = c.position.clone();
    }
  }
}

/// What of a place works: its crates to push, its plates and the gates
/// they open (each plate the gate nearest to it).
Workings workingsOf(PlaceData d) {
  Iterable<Mover> all(String object) =>
      d.movers.where((m) => m.object == object);
  double apart(Mover a, Mover b) =>
      math.pow(a.box.x - b.box.x, 2) + math.pow(a.box.z - b.box.z, 2) as double;
  final gates = all('dwPortcullis').toList();
  return Workings(
    d.solids,
    platforms: d.platforms,
    blocks: [
      for (final m in [...all('dwPushCrate'), ...all('dwPushBlock')])
        PushBlock(m.box),
    ],
    gates: [
      for (final p in all('dwPlate'))
        if (gates.isNotEmpty)
          () {
            final g = gates.reduce((a, b) => apart(p, a) < apart(p, b) ? a : b);
            return PlateGate(
              plate: p.box,
              gate: g.box,
              plateDown: -p.slide.$2,
              gateUp: g.slide.$2,
            );
          }(),
    ],
  );
}
