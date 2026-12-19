// Depth bias in the character .glb (EXPORTS.md, Depth bias): the stage
// draws glasses over the face, hats over the hair, a hem over the shoe,
// the top under an open jacket behind it and so on by counting each part
// a little nearer (or farther) than it is (`Node.depthBias`). Every mesh
// node of the file says how much in its extras.depthBias (metres, this
// character's own), the moving parts and the wrist balls too, the same
// as the stage's node for it. Every base.
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

List<(String, CharacterDesign)> _bases() => [
  for (final d in facetBaseDesigns)
    for (final (size, p) in const [
      ('small', Proportions(height: 0.88, build: 0.88)),
      ('', Proportions()),
      ('big', Proportions(height: 1.1, build: 1.15)),
    ])
      (size.isEmpty ? d.body : '${d.body}, $size', d.copyWith(proportions: p)),
  (
    'extreme, tall',
    keiDesign.copyWith(
      proportions: const Proportions(
        height: Proportions.max,
        head: Proportions.min,
        legs: Proportions.max,
        shoulders: Proportions.max,
        build: Proportions.min,
      ),
    ),
  ),
  (
    'extreme, short',
    boDesign.copyWith(
      proportions: const Proportions(
        height: Proportions.min,
        head: Proportions.max,
        legs: Proportions.min,
        shoulders: Proportions.min,
        build: Proportions.max,
      ),
    ),
  ),
];

/// A hat with a moving part, glasses, dangling earrings, an open jacket
/// over a long top.
CharacterDesign _layered(CharacterDesign d) {
  final o = wardrobeOutfit('crew_track_snapback')!.on(d);
  return o.copyWith(
    accessories: {
      ...o.accessories,
      PartSlot.head: 'hat_propeller_beanie',
      PartSlot.face: 'face_round_wood',
      PartSlot.ears: 'ear_big_hoop',
      PartSlot.neck: 'neck_gold_medallion',
    },
  );
}

/// Everything that can be see-through, see-through.
CharacterDesign _clear(CharacterDesign d) => d.copyWith(
  bottom: 'armour_tassets',
  accessories: {
    ...d.accessories,
    PartSlot.head: 'armour_sallet',
    PartSlot.face: 'face_round_wood',
    PartSlot.wrists: 'wrist_beads',
  },
  clear: {
    'head': 'glass.cobalt',
    'face': 'glass.ruby',
    'wrists': 'glass.clear',
    CharacterDesign.bottomClear: 'glass.amber',
  },
);

/// The file's name for the stage's node [n] (null: not a mesh of its).
String? _fileName(String n) {
  if (n.startsWith('wrist')) return 'mesh_wrist_${n.substring(5)}';
  if (!n.startsWith('skin:')) return null;
  final part = n.substring(5);
  final hand = RegExp(r'^hand([LR])_(\w+)$').firstMatch(part);
  if (hand != null) return 'mesh_hand_${hand[1]}_${hand[2]}';
  return 'mesh_${part == 'head' ? 'face' : part.replaceFirst(':', '_')}';
}

void main() {
  for (final (base, d) in _bases()) {
    test('$base: every mesh node says its depth bias, as the stage', () async {
      for (final (what, design) in [
        ('layered', _layered(d)),
        ('see-through', _clear(d)),
      ]) {
        final why = '$base, $what';
        final model = FacetModel.build(design.toSpec());
        final json = exportFacetGlbInfo(model, faces: false).json;
        final nodes = (json['nodes']! as List).cast<Map>();
        final withMesh = [
          for (final n in nodes)
            if (n['mesh'] != null) n,
        ];
        // Every mesh node says it.
        for (final n in withMesh) {
          expect(
            (n['extras'] as Map?)?['depthBias'],
            isA<double>(),
            reason: '$why ${n['name']}',
          );
        }
        double bias(Map n) =>
            ((n['extras'] as Map)['depthBias'] as num).toDouble();
        final byName = {for (final n in withMesh) n['name'] as String: n};
        final c = await instantiateFacet(model);
        try {
          final stage = <String, double>{};
          final movers = <double>[];
          void walk(Node n) {
            if (n.mesh != null) {
              if (n.name.startsWith('move:')) {
                movers.add(n.depthBias);
              } else if (_fileName(n.name) case final f?) {
                stage[f] = n.depthBias;
              }
            }
            n.children.forEach(walk);
          }

          walk(c.root);
          expect(stage, isNotEmpty);
          // The stage's own, part for part (it is not all zero: glasses,
          // the hat, the hair and the hems are ahead).
          expect(stage.values.where((b) => b != 0), isNotEmpty, reason: why);
          for (final e in stage.entries) {
            final n = byName[e.key];
            expect(n, isNotNull, reason: '$why ${e.key}');
            expect(bias(n!), closeTo(e.value, 1e-4), reason: '$why ${e.key}');
          }
          // The moving parts, in order.
          final fileMovers = [
            for (final n in withMesh)
              if ((n['extras'] as Map)['mover'] != null) bias(n),
          ];
          expect(fileMovers.length, movers.length, reason: why);
          for (final (i, b) in movers.indexed) {
            expect(fileMovers[i], closeTo(b, 1e-4), reason: why);
          }
          if (what == 'layered') expect(movers, isNotEmpty, reason: why);
          // The hand shapes the stage keeps off the figure: the body's.
          for (final n in withMesh) {
            final name = n['name'] as String;
            if (name.startsWith('mesh_hand_') && !stage.containsKey(name)) {
              expect(bias(n), stage['mesh_body'], reason: '$why $name');
            }
          }
        } finally {
          c.dispose();
        }
      }
    });
  }
}
