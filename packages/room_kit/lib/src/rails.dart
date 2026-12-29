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
import 'tracks.dart';

/// How long a section is (metres): two of a rail's posts apart.
const railSectionLength = 4.0;

/// What breaks a section at a time: a street's guardrail and a bridge's
/// parapet, a track's guardrail, concrete wall and wooden fence.
const railKinds = {'guardrail', 'parapet', 'viaduct', 'concrete', 'fence'};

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

/// Street [i]'s guardrails in sections, run by run (streetRails), worked
/// out once a design (every tile of a world asks).
List<List<RailSection>> railSections(RoomDesign d, StreetNet net, int i) =>
    (_railsOf[d.land] ??= {})[i] ??= _railSections(d, net, i);

final _railsOf = Expando<Map<int, List<List<RailSection>>>>();
final _wallsOf = Expando<Map<(int, double, double), List<ParapetSection>>>();
final _trackOf = Expando<List<TrackRun>>();

List<List<RailSection>> _railSections(RoomDesign d, StreetNet net, int i) {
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
) => (_wallsOf[d.land] ??= {})[(i, a, b)] ??= _parapetSections(d, net, i, a, b);

List<ParapetSection> _parapetSections(
  RoomDesign d,
  StreetNet net,
  int i,
  double a,
  double b,
) {
  final rails = railSections(d, net, i);
  final out = <ParapetSection>[];
  // (No cut through a lamp set in a viaduct's barrier.)
  final lamps = net.streets[i].viaduct?.barrierLamps ?? false
      ? viaductLampSpots(a, b, viaductLampGap)
      : const <double>[];
  double clear(double s) {
    for (final q in lamps) {
      if ((s - q).abs() < 0.6) return s < q ? q - 0.6 : q + 0.6;
    }
    return s;
  }

  for (final right in const [false, true]) {
    for (final (lo, hi) in parapetStretches(d, net, i, a, b, right: right)) {
      var at = lo;
      void plain(double to) {
        if (to - at < 1e-3) return;
        final even = railCuts(at, to);
        final cuts = [
          even.first,
          for (final s in even.sublist(1, even.length - 1)) clear(s),
          even.last,
        ];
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

/// One section of what stands along a track's side ([trackSections]):
/// its sample lengths ([lengths]: number k is from sample k to the next,
/// the last back to the first on a loop), its line along its foot, and
/// the posts that are its own.
class TrackSection {
  TrackSection(
    this.id,
    this.group,
    this.right,
    this.style,
    this.index,
    this.lengths,
    this.line,
    this.posts,
  );
  final String id;

  /// Its number among all of its track's (its triangles' mark).
  final int group;
  final bool right;
  final TrackSide style;
  final int index;
  final List<int> lengths;
  final List<(double, double, double)> line;

  /// Each post's length and how far along that it stands (0 to 1).
  final List<(int, double)> posts;

  /// Its middle, level.
  (double, double) get middle =>
      ((line.first.$1 + line.last.$1) / 2, (line.first.$3 + line.last.$3) / 2);
}

/// A run of one style along a track's side: its sections, and whether it
/// goes right round and meets itself.
typedef TrackRun = ({List<TrackSection> sections, bool ring});

/// How far apart a style's posts stand (metres; null: it has none).
double? trackPostGap(TrackSide? style) => switch (style) {
  TrackSide.guardrail => 2,
  TrackSide.fence => 2.4,
  TrackSide.posts => 10,
  _ => null,
};

/// The point at sample [i] of [l] a barrier's middle stands on.
(double, double, double) trackBarrierFoot(
  TrackLine l,
  int i, {
  required bool right,
}) {
  final q = l.samples[i % l.samples.length];
  return q.at((q.width / 2 + trackBarrierOut) * (right ? 1 : -1));
}

/// What stands along each length between [l]'s samples on one side
/// (none: a gap; null: the two samples are one place, as a loop's last
/// and first are).
List<TrackSide?> trackLengthSides(TrackLine l, {required bool right}) {
  final n = l.samples.length;
  return [
    for (var i = 0; i < n - 1 + (l.joined ? 1 : 0); i++)
      () {
        final a = l.samples[i], b = l.samples[(i + 1) % n];
        if (a.gap || b.gap) return TrackSide.none;
        final p = trackBarrierFoot(l, i, right: right);
        final q = trackBarrierFoot(l, i + 1, right: right);
        final dx = q.$1 - p.$1, dz = q.$3 - p.$3;
        if (math.sqrt(dx * dx + dz * dz) < 1e-6) return null;
        return l.sideAt(a.piece, right: right);
      }(),
  ];
}

/// How far round the track each post along [l]'s side stands, by length.
List<List<double>> trackPosts(TrackLine l, {required bool right}) {
  final sides = trackLengthSides(l, right: right);
  final out = <List<double>>[];
  var next = 0.0;
  for (final (i, style) in sides.indexed) {
    final mine = <double>[];
    out.add(mine);
    final gap = trackPostGap(style);
    if (gap == null) continue;
    final a = l.samples[i], b = l.samples[(i + 1) % l.samples.length];
    final to = b.s + (b.s < a.s ? l.length : 0);
    while (next <= to) {
      if (next >= a.s) mine.add(next);
      next += gap;
    }
  }
  return out;
}

/// What stands along [l]'s sides (marker posts apart) in sections about
/// [railSectionLength] long, cut where its samples are, run by run.
List<TrackRun> trackSections(TrackLine l) => _trackOf[l] ??= _trackSections(l);

List<TrackRun> _trackSections(TrackLine l) {
  final out = <TrackRun>[];
  var group = 0;
  for (final right in const [false, true]) {
    final sides = trackLengthSides(l, right: right);
    final posts = trackPosts(l, right: right);
    // (Each run's lengths; one over the start line is one run.)
    final runs = <List<int>>[];
    TrackSide? before;
    for (final (i, style) in sides.indexed) {
      if (style == null) continue;
      if (style.solid) {
        if (before == style) {
          runs.last.add(i);
        } else {
          runs.add([i]);
        }
      }
      before = style;
    }
    var ring = false;
    if (l.joined && runs.isNotEmpty) {
      final a = runs.first, b = runs.last;
      if (a.first == sides.indexWhere((s) => s != null) &&
          b.last == sides.lastIndexWhere((s) => s != null) &&
          sides[a.first] == sides[b.last]) {
        if (runs.length == 1) {
          ring = true;
        } else {
          runs
            ..removeLast()
            ..[0] = [...b, ...a];
        }
      }
    }
    for (final (n, run) in runs.indexed) {
      final along = <double>[0];
      for (final i in run) {
        final p = trackBarrierFoot(l, i, right: right);
        final q = trackBarrierFoot(l, i + 1, right: right);
        final dx = q.$1 - p.$1, dz = q.$3 - p.$3;
        along.add(along.last + math.sqrt(dx * dx + dz * dz));
      }
      final count = math.max(1, (along.last / railSectionLength).round());
      final name = '${l.track.id}_${right ? 'right' : 'left'}_$n';
      final sections = <TrackSection>[];
      var from = 0;
      for (var k = 0; k < count && from < run.length; k++) {
        final want = along.last * (k + 1) / count;
        var to = from + 1;
        while (to < run.length &&
            (k == count - 1 ||
                (along[to + 1] - want).abs() < (along[to] - want).abs())) {
          to++;
        }
        final mine = run.sublist(from, to);
        sections.add(
          TrackSection(
            '${name}_${sections.length}',
            group++,
            right,
            sides[run.first]!,
            sections.length,
            mine,
            [
              for (final i in mine) trackBarrierFoot(l, i, right: right),
              trackBarrierFoot(l, mine.last + 1, right: right),
            ],
            [
              for (final i in mine)
                for (final s in posts[i])
                  () {
                    final a = l.samples[i].s;
                    var b = l.samples[(i + 1) % l.samples.length].s;
                    if (b < a) b += l.length;
                    return (i, (s - a) / math.max(1e-9, b - a));
                  }(),
            ],
          ),
        );
        from = to;
      }
      out.add((sections: sections, ring: ring && sections.length > 1));
    }
  }
  return out;
}
