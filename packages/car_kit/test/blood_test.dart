// Blood on the cars (paint/blood.dart; EXPORTS.md, Cars: Blood): on every
// body, plain and kitted, the .glb read back carries every level's
// pictures, every outside mesh at every damage stage has its places in
// them, the blood is where it should be (the front, not the back; more
// at each level), and a level is switched as a game would switch it.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'export_designs.dart';

int _drawn(Node n) => !n.visible
    ? 0
    : (n.mesh?.triangleCount ?? 0) +
          n.children.fold(0, (s, c) => s + _drawn(c));

/// The nodes that draw blood under [n], each with its faces.
List<(String, int)> _bloody(Node n) => !n.visible
    ? const []
    : [
        if (n.mesh != null && n.name.endsWith(bloodNodeSuffix))
          (n.name, n.mesh!.triangleCount),
        for (final c in n.children) ..._bloody(c),
      ];

Set<String> _bloodyNames(Node n) => {for (final (name, _) in _bloody(n)) name};

class _File {
  _File(this.glb) {
    final bd = ByteData.sublistView(glb);
    final len = bd.getUint32(12, Endian.little);
    json = jsonDecode(
      utf8.decode(Uint8List.sublistView(glb, 20, 20 + len)),
    ) as Map<String, Object?>;
    bin = 20 + len + 8;
  }
  final Uint8List glb;
  late final Map<String, Object?> json;
  late final int bin;

  Map get extras => json['extras']! as Map;
  List<Map> get nodes => (json['nodes']! as List).cast<Map>();
  List<Map> get meshes => (json['meshes']! as List).cast<Map>();
  List<Map> get materials => (json['materials']! as List).cast<Map>();

  Uint8List view(int i) {
    final v = (json['bufferViews']! as List)[i] as Map;
    final at = bin + ((v['byteOffset'] as int?) ?? 0);
    return Uint8List.sublistView(glb, at, at + (v['byteLength'] as int));
  }

  Map accessor(int i) => (json['accessors']! as List)[i] as Map;

  /// A mesh's corners (x, y, z each) and their places in the blood
  /// pictures (null: it has none).
  (Float32List, List<double>?) corners(int mesh) {
    final a =
        ((meshes[mesh]['primitives'] as List).first as Map)['attributes']
            as Map;
    final pos = accessor(a['POSITION'] as int);
    final p = view(pos['bufferView'] as int);
    final positions = Float32List.sublistView(Uint8List.fromList(p))
        .sublist(0, (pos['count'] as int) * 3);
    if (a['TEXCOORD_1'] is! int) return (positions, null);
    final uv = accessor(a['TEXCOORD_1'] as int);
    expect(uv['count'], pos['count']);
    expect(uv['componentType'], 5123);
    expect(uv['normalized'], true);
    expect(uv['type'], 'VEC2');
    final bd = ByteData.sublistView(view(uv['bufferView'] as int));
    return (
      positions,
      [
        for (var i = 0; i < (uv['count'] as int) * 2; i++)
          bd.getUint16(i * 2, Endian.little) / 65535,
      ],
    );
  }

  String materialOf(int mesh) =>
      materials[((meshes[mesh]['primitives'] as List).first as Map)['material']
              as int]['name']
          as String;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the option: none, light, medium, heavy on every body, kept out of '
      'a shuffle of everything', () {
    final slot = CarKit.slot(BloodLevel.slot)!;
    expect(
      [for (final o in slot.options) o.id],
      [for (final l in BloodLevel.values) l.name],
    );
    expect(slot.keep, isTrue);
    for (final b in carBodies) {
      for (final l in BloodLevel.values) {
        final d = plainCar(b.id).withPart(BloodLevel.slot, l.name);
        expect(CarKit.validate(d), isEmpty, reason: '${b.id} ${l.name}');
        expect(BloodLevel.of(CarKit.repair(d)), l);
        // (Saved and loaded with the design.)
        expect(BloodLevel.of(CarDesign.fromJson(d.toJson())), l);
      }
    }
  });

  for (final b in carBodies) {
    for (final (kind, base) in [
      ('plain', plainCar(b.id)),
      ('kitted', kittedCar(b.id)),
    ]) {
      final why = '${b.id} $kind';
      test('$why: the file carries every level, on every outside mesh at '
          'every damage stage', () async {
        final d = base.withPart(BloodLevel.slot, BloodLevel.medium.name);
        final m = buildCarModel(d);
        final f = _File(exportCarGlb(m));
        final blood = f.extras['blood'] as Map;
        // (The level the design shows, and the design itself.)
        expect(blood['level'], 'medium', reason: why);
        expect(
          ((f.extras['design'] as Map)['parts'] as Map)[BloodLevel.slot],
          'medium',
          reason: why,
        );
        expect(blood['texCoord'], 1);
        expect(blood['size'], [bloodTexels * 2, bloodTexels]);
        final levels = (blood['levels'] as Map).cast<String, Map>();
        expect(levels.keys, [
          for (final l in BloodLevel.values.skip(1)) l.name,
        ], reason: why);
        // Each level's picture: its size, a texel solid or clear, its
        // first texel clear, more blood at each level.
        final pictures = <String, img.Image>{};
        final amount = <int>[];
        for (final e in levels.entries) {
          final image =
              (f.json['images'] as List)[e.value['image'] as int] as Map;
          expect(image['name'], 'blood ${e.key}');
          final texture =
              (f.json['textures'] as List)[e.value['texture'] as int] as Map;
          expect(texture['source'], e.value['image']);
          final material = f.materials[e.value['material'] as int];
          expect(material['name'], 'blood ${e.key}');
          final base =
              (material['pbrMetallicRoughness'] as Map)['baseColorTexture']
                  as Map;
          expect(base['index'], e.value['texture']);
          expect(base['texCoord'], 1);
          expect(material['alphaMode'], 'MASK');
          final px = img.decodePng(f.view(image['bufferView'] as int))!;
          expect((px.width, px.height), (bloodTexels * 2, bloodTexels));
          expect((f.extras['textureSizes'] as Map)['blood ${e.key}'], [
            bloodTexels * 2,
            bloodTexels,
          ]);
          var n = 0;
          for (final p in px) {
            expect(p.a == 0 || p.a == 255, isTrue, reason: '$why ${e.key}');
            if (p.a != 0) {
              n++;
              // (Blood red.)
              expect(p.r > p.g * 2 && p.r > p.b * 2, isTrue, reason: why);
            }
          }
          expect(px.getPixel(0, 0).a, 0, reason: '$why ${e.key}');
          amount.add(n);
          pictures[e.key] = px;
        }
        expect(amount[0], greaterThan(40), reason: '$why light');
        expect(amount[1], greaterThan(amount[0] * 2), reason: '$why medium');
        expect(amount[2], greaterThan(amount[1] * 1.5), reason: '$why heavy');
        expect(amount[3], greaterThan(amount[2]), reason: '$why all over');
        expect(
          amount[4],
          greaterThan(amount[3] * 1.5),
          reason: '$why drenched',
        );

        // (Nothing of the outside's in the inside's half.)
        for (final e in pictures.entries) {
          for (final q in e.value) {
            if (q.a != 0 && q.x >= bloodTexels) {
              fail('$why ${e.key}: blood on the inside at $q');
            }
          }
        }

        bool bloody(String level, double u, double v) =>
            pictures[level]!
                .getPixel(
                  (u * bloodTexels * 2).floor().clamp(0, bloodTexels * 2 - 1),
                  (v * bloodTexels).floor().clamp(0, bloodTexels - 1),
                )
                .a !=
            0;

        // Every mesh skinned from the body's pages, and every pane of
        // glass, lens and plastic, has its places in the pictures' left
        // half.
        final pieceNamed = {
          for (final p in [...m.undamaged, ...m.pieces]) p.name: p,
        };
        var matched = 0;
        var front = 0, frontAll = 0, back = 0, backAll = 0;
        final withCoords = <String>{};
        for (final n in f.nodes) {
          if (n['mesh'] is! int) continue;
          final mesh = n['mesh'] as int;
          final material = f.materialOf(mesh);
          final (positions, uv) = f.corners(mesh);
          final name = n['name'] as String;
          // (The car's own piece of that name says whether it is
          // outside: a clear gear knob is plastic, and in the cabin.)
          final piece = pieceNamed[name];
          if (piece == null) {
            // (A damage stage's or a tyre state's own node: named
            // otherwise. One skinned from the body's pages is outside.)
            if (uv == null) {
              expect(
                material.startsWith('car'),
                isFalse,
                reason: '$why $name ($material)',
              );
              continue;
            }
            withCoords.add(name);
          } else if (!bloodLandsOn(piece)) {
            // (The inside's are in the pictures' right half, where the
            // outside's blood never is; the engine bay has none.)
            if (isInsidePiece(piece)) {
              expect(uv, isNotNull, reason: '$why $name ($material)');
              for (var i = 0; i < uv!.length ~/ 2; i++) {
                expect(uv[i * 2], greaterThanOrEqualTo(0.5), reason: name);
              }
            } else {
              expect(uv, isNull, reason: '$why $name ($material)');
            }
            continue;
          }
          if (uv == null) {
            // (A stage's or a state's own node, of the cabin's page.)
            expect(material, startsWith('cabin'), reason: '$why $name');
            continue;
          }
          expect(uv, isNotNull, reason: '$why $name ($material)');
          withCoords.add(name);
          if (piece != null) matched++;
          final at = ((n['translation'] as List?) ?? const [0, 0, 0])
              .cast<num>();
          for (var i = 0; i < uv.length ~/ 2; i++) {
            expect(uv[i * 2], inInclusiveRange(0, 1));
            expect(uv[i * 2 + 1], inInclusiveRange(0, 1));
            // (The file's nose is +Z. Wheels and parts that open are
            // placed by their nodes: near enough for front and back.)
            final z = positions[i * 3 + 2] + at[2];
            // (A door's inner side is of the inside.)
            if (uv[i * 2] >= 0.5) continue;
            final hit = bloody('heavy', uv[i * 2], uv[i * 2 + 1]);
            if (z > 0.6) {
              frontAll++;
              if (hit) front++;
            } else if (z < -0.6) {
              backAll++;
              if (hit) back++;
            }
          }
        }
        // (Far more of the front's corners are in blood than the back's.)
        expect(matched, greaterThan(20), reason: why);
        expect(frontAll, greaterThan(50), reason: why);
        expect(backAll, greaterThan(50), reason: why);
        expect(
          front / frontAll,
          greaterThan(4 * back / backAll + 0.02),
          reason: '$why: on the front, not the back',
        );

        // Every damage stage of every part: its nodes have their places,
        // and the front bumper and the bonnet (where a body has them)
        // are bloody at every stage.
        final parts = ((f.extras['damage'] as Map)['parts'] as Map)
            .cast<String, Map>();
        expect(parts, isNotEmpty, reason: why);
        final byName = {for (final n in f.nodes) n['name'] as String: n};
        for (final e in parts.entries) {
          final nodes = (e.value['nodes'] as Map).cast<String, List>();
          for (final s in DamageStage.values) {
            var hits = 0, corners = 0, all = 0, faces = 0;
            var u0 = 1.0, u1 = 0.0, v0 = 1.0, v1 = 0.0;
            for (final name in nodes[s.name] ?? const []) {
              final n = byName[name]!;
              if (n['mesh'] is! int) continue;
              final mesh = n['mesh'] as int;
              final material = f.materialOf(mesh);
              if (material.startsWith('cabin')) continue;
              final (_, uv) = f.corners(mesh);
              expect(uv, isNotNull, reason: '$why ${e.key} ${s.name} $name');
              for (var i = 0; i < uv!.length ~/ 2; i++) {
                corners++;
                if (bloody('heavy', uv[i * 2], uv[i * 2 + 1])) hits++;
              }
              // (Drenched all over: at its faces' middles.)
              for (var i = 0; i + 5 < uv.length; i += 6) {
                final u = (uv[i] + uv[i + 2] + uv[i + 4]) / 3;
                final v = (uv[i + 1] + uv[i + 3] + uv[i + 5]) / 3;
                faces++;
                if (bloody('drenched', u, v)) all++;
              }
              for (var i = 0; i < uv.length; i += 2) {
                u0 = math.min(u0, uv[i]);
                u1 = math.max(u1, uv[i]);
                v0 = math.min(v0, uv[i + 1]);
                v1 = math.max(v1, uv[i + 1]);
              }
            }
            if ((e.key == 'bumper.front' || e.key == 'bonnet') && corners > 0) {
              expect(
                hits,
                greaterThan(0),
                reason: '$why ${e.key} ${s.name}: no blood on it',
              );
            }
            // Drenched all over reaches every part (owner, 2026-12-27:
            // the roof, the sides and the sills too).
            if (faces > 0 && all == 0) {
              var any = false;
              for (var v = v0; v <= v1 && !any; v += 1 / bloodTexels) {
                for (var u = u0; u <= u1 && !any; u += 1 / bloodTexels) {
                  any = bloody('drenched', u, v);
                }
              }
              expect(
                any,
                isTrue,
                reason: '$why ${e.key} ${s.name}: none when drenched',
              );
            }
          }
        }
      });
    }
  }

  for (final b in carBodies) {
    test('${b.id}: a level is switched on the file read back, as the '
        'creator draws it, at every damage stage', () async {
      final glb = exportCarGlb(buildCarModel(plainCar(b.id)));
      final root = (await loadGltfModel(glb, name: b.id)).node;
      final sw = CarGlbSwitches(root, glb);
      expect(sw.fileBlood, BloodLevel.none);
      await sw.loadLayers();
      final clean = _drawn(root);
      var last = 0;
      for (final level in BloodLevel.values) {
        await sw.setBlood(level);
        expect(sw.blood, level);
        final over = _drawn(root) - clean;
        if (level == BloodLevel.none) {
          expect(over, 0, reason: b.id);
          expect(sw.overNodes, 0);
        } else {
          // (More faces bloody at each level.)
          expect(over, greaterThan(last), reason: '${b.id} ${level.name}');
          // As the creator draws the same car at that level: the same
          // faces again, give or take the few a hidden stage's piece
          // takes a texel from.
          final m = buildCarModel(
            plainCar(b.id).withPart(BloodLevel.slot, level.name),
          );
          final car = await instantiateCar(m);
          final drawn = _drawn(car.root) - carExportTriangles(m);
          // (Each piece with more than a splash of it, by name: a door's
          // panel once went without, its node being `door.right.panel`.)
          final inFile = _bloodyNames(root);
          for (final (name, faces) in _bloody(car.root)) {
            if (faces < 12) continue;
            expect(inFile, contains(name), reason: '${b.id} ${level.name}');
          }
          car.dispose();
          expect(drawn, greaterThan(0), reason: '${b.id} ${level.name}');
          expect(
            (over - drawn).abs(),
            lessThan(drawn * 0.1 + 8),
            reason: '${b.id} ${level.name}: file $over, creator $drawn',
          );
        }
        last = over;
      }
      // Every stage of damage keeps its blood: with every part at a
      // stage, blood is still drawn, on the nodes that are shown.
      await sw.setBlood(BloodLevel.heavy);
      for (final s in DamageStage.values) {
        sw.damage = {for (final p in damagePartsOf(b.id)) p.id: s};
        final withBlood = _drawn(root);
        await sw.setBlood(BloodLevel.none);
        final without = _drawn(root);
        await sw.setBlood(BloodLevel.heavy);
        expect(
          withBlood - without,
          greaterThan(20),
          reason: '${b.id} ${s.name}',
        );
      }
    });
  }

  test('a file made without the damage stages holds only the design\'s '
      'own blood: none of it on a clean car, one level on a bloody one', () {
    for (final b in carBodies) {
      final d = plainCar(b.id);
      final full = _File(exportCarGlb(buildCarModel(d)));
      expect((full.extras['blood'] as Map)['switchable'], isTrue);

      final clean = _File(exportCarGlb(buildCarModel(d), damage: false));
      final cb = clean.extras['blood'] as Map;
      expect(cb['level'], 'none', reason: b.id);
      expect(cb['levels'], isEmpty, reason: b.id);
      expect(cb['switchable'], isFalse, reason: b.id);
      expect(
        (clean.json['images'] as List).where(
          (i) => ((i as Map)['name'] as String).startsWith('blood'),
        ),
        isEmpty,
        reason: b.id,
      );
      for (var i = 0; i < clean.meshes.length; i++) {
        expect(clean.corners(i).$2, isNull, reason: '${b.id} mesh $i');
      }

      final heavy = d.copyWith(
        parts: {...d.parts, BloodLevel.slot: BloodLevel.heavy.name},
      );
      final bloody = _File(exportCarGlb(buildCarModel(heavy), damage: false));
      final bb = bloody.extras['blood'] as Map;
      expect(bb['level'], 'heavy', reason: b.id);
      expect((bb['levels'] as Map).keys, ['heavy'], reason: b.id);
      expect(
        [
          for (final i in bloody.json['images'] as List)
            if (((i as Map)['name'] as String).startsWith('blood')) i['name'],
        ],
        ['blood heavy'],
        reason: b.id,
      );
      var mapped = 0;
      for (var i = 0; i < bloody.meshes.length; i++) {
        if (bloody.corners(i).$2 != null) mapped++;
      }
      expect(mapped, greaterThan(10), reason: b.id);
      expect(clean.glb.length, lessThan(bloody.glb.length), reason: b.id);
      expect(bloody.glb.length, lessThan(full.glb.length), reason: b.id);
    }
  });
}
