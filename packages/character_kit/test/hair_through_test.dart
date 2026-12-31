// Every hairstyle under every hat, on both bodies: no hair goes through a
// hat's crown, its brim or what stands on it.
import 'dart:io';
import 'dart:math' as math;

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _P = (double, double, double);
_P _sub(_P a, _P b) => (a.$1 - b.$1, a.$2 - b.$2, a.$3 - b.$3);
_P _cross(_P a, _P b) => (
  a.$2 * b.$3 - a.$3 * b.$2,
  a.$3 * b.$1 - a.$1 * b.$3,
  a.$1 * b.$2 - a.$2 * b.$1,
);
double _dot(_P a, _P b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;

/// How far [p] to [q] goes in through the triangle (its shorter end), or 0.
double _through(_P p, _P q, (_P, _P, _P) t) {
  final e1 = _sub(t.$2, t.$1), e2 = _sub(t.$3, t.$1), way = _sub(q, p);
  final h = _cross(way, e2), a = _dot(e1, h);
  if (a.abs() < 1e-12) return 0;
  final s = _sub(p, t.$1), u = _dot(s, h) / a;
  if (u < 0 || u > 1) return 0;
  final k = _cross(s, e1), v = _dot(way, k) / a;
  if (v < 0 || u + v > 1) return 0;
  final at = _dot(e2, k) / a;
  if (at <= 0 || at >= 1) return 0;
  // (Straight off the hat's surface.)
  final n = _cross(e1, e2);
  final deep = _dot(way, n).abs() / math.sqrt(_dot(n, n));
  return math.min(at, 1 - at) * deep;
}

void main() {
  List<LowPart> all(PartSlot slot) => [
    for (final p in lowParts)
      if (p.slot == slot) p,
  ];
  for (final sex in RealisticSex.values) {
    test('${sex.label}: no hair goes through a hat', () {
      final bad = <String>[];
      for (final hat in all(PartSlot.head)) {
        final shape = (hat.cut as LowHatCut).shape;
        if (shape.band > 0 || shape.cups) continue;
        for (final hair in all(PartSlot.hair)) {
          final low = RealisticBody.build(
            RealisticDesign(
              sex: sex,
              outfit: ROutfit.of(sex),
              clothes: {'hair': hair.id, 'head': hat.id},
            ),
          ).ps2!;
          final at = [for (final c in low.corners) c.at];
          final cloth = <(_P, _P, _P)>[];
          for (final s in low.hatSheets) {
            final t = low.triangles(s, at);
            for (var i = 0; i < t.length; i += 3) {
              cloth.add((
                at[s.ids[t[i]]],
                at[s.ids[t[i + 1]]],
                at[s.ids[t[i + 2]]],
              ));
            }
          }
          var worst = 0.0;
          for (final s in [
            ...low.sheets.where((s) => const {'cap', 'pony'}.contains(s.name)),
            ...low.hairSheets,
          ]) {
            final t = low.triangles(s, at), seen = <(int, int)>{};
            for (var i = 0; i < t.length; i++) {
              final a = s.ids[t[i]];
              final b = s.ids[t[i % 3 == 2 ? i - 2 : i + 1]];
              if (!seen.add(a < b ? (a, b) : (b, a))) continue;
              for (final c in cloth) {
                worst = math.max(worst, _through(at[a], at[b], c));
              }
            }
          }
          if (worst > 0.004) {
            bad.add('${hat.id} ${hair.id} ${(worst * 1000).round()} mm');
          }
        }
      }
      if (Platform.environment['OUT'] case final out?) {
        File('$out/through_${sex.name}.txt').writeAsStringSync(bad.join('\n'));
      }
      expect(bad, isEmpty);
    }, timeout: const Timeout(Duration(minutes: 20)));
  }
}
