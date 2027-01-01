// The realistic bodies' export (master list 10n, a test): a man and a
// woman in their underwear, each a .glb a game loads, read back here:
// every character's 17 joints, every skin zone skinned, the underwear its
// own pieces, the body sliders changing the file, the moves inside.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

class _Glb {
  _Glb(Uint8List glb) {
    final d = ByteData.sublistView(glb);
    if (d.getUint32(0, Endian.little) != 0x46546C67 ||
        d.getUint32(8, Endian.little) != glb.length) {
      throw StateError('not a .glb');
    }
    final len = d.getUint32(12, Endian.little);
    json = jsonDecode(
      utf8.decode(glb.sublist(20, 20 + len)),
    ) as Map<String, Object?>;
    bin = Uint8List.sublistView(glb, 20 + len + 8);
  }
  late final Map<String, Object?> json;
  late final Uint8List bin;

  // (Without the shadow it stands in, last of both: no part of the body;
  // the app's ground_shadow_test.dart has it.)
  List<Map> get nodes => [
    for (final n in (json['nodes']! as List).cast<Map>())
      if ((n['extras'] as Map?)?['shadow'] != true) n,
  ];
  List<Map> get meshes => [
    for (final m in (json['meshes']! as List).cast<Map>())
      if (!'${m['name']}'.endsWith('_shadow')) m,
  ];
  Map get extras => json['extras']! as Map;

  Map node(String name) => nodes.firstWhere((n) => n['name'] == name);

  /// An accessor's numbers.
  List<num> read(int accessor) {
    final a = (json['accessors']! as List)[accessor] as Map;
    final v = (json['bufferViews']! as List)[a['bufferView'] as int] as Map;
    final n =
        (a['count'] as int) *
        const {
          'SCALAR': 1,
          'VEC2': 2,
          'VEC3': 3,
          'VEC4': 4,
          'MAT4': 16,
        }[a['type']]!;
    final at = (v['byteOffset'] as int? ?? 0) + (a['byteOffset'] as int? ?? 0);
    final d = ByteData.sublistView(bin);
    return switch (a['componentType']) {
      5126 => [
        for (var i = 0; i < n; i++) d.getFloat32(at + i * 4, Endian.little),
      ],
      5125 => [
        for (var i = 0; i < n; i++) d.getUint32(at + i * 4, Endian.little),
      ],
      5123 => [
        for (var i = 0; i < n; i++) d.getUint16(at + i * 2, Endian.little),
      ],
      5121 => [for (var i = 0; i < n; i++) d.getUint8(at + i)],
      _ => throw StateError('component ${a['componentType']}'),
    };
  }

  Map attributes(Map mesh) =>
      ((mesh['primitives'] as List).first as Map)['attributes'] as Map;
}

// Small pictures: the shapes are what is checked, and painting is slow.
final _pictures = {
  for (final s in RealisticSex.values)
    s: RealisticPictures.paint(s, size: 64, fine: 1),
};

RealisticBodyExport _export(
  RealisticDesign d, {
  List<FacetClip> clips = const [],
}) => exportRealisticBody(d, pictures: _pictures[d.sex], clips: clips);

void main() {
  for (final sex in RealisticSex.values) {
    final design = RealisticDesign(name: sex.label, sex: sex);
    group('the realistic ${sex.name} body', () {
      late final e = _export(design);
      late final g = _Glb(e.glb);

      test('has every character\'s skeleton', () {
        final skin = (g.json['skins']! as List).single as Map;
        final joints = [
          for (final n in skin['joints'] as List) g.nodes[n as int]['name'],
        ];
        // (Then the bends that keep a limb round, as every character's.)
        expect(joints.take(17), facetJoints);
        expect(joints.skip(17), [for (final b in legBends) b.name]);
        // The joints stand where the body sliders' own skeleton does,
        // parent under parent.
        final at = facetBindJoints(design.spec);
        for (final name in facetJoints) {
          final up = realisticJointParents[name];
          final want = up == null ? at[name]! : at[name]! - at[up]!;
          final t = (g.node(name)['translation'] as List).cast<num>();
          expect(t[0], closeTo(want.x, 1e-5), reason: name);
          expect(t[1], closeTo(want.y, 1e-5), reason: name);
          expect(t[2], closeTo(want.z, 1e-5), reason: name);
          if (up != null) {
            final kids = (g.node(up)['children'] as List).cast<int>();
            expect(kids.map((k) => g.nodes[k]['name']), contains(name));
          }
        }
        expect((skin['inverseBindMatrices']), isNotNull);
        expect(
          g.read(skin['inverseBindMatrices'] as int).length,
          (17 + legBends.length) * 16,
        );
      });

      test('is bound with the arms out in an A, and says so', () {
        expect(g.extras['bindPose'], {'arms': 'A', 'degrees': 40});
        // The upper arms' joints rest turned out (a move's turns are
        // still measured from straight down, as on every character).
        final half = realisticBindTurn / 2;
        for (final (name, side) in const [
          ('upperArmL', 1.0),
          ('upperArmR', -1.0),
        ]) {
          final q = (g.node(name)['rotation'] as List).cast<num>();
          expect(q[0], closeTo(0, 1e-6));
          expect(q[1], closeTo(0, 1e-6));
          expect(q[2], closeTo(side * math.sin(half), 1e-5), reason: name);
          expect(q[3], closeTo(math.cos(half), 1e-5), reason: name);
        }
        for (final name in facetJoints) {
          if (name.startsWith('upperArm')) continue;
          expect(g.node(name)['rotation'], isNull, reason: name);
        }
        // The skin itself: the hands well out from the hips.
        final hand = g.read(
          g.attributes(
                g.meshes[g.node('body_handL')['mesh'] as int],
              )['POSITION']
              as int,
        );
        var out = 0.0;
        for (var i = 0; i < hand.length; i += 3) {
          if (hand[i] > out) out = hand[i].toDouble();
        }
        expect(out, greaterThan(design.spec.shoulderX + 0.28));
        // And the bind matrices carry the turn (the arms' are not plain
        // shifts).
        final skin = (g.json['skins']! as List).single as Map;
        final ibm = g.read(skin['inverseBindMatrices'] as int);
        final k = facetJoints.indexOf('lowerArmL') * 16;
        expect(ibm[k + 1].abs(), closeTo(math.sin(realisticBindTurn), 1e-5));
        final h = facetJoints.indexOf('hips') * 16;
        expect(ibm[h + 1], closeTo(0, 1e-9));
      });

      test('has every skin zone, skinned, weights adding up', () {
        final zones = <String>{};
        for (final n in g.nodes) {
          final x = n['extras'];
          if (n['mesh'] == null || x is! Map) continue;
          expect(n['skin'], 0, reason: '${n['name']}');
          if (x['zone'] != null) zones.add(x['zone'] as String);
          final m = g.meshes[n['mesh'] as int];
          final a = g.attributes(m);
          expect(
            a.keys,
            containsAll([
              'POSITION', 'NORMAL', 'TEXCOORD_0', 'JOINTS_0', 'WEIGHTS_0', //
            ]),
          );
          final w = g.read(a['WEIGHTS_0'] as int);
          final j = g.read(a['JOINTS_0'] as int);
          for (var i = 0; i < w.length; i += 4) {
            expect(w[i] + w[i + 1] + w[i + 2] + w[i + 3], closeTo(1, 1e-4));
          }
          expect(j.every((k) => k >= 0 && k < 17 + legBends.length), isTrue);
          final uv = g.read(a['TEXCOORD_0'] as int);
          expect(
            uv.every((v) => v >= 0 && v <= 1),
            isTrue,
            reason: '${n['name']}',
          );
          final pos = g.read(a['POSITION'] as int);
          expect(pos.every((v) => v.isFinite), isTrue);
          final idx = g.read(
            ((m['primitives'] as List).first as Map)['indices'] as int,
          );
          expect(idx.length % 3, 0);
          expect(idx.every((k) => k < pos.length ~/ 3), isTrue);
        }
        expect(zones, {
          'head', 'face', 'neck', 'chest', 'belly', 'hips', //
          for (final s in ['L', 'R']) ...[
            'upperArmTop$s', 'upperArmBottom$s', 'foreArm$s', 'hand$s', //
            'thigh$s', 'shinTop$s', 'shinBottom$s', 'foot$s',
          ],
        });
        expect((g.extras['bodyZones'] as List).toSet(), zones);
        expect(e.body.triangles, inInclusiveRange(3000, 6500));
      });

      test('stands on the ground at its height, left and right alike', () {
        var lo = 9.0, hi = -9.0, left = 0.0, right = 0.0;
        for (final n in g.nodes) {
          if (n['mesh'] == null) continue;
          final a = g.attributes(g.meshes[n['mesh'] as int]);
          final pos = g.read(a['POSITION'] as int);
          for (var i = 0; i < pos.length; i += 3) {
            if (pos[i + 1] < lo) lo = pos[i + 1] + 0.0;
            if (pos[i + 1] > hi) hi = pos[i + 1] + 0.0;
            if (pos[i] > left) left = pos[i] + 0.0;
            if (pos[i] < right) right = pos[i] + 0.0;
          }
        }
        expect(lo, closeTo(0, 0.004));
        expect(hi, closeTo(design.spec.height, 0.012));
        expect(left, closeTo(-right, 1e-4));
        // (What the file says is what was measured on its own skin.)
        expect(g.extras['height'], closeTo(hi - lo, 1e-3));
      });

      test('wears its underwear as pieces of their own', () {
        final wear = [
          for (final n in g.nodes)
            if (n['extras'] case {'wear': final String id}) (id, n),
        ];
        expect(
          wear.map((w) => w.$2['name']),
          sex == RealisticSex.male
              ? ['wear_under_bottom']
              : unorderedEquals(['wear_under_top', 'wear_under_bottom']),
        );
        for (final (_, n) in wear) {
          final x = n['extras'] as Map;
          expect(x['slot'], isIn(['top', 'bottom']));
          expect(x['covers'], isNotEmpty);
          expect(x['depthBias'], greaterThan(0));
          final m = g.meshes[n['mesh'] as int];
          final p = (m['primitives'] as List).first as Map;
          expect(g.read(p['indices'] as int).length, greaterThan(150));
          final mat =
              (g.json['materials']! as List)[p['material'] as int] as Map;
          expect(mat['alphaMode'], 'MASK');
        }
        expect((g.extras['wear'] as List).length, wear.length);
        // Without it, the body alone.
        final bare = _Glb(_export(design.copyWith(underwear: false)).glb);
        expect(
          bare.nodes.where((n) => '${n['name']}'.startsWith('wear_')),
          isEmpty,
        );
      });

      test('has hips of one piece: two thighs leaving one pelvis', () {
        final m = RModel.of(sex);
        final f = m.f;
        // The saddle between the legs is at the figure's crotch.
        expect(m.form.pelvis.seam.$2, closeTo(f.crotchY, 0.006));
        // On the exported skin: just over the crotch it is one closed
        // outline (it crosses the middle in front and behind); under
        // it, two thighs with a gap between and nothing on the middle.
        final skin = e.body.skin;
        (bool, bool, double) cut(double y) {
          var front = false, back = false, inner = 9.0;
          for (var t = 0; t < skin.idx.length; t += 3) {
            final p = [
              for (var k = 0; k < 3; k++)
                (
                  skin.pos[skin.idx[t + k] * 3],
                  skin.pos[skin.idx[t + k] * 3 + 1],
                  skin.pos[skin.idx[t + k] * 3 + 2],
                ),
            ];
            for (var k = 0; k < 3; k++) {
              final a = p[k], b = p[(k + 1) % 3];
              if ((a.$2 < y) == (b.$2 < y)) continue;
              final u = (y - a.$2) / (b.$2 - a.$2);
              final x = a.$1 + (b.$1 - a.$1) * u, z = a.$3 + (b.$3 - a.$3) * u;
              // (Only the trunk and the legs: the hands hang wide.)
              if (x.abs() > 0.2) continue;
              if (x.abs() < 1e-6) {
                if (z > 0) front = true;
                if (z < 0) back = true;
              }
              inner = math.min(inner, x.abs());
            }
          }
          return (front, back, inner);
        }

        final over = cut(f.crotchY + 0.02), under = cut(f.crotchY - 0.03);
        expect(over.$1 && over.$2, isTrue);
        expect(under.$1 || under.$2, isFalse);
        expect(under.$3, inInclusiveRange(0.002, 0.02));
        // No ledge and no pinch from the waist down: along the front's
        // middle, the back's and the side, no row stands more than a
        // few millimetres out of the straight line between the rows
        // over and under it (the last row, where the skin turns under
        // to the saddle, apart); and the skin's width at each row is
        // the outline's.
        final first = m.coreY.indexWhere((y) => (y - f.spineY).abs() < 1e-6);
        expect(first, greaterThan(0));
        for (final (j, axis) in const [(12, 2), (24, 2), (18, 0)]) {
          (double, double) v(int i) {
            final p = m.corners[m.core.at(i, j)].at;
            return (p.$2, axis == 0 ? p.$1 : p.$3);
          }

          for (var i = first; i + 2 < m.coreRows; i++) {
            final a = v(i - 1), c = v(i), d = v(i + 1);
            final line = a.$2 + (d.$2 - a.$2) * (c.$1 - a.$1) / (d.$1 - a.$1);
            expect(
              (c.$2 - line).abs(),
              lessThan(0.007),
              reason: 'column $j row $i',
            );
          }
        }
        for (var i = first; i < m.coreRows; i++) {
          final p = m.corners[m.core.at(i, 18)].at;
          expect(
            p.$1,
            closeTo(rTab(f.trunk, p.$2, stride: 6), 0.006),
            reason: 'row $i',
          );
        }
        // The thighs' rings under the piece are the leg's own.
        for (final psi in const [0.0, 90.0, 180.0, 270.0]) {
          final a = m.form.pelvis.legPoint(0.63, psi);
          final b = m.form.legPoint(0.63, psi);
          expect(a.$1, closeTo(b.$1, 2e-4));
          expect(a.$3, closeTo(b.$3, 2e-4));
        }
      });

      test('says where things are worn and held', () {
        final names = (g.extras['attachPoints'] as List).cast<String>();
        expect(names, containsAll(facetAttachNames));
        final nodes = {
          for (final n in g.nodes)
            if (n['extras'] case {'attach': final String a}) a: n,
        };
        expect(nodes.keys, containsAll(names));
        // Each one hangs on a joint of the skeleton.
        for (final n in nodes.values) {
          final at = g.nodes.indexOf(n);
          final up = g.nodes.firstWhere(
            (p) => (p['children'] as List?)?.contains(at) ?? false,
          );
          expect(facetJoints, contains(up['name']));
        }
      });

      test('carries its design, and is the same file every time', () {
        final back = realisticGlbDesign(e.glb)!;
        expect(back.toJson(), design.toJson());
        expect(RealisticDesign.isRealistic(back.toJson()), isTrue);
        expect(g.extras['style'], 'realistic');
        expect(_export(design).glb, e.glb);
      });

      test('the body sliders change the file', () {
        Map<String, List<num>> places(_Glb f) => {
          for (final n in f.nodes)
            if (n['mesh'] != null)
              n['name'] as String: f.read(
                f.attributes(f.meshes[n['mesh'] as int])['POSITION'] as int,
              ),
        };
        final base = places(g);
        final cases = <String, RealisticDesign>{
          for (final (name, lo, hi) in [
            (
              'height',
              const Proportions(height: 0.85),
              const Proportions(height: 1.15),
            ),
            (
              'head',
              const Proportions(head: 0.85),
              const Proportions(head: 1.15),
            ),
            (
              'legs',
              const Proportions(legs: 0.85),
              const Proportions(legs: 1.15),
            ),
            (
              'shoulders',
              const Proportions(shoulders: 0.85),
              const Proportions(shoulders: 1.15),
            ),
            (
              'build',
              const Proportions(build: 0.85),
              const Proportions(build: 1.15),
            ),
          ]) ...{
            '$name low': design.copyWith(proportions: lo),
            '$name high': design.copyWith(proportions: hi),
          },
          for (final id in BodyTweaks.ids) ...{
            '$id -1': design.copyWith(tweaks: BodyTweaks.fromJson({id: -1.0})),
            '$id +1': design.copyWith(tweaks: BodyTweaks.fromJson({id: 1.0})),
          },
        };
        for (final MapEntry(key: name, value: d) in cases.entries) {
          final file = _export(d).glb;
          final now = places(_Glb(file));
          expect(now.keys, base.keys, reason: name);
          var moved = 0.0;
          for (final k in base.keys) {
            expect(now[k]!.length, base[k]!.length, reason: '$name $k');
            expect(now[k]!.every((v) => v.isFinite), isTrue, reason: name);
            for (var i = 0; i < base[k]!.length; i++) {
              final dd = (now[k]![i] - base[k]![i]).abs() + 0.0;
              if (dd > moved) moved = dd;
            }
          }
          expect(moved, greaterThan(0.002), reason: name);
          expect(realisticGlbDesign(file)!.toJson(), d.toJson());
        }
        // Taller is taller, in the file.
        final tall = _Glb(
          _export(design.copyWith(proportions: const Proportions(height: 1.15)))
              .glb,
        );
        expect(tall.extras['height'], closeTo(design.spec.height * 1.15, 0.02));
      });

      test('carries moves as animations of its joints', () {
        // A nod: the head turned down and back, every other joint still.
        final hips = facetBindJoints(design.spec)['hips']!;
        final clip = FacetClip(
          name: 'nod',
          times: Float32List.fromList([0, 0.5, 1]),
          rotations: {
            for (final j in facetJoints)
              j: Float32List.fromList([
                for (final a in [0.0, 0.3, 0.0]) ...[
                  j == 'head' ? math.sin(a / 2) : 0,
                  0,
                  0,
                  j == 'head' ? math.cos(a / 2) : 1,
                ],
              ]),
          },
          hips: Float32List.fromList([
            for (var k = 0; k < 3; k++) ...[hips.x, hips.y, hips.z],
          ]),
        );
        final f = _Glb(_export(design, clips: [clip]).glb);
        final anims = (f.json['animations']! as List).cast<Map>();
        expect(anims.single['name'], 'nod');
        final moved = {
          for (final c in anims.single['channels'] as List)
            f.nodes[((c as Map)['target'] as Map)['node'] as int]['name'],
        };
        expect(moved, containsAll(facetJoints));
        expect((f.extras['clips'] as Map).keys, ['nod']);
      });
    });
  }

  test('the woman is not the man', () {
    final m = RealisticDesign(name: 'm', sex: RealisticSex.male).spec;
    final w = RealisticDesign(name: 'w', sex: RealisticSex.female).spec;
    expect(w.height, lessThan(m.height));
    expect(w.shoulderX, lessThan(m.shoulderX));
    // Her waist narrower beside her hips than his.
    // The hips' width (the widest of the trunk below the waist) and the
    // waist's (the narrowest between the hips and the chest).
    double hips(FacetSpec s) => s.torso
        .where((r) => r.y < s.spineY)
        .map((r) => r.w)
        .reduce((a, b) => a > b ? a : b);
    double ratio(FacetSpec s) {
      final waist = s.torso
          .where((r) => r.y > s.hipsY && r.y < s.chestY)
          .map((r) => r.w)
          .reduce((a, b) => a < b ? a : b);
      return waist / hips(s);
    }

    // Hers well under two thirds; his nearly straight.
    expect(ratio(w), lessThan(0.66));
    expect(ratio(m), greaterThan(0.8));
    expect(ratio(w), lessThan(ratio(m) - 0.2));
    // Her shoulders narrower beside her hips than his.
    expect(w.shoulderX / hips(w), lessThan(m.shoulderX / hips(m) - 0.12));
    // Her chest is modelled: on the skin itself (no underwear), it
    // stands well forward of her ribs under it, as his does not.
    double bust(RealisticSex sex) {
      final b = RealisticBody.build(
        RealisticDesign(name: 'b', sex: sex, underwear: false),
      );
      double front(String part) {
        final pos = b.parts.firstWhere((p) => p.name == part).pos;
        var z = -9.0;
        for (var i = 2; i < pos.length; i += 3) {
          if (pos[i] > z) z = pos[i];
        }
        return z;
      }

      return front('body_chest') - front('body_belly');
    }

    expect(bust(RealisticSex.female), greaterThan(0.03));
    expect(
      bust(RealisticSex.female),
      greaterThan(bust(RealisticSex.male) + 0.02),
    );
    // Slimmer arms, smaller hands and feet.
    expect(w.arm[5].rx, lessThan(m.arm[5].rx * 0.8));
    expect(w.handLen, lessThan(m.handLen * 0.9));
    expect(w.footLen, lessThan(m.footLen * 0.92));
  });

  test('a design round trips', () {
    final d = RealisticDesign(
      name: 'Someone',
      sex: RealisticSex.female,
      proportions: const Proportions(height: 1.1, build: 0.9),
      tweaks: const BodyTweaks(hips: 0.5, armLength: -0.25),
      stubble: 0.4,
      underwear: false,
    );
    final j = jsonDecode(jsonEncode(d.toJson())) as Map<String, Object?>;
    expect(RealisticDesign.fromJson(j).toJson(), d.toJson());
    expect(j['kind'], 'character');
    expect(j['model'], 'realistic');
  });
}
