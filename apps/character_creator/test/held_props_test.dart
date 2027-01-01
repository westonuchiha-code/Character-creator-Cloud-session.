// Held props are exported as .glb files of their own (EXPORTS.md, Props):
// the potion bottle of drinkPotion has its grip node, lands on the
// character's grip_R where the stage draws it, and the clip that holds
// it says when.
import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/held_props.dart';
import 'package:character_creator/src/moves/moves.dart' show moveById;
import 'package:character_creator/src/moves/potion_prop.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/render.dart' show facetPropsJob;
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_test/flutter_test.dart';

(Map<String, Object?>, Uint8List) _split(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  final json = jsonDecode(
    utf8.decode(glb.sublist(20, 20 + len)),
  ) as Map<String, Object?>;
  final bin = glb.sublist(20 + len + 8);
  return (json, bin);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final potion = heldProps.firstWhere((p) => p.id == 'potion');

  test('drinkPotion\'s clip lists the potion and when it is held', () {
    final model = FacetModel.build(junoDesign.toSpec(), FacetLook.ps1);
    final rig = facetRig(model);
    final clip = bakeGlbClip('drinkPotion', rig);
    final d = moveById('drinkPotion')!.duration;
    expect(clip.extras['props'], [
      {
        'prop': 'potion',
        'attach': 'grip_R',
        'hand': 'right',
        'show': [0.0, closeTo(d, 1e-4)],
      },
    ]);
    expect(bakeGlbClip('walk', rig).extras.containsKey('props'), isFalse);
    // The file extras list it too (and the sidecar, through clipSet).
    final set = glbClipSet(all: false, sword: false, shield: false);
    final props = (set['clipSet'] as Map)['props'] as Map;
    expect((props['potion'] as Map)['attach'], 'grip_R');
    expect((props['potion'] as Map)['clips'], ['drinkPotion']);
  });

  test('the potion .glb has its grip node and loads', () async {
    final glb = exportPropGlb(potion, junoDesign.toSpec(), character: 'Juno');
    final (json, _) = _split(glb);
    final names = [for (final n in json['nodes'] as List) (n as Map)['name']];
    expect(names, contains('grip'));
    final grip = (json['nodes'] as List).firstWhere(
      (n) => (n as Map)['name'] == 'grip',
    ) as Map;
    expect(grip.containsKey('translation'), isFalse);
    final extras = json['extras'] as Map;
    expect(extras['kind'], 'prop');
    expect(extras['prop'], 'potion');
    expect(extras['attach'], 'grip_R');
    expect((extras['clips'] as List).single['clip'], 'drinkPotion');
    final node = await loadGltf(glb);
    expect(node.find('grip'), isNotNull);
  });

  test('on grip_R the potion lands where the stage draws it', () async {
    for (final design in facetBaseDesigns) {
      final spec = design.toSpec();
      final model = FacetModel.build(spec, FacetLook.ps1);
      final c = await instantiateFacet(model);
      final bottle = potionBottle();
      holdPotion(c, bottle);
      // The stage: the bottle's corners in the world, and the hand joint.
      final stage = <Vector3>[];
      late Matrix4 hand;
      c.root.visit(Matrix4.identity(), (n, w) {
        if (n.name == 'handR') hand = w.clone();
      });
      bottle.visit(hand, (n, w) {
        final m = n.mesh;
        if (m == null) return;
        for (var i = 0; i < m.positions.length; i += 3) {
          stage.add(
            w.transform3(
              Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]),
            ),
          );
        }
      });
      // The export: grip_R of the character's .glb, the prop's file.
      final cj = exportFacetGlbInfo(model).json;
      final gripR = (cj['nodes'] as List).firstWhere(
        (n) => (n as Map)['name'] == 'grip_R',
      ) as Map;
      final t = (gripR['translation'] as List).cast<num>();
      final q = ((gripR['rotation'] ?? [0, 0, 0, 1]) as List).cast<num>();
      final g = ((gripR['extras'] as Map)['gearScale'] as num).toDouble();
      final onGrip = hand.multiplied(
        Matrix4.compose(
          Vector3(t[0].toDouble(), t[1].toDouble(), t[2].toDouble()),
          Quaternion(
            q[0].toDouble(),
            q[1].toDouble(),
            q[2].toDouble(),
            q[3].toDouble(),
          ),
          Vector3.all(g),
        ),
      );
      final (json, bin) = _split(exportPropGlb(potion, spec));
      final file = <Vector3>[];
      for (final m in json['meshes'] as List) {
        final a =
            (json['accessors'] as List)[(((m as Map)['primitives'] as List)[0]
                        as Map)['attributes']['POSITION']
                    as int]
                as Map;
        final v = (json['bufferViews'] as List)[a['bufferView'] as int] as Map;
        final f = Float32List.sublistView(
          bin,
          v['byteOffset'] as int,
          (v['byteOffset'] as int) + (v['byteLength'] as int),
        );
        for (var i = 0; i < f.length; i += 3) {
          file.add(onGrip.transform3(Vector3(f[i], f[i + 1], f[i + 2])));
        }
      }
      expect(file.length, stage.length);
      var worst = 0.0;
      for (var i = 0; i < file.length; i++) {
        final e = (file[i] - stage[i]).length;
        if (e > worst) worst = e;
      }
      expect(worst, lessThan(0.002), reason: '${design.name}: $worst m');
    }
  });

  test('the handset goes out with every kind of character', () async {
    const all = [
      'phonePickUp', 'phoneTalk', 'phoneListen', 'phoneHangUp', //
    ];
    final d = RealisticDesign.dressed(sex: RealisticSex.male);
    final moves = [
      for (final id in all) ...[id, '${id}Left'],
    ];
    final glb = realisticGlbJob((d.toJson(), moves, false, 256));
    final (json, _) = _split(glb);
    final extras = json['extras'] as Map;
    final props = (extras['clipSet'] as Map)['props'] as Map;
    final clips = extras['clips'] as Map;
    for (final (names, files) in [
      (null, propFiles(junoDesign.toSpec(), moves, name: 'Juno')),
      (props, realisticPropFiles(d, moves)),
    ]) {
      expect(
        [for (final (suffix, _) in files) suffix],
        [' - prop - phoneHandset.glb', ' - prop - phoneHandsetLeft.glb'],
      );
      if (names != null) {
        expect(
          [for (final p in names.values) (p as Map)['fileSuffix']],
          [for (final (suffix, _) in files) suffix],
        );
      }
      for (final (suffix, bytes) in files) {
        final (file, _) = _split(bytes);
        final e = file['extras'] as Map;
        final g = (e['gearScale'] as num).toDouble();
        final nodes = (file['nodes'] as List).cast<Map>();
        Map node(String n) => nodes.singleWhere((x) => x['name'] == n);
        // Its pictures are in it, and a game's lights light it.
        expect((file['images'] as List).length, greaterThanOrEqualTo(3));
        expect(file.containsKey('extensionsUsed'), isFalse);
        // At its own size in every hand.
        final corners = <Vector3>[];
        (await loadGltf(bytes)).visit(Matrix4.identity(), (n, w) {
          final m = n.name.startsWith('handset ') ? n.mesh : null;
          for (var i = 0; m != null && i < m.positions.length; i += 3) {
            corners.add(
              w.transform3(
                    Vector3(
                      m.positions[i],
                      m.positions[i + 1],
                      m.positions[i + 2],
                    ),
                  ) *
                  g,
            );
          }
        });
        var long = 0.0;
        for (final a in corners) {
          for (final b in corners) {
            if ((a - b).length > long) long = (a - b).length;
          }
        }
        expect(long, inInclusiveRange(0.205, 0.225), reason: suffix);
        final hangs = node('handset');
        expect((hangs['scale'] as List).first * g, closeTo(1, 1e-4));
        expect(hangs['mesh'], isNull);
        final cord = node('cord');
        expect(hangs['children'], [nodes.indexOf(cord)]);
        expect(((cord['extras'] as Map)['stretch'] as Map)['length'], 1);
        expect((await loadGltf(bytes)).find('cord'), isNotNull);
      }
    }
    for (final id in moves) {
      final left = id.endsWith('Left');
      final e = clips[id] as Map;
      final p = (e['props'] as List).single as Map;
      expect(p['prop'], left ? 'phoneHandsetLeft' : 'phoneHandset');
      expect(p['handShape'], 'cup');
      expect((e['hands'] as Map)[left ? 'L' : 'R'], 'cup', reason: id);
      final held = ((e['everyday'] as Map)['held'] as List).single as Map;
      final [from, to] = (p['show'] as List).cast<num>();
      if (id.startsWith('phonePickUp')) {
        expect(from, closeTo(held['take'] as num, 1e-3));
        expect(held['turn'], left ? 90 : -90);
      } else if (id.startsWith('phoneHangUp')) {
        expect(to, closeTo(held['release'] as num, 1e-3));
      } else {
        expect(from, 0);
      }
    }
  });

  test(
    'every prop is written in the background, as the creator does',
    () async {
      final facet = (junoDesign.toJson(), true);
      final real = (
        RealisticDesign.dressed(sex: RealisticSex.male).toJson(),
        true,
      );
      for (final (here, away) in [
        (facetPropsJob(facet), await Isolate.run(() => facetPropsJob(facet))),
        (
          realisticPropsJob(real),
          await Isolate.run(() => realisticPropsJob(real)),
        ),
      ]) {
        expect(here.length, greaterThanOrEqualTo(heldProps.length));
        expect([for (final (n, _) in away) n], [for (final (n, _) in here) n]);
        for (final (i, (name, bytes)) in here.indexed) {
          expect(listEquals(away[i].$2, bytes), isTrue, reason: name);
        }
      }
    },
  );
}
