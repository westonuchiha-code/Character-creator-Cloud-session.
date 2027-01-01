/// What stands on an area's arenas (arena.dart) and what a game needs of
/// them: [arenaThings] lays out the ring walls' pieces and the gates (the
/// model builds them, arena_build.dart), [arenaGameData] is what the .glb
/// and a world's map file say (EXPORTS.md, "Arenas"): the edge, the limit
/// behind the bank, the walls as lines, the gates, start places facing
/// in, respawn places, the middle, and what gives way when hit.
library;

import 'dart:math' as math;

import 'catalogue.dart';
import 'design.dart';
import 'rules.dart';
import 'skid_grounds.dart';
import 'street_objects.dart' show arenaArchType, fencePanelType, gateLength;

/// What a thing of an arena is part of.
enum ArenaPart { wall, arch, shut }

/// One thing standing on an arena: its node's id (`obj_<id>`), the object
/// it is, where (room space, its foot on the ground), its turn (radians
/// about +y), how long it is along the wall, and which wall run or gate
/// it belongs to.
class ArenaThing {
  const ArenaThing({
    required this.id,
    required this.part,
    required this.type,
    required this.x,
    required this.y,
    required this.z,
    required this.turn,
    required this.length,
    required this.index,
    this.colourway,
  });
  final String id;
  final ArenaPart part;
  final RoomObjectType type;
  final double x, y, z, turn, length;
  final int index;
  final String? colourway;

  String get node => 'obj_$id';
}

/// The way [t] runs along its wall or across its gate (a unit).
(double, double) arenaAlong(ArenaThing t) {
  final turn = t.type.id == ArenaWall.containers.object
      ? t.turn - math.pi / 2
      : t.turn;
  return (math.cos(turn), -math.sin(turn));
}

final _things = Expando<List<(ArenaShape, List<ArenaThing>)>>();

/// What stands on each of [d]'s arenas (made once a design).
List<(ArenaShape, List<ArenaThing>)> arenaThings(RoomDesign d) =>
    _things[d.land] ??= [for (final s in arenaShapesOf(d)) (s, _layout(d, s))];

List<ArenaThing> _layout(RoomDesign d, ArenaShape s) {
  final a = s.arena;
  final out = <ArenaThing>[];
  final hw = d.widthM / 2, hd = d.depthM / 2;
  bool inside(double x, double z) => x.abs() <= hw && z.abs() <= hd;
  var n = 0;
  final wall = a.wall == ArenaWall.none ? null : roomObjectType(a.wall.object);
  if (wall != null) {
    for (final (i, run) in s.wallRuns.indexed) {
      for (final p in run) {
        n++;
        if (!inside(p.x, p.z)) continue;
        // (On the lowest ground along it: no end hangs in the air.)
        final h = a.wall.length * 0.42;
        final y = [
          for (final o in [-h, 0.0, h])
            groundHeight(d, p.x + p.dx * o, p.z + p.dz * o),
        ].reduce(math.min);
        out.add(
          ArenaThing(
            id: '${a.id}_wall_$n',
            part: ArenaPart.wall,
            type: wall,
            x: p.x,
            y: y,
            z: p.z,
            turn: math.atan2(-p.dz, p.dx) + (a.wall.turned ? math.pi / 2 : 0),
            length: a.wall.length,
            index: i,
            colourway: a.wallColourway,
          ),
        );
      }
    }
  }
  if (a.gate == ArenaGate.open) return out;
  final arch = arenaArchType(a.gateWidth);
  for (final (i, g) in s.gates.indexed) {
    final e = g.edge;
    final x = e.x + e.nx * s.wallOut, z = e.z + e.nz * s.wallOut;
    if (!inside(x, z)) continue;
    final turn = math.atan2(e.nx, e.nz);
    out.add(
      ArenaThing(
        id: '${a.id}_arch_${i + 1}',
        part: ArenaPart.arch,
        type: arch,
        x: x,
        y: groundHeight(d, x, z),
        z: z,
        turn: turn,
        length: a.gateWidth,
        index: i,
        colourway: a.gateColourway,
      ),
    );
    if (a.gate != ArenaGate.shut) continue;
    // (Wire gates across it, as many as fit, and the rest of the way
    // closed with wire at both sides.)
    final leaves = math.max(1, (g.width / gateLength).floor());
    final rest = (g.width - leaves * gateLength) / 2;
    final panels = [
      if (rest > 0.4) ('fcChain', -g.width / 2 + rest / 2, rest),
      for (var k = 0; k < leaves; k++)
        ('fcChainGate', (k - (leaves - 1) / 2) * gateLength, gateLength),
      if (rest > 0.4) ('fcChain', g.width / 2 - rest / 2, rest),
    ];
    for (final (k, (id, o, length)) in panels.indexed) {
      final px = x + e.nz * o, pz = z - e.nx * o;
      out.add(
        ArenaThing(
          id: '${a.id}_shut_${i + 1}_${k + 1}',
          part: ArenaPart.shut,
          type: fencePanelType(
            id,
            length,
            // (Each post once.)
            left: id == 'fcChainGate' || k == 0,
            right: id == 'fcChainGate' || k == panels.length - 1,
          ),
          x: px,
          y: groundHeight(d, px, pz),
          z: pz,
          turn: turn,
          length: length,
          index: i,
        ),
      );
    }
  }
  return out;
}

/// What of [d]'s arenas gives way when run into, for the .glb's
/// `extras.breakables` (each `node`, `object`, `arena` and its
/// [BreakTag]).
List<Map<String, Object?>> arenaBreakables(RoomDesign d) => [
  for (final (s, things) in arenaThings(d))
    for (final t in things)
      if (t.type.tags.breaks case final b?)
        {
          'node': t.node,
          'object': t.type.id,
          'arena': s.arena.id,
          ...b.toJson(),
        },
];

/// A place for a car: where, and the way it faces.
typedef ArenaPlace = ({double x, double y, double z, double fx, double fz});

/// A kei-size car with room round it (metres from its middle).
const _carRoom = 2.0;

/// Whether a car has room at ([x], [z]) on arena [s] of [d]'s floor:
/// clear of its wall, its middle, water, and what stands there.
bool arenaClear(
  RoomDesign d,
  ArenaShape s,
  double x,
  double z, {
  double room = _carRoom,
}) {
  final a = s.arena;
  final wall = a.wallAtFoot ? a.wall.thickness : 0.0;
  if (s.outside(x, z) > -room - wall) return false;
  double apart(double px, double pz) =>
      math.sqrt((px - x) * (px - x) + (pz - z) * (pz - z));
  if (a.middle != ArenaMiddle.none &&
      apart(s.cx, s.cz) < a.middleSize * 0.6 + room) {
    return false;
  }
  if (waterEdge(d, x, z).$1 < room) return false;
  for (final (px, pz, r) in _standing(d, s)) {
    if (apart(px, pz) < room + r) return false;
  }
  return true;
}

final _stand = Expando<Map<ArenaShape, List<(double, double, double)>>>();

/// What of [d] stands on arena [s]'s floor: where, and how far round (made
/// once a design).
List<(double, double, double)> _standing(RoomDesign d, ArenaShape s) =>
    (_stand[d] ??= Map.identity())[s] ??= [
      for (final o in d.objects)
        if (o.on == null && o.level == 0)
          if (roomObjectType(o.type) case final t?
              when !t.cover && t.mount == RoomMount.floor)
            if (objectPlacement(d, o) case (final x, _, final z, _)
                when s.near(x, z, 20))
              (x, z, math.max(t.w, t.d) * RoomDesign.cell / 2),
    ];

/// [n] places evenly round arena [s]'s floor, [inset] metres in from its
/// edge, each facing its middle and [apart] metres or more from the
/// others; one that is not clear moves in, or along, to where it is.
List<ArenaPlace> _round(
  RoomDesign d,
  ArenaShape s,
  int n, {
  required double inset,
  required double apart,
}) {
  final out = <ArenaPlace>[];
  for (var k = 0; k < n; k++) {
    final s0 = s.around * (k + 0.5) / n;
    ArenaPlace? found;
    // (Along either way, up to half way to the next, then farther in.)
    for (var deep = 0; deep < 6 && found == null; deep++) {
      for (var j = 0; j < 13 && found == null; j++) {
        final along = (j.isEven ? 1 : -1) * ((j + 1) ~/ 2) / 6 * 0.5;
        final e = s.edgeAt(s0 + along * s.around / n);
        final o = inset + deep * 2;
        final x = e.x - e.nx * o, z = e.z - e.nz * o;
        if (!arenaClear(d, s, x, z)) continue;
        if (out.any(
          (p) => (p.x - x) * (p.x - x) + (p.z - z) * (p.z - z) < apart * apart,
        )) {
          continue;
        }
        var fx = s.cx - x, fz = s.cz - z;
        final l = math.sqrt(fx * fx + fz * fz);
        if (l < 0.5) continue;
        fx /= l;
        fz /= l;
        found = (x: x, y: groundHeight(d, x, z), z: z, fx: fx, fz: fz);
      }
    }
    if (found != null) out.add(found);
  }
  return out;
}

/// Arena [s] of [d]'s start places (as many of [RoomArena.starts] as
/// there is room for), round its floor and facing its middle.
List<ArenaPlace> arenaStarts(RoomDesign d, ArenaShape s) =>
    _round(d, s, s.arena.starts, inset: 4.5, apart: 3);

/// Arena [s] of [d]'s respawn places: every 12 m or so round its floor.
List<ArenaPlace> arenaRespawns(RoomDesign d, ArenaShape s) =>
    _round(d, s, math.max(4, (s.around / 12).round()), inset: 6.5, apart: 4);

List<double> _p3(double x, double y, double z) => [
  round4(x),
  round4(y),
  round4(z),
];

double _yaw(double x, double z) =>
    round4((math.atan2(x, z) * 180 / math.pi + 360) % 360);

/// What a game needs to know of [d]'s arenas (the .glb's
/// `extras.arenas[]`, a world map file's `arenas`; EXPORTS.md, "Arenas"),
/// said as a race track's data is (tracks.dart's [trackGameData]). Metres
/// in the area's space.
List<Map<String, Object?>> arenaGameData(RoomDesign d) => [
  for (final (s, things) in arenaThings(d)) _gameData(d, s, things),
];

Map<String, Object?> _gameData(
  RoomDesign d,
  ArenaShape s,
  List<ArenaThing> things,
) {
  final a = s.arena;
  List<double> on(double x, double z) => _p3(x, groundHeight(d, x, z), z);
  List<List<double>> ring(double out) => [
    for (var i = 0; i < s.edge.length; i += 2)
      on(s.edge[i].x + s.edge[i].nx * out, s.edge[i].z + s.edge[i].nz * out),
  ];
  Map<String, Object?> place(ArenaPlace p) => {
    'position': _p3(p.x, p.y, p.z),
    'forward': [round4(p.fx), 0, round4(p.fz)],
    'yaw': _yaw(p.fx, p.fz),
  };
  List<String> nodes(ArenaPart part, int i) => [
    for (final t in things)
      if (t.part == part && t.index == i) t.node,
  ];
  return {
    'id': a.id,
    'outline': a.outline.name,
    'closed': true,
    'centre': on(s.cx, s.cz),
    'around': round4(s.around),
    'level': round4(a.level),
    'surface': a.floor,
    'skidSet': roomGroundSkidSet(d, a.floor),
    'bankSurface': a.side,
    'bankSkidSet': roomGroundSkidSet(d, a.side),
    // (Lines round it, anticlockwise from above or not as the wall: the
    // floor's edge, the bank's top, and the limit: past it a car is out.)
    'edge': ring(0),
    'crest': ring(a.bankWidth),
    'limit': ring(s.rim),
    'bank': {
      'height': round4(a.bank),
      'width': round4(a.bankWidth),
      'steepest': round4(s.steepest),
    },
    // (The flat top behind the bank, a road of its own ground where it has
    // one: the line down its middle.)
    'rim': {
      'road': a.rim.isNotEmpty,
      'surface': a.rim.isEmpty ? a.side : a.rim,
      'skidSet': roomGroundSkidSet(d, a.rim.isEmpty ? a.side : a.rim),
      'width': round4(a.crest),
      'line': ring(a.bankWidth + a.crest / 2),
    },
    // (Where the rim is open: dropped in off it, or driven out over it.)
    'drops': [
      for (final (i, e) in s.drops.indexed)
        () {
          final x = e.x + e.nx * a.bankWidth, z = e.z + e.nz * a.bankWidth;
          final h = a.dropWidth / 2;
          return {
            'index': i,
            'centre': on(x, z),
            'left': on(x - e.nz * h, z + e.nx * h),
            'right': on(x + e.nz * h, z - e.nx * h),
            'forward': [round4(-e.nx), 0, round4(-e.nz)],
            'yaw': _yaw(-e.nx, -e.nz),
            'width': round4(a.dropWidth),
            'height': round4(a.bank * (1 - a.dropLow)),
          };
        }(),
    ],
    'walls': [
      if (a.wall != ArenaWall.none)
        for (final (i, run) in s.wallRuns.indexed)
          {
            'style': a.wall.name,
            'solid': true,
            'breaks': roomObjectType(a.wall.object)?.tags.breaks != null,
            'height': a.wall.height,
            'thickness': a.wall.thickness,
            'closed': s.gates.isEmpty && s.drops.isEmpty,
            'points': [
              for (final p in run)
                on(p.x - p.dx * p.length / 2, p.z - p.dz * p.length / 2),
              on(
                run.last.x + run.last.dx * run.last.length / 2,
                run.last.z + run.last.dz * run.last.length / 2,
              ),
            ],
            'nodes': nodes(ArenaPart.wall, i),
          },
    ],
    'gates': [
      for (final (i, g) in s.gates.indexed)
        () {
          final e = g.edge;
          final x = e.x + e.nx * s.wallOut, z = e.z + e.nz * s.wallOut;
          final h = g.width / 2;
          // (Seen driving in: left and right.)
          return {
            'index': i,
            'centre': on(x, z),
            'left': on(x - e.nz * h, z + e.nx * h),
            'right': on(x + e.nz * h, z - e.nx * h),
            'forward': [round4(-e.nx), 0, round4(-e.nz)],
            'yaw': _yaw(-e.nx, -e.nz),
            'width': round4(g.width),
            // (Where the way in begins, outside, and where it ends.)
            'outside': on(e.x + e.nx * g.reach, e.z + e.nz * g.reach),
            'inside': on(e.x - e.nx * 2, e.z - e.nz * 2),
            if (nodes(ArenaPart.arch, i) case final n when n.isNotEmpty)
              'arch': n.first,
            if (nodes(ArenaPart.shut, i) case final n when n.isNotEmpty)
              'shut': n,
          };
        }(),
    ],
    'middle': {
      'kind': a.middle.name,
      if (a.middle != ArenaMiddle.none) ...{
        'radius': round4(a.middleSize / 2),
        'height': round4(
          a.middle == ArenaMiddle.crater ? -a.middleHeight : a.middleHeight,
        ),
      },
    },
    'starts': [
      for (final (i, p) in arenaStarts(d, s).indexed) {'slot': i, ...place(p)},
    ],
    'respawns': [
      for (final (i, p) in arenaRespawns(d, s).indexed)
        {'index': i, ...place(p)},
    ],
    'breakables': [
      for (final t in things)
        if (t.type.tags.breaks != null) t.node,
    ],
  };
}
