// Blood on characters and the prints of their feet: in the exported files
// of both creators, their garments and the standalone sets, read back.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/blood_files.dart';
import 'package:character_creator/src/blood_layer.dart';
import 'package:character_creator/src/game_pack/equip_set.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:vfx_kit/vfx_kit.dart' show PrintLevel, bodyBloods, bodyDamages;

import 'every_option_walk.dart' show glbBinOf, glbHeadOf;

Map<String, Object?> _json(Uint8List glb) {
  final d = ByteData.sublistView(glb);
  expect(d.getUint32(8, Endian.little), glb.length);
  final n = d.getUint32(12, Endian.little);
  return (jsonDecode(utf8.decode(glb.sublist(20, 20 + n))) as Map).cast();
}

/// The blood layer as a game finds it in [glb].
void _check(Uint8List glb, BloodWear worn, {required String shoe}) {
  final j = _json(glb), blood = (j['extras']! as Map)['blood']! as Map;
  final looks = blood['looks']! as Map;
  expect(looks.keys, [for (final b in bodyBloods) b.id]);
  final materials = j['materials']! as List, meshes = j['meshes']! as List;
  for (final l in looks.values.cast<Map>()) {
    final m = materials[l['material'] as int] as Map;
    final t = (m['pbrMetallicRoughness'] as Map)['baseColorTexture'] as Map;
    expect((t['index'], t['texCoord']), (l['texture'], 1));
  }
  expect(blood['worn'], worn.toJson());
  final on = materials.firstWhere((m) => (m as Map)['name'] == 'blood_worn');
  expect((on as Map)['alphaMode'], 'BLEND');
  final factor = (on['pbrMetallicRoughness'] as Map)['baseColorFactor'] as List;
  expect(factor.last, worn.opacity);
  final accessors = j['accessors']! as List;
  for (final name in blood['meshes']! as List) {
    final m = meshes.firstWhere((m) => (m as Map)['name'] == name) as Map;
    for (final p in (m['primitives'] as List).cast<Map>()) {
      final a = p['attributes'] as Map;
      int count(String k) => (accessors[a[k] as int] as Map)['count'] as int;
      for (final k in a.keys.cast<String>()) {
        expect(count(k), count('POSITION'), reason: '$name $k');
      }
      expect(a, contains('TEXCOORD_1'), reason: '$name');
    }
    expect(
      meshes.where((c) => (c as Map)['name'] == '$name$bloodCoverSuffix'),
      hasLength(1),
    );
  }
  final feet = (j['extras']! as Map)['footprints']! as Map;
  expect(feet['shoe'], shoe);
  expect((feet['prints'] as Map).keys, [
    for (final l in PrintLevel.values) l.name,
  ]);
  for (final p in (feet['prints'] as Map).values.cast<Map>()) {
    expect(p.keys, ['left_foot', 'right_foot']);
  }
}

/// Each mesh's drawn corners, in order: where each is and its first
/// texture coordinates (its number in the mesh's list left out).
Map<String, List<double>> _faces(Uint8List glb) {
  final j = glbHeadOf(glb), bin = ByteData.sublistView(glbBinOf(glb));
  final views = (j['bufferViews']! as List).cast<Map>();
  final accessors = (j['accessors']! as List).cast<Map>();
  num at(int accessor, int i, int part, int parts) {
    final a = accessors[accessor], v = views[a['bufferView']! as int];
    final small = a['componentType'] == 5123;
    final size = small ? 2 : 4;
    final stride = (v['byteStride'] as int?) ?? size * parts;
    final o =
        ((v['byteOffset'] as int?) ?? 0) +
        ((a['byteOffset'] as int?) ?? 0) +
        i * stride +
        part * size;
    return small
        ? bin.getUint16(o, Endian.little)
        : a['componentType'] == 5125
        ? bin.getUint32(o, Endian.little)
        : bin.getFloat32(o, Endian.little);
  }

  return {
    for (final m in (j['meshes']! as List).cast<Map>())
      for (final (n, p) in (m['primitives']! as List).cast<Map>().indexed)
        '${m['name']} $n': [
          for (
            var i = 0;
            i < (accessors[p['indices']! as int]['count']! as int);
            i++
          )
            ...() {
              final c = at(p['indices']! as int, i, 0, 1).toInt();
              final a = p['attributes']! as Map;
              return [
                for (var k = 0; k < 3; k++)
                  at(a['POSITION']! as int, c, k, 3).toDouble(),
                if (a['TEXCOORD_0'] case final int uv)
                  for (var k = 0; k < 2; k++) at(uv, c, k, 2).toDouble(),
              ];
            }(),
        ],
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const worn = BloodWear(
    'shot_chest',
    colour: 'green',
    dried: true,
    opacity: 0.5,
  );

  test('a design keeps its blood, and one without says nothing', () {
    final d = facetBaseDesigns.first;
    expect(d.toJson(), isNot(contains('blood')));
    final b = CharacterDesign.fromJson(
      jsonDecode(jsonEncode(d.withBlood(worn).toJson())),
    );
    expect(b.blood, worn);
    expect(b.copyWith(name: 'x').blood, worn);
    expect(b.withWeapon(WeaponCarry.rightHand, null).blood, worn);
    expect(jsonEncode(b.plain.toJson()), jsonEncode(d.toJson()));
    final r = RealisticDesign.dressed().copyWith(blood: () => worn);
    expect(RealisticDesign.fromJson(r.toJson()).blood, worn);
    expect(r.copyWith(blood: () => null).toJson(), isNot(contains('blood')));
  });

  test('blood on a face: thin, off the eyes, at its own brows and mouth', () {
    final c = bodyBloodCells['head']!;
    for (final id in ['face', 'head_wound', 'nose']) {
      final pic = img.decodePng(
        bodyBloodPictures.firstWhere((p) => p.id == id).png,
      )!;
      var thin = 0, eyes = 0, all = 0;
      for (var y = 0; y < c.h; y++) {
        for (var x = 0; x < c.around; x++) {
          final a = pic.getPixel(c.x + x, c.y + y).a;
          if (a == 0) continue;
          all++;
          if (a < 255) thin++;
          final u = x / c.around, v = y / c.h;
          if ((v - bodyBloodFace.eyes).abs() < 0.045 &&
              (u - 0.5).abs() > 0.02 &&
              (u - 0.5).abs() < 0.095) {
            eyes++;
          }
        }
      }
      expect(eyes, 0, reason: id);
      expect(all, greaterThan(80), reason: id);
      expect(thin / all, greaterThan(0.35), reason: id);
    }
    final files = {
      for (final d in facetBaseDesigns) d.body: facetGlbJob((d.toJson(), 0)),
      for (final sex in RealisticSex.values)
        sex.name: exportRealisticBody(
          RealisticDesign.dressed(sex: sex),
          faces: false,
          picture: 256,
        ).glb,
    };
    for (final e in files.entries) {
      final f = BloodFrame.of(e.value)!, face = f.attach['face']!.$2;
      final map = BodyBloodMap(
        f.joints,
        headTop: f.headTop,
        eyes: face,
        mouth: f.mouth,
        brows: f.brows,
      );
      final rows = map.lay(
        [
          for (final up in [f.brows!, 0.0, -f.mouth!]) ...[
            face.$1, face.$2 + up, face.$3, //
          ],
        ],
        const [0, 1, 2],
        (_) => 'head',
      );
      for (final (i, want) in [
        bodyBloodFace.brows,
        bodyBloodFace.eyes,
        bodyBloodFace.mouth,
      ].indexed) {
        final v = (rows.uvs[i * 2 + 1] * bodyBloodSize - c.y) / c.h;
        expect(v, closeTo(want, 0.005), reason: '${e.key} $i');
      }
    }
  });

  for (final d in facetBaseDesigns) {
    test('${d.body}: its .glb carries every blood and wears its own', () async {
      final glb = facetGlbJob((d.withBlood(worn).toJson(), 0));
      _check(glb, worn, shoe: d.shoes);
      final m = await loadGltfModel(glb);
      expect(m.animations, isNotEmpty);
    });
  }

  for (final sex in RealisticSex.values) {
    test('realistic ${sex.name}: the same', () async {
      final d = RealisticDesign.dressed(sex: sex).copyWith(blood: () => worn);
      final glb = realisticGlbJob((d.toJson(), const ['idle'], false, 512));
      _check(glb, worn, shoe: 'r_outfit');
      expect((await loadGltfModel(glb)).animations, isNotEmpty);
    });
  }

  test('the blood layer moves nothing: every face where it was', () {
    for (final d in [junoDesign, boDesign]) {
      final plain = exportFacetGlb(
        FacetModel.build(d.toSpec()),
        design: d.toJson(),
        faces: false,
      );
      final was = _faces(plain), now = _faces(characterBloodGlb(plain, d));
      expect(was, isNotEmpty);
      for (final e in was.entries) {
        expect(now[e.key], e.value, reason: '${d.name}: ${e.key}');
      }
    }
  });

  test('an equip set: the body and every piece, sizes as listed', () {
    final glasses = FacetParts.fitting(PartSlot.face, 'lean').first.id;
    final d = facetBaseDesigns[1]
        .copyWith(accessories: {PartSlot.face: glasses})
        .withBlood(worn);
    final files = equipSetJob((
      d.toJson(),
      const [],
      null,
      0,
      FaceSets.standard.toJson(),
    ));
    final index = jsonDecode(utf8.decode(files[equipSetFile]!)) as Map;
    var hung = 0;
    for (final i in [index['body'], ...index['items'] as List]) {
      final file = files[(i as Map)['file']]!;
      expect(i['bytes'], file.length);
      final j = _json(file), blood = (j['extras']! as Map)['blood'] as Map?;
      expect(blood, isNotNull, reason: '${i['file']}');
      expect(blood!['worn'], worn.toJson());
      if (i['attach'] != null) hung++;
    }
    expect(hung, greaterThan(0));
  });

  testWidgets('a character in a scene wears it, posed with its body', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final c = await instantiateFacet(
        FacetModel.build(facetBaseDesigns[1].toSpec()),
      );
      await putBloodOn(c, worn);
      c.joints['upperArmL']!.rotation = Quaternion.axisAngle(
        Vector3(0, 0, 1),
        0.8,
      );
      updateSkins(c.root);
      var covers = 0;
      c.root.visit(Matrix4.identity(), (n, _) {
        if (!n.name.endsWith('.blood')) return;
        covers++;
        final on = n.mesh!.positions;
        for (final v in on) {
          expect(v.isFinite, isTrue);
        }
      });
      expect(covers, greaterThan(2));
      await putBloodOn(c, null);
      c.root.visit(Matrix4.identity(), (n, _) {
        expect(n.name, isNot(endsWith('.blood')));
      });
      c.dispose();
    });
  });

  test('the Blood rows step through every choice and back', () {
    BloodWear? b;
    for (var i = 0; i <= bodyBloods.length; i++) {
      b = stepBlood(b, 1);
    }
    expect(b, isNull);
    b = stepBlood(null, 1);
    expect(b!.look, bodyDamages.first.id);
    expect(stepBloodColour(b, 1)!.dried, isTrue);
    expect(stepBloodColour(stepBloodColour(b, 1), -1), b);
    expect(stepBloodFade(b, 1)!.opacity, 0.75);
    expect(stepBloodFade(stepBloodFade(b, -1), 1), b);
  });

  test('body_blood/: every picture the list names is there', () {
    final files = bodyBloodFilesJob(null);
    final j = jsonDecode(utf8.decode(files[bodyBloodFile]!)) as Map;
    final named = [
      for (final l in (j['looks'] as Map).values)
        ...((l as Map)['files'] as Map).values,
    ];
    expect({...named, bodyBloodFile}, files.keys.toSet());
    for (final b in bodyBloods) {
      final p = img.decodePng(files['${b.id}_tint.png']!)!;
      expect((p.width, p.height), (bodyBloodSize, bodyBloodSize));
      expect(p.any((c) => c.a > 0), isTrue, reason: b.id);
    }
  });

  test('footprints/: each foot by itself, by name, at its size', () {
    final files = footprintFilesJob(null);
    final j = jsonDecode(utf8.decode(files[footprintsFile]!)) as Map;
    final soles = (j['soles'] as List).cast<Map>();
    expect(
      {for (final s in soles) s['body']},
      {
        for (final d in facetBaseDesigns) d.body,
        'realistic_male',
        'realistic_female',
      },
    );
    final names = <String>{footprintsFile};
    for (final s in soles) {
      names.add(s['all'] as String);
      expect(s['length'], inInclusiveRange(0.15, 0.4), reason: '$s');
      for (final l in (s['files'] as Map).values.cast<Map>()) {
        for (final foot in ['left_foot', 'right_foot']) {
          final name = l[foot] as String;
          expect(name, contains('_${foot}_'));
          names.add(name);
          final p = img.decodePng(files[name]!)!;
          final k = s['metresPerTexel'] as num;
          expect(p.height * k, closeTo((s['tileMetres'] as List)[1], 1e-6));
          expect(p.any((c) => c.a > 0), isTrue, reason: name);
        }
      }
    }
    expect(names, files.keys.toSet());
  });
}
