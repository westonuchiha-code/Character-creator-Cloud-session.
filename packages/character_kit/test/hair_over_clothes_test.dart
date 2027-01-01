// Long hair over what is worn on the back (a hood, a thick jacket, a roll
// neck), with and without a hat that comes low: it lies over it, and never
// goes in under the cloth to come out again below.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _P = (double, double, double);

// A 4 mm grid, 32 cm wide and 60 cm down from the ears.
const _step = 0.004, _wide = 80, _tall = 150;

/// How wide a band of cloth lies across the hair (hair over it, hair under
/// it), seen from [deg] round, in metres.
double _band(Ps2Model low, double deg) {
  final at = [for (final c in low.corners) c.at], f = low.f;
  final top = f.chinY + 0.35 * f.headH;
  final a = deg * math.pi / 180, sx = math.sin(a), cz = math.cos(a);
  final depth = Float32List(_wide * _tall)..fillRange(0, _wide * _tall, -9);
  final what = Uint8List(_wide * _tall), hair = Uint8List(_wide * _tall);
  void cast(PSheet s, int id) {
    final t = low.triangles(s, at);
    _P seen(_P p) {
      final d = p.$3 - f.headZ;
      return (p.$1 * cz - d * sx, p.$2, p.$1 * sx + d * cz);
    }

    for (var i = 0; i < t.length; i += 3) {
      final face = [for (var k = 0; k < 3; k++) at[s.ids[t[i + k]]]];
      // (Hair in front of the shoulder is another part of it.)
      if (id == 1 && face.any((p) => p.$3 > f.headZ - 0.03)) continue;
      final p = seen(face[0]), q = seen(face[1]), r = seen(face[2]);
      final area =
          (q.$1 - p.$1) * (r.$2 - p.$2) - (r.$1 - p.$1) * (q.$2 - p.$2);
      if (area.abs() < 1e-12) continue;
      int across(double x) => ((x + 0.16) / _step).floor().clamp(0, _wide - 1);
      int down(double y) => ((top - y) / _step).floor().clamp(0, _tall - 1);
      final ys = [p.$2, q.$2, r.$2], xs = [p.$1, q.$1, r.$1];
      if (ys.reduce(math.min) > top) continue;
      for (
        var gy = down(ys.reduce(math.max));
        gy <= down(ys.reduce(math.min));
        gy++
      ) {
        for (
          var gx = across(xs.reduce(math.min));
          gx <= across(xs.reduce(math.max));
          gx++
        ) {
          final x = (gx + 0.5) * _step - 0.16, y = top - (gy + 0.5) * _step;
          final u = ((q.$1 - x) * (r.$2 - y) - (r.$1 - x) * (q.$2 - y)) / area;
          final v = ((r.$1 - x) * (p.$2 - y) - (p.$1 - x) * (r.$2 - y)) / area;
          if (u < 0 || v < 0 || u + v > 1) continue;
          final z = p.$3 * u + q.$3 * v + r.$3 * (1 - u - v);
          final o = gy * _wide + gx;
          if (id == 1) hair[o] = 1;
          if (z > depth[o]) {
            depth[o] = z;
            what[o] = id;
          }
        }
      }
    }
  }

  for (final s in low.hairSheets) {
    cast(s, 1);
  }
  for (final s in low.sheets) {
    cast(s, const {'trunk', 'arm', 'neck'}.contains(s.name) ? 2 : 3);
  }
  var columns = 0;
  for (var x = 0; x < _wide; x++) {
    var last = -1, found = false;
    for (var y = 0; y < _tall; y++) {
      if (what[y * _wide + x] != 1) continue;
      if (last >= 0 && y - last > 2) {
        found |= [for (var k = last + 1; k < y; k++) k * _wide + x]
            .every((o) => what[o] == 2 && hair[o] == 1);
      }
      last = y;
    }
    if (found) columns++;
  }
  return columns * _step;
}

void main() {
  const tops = ['low_hoodie_raglan', 'low_jacket_puffer_leather'];
  const hats = [null, 'low_hat_melon', 'low_hat_beanie_stripes'];
  for (final sex in RealisticSex.values) {
    for (final hat in hats) {
      test('${sex.label}: hair lies over a hood or a thick jacket'
          '${hat == null ? '' : ', under $hat'}', () {
        final bad = <String>[];
        for (final p in lowParts) {
          if (p.slot != PartSlot.hair || !p.listed) continue;
          for (final top in tops) {
            final low = RealisticBody.build(
              RealisticDesign(
                sex: sex,
                outfit: ROutfit.of(sex),
                clothes: {'hair': p.id, 'top': top, 'head': ?hat},
              ),
            ).ps2!;
            final lowest = [
              for (final s in low.hairSheets)
                for (final id in s.ids) low.corners[id].at.$2,
            ].fold(9.0, math.min);
            if (lowest > low.f.chinY) break;
            for (final deg in const [180.0, 165.0, 195.0]) {
              final band = _band(low, deg);
              // (A strand or two at the sides, over the shoulders: 3 cm.)
              if (band > 0.03) {
                bad.add(
                  '${p.id} on $top: ${(band * 1000).round()} mm '
                  'from ${deg.round()}',
                );
              }
            }
          }
        }
        expect(bad, isEmpty);
      }, timeout: const Timeout(Duration(minutes: 15)));
    }
  }
}
