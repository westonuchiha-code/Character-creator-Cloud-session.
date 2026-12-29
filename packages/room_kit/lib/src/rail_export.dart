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

/// What a hit does to a section: at [speed] metres a second into it
/// (across it, not along it) it goes to [state], from any before it.
const railStages = [('bent', 5.0), ('torn', 9.0), ('gone', 14.0)];
const parapetStages = [('broken', 12.0)];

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
  if (kind == 'parapet') {
    return {
      'intact': {'solid': true},
      'broken': {
        'solid': false,
        'hide': ['section'],
        'show': [show('parapet_broken', 'section')],
        'loose': rubble,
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
    void add(String node, GroundBox box) {
      _names.add(node);
      _boxes.add(box);
    }

    for (final o in d.objects) {
      final t = roomObjectType(o.type);
      if (t == null || objectSolids(t).isEmpty) continue;
      final (x, _, z, yaw) = objectPlacement(d, o);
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
      add('obj_${o.id}', (x0, z0, x1, z1));
    }
    for (final b in d.buildings) {
      add('building_${b.id}', buildingRect(d, b));
    }
    for (final run in fenceLayout(d)) {
      for (final p in run.panels) {
        add('obj_${p.id}', (
          math.min(p.a.$1, p.b.$1),
          math.min(p.a.$3, p.b.$3),
          math.max(p.a.$1, p.b.$1),
          math.max(p.a.$3, p.b.$3),
        ));
      }
    }
    for (final run in liningLayout(d)) {
      for (final s in run.spans) {
        final deep = liningDepth(run.lining.kind.object);
        for (final (x, _, z) in s.line) {
          add(liningNode(s.id), (x - deep, z - deep, x + deep, z + deep));
        }
      }
    }
    _grid = BoxGrid(_boxes);
  }
  final RoomDesign d;
  final _names = <String>[];
  final _boxes = <GroundBox>[];
  late final BoxGrid _grid;

  /// The nodes whose boxes hold any of [spots].
  Set<String> at(Iterable<(double, double)> spots) => {
    for (final (x, z) in spots)
      for (final k in _grid.at(x, z))
        if (_boxes[k] case (final x0, final z0, final x1, final z1)
            when x >= x0 && x <= x1 && z >= z0 && z <= z1)
          _names[k],
  };
}

final _standing = Expando<_Standing>();

/// The rails and parapets among [parts] (an area's own, or a tile's of a
/// world, its middle at [at]) section by section, or null (none).
Map<String, Object?>? railGameData(
  RoomDesign d,
  Iterable<RoomPart> parts, {
  Vector3? at,
}) {
  final tags = {
    for (final p in parts)
      if (MeshTags.on(p.mesh) case final t?) p.name: t.ranges,
  };
  if (tags.isEmpty || !d.outdoor) return null;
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
    double out,
  ) {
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
    final blocks = (_standing[d] ??= _Standing(d)).at(behind);
    final foot = math.min(a.$2, b.$2);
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
    // The parapets: behind a rail's section, or runs of their own.
    final behindRail = <String, Map<String, Object?>>{};
    final own = <List<(String, ParapetSection, int)>>[];
    for (final (bi, (a, b)) in net.bridges(i).indexed) {
      final node = 'street_bridge_${st.id}_${bi}_concrete';
      ParapetSection? before;
      for (final (g, p) in parapetSections(d, net, i, a, b, rails).indexed) {
        if (p.rail case final rail?) {
          if (tags[node]?[g * MeshTags.parts] case final r?) {
            // (Two bridges' ends can share one rail's section.)
            final list =
                (behindRail[rail] ??= {'meshes': <Object?>[]})['meshes']!
                    as List<Object?>;
            list.add({'node': node, 'triangles': range(r)});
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
        final mine = tags[railNode];
        final beam = mine?[k];
        if (beam == null) continue;
        final wall = behindRail[s.id];
        sections.add({
          'id': s.id,
          'index': s.index,
          ...where(
            [for (final (_, x, y, z, _) in s.points) (x, y, z)],
            right,
            wall == null ? 0 : 0.3 + bridgeParapetWidth,
          ),
          'triangles': range(beam),
          'posts': [
            for (final (j, (at, x, y, z, ground)) in s.posts.indexed)
              if (mine![k + 1 + j] case final r?)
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
      final foot = st.walk > 0 ? math.max(st.kerb, 0.0) : 0.0;
      for (final (k, (node, p, g)) in run.indexed) {
        final r = tags[node]?[g * MeshTags.parts];
        if (r == null) continue;
        String? beside(int j) => j < 0 || j >= run.length ? null : '${id}_$j';
        final m = math.max(1, (p.to - p.from).round());
        sections.add({
          'id': '${id}_$k',
          'index': k,
          ...where(
            [
              for (var j = 0; j <= m; j++)
                () {
                  final s = p.from + (p.to - p.from) * j / m;
                  final (l, rr) = bridgeEdges(net, i, s);
                  final o = right
                      ? rr - bridgeParapetWidth
                      : bridgeParapetWidth - l;
                  final (x, z, fx, fz) = net.frameAt(i, s);
                  return (
                    x - fz * o,
                    streetSurfaceAt(d, net, i, s) + foot,
                    z + fx * o,
                  );
                }(),
            ],
            right,
            bridgeParapetWidth,
          ),
          'node': node,
          'triangles': range(r),
          'prev': beside(right ? k + 1 : k - 1),
          'next': beside(right ? k - 1 : k + 1),
        });
      }
      if (sections.isEmpty) continue;
      kinds.add('parapet');
      runs.add({
        'id': id,
        'kind': 'parapet',
        'along': 'street',
        'street': st.id,
        'side': right ? 'right' : 'left',
        'solid': {'height': bridgeParapet, 'thickness': bridgeParapetWidth},
        'count': run.length,
        'sections': sections,
      });
    }
  }
  if (runs.isEmpty) return null;
  final behind = runs.any(
    (r) => (r['sections']! as List).any((s) => (s as Map)['parapet'] != null),
  );
  return {
    'runs': runs,
    'sectionLength': railSectionLength,
    'kinds': {
      for (final k in [...kinds, if (behind) 'parapet'].toSet())
        k: {
          'stages': [
            for (final (state, speed)
                in k == 'parapet' ? parapetStages : railStages)
              {'state': state, 'speed': speed},
          ],
          'states': _states(k),
        },
    },
  };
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
