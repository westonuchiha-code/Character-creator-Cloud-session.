/// What a game needs to break guardrails and parapets a section at a
/// time: the .glb's file extras `railRuns` (EXPORTS.md, "Guardrails that
/// break"; WORLD_FORMAT.md for a world's tiles).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'build.dart';
import 'catalogue.dart';
import 'design.dart';
import 'mesh_tags.dart';
import 'street_objects.dart';
import 'near_grid.dart';
import 'rules.dart';
import 'solids.dart';
import 'tracks.dart';

/// What a hit does to a section: at [speed] metres a second into it
/// (across it, not along it) it goes to [state], from any before it.
const railStages = [('bent', 5.0), ('torn', 9.0), ('gone', 14.0)];
const parapetStages = [('broken', 12.0)];
const wallStages = [('shifted', 8.0), ('loose', 16.0)];
const fenceStages = [('broken', 4.0)];

/// How each state is made of the section's own triangles and the shared
/// pieces (EXPORTS.md says how to read it).
Map<String, Object?> _states(String kind) {
  Map<String, Object?> show(String piece, String at) => {
    'piece': railPieceNode(piece),
    'at': at,
  };
  Map<String, Object?> loose(String piece, [int count = 1]) => {
    'piece': railPieceNode(piece),
    'count': count,
  };
  final rubble = [
    loose('loose_concrete_0', 2),
    loose('loose_concrete_1', 3),
    loose('loose_concrete_2', 4),
  ];
  if (kind == 'parapet' || kind == 'viaduct') {
    return {
      'intact': {'solid': true},
      'broken': {
        'solid': false,
        'hide': ['section', if (kind == 'viaduct') 'lamps'],
        'show': [show('${kind}_broken', 'section')],
        'loose': rubble,
      },
    };
  }
  if (kind == 'concrete') {
    return {
      'intact': {'solid': true},
      'shifted': {
        'solid': true,
        'hide': ['section'],
        'show': [show('concrete_shifted', 'section')],
      },
      'loose': {
        'solid': false,
        'hide': ['section'],
        'show': [show('concrete_ends', 'section')],
        'loose': [loose('loose_wall')],
      },
    };
  }
  if (kind == 'fence') {
    return {
      'intact': {'solid': true},
      'broken': {
        'solid': false,
        'hide': ['beam', 'middlePosts'],
        'show': [
          show('fence_broken', 'section'),
          show('fence_post_stub', 'middlePosts'),
        ],
        'loose': [loose('loose_fence_rail', 2), loose('loose_fence_post')],
      },
    };
  }
  return {
    'intact': {'solid': true},
    'bent': {
      'solid': true,
      'hide': ['beam', 'middlePosts'],
      'show': [show('bent', 'section'), show('post_bent', 'middlePosts')],
    },
    'torn': {
      'solid': false,
      'hide': ['beam', 'middlePosts'],
      'show': [show('torn', 'section'), show('post_stub', 'middlePosts')],
      'loose': [loose('loose_rail'), loose('loose_post')],
      'parapet': 'broken',
    },
    'gone': {
      'solid': false,
      'hide': ['beam', 'posts'],
      'show': [show('post_stub', 'posts')],
      'loose': [loose('loose_rail', 2), loose('loose_post', 2)],
      'parapet': 'broken',
    },
  };
}

/// What stands on the ground in [d] that a car is stopped by, asked for
/// by where.
class _Standing {
  _Standing(this.d) {
    void add(String node, GroundBox box, double low, double high) {
      _names.add(node);
      _boxes.add(box);
      _heights.add((low, high));
    }

    // (What stands in lengths along a road: a box a length.)
    void along(
      String name,
      List<(double, double, double)> line,
      double thick,
      double high,
    ) {
      for (var k = 0; k + 1 < line.length; k++) {
        final (ax, ay, az) = line[k];
        final (bx, by, bz) = line[k + 1];
        final n = math.max(
          1,
          (math.max((bx - ax).abs(), (bz - az).abs())).ceil(),
        );
        for (var j = 0; j < n; j++) {
          (double, double) at(double f) =>
              (ax + (bx - ax) * f, az + (bz - az) * f);
          final (px, pz) = at(j / n);
          final (qx, qz) = at((j + 1) / n);
          final t = thick / 2;
          add(
            name,
            (
              math.min(px, qx) - t,
              math.min(pz, qz) - t,
              math.max(px, qx) + t,
              math.max(pz, qz) + t,
            ),
            math.min(ay, by),
            math.max(ay, by) + high,
          );
        }
      }
    }

    if (d.streets.isNotEmpty) {
      final net = streetNetOf(d);
      for (var i = 0; i < net.streets.length; i++) {
        final rails = railSections(d, net, i);
        for (final s in rails.expand((r) => r)) {
          along(
            s.id,
            [for (final (_, x, y, z, _) in s.points) (x, y, z)],
            railThickness,
            railHeight,
          );
        }
        for (final (a, b) in net.bridges(i)) {
          for (final p in parapetSections(d, net, i, a, b)) {
            if (p.rail != null) continue;
            along(
              'street_bridge_${net.streets[i].id}',
              _parapetLine(d, net, i, p),
              parapetWide(net.streets[i]),
              parapetHigh(net.streets[i]),
            );
          }
        }
      }
    }
    // (The rock face uphill of a mountain road.)
    if (hillLandOf(d) case final hills?) {
      final net = streetNetOf(d);
      for (final (k, r) in hills.runs.indexed) {
        if (!r.up) continue;
        for (final (n, span) in hillSpans(r).indexed) {
          along(
            hillNode(net, hills.runs, k, n),
            [for (final p in span) (p.x, p.y, p.z)],
            0.6,
            [for (final p in span) p.height].reduce(math.max),
          );
        }
      }
    }
    if (d.tracks.isNotEmpty) {
      for (final l in trackLinesOf(d)) {
        for (final s in trackSections(l).expand((r) => r.sections)) {
          along(s.id, s.line, s.style.thickness, s.style.height);
        }
      }
    }

    for (final o in d.objects) {
      final t = roomObjectType(o.type);
      if (t == null || objectSolids(t).isEmpty) continue;
      final (x, y, z, yaw) = objectPlacement(d, o);
      final c = math.cos(yaw), s = math.sin(yaw);
      var x0 = double.infinity, z0 = double.infinity;
      var x1 = -double.infinity, z1 = -double.infinity;
      for (final solid in objectSolids(t)) {
        for (final (px, pz) in solid.outline) {
          final wx = x + px * c + pz * s, wz = z - px * s + pz * c;
          x0 = math.min(x0, wx);
          x1 = math.max(x1, wx);
          z0 = math.min(z0, wz);
          z1 = math.max(z1, wz);
        }
      }
      final solids = objectSolids(t);
      add(
        'obj_${o.id}',
        (x0, z0, x1, z1),
        y + solids.map((s) => s.bottom).reduce(math.min),
        y + solids.map((s) => s.top).reduce(math.max),
      );
    }
    for (final b in d.buildings) {
      add(
        'building_${b.id}',
        buildingRect(d, b),
        double.negativeInfinity,
        double.infinity,
      );
    }
    for (final run in fenceLayout(d)) {
      for (final p in run.panels) {
        add(
          'obj_${p.id}',
          (
            math.min(p.a.$1, p.b.$1),
            math.min(p.a.$3, p.b.$3),
            math.max(p.a.$1, p.b.$1),
            math.max(p.a.$3, p.b.$3),
          ),
          math.min(p.a.$2, p.b.$2),
          math.max(p.a.$2, p.b.$2) + 2,
        );
      }
    }
    for (final run in liningLayout(d)) {
      for (final s in run.spans) {
        final deep = liningDepth(run.lining.kind.object);
        for (final (x, y, z) in s.line) {
          add(
            liningNode(s.id),
            (x - deep, z - deep, x + deep, z + deep),
            y - 1,
            y + 8,
          );
        }
      }
    }
    _grid = BoxGrid(_boxes);
  }
  final RoomDesign d;
  final _names = <String>[];
  final _boxes = <GroundBox>[];
  final _heights = <(double, double)>[];
  late final BoxGrid _grid;

  /// What holds any of [spots], in the way of a car going off at [foot]
  /// (what is well under it, or over the car, is not).
  Set<String> at(Iterable<(double, double)> spots, double foot) => {
    for (final (x, z) in spots)
      for (final k in _grid.at(x, z))
        if (_boxes[k] case (final x0, final z0, final x1, final z1)
            when x >= x0 &&
                x <= x1 &&
                z >= z0 &&
                z <= z1 &&
                _heights[k].$2 > foot + 0.15 &&
                _heights[k].$1 < foot + 2)
          _names[k],
  };
}

final _standing = Expando<_Standing>();

/// The rails and parapets among [parts] (an area's own, or a tile's of a
/// world, its middle at [at]) section by section, or null (none). With no
/// [parts]: every run of the whole area without its sections, from the
/// design by itself (a world's map).
Map<String, Object?>? railGameData(
  RoomDesign d,
  Iterable<RoomPart>? parts, {
  Vector3? at,
}) {
  final tags = {
    for (final p in parts ?? const <RoomPart>[])
      for (final q in [p, ...p.children])
        if (MeshTags.on(q.mesh) case final t?) q.name: t.ranges,
  };
  if (!d.outdoor || parts != null && tags.isEmpty) return null;
  // The triangles of mark [k] in [node] (of the map's: none looked for).
  (int, int)? marked(String node, int k) =>
      parts == null ? (0, 0) : tags[node]?[k];
  final net = streetNetOf(d);
  final dx = at?.x ?? 0, dz = at?.z ?? 0;
  List<double> place(double x, double y, double z) => [
    round4(x - dx),
    round4(y),
    round4(z - dz),
  ];
  List<int> range((int, int) r) => [r.$1, r.$2];
  final runs = <Map<String, Object?>>[];
  final kinds = <String>{};

  // Where a section stands and what is behind it: [points] along it, as
  // its street runs, on its [right]; [clear]: from how far out.
  Map<String, Object?> where(
    List<(double, double, double)> points,
    bool right,
    double out, [
    Set<String?> own = const {},
  ]) {
    if (parts == null) return const {};
    // (From its left end to its right as seen from the road, so its
    // front is +z along +x whichever side it is on.)
    final line = _bends(right ? points.reversed.toList() : points);
    final a = line.first, b = line.last;
    final ux = b.$1 - a.$1, uz = b.$3 - a.$3;
    final l = math.max(1e-6, math.sqrt(ux * ux + uz * uz));
    final fx = -uz / l, fz = ux / l;
    final behind = <(double, double)>[
      for (final f in const [0.0, 0.25, 0.5, 0.75, 1.0])
        for (var o = out + 0.4; o <= out + railClear; o += 0.6)
          (a.$1 + ux * f - fx * o, a.$3 + uz * f - fz * o),
    ];
    final foot = math.min(a.$2, b.$2);
    final blocks = (_standing[d] ??= _Standing(d)).at(behind, foot)
      ..removeAll(own);
    final hw = d.widthM / 2, hd = d.depthM / 2;
    var low = double.infinity, high = -double.infinity;
    for (final (x, z) in behind) {
      if (x.abs() > hw || z.abs() > hd) continue;
      final y = groundHeight(d, x, z);
      low = math.min(low, y);
      high = math.max(high, y);
    }
    // (Land standing over the road's edge: a cutting's side.)
    final bank = high > math.max(a.$2, b.$2) + 0.6;
    return {
      'from': place(a.$1, a.$2, a.$3),
      'to': place(b.$1, b.$2, b.$3),
      if (line.length > 2)
        'line': [for (final (x, y, z) in line) place(x, y, z)],
      'length': round4(l),
      'yaw': round4(math.atan2(-uz, ux) * 180 / math.pi),
      'front': [round4(fx), 0, round4(fz)],
      'open': blocks.isEmpty && !bank,
      if (blocks.isNotEmpty || bank) 'behind': [...blocks, if (bank) 'land'],
      'drop': low.isFinite ? round4(math.max(0, foot - low)) : 0,
    };
  }

  for (var i = 0; i < net.streets.length; i++) {
    final st = net.streets[i];
    final rails = railSections(d, net, i);
    final railNode = 'street_rails_${st.id}';
    final wallKind = st.viaduct == null ? 'parapet' : 'viaduct';
    // (The lamps set into a viaduct's barrier, their box and their faces.)
    List<Object?>? lampsOf(String concrete, int g) {
      final of = concrete.substring(0, concrete.length - '_concrete'.length);
      final out = [
        for (final n in ['${of}_lampboxes', '${of}_lamps', '${of}_lamps_off'])
          if (marked(n, g * MeshTags.parts) case final r?)
            {'node': n, 'triangles': range(r)},
      ];
      return out.isEmpty ? null : out;
    }

    // The parapets: behind a rail's section, or runs of their own.
    final behindRail = <String, Map<String, Object?>>{};
    final own = <List<(String, ParapetSection, int)>>[];
    for (final (bi, (a, b)) in net.bridges(i).indexed) {
      final node = 'street_bridge_${st.id}_${bi}_concrete';
      ParapetSection? before;
      for (final (g, p) in parapetSections(d, net, i, a, b).indexed) {
        if (p.rail case final rail?) {
          if (marked(node, g * MeshTags.parts) case final r?) {
            // (Two bridges' ends can share one rail's section.)
            final list =
                (behindRail[rail] ??= {'meshes': <Object?>[]})['meshes']!
                    as List<Object?>;
            list.add({
              'kind': wallKind,
              'node': node,
              'triangles': range(r),
              'lamps': ?lampsOf(node, g),
            });
          }
        } else {
          final on =
              before != null &&
              before.rail == null &&
              before.right == p.right &&
              (before.to - p.from).abs() < 1e-6;
          if (!on) own.add([]);
          own.last.add((node, p, g));
        }
        before = p;
      }
    }
    var group = 0;
    final count = {true: 0, false: 0};
    for (final run in rails) {
      final sections = <Map<String, Object?>>[];
      final right = run.first.right;
      final n = count[right]!;
      count[right] = n + 1;
      for (final s in run) {
        final k = group++ * MeshTags.parts;
        final beam = marked(railNode, k);
        if (beam == null) continue;
        final wall = behindRail[s.id];
        sections.add({
          'id': s.id,
          'index': s.index,
          ...where(
            [for (final (_, x, y, z, _) in s.points) (x, y, z)],
            right,
            wall == null ? 0 : 0.3 + parapetWide(st),
            {s.id, _beside(run, s.index, 1), _beside(run, s.index, -1)},
          ),
          'triangles': range(beam),
          'posts': [
            for (final (j, (at, x, y, z, ground)) in s.posts.indexed)
              if (marked(railNode, k + 1 + j) case final r?)
                {
                  // (Behind the beam, where its box stands.)
                  'at': () {
                    final (fx, fz) = _outAt(s, at);
                    return place(
                      x + fx * 0.15,
                      math.min(ground, y),
                      z + fz * 0.15,
                    );
                  }(),
                  'height': round4(y + 0.72 - math.min(ground, y)),
                  if (at > s.from + 0.01 && at < s.to - 0.01) 'middle': true,
                  'triangles': range(r),
                },
          ],
          'parapet': ?wall?['meshes'],
          'prev': _beside(run, s.index, right ? 1 : -1),
          'next': _beside(run, s.index, right ? -1 : 1),
        });
      }
      if (sections.isEmpty) continue;
      kinds.add('guardrail');
      runs.add({
        'id': '${st.id}_${right ? 'right' : 'left'}_$n',
        'kind': 'guardrail',
        'along': 'street',
        'street': st.id,
        'side': right ? 'right' : 'left',
        'node': railNode,
        'colour': '#B4BAC2',
        'solid': {'height': railHeight, 'thickness': railThickness},
        'count': run.length,
        'sections': sections,
      });
    }
    for (final (n, run) in own.indexed) {
      final sections = <Map<String, Object?>>[];
      final right = run.first.$2.right;
      final id = '${st.id}_parapet_${right ? 'right' : 'left'}_$n';
      for (final (k, (node, p, g)) in run.indexed) {
        final r = marked(node, g * MeshTags.parts);
        if (r == null) continue;
        String? beside(int j) => j < 0 || j >= run.length ? null : '${id}_$j';
        sections.add({
          'id': '${id}_$k',
          'index': k,
          ...where(_parapetLine(d, net, i, p), right, parapetWide(st), {
            'street_bridge_${st.id}',
          }),
          'node': node,
          'triangles': range(r),
          'lamps': ?lampsOf(node, g),
          'prev': beside(right ? k + 1 : k - 1),
          'next': beside(right ? k - 1 : k + 1),
        });
      }
      if (sections.isEmpty) continue;
      kinds.add(wallKind);
      runs.add({
        'id': id,
        'kind': wallKind,
        'along': 'street',
        'street': st.id,
        'side': right ? 'right' : 'left',
        'solid': {'height': parapetHigh(st), 'thickness': parapetWide(st)},
        'count': run.length,
        'sections': sections,
      });
    }
  }
  for (final l in d.tracks.isEmpty ? const <TrackLine>[] : trackLinesOf(d)) {
    final id = l.track.id;
    for (final (sections: all, :ring) in trackSections(l)) {
      final TrackSection(:style, :right) = all.first;
      if (!railKinds.contains(style.name)) continue;
      final node =
          'track_${id}_barriers_'
          '${style == TrackSide.concrete ? 'tex_np_concrete' : 'tex_worn'}';
      String? beside(int k) => ring
          ? all[(k + all.length) % all.length].id
          : k < 0 || k >= all.length
          ? null
          : all[k].id;
      final sections = <Map<String, Object?>>[];
      for (final s in all) {
        final k = s.group * MeshTags.parts;
        final body = marked(node, k);
        if (body == null) continue;
        final prev = beside(s.index + (right ? 1 : -1));
        final next = beside(s.index + (right ? -1 : 1));
        final a = s.line.first, b = s.line.last;
        sections.add({
          'id': s.id,
          'index': s.index,
          ...where(s.line, right, style.thickness / 2, {s.id, prev, next}),
          'triangles': range(body),
          if (style != TrackSide.concrete)
            'posts': [
              for (final (j, (i, f)) in s.posts.indexed)
                if (marked(node, k + 1 + j) case final r?)
                  () {
                    final p = trackBarrierFoot(l, i, right: right);
                    final q = trackBarrierFoot(l, i + 1, right: right);
                    double mix(double u, double v) => u + (v - u) * f;
                    final x = mix(p.$1, q.$1), z = mix(p.$3, q.$3);
                    double off((double, double, double) e) => math.sqrt(
                      math.pow(x - e.$1, 2) + math.pow(z - e.$3, 2),
                    );
                    final dx = q.$1 - p.$1, dz = q.$3 - p.$3;
                    final long = math.sqrt(dx * dx + dz * dz);
                    final o =
                        (style == TrackSide.fence ? 0.06 : 0.15) *
                        (right ? 1 : -1);
                    return {
                      'at': place(
                        x - dz / long * o,
                        mix(p.$2, q.$2),
                        z + dx / long * o,
                      ),
                      'height': style == TrackSide.fence ? 1.0 : 0.76,
                      if (math.min(off(a), off(b)) > 0.3) 'middle': true,
                      'triangles': range(r),
                    };
                  }(),
            ],
          'prev': prev,
          'next': next,
        });
      }
      if (sections.isEmpty) continue;
      kinds.add(style.name);
      final first = all.first.id;
      runs.add({
        'id': first.substring(0, first.lastIndexOf('_')),
        'kind': style.name,
        'along': 'track',
        'track': id,
        'side': right ? 'right' : 'left',
        'node': node,
        'colour': switch (style) {
          TrackSide.concrete => '#C4BEB2',
          TrackSide.fence => '#E6E0D2',
          _ => '#B4BAC2',
        },
        'solid': {
          'height': style.height,
          'thickness': style == TrackSide.guardrail
              ? railThickness
              : style.thickness,
        },
        if (ring) 'ring': true,
        'count': all.length,
        'sections': sections,
      });
    }
  }
  if (runs.isEmpty) return null;
  final behind = {
    for (final r in runs)
      for (final s in (r['sections']! as List).cast<Map>())
        for (final p in s['parapet'] as List? ?? const [])
          (p as Map)['kind'] as String,
  };
  return {
    'runs': [
      for (final r in runs)
        if (parts == null) {...r}..remove('sections') else r,
    ],
    'sectionLength': railSectionLength,
    'kinds': {
      for (final k in {...kinds, ...behind})
        k: {
          'stages': [
            for (final (state, speed) in switch (k) {
              'parapet' || 'viaduct' => parapetStages,
              'concrete' => wallStages,
              'fence' => fenceStages,
              _ => railStages,
            })
              {'state': state, 'speed': speed},
          ],
          'states': _states(k),
        },
    },
  };
}

/// Where parapet section [p] of street [i] stands, along its inner face.
List<(double, double, double)> _parapetLine(
  RoomDesign d,
  StreetNet net,
  int i,
  ParapetSection p,
) {
  final st = net.streets[i];
  final foot = st.walk > 0 ? math.max(st.kerb, 0.0) : 0.0;
  final m = math.max(1, (p.to - p.from).round());
  return [
    for (var j = 0; j <= m; j++)
      () {
        final s = p.from + (p.to - p.from) * j / m;
        final (l, r) = bridgeEdges(net, i, s);
        final o = p.right ? r - parapetWide(st) : parapetWide(st) - l;
        final (x, z, fx, fz) = net.frameAt(i, s);
        return (
          x - fz * o,
          streetSurfaceAt(d, net, i, s, o) + foot,
          z + fx * o,
        );
      }(),
  ];
}

/// The broken pieces' hidden nodes under [root], and what each is.
Map<String, Object?> railPieceList(RoomPart root) => {
  for (final p in root.children)
    if (p.name == 'rail_pieces')
      for (final c in p.children) c.name: c.extras,
};

/// [line] with only the points it bends at (by over a centimetre).
List<(double, double, double)> _bends(List<(double, double, double)> line) {
  if (line.length < 3) return line;
  final (ax, ay, az) = line.first;
  final (bx, by, bz) = line.last;
  final ux = bx - ax, uz = bz - az;
  final l2 = math.max(1e-9, ux * ux + uz * uz);
  var far = 0.01, at = -1;
  for (var k = 1; k + 1 < line.length; k++) {
    final (x, y, z) = line[k];
    final f = ((x - ax) * ux + (z - az) * uz) / l2;
    final ex = x - ax - ux * f, ey = y - ay - (by - ay) * f;
    final ez = z - az - uz * f;
    final off = math.sqrt(ex * ex + ey * ey + ez * ez);
    if (off > far) (far, at) = (off, k);
  }
  if (at < 0) return [line.first, line.last];
  return [
    ..._bends(line.sublist(0, at + 1)),
    ..._bends(line.sublist(at)).skip(1),
  ];
}

String? _beside(List<RailSection> run, int index, int by) =>
    index + by < 0 || index + by >= run.length ? null : run[index + by].id;

/// The way out from the road where section [s]'s post [at] metres along
/// its street stands (x, z).
(double, double) _outAt(RailSection s, double at) {
  var k = 0;
  while (k + 2 < s.points.length && s.points[k + 1].$1 < at) {
    k++;
  }
  final a = s.points[k], b = s.points[k + 1];
  final dx = b.$2 - a.$2, dz = b.$4 - a.$4;
  final l = math.max(1e-9, math.sqrt(dx * dx + dz * dz));
  final side = s.right ? 1.0 : -1.0;
  return (-dz / l * side, dx / l * side);
}
