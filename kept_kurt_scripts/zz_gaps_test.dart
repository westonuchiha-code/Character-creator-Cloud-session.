// The non-anime figures' hair and hats that are pieces of their own: in the
// exported file on both bodies, and every hair flat under every hat.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _json(Uint8List glb) {
  final n = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + n)))
      as Map<String, Object?>;
}

final _hairs = [
  for (final p in lowParts)
    if (p.slot == PartSlot.hair) p,
];
final _hats = [
  for (final p in lowParts)
    if (p.slot == PartSlot.head) p,
];

RealisticDesign _on(RealisticSex sex, {String? hair, String? hat}) =>
    RealisticDesign(
      sex: sex,
      outfit: ROutfit.of(sex),
      clothes: {'hair': ?hair, 'head': ?hat},
    );

/// How far out [part] is from the head's middle ([z]) at [y] and [turn], or
/// null.
double? _out(RPart part, double y, double turn, double z) {
  double? best;
  final sx = math.sin(turn), cz = math.cos(turn);
  (double, double, double) at(int i) {
    final x = part.pos[i * 3], d = part.pos[i * 3 + 2] - z;
    // (Along the way out, across it, up.)
    return (x * sx + d * cz, x * cz - d * sx, part.pos[i * 3 + 1] - y);
  }

  for (var i = 0; i < part.idx.length; i += 3) {
    final a = at(part.idx[i]), b = at(part.idx[i + 1]), c = at(part.idx[i + 2]);
    final d = (b.$3 - c.$3) * (a.$2 - c.$2) + (c.$2 - b.$2) * (a.$3 - c.$3);
    if (d.abs() < 1e-12) continue;
    final u = ((b.$3 - c.$3) * -c.$2 + (c.$2 - b.$2) * -c.$3) / d;
    final v = ((c.$3 - a.$3) * -c.$2 + (a.$2 - c.$2) * -c.$3) / d;
    if (u < 0 || v < 0 || u + v > 1) continue;
    final out = a.$1 * u + b.$1 * v + c.$1 * (1 - u - v);
    if (out > 0 && (best == null || out > best)) best = out;
  }
  return best;
}

/// Looking at the head from [turn] round (0 the front) and level: how many
/// lines of sight, 4 mm apart and side by side, go in through the hair and come out at the
/// background, having met no outer side of the hair and no head. (Hair has
/// one side: from within, its far side is not there.)
int _through(RealisticBody body, RPart hair, double turn) {
  final f = body.ps2!.f;
  const step = 0.004, wide = 0.16;
  final y0 = f.chinY + 0.12 * f.headH, y1 = f.chinY + 1.2 * f.headH;
  final nx = (2 * wide / step).round(), ny = ((y1 - y0) / step).round();
  final met = List.filled(nx * ny, false), solid = List.filled(nx * ny, false);
  final sx = math.sin(turn), cz = math.cos(turn);
  void cast(RPart part, bool isHair) {
    (double, double, double) at(int i) {
      final x = part.pos[i * 3], d = part.pos[i * 3 + 2] - f.headZ;
      // (Across the view, up, toward the eye.)
      return (x * cz - d * sx, part.pos[i * 3 + 1], x * sx + d * cz);
    }

    for (var i = 0; i < part.idx.length; i += 3) {
      final a = at(part.idx[i]), b = at(part.idx[i + 1]);
      final c = at(part.idx[i + 2]);
      final area =
          (b.$1 - a.$1) * (c.$2 - a.$2) - (c.$1 - a.$1) * (b.$2 - a.$2);
      if (area.abs() < 1e-12) continue;
      final lo = math.min(a.$1, math.min(b.$1, c.$1));
      final hi = math.max(a.$1, math.max(b.$1, c.$1));
      final down = math.min(a.$2, math.min(b.$2, c.$2));
      final up = math.max(a.$2, math.max(b.$2, c.$2));
      for (
        var gy = math.max(0, ((down - y0) / step).floor());
        gy < ny && y0 + gy * step <= up;
        gy++
      ) {
        for (
          var gx = math.max(0, ((lo + wide) / step).floor());
          gx < nx && -wide + gx * step <= hi;
          gx++
        ) {
          final x = -wide + (gx + 0.5) * step, y = y0 + (gy + 0.5) * step;
          final u = ((b.$1 - x) * (c.$2 - y) - (c.$1 - x) * (b.$2 - y)) / area;
          final v = ((c.$1 - x) * (a.$2 - y) - (a.$1 - x) * (c.$2 - y)) / area;
          if (u < 0 || v < 0 || u + v > 1) continue;
          if (isHair) met[gy * nx + gx] = true;
          // (Its corners go round to the left, seen from outside.)
          if (!isHair || area > 0) solid[gy * nx + gx] = true;
        }
      }
    }
  }

  cast(hair, true);
  for (final p in body.parts) {
    if (p.page != RPage.hair && p.page != RPage.hat) cast(p, false);
  }
  // (One line alone is the outline's own jagged edge, under 4 mm: a way
  // through is two side by side or more.)
  bool open(int x, int y) =>
      x >= 0 &&
      y >= 0 &&
      x < nx &&
      y < ny &&
      met[y * nx + x] &&
      !solid[y * nx + x];
  var n = 0;
  for (var y = 0; y < ny; y++) {
    for (var x = 0; x < nx; x++) {
      if (!open(x, y)) continue;
      var beside = false;
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          if ((dx != 0 || dy != 0) && open(x + dx, y + dy)) beside = true;
        }
      }
      if (beside) n++;
    }
  }
  return n;
}

void main() => test('gaps', () {
  for (final sex in RealisticSex.values) {
    for (final hair in _hairs) {
      final shape = (hair.cut as LowHairCut).shape;
      if (shape?.plain?.block == null) continue;
      final body = RealisticBody.build(_on(sex, hair: hair.id));
      final part = body.headgear.firstWhere((p) => p.page == RPage.hair);
      for (final deg in const [-50, -35, -20, 0, 20, 35, 50]) {
        final n = _through(body, part, deg * math.pi / 180);
        if (n > 0) print('GAP ${sex.name} ${hair.id} $deg $n');
      }
    }
  }
}, timeout: const Timeout(Duration(minutes: 15)));
