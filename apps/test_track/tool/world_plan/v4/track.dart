// The fourth plan's roads laid out from their sequences: straights and true
// arcs, brought through points and onto gates along their lines, sampled
// with heights and radii, read as a network that races run through, and
// checked.
library;

import 'dart:math' as math;

import '../checks.dart' show drive;
import '../geom.dart' show Pt;
import 'roads.dart' as v3;

class Mark {
  Mark(this.kind, this.x, this.z);
  final String kind;
  final double x, z;
}

class Line {
  Line(this.id, this.kind);
  final String id, kind;
  final pts = <Pt>[];

  /// The gates along it, in order, with their stations.
  final gates = <(String, double)>[];
  final spans = <(String, double, double)>[];
  final marks = <Mark>[];
  double get length => pts.last.s;

  (double, double) nearest(double x, double z) {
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
      if (s >= sp.$2 && s <= sp.$3) return sp.$1;
    }
    return null;
  }
}

/// A gate, or a point of a road, in world metres: its frame turned about
/// its pivot.
List<double> placed(String? frame, double x, double z, double h) {
  final f = frame == null ? null : v3.frames[frame];
  if (f == null) return [x, z, h];
  final a = f[2] * math.pi / 180;
  final dx = x - f[0], dz = z - f[1];
  return [
    f[0] + dx * math.cos(a) - dz * math.sin(a),
    f[1] + dx * math.sin(a) + dz * math.cos(a),
    h + f[2],
  ];
}

const minRadius = {
  'dirt': 12.0,
  'sky': 14.0,
  'highway': 105.0,
  'avenue': 28.0,
  'street': 14.0,
  'link': 18.0,
  'pass': 11.0,
};

class Net {
  final lines = <String, Line>{};
  final problems = <String>[];
  final notes = <String>[];

  /// A gate; or 'road@0.4': a fork on that road's own line, that far along
  /// it (the road must be laid already).
  List<double> gateOf(String name) {
    final at = name.indexOf('@');
    if (at > 0) {
      final l = lines[name.substring(0, at)]!;
      final f = double.parse(name.substring(at + 1));
      final p = l.pts[(f * (l.pts.length - 1)).round()];
      if (!l.gates.any((g) => g.$1 == name)) {
        l.gates.add((name, p.s));
        l.gates.sort((a, b) => a.$2.compareTo(b.$2));
      }
      return [p.x, p.z, math.atan2(p.hx, -p.hz) * 180 / math.pi, p.y];
    }
    final g = v3.gates[name]!;
    final p = placed(v3.gateFrames[name], g[0], g[1], g[2]);
    return [p[0], p[1], p[2], g[3]];
  }

  Net() {
    // Roads that fork off another road's line are laid after the rest.
    for (final forks in [false, true]) {
      for (final r in v3.roads) {
        if (r.toString().contains('@') == forks) {
          lines[r['id']! as String] = _lay(r);
        }
      }
    }
    for (final s in v3.shortcuts) {
      _cut(s);
    }
    _check();
  }

  Line _lay(Map<String, Object> r) {
    final line = Line(r['id']! as String, r['kind']! as String);
    var from = r['from']! as String;
    final back = from.endsWith('~');
    if (back) from = from.substring(0, from.length - 1);
    final g = gateOf(from);
    final frame = r['frame'] as String?;
    var x = g[0], z = g[1], h = (g[2] + (back ? 180 : 0)) * math.pi / 180;
    var s = 0.0;
    final known = <(double, double)>[(0, g[3])];
    line.gates.add((from, 0));
    void put(double px, double pz, double ph, double radius) {
      line.pts.add(Pt(px, pz, 0, s, math.sin(ph), -math.cos(ph), radius, 0));
    }

    void straight(double len) {
      if (len < 0.05) return;
      final n = math.max(1, (len / 3).ceil());
      for (var k = 0; k < n; k++) {
        put(x + math.sin(h) * len * k / n, z - math.cos(h) * len * k / n, h, 0);
        s += len / n;
      }
      x += math.sin(h) * len;
      z -= math.cos(h) * len;
    }

    /// A bend of [radius] through [angle] radians, + to the right.
    void arc(double radius, double angle) {
      if (angle.abs() < 1e-4) return;
      final sign = angle.sign;
      final cx = x + math.cos(h) * radius * sign,
          cz = z + math.sin(h) * radius * sign;
      final len = radius * angle.abs();
      final n = math.max(2, (len / 3).ceil());
      final ox = x - cx, oz = z - cz;
      for (var k = 0; k < n; k++) {
        final a = angle * k / n;
        put(
          cx + ox * math.cos(a) - oz * math.sin(a),
          cz + ox * math.sin(a) + oz * math.cos(a),
          h + a,
          radius,
        );
        s += len / n;
      }
      x = cx + ox * math.cos(angle) - oz * math.sin(angle);
      z = cz + ox * math.sin(angle) + oz * math.cos(angle);
      h += angle;
    }

    /// One arc (or a straight) from here to (bx, bz), leaving along h.
    void arcTo(double bx, double bz) {
      final cx = bx - x, cz = bz - z;
      final tx = math.sin(h), tz = -math.cos(h);
      final k = cx * -tz + cz * tx, along = cx * tx + cz * tz;
      if (cx * cx + cz * cz < 1e-4) return;
      if (k.abs() < 0.03) {
        straight(math.sqrt(cx * cx + cz * cz));
        return;
      }
      final radius = (cx * cx + cz * cz) / (2 * k);
      if (radius.abs() > 4000) {
        straight(math.sqrt(cx * cx + cz * cz));
        return;
      }
      arc(radius.abs(), 2 * math.atan2(k, along));
    }

    /// Two bends that arrive at (tx, tz) on heading [th].
    void join(double tx, double tz, double th, String what) {
      final t0x = math.sin(h), t0z = -math.cos(h);
      final t1x = math.sin(th), t1z = -math.cos(th);
      final vx = tx - x, vz = tz - z;
      final denom = 2 * (1 - (t0x * t1x + t0z * t1z));
      final vt = vx * (t0x + t1x) + vz * (t0z + t1z);
      double d;
      if (denom < 1e-6) {
        final vt1 = vx * t1x + vz * t1z;
        d = vt1.abs() < 1e-9 ? 0 : (vx * vx + vz * vz) / (4 * vt1);
      } else {
        d = (-vt + math.sqrt(vt * vt + denom * (vx * vx + vz * vz))) / denom;
      }
      final q0x = x + d * t0x, q0z = z + d * t0z;
      final q1x = tx - d * t1x, q1z = tz - d * t1z;
      arcTo((q0x + q1x) / 2, (q0z + q1z) / 2);
      arcTo(tx, tz);
      var off = (h - th) % (2 * math.pi);
      if (off > math.pi) off -= 2 * math.pi;
      if (off.abs() > 0.06) {
        problems.add(
          '${line.id}: reaches $what ${(off * 57.3).round()} degrees off its line',
        );
      }
      x = tx;
      z = tz;
      h = th;
    }

    for (final e in (r['seq']! as List)) {
      final l = e as List;
      switch (l[0] as String) {
        case 's':
          straight((l[1] as num).toDouble());
        case 'l' || 'r':
          final s0 = s;
          arc(
            (l[1] as num).toDouble(),
            (l[2] as num) * math.pi / 180 * (l[0] == 'r' ? 1 : -1),
          );
          if (l.length > 3) {
            final mid = line.pts.lastWhere((p) => p.s <= (s0 + s) / 2);
            line.marks.add(Mark('bank', mid.x, mid.z));
          }
        case 'y':
          known.add((s, (l[1] as num).toDouble()));
        case 'mark':
          // A banked bend is marked at the middle of the bend just laid (or
          // about to be: at the gate, for a road that is one bend).
          if (l[1] == 'bank' && line.pts.length > 4) {
            final p = line.pts[math.max(0, line.pts.length - 9)];
            line.marks.add(Mark('bank', p.x, p.z));
          } else {
            line.marks.add(Mark(l[1] as String, x, z));
          }
        case 'p':
          final w = placed(
            frame,
            (l[1] as num).toDouble(),
            (l[2] as num).toDouble(),
            (l[3] as num).toDouble(),
          );
          join(w[0], w[1], w[2] * math.pi / 180, 'a point');
          if (l.length > 4) known.add((s, (l[4] as num).toDouble()));
        case 'to':
          var name = l[1] as String;
          final rev = name.endsWith('~');
          if (rev) name = name.substring(0, name.length - 1);
          final t = gateOf(name);
          join(t[0], t[1], (t[2] + (rev ? 180 : 0)) * math.pi / 180, name);
          known.add((s, t[3]));
          line.gates.add((name, s));
      }
    }
    put(x, z, h, 0);
    known.sort((a, b) => a.$1.compareTo(b.$1));
    double yAt(double at) {
      for (var i = 1; i < known.length; i++) {
        if (at <= known[i].$1) {
          final a = known[i - 1], b = known[i];
          return b.$1 == a.$1
              ? b.$2
              : a.$2 + (b.$2 - a.$2) * (at - a.$1) / (b.$1 - a.$1);
        }
      }
      return known.last.$2;
    }

    for (final p in line.pts) {
      p.y = yAt(p.s);
      p.grade = (yAt(p.s + 1.5) - yAt(p.s - 1.5)) / 3;
    }
    // A road that is one bend with a bank mark first: mark its middle.
    for (final (i, m) in line.marks.indexed) {
      if (m.kind == 'bank' &&
          (m.x - g[0]).abs() < 0.01 &&
          (m.z - g[1]).abs() < 0.01) {
        final mid = line.pts[line.pts.length ~/ 2];
        line.marks[i] = Mark('bank', mid.x, mid.z);
      }
    }
    for (final sp in (r['spans'] as List? ?? const [])) {
      final l = sp as List;
      final a = (l[1] as List).cast<double>(),
          b = (l[2] as List).cast<double>();
      final sa = line.nearest(a[0], a[1]), sb = line.nearest(b[0], b[1]);
      if (sa.$2 > 25 || sb.$2 > 25) {
        problems.add('${line.id}: a ${l[0]} is off the road');
      }
      line.spans.add((
        l[0] as String,
        math.min(sa.$1, sb.$1),
        math.max(sa.$1, sb.$1),
      ));
    }
    return line;
  }

  /// The shortcuts: each from a place along one road to a place along
  /// another, bowed a little to one side. (id, kind, its line)
  final cuts = <(String, String, List<Pt>)>[];
  void _cut(List<Object> s) {
    Pt at(String road, double f) {
      final l = lines[road]!;
      return l.pts[(f * (l.pts.length - 1)).round()];
    }

    final a = at(s[2] as String, (s[3] as num).toDouble());
    final b = at(s[4] as String, (s[5] as num).toDouble());
    final bow = (s[6] as num).toDouble();
    final dx = b.x - a.x, dz = b.z - a.z;
    final len = math.sqrt(dx * dx + dz * dz);
    if (len < 25 || len > 460) {
      problems.add('${s[0]}: ${len.round()} m long');
    }
    final cx = (a.x + b.x) / 2 - dz / len * bow,
        cz = (a.z + b.z) / 2 + dx / len * bow;
    final pts = <Pt>[];
    for (var k = 0; k <= 24; k++) {
      final u = k / 24;
      pts.add(
        Pt(
          (1 - u) * (1 - u) * a.x + 2 * u * (1 - u) * cx + u * u * b.x,
          (1 - u) * (1 - u) * a.z + 2 * u * (1 - u) * cz + u * u * b.z,
          a.y + (b.y - a.y) * u,
          len * u,
          dx / len,
          dz / len,
          0,
          0,
        ),
      );
    }
    cuts.add((s[0] as String, s[1] as String, pts));
  }

  void _check() {
    final uses = <String, int>{};
    for (final l in lines.values) {
      for (final g in l.gates) {
        uses[g.$1] = (uses[g.$1] ?? 0) + 1;
      }
    }
    const open = v3.openEnds;
    for (final n in v3.gates.keys) {
      final u = uses[n] ?? 0;
      if (u == 0) problems.add('$n: no road');
      if (u == 1 && !open.contains(n)) problems.add('$n: a dead end');
    }
    for (final l in lines.values) {
      var tight = 1e9, steep = 0.0;
      Pt? where, whereSteep;
      for (final p in l.pts) {
        if (p.x > 960 || p.x < v3.west || p.z > 864 || p.z < v3.north) {
          problems.add(
            '${l.id}: leaves the map at (${p.x.round()}, ${p.z.round()})',
          );
          break;
        }
        if (p.radius > 0 && p.radius < tight) {
          tight = p.radius;
          where = p;
        }
        if (p.grade.abs() > steep) {
          steep = p.grade.abs();
          whereSteep = p;
        }
      }
      if (tight < minRadius[l.kind]! - 0.5) {
        problems.add(
          '${l.id}: a ${tight.toStringAsFixed(0)} m bend at (${where!.x.round()}, ${where.z.round()}), ${l.kind} wants ${minRadius[l.kind]}',
        );
      }
      if (steep > 0.121) {
        problems.add(
          '${l.id}: ${(steep * 100).toStringAsFixed(1)}% at (${whereSteep!.x.round()}, ${whereSteep.z.round()})',
        );
      }
      notes.add(
        '${l.id.padRight(11)} ${l.kind.padRight(8)} ${l.length.toStringAsFixed(0).padLeft(5)} m  tightest ${tight > 1e8 ? '   -' : tight.toStringAsFixed(0).padLeft(4)} m  steepest ${(steep * 100).toStringAsFixed(1).padLeft(4)}%',
      );
    }
    final ls = lines.values.toList();
    for (var a = 0; a < ls.length; a++) {
      for (var b = a + 1; b < ls.length; b++) {
        final la = ls[a], lb = ls[b];
        String? last;
        for (var i = 0; i < la.pts.length - 1; i++) {
          final p = la.pts[i], q = la.pts[i + 1];
          for (var j = 0; j < lb.pts.length - 1; j++) {
            final u = lb.pts[j], w = lb.pts[j + 1];
            if ((p.x - u.x).abs() > 7 || (p.z - u.z).abs() > 7) continue;
            final d1x = q.x - p.x, d1z = q.z - p.z;
            final d2x = w.x - u.x, d2z = w.z - u.z;
            final den = d1x * d2z - d1z * d2x;
            if (den.abs() < 1e-9) continue;
            final t = ((u.x - p.x) * d2z - (u.z - p.z) * d2x) / den;
            final s = ((u.x - p.x) * d1z - (u.z - p.z) * d1x) / den;
            if (t < 0 || t >= 1 || s < 0 || s >= 1) continue;
            // Where they fork or merge at a gate they share.
            var joint = false;
            for (final ga in la.gates) {
              for (final gb in lb.gates) {
                if (ga.$1 == gb.$1 &&
                    (ga.$2 - p.s).abs() < 70 &&
                    (gb.$2 - u.s).abs() < 70) {
                  joint = true;
                }
              }
            }
            if (joint) continue;
            final gap = (p.y - u.y).abs();
            final under = p.y < u.y ? la : lb, us = p.y < u.y ? p.s : u.s;
            final key = '${(p.x / 20).round()},${(p.z / 20).round()}';
            if (key == last) continue;
            last = key;
            notes.add(
              '${la.id} x ${lb.id} at (${p.x.round()}, ${p.z.round()}): ${gap.toStringAsFixed(1)} m apart${under.spanAt(us) == 'tunnel'
                  ? ', over the tunnel'
                  : gap >= 4.5
                  ? ', a bridge'
                  : ''}',
            );
            if (gap < 4.5) {
              problems.add(
                '${la.id} and ${lb.id} cross at (${p.x.round()}, ${p.z.round()}) only ${gap.toStringAsFixed(1)} m apart',
              );
            }
          }
        }
      }
    }
  }

  List<Pt> edge(String a, String b) {
    List<Pt>? best;
    for (final l in lines.values) {
      for (var i = 0; i < l.gates.length - 1; i++) {
        for (var j = i + 1; j < l.gates.length; j++) {
          final g0 = l.gates[i], g1 = l.gates[j];
          final fwd = g0.$1 == a && g1.$1 == b, rev = g0.$1 == b && g1.$1 == a;
          if (!fwd && !rev) continue;
          final part = [
            for (final p in l.pts)
              if (p.s >= g0.$2 - 0.01 && p.s <= g1.$2 + 0.01) p,
          ];
          final out = fwd
              ? part
              : [
                  for (final p in part.reversed)
                    Pt(p.x, p.z, p.y, p.s, -p.hx, -p.hz, p.radius, -p.grade),
                ];
          if (best == null || out.length < best.length) best = out;
        }
      }
    }
    if (best == null) throw StateError('no road from $a to $b');
    return best;
  }

  /// A race's line; with [check], adds a problem where it would have to
  /// turn on the spot.
  List<Pt> race(Map<String, Object> r, {bool check = false}) {
    final arena = r['arena'] as List<double>?;
    if (arena != null) {
      return [
        for (var k = 0; k <= 72; k++)
          Pt(
            arena[0] + arena[2] * math.cos(k * math.pi / 36),
            arena[1] + arena[3] * math.sin(k * math.pi / 36),
            0,
            k * 8.0,
            0,
            1,
            0,
            0,
          ),
      ];
    }
    final via = (r['via']! as List).cast<String>();
    final out = <Pt>[];
    for (var i = 0; i < via.length - 1; i++) {
      final e = edge(via[i], via[i + 1]);
      if (check && out.isNotEmpty) {
        final a = out.last, b = e.first;
        if (a.hx * b.hx + a.hz * b.hz < 0.9) {
          problems.add('${r['name']}: turns on the spot at ${via[i]}');
        }
      }
      out.addAll(e);
    }
    if (check && via.first == via.last) {
      final a = out.last, b = out.first;
      if (a.hx * b.hx + a.hz * b.hz < 0.9) {
        problems.add('${r['name']}: turns on the spot at ${via.first}');
      }
    }
    return out;
  }

  /// Length, and the time each way round.
  (double, double, double) raced(Map<String, Object> r) {
    if (r['arena'] != null) return (0, 0, 0);
    final line = race(r, check: true);
    final via = r['via']! as List;
    final closed = via.first == via.last;
    final (len, t) = drive(line, 155, closed: closed);
    final (_, back) = drive(line.reversed.toList(), 155, closed: closed);
    return (len, t, back);
  }
}
