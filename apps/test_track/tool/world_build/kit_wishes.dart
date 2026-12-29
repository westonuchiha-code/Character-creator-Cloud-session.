// What a track wants of the kit that its streets cannot say yet, all in
// one place, worked out from the track itself: banks, tight hairpins, what
// stands on each side (rail over a drop, rock against a rise, open
// ground), jumps and forks. Written beside each design as
// <id>.wishes.json. When the kit has a word for one, set it in
// to_design.dart from here.
library;

import 'dart:math' as math;

import 'race_tracks.dart';
import 'road_line.dart';
import 'to_design.dart';

class KitWishes {
  KitWishes._(this.banks, this.hairpins, this.sides, this.jumps, this.forks);

  /// Pieces (by number) banked this many degrees toward their inside.
  final Map<int, double> banks;

  /// Bends of over 120 degrees tighter than 25 m: (from, to, radius).
  final List<(double, double, double)> hairpins;
  final List<RoadSide> sides;

  /// (Where the road starts up, its lip, where the landing ends.)
  final List<(double, double, double)> jumps;
  final List<Fork> forks;

  factory KitWishes.of(BuiltTrack b, WorldPlan plan) {
    final t = b.track, line = t.line;
    final banks = {
      for (final (i, p) in line.pieces.indexed)
        if (p.bank > 0) i: p.bank,
    };
    final hairpins = <(double, double, double)>[];
    var i = 0;
    while (i < line.pieces.length) {
      final p = line.pieces[i];
      var turned = p.angle, j = i + 1;
      while (p.radius > 0 &&
          j < line.pieces.length &&
          line.pieces[j].radius == p.radius &&
          line.pieces[j].angle * p.angle > 0) {
        turned += line.pieces[j++].angle;
      }
      if (p.radius > 0 && p.radius < 25 && turned.abs() > 120) {
        hairpins.add((p.s, line.pieces[j - 1].end, p.radius));
      }
      i = j;
    }
    // Each side by the land 9 m past the road's edge.
    final road = b.points(2);
    final sides = <RoadSide>[];
    for (final right in [true, false]) {
      SideKind? now;
      var from = 0.0;
      void close(double at) {
        if (now != null && now != SideKind.open && at - from >= 12) {
          sides.add(RoadSide(from, at, right, now));
        }
      }

      for (var k = 1; k < road.length - 1; k++) {
        final p = road[k], q = road[k + 1], o = road[k - 1];
        final dx = q.x - o.x, dz = q.z - o.z;
        final l = math.sqrt(dx * dx + dz * dz);
        final out = (t.width / 2 + 9) * (right ? 1 : -1);
        final h =
            b.land.at(
              p.x - dz / l * out + b.centre.$1,
              p.z + dx / l * out + b.centre.$2,
            ) -
            p.y;
        final kind = h < -2.5
            ? SideKind.rail
            : h > 2.5
            ? SideKind.rock
            : SideKind.open;
        if (kind != now) {
          close(p.s);
          now = kind;
          from = p.s;
        }
      }
      close(line.length);
    }
    final jumps = <(double, double, double)>[];
    for (final m in line.marks.where((m) => m.kind == 'lip')) {
      final up = line.marks.lastWhere((k) => k.kind == 'jump' && k.s < m.s);
      final down = line.pieces.firstWhere(
        (p) => p.s >= m.s + 1 && p.grade > -0.11,
        orElse: () => line.pieces.last,
      );
      jumps.add((up.s, m.s, down.s));
    }
    // Every other road of the plan that ends on this one.
    final forks = <Fork>[];
    final mine = plan.race(t.race);
    for (final r in (plan.json['roads']! as List).cast<Map>()) {
      if (mine.contains(r['id'])) continue;
      for (final g in (r['gates']! as Map).keys.cast<String>()) {
        if (g.contains('@') &&
            !(r['from'] == g) &&
            !'${r['sequence']}'.contains(g)) {
          continue;
        }
        final (gx, gz, _, _) = plan.gate(g);
        var best = 28.0, at = -1.0;
        for (var s = 0.0; s < line.length; s += 3) {
          final (x, z, h) = line.at(s);
          final (wx, wz, _) = plan.place(t.frame, x, z, h);
          final d = math.sqrt((wx - gx) * (wx - gx) + (wz - gz) * (wz - gz));
          if (d < best) {
            best = d;
            at = s;
          }
        }
        if (at < 0) continue;
        // (Which side: where the road is 40 m on from there.)
        final l = plan.line(r['id'] as String);
        final gs = ((r['gates'] as Map)[g] as num).toDouble();
        final (ox, oz, _) = l.at(gs + 40 < l.length ? gs + 40 : gs - 40);
        final (x, z, h) = line.at(at);
        final (wx, wz, wh) = plan.place(t.frame, x, z, h);
        final a = wh * math.pi / 180;
        final side = (ox - wx) * math.cos(a) + (oz - wz) * math.sin(a);
        forks.add(Fork(r['id'] as String, at, right: side > 0));
      }
    }
    forks.sort((a, b) => a.s.compareTo(b.s));
    return KitWishes._(banks, hairpins, sides, jumps, forks);
  }

  Map<String, Object?> toJson() {
    double r(double v) => (v * 10).round() / 10;
    return {
      'banks': [
        for (final e in banks.entries) {'piece': e.key, 'degrees': e.value},
      ],
      'hairpins': [
        for (final (a, b, c) in hairpins)
          {'from': r(a), 'to': r(b), 'radius': c},
      ],
      'sides': [
        for (final s in sides)
          {
            'from': r(s.from),
            'to': r(s.to),
            'side': s.right ? 'right' : 'left',
            'kind': s.kind.name,
          },
      ],
      'jumps': [
        for (final (a, b, c) in jumps)
          {'from': r(a), 'lip': r(b), 'landingEnds': r(c)},
      ],
      'forks': [
        for (final f in forks)
          {'road': f.road, 'at': r(f.s), 'side': f.right ? 'right' : 'left'},
      ],
    };
  }
}
