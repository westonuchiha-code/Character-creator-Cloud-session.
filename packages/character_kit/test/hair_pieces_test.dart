import 'dart:math' as math;

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

// The colours a haircut names beside its hair's own (its ends, a second
// side, its beads) each change its picture, so each is in what is exported.

String _look(LowPart part, Map<String, int> own) {
  final body = RealisticBody.build(
    RealisticDesign(
      sex: RealisticSex.female,
      outfit: ROutfit.of(RealisticSex.female),
      clothes: {'hair': part.id},
      colors: own,
    ),
  );
  final m = body.ps2!, face = body.design.face;
  // (What is shaved, and a shorn head's hair, are painted on the skin.)
  final skin = Ps2Picture.of(m, face, size: 512).rgba;
  if (m.hairSheets.isEmpty) return '${Object.hashAll(skin)}';
  final hair = LowHeadPicture.of(m, RPage.hair, face).at(512);
  return '${Object.hashAll(skin)} ${Object.hashAll(hair)}';
}

void main() {
  final hairs = [
    for (final p in lowParts)
      if (p.slot == PartSlot.hair && p.listed) p,
  ];

  test('no two haircuts share an id', () {
    final ids = [for (final p in hairs) p.id];
    expect(ids.toSet().length, ids.length);
  });

  test('curls are never stripes across, in fair hair too', () {
    // (Stripes: down the picture light and dark come again evenly.)
    for (final id in ['low_hair_curly_bunches', 'low_hair_curly_clouds']) {
      final body = RealisticBody.build(
        RealisticDesign(
          sex: RealisticSex.female,
          outfit: ROutfit.of(RealisticSex.female),
          clothes: {'hair': id},
          colors: const {'hair': 0xFFE2C48A},
        ),
      );
      const n = 512;
      final px = LowHeadPicture.of(
        body.ps2!,
        RPage.hair,
        body.design.face,
      ).at(n);
      // (The first upright piece of the picture, away from its edges, a
      // column at a time: how like itself it is some way further down.)
      var again = 0.0, columns = 0;
      for (var x = 12; x < 52; x += 4, columns++) {
        final v = [
          for (var y = (0.68 * n).round(); y < (0.96 * n).round(); y++)
            px[(y * n + x) * 4 + 1].toDouble(),
        ];
        final mid = v.reduce((a, b) => a + b) / v.length;
        double like(int by) {
          var s = 0.0, p = 0.0, q = 0.0;
          for (var i = 0; i + by < v.length; i++) {
            final a = v[i] - mid, b = v[i + by] - mid;
            s += a * b;
            p += a * a;
            q += b * b;
          }
          return s / math.sqrt(p * q + 1e-9);
        }

        again += [for (var by = 8; by < v.length ~/ 2; by++) like(by)]
            .reduce(math.max);
      }
      expect(again / columns, lessThan(0.6), reason: id);
    }
  });

  test('a painted picture put in its place shows, pieces and all', () {
    // (What is painted better elsewhere: a grey picture the same way laid
    // out, coloured here.)
    const id = 'low_hair_flower_braids';
    final p = hairs.firstWhere((p) => p.id == id);
    final was = _look(p, const {});
    final seen = <String>{was};
    for (final slot in const [false, true]) {
      final paint = img.Image(width: 256, height: 256, numChannels: 4);
      for (final t in paint) {
        final piece = t.y > 0.64 * 256 && t.x < 256 / 8;
        final v = piece == slot
            ? (t.x ~/ 4).isEven
                  ? 40
                  : 230
            : 128;
        t.setRgba(v, v, v, 255);
      }
      LowHairPictures.put(id, img.encodePng(paint));
      seen.add(_look(p, const {}));
    }
    LowHairPictures.put(id, null);
    expect(seen.length, 3);
    expect(_look(p, const {}), was);
  });

  test('changed colours are in the exported file and come back', () {
    for (final id in const [
      'low_hair_long_fade',
      'low_hair_four_colour_braids',
      'low_hair_flower_braids',
      'low_hair_curled_front',
    ]) {
      final p = hairs.firstWhere((p) => p.id == id);
      final own = {
        for (final (i, ch) in p.names.keys.indexed) ch: 0xFF204060 + i * 0x1111,
      };
      expect(ColorChannel.all, containsAll(own.keys));
      final d = RealisticDesign(
        sex: RealisticSex.female,
        outfit: ROutfit.of(RealisticSex.female),
        clothes: {'hair': id},
        colors: own,
      );
      final glb = exportRealisticBody(d, faces: false, picture: 128).glb;
      final back = realisticGlbDesign(glb)!;
      expect(back.clothes['hair'], id);
      for (final e in own.entries) {
        expect(back.colors[e.key], e.value, reason: '$id ${e.key}');
      }
    }
  });

  test('every colour a haircut names shows', () {
    final dead = <String>[];
    for (final p in hairs.where((p) => p.names.isNotEmpty)) {
      final was = _look(p, const {});
      for (final ch in p.names.keys) {
        if (_look(p, {ch: 0xFF00FF00}) == was) dead.add('${p.id} $ch');
      }
    }
    debugPrint('${hairs.length} haircuts');
    expect(dead, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 15)));

  test('no haircut leaves a hole in the head', () {
    // From the middle of the head, out over its top, its sides and its back,
    // there is always the outer side of the skin or of the hair.
    final open = <String>[];
    void check(String id, RealisticDesign d, String as) {
      final n = _holes(RealisticBody.build(d));
      if (n > 0) open.add('$id $as: $n');
    }

    for (final sex in RealisticSex.values) {
      for (final p in hairs) {
        // (Its size is set after it is built, so the shapes of the heads
        // are what matters: its own, two more women's and a man's.)
        for (final head in const [null, 7, 13, 33]) {
          final d = RealisticDesign(
            sex: sex,
            outfit: ROutfit.of(sex),
            face: head == null ? null : RFaceLook(head: head),
            clothes: {'hair': p.id},
          );
          check(p.id, d, '${sex.name}, head ${head ?? 'its own'}');
        }
      }
    }
    expect(open, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 15)));

  test('a choppy or shaggy fringe is never cut in one straight line', () {
    final flat = <String>[];
    for (final sex in RealisticSex.values) {
      for (final id in const [
        'low_hair_choppy_mullet',
        'low_hair_kid_mullet',
        'low_hair_shaggy_mullet',
        'low_hair_split_shag',
        'low_hair_flick_mullet',
        'low_hair_shag_braids',
        'low_hair_bats_nest',
        'low_hair_short_fringe_waves',
      ]) {
        final low = RealisticBody.build(
          RealisticDesign(
            sex: sex,
            outfit: ROutfit.of(sex),
            clothes: {'hair': id},
          ),
        ).ps2!;
        final at = [for (final c in low.corners) c.at], f = low.f;
        // The fringe's lower edge, every 3 mm over 8 cm of forehead.
        final edge = <double>[];
        for (var x = -0.04; x <= 0.0401; x += 0.003) {
          var y = 9.0;
          for (final s in low.hairSheets) {
            if (s.name.endsWith('Inner') || s.name == 'lining') continue;
            final t = low.triangles(s, at);
            for (var i = 0; i < t.length; i += 3) {
              final p = [for (var k = 0; k < 3; k++) at[s.ids[t[i + k]]]];
              if (p.any((q) => q.$3 < f.headZ)) continue;
              for (var k = 0; k < 3; k++) {
                final a = p[k], b = p[(k + 1) % 3];
                if ((a.$1 - x) * (b.$1 - x) > 0 || a.$1 == b.$1) continue;
                final on = (x - a.$1) / (b.$1 - a.$1);
                y = math.min(y, a.$2 + (b.$2 - a.$2) * on);
              }
            }
          }
          if (y < 9) edge.add(y);
        }
        // Each time it turns up or down by 3 mm or more.
        var turns = 0, way = 0;
        var from = edge.first;
        for (final y in edge) {
          if (way <= 0 && y > from + 0.003 || way >= 0 && y < from - 0.003) {
            way = y > from ? 1 : -1;
            turns++;
            from = y;
          } else if (way > 0 ? y > from : way < 0 && y < from) {
            from = y;
          }
        }
        if (turns < 3) flat.add('$id on ${sex.label}: $turns');
      }
    }
    expect(flat, isEmpty);
  });
}

/// How many ways out of the head there are, 6 degrees apart, that meet no
/// outer side of anything.
int _holes(RealisticBody body) {
  final f = body.ps2!.f;
  final cy = f.chinY + 0.62 * f.headH, cz = f.headZ - 0.02 * f.headH;
  const across = 60, up = 17;
  final met = List.filled(across * up, false);
  (double, double, double) way(int a, int e) {
    final t = (a + 0.37) * 2 * math.pi / across;
    final h = (-6 + (e + 0.41) * 6) * math.pi / 180;
    return (math.sin(t) * math.cos(h), math.sin(h), math.cos(t) * math.cos(h));
  }

  final ways = [
    for (var e = 0; e < up; e++)
      for (var a = 0; a < across; a++) way(a, e),
  ];
  for (final part in body.parts.followedBy(body.headgear)) {
    (double, double, double) at(int i) =>
        (part.pos[i * 3], part.pos[i * 3 + 1] - cy, part.pos[i * 3 + 2] - cz);
    for (var i = 0; i < part.idx.length; i += 3) {
      final a = at(part.idx[i]), b = at(part.idx[i + 1]);
      final c = at(part.idx[i + 2]);
      if (math.max(a.$2, math.max(b.$2, c.$2)) < -0.1 * f.headH) continue;
      final u = (b.$1 - a.$1, b.$2 - a.$2, b.$3 - a.$3);
      final v = (c.$1 - a.$1, c.$2 - a.$2, c.$3 - a.$3);
      final n = (
        u.$2 * v.$3 - u.$3 * v.$2,
        u.$3 * v.$1 - u.$1 * v.$3,
        u.$1 * v.$2 - u.$2 * v.$1,
      );
      final far = a.$1 * n.$1 + a.$2 * n.$2 + a.$3 * n.$3;
      // (Only what faces away from the middle.)
      if (far <= 0) continue;
      double side(
        (double, double, double) p,
        (double, double, double) q,
        (double, double, double) d,
      ) =>
          d.$1 * (p.$2 * q.$3 - p.$3 * q.$2) +
          d.$2 * (p.$3 * q.$1 - p.$1 * q.$3) +
          d.$3 * (p.$1 * q.$2 - p.$2 * q.$1);
      for (var k = 0; k < ways.length; k++) {
        if (met[k]) continue;
        final d = ways[k];
        if (side(a, b, d) >= -1e-12 &&
            side(b, c, d) >= -1e-12 &&
            side(c, a, d) >= -1e-12) {
          met[k] = true;
        }
      }
    }
  }
  return met.where((m) => !m).length;
}
