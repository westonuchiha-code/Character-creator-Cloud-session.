import 'dart:math' as math;
// The non-anime (low-poly) figures' own clothes: worn through the base
// set's slots, colours and registry, on both bodies, and all of it in
// the exported file.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Map<String, Object?> _json(Uint8List glb) {
  final n = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + n)))
      as Map<String, Object?>;
}

String _hex(int c) =>
    '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

// The picture on the figure's own mesh in the file.
img.Image _bodyPicture(Uint8List glb) {
  final j = _json(glb);
  final n = ByteData.sublistView(glb).getUint32(12, Endian.little);
  final bin = Uint8List.sublistView(glb, 28 + n);
  Map at(String list, Object? i) => (j[list]! as List)[i! as int] as Map;
  final mesh = (j['meshes']! as List).cast<Map>().firstWhere(
    (m) => m['name'] == 'body',
  );
  final material = at(
    'materials',
    ((mesh['primitives'] as List).first as Map)['material'],
  );
  final map =
      (material['pbrMetallicRoughness'] as Map)['baseColorTexture'] as Map;
  final image = at('images', at('textures', map['index'])['source']);
  final view = at('bufferViews', image['bufferView']);
  final from = (view['byteOffset'] ?? 0) as int;
  return img.decodeImage(
    Uint8List.sublistView(bin, from, from + (view['byteLength'] as int)),
  )!;
}

void main() {
  test('the two creators share slots and registry, never the clothes', () {
    for (final slot in PartSlot.values) {
      expect(FacetParts.inSlot(slot).whereType<LowPart>(), isEmpty);
    }
    for (final p in lowParts) {
      expect(FacetParts.lowPart(p.slot, p.id), same(p));
      expect(LowWear.slots, contains(p.slot));
      expect(p.fits, {for (final s in RealisticSex.values) s.name});
      expect(ColorChannel.all, containsAll(p.channels));
      for (final w in p.colorways) {
        expect(p.channels, containsAll(w.colors.keys), reason: w.name);
      }
    }
    // Every ready-made outfit is made of parts there are.
    for (final o in ROutfit.values) {
      for (final e in lowOutfits[o]!.entries) {
        final slot = PartSlot.values.byName(e.key);
        expect(FacetParts.lowPart(slot, e.value), isNotNull, reason: e.value);
      }
    }
  });

  for (final sex in RealisticSex.values) {
    test('${sex.label}: every part goes on, alone and mixed, in budget', () {
      for (final o in ROutfit.values) {
        for (final p in lowParts) {
          final d = RealisticDesign(
            sex: sex,
            outfit: o,
            clothes: {p.slot.name: p.id},
          );
          expect(d.wear!.at(p.slot), same(p));
          final m = RealisticBody.build(d).ps2!;
          // (Hair and a hat that are pieces of their own have a budget of
          // their own: realistic_hair_test.dart.)
          expect(
            m.triangleCount -
                m
                    .headParts(d.spec)
                    .fold<int>(0, (a, part) => a + part.triangles),
            inInclusiveRange(1500, 3000),
            reason: '${o.name} with ${p.id}',
          );
          for (final c in m.corners) {
            final sum = c.weight.values.fold(0.0, (a, b) => a + b);
            expect(sum, closeTo(1, 1e-6), reason: p.id);
          }
        }
      }
    });

    test('${sex.label}: each outfit is in its exported file', () {
      for (final o in ROutfit.values) {
        final d = RealisticDesign(
          sex: sex,
          outfit: o,
          clothes: const {'neck': 'low_neck_two_chains'},
          colors: const {
            ColorChannel.top: 0xFF9BD12E,
            ColorChannel.bottom: 0xFF5C3F92,
          },
        );
        final glb = exportRealisticBody(d, faces: false, picture: 256).glb;
        final back = realisticGlbDesign(glb)!;
        expect(jsonEncode(back.toJson()), jsonEncode(d.toJson()));
        expect(back.wear!.paintKey, d.wear!.paintKey);
        final extras = _json(glb)['extras']! as Map;
        final clothes = (extras['clothes'] as List).cast<Map>();
        expect(
          {for (final c in clothes) c['slot']: c['id']},
          {...LowWear.outfitParts(o, sex), 'neck': 'low_neck_two_chains'},
        );
        for (final c in clothes) {
          final p = FacetParts.lowPart(
            PartSlot.values.byName(c['slot'] as String),
            c['id'] as String,
          )!;
          expect(c['colors'], {
            for (final ch in p.channels) ch: _hex(d.colors[ch] ?? p.own[ch]!),
          });
        }
      }
    });
  }

  test('a skirt is in the file: its mesh, picture, bones and clips', () {
    for (final sex in RealisticSex.values) {
      for (final p in lowParts) {
        if (p.slot != PartSlot.bottom) continue;
        if ((p.cut as LowBottomCut).skirt == null) continue;
        final d = RealisticDesign(
          sex: sex,
          outfit: ROutfit.of(sex),
          clothes: {'bottom': p.id, 'top': 'low_tank_crop'},
        );
        // (A stand, then a quick turn: a whole one in 0.6 s.)
        const n = 31;
        final turn = Float32List(n * 4), rest = Float32List(n * 4);
        final hips = Float32List(n * 3);
        for (var k = 0; k < n; k++) {
          final a = 2 * math.pi * ((k / 30 - 0.2) / 0.6).clamp(0.0, 1.0);
          turn.setAll(k * 4, [0, math.sin(a / 2), 0, math.cos(a / 2)]);
          rest[k * 4 + 3] = 1;
          hips[k * 3 + 1] = d.spec.hipsY;
        }
        final e = exportRealisticBody(
          d,
          faces: false,
          picture: 256,
          clips: [
            FacetClip(
              name: 'turn',
              times: Float32List.fromList([for (var k = 0; k < n; k++) k / 30]),
              rotations: {
                for (final j in facetJoints) j: j == 'hips' ? turn : rest,
              },
              hips: hips,
            ),
          ],
        );
        final j = _json(e.glb);
        final nodes = (j['nodes']! as List).cast<Map>();
        final extras = j['extras']! as Map;
        expect(realisticGlbDesign(e.glb)!.wear!.skirt, same(p));
        expect(extras['triangles'], inInclusiveRange(1500, 3000));
        final node = nodes.singleWhere((x) => x['name'] == 'wear_${p.id}');
        expect((node['extras'] as Map)['slot'], 'bottom');
        final mesh = (j['meshes']! as List)[node['mesh'] as int] as Map;
        final prim = (mesh['primitives'] as List).single as Map;
        final mat = (j['materials']! as List)[prim['material'] as int] as Map;
        expect(mat['name'], 'skirt');
        // Every bone of its chains is a joint of the skin, keyed in the clip.
        final joints = ((j['skins']! as List)[0] as Map)['joints'] as List;
        final chains =
            ((extras['cloth'] as Map)['panels'] as List).single['chains']
                as List;
        final clip = (j['animations']! as List).single as Map;
        final keyed = {
          for (final c in (clip['channels'] as List).cast<Map>())
            (c['target'] as Map)['node'],
        };
        for (final c in chains.cast<Map>()) {
          for (final b in c['joints'] as List) {
            final at = nodes.indexWhere((x) => x['name'] == b);
            expect(joints, contains(at), reason: '$b');
            expect(keyed, contains(at), reason: '$b');
          }
        }
        // The turn carries its hem out, as far as its cloth lets it.
        final skirt = RealisticBody.build(d).skirt!;
        final fan = (p.cut as LowBottomCut).skirt!.fan;
        double out(int k) {
          final (_, pos) = skirtClothKeys(
            skirt,
            FacetClip(
              name: 'turn',
              times: Float32List.fromList([for (var k = 0; k < n; k++) k / 30]),
              rotations: {
                for (final j in facetJoints) j: j == 'hips' ? turn : rest,
              },
              hips: hips,
            ),
          );
          var sum = 0.0;
          for (final v in pos) {
            sum += math.sqrt(v[k * 3] * v[k * 3] + v[k * 3 + 2] * v[k * 3 + 2]);
          }
          return sum;
        }

        if (fan > 0.4) expect(out(18), greaterThan(out(0) * 1.15));
        expect(out(n - 1), lessThan(out(18)));
      }
    }
  });

  test('sat down, a skirt is tucked under her, its hem level', () {
    for (final sex in RealisticSex.values) {
      for (final p in lowParts) {
        if (p.slot != PartSlot.bottom) continue;
        if ((p.cut as LowBottomCut).skirt == null) continue;
        final d = RealisticDesign(
          sex: sex,
          outfit: ROutfit.of(sex),
          clothes: {'bottom': p.id, 'top': 'low_tank_crop'},
        );
        final skirt = RealisticBody.build(d).skirt!;
        final g = skirt.rig.grids.single;
        // (Both thighs level in front of her, the shins hanging.)
        const up = 0.70710678;
        skirtClothKeys(
          skirt,
          FacetClip(
            name: 'sit',
            times: Float32List.fromList([0]),
            rotations: {
              for (final j in facetJoints)
                j: Float32List.fromList(
                  j.startsWith('upperLeg')
                      ? [-up, 0, 0, up]
                      : j.startsWith('lowerLeg')
                      ? [up, 0, 0, up]
                      : [0, 0, 0, 1],
                ),
            },
            hips: Float32List.fromList([0, d.spec.hipsY, 0]),
          ),
        );
        final hem = skirt.rig.lastPoints.single;
        final hip = skirt.rig.bindJoints['upperLegL']!;
        var front = 0, back = 0;
        for (var c = 1; c < g.chains; c++) {
          if (g.bind[c].last.z > g.bind[front].last.z) front = c;
          if (g.bind[c].last.z < g.bind[back].last.z) back = c;
        }
        final a = hem[front].last, b = hem[back].last;
        expect(a.z, greaterThan(hip.z), reason: '${sex.name} ${p.id}');
        expect(
          (a.z - b.z).abs(),
          lessThan(0.11),
          reason: '${sex.name} ${p.id}',
        );
        expect(b.y, lessThan(hip.y - 0.04), reason: '${sex.name} ${p.id}');
        // (And it lies on her seat: nothing sticks out behind.)
        final seat = g.bind[back].map((q) => q.z).reduce(math.min);
        for (final chain in hem) {
          for (final q in chain) {
            expect(
              q.z,
              greaterThan(seat - 0.09),
              reason: '${sex.name} ${p.id}',
            );
          }
        }
      }
    }
  });

  for (final sex in RealisticSex.values) {
    test('${sex.label}: every top is in its exported file, over a skirt '
        'nothing of her shows between them', () {
      final tops = [
        'none',
        for (final p in lowParts)
          if (p.slot == PartSlot.top) p.id,
      ];
      for (final id in tops) {
        final d = RealisticDesign(
          sex: sex,
          outfit: ROutfit.of(sex),
          clothes: {'top': id, 'bottom': 'low_skirt_tennis'},
          colors: const {ColorChannel.top: 0xFF9BD12E},
        );
        final glb = exportRealisticBody(d, faces: false, picture: 128).glb;
        final back = realisticGlbDesign(glb)!;
        expect(back.clothes['top'], id);
        expect(back.colors[ColorChannel.top], 0xFF9BD12E);

        final body = RealisticBody.build(d), low = body.ps2!;
        // (Clear plastic is a piece of its own over the figure, with a
        // budget of its own: EXPORTS.md, Clear clothes.)
        final film = body.film?.triangles ?? 0;
        expect(body.triangles - film, lessThanOrEqualTo(3000), reason: id);
        expect(film, lessThanOrEqualTo(1000), reason: '$id, its plastic');
        expect(
          (_json(glb)['extras']! as Map)['triangles'],
          body.triangles,
          reason: id,
        );
        // (The rows of her left out are under the skirt's waist, and the
        // shape is the same without them.)
        final hips = low.sheets.firstWhere((s) => s.name == 'trunk');
        final waist = body.skirt!.strips.first.first.at.first.y;
        for (final r in hips.joined) {
          var up = r - 1, down = r + 1;
          while (hips.joined.contains(up)) {
            up--;
          }
          while (hips.joined.contains(down)) {
            down++;
          }
          var far = 0.0;
          for (var j = 0; j < hips.cols; j++) {
            final at = [
              for (final i in [up, r, down]) low.corners[hips.at(i, j)].at,
            ];
            final f = (at[0].$2 - at[1].$2) / (at[0].$2 - at[2].$2);
            final x = at[0].$1 + (at[2].$1 - at[0].$1) * f - at[1].$1;
            final z = at[0].$3 + (at[2].$3 - at[0].$3) * f - at[1].$3;
            far = math.max(far, math.sqrt(x * x + z * z));
            if (!low.overHips) {
              expect(at[1].$2, lessThan(waist), reason: '$id row $r');
            }
          }
          expect(
            far,
            lessThan(low.overHips ? 0.002 : 0.01),
            reason: '$id row $r',
          );
        }

        // (The first outfit's top is as the owner approved it.)
        if (low.top.shape == null || !low.overHips) continue;
        final trunk = low.sheets.firstWhere((s) => s.name == 'trunk');
        final rows = body.skirt!.strips.first, z0 = rows.first.at[6].z;
        final under = low.marks['under']!;
        for (var r = under; r < trunk.rows; r++) {
          for (var j = 0; j < trunk.cols; j++) {
            final q = low.corners[trunk.at(r, j)].at;
            for (var i = 0; i + 1 < rows.length; i++) {
              const cols = LowSkirtBody.cols;
              final way = math.atan2(q.$1, q.$3 - z0) + math.pi;
              final c = (way / (2 * math.pi) * cols).round() % cols;
              final a = rows[i].at[c], b = rows[i + 1].at[c];
              if (q.$2 > a.y || q.$2 <= b.y) continue;
              final f = (a.y - q.$2) / (a.y - b.y);
              double far(double x, double z) =>
                  math.sqrt(x * x + (z - z0) * (z - z0));
              expect(
                far(q.$1, q.$3),
                lessThan(far(a.x, a.z) * (1 - f) + far(b.x, b.z) * f + 0.004),
                reason: '$id row $r, $j',
              );
            }
          }
        }
      }
    });
  }

  test('a top is round over a chest of any size, not a point', () {
    const sex = RealisticSex.female;
    for (final p in lowParts.where((p) => p.slot == PartSlot.top)) {
      final out = <double>[];
      for (final bust in const [-1.0, 0.0, 1.0]) {
        final d = RealisticDesign(
          sex: sex,
          outfit: ROutfit.of(sex),
          tweaks: BodyTweaks(bust: bust),
          clothes: {'top': p.id},
        );
        final body = RealisticBody.build(d), low = body.ps2!;
        final (at, _) = low.place(body.spec, tweaks: d.tweaks);
        final trunk = low.sheets.firstWhere((s) => s.name == 'trunk');
        final spec = body.spec;
        // How far out in front it is, row by row over her chest.
        final rows = [
          for (var r = low.marks['arm']!; r <= low.marks['hem']!; r++)
            () {
              final row = [
                for (var j = 0; j < trunk.cols; j++) at[trunk.at(r, j)],
              ];
              final far = row.reduce((a, b) => a.$3 >= b.$3 ? a : b);
              return (y: far.$2 - spec.chestY, z: far.$3);
            }(),
        ].where((q) => q.y.abs() < 0.1).toList();
        final top = rows.indexed.reduce((a, b) => a.$2.z >= b.$2.z ? a : b).$1;
        out.add(rows[top].z);
        if (top == 0 || top == rows.length - 1) continue;
        // (How sharply the side view turns at its furthest: 0 not at all.)
        final a = rows[top - 1], b = rows[top], c = rows[top + 1];
        final turn =
            math.atan2(b.z - a.z, a.y - b.y) + math.atan2(b.z - c.z, b.y - c.y);
        expect(turn, lessThan(1.15), reason: '${p.id} chest $bust');
      }
      expect(out[1], greaterThan(out[0]), reason: p.id);
      expect(out[2], greaterThan(out[1] + 0.02), reason: p.id);
    }
  });

  test('a top goes over the shoulder, not only up to it', () {
    // (What has no straps, or is off the shoulder.)
    const without = {
      'low_bustier_fringe',
      'low_knit_shoulders',
      'low_crop_frill',
      'low_knit_foldover',
      'low_dress_top_flowers',
      'low_top_brocade',
      'low_swim_top_band',
      'low_tee_shoulder_layer',
      'low_top_off_shoulder_corset',
      'low_top_scrubber',
      'low_blouse_plaid_puff',
      'low_clear_dress_photos',
      'low_corset_splatter',
      'low_sweat_off_number',
      'low_swim_one_strapless',
      'low_top_eyes_shoulder',
      'low_top_fur_points',
      'low_top_net_buckles',
    };
    for (final sex in RealisticSex.values) {
      for (final p in lowParts.where((p) => p.slot == PartSlot.top)) {
        if (without.contains(p.id)) continue;
        // Where the sloping line from her neck out to the arm's joint is
        // painted the same on a pale and a dark skin, it is cloth.
        final d = RealisticDesign(
          sex: sex,
          outfit: ROutfit.of(sex),
          clothes: {'top': p.id},
        );
        final low = RealisticBody.build(d).ps2!;
        Uint8List on(int tone) => Uint8List.fromList(
          Ps2Picture.of(low, d.face.copyWith(tone: () => tone), size: 256).rgba,
        );
        final pale = on(0), dark = on(RFaceArt.tones - 1);
        final t = low.sheets.firstWhere((s) => s.name == 'trunk');
        final r = t.rect;
        for (final deg in const [-90.0, 90.0]) {
          final u = t.us[t.colP.indexOf(deg)];
          final x = ((r.x + r.pad + u * (r.w - 2 * r.pad)) / 2).floor();
          int row(double v) =>
              ((r.y + r.pad + v * (r.h - 2 * r.pad)) / 2).round();
          // (Her scooped necks are as wide as that slope: a little past it.)
          final to =
              t.vs[1] +
              (sex == RealisticSex.female ? 0.4 : 0) * (t.vs[2] - t.vs[1]);
          var cloth = 0;
          for (var y = row(0); y < row(to); y++) {
            final i = (y * 256 + x) * 4;
            final change = [
              for (var k = 0; k < 3; k++) (pale[i + k] - dark[i + k]).abs(),
            ].reduce(math.max);
            if (change < 10) cloth++;
          }
          expect(cloth, greaterThan(0), reason: '${sex.name} ${p.id} $deg');
        }
      }
    }
  });

  test('gloves: on both hands and the wrists, under a sleeve, in the file', () {
    for (final sex in RealisticSex.values) {
      for (final top in ['low_tee_star', 'low_jacket_denim']) {
        for (final on in [true, false]) {
          final d = RealisticDesign(
            sex: sex,
            outfit: ROutfit.of(sex),
            clothes: {
              'top': top,
              'wrists': on ? 'low_gloves_leather' : LowWear.bare,
            },
            colors: const {
              ColorChannel.wrist: 0xFF10E010,
              ColorChannel.wrist2: 0xFF10E010,
            },
          );
          final low = RealisticBody.build(d).ps2!;
          final glb = exportRealisticBody(d, faces: false, picture: 256).glb;
          final picture = _bodyPicture(glb), k = picture.width / 512;
          for (final s in low.sheets) {
            if (!const {'palm', 'fingers', 'thumb', 'hand'}.contains(s.name)) {
              continue;
            }
            var green = 0, all = 0;
            for (var i = 1; i < 8; i++) {
              for (var j = 1; j < 8; j++) {
                final p = picture.getPixel(
                  ((s.rect.x + s.rect.w * i / 8) * k).floor(),
                  ((s.rect.y + s.rect.h * j / 8) * k).floor(),
                );
                all++;
                if (p.g > p.r + 20) green++;
              }
            }
            expect(
              green / all,
              on ? greaterThan(0.7) : 0,
              reason: '${sex.name} $top ${s.name}',
            );
          }
          if (on) {
            final got = realisticGlbDesign(glb)!;
            expect(got.clothes['wrists'], 'low_gloves_leather');
          }
        }
      }
    }
  });

  test('dungarees and a dress: over every top they can be, in the file', () {
    for (final (sex, worn) in [
      for (final sex in RealisticSex.values)
        for (final id in ['low_dungarees', 'low_dress_denim']) (sex, id),
    ]) {
      for (final id in [
        'none',
        for (final p in lowParts)
          if (p.slot == PartSlot.top) p.id,
      ]) {
        // Whether the middle of the chest and of the back is the dungarees'
        // cloth: red there, over a green top. (Whole size where a jacket
        // is open only a pixel or two there.)
        final d = RealisticDesign(
          sex: sex,
          outfit: ROutfit.of(sex),
          clothes: {'top': id, 'bottom': worn},
          colors: const {
            ColorChannel.top: 0xFF00FF00,
            ColorChannel.accent: 0xFF00FF00,
            ColorChannel.trim: 0xFF00FF00,
            ColorChannel.under: 0xFF00FF00,
            ColorChannel.outer: 0xFF00FF00,
            ColorChannel.bottom: 0xFFE01010,
            ColorChannel.bottomTrim: 0xFFE01010,
            ColorChannel.bottomMetal: 0xFFE01010,
          },
        );
        final body = RealisticBody.build(d), low = body.ps2!;
        final t = low.sheets.firstWhere((s) => s.name == 'trunk');
        final slit = low.top.shape?.open(-0.03) ?? 0;
        final glb = exportRealisticBody(
          d,
          faces: false,
          picture: slit > 0 && slit < 0.02 ? 512 : 256,
        ).glb;
        final picture = _bodyPicture(glb);
        bool red(double deg, double y) {
          var r = 0;
          while (t.rowP[r + 1] > y) {
            r++;
          }
          final f = (t.rowP[r] - y) / (t.rowP[r] - t.rowP[r + 1]);
          final v = t.vs[r] + f * (t.vs[r + 1] - t.vs[r]);
          final u = t.us[t.colP.indexOf(deg)], b = t.rect;
          final k = picture.width / 512;
          final p = picture.getPixel(
            ((b.x + b.pad + u * (b.w - 2 * b.pad)) * k).floor(),
            ((b.y + b.pad + v * (b.h - 2 * b.pad)) * k).floor(),
          );
          return p.r > p.g + 40;
        }

        final top = low.top, open = top.shape?.gap ?? const [];
        final over = top.shape == null ? top.overHips : open.isNotEmpty;
        final chest = body.spec.chestY - 0.03, spine = body.spec.spineY;
        final back = t.colP.firstWhere((d) => d.abs() == 180);
        final why = '${sex.name} $worn $id';
        // (Worn over it: only where that is open.)
        // (Or through clear plastic.)
        final through = body.film != null;
        expect(red(back, spine), !over || through, reason: '$why, back');
        final seen = !over || (top.shape?.open(-0.03) ?? 0) > 0.003;
        expect(red(0, chest), seen, reason: '$why, chest');
        expect(realisticGlbDesign(glb)!.clothes['bottom'], worn);
        if (!over && top.shape != null) {
          expect(low.overHips, isFalse, reason: '$why: inside them');
        }
      }
    }
  });

  test('worn open, a jacket stands off the top under it', () {
    // How much deeper than its two sides the middle of its front lies, in
    // the figure that is exported, just above the waist. (The side: the
    // first column out of the opening, or [column].)
    (double, double, int) deep(RealisticSex sex, String top, [int? column]) {
      final d = RealisticDesign(
        sex: sex,
        outfit: ROutfit.of(sex),
        clothes: {'top': top},
      );
      final body = RealisticBody.build(d), low = body.ps2!;
      final gap = low.top.shape?.open(-0.1) ?? 0.0;
      final t = low.sheets.firstWhere((s) => s.name == 'trunk');
      final mid = t.colP.indexOf(0);
      final want = body.spec.chestY - 0.1;
      var r = low.marks['arm']!;
      while (low.corners[t.at(r, mid)].at.$2 > want) {
        r++;
      }
      var side = column ?? t.colP.indexOf(22.5);
      while (column == null &&
          low.corners[t.at(r, side)].at.$1.abs() < gap + 0.012 &&
          side + 1 < t.cols &&
          t.colP[side + 1].abs() < 90) {
        side++;
      }
      return (
        gap,
        low.corners[t.at(r, side)].at.$3 - low.corners[t.at(r, mid)].at.$3,
        side,
      );
    }

    for (final sex in RealisticSex.values) {
      expect(deep(sex, 'low_track_top').$1, 0);
      var open = 0;
      for (final p in lowParts.where((p) => p.slot == PartSlot.top)) {
        final (gap, by, side) = deep(sex, p.id);
        if (gap < 0.03) continue;
        open++;
        final shut = deep(sex, 'low_track_top', side).$2;
        expect(by, greaterThan(shut + 0.005), reason: '${sex.name} ${p.id}');
      }
      expect(open, greaterThan(9));
    }
  });

  test('shoes, boots and socks: on the ground, over the leg, in the file', () {
    var most = 0;
    for (final sex in RealisticSex.values) {
      final bare = Ps2Model.of(
        sex,
        ROutfit.of(sex),
        null,
        LowWear.of(ROutfit.of(sex), sex, const {'bottom': LowWear.bare}),
      );
      PSheet leg(Ps2Model m) =>
          m.sheets.firstWhere((s) => s.name == 'leg' && !s.twin);
      // How far a leg's skin is from its middle, at a height, by column.
      List<double> round(Ps2Model m, int row) {
        final s = leg(m);
        final at = [
          for (var j = 0; j + 1 < s.cols; j++) m.corners[s.at(row, j)].at,
        ];
        final cx = (at[3].$1 + at[8].$1) / 2;
        final cz = at[5].$3;
        return [
          for (final p in at)
            math.sqrt(math.pow(p.$1 - cx, 2) + math.pow(p.$3 - cz, 2)),
        ];
      }

      for (final p in lowParts.where(
        (p) => p.slot == PartSlot.shoes || p.slot == PartSlot.socks,
      )) {
        final ch = p.channels.firstOrNull;
        final d = RealisticDesign(
          sex: sex,
          outfit: ROutfit.of(sex),
          clothes: {'bottom': LowWear.bare, p.slot.name: p.id},
          colors: {?ch: 0xFF14A0A0},
        );
        final glb = exportRealisticBody(d, faces: false, picture: 128).glb;
        expect(realisticGlbDesign(glb)!.wear!.at(p.slot), same(p));
        final worn = ((_json(glb)['extras']! as Map)['clothes'] as List)
            .cast<Map>()
            .singleWhere((c) => c['slot'] == p.slot.name);
        expect(worn['id'], p.id);
        if (ch != null) expect((worn['colors'] as Map)[ch], '#14A0A0');

        final m = RealisticBody.build(d).ps2!;
        // It stands on the ground, both feet.
        for (final s in m.sheets.where((s) => s.name == 'shoe')) {
          final low = s.ids.map((i) => m.corners[i].at.$2).reduce(math.min);
          expect(low, inInclusiveRange(-0.001, 0.004), reason: p.id);
        }
        // Round the leg it is outside the skin, all the way down.
        for (final e in m.legLayers.entries) {
          final s = leg(m), skin = leg(bare);
          for (var r = math.max(1, e.value.from); r < s.rows - 2; r++) {
            final y = s.rowP[r];
            if (y > e.value.top || y < 0.1) continue;
            var k = 1;
            while (k + 1 < skin.rows - 1 && skin.rowP[k + 1] > y) {
              k++;
            }
            final t = (skin.rowP[k] - y) / (skin.rowP[k] - skin.rowP[k + 1]);
            final a = round(bare, k), b = round(bare, k + 1);
            final o = round(m, r);
            for (var j = 0; j < o.length; j++) {
              expect(
                o[j],
                greaterThan(a[j] * (1 - t) + b[j] * t - 0.003),
                reason: '${p.id} $sex row $r, $j',
              );
            }
          }
        }
        // The most there can be of it, under a skirt.
        final full = RealisticBody.build(
          d.copyWith(
            clothes: {
              'top': 'low_jacket_varsity',
              'bottom': 'low_skirt_tennis',
              'shoes': 'low_boot_heeled',
              'socks': 'low_sock_warmers',
              p.slot.name: p.id,
            },
          ),
        );
        most = math.max(most, full.triangles);
      }
    }
    expect(most, lessThanOrEqualTo(3500));
    // ignore: avoid_print
    print('most triangles $most');
  });

  test('trousers and boots: loose ones over, tight ones in', () {
    Ps2Model on(String bottom, String shoes) => RealisticBody.build(
      RealisticDesign(
        outfit: ROutfit.of(RealisticSex.female),
        sex: RealisticSex.female,
        clothes: {'bottom': bottom, 'shoes': shoes},
      ),
    ).ps2!;
    expect(on('low_jeans_straight', 'low_boot_knee').legLayers, isEmpty);
    final tight = on('low_jeans_skinny', 'low_boot_knee').legLayers['boot']!;
    expect(tight.lip, isTrue);
    expect(tight.top, greaterThan(0.55));
    // Out of a cropped leg it only shows below the hem.
    expect(
      on('low_capri_track', 'low_boot_knee').legLayers['boot']!.lip,
      isFalse,
    );
  });

  test('a shaved head: on both bodies, in the file, in the hair\'s colour', () {
    final hairs = FacetParts.lowIn(PartSlot.hair).map((p) => p.id);
    expect(hairs, contains('low_hair_shaved'));
    expect(hairs, isNot(contains('low_hair_bald')));
    for (final sex in RealisticSex.values) {
      // What the exported picture has at a place of a piece of it.
      (Map<String, Object?>, int Function(String, double, double)) file(
        String hair, [
        int? colour,
      ]) {
        final d = RealisticDesign(
          sex: sex,
          outfit: ROutfit.of(sex),
          clothes: {'hair': hair},
          colors: {ColorChannel.hair: ?colour},
        );
        final glb = exportRealisticBody(d, faces: false, picture: 256).glb;
        expect(realisticGlbDesign(glb)!.wear!.at(PartSlot.hair)!.id, hair);
        final json = _json(glb), extras = json['extras']! as Map;
        final body = (json['images']! as List).cast<Map>().firstWhere(
          (i) => i['name'] == 'body',
        );
        final view = (json['bufferViews']! as List)[body['bufferView'] as int];
        final n = ByteData.sublistView(glb).getUint32(12, Endian.little);
        final from = 28 + n + ((view as Map)['byteOffset'] as int? ?? 0);
        final pic = img.decodePng(
          Uint8List.sublistView(glb, from, from + (view['byteLength'] as int)),
        )!;
        final pieces = (extras['texture'] as Map)['pieces'] as Map;
        return (
          json,
          (piece, u, v) {
            final r = (pieces[piece] as List).cast<num>();
            final c = pic.getPixel(
              (r[0] + r[2] * u).round(),
              (r[1] + r[3] * v).round(),
            );
            return (c.r + c.g + c.b).round();
          },
        );
      }

      final (json, dark) = file('low_hair_shaved');
      final (_, fair) = file('low_hair_shaved', 0xFFE8CF8C);
      final (_, bald) = file('low_hair_bald');
      final worn = ((json['extras']! as Map)['clothes'] as List).cast<Map>();
      final hair = worn.firstWhere((c) => c['slot'] == 'hair');
      expect(hair['id'], 'low_hair_shaved');
      expect(hair['label'], 'Shaved head');
      expect((hair['colors'] as Map).keys, [ColorChannel.hair]);
      // The crown and the back of the head, on either side of the join of
      // the two pieces: hair, in its colour.
      for (final (piece, u, v) in const [
        ('cap', 0.5, 0.5),
        ('cap', 0.1, 0.3),
        ('head', 0.03, 0.9),
        ('head', 0.03, 0.6),
      ]) {
        expect(dark(piece, u, v), lessThan(bald(piece, u, v) - 60));
        expect(fair(piece, u, v), greaterThan(dark(piece, u, v) + 60));
      }
      // The face and the neck: the skin's own.
      for (final (piece, u, v) in const [
        ('head', 0.5, 0.35),
        ('head', 0.5, 0.6),
        ('neck', 0.5, 0.5),
      ]) {
        expect(dark(piece, u, v), bald(piece, u, v));
      }
    }
  });

  test('a swimsuit on bare legs is worn alone', () {
    final swim = lowParts.where(
      (p) => p.cut is LowTopCut && (p.cut as LowTopCut).shape?.swim == true,
    );
    expect(swim, hasLength(8));
    for (final sex in RealisticSex.values) {
      for (final p in swim) {
        Uint8List on(int under) {
          final d = RealisticDesign(
            sex: sex,
            outfit: ROutfit.of(sex),
            clothes: {'top': p.id, 'bottom': LowWear.bare},
            colors: {ColorChannel.underpants: under},
          );
          final glb = exportRealisticBody(d, faces: false, picture: 256).glb;
          expect(realisticGlbDesign(glb)!.clothes['top'], p.id);
          return Uint8List.fromList(_bodyPicture(glb).getBytes());
        }

        // (Whatever underwear is chosen, none of it shows.)
        expect(on(0xFF10E010), on(0xFFE010E0), reason: '${sex.name} ${p.id}');
      }
    }
  });

  test('every colour of every part shows in the picture', () {
    for (final p in lowParts) {
      final base = RealisticDesign(
        outfit: ROutfit.stripedTee,
        // (A bottom's button and cord, and a belt, are seen under a cropped
        // top.)
        clothes: {
          if (p.slot == PartSlot.bottom || p.slot == PartSlot.waist)
            'top': 'low_tank_crop',
          // (Up a boot's leg, and socks, are seen on a bare one.)
          if (p.slot == PartSlot.shoes || p.slot == PartSlot.socks)
            'bottom': LowWear.bare,
          if (p.slot == PartSlot.underpants || p.slot == PartSlot.bra) ...{
            'top': LowWear.bare,
            'bottom': LowWear.bare,
          },
          p.slot.name: p.id,
        },
      );
      Uint8List painted(RealisticDesign d, {String? ch, int size = 128}) {
        final body = RealisticBody.build(d);
        // (What is shaved is painted on the head's own skin.)
        if (ch == ColorChannel.hairRoots) {
          return Ps2Picture.of(body.ps2!, d.face, size: 256).rgba;
        }
        for (final part in body.headgear) {
          if (part.slot != p.slot.name) continue;
          return LowHeadPicture.of(body.ps2!, part.page, d.face).at(256);
        }
        final figure = Ps2Picture.of(body.ps2!, d.face, size: size).rgba;
        final skirt = body.skirt;
        if (skirt == null || p.slot != PartSlot.bottom) return figure;
        // (The shorts under a clear skirt are on the figure.)
        return Uint8List.fromList([
          ...LowSkirtPicture.of(body.ps2!, skirt, d.face, size: 256).rgba,
          ...figure,
        ]);
      }

      final own = Uint8List.fromList(painted(base));
      for (final ch in p.channels) {
        final was = ch == ColorChannel.hairRoots ? painted(base, ch: ch) : own;
        final green = base.copyWith(colors: {ch: 0xFF00FF40});
        // (Small things, a shirt's buttons, only show in the sharp picture.)
        if (!listEquals(painted(green, ch: ch), was)) continue;
        expect(
          listEquals(
            painted(green, ch: ch, size: 512),
            painted(base, ch: ch, size: 512),
          ),
          isFalse,
          reason: '${p.id} $ch',
        );
      }
    }
  });

  test('a slot can be bared, an unknown part leaves the outfit\'s own', () {
    final d = RealisticDesign(
      outfit: ROutfit.stripedTee,
      clothes: const {
        'neck': LowWear.bare,
        'top': LowWear.bare,
        'shoes': 'from_a_later_version',
      },
    );
    expect(d.wear!.at(PartSlot.neck), isNull);
    expect(d.wear!.at(PartSlot.top), isNull);
    // (Underwear always stays on: his trunks, her bra and briefs.)
    for (final sex in RealisticSex.values) {
      final w = RealisticDesign(
        sex: sex,
        outfit: ROutfit.of(sex),
        clothes: {for (final s in LowWear.slots) s.name: LowWear.bare},
      ).wear!;
      expect(w.at(PartSlot.underpants), isNotNull);
      expect(w.at(PartSlot.bra) != null, sex == RealisticSex.female);
    }
    expect(d.wear!.shoes.id, 'low_shoe_canvas');
    final back = RealisticDesign.fromJson(
      jsonDecode(jsonEncode(d.toJson())) as Map<String, Object?>,
    );
    expect(back.wear!.key, d.wear!.key);
  });

  test(
    'in underwear alone: exported, read back, at both ends of the sliders',
    () {
      for (final sex in RealisticSex.values) {
        final sizes = <double>[];
        for (final v in const [-1.0, 1.0]) {
          final d = RealisticDesign(
            sex: sex,
            outfit: ROutfit.of(sex),
            tweaks: BodyTweaks.fromJson({'bust': v, 'belly': v, 'legWidth': v}),
            shape: RBodyShape(waist: v, seat: v, thighs: v, calves: v),
            clothes: const {
              'top': LowWear.bare,
              'bottom': LowWear.bare,
              'underpants': 'low_under_striped',
              'bra': 'low_bra_sports',
            },
            colors: const {ColorChannel.underpantsPrint: 0xFF14A0A0},
          );
          final glb = exportRealisticBody(d, faces: false, picture: 256).glb;
          expect(realisticGlbDesign(glb)!.wear!.paintKey, d.wear!.paintKey);
          final clothes = ((_json(glb)['extras']! as Map)['clothes'] as List)
              .cast<Map>();
          final worn = {for (final c in clothes) c['slot']: c};
          expect(worn.keys, isNot(contains('top')));
          expect(worn.keys, isNot(contains('bottom')));
          expect(worn['bra']!['id'], 'low_bra_sports');
          expect(
            (worn['underpants']!['colors']
                as Map)[ColorChannel.underpantsPrint],
            '#14A0A0',
          );
          // It is the body's own skin: as wide as the hips are.
          final part = RealisticBody.build(d).parts.first;
          var wide = 0.0;
          for (var i = 0; i < part.count; i++) {
            final y = part.pos[i * 3 + 1] - d.spec.hipsY;
            if (y.abs() < 0.12 && part.pos[i * 3].abs() < 0.3) {
              final arm = [
                for (var k = 0; k < 4; k++)
                  if (part.weights[i * 4 + k] > 0)
                    facetJoints[part.joints[i * 4 + k]],
              ].any((j) => j.contains('Arm') || j.contains('hand'));
              if (!arm && part.pos[i * 3] > wide) wide = part.pos[i * 3];
            }
          }
          sizes.add(wide);
        }
        expect(sizes.last, greaterThan(sizes.first * 1.05), reason: sex.name);
      }
    },
  );

  for (final sex in RealisticSex.values) {
    test('${sex.label}: underwear goes right round under a long shirt', () {
      // How much of the pair is seen looking straight up between the legs.
      int seen(String top) {
        final d = RealisticDesign(
          sex: sex,
          outfit: ROutfit.of(sex),
          clothes: {
            'top': top,
            'bottom': 'low_skirt_mini_plain',
            'underpants': 'low_under_everyday',
          },
          colors: const {
            ColorChannel.underpants: 0xFF00D000,
            ColorChannel.underpantsTrim: 0xFF00D000,
            ColorChannel.underpantsPrint: 0xFF00D000,
          },
        );
        final glb = exportRealisticBody(d, faces: false, picture: 256).glb;
        final j = _json(glb);
        final view =
            (j['bufferViews']! as List)[((j['images']! as List).first
                        as Map)['bufferView']
                    as int]
                as Map;
        final from =
            28 +
            ByteData.sublistView(glb).getUint32(12, Endian.little) +
            ((view['byteOffset'] ?? 0) as int);
        final pic = img.decodePng(
          glb.sublist(from, from + (view['byteLength'] as int)),
        )!;
        final body = RealisticBody.build(d), part = body.parts.first;
        final p = part.pos, low = body.ps2!.f.crotchY - 0.14;
        var n = 0;
        for (var zi = -80; zi <= 60; zi += 10) {
          for (var xi = -28; xi <= 28; xi += 4) {
            final x = xi / 1000 + 0.0003, z = zi / 1000 + 0.0003;
            var best = double.infinity;
            var on = false;
            for (var t = 0; t < part.idx.length; t += 3) {
              final i = part.idx.sublist(t, t + 3);
              final a = i[0] * 3, b = i[1] * 3, c = i[2] * 3;
              final den =
                  (p[b + 2] - p[c + 2]) * (p[a] - p[c]) +
                  (p[c] - p[b]) * (p[a + 2] - p[c + 2]);
              if (den.abs() < 1e-12) continue;
              final u =
                  ((p[b + 2] - p[c + 2]) * (x - p[c]) +
                      (p[c] - p[b]) * (z - p[c + 2])) /
                  den;
              final v =
                  ((p[c + 2] - p[a + 2]) * (x - p[c]) +
                      (p[a] - p[c]) * (z - p[c + 2])) /
                  den;
              final w = 1 - u - v;
              if (u < 0 || v < 0 || w < 0) continue;
              final y = u * p[a + 1] + v * p[b + 1] + w * p[c + 1];
              if (y < low || y >= best) continue;
              best = y;
              int at(int k, int size) =>
                  ((part.uv[i[0] * 2 + k] * u +
                              part.uv[i[1] * 2 + k] * v +
                              part.uv[i[2] * 2 + k] * w) *
                          size)
                      .floor()
                      .clamp(0, size - 1);
              final q = pic.getPixel(at(0, pic.width), at(1, pic.height));
              on = q.g > q.r * 1.3 && q.g > q.b * 1.3;
            }
            if (on) n++;
          }
        }
        return n;
      }

      final bare = seen('none');
      expect(bare, greaterThan(40));
      for (final top in const [
        'low_tee_comet', // over the hips
        'low_tee_star', // with a shirt's tail under it
        'low_tee_layered',
        'low_tee_waves',
      ]) {
        expect(seen(top), greaterThan(bare * 0.75), reason: top);
      }
    });
  }

  test('her chest under a bra: small, medium and big, round over a fold', () {
    final out = <double>[];
    for (final v in const [-1.0, 0.0, 1.0]) {
      final d = RealisticDesign(
        sex: RealisticSex.female,
        outfit: ROutfit.of(RealisticSex.female),
        tweaks: BodyTweaks(bust: v),
        clothes: const {'top': LowWear.bare, 'bra': 'low_bra_smooth'},
      );
      final glb = exportRealisticBody(d, faces: false, picture: 256).glb;
      expect(realisticGlbDesign(glb)!.tweaks.bust, v);
      final part = RealisticBody.build(d).parts.first;
      // The furthest forward of a band of heights, off the chest's joint.
      double ahead(double from, double to) {
        var z = 0.0;
        for (var i = 0; i < part.count; i++) {
          final y = part.pos[i * 3 + 1] - d.spec.chestY;
          final x = part.pos[i * 3].abs();
          if (y > from && y < to && x > 0.03 && x < 0.11) {
            z = math.max(z, part.pos[i * 3 + 2]);
          }
        }
        return z;
      }

      out.add(ahead(-0.05, 0.06) - ahead(-0.11, -0.066));
    }
    expect(out[0], lessThan(0.035));
    expect(out[1], inInclusiveRange(0.055, 0.09));
    expect(out[2], greaterThan(out[1] + 0.03));
  });

  test('files saved before there were parts load as they were', () {
    for (final sex in RealisticSex.values) {
      final d = RealisticDesign.fromJson({
        'kind': 'character',
        'version': 2,
        'model': 'realistic',
        'name': 'Old',
        'body': sex.name,
        'outfit': ROutfit.of(sex).name,
      });
      expect(d.clothes, isEmpty);
      expect(d.wear!.key, LowWear.of(ROutfit.of(sex), sex).key);
      expect(d.toJson().keys, isNot(contains('colors')));
    }
  });
}
