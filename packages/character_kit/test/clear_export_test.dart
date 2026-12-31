// See-through parts in the character .glb (EXPORTS.md, See-through
// parts): the stage draws clear plastic and glass with engine3d's
// `Surface.clear` (the tint filters what is behind, a milky cover, rims,
// glints) in the part's tint, over its page (jewellery, a glass hat, a
// see-through jacket's picture) or plain (lenses, glass plates). The
// file's material for each says the same: the tint as baseColorFactor,
// the page the stage shows through it as baseColorTexture, and the look's
// numbers in extras.clear. Every base.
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

/// Everything that can be see-through, see-through.
CharacterDesign _allClear(CharacterDesign d) => d.copyWith(
  bottom: 'armour_tassets',
  accessories: {
    ...d.accessories,
    PartSlot.head: 'armour_sallet',
    PartSlot.face: 'face_round_wood',
    PartSlot.ears: 'ear_big_hoop',
    PartSlot.wrists: 'wrist_beads',
  },
  clear: {
    'head': 'glass.cobalt',
    'face': 'glass.ruby',
    'ears': 'plastic.green',
    'wrists': 'glass.clear',
    CharacterDesign.bottomClear: 'glass.amber',
  },
);

/// The see-through jacket.
CharacterDesign _jacket(CharacterDesign d) => d.copyWith(
  outer: 'jacket_clear_vinyl',
  clear: {CharacterDesign.outerClear: 'plastic.pink'},
);

Iterable<Surface> _surfaces(Node n) sync* {
  if (n.material != null) yield n.material!;
  for (final p in n.parts ?? const <(int, int, Surface)>[]) {
    yield p.$3;
  }
  for (final c in n.children) {
    yield* _surfaces(c);
  }
}

void main() {
  for (final (base, d) in _bases()) {
    test('$base: see-through parts in the file as on the stage', () async {
      for (final (what, design, names) in [
        (
          'all clear',
          _allClear(d),
          ['clear_head', 'clear_face', 'clear_ears', 'clear_wrists'],
        ),
        ('jacket', _jacket(d), [clearLayerPart]),
      ]) {
        final why = '$base, $what';
        final model = FacetModel.build(design.toSpec());
        final info = exportFacetGlbInfo(model, faces: false);
        final json = info.json;
        final materials = (glbJsonWithoutShadow(json)['materials']! as List)
            .cast<Map>();
        final textures = (json['textures']! as List).cast<Map>();
        final c = await instantiateFacet(model);
        try {
          final stage = {for (final s in _surfaces(c.root)) s.name: s};
          final pageOf = {
            stage['body']!.texture: 'body',
            if (stage['gear']?.texture != null) stage['gear']!.texture: 'gear',
          };
          final fileNames = [
            for (final m in materials)
              if (m['alphaMode'] == 'BLEND') m['name'],
          ];
          expect(fileNames, containsAll(names), reason: why);
          if (what == 'all clear') {
            expect(fileNames, contains('clear_bottom'), reason: why);
          }
          for (final m in materials) {
            if (m['alphaMode'] != 'BLEND') continue;
            final name = m['name'] as String;
            final s =
                stage[name == clearLayerPart
                    ? clearLayerPart
                    : name.replaceFirst('clear_', 'clear ')]!;
            final look = s.clear!;
            final clear = (m['extras'] as Map?)?['clear'] as Map?;
            expect(clear, isNotNull, reason: '$why $name');
            // The look's numbers, as the stage draws it.
            expect(
              [clear!['tint'], clear['cover'], clear['edge'], clear['shine']],
              [look.tint, look.cover, look.edge, look.shine],
              reason: '$why $name',
            );
            // Its tint.
            final rgb = [
              for (final sh in const [16, 8, 0]) ((s.color >> sh) & 255) / 255,
            ];
            final pbr = m['pbrMetallicRoughness'] as Map;
            for (var k = 0; k < 3; k++) {
              // (Linear, as glTF has it.)
              expect(
                (pbr['baseColorFactor'] as List)[k],
                closeTo(
                  linearChannel((s.color >> const [16, 8, 0][k]) & 255),
                  1e-9,
                ),
                reason: '$why $name',
              );
              expect(
                (clear['color'] as List)[k],
                closeTo(rgb[k], 1e-3),
                reason: '$why $name',
              );
            }
            expect(
              clear['kind'],
              name == clearLayerPart
                  ? clearLayerTint(model.spec).kind.name
                  : clearTint(model.spec.clear[name.substring(6)])!.kind.name,
              reason: '$why $name',
            );
            // The page the stage shows through it, or plain.
            final page = s.texture == null ? null : pageOf[s.texture];
            expect(clear['page'], page, reason: '$why $name');
            final tex = pbr['baseColorTexture'] as Map?;
            expect(
              tex == null
                  ? null
                  : textures[tex['index'] as int]['name'] as String,
              page,
              reason: '$why $name',
            );
          }
          // engine3d's reader draws them as the stage does.
          final loaded = await loadGltfModel(info.bytes, name: 'x');
          final read = {
            for (final s in _surfaces(loaded.node))
              if (s.clear != null) s.name: s,
          };
          for (final name in names) {
            final s =
                stage[name == clearLayerPart
                    ? clearLayerPart
                    : name.replaceFirst('clear_', 'clear ')]!;
            final r = read[name]!;
            expect(
              [r.clear!.tint, r.clear!.cover, r.clear!.edge, r.clear!.shine],
              [s.clear!.tint, s.clear!.cover, s.clear!.edge, s.clear!.shine],
              reason: '$why $name',
            );
            expect(r.color & 0xFFFFFF, s.color & 0xFFFFFF, reason: why);
            expect(r.texture != null, s.texture != null, reason: why);
          }
        } finally {
          c.dispose();
        }
      }
    });
  }
}
