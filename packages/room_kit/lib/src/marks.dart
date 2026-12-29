/// Marked spots: named points in a room or an outdoor area that a game
/// puts things at: where the player starts, the exits (to another room
/// or area), where people (NPCs) stand, where chests go, where a shop's
/// counter is, where a bed is and where a vehicle is parked. Only the
/// places and which way they face: what happens there is the game's.
library;

import 'dart:math' as math;

import 'design.dart';
import 'read.dart';

/// What a marked spot is for.
enum MarkKind {
  start('Start', 'Where the player starts (or arrives)'),
  exit('Exit', 'A way out: a door, a gap, a stair, the area\'s edge'),
  npc('Person', 'Where someone (an NPC) stands'),
  chest('Chest', 'Where a chest (or other pick-up) goes'),
  shop('Shop counter', 'Where a shop is served: the keeper faces this way'),
  bed('Bed', 'Where someone sleeps or rests: an inn bed, a camp, a bench'),
  vehicle('Parked vehicle', 'Where a vehicle is parked, nose this way');

  const MarkKind(this.label, this.help);
  final String label, help;

  static MarkKind? byName(Object? v) {
    for (final k in values) {
      if (k.name == v) return k;
    }
    return null;
  }
}

/// A marked spot: what it is for ([kind]), where it is (room-space
/// metres, the room's middle 0, 0), the way it faces ([facing]: degrees
/// about y, 0 faces +z, in steps of 45), and for an exit the room or
/// area it leads to ([to]: its name; empty: not set). Its name is
/// `<kind>_<n>`, numbered within its kind in the order they were made.
class RoomMark {
  const RoomMark(this.kind, this.x, this.z, {this.facing = 0, this.to = ''});
  final MarkKind kind;
  final double x, z;
  final int facing;
  final String to;

  /// The most of each kind in one room.
  static const maxEach = 16;

  RoomMark copyWith({double? x, double? z, int? facing, String? to}) =>
      RoomMark(
        kind,
        x ?? this.x,
        z ?? this.z,
        facing: facing ?? this.facing,
        to: to ?? this.to,
      );

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'x': x,
    'z': z,
    'facing': facing,
    if (kind == MarkKind.exit && to.isNotEmpty) 'to': to,
  };

  static RoomMark? fromJson(Object? j) {
    if (j is! Map) return null;
    final k = MarkKind.byName(j['kind']);
    final x = numOf(j['x']), z = numOf(j['z']), f = numOf(j['facing']);
    final to = j['to'];
    if (k == null || x == null || z == null) return null;
    return RoomMark(
      k,
      x.toDouble(),
      z.toDouble(),
      facing: f != null ? _snap(f.round()) : 0,
      to: k == MarkKind.exit && to is String ? to.trim() : '',
    );
  }

  /// [deg] in 0..315, in steps of 45.
  static int _snap(int deg) => ((deg / 45).round() * 45) % 360;

  @override
  bool operator ==(Object other) =>
      other is RoomMark &&
      other.kind == kind &&
      other.x == x &&
      other.z == z &&
      other.facing == facing &&
      other.to == to;

  @override
  int get hashCode => Object.hash(kind, x, z, facing, to);
}

/// Each of [marks]' names (`start_0`, `exit_1`, ...), in order.
List<String> markNames(List<RoomMark> marks) {
  final count = <MarkKind, int>{};
  return [
    for (final m in marks)
      '${m.kind.name}_${(count[m.kind] = (count[m.kind] ?? -1) + 1)}',
  ];
}

/// [marks] with none over a bottomless pit of [d] that no deck covers:
/// moved to the nearest floor's middle; the same list when none is.
List<RoomMark> marksOffPits(RoomDesign d, List<RoomMark> marks) {
  if (!d.pits.any((p) => p.bottomless)) return marks;
  (int, int) cell(RoomMark m) => (
    ((m.x + d.widthM / 2) / RoomDesign.cell).floor(),
    ((m.z + d.depthM / 2) / RoomDesign.cell).floor(),
  );
  bool over((int, int) c) =>
      (d.pitAt(c.$1, c.$2)?.bottomless ?? false) &&
      d.deckAt(c.$1, c.$2) == null;
  if (!marks.any((m) => over(cell(m)))) return marks;
  return [
    for (final m in marks)
      if (!over(cell(m)))
        m
      else
        () {
          (double, double)? best;
          var bestD = double.infinity;
          for (var x = 0; x < d.width; x++) {
            for (var z = 0; z < d.depth; z++) {
              if (!d.isGround(x, z)) continue;
              final (px, pz) = d.cellCentre(x, z);
              final e = (px - m.x) * (px - m.x) + (pz - m.z) * (pz - m.z);
              if (e < bestD) (best, bestD) = ((px, pz), e);
            }
          }
          return best == null ? m : m.copyWith(x: best.$1, z: best.$2);
        }(),
  ];
}

/// Where [m] stands in [d]: x, the height it stands at (on a deck where
/// one covers it, on a pit's floor in one, else the ground), z.
(double, double, double) markAt(RoomDesign d, RoomMark m) {
  final cx = ((m.x + d.widthM / 2) / RoomDesign.cell).floor();
  final cz = ((m.z + d.depthM / 2) / RoomDesign.cell).floor();
  final deck = d.deckAt(cx, cz);
  if (deck != null) return (m.x, deck.height, m.z);
  // (In a pit: on its floor.)
  final pit = d.pits.isEmpty ? null : d.pitAt(cx, cz);
  if (pit != null) return (m.x, -pit.built, m.z);
  return (m.x, groundHeight(d, m.x, m.z), m.z);
}

/// [marks] kept inside [d] (a quarter metre from its edges, on to the
/// centimetre), facings in steps of 45, at most [RoomMark.maxEach]
/// (more in a big area: [RoomDesign.limits]) of each kind (the first ones kept); the same list when nothing changes.
List<RoomMark> fitMarks(RoomDesign d, List<RoomMark> marks) {
  final w = math.max(0.0, d.widthM / 2 - 0.25);
  final dp = math.max(0.0, d.depthM / 2 - 0.25);
  double cm(double v) => (v * 100).round() / 100;
  final most = d.limits.marksEach;
  final count = <MarkKind, int>{};
  final out = <RoomMark>[];
  var same = true;
  for (final m in marks) {
    final n = count[m.kind] = (count[m.kind] ?? 0) + 1;
    if (n > most) {
      same = false;
      continue;
    }
    final f = m.copyWith(
      x: cm(m.x.clamp(-w, w)),
      z: cm(m.z.clamp(-dp, dp)),
      facing: RoomMark._snap(m.facing),
      to: m.kind == MarkKind.exit ? m.to.trim() : '',
    );
    if (f != m) same = false;
    out.add(f);
  }
  return same ? marks : out;
}
