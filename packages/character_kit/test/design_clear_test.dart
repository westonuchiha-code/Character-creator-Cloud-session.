// Taking things off a design through CharacterDesign.copyWith: null
// empties a field that can be empty, leaving it out keeps it. Checked in
// the design, its file, the model built from it and the exported .glb,
// on every body.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every body at small, its own and big size, and one with every slider
/// at either end.
final _bases = <(String, CharacterDesign)>[
  for (final body in facetBaseDesigns)
    for (final (size, p) in const [
      ('small', Proportions(height: 0.88, build: 0.88)),
      ('its own size', Proportions()),
      ('big', Proportions(height: 1.1, build: 1.15)),
    ])
      ('${body.body}, $size', body.copyWith(proportions: p)),
  (
    'lean, extreme sliders, tall',
    keiDesign.copyWith(
      proportions: const Proportions(
        height: Proportions.max,
        head: Proportions.min,
        legs: Proportions.max,
        shoulders: Proportions.max,
        build: Proportions.min,
      ),
      tweaks: const BodyTweaks(
        torsoWidth: 1,
        torsoLength: 1,
        hips: -1,
        armWidth: -1,
        armLength: 1,
        hands: 1,
        legWidth: -1,
        feet: 1,
        neckLength: 1,
        neckWidth: -1,
      ),
    ),
  ),
  (
    'kid, extreme sliders, short',
    boDesign.copyWith(
      proportions: const Proportions(
        height: Proportions.min,
        head: Proportions.max,
        legs: Proportions.min,
        shoulders: Proportions.min,
        build: Proportions.max,
      ),
      tweaks: const BodyTweaks(
        torsoWidth: -1,
        torsoLength: -1,
        hips: 1,
        armWidth: 1,
        armLength: -1,
        hands: -1,
        legWidth: 1,
        feet: -1,
        neckLength: -1,
        neckWidth: 1,
      ),
    ),
  ),
];

/// Outerwear of each kind: an id, whether it is worn open, and the parts
/// of the model that are its own (zipped, it is the body itself).
const _worn = <(String, bool, List<String>)>[
  ('jacket_track_stripe', true, ['outer']),
  ('jacket_track_stripe', false, []),
  ('jacket_clear_vinyl', false, [clearLayerPart, clearLayerTrimPart]),
];

const _outerParts = ['outer', clearLayerPart, clearLayerTrimPart];

/// What [s] wears on its torso, by id: the top (a zipped jacket is built
/// as the top itself), an open jacket's shell, a see-through layer.
List<String> _garments(FacetSpec s) => [
  ?s.topPart,
  ?s.outerPart,
  ?s.clearLayer?.part,
];

CharacterDesign _reload(CharacterDesign d) =>
    CharacterDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));

/// The names of the nodes of [bytes] that have a mesh, read back.
Future<Set<String>> _meshNodes(List<int> bytes) async {
  final model = await loadGltfModel(Uint8List.fromList(bytes), name: 'x');
  final names = <String>{};
  void walk(Node n) {
    if (n.mesh != null) names.add(n.name);
    n.children.forEach(walk);
  }

  walk(model.node);
  return names;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every body type is among the bases', () {
    expect(
      {for (final (_, d) in _bases) d.body},
      {for (final p in FacetParts.inSlot(PartSlot.body)) p.id},
    );
  });

  for (final (who, base) in _bases) {
    test('$who: outerwear taken off with copyWith is gone', () async {
      final before = base.copyWith(top: 'tee_boxy_oversized');
      expect(before.outer, isNull);
      final plain = FacetModel.build(before.toSpec(), FacetLook.ps1);
      final plainGlb = exportFacetGlb(plain, design: before.toJson());

      for (final (id, open, parts) in _worn) {
        final what = '$id${open ? ', open' : ''}';
        final on = before.copyWith(outer: id, outerOpen: open);
        expect(on.outer, id, reason: what);
        // Left out, it stays on.
        expect(on.copyWith(name: 'Someone').outer, id, reason: what);
        final worn = FacetModel.build(on.toSpec(), FacetLook.ps1);
        expect(_garments(worn.spec), contains(id), reason: what);
        expect(worn.parts.keys, containsAll(parts), reason: what);
        expect(worn.bodyPage, isNot(plain.bodyPage), reason: what);
        final wornNodes = await _meshNodes(
          exportFacetGlb(worn, design: on.toJson()),
        );
        expect(
          wornNodes,
          containsAll([for (final p in parts) 'mesh_$p']),
          reason: what,
        );

        final off = on.copyWith(outer: null);
        expect(off.outer, isNull, reason: what);
        expect(off.toJson().containsKey('outer'), isFalse, reason: what);
        // (Nothing else goes with it.)
        expect(off.toJson(), before.toJson(), reason: what);
        final back = _reload(off);
        expect(back.outer, isNull, reason: what);
        expect(back.toJson(), off.toJson(), reason: what);

        for (final d in [off, back]) {
          expect(d.validate(), isEmpty, reason: what);
          final m = FacetModel.build(d.toSpec(), FacetLook.ps1);
          expect(_garments(m.spec), ['tee_boxy_oversized'], reason: what);
          expect(m.spec.outer, isEmpty, reason: what);
          expect(m.spec.clearLayer, isNull, reason: what);
          for (final p in _outerParts) {
            expect(m.parts.keys, isNot(contains(p)), reason: what);
          }
          expect(m.parts.keys, plain.parts.keys, reason: what);
          expect(m.triangleCount, plain.triangleCount, reason: what);
          expect(m.bodyPage, plain.bodyPage, reason: what);

          final glb = exportFacetGlb(m, design: d.toJson());
          expect(
            CharacterDesign.fromJson(glbDesign(glb)).outer,
            isNull,
            reason: what,
          );
          final nodes = await _meshNodes(glb);
          expect(nodes, contains('mesh_body'), reason: what);
          for (final p in _outerParts) {
            expect(nodes, isNot(contains('mesh_$p')), reason: what);
          }
          // The file of one who never wore it.
          expect(glb, plainGlb, reason: what);
        }
      }
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  test('every field that can be empty: null empties it, left out keeps it', () {
    final full = junoDesign.copyWith(
      print: 'a',
      backPrint: 'b',
      allOver: 'c',
      treatment: 'd',
      sleevePrint: 'e',
      backName: 'f',
      number: '7',
      outer: 'jacket_track_stripe',
    );
    final emptied = <String, CharacterDesign>{
      'print': full.copyWith(print: null),
      'backPrint': full.copyWith(backPrint: null),
      'allOver': full.copyWith(allOver: null),
      'treatment': full.copyWith(treatment: null),
      'sleevePrint': full.copyWith(sleevePrint: null),
      'backName': full.copyWith(backName: null),
      'number': full.copyWith(number: null),
      'outer': full.copyWith(outer: null),
    };
    final all = full.toJson();
    expect(full.copyWith().toJson(), all);
    for (final MapEntry(key: field, value: d) in emptied.entries) {
      expect(all[field], isNotNull, reason: field);
      expect(d.toJson(), {
        for (final e in all.entries)
          // (Whether outerwear is open is only saved with some on.)
          if (e.key != field && !(field == 'outer' && e.key == 'outerOpen'))
            e.key: e.value,
      }, reason: field);
      expect(_reload(d).toJson(), d.toJson(), reason: field);
    }
  });
}
