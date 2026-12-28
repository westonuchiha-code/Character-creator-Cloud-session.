/// A monster as plain data (built off the UI thread), and in a scene.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook, facetSortGroup;
import 'package:engine3d/engine3d.dart';

import 'bat/build.dart';
import 'dog/build.dart';
import 'rat/build.dart';
import 'design.dart';
import 'shadow.dart';
import 'junk_ape/build.dart';
import 'junk_bird/build.dart';
import 'junk_snake/build.dart';
import 'junk_cat/build.dart';
import 'junk_dog/build.dart';
import 'mushroom/build.dart';
import 'scorpion_crab/build.dart';
import 'slime/build.dart';
import 'spider/build.dart';

/// A joint of a monster's skeleton: where it is at rest (world).
class MonsterJoint {
  const MonsterJoint(this.name, this.parent, this.bind);
  final String name;
  final String? parent;
  final Vector3 bind;
}

/// How a skinned piece's corners follow the skeleton: four joints a
/// corner ([index] into [joints]) by [weight] (each four adds up to 1).
class MonsterSkin {
  const MonsterSkin(this.joints, this.index, this.weight);
  final List<String> joints;
  final Uint16List index;
  final Float32List weight;
}

/// One piece: a mesh in its joint's space (from the joint's rest place),
/// the light baked into its colours. Rigid on its joint, or bent by
/// [skin] (a bat's wing membranes).
class MonsterPiece {
  MonsterPiece(
    this.name,
    this.joint,
    this.mesh, {
    this.clear = false,
    this.skin,
  });
  final String name, joint;
  final Mesh mesh;

  /// See-through (clear legs, sheer wings).
  final bool clear;

  /// Null: rigid on [joint].
  final MonsterSkin? skin;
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
    this.places = const {},
    this.scales = const {},
    this.effects = const [],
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

  /// Other joints moved from their rest place against their parent, per
  /// key (x, y, z): a slime's body squashing and spreading. Most kinds
  /// only turn their joints (empty).
  final Map<String, Float32List> places;

  /// Joints that grow or shrink, per key (x, y, z), or one key (three
  /// numbers) held all through the move.
  final Map<String, Float32List> scales;

  /// The effects (vfx_kit) that belong to the move.
  final List<MonsterClipEffect> effects;
}

/// Effect [effect] played once where joint or attach point [at] is at
/// [time] (seconds into the move), its drawing [metres] across, in place
/// of the effect's own `billboardMetres`. It stays where it started.
typedef MonsterClipEffect = ({
  String effect,
  String at,
  double time,
  double metres,
});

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
    this.cutOut = false,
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

  /// Whether its page has holes (see-through texels: the gaps of a
  /// mushroom's net veil), so its solid material is cut out by the
  /// page's alpha.
  final bool cutOut;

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
]) {
  final m = _buildMonster(d, look);
  m.facts['shadow'] = monsterShadowFacts(m);
  return m;
}

MonsterModel _buildMonster(MonsterDesign d, FacetLook look) => switch (d.type) {
  'bat' => buildBatModel(d, look),
  'rat' => buildRatModel(d, look),
  'dog' || 'cat' => buildDogModel(d, look),
  'slime' => buildSlimeModel(d, look),
  'scorpionCrab' => buildScorpionCrabModel(d, look),
  'mushroom' => buildMushroomModel(d, look),
  'junkApe' => buildJunkApeModel(d, look),
  'junkSnake' => buildJunkSnakeModel(d, look),
  'junkBird' => buildJunkBirdModel(d, look),
  'junkCat' => buildJunkCatModel(d, look),
  'junkDog' => buildJunkDogModel(d, look),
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

/// How [model]'s see-through pieces are drawn, on the stage and by its
/// .glb's `extras.clear`. (A bat's sheer wings are thin skin, not glass:
/// more of their own colour, soft glints. A slime is jelly: clear, milky
/// or glowing.)
Clear monsterClear(MonsterModel model) => switch ((
  model.facts['rig'],
  model.facts['finish'],
)) {
  ('bat', _) => const Clear(tint: 0.75, cover: 0.4, edge: 0.3, shine: 0.2),
  ('slime', 'cloudy') => const Clear(
    tint: 0.8,
    cover: 0.45,
    edge: 0.45,
    shine: 0.55,
  ),
  ('slime', 'glow') => const Clear(
    tint: 0.6,
    cover: 0.38,
    edge: 0.2,
    shine: 0.4,
  ),
  ('slime', _) => const Clear(tint: 0.62, cover: 0.1, edge: 0.45, shine: 0.7),
  _ => Clear.glass,
};

/// Puts [model] in a scene. It carries its own light (painted, and baked
/// into its facets) unless [lit].
Future<Monster> instantiateMonster(
  MonsterModel model, {
  bool lit = false,
}) async {
  final page = await imageFromArgb(model.page, model.pageSize, model.pageSize);
  // (A page with holes in it, a mushroom's net veil: fog would fill them.)
  final solid = Surface(
    texture: page,
    lit: lit,
    fogged: !model.cutOut,
    name: 'monster',
  );
  final legsColor = model.facts['clearTint'] as int? ?? 0xFFFFFFFF;
  final clear = Surface(
    texture: page,
    color: legsColor,
    lit: lit,
    doubleSided: true,
    clear: monsterClear(model),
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
    final skin = p.skin;
    if (skin == null) {
      nodes[p.joint]!.add(
        Node(
          name: p.name,
          mesh: p.mesh,
          material: p.clear ? clear : solid,
          sortGroup: facetSortGroup,
        ),
      );
      continue;
    }
    // A skinned piece: its own copy of the mesh (the skin bends it), its
    // corners where they rest in the monster's space, on a node at the
    // monster's root.
    final at = model.joint(p.joint).bind;
    final pos = Float32List.fromList(p.mesh.positions);
    for (var i = 0; i + 2 < pos.length; i += 3) {
      pos[i] += at.x;
      pos[i + 1] += at.y;
      pos[i + 2] += at.z;
    }
    final mesh = Mesh(
      positions: pos,
      normals: Float32List.fromList(p.mesh.normals),
      uvs: p.mesh.uvs,
      indices: p.mesh.indices,
      colors: p.mesh.colors,
      sortOffsets: p.mesh.sortOffsets,
    );
    root.add(
      Node(
          name: p.name,
          mesh: mesh,
          material: p.clear ? clear : solid,
          sortGroup: facetSortGroup,
        )
        ..skin = Skin(
          joints: [for (final j in skin.joints) nodes[j]!],
          inverseBind: [
            for (final j in skin.joints)
              Matrix4.translation(-model.joint(j).bind),
          ],
          jointIndices: skin.index,
          weights: skin.weight,
          mesh: mesh,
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
      for (final e in c.places.entries)
        if (nodes[e.key] != null)
          Channel(nodes[e.key]!, AnimPath.translation, c.times, e.value),
      for (final e in c.scales.entries)
        if (nodes[e.key] != null)
          Channel(
            nodes[e.key]!,
            AnimPath.scale,
            e.value.length == 3 ? Float32List(1) : c.times,
            e.value,
          ),
    ];
    clips[c.id] = AnimationClip(c.id, ch, duration: c.duration, loop: c.loop);
  }
  return Monster._(model, root, nodes, clips, [page]);
}
