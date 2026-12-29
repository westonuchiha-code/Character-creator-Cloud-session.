// The small and far-stretched bodies' files say they are for background
// characters (EXPORTS.md, `fitMarkers.body`); no other body's does.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart' show RealisticDesign;
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

void main() {
  test('only the small and far-stretched bodies are marked for NPCs', () {
    const marked = {
      'Mini frame, small': 'small',
      'Mini frame': 'small',
      'Mini frame, big': 'small',
      'Extreme sliders, short': 'veryShort',
      'Extreme sliders, tall': 'veryTall',
    };
    expect(equipBases.map((b) => b.$1), containsAll(marked.keys));
    for (final (name, design) in equipBases) {
      final body = bodyUseExtras(design.toJson());
      if (!marked.containsKey(name)) {
        expect(body, isNull, reason: name);
        continue;
      }
      expect(body!['use'], 'npc', reason: name);
      expect(body['blocks'], isFalse, reason: name);
      expect((body['conflicts']! as List).single['code'], marked[name]);
    }
  });

  test('a realistic body at the far ends is marked too, in its .glb', () {
    Object? body(Proportions p) {
      final glb = realisticPreviewJob(RealisticDesign(proportions: p).toJson());
      final size = ByteData.sublistView(glb).getUint32(12, Endian.little);
      final json = jsonDecode(utf8.decode(glb.sublist(20, 20 + size))) as Map;
      final extras = (json['asset'] as Map)['extras'] ?? json['extras'];
      return ((extras as Map)['fitMarkers'] as Map?)?['body'];
    }

    expect(body(const Proportions()), isNull);
    final tall = body(
      const Proportions(height: Proportions.max, legs: Proportions.max),
    );
    expect((tall! as Map)['use'], 'npc');
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('a written .glb carries it, beside its other markers', () {
    Map<String, Object?>? markers(String name) {
      final design = equipBases.firstWhere((b) => b.$1 == name).$2;
      final glb = facetGlbJob((design.toJson(), FacetLook.ps1.index));
      final size = ByteData.sublistView(glb).getUint32(12, Endian.little);
      final json = jsonDecode(utf8.decode(glb.sublist(20, 20 + size))) as Map;
      return ((json['asset'] as Map)['extras'] ?? json['extras'])?['fitMarkers']
          as Map<String, Object?>?;
    }

    final mini = markers('Mini frame')!;
    expect((mini['body']! as Map)['use'], 'npc');
    expect(mini['moves'], isNotNull);
    expect(markers('Small frame')?['body'], isNull);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
