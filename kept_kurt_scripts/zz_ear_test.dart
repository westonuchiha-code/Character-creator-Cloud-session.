import 'dart:math' as math;
import 'dart:typed_data';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
typedef _P = (double, double, double);
// Share of the left earring seen from [deg] (0 front, 90 its side), hair and head over it.
(double, double) share(RealisticBody b, List<_P> at, double deg, int side) {
  final low = b.ps2!, f = low.f;
  final e = low.gear[PartSlot.ears]!;
  final a = deg * math.pi / 180 * side, sx = math.sin(a), cz = math.cos(a);
  const st = 0.001, n = 120;
  double mx, my;
  final pts = [for (final s in e) for (final i in low.triangles(s, at)) at[s.ids[i]]].where((p) => p.$1 * side > 0).toList();
  my = (pts.map((p) => p.$2).reduce(math.min) + pts.map((p) => p.$2).reduce(math.max)) / 2;
  _P seen(_P p) { final d = p.$3 - f.headZ; return (p.$1 * cz - d * sx, p.$2, p.$1 * sx + d * cz); }
  final sp = pts.map(seen).toList();
  mx = (sp.map((p) => p.$1).reduce(math.min) + sp.map((p) => p.$1).reduce(math.max)) / 2;
  final de = Float32List(n * n)..fillRange(0, n * n, -9), dh = Float32List(n * n)..fillRange(0, n * n, -9), dk = Float32List(n * n)..fillRange(0, n * n, -9);
  void cast(PSheet s, Float32List d, bool mine) {
    final t = low.triangles(s, at);
    for (var i = 0; i < t.length; i += 3) {
      final w = [for (var k = 0; k < 3; k++) at[s.ids[t[i + k]]]];
      if (mine && w[0].$1 * side < 0) continue;
      final p = seen(w[0]), q = seen(w[1]), r = seen(w[2]);
      final ar = (q.$1 - p.$1) * (r.$2 - p.$2) - (r.$1 - p.$1) * (q.$2 - p.$2);
      if (ar.abs() < 1e-12) continue;
      int gx(double x) => ((x - mx) / st + n / 2).floor().clamp(0, n - 1);
      int gy(double y) => ((y - my) / st + n / 2).floor().clamp(0, n - 1);
      final xs = [p.$1, q.$1, r.$1], ys = [p.$2, q.$2, r.$2];
      for (var y = gy(ys.reduce(math.min)); y <= gy(ys.reduce(math.max)); y++) for (var x = gx(xs.reduce(math.min)); x <= gx(xs.reduce(math.max)); x++) {
        final X = (x + .5 - n / 2) * st + mx, Y = (y + .5 - n / 2) * st + my;
        final u = ((q.$1 - X) * (r.$2 - Y) - (r.$1 - X) * (q.$2 - Y)) / ar, v = ((r.$1 - X) * (p.$2 - Y) - (p.$1 - X) * (r.$2 - Y)) / ar;
        if (u < 0 || v < 0 || u + v > 1) continue;
        final z = p.$3 * u + q.$3 * v + r.$3 * (1 - u - v); final o = y * n + x;
        if (z > d[o]) d[o] = z;
      }
    }
  }
  for (final s in e) cast(s, de, true);
  for (final s in low.hairSheets) cast(s, dh, false);
  for (final s in low.sheets) cast(s, dk, false);
  var all = 0, out = 0;
  for (var o = 0; o < n * n; o++) { if (de[o] < -8 || dk[o] > de[o]) continue; all++; if (de[o] >= dh[o]) out++; }
  return (all == 0 ? 0.0 : out / all, all.toDouble());
}
void main() {
  for (final sex in RealisticSex.values) test(sex.name, () {
    for (final ear in const ['low_ear_chunky_hoops', 'low_ear_lightning']) {
      final bad = <String>[], kinds = [0, 0, 0];
      for (final p in lowParts) {
        if (p.slot != PartSlot.hair || !p.listed) continue;
        final b = RealisticBody.build(RealisticDesign(sex: sex, outfit: ROutfit.of(sex), clothes: {'hair': p.id, 'ears': ear}));
        final at = b.ps2!.place(b.spec, shape: b.design.shape, tweaks: b.design.tweaks).$1;
        final r = [for (final side in const [1, -1]) for (final d in const [0.0, 45.0, 90.0, 135.0]) share(b, at, d, side).$1];
        final side = [r[2], r[6]];
        final k = side.every((v) => v > 0.7) ? 0 : r.every((v) => v < 0.02) ? 1 : 2;
        kinds[k]++;
        if (k == 2) bad.add('${p.id.substring(9)} ${[for (final v in r) (v * 100).round()].join('/')}');
      }
      print('E ${sex.name} $ear shown ${kinds[0]} hidden ${kinds[1]} part ${kinds[2]}');
      for (final b in bad) print('E   $b');
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}
