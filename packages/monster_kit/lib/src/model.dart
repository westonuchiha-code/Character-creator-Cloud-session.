/// A monster as plain data (built off the UI thread), and in a scene.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook, facetSortGroup;
import 'package:engine3d/engine3d.dart';

import 'design.dart';
import 'spider/build.dart';

/// A joint of a monster's skeleton: where it is at rest (world).
class MonsterJoint {
  const MonsterJoint(this.name, this.parent, this.bind);
  final String name;
  final String? parent;
  final Vector3 bind;
}

/// One rigid piece: a mesh in its joint's space (from the joint's rest
/// place), the light baked into its colours.
class MonsterPiece {
  MonsterPiece(this.name, this.joint, this.mesh, {this.clear = false});
  final String name, joint;
  final Mesh mesh;

  /// See-through (clear legs).
  final bool clear;
}

/// An empty point a game hangs things on (EXPORTS.md, "Attach points"):
/// [offset] from its [joint] at rest.
class MonsterAttach {
  const MonsterAttach(this.name, this.joint, this.offset);
  final String name, joint;
  final Vector3 offset;
}

/// A move baked at [fps]: each joint's turn against its parent per key
/// (x, y, z, w), and the root joint's place.
class MonsterClip {
  MonsterClip({
    required this.id,
    required this.label,
    required this.duration,
    required this.loop,
    required this.group,
    required this.times,
    required this.rotations,
    required this.rootPlace,
    this.events = const [],
    this.rootSpeed,
    this.rootOffset,
  });
  final String id, label, group;
  final double duration;
  final bool loop;
  final Float32List times;
  final Map<String, Float32List> rotations;
  final Float32List rootPlace;

  /// (time, what, attach point).
  final List<(double, String, String)> events;

  /// On the spot: the game moves the root at this speed along +Z (m/s).
  final double? rootSpeed;

  /// The root's move by the end ([x, z] metres).
  final List<double>? rootOffset;
}

const monsterClipFps = 30;

/// A monster as plain data: the same every time for the same design.
/// Metres, +Y up, facing +Z, its left +X, standing on y = 0, its body
/// over x = z = 0.
class MonsterModel {
  MonsterModel({
    required this.design,
    required this.look,
    required this.joints,
    required this.pieces,
    required this.page,
    required this.pageSize,
    required this.clips,
    required this.attach,
    required this.facts,
  });
  final MonsterDesign design;
  final FacetLook look;
  final List<MonsterJoint> joints;
  final List<MonsterPiece> pieces;
  final Uint32List page;
  final int pageSize;
  final List<MonsterClip> clips;
  final List<MonsterAttach> attach;

  /// Cheap facts for a game (leg count, rig, size class...).
  final Map<String, Object?> facts;

  int get triangles {
    var n = 0;
    for (final p in pieces) {
      n += p.mesh.triangleCount;
    }
    return n;
  }

  MonsterJoint joint(String name) => joints.firstWhere((j) => j.name == name);

  /// Its box at rest: (min, max).
  (Vector3, Vector3) get bounds {
    final lo = Vector3.all(double.infinity), hi = Vector3.all(-double.infinity);
    for (final p in pieces) {
      final at = joint(p.joint).bind;
      final pos = p.mesh.positions;
      for (var i = 0; i + 2 < pos.length; i += 3) {
        final v = Vector3(pos[i], pos[i + 1], pos[i + 2]) + at;
        lo.x = math.min(lo.x, v.x);
        lo.y = math.min(lo.y, v.y);
        lo.z = math.min(lo.z, v.z);
        hi.x = math.max(hi.x, v.x);
        hi.y = math.max(hi.y, v.y);
        hi.z = math.max(hi.z, v.z);
      }
    }
    return (lo, hi);
  }

  MonsterClip? clip(String id) {
    for (final c in clips) {
      if (c.id == id) return c;
    }
    return null;
  }
}

/// [d] as plain data in [look] (pure: run it with `runInBackground`).
MonsterModel buildMonsterModel(
  MonsterDesign d, [
  FacetLook look = FacetLook.ps1,
]) => switch (d.type) {
  _ => buildSpiderModel(d, look),
};

/// A monster in a scene: [root] holds its joints (each with its pieces),
/// [clips] its moves, played by [animator].
class Monster {
  Monster._(this.model, this.root, this.joints, this.clips, this._images);
  final MonsterModel model;
  final Node root;
  final Map<String, Node> joints;
  final Map<String, AnimationClip> clips;
  final List<ui.Image> _images;
  late final animator = Animator(clips);

  /// Plays move [id] (crossfading from the last one).
  void play(String id, {double fade = 0.2}) {
    if (clips.containsKey(id)) animator.play(id, fade: fade);
  }

  /// Poses it at [t] seconds into move [id] (for sheets and thumbnails).
  void pose(String id, double t) {
    final c = clips[id];
    if (c == null) return;
    c.apply(t);
  }

  void update(double dt) => animator.update(dt);

  /// Lets its textures go (late: the driver may still be drawing them).
  void dispose() {
    for (final i in _images) {
      releaseImage(i);
    }
    _images.clear();
  }
}

/// Puts [model] in a scene. It carries its own light (painted, and baked
/// into its facets) unless [lit].
Future<Monster> instantiateMonster(
  MonsterModel model, {
  bool lit = false,
}) async {
  final page = await imageFromArgb(model.page, model.pageSize, model.pageSize);
  final solid = Surface(texture: page, lit: lit, name: 'monster');
  final legsColor = model.facts['clearTint'] as int? ?? 0xFFFFFFFF;
  final clear = Surface(
    texture: page,
    color: legsColor,
    lit: lit,
    doubleSided: true,
    clear: Clear.glass,
    name: 'monster_clear',
  );
  final root = Node(name: model.design.name);
  final nodes = <String, Node>{};
  for (final j in model.joints) {
    final up = j.parent;
    final n = Node(
      name: j.name,
      position: up == null ? j.bind.clone() : j.bind - model.joint(up).bind,
    );
    (up == null ? root : nodes[up]!).add(n);
    nodes[j.name] = n;
  }
  for (final p in model.pieces) {
    nodes[p.joint]!.add(
      Node(
        name: p.name,
        mesh: p.mesh,
        material: p.clear ? clear : solid,
        sortGroup: facetSortGroup,
      ),
    );
  }
  final clips = <String, AnimationClip>{};
  for (final c in model.clips) {
    final ch = <Channel>[
      for (final e in c.rotations.entries)
        if (nodes[e.key] != null)
          Channel(nodes[e.key]!, AnimPath.rotation, c.times, e.value),
      Channel(
        nodes[model.joints.first.name]!,
        AnimPath.translation,
        c.times,
        c.rootPlace,
      ),
    ];
    clips[c.id] = AnimationClip(c.id, ch, duration: c.duration, loop: c.loop);
  }
  return Monster._(model, root, nodes, clips, [page]);
}
