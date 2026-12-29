// A road of the world's plan as pieces a street can be laid in: straights
// and bends end to end, with the height, bank and sides of each. Reads the
// plan's own sequences (tool/world_plan/v4/world_roads.json) or one written
// in the same words, so any road of the plan can go through it:
//
//   ['s', length]                  a straight
//   ['l' | 'r', radius, degrees]   a bend to the left or right
//   ['p', x, z, heading, y?]       by two bends to that place and heading
//   ['to', gate, y?]               the same, to a gate of the plan ('~':
//                                  against the way it faces)
//   ['y', y]                       the road's height here (level grades
//                                  between two of these, eased by the kit)
//   ['hill', kind, slope?, side?, high?]
//                                  from here on the road lies in a hillside
//                                  (rock, wall or earth over it, a drop of
//                                  that slope under it; one raised on its
//                                  left or right side, so high), until the
//                                  next ('none': on open land)
//   ['rock', colour]               its rock's colourway from here on
//   ['mark', word, ...]            something to remember here (see below)
//
// Metres; heading in degrees, 0 north (-z), 90 east (+x), as the plan's.
//
// Marks: 'corner' + a name (a bend to report on, until the next 'corner' or
// 'end'), 'bank' + degrees (the bend after it), 'lip' (the edge of a jump),
// 'fork' + name, 'crest', 'dip'.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:room_kit/room_kit.dart' show HillFace, HillSide, RoadHill;

/// One straight or bend, and what is wanted of it.
class LinePiece {
  LinePiece(
    this.x,
    this.z,
    this.heading,
    this.length,
    this.radius,
    this.angle,
    this.s,
  );

  /// Where it starts, and its heading there (degrees).
  final double x, z, heading;
  final double length;

  /// 0: a straight. The angle is more than 0 to the right.
  final double radius, angle;

  /// How far along the road it starts.
  final double s;

  /// Heights at its start and end (from [RoadLine]'s knots).
  double y0 = 0, y1 = 0;

  /// Degrees it is banked (toward its inside).
  double bank = 0;

  /// The hillside it lies in (null: open land), as the kit's road pieces
  /// say it.
  RoadHill? hill;

  double get end => s + length;
  double get grade => (y1 - y0) / length;
}

class RoadMark {
  const RoadMark(this.kind, this.s, [this.text = '', this.value = 0]);
  final String kind, text;
  final double s, value;
}

/// A named stretch to report on.
class Corner {
  const Corner(this.name, this.from, this.to);
  final String name;
  final double from, to;
}

class RoadLine {
  RoadLine._(this.pieces, this.knots, this.marks, this.closed, this.gaps);

  final List<LinePiece> pieces;

  /// (how far along, height).
  final List<(double, double)> knots;
  final List<RoadMark> marks;

  /// Where its drops have no rail.
  final List<(double, double)> gaps;

  /// It comes back to where it starts.
  final bool closed;

  double get length => pieces.last.end;

  double heightAt(double s) {
    if (s <= knots.first.$1) return knots.first.$2;
    for (var i = 1; i < knots.length; i++) {
      if (s <= knots[i].$1) {
        final (s0, y0) = knots[i - 1];
        final (s1, y1) = knots[i];
        return s1 == s0 ? y1 : y0 + (y1 - y0) * (s - s0) / (s1 - s0);
      }
    }
    return knots.last.$2;
  }

  /// The place and heading (degrees) [s] metres along it.
  (double, double, double) at(double s) {
    final p = pieces.lastWhere((p) => p.s <= s + 1e-9, orElse: () => pieces[0]);
    final (x, z, h) = _along(
      p.x,
      p.z,
      p.heading,
      p.radius,
      p.angle,
      (s - p.s).clamp(0.0, p.length),
      p.length,
    );
    return (x, z, h);
  }

  List<Corner> get corners {
    final out = <Corner>[];
    RoadMark? open;
    for (final m in marks) {
      if (m.kind != 'corner' && m.kind != 'end') continue;
      if (open != null) out.add(Corner(open.text, open.s, m.s));
      open = m.kind == 'corner' ? m : null;
    }
    if (open != null) out.add(Corner(open.text, open.s, length));
    return out;
  }

  /// Lays [seq] from ([x], [z]) on [heading] at height [y].
  factory RoadLine.lay(
    List<List<Object>> seq, {
    required double x,
    required double z,
    required double heading,
    required double y,
    bool closed = false,
    WorldPlan? plan,

    /// The longest a piece may be (metres).
    double most = 100,

    /// The widest a bend may be.
    double widest = 600,

    /// Where its drops have no rail: from, to (metres along it).
    List<(double, double)> gaps = const [],
  }) {
    final raw = <LinePiece>[];
    final knots = <(double, double)>[(0, y)];
    final marks = <RoadMark>[];
    var px = x, pz = z, h = heading, s = 0.0;
    var bank = 0.0;
    RoadHill? hill;
    String? rock;

    void put(double length, double radius, double angle) {
      if (length < 0.05) return;
      raw.add(
        LinePiece(px, pz, h, length, radius, angle, s)
          ..bank = bank
          ..hill = hill,
      );
      (px, pz, h) = _along(px, pz, h, radius, angle, length, length);
      s += length;
    }

    void arc(double radius, double degrees) {
      // (Wider than the kit's widest: a straight, its widest, a straight,
      // to the same place on the same heading.)
      final half = math.tan(degrees.abs() * math.pi / 360);
      final wide = radius > widest;
      // (Straights of 2 m at the least: the kit's shortest.)
      final r = wide ? math.min(widest, radius - 2 / half) : radius;
      final ends = wide ? (radius - r) * half : 0.0;
      if (wide && degrees.abs() < 1) {
        // (Too slight a bend for a piece: all but straight.)
        put(radius * degrees.abs() * math.pi / 180, radius, degrees);
        return;
      }
      put(ends, 0, 0);
      put(r * degrees.abs() * math.pi / 180, r, degrees);
      put(ends, 0, 0);
    }

    // One bend (or a straight) from here to a point, leaving along h.
    void arcTo(double bx, double bz) {
      final a = h * math.pi / 180;
      final dx = bx - px, dz = bz - pz;
      final tx = math.sin(a), tz = -math.cos(a);
      final k = dx * -tz + dz * tx, along = dx * tx + dz * tz;
      final d2 = dx * dx + dz * dz;
      if (d2 < 1e-6) return;
      if (k.abs() < 1e-3 || d2 / (2 * k.abs()) > 4000) {
        put(math.sqrt(d2), 0, 0);
      } else {
        arc((d2 / (2 * k)).abs(), 2 * math.atan2(k, along) * 180 / math.pi);
      }
    }

    void join(double tx, double tz, double heading) {
      final a = h * math.pi / 180, b = heading * math.pi / 180;
      final ax = math.sin(a), az = -math.cos(a);
      final bx = math.sin(b), bz = -math.cos(b);
      final vx = tx - px, vz = tz - pz;
      final den = 2 * (1 - (ax * bx + az * bz));
      final vt = vx * (ax + bx) + vz * (az + bz);
      final vv = vx * vx + vz * vz;
      final d = den < 1e-9
          ? vv / (4 * (vx * bx + vz * bz))
          : (-vt + math.sqrt(vt * vt + den * vv)) / den;
      final mx = (px + d * ax + tx - d * bx) / 2;
      final mz = (pz + d * az + tz - d * bz) / 2;
      arcTo(mx, mz);
      arcTo(tx, tz);
      px = tx;
      pz = tz;
      // (The same heading, kept in the turns gone round so far.)
      h = heading + ((h - heading) / 360).round() * 360;
    }

    double n(Object v) => (v as num).toDouble();
    for (final e in seq) {
      switch (e[0]) {
        case 's':
          put(n(e[1]), 0, 0);
          bank = 0;
        case 'l':
          arc(n(e[1]), -n(e[2]));
          bank = 0;
        case 'r':
          arc(n(e[1]), n(e[2]));
          bank = 0;
        case 'p':
          join(n(e[1]), n(e[2]), n(e[3]));
          if (e.length > 4) knots.add((s, n(e[4])));
          bank = 0;
        case 'to':
          final (gx, gz, gh, gy) = plan!.gate(e[1] as String);
          join(gx, gz, gh);
          knots.add((s, e.length > 2 ? n(e[2]) : gy));
          bank = 0;
        case 'y':
          knots.add((s, n(e[1])));
        case 'hill':
          hill = e[1] == 'none'
              ? null
              : RoadHill(
                  up: HillFace.byName(e[1])!,
                  slope: e.length > 2 ? n(e[2]) : 38,
                  side: e.length > 3
                      ? HillSide.values.byName(e[3] as String)
                      : HillSide.land,
                  high: e.length > 4 ? n(e[4]) : 6,
                  colourway: rock,
                );
        case 'rock':
          rock = e[1] as String;
          hill = hill?.copyWith(colourway: () => rock);
        case 'mark':
          final kind = e[1] as String;
          if (kind == 'bank') bank = e.length > 2 ? n(e[2]) : 8;
          marks.add(
            RoadMark(
              kind,
              s,
              e.length > 2 && e[2] is String ? e[2] as String : '',
              e.length > 2 && e[2] is num ? n(e[2]) : 0,
            ),
          );
        default:
          throw FormatException('What is $e?');
      }
    }
    final line = RoadLine._([], knots, marks, closed, gaps);
    // Cut where the grade changes and where they are too long.
    for (final p in raw) {
      final cuts = <double>[
        p.s,
        for (final (k, _) in knots)
          if (k > p.s + 1 && k < p.end - 1) k,
        for (final (a, b) in gaps)
          for (final k in [a, b])
            if (k > p.s + 2 && k < p.end - 2) k,
        p.end,
      ]..sort();
      for (var i = 0; i + 1 < cuts.length; i++) {
        final len = cuts[i + 1] - cuts[i];
        final parts = math.max(
          (len / most).ceil(),
          p.radius > 0 ? (p.angle.abs() * len / p.length / 175).ceil() : 1,
        );
        for (var k = 0; k < parts; k++) {
          final s0 = cuts[i] + len * k / parts;
          final (x0, z0, h0) = _along(
            p.x,
            p.z,
            p.heading,
            p.radius,
            p.angle,
            s0 - p.s,
            p.length,
          );
          line.pieces.add(
            LinePiece(
                x0,
                z0,
                h0,
                len / parts,
                p.radius,
                p.angle * len / parts / p.length,
                s0,
              )
              ..y0 = line.heightAt(s0)
              ..y1 = line.heightAt(s0 + len / parts)
              ..bank = p.bank
              ..hill = p.hill?.copyWith(
                rail: !gaps.any((g) {
                  final mid = s0 + len / parts / 2;
                  return mid > g.$1 && mid < g.$2;
                }),
              ),
          );
        }
      }
    }
    return line;
  }
}

(double, double, double) _along(
  double x,
  double z,
  double heading,
  double radius,
  double angle,
  double s,
  double length,
) {
  final h = heading * math.pi / 180;
  if (radius == 0) return (x + math.sin(h) * s, z - math.cos(h) * s, heading);
  final side = angle.sign;
  final cx = x + math.cos(h) * radius * side,
      cz = z + math.sin(h) * radius * side;
  final a = s / radius * side;
  final ox = x - cx, oz = z - cz;
  return (
    cx + ox * math.cos(a) - oz * math.sin(a),
    cz + ox * math.sin(a) + oz * math.cos(a),
    heading + a * 180 / math.pi,
  );
}

/// The plan's file: its gates and each road's sequence.
class WorldPlan {
  WorldPlan(this.json);
  factory WorldPlan.read(String path) => WorldPlan(
    jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>,
  );
  final Map<String, Object?> json;

  static const file = 'tool/world_plan/v4/world_roads.json';

  List<double>? _frame(Object? name) => name == null
      ? null
      : [
          for (final v in (json['frames']! as Map)[name] as List)
            (v as num).toDouble(),
        ];

  /// ([x], [z], heading) of frame [name] in the world.
  (double, double, double) place(Object? name, double x, double z, double h) {
    final f = _frame(name);
    if (f == null) return (x, z, h);
    final a = f[2] * math.pi / 180;
    final dx = x - f[0], dz = z - f[1];
    return (
      f[0] + dx * math.cos(a) - dz * math.sin(a),
      f[1] + dx * math.sin(a) + dz * math.cos(a),
      h + f[2],
    );
  }

  /// A gate in the world: x, z, heading, height.
  (double, double, double, double) gate(String name) {
    final back = name.endsWith('~');
    final id = back ? name.substring(0, name.length - 1) : name;
    if (id.contains('@')) {
      // (A fork on another road's line, where the plan says it is.)
      final other = id.split('@').first;
      final s = ((road(other)['gates']! as Map)[id] as num).toDouble();
      final l = line(other);
      final (x, z, h) = l.at(s);
      return (x, z, h + (back ? 180 : 0), l.heightAt(s));
    }
    final g = [
      for (final v in (json['gates']! as Map)[id] as List)
        (v as num).toDouble(),
    ];
    final (x, z, h) = place(
      (json['gateFrames']! as Map)[id],
      g[0],
      g[1],
      g[2] + (back ? 180 : 0),
    );
    return (x, z, h, g[3]);
  }

  Map<String, Object?> road(String id) => (json['roads']! as List)
      .cast<Map<String, Object?>>()
      .firstWhere((r) => r['id'] == id);

  /// The roads race [n] runs along (those holding two of its gates in a
  /// row).
  Set<String> race(int n) {
    final via =
        ((json['races']! as List).cast<Map>().firstWhere(
                  (r) => r['n'] == n,
                )['via']
                as List)
            .cast<String>();
    return {
      for (final r in (json['roads']! as List).cast<Map>())
        for (var i = 0; i + 1 < via.length; i++)
          if ((r['gates'] as Map).containsKey(via[i]) &&
              (r['gates'] as Map).containsKey(via[i + 1]))
            r['id'] as String,
    };
  }

  double widthOf(String id) =>
      ((json['widths']! as Map)[road(id)['kind']] as num).toDouble();

  /// Road [id] exactly as the plan draws it, in the world's metres.
  RoadLine line(String id) {
    final r = road(id);
    final from = r['from']! as String;
    final (x, z, h, y) = gate(from);
    final seq = <List<Object>>[];
    for (final e in r['sequence']! as List) {
      final l = (e as List).cast<Object>();
      if (l[0] == 'p') {
        final (px, pz, ph) = place(
          r['frame'],
          (l[1] as num).toDouble(),
          (l[2] as num).toDouble(),
          (l[3] as num).toDouble(),
        );
        seq.add(['p', px, pz, ph, if (l.length > 4) l[4]]);
      } else {
        // (A bend's fourth word is the plan's own bank mark.)
        if ((l[0] == 'l' || l[0] == 'r') && l.length > 3) {
          seq.add(['mark', 'bank']);
        }
        seq.add(l.length > 3 ? l.sublist(0, 3) : l);
      }
    }
    return RoadLine.lay(seq, x: x, z: z, heading: h, y: y, plan: this);
  }
}
