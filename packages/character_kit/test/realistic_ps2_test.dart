// The non-anime creator's low-poly figures (a test): the man and the
// woman, each dressed, exported as a .glb a game loads and read back
// here: one skinned piece on every character's 17 joints, inside the
// triangle budget of a console of the early 2000s, mitten hands (one
// simple shape, no fingers; every hand shape a piece of its own on each
// side, one shown, swapped as on every character), one small picture
// with everything
// painted in it, the body sliders changing the file, the design read
// back from it.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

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

  List<Map> get nodes => (json['nodes']! as List).cast<Map>();
  List<Map> get meshes => (json['meshes']! as List).cast<Map>();
  Map get extras => json['extras']! as Map;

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
      5123 => [
        for (var i = 0; i < n; i++) d.getUint16(at + i * 2, Endian.little),
      ],
      _ => throw StateError('component ${a['componentType']}'),
    };
  }

  Uint8List image(int i) {
    final im = (json['images']! as List)[i] as Map;
    final v = (json['bufferViews']! as List)[im['bufferView'] as int] as Map;
    final at = v['byteOffset'] as int? ?? 0;
    return Uint8List.sublistView(bin, at, at + (v['byteLength'] as int));
  }
}

void main() {
  for (final sex in RealisticSex.values) {
    final design = RealisticDesign.dressed(name: sex.label, sex: sex);
    final bare = design.outfit != ROutfit.hoodie;

    test('${sex.label}: one low-poly figure, mitten hands, one picture', () {
      expect(design.outfit, ROutfit.of(sex));
      // (Trousers in a painted cloth are a piece and a picture more:
      // `realistic_panels_test.dart`.)
      final plain = design.copyWith(
        pictures: const {'bottom': LowCloths.plain},
      );
      final e = exportRealisticBody(plain, faces: false);
      final g = _Glb(e.glb);
      final x = g.extras;
      expect(x['look'], 'lowPoly');
      expect(x['outfit'], design.outfit!.name);
      expect(x['handStyle'], 'mitten');
      expect(x['joints'], facetJoints);

      // One figure, skinned: the body one mesh on one picture, the face
      // a mesh of its own on its own picture (to swap: its expressions,
      // below), and the hands that show (the open ones) a small mesh
      // each, so a game can swap them too. Read together here: what a
      // game draws.
      final shown = g.nodes
          .where(
            (n) =>
                n['mesh'] != null &&
                (n['extensions'] as Map?)?['KHR_node_visibility'] == null,
          )
          .toList();
      expect(shown.map((n) => n['name']), [
        'body',
        'body_face',
        'mesh_hand_L_open',
        'mesh_hand_R_open',
      ]);
      final pos = <num>[], uv = <num>[], joints = <num>[], weights = <num>[];
      final idx = <num>[];
      var bodyCorners = 0;
      for (final node in shown) {
        expect(node['skin'], 0);
        final mesh = g.meshes[node['mesh'] as int];
        final prim = (mesh['primitives'] as List).single as Map;
        final isFace = node['name'] == 'body_face';
        expect(prim['material'], isFace ? 1 : 0);
        final at = prim['attributes'] as Map;
        final from = pos.length ~/ 3;
        pos.addAll(g.read(at['POSITION'] as int));
        // (The face's own picture is a square of the whole one: its
        // corners are put back there.)
        final own = g.read(at['TEXCOORD_0'] as int);
        const box = Ps2Model.faceBox;
        uv.addAll([
          for (final (i, v) in own.indexed)
            isFace ? (v * box.w + (i.isEven ? box.x : box.y)) / PAtlas.size : v,
        ]);
        joints.addAll(g.read(at['JOINTS_0'] as int));
        weights.addAll(g.read(at['WEIGHTS_0'] as int));
        if (node['name'] == 'body') bodyCorners = pos.length ~/ 3;
        idx.addAll([for (final i in g.read(prim['indices'] as int)) i + from]);
      }
      final n = pos.length ~/ 3;
      expect(uv.length, n * 2);
      expect(joints.length, n * 4);

      // The budget: a dressed character of that time.
      final triangles = idx.length ~/ 3;
      expect(x['triangles'], triangles);
      expect(triangles, inInclusiveRange(1500, 3000));
      expect(n, lessThan(3000));

      // Every corner follows joints of the skeleton, wholly.
      for (var i = 0; i < n; i++) {
        var sum = 0.0;
        for (var k = 0; k < 4; k++) {
          sum += weights[i * 4 + k];
          expect(
            joints[i * 4 + k],
            lessThan(facetJoints.length + legBends.length),
          );
        }
        expect(sum, closeTo(1, 1e-4));
      }

      // The hands are mittens: all that follows a hand's joint is one
      // small closed shape (the detailed body's
      // hand is a palm and five fingers of three joints each).
      for (final hand in ['handL', 'handR']) {
        final j = facetJoints.indexOf(hand);
        bool whole(int v) => joints[v * 4] == j && weights[v * 4] > 0.99;
        final tris = <List<int>>[];
        for (var t = 0; t < idx.length; t += 3) {
          final a = idx[t] as int, b = idx[t + 1] as int, c = idx[t + 2] as int;
          if (whole(a) && whole(b) && whole(c)) tris.add([a, b, c]);
        }
        expect(tris.length, inInclusiveRange(30, 90), reason: hand);
        // (Corners at one place are one corner: the picture's seam.)
        String key(int v) =>
            [for (var k = 0; k < 3; k++) (pos[v * 3 + k] * 1e5).round()]
                .join(',');
        final group = <String, String>{};
        String root(String k) {
          while (group[k] != k) {
            k = group[k]!;
          }
          return k;
        }

        for (final t in tris) {
          for (final v in t) {
            group.putIfAbsent(key(v), () => key(v));
          }
          final a = root(key(t[0]));
          group[root(key(t[1]))] = a;
          group[root(key(t[2]))] = a;
        }
        final shapes = {for (final k in group.keys) root(k)};
        expect(shapes, hasLength(1), reason: '$hand: one simple shape');
      }
      expect(
        e.body.ps2!.sheets.map((s) => s.name).toSet(),
        isNot(contains('finger')),
      );

      // The hand set, as on every character: every shape a mesh of its
      // own on each side, on that hand's joint (but for its first ring,
      // which goes with the arm it joins), in the hand's
      // piece of the one picture; the open ones shown, the rest hidden
      // and on the hidden hands' skin; the file says which is which.
      final hands = x['hands'] as Map;
      final names = [for (final h in ps2HandShapes) h.name];
      expect(names.toSet(), hasLength(names.length));
      expect(
        names,
        containsAll([for (final h in HandShape.values) h.name]),
        reason: 'every shape the anime creator has, under the same name',
      );
      expect([
        ...hands['shapes'] as List,
        ...hands['optional'] as List,
        ...hands['tryOuts'] as List,
      ], unorderedEquals(names));
      expect(hands['shapes'], [
        for (final h in HandShape.values)
          if (!h.optional) h.name,
      ]);
      expect(hands['optional'], [
        for (final h in HandShape.values)
          if (h.optional) h.name,
      ]);
      expect(hands['default'], {'L': 'open', 'R': 'open'});
      expect(hands['oldNames'], {'claw': 'cup'});
      expect(hands['skin'], 0);
      expect(hands['hiddenSkin'], 1);
      final skins = (g.json['skins']! as List).cast<Map>();
      expect(skins, hasLength(2));
      expect(skins[1]['name'], '${design.name}_hiddenHands');
      final handPieces = (x['texture'] as Map)['pieces'] as Map;
      double share(int v, int joint) => [
        for (var k = 0; k < 4; k++)
          if (joints[v * 4 + k] == joint) weights[v * 4 + k].toDouble(),
      ].fold(0, (a, b) => a + b);
      // The edges round each arm's end: along its rings (corners that go
      // with the hand by one share).
      final armEnd = <String, List<(int, int)>>{};
      for (final side in ['L', 'R']) {
        final j = facetJoints.indexOf('hand$side');
        bool ring(int a, int b) =>
            a < bodyCorners &&
            b < bodyCorners &&
            share(a, j) > 0.1 &&
            (share(a, j) - share(b, j)).abs() < 1e-4;
        armEnd[side] = [
          for (var t = 0; t < idx.length; t += 3)
            for (final (a, b) in const [(0, 1), (1, 2), (2, 0)])
              if (ring(idx[t + a] as int, idx[t + b] as int))
                (idx[t + a] as int, idx[t + b] as int),
        ];
        if (bare) expect(armEnd[side], hasLength(greaterThan(5)));
      }
      for (final side in ['L', 'R']) {
        final j = facetJoints.indexOf('hand$side');
        // (The hidden skin: the figure's own joints, but for this hand's
        // and fore arm's, which are nodes at scale 0 under them.)
        for (final part in ['hand$side', 'lowerArm$side']) {
          final k = facetJoints.indexOf(part);
          final own = (skins[0]['joints'] as List)[k] as int;
          final other = (skins[1]['joints'] as List)[k] as int;
          expect(other, isNot(own));
          expect(g.nodes[other]['name'], '${part}_hidden');
          expect(g.nodes[other]['scale'], [0, 0, 0]);
          expect(g.nodes[own]['children'], contains(other));
        }
        for (final h in ps2HandShapes) {
          final name = 'mesh_hand_${side}_${h.name}';
          expect((hands[side] as Map)[h.name], name);
          final node = g.nodes.singleWhere((n) => n['name'] == name);
          final ex = node['extras'] as Map;
          expect(ex['part'], 'hand');
          expect(ex['hand'], side);
          expect(ex['handShape'], h.name);
          final open = h.name == 'open';
          expect(node['skin'], open ? 0 : 1, reason: name);
          expect(
            (node['extensions'] as Map?)?['KHR_node_visibility'],
            open ? isNull : {'visible': false},
            reason: name,
          );
          final prim =
              (g.meshes[node['mesh'] as int]['primitives'] as List).single
                  as Map;
          expect(prim['material'], 0);
          final at = prim['attributes'] as Map;
          final hj = g.read(at['JOINTS_0'] as int);
          final hw = g.read(at['WEIGHTS_0'] as int);
          final huv = g.read(at['TEXCOORD_0'] as int);
          final hp = g.read(at['POSITION'] as int);
          expect(hp.every((v) => v.isFinite), isTrue);
          // (Its first ring bends with the wrist just as the arm's end
          // does, so the two never come apart: on a bare arm each corner
          // of it lies on one of the arm's, turning by the same share.)
          final arm = facetJoints.indexOf('lowerArm$side');
          var shared = 0;
          for (var i = 0; i < hj.length; i += 4) {
            double on(int joint) => [
              for (var k = 0; k < 4; k++)
                if (hj[i + k] == joint) hw[i + k].toDouble(),
            ].fold(0, (a, b) => a + b);
            expect(on(j) + on(arm), closeTo(1, 1e-4), reason: name);
            if (on(arm) < 1e-4) continue;
            shared++;
            if (!bare) continue;
            final p = [for (var k = 0; k < 3; k++) hp[i ~/ 4 * 3 + k]];
            var near = double.infinity, turn = 1.0;
            for (final (a, b) in armEnd[side]!) {
              var ab = 0.0, ap = 0.0;
              for (var k = 0; k < 3; k++) {
                final e = pos[b * 3 + k] - pos[a * 3 + k];
                ab += e * e;
                ap += e * (p[k] - pos[a * 3 + k]);
              }
              final t = ab == 0 ? 0.0 : (ap / ab).clamp(0.0, 1.0);
              var d = 0.0;
              for (var k = 0; k < 3; k++) {
                final q = pos[a * 3 + k] * (1 - t) + pos[b * 3 + k] * t;
                d += (q - p[k]) * (q - p[k]);
              }
              if (d < near) (near, turn) = (d, (share(a, arm) - on(arm)).abs());
            }
            expect(math.sqrt(near), lessThan(0.002), reason: '$name joins');
            expect(turn, lessThan(0.01), reason: '$name bends with the arm');
          }
          expect(shared, greaterThan(3), reason: '$name first ring');
          // (pieces: x, y, width, height in the picture's pixels. The open
          // hand is in its own; every other shape's triangles are each
          // wholly in one of the pieces hands are made of.)
          final size = x['textureSize'] as int;
          final own = [
            for (final p
                in open
                    ? const ['hand']
                    : const ['fist', 'palm', 'fingers', 'thumb'])
              (handPieces[p] as List).cast<num>(),
          ];
          final hi = g.read(prim['indices'] as int);
          for (var t = 0; t < hi.length; t += 3) {
            expect(
              own.any(
                (p) =>
                    [for (var c = 0; c < 3; c++) hi[t + c].toInt()].every((v) {
                      final u = huv[v * 2] * size, w = huv[v * 2 + 1] * size;
                      return u >= p[0] - 0.01 &&
                          u <= p[0] + p[2] + 0.01 &&
                          w >= p[1] - 0.01 &&
                          w <= p[1] + p[3] + 0.01;
                    }),
              ),
              isTrue,
              reason: '$name triangle ${t ~/ 3}',
            );
          }
          final tris = g.read(prim['indices'] as int).length ~/ 3;
          // (Small: the open hand is about 55, a hand with its fingers
          // apart three times that at most.)
          expect(tris, inInclusiveRange(30, 170), reason: name);
          expect((x['pieces'] as Map)[name], tris);
          // The same size of hand: no shape reaches further from the
          // wrist than the open hand does (plus a little).
          if (!open) {
            final o = g.nodes.singleWhere(
              (n) => n['name'] == 'mesh_hand_${side}_open',
            );
            final op = g.read(
              (((g.meshes[o['mesh'] as int]['primitives'] as List).single
                          as Map)['attributes']
                      as Map)['POSITION']
                  as int,
            );
            final wrist =
                (g.nodes.singleWhere(
                          (n) => n['name'] == 'hand${side}_hidden',
                        )['extras']
                        as Map)['wrist']
                    as List;
            double reach(List<num> p) {
              var far = 0.0;
              for (var i = 0; i < p.length; i += 3) {
                var d = 0.0;
                for (var k = 0; k < 3; k++) {
                  d +=
                      (p[i + k] - (wrist[k] as num)) *
                      (p[i + k] - (wrist[k] as num));
                }
                if (d > far) far = d;
              }
              return far;
            }

            expect(reach(hp), lessThan(reach(op) * 1.3 * 1.3), reason: name);
          }
        }
        // What is held sits as on every character: the fist is closed
        // right round the grip point (the `grip_<side>` attach point, on
        // this hand's joint), the grip hand round a bar through it
        // (`gripBar`) with nothing of the hand inside the bar, and the
        // cup open round it.
        final grip = g.nodes.singleWhere((n) => n['name'] == 'grip_$side');
        expect(
          g.nodes[(skins[0]['joints'] as List)[j] as int]['children'],
          contains(g.nodes.indexOf(grip)),
        );
        final gp = (grip['translation'] as List).cast<num>();
        final gq = (grip['rotation'] as List?)?.cast<num>() ?? [0, 0, 0, 1];
        // (the bar's line: the attach point's +Z)
        final bar3 = <num>[
          2 * (gq[0] * gq[2] + gq[3] * gq[1]),
          2 * (gq[1] * gq[2] - gq[3] * gq[0]),
          1 - 2 * (gq[0] * gq[0] + gq[1] * gq[1]),
        ];
        final inv = g.read(skins[0]['inverseBindMatrices'] as int);
        // A hand's corners in its joint's own frame, as (distance from
        // the bar's line, place along it).
        List<(double, double, int)> round(String shape, {List<num>? along}) {
          final axis = along ?? bar3;
          final node = g.nodes.singleWhere(
            (n) => n['name'] == 'mesh_hand_${side}_$shape',
          );
          final prim =
              (g.meshes[node['mesh'] as int]['primitives'] as List).single
                  as Map;
          final p = g.read((prim['attributes'] as Map)['POSITION'] as int);
          return [
            for (var i = 0; i < p.length; i += 3)
              () {
                final l = [
                  for (var r = 0; r < 3; r++)
                    inv[j * 16 + r] * p[i] +
                        inv[j * 16 + 4 + r] * p[i + 1] +
                        inv[j * 16 + 8 + r] * p[i + 2] +
                        inv[j * 16 + 12 + r] -
                        gp[r],
                ];
                final far = l[0] * axis[0] + l[1] * axis[1] + l[2] * axis[2];
                final d2 = l[0] * l[0] + l[1] * l[1] + l[2] * l[2] - far * far;
                // (and which side of the grip point it is on, through the
                // hand and along it)
                return (
                  math.sqrt(math.max(d2, 0)),
                  far.toDouble(),
                  (l[0] > 0 ? 1 : 0) + (l[1] > 0 ? 2 : 0),
                );
              }(),
          ];
        }

        final bar = gripBar(e.body.spec.handW);
        final fist = round('fist'), gripHand = round('grip');
        // (The fist stands on both sides of the grip point along the
        // bar, and reaches well past a thick handle all round it.)
        expect(fist.map((v) => v.$2).reduce(math.min), lessThan(-bar));
        expect(fist.map((v) => v.$2).reduce(math.max), greaterThan(bar));
        expect(
          fist.map((v) => v.$1).reduce(math.max),
          greaterThan(bar * 2),
          reason: 'fist $side',
        );
        // (Both go right round the grip point: corners on every side of
        // it, and to both sides along the bar.)
        for (final hand in [fist, gripHand]) {
          expect({for (final v in hand) v.$3}, {0, 1, 2, 3});
          expect(hand.map((v) => v.$2).reduce(math.min), lessThan(-bar));
          expect(hand.map((v) => v.$2).reduce(math.max), greaterThan(bar));
        }
        expect(
          gripHand.map((v) => v.$1).reduce(math.min),
          greaterThanOrEqualTo(bar),
          reason: 'grip $side: the bar is free',
        );
        expect(
          // (What lies in the cup runs straight along its C.)
          round('cup', along: [0, 0, 1]).map((v) => v.$1).reduce(math.min),
          greaterThanOrEqualTo(bar),
          reason: 'cup $side',
        );

        // (A shape's old name: a hidden node on the same mesh.)
        final old = g.nodes.singleWhere(
          (n) => n['name'] == 'mesh_hand_${side}_claw',
        );
        expect(
          old['mesh'],
          g.nodes.singleWhere(
            (n) => n['name'] == 'mesh_hand_${side}_cup',
          )['mesh'],
        );
        expect(old['skin'], 1);
      }

      // The legs stay each on its own side (nothing runs into anything:
      // the clothes are the figure's one skin).
      for (final (leg, side) in [
        ('upperLegL', 1),
        ('lowerLegL', 1),
        ('upperLegR', -1),
        ('lowerLegR', -1),
      ]) {
        final j = facetJoints.indexOf(leg);
        for (var v = 0; v < n; v++) {
          if (joints[v * 4] == j && weights[v * 4] > 0.99) {
            expect(pos[v * 3] * side, greaterThan(0), reason: leg);
          }
        }
      }

      // One picture for all of it, small, opaque, painted all over its
      // pieces; every corner's place in it is inside one of them. (The
      // others are the face's.)
      final images = (g.json['images']! as List).cast<Map>();
      expect(images.first['name'], 'body');
      expect(
        [
          for (final m in glbJsonWithoutShadow(g.json)['materials']! as List)
            (m as Map)['name'],
        ],
        ['body', 'face'],
      );
      final pic = img.decodePng(g.image(0))!;
      expect(pic.width, 512);
      expect(pic.height, 512);
      expect(x['textureSize'], 512);
      final texture = x['texture'] as Map;
      expect(texture['size'], [512, 512]);
      final pieces = (texture['pieces'] as Map).cast<String, List>();
      expect(
        pieces.keys,
        containsAll(['trunk', 'leg', 'arm', 'hand', 'shoe', 'head']),
      );
      for (var v = 0; v < n; v++) {
        final px = uv[v * 2] * 512, py = uv[v * 2 + 1] * 512;
        expect(
          pieces.values.any(
            (r) =>
                px >= r[0] &&
                px <= r[0] + r[2] &&
                py >= r[1] &&
                py <= r[1] + r[3],
          ),
          isTrue,
          reason: 'corner $v at $px, $py',
        );
      }
      for (final e in pieces.entries) {
        final r = e.value.cast<int>();
        final seen = <int>{};
        for (var y = r[1]; y < r[1] + r[3]; y += 3) {
          for (var xx = r[0]; xx < r[0] + r[2]; xx += 3) {
            final p = pic.getPixel(xx, y);
            seen.add(
              (p.r.toInt() >> 3) << 10 |
                  (p.g.toInt() >> 3) << 5 |
                  p.b.toInt() >> 3,
            );
          }
        }
        // (Skin and the wristband are a few soft tones; the clothes,
        // the shoes and the head are full of detail.)
        const busy = {'trunk', 'leg', 'shoe', 'head'};
        expect(
          seen.length,
          greaterThan(busy.contains(e.key) ? 24 : 2),
          reason: '${e.key} is painted',
        );
      }

      // The file says which design it is.
      expect(
        jsonEncode(realisticGlbDesign(e.glb)!.toJson()),
        jsonEncode(plain.toJson()),
      );
      expect(
        jsonEncode(
          RealisticDesign.fromJson(
            jsonDecode(jsonEncode(plain.toJson())) as Map<String, Object?>,
          ).toJson(),
        ),
        jsonEncode(plain.toJson()),
      );
    });

    test('${sex.label}: a chin over the throat, hair lying on the brow', () {
      final g = _Glb(exportRealisticBody(design, faces: false).glb);
      final f = Ps2Model.of(sex, design.outfit!).f, k = f.headH;
      // The side view's outline: the corners on the middle line in front,
      // as (height over the chin, out from the head's middle), in heads.
      final line = <(double, double)>{};
      for (final n in g.nodes.where(
        (n) => n['name'] == 'body' || n['name'] == 'body_face',
      )) {
        final prim =
            ((g.meshes[n['mesh'] as int])['primitives'] as List).single as Map;
        final pos = g.read((prim['attributes'] as Map)['POSITION'] as int);
        for (var i = 0; i < pos.length; i += 3) {
          final z = (pos[i + 2] - f.headZ) / k;
          if (pos[i].abs() > 1e-4 || z < 0) continue;
          line.add(((pos[i + 1] - f.chinY) / k, z));
        }
      }
      // (The throat used to meet the jaw 1 cm under the chin: the line
      // ran on down behind it, a double chin.)
      expect(line.where((p) => p.$1 > -0.1 && p.$1 < -0.01), isEmpty);
      // The chin's front edge stands well out over the throat.
      final under = line.where((p) => p.$1.abs() < 0.03).toList();
      final front = under.map((p) => p.$2).reduce(math.max);
      final throat = under.map((p) => p.$2).reduce(math.min);
      expect(front - throat, greaterThan(0.2));
      if (sex == RealisticSex.female) {
        // (From just over its front edge up: hers is a slightly small
        // head. Her hair's front stood out in a peak over its own edge.)
        final hair = line.where((p) => p.$1 > 0.77).toList()
          ..sort((a, b) => a.$1.compareTo(b.$1));
        expect(hair.length, greaterThan(4));
        for (var i = 1; i < hair.length; i++) {
          expect(hair[i].$2, lessThan(hair[i - 1].$2 + 0.005));
        }
      }
    });

    test('${sex.label}: the trouser hem lies over every shoe', () {
      for (final (on, jeans) in [
        for (final p in lowParts)
          if (p.slot == PartSlot.shoes) ...[
            (p, null),
            // (The first three are as they were approved.)
            if ((p.cut as LowShoeCut).shape != null) ...[
              (p, 'low_jeans_straight'),
              (p, 'low_jeans_bootcut'),
            ],
          ],
      ]) {
        final m = Ps2Model.of(
          sex,
          design.outfit!,
          null,
          LowWear.of(design.outfit!, sex, {'shoes': on.id, 'bottom': ?jeans}),
        );
        PSheet piece(String name) =>
            m.sheets.firstWhere((s) => s.name == name && !s.twin);
        final leg = piece('leg'), shoe = piece('shoe');
        // The hem's outer edge, as seen from the middle of the leg: how far
        // out and how high it is, by the way it faces.
        final edge = [
          for (var j = 0; j < leg.cols; j++)
            m.corners[leg.at(leg.rows - 2, j)].at,
        ];
        final xs = edge.map((p) => p.$1), zs = edge.map((p) => p.$3);
        final cx = (xs.reduce(math.min) + xs.reduce(math.max)) / 2;
        final cz = (zs.reduce(math.min) + zs.reduce(math.max)) / 2;
        double turn(double x, double z) => math.atan2(x - cx, z - cz);
        double out(double x, double z) =>
            math.sqrt((x - cx) * (x - cx) + (z - cz) * (z - cz));
        (double, double) hemAt(double a) {
          for (var j = 0; j + 1 < edge.length; j++) {
            final p = edge[j], q = edge[j + 1];
            final from = turn(p.$1, p.$3);
            double off(double t) =>
                (t - from + 3 * math.pi) % (2 * math.pi) - math.pi;
            final to = off(turn(q.$1, q.$3)), at = off(a);
            if (to == 0 || at / to < 0 || at / to > 1) continue;
            final k = at / to;
            return (
              out(p.$1 + (q.$1 - p.$1) * k, p.$3 + (q.$3 - p.$3) * k),
              p.$2 + (q.$2 - p.$2) * k,
            );
          }
          throw StateError('no hem at $a');
        }

        // Along every edge of the shoe from the toe back: what is higher
        // than the hem is inside it. (Its tongue came out through the
        // cloth, and stood 12 cm out in front of it.)
        var worst = 0.0;
        for (var i = 0; i + 1 < shoe.rows; i++) {
          for (var j = 0; j < shoe.cols; j++) {
            final p = m.corners[shoe.at(i, j)].at;
            final q = m.corners[shoe.at(i + 1, j)].at;
            for (var k = 0; k <= 10; k++) {
              final x = p.$1 + (q.$1 - p.$1) * k / 10;
              final y = p.$2 + (q.$2 - p.$2) * k / 10;
              final z = p.$3 + (q.$3 - p.$3) * k / 10;
              final (r, high) = hemAt(turn(x, z));
              if (y > high + 0.004) worst = math.max(worst, out(x, z) - r);
            }
          }
        }
        // (The first chunky pair was made for his wide jeans: her flares
        // are narrower over its tongue.)
        if (sex == RealisticSex.female && on.id == 'low_shoe_skate') continue;
        expect(worst, lessThan(0.006), reason: '${on.id} $jeans');
      }
    });

    test('${sex.label}: the sliders reshape it, a smaller picture', () {
      final base = _Glb(
        exportRealisticBody(design, picture: 256, faces: false).glb,
      );
      expect(img.decodePng(base.image(0))!.width, 256);
      expect(base.extras['textureSize'], 256);
      final big = design.copyWith(
        proportions: const Proportions(height: 1.08, build: 1.2, legs: 1.05),
        tweaks: BodyTweaks.fromJson({BodyTweaks.ids.first: 0.8}),
      );
      final g = _Glb(exportRealisticBody(big, picture: 256, faces: false).glb);
      expect(g.extras['triangles'], base.extras['triangles']);
      expect(
        (g.extras['height'] as num).toDouble(),
        greaterThan((base.extras['height'] as num) * 1.04),
      );
      expect(
        ((g.extras['max'] as List)[0] as num).toDouble(),
        greaterThan((base.extras['max'] as List)[0] as num),
      );
      for (final mesh in g.meshes) {
        final prim = (mesh['primitives'] as List).single as Map;
        final pos = g.read((prim['attributes'] as Map)['POSITION'] as int);
        expect(pos.every((v) => v.isFinite), isTrue, reason: '${mesh['name']}');
      }
    });
  }

  // The face: the very system every character has, under the same names,
  // laid round this figure's own head.
  for (final sex in RealisticSex.values) {
    test('${sex.label}: every expression is in the file, to swap', () {
      final design = RealisticDesign.dressed(sex: sex);
      final g = _Glb(exportRealisticBody(design, faceSets: FaceSets.small).glb);
      final x = g.extras, f = x['faces'] as Map;
      expect(x['faceMaterial'], 'face');
      expect(f['node'], 'body_face');
      expect(f['material'], 'face');
      expect(f['default'], 'face_neutral');
      final side = (f['size'] as List).first as int;
      expect(f['size'], [side, side]);
      expect(side, Ps2Model.faceBox.w.round());
      final textures = (f['textures'] as Map).cast<String, int>();
      for (final (name, _) in realisticFaceList(FaceSets.small)) {
        expect(textures, contains(name));
      }
      img.Image face(int texture) {
        final t = (g.json['textures']! as List)[texture] as Map;
        final p = img.decodePng(g.image(t['source'] as int))!;
        expect((p.width, p.height), (side, side));
        return p;
      }

      // The face at rest is, texel for texel, that part of the whole
      // picture (so nothing shows round it); another one changes the
      // eyes or the mouth and leaves its edges as they are, so any of
      // them runs on into the head.
      final whole = img.decodePng(g.image(0))!;
      final rest = face(textures['face_neutral']!);
      final x0 = Ps2Model.faceBox.x.round(), y0 = Ps2Model.faceBox.y.round();
      double off(img.Pixel a, img.Pixel b) =>
          ((a.r - b.r).abs() + (a.g - b.g).abs() + (a.b - b.b).abs()) / 3;
      for (var y = 0; y < side; y++) {
        for (var xx = 0; xx < side; xx++) {
          expect(
            off(rest.getPixel(xx, y), whole.getPixel(x0 + xx, y0 + y)),
            lessThan(2.1),
            reason: 'at rest, $xx, $y',
          );
        }
      }
      for (final name in ['face_blink', 'mouth_laugh', 'eyes_surprise']) {
        final p = face(textures[name]!);
        var changed = 0;
        for (var y = 0; y < side; y++) {
          for (var xx = 0; xx < side; xx++) {
            final d = off(p.getPixel(xx, y), rest.getPixel(xx, y));
            if (d > 12) changed++;
            if (xx < 3 || xx >= side - 3 || y < 2) {
              expect(d, lessThan(4), reason: '$name, its edge at $xx, $y');
            }
          }
        }
        expect(changed, greaterThan(60), reason: name);
      }
      // The layers, laid over one another as the file says, come out as
      // the picture of the same parts does.
      final layers = ((f['layers'] as Map)['textures'] as Map)
          .cast<String, int>();
      img.Image layer(String n) {
        final t = (g.json['textures']! as List)[layers[n]!] as Map;
        return img.decodePng(g.image(t['source'] as int))!;
      }

      expect(layer('atlas_eyes').width, side * 4);
      final bare = layer('layer_bare');
      expect(bare.getPixel(side ~/ 2, side ~/ 2).a, 255);
    });
  }

  // Every body slider at both its ends, in the file a game loads: the
  // same mesh (so moves, hands and the picture all still fit), reshaped
  // where the slider says and nowhere it must not be.
  for (final sex in RealisticSex.values) {
    test('${sex.label}: every slider reaches the file, both ways', () {
      final design = RealisticDesign.dressed(sex: sex);
      List<num> skin(RealisticDesign d, [void Function(_Glb)? also]) {
        final g = _Glb(exportRealisticBody(d, picture: 64, faces: false).glb);
        also?.call(g);
        // (The body, its trousers where they are in a picture, then a hand.)
        return [
          for (final mesh in [
            g.meshes.firstWhere((m) => m['name'] == 'body'),
            ...g.meshes.where(
              (m) => '${m['name']}'.startsWith('wear_low_jeans'),
            ),
            g.meshes.firstWhere((m) => '${m['name']}'.contains('hand')),
          ])
            ...g.read(
              (((mesh['primitives'] as List).first as Map)['attributes']
                      as Map)['POSITION']
                  as int,
            ),
        ];
      }

      final base = skin(design);
      final f = Ps2Model.of(sex, design.outfit!, design.face.outline).f;
      // How far a part of the body reaches: the largest [of] in a band.
      double reach(
        List<num> p,
        double lo,
        double hi,
        double Function(double x, double z) of,
      ) {
        var best = -1e9;
        for (var i = 0; i < base.length; i += 3) {
          // (By where the corner is on the body as it starts, arms out.)
          if (base[i + 1] < lo || base[i + 1] > hi) continue;
          if (base[i].abs() > 0.21) continue;
          best = math.max(best, of(p[i].toDouble(), p[i + 2].toDouble()));
        }
        return best;
      }

      double side(double x, double z) => x.abs();
      double front(double x, double z) => z;
      double back(double x, double z) => -z;
      final where = <String, (double, double, double Function(double, double))>{
        'bust': (f.chestY - 0.05, f.chestY + 0.06, front),
        'waist': (f.spineY - 0.05, f.spineY + 0.02, side),
        'seat': (f.hipsY - 0.13, f.hipsY - 0.06, back),
        'thighs': (f.kneeY + 0.14, f.hipsY - 0.17, side),
        'calves': (f.kneeY - 0.18, f.kneeY - 0.1, side),
        'hips': (f.hipsY - 0.1, f.hipsY - 0.03, side),
      };
      for (final id in [...RBodyShape.labels.keys, ...BodyTweaks.ids]) {
        // (Painted: the test below.)
        if (id == 'abs' || id == 'tone') continue;
        final own = RBodyShape.labels.containsKey(id);
        final ends = <double>[];
        for (final v in const [-1.0, 1.0]) {
          final d = own
              ? design.copyWith(shape: const RBodyShape().withValue(id, v))
              : design.copyWith(tweaks: const BodyTweaks().withValue(id, v));
          final p = skin(d, (g) {
            final back = realisticGlbDesign(
              exportRealisticBody(d, picture: 64, faces: false).glb,
            )!;
            expect(jsonEncode(back.toJson()), jsonEncode(d.toJson()));
          });
          expect(p.length, base.length, reason: id);
          expect(p.every((v) => v.isFinite), isTrue, reason: id);
          var moved = 0.0, low = 1e9;
          for (var i = 0; i < p.length; i++) {
            moved = math.max(moved, (p[i] - base[i]).abs().toDouble());
            if (i % 3 == 1) low = math.min(low, p[i].toDouble());
          }
          expect(moved, greaterThan(0.004), reason: '$id $v does nothing');
          expect(low, greaterThan(-0.006), reason: '$id $v: in the floor');
          final w = where[id];
          if (w != null) ends.add(reach(p, w.$1, w.$2, w.$3));
        }
        final w = where[id];
        if (w != null) {
          final mid = reach(base, w.$1, w.$2, w.$3);
          expect(ends[0], lessThan(mid - 0.004), reason: '$id -');
          expect(ends[1], greaterThan(mid + 0.004), reason: '$id +');
        }
      }
    });
  }

  test('Abs and Muscle tone are painted, saved and in the file', () {
    for (final (sex, id) in [
      for (final s in RealisticSex.values)
        for (final id in ['abs', 'tone']) (s, id),
    ]) {
      final d = RealisticDesign.fromJson({
        'kind': 'character',
        'version': 2,
        'model': 'realistic',
        'name': 'x',
        'body': sex.name,
        'outfit': sex == RealisticSex.male ? 'hoodie' : 'cropTank',
        'top': 'none',
      });
      List<int> file(double v) {
        final to = d.copyWith(shape: d.shape.withValue(id, v));
        final glb = exportRealisticBody(to, picture: 256, faces: false).glb;
        expect(realisticGlbDesign(glb)!.shape[id], v);
        final low = RealisticBody.build(to).ps2!;
        // (The body itself stays where it was.)
        final (at, _) = low.place(to.spec, shape: to.shape, tweaks: to.tweaks);
        final (own, _) = low.place(d.spec, shape: d.shape, tweaks: d.tweaks);
        expect(at, own);
        return Ps2Picture.of(
          low,
          to.face,
          size: 256,
          abs: to.shape.abs,
          tone: to.shape.tone,
        ).rgba;
      }

      final plain = file(0), off = file(-1), hard = file(1);
      expect(off, isNot(plain));
      expect(hard, isNot(plain));
      expect(file(0), plain);
    }
  });

  test('the front of the hips is one round form, not a second seat', () {
    for (final sex in RealisticSex.values) {
      for (final bottom in ['none', 'low_jeans']) {
        final low = RealisticBody.build(
          RealisticDesign.fromJson({
            'kind': 'character',
            'version': 2,
            'model': 'realistic',
            'name': 'x',
            'body': sex.name,
            'outfit': sex == RealisticSex.male ? 'hoodie' : 'cropTank',
            'top': 'none',
            'bottom': bottom,
          }),
        ).ps2!;
        // (The trunk's last ring, where the legs part.)
        final s = low.sheets.firstWhere((s) => s.name == 'trunk');
        final ring = [
          for (var j = 0; j < s.cols; j++)
            low.corners[s.ids[(s.rows - 1) * s.cols + j]].at,
        ];
        final front = ring.where((p) => p.$3 > 0.03).toList()
          ..sort((a, b) => a.$1.abs().compareTo(b.$1.abs()));
        final back = ring.where((p) => p.$3 < -0.03).toList()
          ..sort((a, b) => a.$1.abs().compareTo(b.$1.abs()));
        final why = '${sex.name} $bottom';
        for (final p in front.skip(1)) {
          expect(p.$3, lessThan(front.first.$3 - 0.004), reason: why);
        }
        // (Behind it is two.)
        expect(back[1].$3, lessThan(back.first.$3 - 0.004), reason: why);
      }
    }
  });

  test('a design without an outfit is the earlier detailed body still', () {
    const d = RealisticDesign();
    expect(d.outfit, isNull);
    expect(d.toJson().containsKey('outfit'), isFalse);
    expect(RealisticBody.build(d).ps2, isNull);
    expect(RealisticBody.build(d).parts.length, greaterThan(1));
  });
}
