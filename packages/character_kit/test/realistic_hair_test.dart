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

typedef _P = (double, double, double);
_P _sub(_P a, _P b) => (a.$1 - b.$1, a.$2 - b.$2, a.$3 - b.$3);
_P _cross(_P a, _P b) => (
  a.$2 * b.$3 - a.$3 * b.$2,
  a.$3 * b.$1 - a.$1 * b.$3,
  a.$1 * b.$2 - a.$2 * b.$1,
);
double _dot(_P a, _P b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;

/// How far along [way] from [p] the triangle is met (1: the whole of it),
/// or null.
double? _meets(_P p, _P way, (_P, _P, _P) t) {
  final e1 = _sub(t.$2, t.$1), e2 = _sub(t.$3, t.$1);
  final h = _cross(way, e2), a = _dot(e1, h);
  if (a.abs() < 1e-14) return null;
  final s = _sub(p, t.$1), u = _dot(s, h) / a;
  if (u < 0 || u > 1) return null;
  final k = _cross(s, e1), v = _dot(way, k) / a;
  if (v < 0 || u + v > 1) return null;
  final d = _dot(e2, k) / a;
  return d < 0 ? null : d;
}

void main() {
  for (final sex in RealisticSex.values) {
    test('${sex.label}: no clip floats, no square step by the jaw', () {
      final bad = <String>[];
      for (final hair in _hairs) {
        final low = RealisticBody.build(
          RealisticDesign(
            sex: sex,
            outfit: ROutfit.of(sex),
            clothes: {'hair': hair.id},
          ),
        ).ps2!;
        final at = [for (final c in low.corners) c.at];
        List<(_P, _P, _P)> faces(PSheet s) {
          final t = low.triangles(s, at);
          return [
            for (var i = 0; i < t.length; i += 3)
              (at[s.ids[t[i]]], at[s.ids[t[i + 1]]], at[s.ids[t[i + 2]]]),
          ];
        }

        final head = [
          for (final s in low.sheets)
            if (s.name == 'head') ...faces(s),
        ];
        expect(head, isNotEmpty);
        // A small piece (a clip, a bead, a flower) goes into something.
        final all = [for (final s in low.hairSheets) faces(s)];
        for (final (i, s) in low.hairSheets.indexed) {
          if (!s.name.startsWith('piece')) continue;
          final own = [for (final id in s.ids) at[id]];
          double size(double Function(_P) of) =>
              own.map(of).reduce(math.max) - own.map(of).reduce(math.min);
          if (size((p) => p.$1) > 0.06 ||
              size((p) => p.$2) > 0.06 ||
              size((p) => p.$3) > 0.06) {
            continue;
          }
          final under = [
            ...head,
            for (final (j, f) in all.indexed)
              if (j != i) ...f,
          ];
          final held = all[i].any(
            (t) => [(t.$1, t.$2), (t.$2, t.$3), (t.$3, t.$1)].any(
              (e) => under.any(
                (u) => (_meets(e.$1, _sub(e.$2, e.$1), u) ?? 2) <= 1,
              ),
            ),
          );
          if (!held) bad.add('${hair.id}: ${s.name} $i floats');
        }
        // The inside of the strands beside the face ends well in the head
        // (1 cm: just under the skin, its square end showed on the cheek).
        for (final s in low.hairSheets) {
          if (s.name != 'plainInner' || s.rows != 3) continue;
          double up(_P p) => (p.$2 - low.f.chinY) / low.f.headH;
          for (var j = 0; j < s.cols; j++) {
            // (Hair hanging far below the jaw lies almost along the cheek.)
            final edge = at[s.ids[j]], p = at[s.ids[2 * s.cols + j]];
            if (up(edge) > -0.35 || up(p) < 0.2 || up(p) > 0.56) continue;
            if (p.$3 < low.f.headZ + 0.03) continue;
            final side = p.$1.sign, from = (p.$1 + 0.01 * side, p.$2, p.$3);
            if (!head.any((t) => _meets(from, (side, 0, 0), t) != null)) {
              bad.add('${hair.id}: lining ends beside the face');
            }
          }
        }
      }
      expect(bad, isEmpty);
    }, timeout: const Timeout(Duration(minutes: 15)));
  }

  for (final sex in RealisticSex.values) {
    test('${sex.label}: hair and hats are in the exported file', () {
      for (final p in [..._hairs, ..._hats]) {
        final hair = p.slot == PartSlot.hair;
        final d = _on(
          sex,
          hair: hair ? p.id : 'low_hair_long_straight',
          hat: hair ? null : p.id,
        );
        final body = RealisticBody.build(d);
        final glb = exportRealisticBody(d, faces: false, picture: 128).glb;
        final back = realisticGlbDesign(glb)!;
        expect(back.clothes[p.slot.name], p.id);
        expect(back.wear!.paintKey, d.wear!.paintKey);

        final j = _json(glb);
        final nodes = (j['nodes']! as List).cast<Map>();
        final node = nodes.where((n) => (n['extras'] as Map?)?['wear'] == p.id);
        if (hair && (p.cut as LowHairCut).shape == null) {
          // (The first three are the head's own skin.)
          expect(node, isEmpty, reason: p.id);
          continue;
        }
        expect(node, hasLength(1), reason: p.id);
        expect((node.first['extras'] as Map)['slot'], p.slot.name);
        expect(node.first['skin'], isNotNull);
        final mesh = (j['meshes']! as List)[node.first['mesh'] as int] as Map;
        final prim = (mesh['primitives'] as List).first as Map;
        final mat = (j['materials']! as List)[prim['material'] as int] as Map;
        final name = hair ? 'hair' : 'hat';
        expect(mat['name'], name);
        expect(
          (j['images']! as List).cast<Map>().map((i) => i['name']),
          contains(name),
        );
        if (hair && (p.paint as LowHairPaint).look!.cut > 0) {
          expect(mat['alphaMode'], 'MASK', reason: p.id);
        }
        // A budget of its own, beside the figure's.
        for (final part in body.headgear) {
          expect(
            part.triangles,
            lessThanOrEqualTo(part.page == RPage.hat ? 500 : 1600),
            reason: p.id,
          );
        }
      }
    });

    test('${sex.label}: a hat open at the top is on a whole head', () {
      // (A beanie worn as hair comes off for it; the crown is under it.)
      var open = 0;
      for (final hat in _hats) {
        final shape = (hat.cut as LowHatCut).shape;
        if (shape.band == 0 && !shape.cups) continue;
        open++;
        double top(String hair) {
          final d = _on(sex, hair: hair, hat: hat.id);
          final low = RealisticBody.build(d).ps2!;
          final p = low.part(d.spec, hands: false).pos;
          var y = -1e9;
          for (var i = 1; i < p.length; i += 3) {
            y = math.max(y, p[i]);
          }
          return y;
        }

        expect(
          top('low_hair_beanie'),
          closeTo(top('low_hair_shaved'), 1e-4),
          reason: hat.id,
        );
      }
      expect(open, greaterThan(1));
    });

    test('${sex.label}: hair is flat under every hat', () {
      final bad = <String>[];
      for (final hat in _hats) {
        if ((hat.cut as LowHatCut).shape.band > 0) continue;
        for (final hair in _hairs) {
          final d = _on(sex, hair: hair.id, hat: hat.id);
          final body = RealisticBody.build(d), low = body.ps2!;
          final f = low.f;
          final parts = {for (final p in body.headgear) p.page: p};
          final on = parts[RPage.hat]!, under = parts[RPage.hair];
          if (under == null) continue;
          var worst = 0.0;
          for (var a = 0; a < 16; a++) {
            final turn = a * math.pi / 8;
            final line = low.hatLine(a * 22.5);
            for (var h = line + 0.05; h < 1.0; h += 0.12) {
              final y = f.chinY + h * f.headH;
              final out = _out(on, y, turn, f.headZ);
              final hairOut = _out(under, y, turn, f.headZ);
              if (out == null || hairOut == null) continue;
              worst = math.max(worst, hairOut - out);
            }
          }
          if (worst > 0.002) {
            bad.add('${hat.id} ${hair.id} ${(worst * 1000).round()} mm');
          }
        }
      }
      expect(bad, isEmpty);
    });

    test('${sex.label}: no way through the hair beside the face', () {
      // From in front and a little to the side, past the temples: behind the
      // hair's edge there is hair or head, never the background.
      for (final hair in _hairs) {
        final shape = (hair.cut as LowHairCut).shape;
        if (shape == null || shape.puff != null) continue;
        final low = RealisticBody.build(_on(sex, hair: hair.id)).ps2!;
        if (shape.plain?.block != null) {
          // A block is closed: its edge is turned in to the head. Seen from
          // in front and from either side of the front, past the temples,
          // no line of sight goes in through it and out at the background.
          final body = RealisticBody.build(_on(sex, hair: hair.id));
          final part = body.headgear.firstWhere((p) => p.page == RPage.hair);
          for (final deg in const [-50, -35, -20, 0, 20, 35, 50]) {
            expect(
              _through(body, part, deg * math.pi / 180),
              0,
              reason: '${hair.id} from $deg',
            );
          }
          continue;
        }
        if (shape.plain != null) {
          // (Hair in flat strips has gaps between them by design: only
          // that its inner side is there.)
          expect(
            low.hairSheets.any((s) => s.name == 'plainInner'),
            isTrue,
            reason: hair.id,
          );
          continue;
        }
        final lining = low.hairSheets.firstWhere((s) => s.name == 'lining');
        final top = [
          for (var j = 0; j < lining.cols; j++)
            low.corners[lining.at(0, j)].at.$2,
        ].reduce(math.min);
        expect(
          top,
          greaterThan(low.f.chinY + 0.75 * low.f.headH),
          reason: hair.id,
        );
      }
    });
  }
}
