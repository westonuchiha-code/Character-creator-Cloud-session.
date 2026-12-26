// What the move fit tools and test share: the spread of cartoon
// characters every move is tried on (the hard cases), and a character's
// export read back for measuring.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/move_fit.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';

import 'equip_fit_common.dart' show equipBases;

CharacterDesign _base(String body) =>
    facetBaseDesigns.firstWhere((d) => d.body == body);

CharacterDesign _cast(String name) =>
    castDesigns.firstWhere((d) => d.name == name);

/// The spread: the two grown bases and the kid, the thinnest, widest,
/// tallest and shortest slider ends, a heavy belly, a long coat, a long
/// skirt, long hair, a backpack, two of the older cast.
final moveFitSpread = <(String, CharacterDesign)>[
  ('juno', _base('slim')),
  ('kei', _base('lean')),
  ('bo', _base('kid')),
  (
    'thinnest',
    _base('lean').copyWith(
      proportions: const Proportions(
        build: Proportions.min,
        shoulders: Proportions.min,
      ),
      tweaks: const BodyTweaks(
        torsoWidth: -1,
        hips: -1,
        armWidth: -1,
        legWidth: -1,
        neckWidth: -1,
      ),
    ),
  ),
  (
    'widest',
    _base('lean').copyWith(
      proportions: const Proportions(
        build: Proportions.max,
        shoulders: Proportions.max,
      ),
      tweaks: const BodyTweaks(
        torsoWidth: 1,
        hips: 1,
        armWidth: 1,
        legWidth: 1,
        neckWidth: 1,
      ),
    ),
  ),
  ('tallest', equipBases.firstWhere((b) => b.$1.endsWith('tall')).$2),
  ('shortest', equipBases.firstWhere((b) => b.$1.endsWith('short')).$2),
  (
    // (a wide trunk on short thin arms and legs)
    'belly',
    _base('slim').copyWith(
      proportions: const Proportions(build: Proportions.max),
      tweaks: const BodyTweaks(
        torsoWidth: 1,
        hips: 1,
        armLength: -1,
        armWidth: -0.5,
        legWidth: -0.5,
      ),
    ),
  ),
  ('coat', _base('lean').copyWith(outer: 'coat_long', outerOpen: false)),
  ('skirt', _base('slim').copyWith(bottom: 'skirt_long_flowy')),
  ('longhair', _base('slim').copyWith(hair: 'longStraight')),
  (
    'backpack',
    _base('lean').copyWith(
      accessories: {
        ..._base('lean').accessories,
        PartSlot.back: 'bag_mini_backpack_suede',
      },
    ),
  ),
  ('butterscotch', _cast('Butterscotch')),
  ('peppermint', _cast('Peppermint')),
];

/// A character's export, read back, ready to pose and measure.
class MoveFitExport {
  MoveFitExport._(
    this.design,
    this.size,
    this.model,
    this.body,
    this._rest,
    this.glb,
  );

  /// The exported file itself.
  final Uint8List glb;

  final CharacterDesign design;

  /// Its size against Juno's.
  final double size;
  final GltfModel model;
  final MoveFitBody body;
  final Map<Node, (Vector3, Quaternion, Vector3)> _rest;

  /// Every move the export holds for this character, from the registry.
  List<String> get moveIds => [
    for (final id in glbMoveIds(all: true, loadout: designLoadout(design)))
      if (model.animations.containsKey(id)) id,
  ];

  /// [cache]: a file to keep the export in and read it from (the same
  /// design and code make the same bytes; delete it when either changes).
  static Future<MoveFitExport> of(CharacterDesign design, {File? cache}) async {
    final (Map<String, Object?>, int) job = (
      design.toJson(),
      FacetLook.ps1.index,
    );
    final size = buildModelJob(job).spec.hipsY / FacetCharacter.liftRef;
    final Uint8List glb;
    if (cache != null && cache.existsSync()) {
      glb = cache.readAsBytesSync();
    } else {
      glb = facetGlbAllMovesJob(job);
      cache?.writeAsBytesSync(glb);
    }
    final loaded = await loadGltfModel(glb, name: 'export');
    final rest = <Node, (Vector3, Quaternion, Vector3)>{};
    loaded.node.visit(
      Matrix4.identity(),
      (n, _) =>
          rest[n] = (n.position.clone(), n.rotation.clone(), n.scale.clone()),
    );
    final x = MoveFitExport._(
      design,
      size,
      loaded,
      MoveFitBody(loaded.node, size: size),
      rest,
      glb,
    );
    // (standing as a game has it: the idle's first moment)
    x.pose('idle');
    x.body.rest = x.body.measure();
    return x;
  }

  /// Stands the figure as the file has it, then plays [id] to [t]
  /// seconds (null: left standing).
  void pose(String? id, [double t = 0]) {
    for (final e in _rest.entries) {
      e.key
        ..position = e.value.$1.clone()
        ..rotation = e.value.$2.clone()
        ..scale = e.value.$3.clone();
    }
    if (id == null) return;
    final clip = model.animations[id]!;
    clip.apply(math.min(t, moveById(id)!.duration - 1e-5));
  }
}
