// The second plan's roads worked out: smooth lines through the points,
// sampled every 3 m with heights and bend radii, joined into a network that
// races are read off, and checked (joins, crossings, slopes, bends).
library;

import 'dart:math' as math;

import '../checks.dart' show drive;
import '../geom.dart';
import 'roads.dart' as v2;

class Line {
  Line(this.id, this.kind, this.district);
  final String id, kind, district;
  final pts = <Pt>[];

  /// Where each junction lies along it, metres.
  final at = <String, double>{};
  final spans = <(String, String, double, double)>[];
  double get length => pts.last.s;
  bool get shortcut => kind == 'shortcut';

  Pt point(double s) {
    var i = (s / 3).floor().clamp(0, pts.length - 2);
    while (i > 0 && pts[i].s > s) {
      i--;
    }
    while (i < pts.length - 2 && pts[i + 1].s < s) {
      i++;
    }
    final a = pts[i], b = pts[i + 1];
    final t = ((s - a.s) / (b.s - a.s)).clamp(0.0, 1.0);
    return Pt(
      a.x + (b.x - a.x) * t,
      a.z + (b.z - a.z) * t,
      a.y + (b.y - a.y) * t,
      s,
      a.hx,
      a.hz,
      a.radius,
      a.grade,
    );
  }

  (double s, double d) nearest(double x, double z) {
    var best = 1e18, bs = 0.0;
    for (final p in pts) {
      final d = (p.x - x) * (p.x - x) + (p.z - z) * (p.z - z);
      if (d < best) {
        best = d;
        bs = p.s;
      }
    }
    return (bs, math.sqrt(best));
  }

  String? spanAt(double s) {
    for (final sp in spans) {
      if (s >= sp.$3 && s <= sp.$4) return sp.$1;
    }
    return null;
  }
}

/// The tightest bend each kind of road may have, metres.
const minRadius = {
  'highway': 105.0,
  'avenue': 30.0,
  'street': 14.0,
  'link': 18.0,
  'pass': 11.0,
  'shortcut': 8.0,
};

class Net {
  final lines = <String, Line>{};
  final problems = <String>[];
  final notes = <String>[];

  Net() {
    for (final r in v2.roads) {
      final id = r['id']! as String, kind = r['kind']! as String;
      final line = Line(id, kind, r['district']! as String);
      if (kind == 'pass') {
        _pass(line, r);
      } else {
        final ctl = <(double, double, double?, String?)>[];
        for (final c in r['chain']! as List) {
          if (c is String) {
            final n = v2.nodes[c]!;
            ctl.add((n[0], n[1], n[2], c));
          } else {
            final l = (c as List).cast<double>();
            ctl.add((l[0], l[1], l.length > 2 ? l[2] : null, null));
          }
        }
        _spline(line, ctl, r['loop'] == true);
      }
      for (final sp in (r['spans'] as List? ?? const [])) {
        final l = sp as List;
        final a = (l[2] as List).cast<double>(),
            b = (l[3] as List).cast<double>();
        final sa = line.nearest(a[0], a[1]), sb = line.nearest(b[0], b[1]);
        if (sa.$2 > 12 || sb.$2 > 12) {
          problems.add('$id: ${l[1]} is off the road');
        }
        line.spans.add((
          l[0] as String,
          l[1] as String,
          math.min(sa.$1, sb.$1),
          math.max(sa.$1, sb.$1),
        ));
      }
      lines[id] = line;
    }
    for (final sc in v2.shortcuts) {
      final line = Line(sc[0] as String, 'shortcut', sc[1] as String);
      final raw = [for (final p in sc.skip(3)) (p as List).cast<double>()];
      final ctl = <(double, double, double?, String?)>[];
      for (final (i, p) in raw.indexed) {
        if (i == 0 || i == raw.length - 1) {
          Line? on;
          var best = 1e9, bs = 0.0;
          for (final l in lines.values.where((l) => !l.shortcut)) {
            final (s, d) = l.nearest(p[0], p[1]);
            if (d < best) {
              best = d;
              bs = s;
              on = l;
            }
          }
          if (best > 25) {
            problems.add('${sc[0]}: an end is $best m from a road');
          }
          final q = on!.point(bs);
          ctl.add((q.x, q.z, q.y, null));
        } else {
          ctl.add((p[0], p[1], null, null));
        }
      }
      _spline(line, ctl, false);
      lines[line.id] = line;
    }
    _check();
  }

  void _pass(Line line, Map<String, Object> r) {
    final st = Street({
      'id': line.id,
      'kind': 'touge',
      'lanes': [1, 1],
      'lane': 3.25,
      'median': 0.0,
      'walk': 0.0,
    });
    st.corners = [
      for (final c in r['corners']! as List) [...(c as List).cast<double>()],
    ];
    layOut(st);
    for (final p in st.problems) {
      problems.add('${line.id}: $p');
    }
    for (final p in st.pts) {
      line.pts.add(Pt(p.x, p.z, p.y, p.s, p.hx, p.hz, p.radius.abs(), p.grade));
    }
    line.at[r['from']! as String] = 0;
    line.at[r['to']! as String] = st.length;
    for (final (name, p) in [
      (r['from']!, st.pts.first),
      (r['to']!, st.pts.last),
    ]) {
      final n = v2.nodes[name]!;
      if ((n[0] - p.x).abs() > 0.5 ||
          (n[1] - p.z).abs() > 0.5 ||
          (n[2] - p.y).abs() > 0.2) {
        problems.add('${line.id}: does not start or end on $name');
      }
    }
  }

  void _spline(
    Line line,
    List<(double, double, double?, String?)> c,
    bool loop,
  ) {
    final n = c.length;
    (double, double) p(int i) {
      if (loop) {
        // (The first and last are the same junction.)
        final m = n - 1;
        final k = ((i % m) + m) % m;
        return (c[k].$1, c[k].$2);
      }
      if (i < 0) return (2 * c[0].$1 - c[1].$1, 2 * c[0].$2 - c[1].$2);
      if (i >= n) {
        return (2 * c[n - 1].$1 - c[n - 2].$1, 2 * c[n - 1].$2 - c[n - 2].$2);
      }
      return (c[i].$1, c[i].$2);
    }

    final raw = <(double, double)>[];
    final ctlIndex = <int>[];
    for (var i = 0; i < n - 1; i++) {
      final p0 = p(i - 1), p1 = p(i), p2 = p(i + 1), p3 = p(i + 2);
      double knot(double t, (double, double) a, (double, double) b) =>
          t +
          math.pow(math.pow(b.$1 - a.$1, 2) + math.pow(b.$2 - a.$2, 2), 0.25);
      final t0 = 0.0,
          t1 = knot(t0, p0, p1),
          t2 = knot(t1, p1, p2),
          t3 = knot(t2, p2, p3);
      ctlIndex.add(raw.length);
      const steps = 24;
      for (var k = 0; k < steps; k++) {
        final t = t1 + (t2 - t1) * k / steps;
        (double, double) lerp(
          (double, double) a,
          (double, double) b,
          double ta,
          double tb,
        ) {
          final u = (t - ta) / (tb - ta);
          return (a.$1 + (b.$1 - a.$1) * u, a.$2 + (b.$2 - a.$2) * u);
        }

        final a1 = lerp(p0, p1, t0, t1),
            a2 = lerp(p1, p2, t1, t2),
            a3 = lerp(p2, p3, t2, t3);
        final b1 = lerp(a1, a2, t0, t2), b2 = lerp(a2, a3, t1, t3);
        raw.add(lerp(b1, b2, t1, t2));
      }
    }
    ctlIndex.add(raw.length);
    raw.add((c[n - 1].$1, c[n - 1].$2));
    final rs = <double>[0];
    for (var i = 1; i < raw.length; i++) {
      rs.add(
        rs.last +
            math.sqrt(
              math.pow(raw[i].$1 - raw[i - 1].$1, 2) +
                  math.pow(raw[i].$2 - raw[i - 1].$2, 2),
            ),
      );
    }
    final total = rs.last;
    // Heights: straight between the points that have one.
    final known = <(double, double)>[];
    for (var i = 0; i < n; i++) {
      final s = rs[ctlIndex[i]];
      if (c[i].$4 != null && !(loop && i == n - 1)) line.at[c[i].$4!] = s;
      if (c[i].$3 != null) known.add((s, c[i].$3!));
    }
    if (loop) line.at['${c[0].$4}#end'] = total;
    double yAt(double s) {
      if (known.isEmpty) return 0;
      if (s <= known.first.$1) return known.first.$2;
      for (var i = 1; i < known.length; i++) {
        if (s <= known[i].$1) {
          final a = known[i - 1], b = known[i];
          return a.$2 + (b.$2 - a.$2) * (s - a.$1) / (b.$1 - a.$1);
        }
      }
      return known.last.$2;
    }

    final count = (total / 3).ceil();
    var j = 0;
    final xs = <double>[], zs = <double>[], ss = <double>[];
    for (var k = 0; k <= count; k++) {
      final s = math.min(total, k * 3.0);
      while (j < raw.length - 2 && rs[j + 1] < s) {
        j++;
      }
      final t = rs[j + 1] == rs[j] ? 0.0 : (s - rs[j]) / (rs[j + 1] - rs[j]);
      xs.add(raw[j].$1 + (raw[j + 1].$1 - raw[j].$1) * t);
      zs.add(raw[j].$2 + (raw[j + 1].$2 - raw[j].$2) * t);
      ss.add(s);
    }
    for (var k = 0; k < xs.length; k++) {
      final a = math.max(0, k - 2), b = math.min(xs.length - 1, k + 2);
      var radius = 0.0;
      if (b - a == 4) {
        final ax = xs[a],
            az = zs[a],
            bx = xs[k],
            bz = zs[k],
            cx = xs[b],
            cz = zs[b];
        final area2 = ((bx - ax) * (cz - az) - (bz - az) * (cx - ax)).abs();
        final la = math.sqrt(math.pow(bx - ax, 2) + math.pow(bz - az, 2));
        final lb = math.sqrt(math.pow(cx - bx, 2) + math.pow(cz - bz, 2));
        final lc = math.sqrt(math.pow(cx - ax, 2) + math.pow(cz - az, 2));
        radius = area2 < 1e-6 ? 0 : la * lb * lc / (2 * area2);
        if (radius > 2000) radius = 0;
      }
      final k1 = math.min(xs.length - 1, k + 1), k0 = math.max(0, k - 1);
      final dx = xs[k1] - xs[k0], dz = zs[k1] - zs[k0];
      final dl = math.sqrt(dx * dx + dz * dz);
      line.pts.add(
        Pt(
          xs[k],
          zs[k],
          yAt(ss[k]),
          ss[k],
          dx / dl,
          dz / dl,
          radius,
          (yAt(ss[k] + 1.5) - yAt(ss[k] - 1.5)) / 3,
        ),
      );
    }
  }

  void _check() {
    // Every junction is where two or more roads meet (or a road's open end).
    final uses = <String, int>{};
    for (final l in lines.values) {
      for (final k in l.at.keys) {
        if (!k.endsWith('#end')) uses[k] = (uses[k] ?? 0) + 1;
      }
    }
    const open = {'HW0', 'HW1', 'TOP_W', 'TOP_E'};
    for (final n in v2.nodes.keys) {
      final u = uses[n] ?? 0;
      if (u == 0) problems.add('$n: no road');
      if (u == 1 && !open.contains(n)) {
        problems.add('$n: only one road, a dead end');
      }
    }
    // Bends and slopes.
    for (final l in lines.values) {
      var tight = 1e9, steep = 0.0;
      Pt? where, whereSteep;
      for (final p in l.pts) {
        if (p.s < 9 || p.s > l.length - 9) continue;
        if (p.radius > 0 && p.radius < tight) {
          tight = p.radius;
          where = p;
        }
        if (p.grade.abs() > steep) {
          steep = p.grade.abs();
          whereSteep = p;
        }
      }
      if (tight < minRadius[l.kind]!) {
        problems.add(
          '${l.id}: a ${tight.toStringAsFixed(0)} m bend at '
          '(${where!.x.round()}, ${where.z.round()}), ${l.kind} wants ${minRadius[l.kind]}',
        );
      }
      final most = l.shortcut ? 0.25 : 0.12;
      if (steep > most) {
        problems.add(
          '${l.id}: ${(steep * 100).toStringAsFixed(1)}% at '
          '(${whereSteep!.x.round()}, ${whereSteep.z.round()})',
        );
      }
      notes.add(
        '${l.id.padRight(10)} ${l.kind.padRight(9)} ${l.length.toStringAsFixed(0).padLeft(5)} m'
        '  tightest ${tight > 1e8 ? '   -' : tight.toStringAsFixed(0).padLeft(4)} m'
        '  steepest ${(steep * 100).toStringAsFixed(1).padLeft(4)}%',
      );
    }
    // Crossings away from junctions need 4.5 m between the roads.
    final ls = lines.values.toList();
    for (var a = 0; a < ls.length; a++) {
      for (var b = a + 1; b < ls.length; b++) {
        final la = ls[a], lb = ls[b];
        for (var i = 0; i < la.pts.length - 1; i++) {
          final p = la.pts[i], q = la.pts[i + 1];
          for (var j = 0; j < lb.pts.length - 1; j++) {
            final u = lb.pts[j], w = lb.pts[j + 1];
            if ((p.x - u.x).abs() > 6 || (p.z - u.z).abs() > 6) continue;
            final d1x = q.x - p.x,
                d1z = q.z - p.z,
                d2x = w.x - u.x,
                d2z = w.z - u.z;
            final den = d1x * d2z - d1z * d2x;
            if (den.abs() < 1e-9) continue;
            final t = ((u.x - p.x) * d2z - (u.z - p.z) * d2x) / den;
            final s = ((u.x - p.x) * d1z - (u.z - p.z) * d1x) / den;
            if (t < 0 || t >= 1 || s < 0 || s >= 1) continue;
            // At a junction they share, or where a shortcut starts?
            var joint = false;
            for (final n in la.at.keys) {
              if (lb.at.containsKey(n) && (la.at[n]! - p.s).abs() < 20) {
                joint = true;
              }
            }
            for (final (sc, at) in [(la, p.s), (lb, u.s)]) {
              if (sc.shortcut && (at < 12 || at > sc.length - 12)) joint = true;
            }
            if (joint) continue;
            final gap = (p.y - u.y).abs();
            final under = p.y < u.y ? la : lb, us = p.y < u.y ? p.s : u.s;
            final over = p.y < u.y ? lb : la, os = p.y < u.y ? u.s : p.s;
            final ok = gap >= 4.5;
            notes.add(
              '${la.id} x ${lb.id} at (${p.x.round()}, ${p.z.round()}): '
              '${gap.toStringAsFixed(1)} m apart'
              '${under.spanAt(us) == 'tunnel'
                  ? ', over the tunnel'
                  : over.spanAt(os) == 'bridge'
                  ? ', on its bridge'
                  : ok
                  ? ', NEEDS A BRIDGE'
                  : ''}',
            );
            if (!ok) {
              problems.add(
                '${la.id} and ${lb.id} cross at (${p.x.round()}, '
                '${p.z.round()}) only ${gap.toStringAsFixed(1)} m apart',
              );
            }
          }
        }
      }
    }
  }

  /// The road from junction [a] to junction [b], as points in that order.
  List<Pt> edge(String a, String b) {
    List<Pt>? best;
    for (final l in lines.values) {
      for (final ka in l.at.keys.where((k) => k == a || k == '$a#end')) {
        for (final kb in l.at.keys.where((k) => k == b || k == '$b#end')) {
          final sa = l.at[ka]!, sb = l.at[kb]!;
          if (sa == sb) continue;
          // No other junction between them.
          if (l.at.values.any(
            (s) => s > math.min(sa, sb) + 1 && s < math.max(sa, sb) - 1,
          )) {
            continue;
          }
          final part = [
            for (final p in l.pts)
              if (p.s >= math.min(sa, sb) - 0.01 &&
                  p.s <= math.max(sa, sb) + 0.01)
                p,
          ];
          final out = sa < sb ? part : part.reversed.toList();
          if (best == null || out.length < best.length) best = out;
        }
      }
    }
    if (best == null) throw StateError('no road from $a to $b');
    return best;
  }

  List<Pt> race(Map<String, Object> r) {
    final via = (r['via']! as List).cast<String>();
    return [
      for (var i = 0; i < via.length - 1; i++) ...edge(via[i], via[i + 1]),
    ];
  }

  (double, double) raced(Map<String, Object> r) {
    final line = race(r);
    final via = r['via']! as List;
    return drive(line, 155, closed: via.first == via.last);
  }
}
