// Cloth markers (EXPORTS.md, Cloth markers; lib/src/cloth_markers.dart):
// a character in a long skirt, a long coat or tassets carries, in its
// exported .glb, how well the cloth works in each move: every move where
// a leg shows through it, or where it stands off the floor kneeling, with
// why and by how much. Read back from the file a game gets.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/brush_clips.dart' show brushSizeOf;
import 'package:character_creator/src/cloth_markers.dart';
import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

final _looks = <String, CharacterDesign Function(CharacterDesign)>{
  'long skirt': (d) => d.copyWith(bottom: 'skirt_long_flowy'),
  'long coat': (d) => d.copyWith(outer: 'coat_long', outerOpen: false),
  'tassets': (d) => d.copyWith(bottom: 'armour_tassets'),
};

Map<String, Object?> _json(Uint8List g) {
  final len = ByteData.sublistView(g).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(g.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

/// The block as a file holds it (through JSON).
Map<String, Object?> _block(CharacterDesign d, {bool all = false}) {
  final model = FacetModel.build(d.toSpec(), FacetLook.ps1);
  final out = clothMarkers(
    model,
    glbMoveIds(all: all, loadout: designLoadout(d), brush: brushSizeOf(d)),
    mini: d.body == 'kid',
  );
  return jsonDecode(jsonEncode(out)) as Map<String, Object?>;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('no hanging cloth: no cloth markers', () {
    expect(_block(equipBases[1].$2), isEmpty);
  });

  // Every base in each look: the block is there, every move it lists has
  // a reason with its mm over the cut-off, and its marker is the worst of
  // its reasons.
  for (final (name, base) in equipBases) {
    for (final MapEntry(key: look, value: dress) in _looks.entries) {
      test('$name, $look: every marker has its reason', () {
        final d = dress(base);
        final watch = Stopwatch()..start();
        final block = _block(d)['clothMarkers'] as Map?;
        expect(block, isNotNull, reason: 'a block');
        expect(block!['version'], 'cloth-markers/1');
        expect(block['blocks'], false);
        final cut = block['cutoffs'] as Map;
        final moves = block['moves'] as Map;
        expect(block['checked'], greaterThan(50));
        final lines = <String>[];
        for (final MapEntry(key: id, value: m) in moves.entries) {
          final conflicts = ((m as Map)['conflicts'] as List).cast<Map>();
          expect(conflicts, isNotEmpty, reason: '$id');
          var red = false;
          for (final c in conflicts) {
            final mm = c['mm'] as int;
            expect(c['says'], contains('$mm mm'), reason: '$id');
            expect(c['time'], isA<num>());
            switch (c['code']) {
              case 'legThroughCloth':
                expect(mm, greaterThan(cut['clearMm'] as int));
                expect(
                  c['level'],
                  mm > (cut['yellowMm'] as int) ? 'red' : 'yellow',
                  reason: '$id $mm',
                );
                expect(
                  c['part'],
                  matches(RegExp(r'^(left|right) (knee|thigh|shin)$')),
                );
              case 'clothOffFloor':
                expect(mm, greaterThan(cut['offFloorMm'] as int));
                expect(c['level'], 'yellow');
              default:
                fail('$id: ${c['code']}');
            }
            red = red || c['level'] == 'red';
            lines.add('  $id: ${c['level']} ${c['code']} $mm mm');
          }
          expect(m['marker'], red ? 'red' : 'yellow', reason: '$id');
        }
        // (standing still, nothing shows)
        expect(moves.containsKey('idle'), isFalse);
        // ignore: avoid_print
        print(
          '$name, $look: ${moves.length} of ${block['checked']} moves '
          'marked (${watch.elapsedMilliseconds} ms)\n${lines.join('\n')}',
        );
      });
    }
  }

  // What a game gets: the block in the exported .glb is that of the
  // character's own moves.
  test('long coat: the markers are in the exported .glb', () {
    final d = junoDesign.copyWith(outer: 'coat_long', outerOpen: false);
    final glb = facetGlbJob((d.toJson(), FacetLook.ps1.index));
    final extras = _json(glb)['extras']! as Map;
    final block = extras['clothMarkers'] as Map?;
    expect(block, isNotNull);
    expect(block, _block(d)['clothMarkers']);
    expect((block!['moves'] as Map), isNotEmpty);
    // (the plain character's file has none)
    final plain = facetGlbJob((junoDesign.toJson(), FacetLook.ps1.index));
    expect((_json(plain)['extras']! as Map).containsKey('clothMarkers'), false);
  }, timeout: const Timeout(Duration(minutes: 20)));
}
