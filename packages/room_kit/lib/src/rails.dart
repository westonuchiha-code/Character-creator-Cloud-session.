/// Guardrails a game breaks a piece at a time (EXPORTS.md, "Guardrails
/// that break"): every rail along a street, and every bridge's parapet,
/// in sections of [railSectionLength] metres from post to post. The rails
/// stay the few light meshes they are; [railGameData] says of each
/// section where it stands, what it is to run into, what is behind it and
/// which triangles of which mesh are its own, so a game hides just those
/// and puts the broken pieces (`rail_pieces`) in their place.
library;

import 'dart:math' as math;

import 'design.dart';

/// How long a section is (metres): two of a rail's posts apart.
const railSectionLength = 4.0;

/// How thick a rail is (metres), as a wall to run into.
const railThickness = 0.14;

/// How far behind a section it must be clear to be open (metres).
const railClear = 4.0;

/// A point along a rail: metres along its street, its place (y: its
/// foot) and the land under it.
typedef RailPoint = (double s, double x, double y, double z, double ground);

/// One section of a guardrail: from post to post along street [street]
/// (its number in the net), its points, and the posts that are its own
/// (each at its start and its middle; the run's last section its end's
/// too).
class RailSection {
  RailSection(this.id, this.street, this.right, this.index, this.points)
    : posts = [];
  final String id;
  final int street, index;
  final bool right;
  final List<RailPoint> points;
  final List<RailPoint> posts;

  double get from => points.first.$1;
  double get to => points.last.$1;

  /// Its middle, level.
  (double, double) get middle => (
    (points.first.$2 + points.last.$2) / 2,
    (points.first.$4 + points.last.$4) / 2,
  );
}

/// The point [s] metres along [points].
RailPoint railPointAt(List<RailPoint> points, double s) {
  var k = 0;
  while (k + 2 < points.length && points[k + 1].$1 < s) {
    k++;
  }
  final a = points[k], b = points[k + 1];
  final f = ((s - a.$1) / math.max(1e-9, b.$1 - a.$1)).clamp(0.0, 1.0);
  if (f < 1e-6) return a;
  if (f > 1 - 1e-6) return b;
  double mix(double p, double q) => p + (q - p) * f;
  return (
    s,
    mix(a.$2, b.$2),
    mix(a.$3, b.$3),
    mix(a.$4, b.$4),
    mix(a.$5, b.$5),
  );
}

/// The lengths of [railSectionLength] from [from] to [to]: the last one
/// takes what is left over (up to half a section more), or is it.
List<double> railCuts(double from, double to) {
  final n = math.max(1, ((to - from) / railSectionLength).round());
  return [for (var k = 0; k < n; k++) from + k * railSectionLength, to];
}

/// Street [i]'s guardrails in sections, run by run (streetRails).
List<List<RailSection>> railSections(RoomDesign d, StreetNet net, int i) {
  final out = <List<RailSection>>[];
  final count = {true: 0, false: 0};
  for (final run in streetRails(d, net, i)) {
    final pts = run.points;
    final n = count[run.right]!;
    count[run.right] = n + 1;
    final cuts = railCuts(pts.first.$1, pts.last.$1);
    final name = '${net.streets[i].id}_${run.right ? 'right' : 'left'}_$n';
    final sections = <RailSection>[];
    for (var k = 0; k + 1 < cuts.length; k++) {
      final a = cuts[k], b = cuts[k + 1];
      final s = RailSection('${name}_$k', i, run.right, k, [
        railPointAt(pts, a),
        for (final p in pts)
          if (p.$1 > a + 1e-3 && p.$1 < b - 1e-3) p,
        railPointAt(pts, b),
      ]);
      final last = k + 2 == cuts.length;
      for (var j = 0; ; j++) {
        final at = a + j * railPostGap;
        if (last ? at > b + 1e-9 : at > b - 1e-6) break;
        s.posts.add(railPointAt(pts, at));
      }
      sections.add(s);
    }
    out.add(sections);
  }
  return out;
}

/// A length of a bridge's parapet, [from] to [to] metres along its
/// street: behind guardrail section [rail], or by itself (null).
typedef ParapetSection = ({bool right, double from, double to, String? rail});

/// The parapets of street [i]'s bridge from [a] to [b] in sections: each
/// as long as the guardrail's in front of it, else [railSectionLength];
/// none in a gap ([RailGap]).
List<ParapetSection> parapetSections(
  RoomDesign d,
  StreetNet net,
  int i,
  double a,
  double b,
  List<List<RailSection>> rails,
) {
  final st = net.streets[i];
  final out = <ParapetSection>[];
  for (final right in const [false, true]) {
    for (final (lo, hi) in st.openTo(right: right, from: a, to: b)) {
      var at = lo;
      void plain(double to) {
        if (to - at < 1e-3) return;
        final cuts = railCuts(at, to);
        for (var k = 0; k + 1 < cuts.length; k++) {
          out.add((right: right, from: cuts[k], to: cuts[k + 1], rail: null));
        }
        at = to;
      }

      for (final run in rails) {
        for (final s in run) {
          if (s.right != right || s.to <= at + 1e-3 || s.from >= hi - 1e-3) {
            continue;
          }
          plain(s.from);
          final to = math.min(hi, s.to);
          out.add((right: right, from: at, to: to, rail: s.id));
          at = to;
        }
      }
      plain(hi);
    }
  }
  return out;
}
