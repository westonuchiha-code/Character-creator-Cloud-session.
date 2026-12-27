// The equip set (apps/character_creator/EXPORTS.md, "Equip set"): a
// player's bare body and every garment of the outfits picked fitted to
// it, each its own .glb, with equip.json listing them. On every body and
// size: every file is listed and every listed file is there; the pieces
// that bend are skinned to the body's own skeleton (the same joints and
// swaying bones, in the same place); put on, each piece lands exactly
// where its piece is built; attached ones go on the body's attach
// points; the zones, layers, hem ends and clashes say what the pieces
// do; engine3d reads every file back.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'bare_body_test.dart' show bareBases;

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

/// The values of accessor [i].
List<num> _read(Map<String, Object?> json, Uint8List glb, int i) {
  final acc = (json['accessors']! as List)[i] as Map;
  final view = (json['bufferViews']! as List)[acc['bufferView'] as int] as Map;
  final bd = ByteData.sublistView(glb);
  final jsonLen = bd.getUint32(12, Endian.little);
  final bin = 20 + jsonLen + 8 + (view['byteOffset'] as int);
  final n =
      (acc['count'] as int) *
      switch (acc['type']) {
        'SCALAR' => 1,
        'VEC2' => 2,
        'VEC3' => 3,
        _ => 4,
      };
  return switch (acc['componentType']) {
    5126 => [
      for (var k = 0; k < n; k++) bd.getFloat32(bin + k * 4, Endian.little),
    ],
    5123 => [
      for (var k = 0; k < n; k++) bd.getUint16(bin + k * 2, Endian.little),
    ],
    5125 => [
      for (var k = 0; k < n; k++) bd.getUint32(bin + k * 4, Endian.little),
    ],
    _ => [for (var k = 0; k < n; k++) glb[bin + k]],
  };
}

/// Each node's place in the bind pose (its parents' added), by name.
Map<String, Vector3> _places(Map<String, Object?> json) {
  final nodes = (json['nodes']! as List).cast<Map>();
  final out = <String, Vector3>{};
  void walk(int i, Vector3 at) {
    final n = nodes[i];
    final t = (n['translation'] as List?)?.cast<num>() ?? const [0, 0, 0];
    final here =
        at + Vector3(t[0].toDouble(), t[1].toDouble(), t[2].toDouble());
    out[n['name']! as String] = here;
    for (final c in (n['children'] as List?)?.cast<int>() ?? const <int>[]) {
      walk(c, here);
    }
  }

  walk(0, Vector3.zero());
  return out;
}

/// The skin's joints' names.
List<String> _skinJoints(Map<String, Object?> json) {
  final nodes = (json['nodes']! as List).cast<Map>();
  final skin = (json['skins']! as List).first as Map;
  return [
    for (final j in (skin['joints']! as List).cast<int>())
      nodes[j]['name']! as String,
  ];
}

/// A triangle's corners as a key (half-millimetre steps, any order).
String _key(List<double> c) {
  final pts = [
    for (var k = 0; k < 3; k++)
      '${(c[k * 3] * 2000).round()},${(c[k * 3 + 1] * 2000).round()},'
          '${(c[k * 3 + 2] * 2000).round()}',
  ]..sort();
  return pts.join('|');
}

/// Every triangle of [glb] as it is put on a body whose nodes are at
/// [body] (a skinned piece is in the body's own space already; an
/// attached one sits on its attach node).
List<String> _putOn(Uint8List glb, Map<String, Vector3> body) {
  final json = _json(glb);
  final nodes = (json['nodes']! as List).cast<Map>();
  final out = <String>[];
  for (final n in nodes) {
    if (n['mesh'] == null) continue;
    final attach = (n['extras'] as Map?)?['attach'] as String?;
    final o = attach == null ? Vector3.zero() : body[attach]!;
    final mesh = (json['meshes']! as List)[n['mesh'] as int] as Map;
    for (final p in (mesh['primitives']! as List).cast<Map>()) {
      final pos = _read(json, glb, (p['attributes'] as Map)['POSITION'] as int);
      final idx = _read(json, glb, p['indices'] as int);
      for (var t = 0; t < idx.length; t += 3) {
        out.add(
          _key([
            for (var c = 0; c < 3; c++)
              for (var a = 0; a < 3; a++)
                pos[idx[t + c].toInt() * 3 + a].toDouble() +
                    (a == 0
                        ? o.x
                        : a == 1
                        ? o.y
                        : o.z),
          ]),
        );
      }
    }
  }
  return out;
}

/// Every triangle of [p] as it is built.
List<String> _built(EquipPiece p) {
  final m = p.mesh.mesh;
  return [
    for (var t = 0; t < m.triangleCount; t++)
      _key([
        for (var c = 0; c < 3; c++)
          for (var a = 0; a < 3; a++)
            m.positions[m.indices[t * 3 + c] * 3 + a].toDouble(),
      ]),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final cast = {for (final d in castDesigns) d.name: d};
  // Outfits with the tricky ones: a see-through jacket, a zipped jacket,
  // low shorts, trousers into boots, a hoodie and a hat over the hair.
  final outfits = [
    cast['Lima']!,
    cast['Frost']!.copyWith(outerOpen: false),
    cast['Clem']!,
    cast['Root']!.copyWith(
      bottom: 'jeans_baggy_wide',
      shoes: 'shoe_work_boot_timber',
    ),
    keiDesign.copyWith(
      name: 'Hooded',
      top: 'hoodie_two_tone',
      outer: 'jacket_track_stripe',
      outerOpen: true,
      accessories: {PartSlot.head: 'hat_beanie_cuff'},
    ),
  ];

  test('no outfit comes out bare: clothes cut for one build have a stand-in '
      'every build can wear, and the set names it', () {
    for (final player in facetBaseDesigns) {
      final others = [
        for (final d in facetBaseDesigns)
          if (d.name != player.name) d,
      ];
      final index = exportEquipSet(player, outfits: others).index;
      final items = {
        for (final i in (index['items']! as List).cast<Map>()) i['id']: i,
      };
      for (final o in (index['outfits']! as List).cast<Map>()) {
        final slots = {for (final id in o['items'] as List) items[id]!['slot']};
        expect(
          slots,
          containsAll([pieceTop, pieceBottoms, pieceFeet]),
          reason: '${player.name} as ${o['name']}',
        );
        expect([
          for (final id in o['items'] as List) items[id]!['part'],
        ], isNot(anyElement(startsWith('under_'))));
      }
      final skipped = (index['skipped']! as List).cast<Map>();
      // (A top and a bottom from each: their shoes fit every body.)
      expect(skipped, hasLength(4), reason: player.name);
      expect({for (final s in skipped) s['slot']}, {pieceTop, pieceBottoms});
      for (final s in skipped) {
        final worn = (index['outfits']! as List).cast<Map>().firstWhere(
          (o) => o['name'] == s['from'],
        )['items'];
        expect(s['instead'], isNotEmpty, reason: '${player.name} $s');
        expect(worn, containsAll(s['instead'] as List));
      }
    }
    // A stand-in fits every build, and is the colour of what it replaces.
    for (final e in equipStandIns.entries) {
      for (final w in e.value.wear.entries) {
        final part = switch (w.key) {
          'bottom' => FacetParts.bottom(w.value),
          'shoes' => FacetParts.shoes(w.value),
          _ => FacetParts.top(w.value),
        };
        expect(part?.fits, isEmpty, reason: '${e.key} ${w.value}');
      }
    }
    final juno = equipFitted(junoDesign, keiDesign);
    expect(juno.top, 'sweat_crewneck_raglan');
    expect(juno.colors[ColorChannel.top], keiDesign.colors[ColorChannel.top]);
    // The outfit's own jacket stays, in its own colours.
    final jacket = keiDesign.copyWith(outer: 'coat_long', top: 'pufferVest');
    expect(equipFitted(junoDesign, jacket).outer, 'coat_long');
  });

  test('an equip set on every body: listed, skinned, in place', () async {
    for (final (base, player) in bareBases()) {
      final set = exportEquipSet(player, outfits: outfits);
      final index = set.index;
      final files = set.files;
      expect(index['kind'], 'equip_set', reason: base);
      expect(index['version'], 1);
      expect(index['slots'], equipSetSlots);
      expect(index['hemEnds'], pieceHemEnds);
      expect((index['layers']! as List).length, pieceLayerGap.length);
      expect(jsonDecode(utf8.decode(files[equipSetFile]!)), index);

      // ---- the bare body.
      final body = index['body']! as Map;
      final bodyGlb = files[body['file']]!;
      expect(body['bytes'], bodyGlb.length);
      final bodyJson = _json(bodyGlb);
      final bodyExtras = bodyJson['extras']! as Map;
      expect(bodyExtras['kind'], 'character');
      expect(bodyExtras['equipSet'], equipSetFile);
      expect(body['zones'], bareZoneNames, reason: base);
      expect(body['underclothes'], Underclothes.boxerShorts.name);
      final bodyNodes = _places(bodyJson);
      final bodySkin = _skinJoints(bodyJson);
      expect(bodyNodes.containsKey('mesh_hair'), isTrue, reason: base);
      await loadGltfModel(bodyGlb, name: 'body');

      // ---- every file listed, every listed file there.
      final listed = <String>{
        equipSetFile,
        body['file']! as String,
        for (final f in ((body['sidecars'] as Map?) ?? const {}).values)
          (f as Map)['file']! as String,
      };
      final items = (index['items']! as List).cast<Map>();
      final ids = {for (final i in items) i['id']};
      expect(ids.length, items.length, reason: '$base: ids are unique');
      for (final i in items) {
        final id = i['id']! as String;
        void file(Map f) {
          final path = f['file']! as String;
          listed.add(path);
          expect(files[path], isNotNull, reason: '$base $path');
          expect(f['bytes'], files[path]!.length, reason: '$base $path');
        }

        file(i);
        if (i['hemEnds'] case final Map ends) {
          expect(i['slot'], pieceBottoms);
          expect(ends.keys.toSet(), pieceHemEnds.toSet(), reason: id);
          for (final f in ends.values) {
            file(f as Map);
          }
        }
        if (i['hair'] case final Map hair) {
          file(hair);
          expect(hair['replaces'], 'mesh_hair');
        }
        expect(equipSetSlots, contains(i['slot']), reason: id);
        expect(id.startsWith('${i['slot']}/'), isTrue, reason: id);
        expect(i['layer'], inInclusiveRange(0, pieceLayerGap.length - 1));
        for (final z in [...i['hides']! as List, ...i['covers']! as List]) {
          expect(bareZoneNames, contains(z), reason: '$id hides $z');
        }
        for (final c in i['clashesWith']! as List) {
          expect(c == clashBody || ids.contains(c), isTrue, reason: '$id $c');
        }
        if (equipHoodParts.contains(i['part'])) {
          expect(i['hood'], equipHoodOver, reason: id);
          expect(i['hoodNode'], equipHoodNode, reason: id);
          final glb = _json(files[i['file']]!);
          expect(
            [for (final n in (glb['nodes']! as List).cast<Map>()) n['name']],
            contains(equipHoodNode),
            reason: id,
          );
        }
        // (A top's hood over each jacket of the set.)
        if (i['hoodOver'] case final Map over) {
          expect(i['slot'], pieceTop, reason: id);
          for (final e in over.entries) {
            expect(ids, contains(e.key), reason: '$id over ${e.key}');
            file(e.value as Map);
          }
        }
        if (i['slot'] == pieceFeet) {
          expect(pieceHemEnds, contains(i['hem']), reason: id);
        }
      }
      expect(files.keys.toSet(), listed, reason: '$base: nothing unlisted');
      for (final o in (index['outfits']! as List).cast<Map>()) {
        for (final id in o['items']! as List) {
          expect(ids, contains(id), reason: '$base ${o['name']}');
        }
      }
      expect(
        (index['outfits']! as List).length,
        1 + outfits.length,
        reason: base,
      );

      // ---- each piece file: the body's skeleton, or its attach points.
      for (final path in files.keys) {
        if (!path.endsWith('.glb') || path == body['file']) continue;
        final glb = files[path]!;
        final json = _json(glb);
        final x = json['extras']! as Map;
        expect(x['kind'], 'equip_piece', reason: path);
        expect(x['sizedFor'], player.name);
        expect(x['size'], isNotNull);
        expect((x['design']! as Map)['character'], isNotNull);
        if (x['mount'] == 'attach') {
          expect(json['skins'], isNull, reason: path);
          for (final a in x['attach']! as List) {
            expect(facetAttachNames, contains(a), reason: path);
            expect(bodyNodes.containsKey(a), isTrue);
          }
        } else {
          expect(_skinJoints(json), bodySkin, reason: '$base $path');
          final places = _places(json);
          for (final j in bodySkin) {
            expect(
              (places[j]! - bodyNodes[j]!).length,
              lessThan(1e-4),
              reason: '$base $path $j',
            );
          }
        }
        await loadGltfModel(glb, name: path);
      }

      // ---- put on, the player's own pieces land where they are built.
      final own = (index['outfits']! as List).cast<Map>().first;
      for (final id in own['items']! as List) {
        final i = items.firstWhere((e) => e['id'] == id);
        final slot = i['slot']! as String;
        final ends = (i['hemEnds'] as Map?)?.cast<String, Map>() ?? {};
        final made = [
          if (ends.isEmpty) (i['file']! as String, equipPiece(player, slot)!),
          for (final e in ends.entries)
            (e.value['file']! as String, equipPiece(player, slot, hem: e.key)!),
        ];
        for (final (file, piece) in made) {
          final put = _putOn(files[file]!, bodyNodes)..sort();
          final built = _built(piece)..sort();
          expect(put, built, reason: '$base $file');
        }
      }

      // ---- trousers have three ends; a hat over the hair brings its
      // hair (the hooded outfit's beanie).
      final hooded = (index['outfits']! as List).cast<Map>().last;
      final beanie = items.firstWhere(
        (i) =>
            (hooded['items']! as List).contains(i['id']) &&
            i['slot'] == PartSlot.head.name,
      );
      expect(beanie['hair'], isNotNull, reason: base);
      // (And its hoodie's hood over its jacket's collar.)
      Map? worn(String slot) => items
          .where(
            (i) =>
                (hooded['items']! as List).contains(i['id']) &&
                i['slot'] == slot,
          )
          .firstOrNull;
      final hoodie = worn(pieceTop), jacket = worn(pieceOuter);
      if (hoodie?['part'] == 'hoodie_two_tone' && jacket != null) {
        expect(
          (hoodie!['hoodOver']! as Map).keys,
          contains(jacket['id']),
          reason: base,
        );
      }
      final jeans = items.firstWhere(
        (i) => i['part'] == 'jeans_baggy_wide',
        orElse: () => const {},
      );
      if (jeans.isNotEmpty) {
        final ends = (jeans['hemEnds']! as Map).cast<String, Map>();
        expect(
          ends[hemInside]!['file'],
          isNot(ends[hemOver]!['file']),
          reason: '$base: tucked in is its own cut',
        );
      }
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
