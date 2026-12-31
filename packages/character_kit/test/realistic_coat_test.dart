// The lab coat (low_coat_lab): a top whose tails hang on cloth bones to the
// knees. It is all in the exported file, on every size a person is, over
// whatever is on the legs.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shown_bodies.dart';

const _coat = 'low_coat_lab';

Map<String, Object?> _json(Uint8List glb) {
  final n = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + n)))
      as Map<String, Object?>;
}

RealisticDesign _in(
  RealisticSex sex,
  String bottom, [
  Map<String, int> colors = const {},
]) => onShown(
  RealisticDesign(
    sex: sex,
    outfit: ROutfit.of(sex),
    clothes: {'top': _coat, 'bottom': bottom},
    colors: colors,
  ),
);

// Two steps: the thighs swinging [swing] radians each way.
FacetClip _steps(RealisticDesign d, [double swing = 0.45]) {
  const n = 25;
  Float32List turned(double Function(double t) by) => Float32List.fromList([
    for (var k = 0; k < n; k++) ...[
      math.sin(by(k / (n - 1)) / 2),
      0,
      0,
      math.cos(by(k / (n - 1)) / 2),
    ],
  ]);
  final still = turned((_) => 0);
  double leg(double t) => swing * math.sin(2 * math.pi * t);
  return FacetClip(
    name: 'steps',
    times: Float32List.fromList([for (var k = 0; k < n; k++) k / 24]),
    rotations: {
      for (final j in facetJoints)
        j: switch (j) {
          'upperLegL' => turned(leg),
          'upperLegR' => turned((t) => -leg(t)),
          _ => still,
        },
    },
    hips: Float32List.fromList([
      for (var k = 0; k < n; k++) ...[0, d.spec.hipsY, 0],
    ]),
  );
}

void main() {
  test('the coat is in the file: tails, picture, bones, clips, colours', () {
    for (final sex in RealisticSex.values) {
      final d = _in(sex, 'low_jeans_worn', const {
        ColorChannel.trim: 0xFF14A0A0,
      });
      final e = exportRealisticBody(
        d,
        faces: false,
        picture: 256,
        clips: [_steps(d)],
      );
      final j = _json(e.glb);
      expect(realisticGlbDesign(e.glb)!.wear!.top.id, _coat);
      final nodes = (j['nodes']! as List).cast<Map>();
      final extras = j['extras']! as Map;
      expect(extras['triangles'], lessThanOrEqualTo(3000));
      final worn = (extras['clothes'] as List).cast<Map>().singleWhere(
        (c) => c['slot'] == 'top',
      );
      expect(worn['id'], _coat);
      expect(worn['colors'], {
        'top': '#F3F4F2',
        'trim': '#14A0A0',
        'under': '#2E8C93',
      });
      expect((extras['fitMarkers'] as Map?)?['clothes'], isNull);

      final node = nodes.singleWhere((x) => x['name'] == 'wear_$_coat');
      final says = node['extras'] as Map;
      expect(says['slot'], 'top');
      expect(says['hangs'], true);
      expect(says['tails'], true);
      final mesh = (j['meshes']! as List)[node['mesh'] as int] as Map;
      final prim = (mesh['primitives'] as List).single as Map;
      final mat = (j['materials']! as List)[prim['material'] as int] as Map;
      expect(mat['name'], 'coat');

      final joints = ((j['skins']! as List)[0] as Map)['joints'] as List;
      final panel = ((extras['cloth'] as Map)['panels'] as List).single as Map;
      expect(panel['name'], 'coat');
      expect(panel['loop'], false);
      final clip = (j['animations']! as List).single as Map;
      final keyed = {
        for (final c in (clip['channels'] as List).cast<Map>())
          (c['target'] as Map)['node'],
      };
      for (final c in (panel['chains'] as List).cast<Map>()) {
        for (final b in c['joints'] as List) {
          final at = nodes.indexWhere((x) => x['name'] == b);
          expect(joints, contains(at), reason: '$b');
          expect(keyed, contains(at), reason: '$b');
        }
      }
    }
  });

  test('to the knees, on its hem all round, on every size of person', () {
    const sizes = <Map<String, Object?>>[
      {},
      {
        'proportions': {'height': 0.93, 'legs': 0.93, 'build': 1.12},
        'tweaks': {'belly': 0.6, 'bust': 0.8, 'hips': 0.4},
        'shape': {'seat': 0.5, 'thighs': 0.5},
      },
      {
        'proportions': {'height': 1.08, 'legs': 1.08, 'build': 0.9},
        'tweaks': {'belly': -0.3, 'bust': -0.4, 'hips': -0.3},
        'shape': {'seat': -0.2, 'thighs': -0.3},
      },
    ];
    for (final sex in RealisticSex.values) {
      for (final size in sizes) {
        for (final bottom in [
          'low_jeans_worn',
          'low_jeans_baggy_cuffed',
          'low_shorts_long',
          'low_dungarees',
        ]) {
          final d = RealisticDesign.fromJson({
            ..._in(sex, bottom).toJson(),
            ...size,
          });
          final body = RealisticBody.build(d), tails = body.tails!;
          final why = '${sex.name} $bottom $size';
          final rows = tails.strips.single;
          expect(
            rows.last.at.first.y,
            closeTo(body.spec.kneeY, 0.01),
            reason: why,
          );
          // Its first row is over the hem it hangs from.
          final low = body.ps2!;
          final trunk = low.sheets.firstWhere((s) => s.name == 'trunk');
          final (at, _) = low.place(d.spec, shape: d.shape, tweaks: d.tweaks);
          for (var c = 0; c < trunk.cols; c++) {
            expect(
              at[trunk.at(low.marks['hem']!, c)].$2,
              lessThan(rows.first.at.first.y),
              reason: why,
            );
          }
        }
      }
    }
  });

  test('walking, the tails swing with the legs and come back', () {
    for (final sex in RealisticSex.values) {
      final d = _in(sex, 'low_jeans_worn');
      final tails = RealisticBody.build(d).tails!;
      final c = _steps(d);
      final (_, places) = skirtClothKeys(tails, c);
      expect(places, isNotEmpty);
      // (The hem follows the leg that is out in front and comes back.)
      var most = 0.0;
      for (final p in places) {
        for (var k = 0; k < c.times.length; k++) {
          most = math.max(most, (p[k * 3 + 2] - p[2]).abs());
        }
        expect(p[(c.times.length - 1) * 3 + 2], closeTo(p[2], 0.002));
      }
      expect(most, greaterThan(0.05));
      expect(most, lessThan(0.4));
    }
  });

  test('over skirts: a short one is covered, a long one marked', () {
    for (final sex in RealisticSex.values) {
      Map extras(String bottom) {
        final d = _in(sex, bottom);
        final glb = exportRealisticBody(d, faces: false, picture: 128).glb;
        expect(realisticGlbDesign(glb)!.clothes['bottom'], bottom);
        final j = _json(glb);
        final has = (j['nodes']! as List).any(
          (n) => (n as Map)['name'] == 'wear_$bottom',
        );
        return {...j['extras']! as Map, 'there': has};
      }

      Map worn(Map e) => (e['clothes'] as List).cast<Map>().singleWhere(
        (c) => c['slot'] == 'bottom',
      );
      final short = extras('low_skirt_tennis');
      expect(short['there'], isFalse);
      expect(worn(short)['covered'], true);
      expect((short['fitMarkers'] as Map?)?['clothes'], isNull);

      final long = extras('low_dress_denim');
      expect(long['there'], isTrue);
      expect(worn(long).containsKey('covered'), isFalse);
      expect(
        [
          for (final p in (long['cloth'] as Map)['panels'] as List)
            (p as Map)['name'],
        ],
        ['skirt', 'coat'],
      );
      final fit = (long['fitMarkers'] as Map)['clothes'] as Map;
      expect(fit['marker'], 'red');
      expect(fit['blocks'], isFalse);
      final conflict = (fit['conflicts'] as List).single as Map;
      expect(conflict['code'], 'longSkirtThroughCoat');
      expect(conflict['part'], 'low_dress_denim');
      expect(conflict['into'], _coat);
    }
  });
}
