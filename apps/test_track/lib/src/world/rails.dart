/// Guardrails, bridge walls, concrete and fences that break a section at a
/// time (EXPORTS.md, Guardrails that break: the file extras `railRuns`),
/// read as the driving and the drawing need them. What a section goes
/// through, at what speed, and what is shown of it then are the export's.
///
/// Which sections are broken is a [RailBook]'s, one a drive: a tile that
/// unloads and loads again asks it, so they stay as they were left.
library;

import 'dart:math' as math;

import '../exports/glb.dart';
import '../sim/ground.dart';
import '../sim/vec.dart';

/// What one state of a kind of rail looks like and whether it holds.
class RailState {
  const RailState(
    this.name,
    this.stops, {
    this.hide = const {},
    this.show = const [],
    this.loose = const [],
    this.parapet,
  });

  factory RailState._(String name, Json j) => RailState(
    name,
    j['solid'] != false,
    hide: {...((j['hide'] as List?) ?? const []).cast<String>()},
    show: [
      for (final s in (j['show'] as List?) ?? const [])
        (piece: (s as Json)['piece']! as String, at: s['at']! as String),
    ],
    loose: [
      for (final s in (j['loose'] as List?) ?? const [])
        (
          piece: (s as Json)['piece']! as String,
          count: (s['count'] as num?)?.toInt() ?? 1,
        ),
    ],
    parapet: j['parapet'] as String?,
  );

  final String name;

  /// It still stops a car.
  final bool stops;

  /// Which of the section's own triangles go (`beam`, `middlePosts`,
  /// `posts`, `section`, `lamps`), the pieces put in their place, and
  /// the pieces thrown.
  final Set<String> hide;
  final List<({String piece, String at})> show;
  final List<({String piece, int count})> loose;

  /// The state the wall behind it goes to with it (null: it stays).
  final String? parapet;
}

/// A kind of rail: what a hit does to it.
class RailKind {
  RailKind(this.name, this.stages, this.states);

  factory RailKind.read(String name, Json j) {
    final states = {
      for (final e in (j['states']! as Json).entries)
        e.key: RailState._(e.key, e.value! as Json),
    };
    final stages = [
      for (final s in (j['stages']! as List).cast<Json>())
        (state: s['state']! as String, speed: jsonDouble(s['speed'], name)),
    ];
    for (final s in stages) {
      if (!states.containsKey(s.state)) {
        throw FormatException('railRuns: $name has no state "${s.state}"');
      }
    }
    return RailKind(name, stages, states);
  }

  final String name;

  /// From this fast into it (m/s) it goes to this state, in rising order.
  final List<({String state, double speed})> stages;
  final Map<String, RailState> states;

  static const intact = RailState('intact', true);
}

/// A post of a section.
class RailPost {
  const RailPost(this.at, this.height, this.middle, this.first, this.count);
  final Vec3 at;
  final double height;

  /// Not at the section's end.
  final bool middle;

  /// Its triangles in the section's node.
  final int first, count;
}

/// Some triangles of a node's mesh.
typedef RailTriangles = ({String node, int first, int count});

/// One section, about 4 m, in its file's own space.
class RailSection implements BreakableWall {
  RailSection._({
    required this.id,
    required this.owner,
    required this.kind,
    required this.node,
    required this.first,
    required this.count,
    required this.from,
    required this.to,
    required this.line,
    required this.yaw,
    required this.front,
    required this.length,
    required this.height,
    required this.thickness,
    required this.open,
    required this.drop,
    required this.previous,
    required this.next,
    required this.posts,
    required this.parapets,
    required this.lamps,
  });

  final String id;

  /// The street's or track's id.
  final String owner;
  final RailKind kind;

  /// Its mesh's node and its own triangles there.
  final String node;
  final int first, count;

  /// Its two ends at the rail's foot, and every point it bends at.
  final Vec3 from, to;
  final List<Vec3> line;

  /// How a piece is turned about +Y so that its +x runs from [from] to
  /// [to] (radians), and the way it faces: the road.
  final double yaw;
  final Vec3 front;
  final double length;

  /// The wall it is.
  final double height, thickness;

  /// Nothing solid stands behind it; how far below its foot the ground
  /// there goes.
  final bool open;
  final double drop;

  /// The sections at its [from] and its [to] end.
  final String? previous, next;
  final List<RailPost> posts;

  /// The bridge's wall behind a guardrail, and lamps that go with the
  /// section (a viaduct's; with [parapets]' own).
  final List<({RailKind? kind, RailTriangles triangles})> parapets;
  final List<RailTriangles> lamps;

  /// The drive's list of what is broken (null: none is kept, and nothing
  /// breaks).
  RailBook? book;

  RailState get state => book?.states[id] ?? RailKind.intact;

  @override
  bool get stops => state.stops;

  /// The section beside its [from] or its [to] end is gone.
  bool get openAtFrom => book?.isOpen(previous) ?? false;
  bool get openAtTo => book?.isOpen(next) ?? false;

  @override
  double? hit(double strength) {
    final b = book;
    if (b == null) return null;
    var now = -1, worst = -1;
    for (final (i, s) in kind.stages.indexed) {
      if (s.state == state.name) now = i;
      if (strength >= s.speed) worst = i;
    }
    if (worst > now) {
      b._set(this, kind.states[kind.stages[worst].state]!);
    }
    if (stops) return null;
    // (What it took: the first of its stages that lets a car through.)
    for (final s in kind.stages) {
      if (!kind.states[s.state]!.stops) return s.speed;
    }
    return null;
  }

  /// Every node whose triangles this section can hide.
  Iterable<String> get nodes => [
    node,
    for (final p in parapets) p.triangles.node,
    for (final l in lamps) l.node,
  ];

  /// The triangles that are gone in [s].
  List<RailTriangles> hidden(RailState s) {
    final wall = s.parapet;
    return [
      if (s.hide.contains('beam') || s.hide.contains('section'))
        (node: node, first: first, count: count),
      for (final p in posts)
        if (s.hide.contains('posts') ||
            (p.middle && s.hide.contains('middlePosts')))
          (node: node, first: p.first, count: p.count),
      if (wall != null)
        for (final p in parapets) p.triangles,
      if (wall != null || s.hide.contains('lamps')) ...lamps,
    ];
  }
}

/// Which sections are broken, by id, for one drive.
class RailBook {
  final Map<String, RailState> states = {};

  /// What broke since the drawing last looked (it empties it).
  final List<RailSection> changed = [];

  /// Goes up whenever a section changes.
  int version = 0;

  bool isOpen(String? id) => id != null && !(states[id]?.stops ?? true);

  void _set(RailSection s, RailState to) {
    states[s.id] = to;
    changed.add(s);
    version++;
  }

  /// Everything whole again.
  void clear() {
    states.clear();
    changed.clear();
    version++;
  }
}

/// The sections of a file's `railRuns` [j]. [world]: the world's map has
/// the kinds (a tile's own list has only its sections).
List<RailSection> readRails(Json? j, {Json? world}) {
  if (j == null) return const [];
  final raw = (j['kinds'] ?? world?['kinds']) as Json?;
  final kinds = {
    for (final e in (raw ?? const <String, Object?>{}).entries)
      e.key: RailKind.read(e.key, e.value! as Json),
  };
  RailTriangles triangles(Json of, String node) {
    final t = of['triangles']! as List;
    return (
      node: node,
      first: (t[0] as num).toInt(),
      count: (t[1] as num).toInt(),
    );
  }

  Vec3 vec(Object? v, String what) {
    final (x, y, z) = jsonXyz(v, what);
    return Vec3(x, y, z);
  }

  final out = <RailSection>[];
  for (final run in ((j['runs'] as List?) ?? const []).cast<Json>()) {
    final name = run['kind']! as String;
    final kind = kinds[name];
    if (kind == null) {
      throw FormatException('railRuns: nothing says what "$name" does');
    }
    final solid = run['solid']! as Json;
    for (final s in ((run['sections'] as List?) ?? const []).cast<Json>()) {
      final id = s['id']! as String;
      final node = (s['node'] ?? run['node'])! as String;
      final own = triangles(s, node);
      final from = vec(s['from'], '$id from'), to = vec(s['to'], '$id to');
      out.add(
        RailSection._(
          id: id,
          owner: '${run['street'] ?? run['track'] ?? run['id']}',
          kind: kind,
          node: node,
          first: own.first,
          count: own.count,
          from: from,
          to: to,
          line: s['line'] is List
              ? [for (final p in s['line']! as List) vec(p, '$id line')]
              : [from, to],
          yaw: jsonDouble(s['yaw'], '$id yaw') * math.pi / 180,
          front: vec(s['front'], '$id front'),
          length: jsonDouble(s['length'], '$id length'),
          height: jsonDouble(solid['height'], '$id height'),
          thickness: jsonDouble(solid['thickness'], '$id thickness'),
          open: s['open'] == true,
          drop: ((s['drop'] as num?) ?? 0).toDouble(),
          previous: s['prev'] as String?,
          next: s['next'] as String?,
          posts: [
            for (final p in ((s['posts'] as List?) ?? const []).cast<Json>())
              () {
                final t = triangles(p, node);
                return RailPost(
                  vec(p['at'], '$id post'),
                  jsonDouble(p['height'], '$id post height'),
                  p['middle'] == true,
                  t.first,
                  t.count,
                );
              }(),
          ],
          parapets: [
            for (final p in ((s['parapet'] as List?) ?? const []).cast<Json>())
              (
                kind: kinds[p['kind']],
                triangles: triangles(p, p['node']! as String),
              ),
          ],
          lamps: [
            for (final l in [
              ...(s['lamps'] as List?) ?? const [],
              for (final p in (s['parapet'] as List?) ?? const [])
                ...((p as Json)['lamps'] as List?) ?? const [],
            ].cast<Json>())
              triangles(l, l['node']! as String),
          ],
        ),
      );
    }
  }
  return out;
}

/// Every node of a file's `railRuns` whose triangles are named there: kept
/// a mesh of its own as it is, so that they can be found.
Set<String> railNodesOf(Json extras) {
  final out = <String>{};
  final r = extras['railRuns'];
  if (r is! Json) return out;
  void node(Object? of) {
    if (of is Json && of['node'] is String) out.add(of['node']! as String);
  }

  for (final run in ((r['runs'] as List?) ?? const []).cast<Json>()) {
    node(run);
    for (final s in ((run['sections'] as List?) ?? const []).cast<Json>()) {
      node(s);
      ((s['lamps'] as List?) ?? const []).forEach(node);
      for (final p in (s['parapet'] as List?) ?? const []) {
        node(p);
        ((p as Json)['lamps'] as List?)?.forEach(node);
      }
    }
  }
  return out;
}
