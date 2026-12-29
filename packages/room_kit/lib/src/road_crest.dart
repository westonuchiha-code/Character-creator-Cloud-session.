/// Crests and jumps: a piece of road ([RoadPiece.crest]) with a hump in
/// it. A crest is round and a fast car goes light over it, or leaves the
/// ground; a jump has a kicker curving up to a lip and a long landing
/// falling away from it. Both are whole road all along: a slow car drives
/// over, a fast one flies. The hump lies on the piece's own climb, so one
/// on a piece that falls ([RoadPiece.rise] below 0) lands lower and flies
/// longer. What a game needs of them: road_data.dart's `crests`.
library;

import 'dart:math' as math;

enum CrestKind {
  crest('Crest'),
  jump('Jump');

  const CrestKind(this.label);
  final String label;
}

/// How a piece of road humps.
class RoadCrest {
  const RoadCrest({
    this.kind = CrestKind.crest,
    this.height = 1.5,
    this.back = false,
  });

  /// A jump [height] metres high.
  const RoadCrest.jump({double height = 3, bool back = false})
    : this(kind: CrestKind.jump, height: height, back: back);

  final CrestKind kind;

  /// How far its top is over the road's own climb (metres).
  final double height;

  /// A jump the other way: for traffic coming back along the road.
  final bool back;

  static const minHeight = 0.4, maxHeight = 6.0;

  /// The shortest piece with one (metres).
  static const minLength = 14.0;

  /// The share of a jump that is its kicker, and how round its lip is
  /// (metres): the lowest car's belly clears it, and one at 45 km/h
  /// already leaves it.
  static const kicker = 0.35, lipRound = 15.0;

  /// The most a hump [length] metres long may be: a jump leaves its lip at
  /// 22 degrees at the most, a crest is nowhere steeper than 14 nor
  /// sharper than a car's belly clears.
  static double maxHeightFor(CrestKind kind, double length) =>
      math.min(maxHeight, switch (kind) {
        CrestKind.jump => math.min(
          length * 0.07,
          // (Its landing no sharper over its top than its lip.)
          math.pow(0.47 * length, 2) / (6 * lipRound),
        ),
        CrestKind.crest => math.min(
          length * 0.08,
          length * length / (2 * math.pi * math.pi * lipRound),
        ),
      });

  /// How far over the road's own climb it is [x] metres into a piece
  /// [length] metres long.
  double at(double x, double length) {
    if (x <= 0 || x >= length) return 0;
    if (kind == CrestKind.crest) {
      final s = math.sin(math.pi * x / length);
      return height * s * s;
    }
    final v = back ? length - x : x;
    final (foot, h, slope) = _lip(length);
    if (v <= foot) return h * (v / foot) * (v / foot);
    final u = v - foot, round = slope * lipRound;
    if (u < round) return h + slope * u - u * u / (2 * lipRound);
    final t = (u - round) / (length - foot - round);
    return height * (1 - t * t * (3 - 2 * t));
  }

  /// A jump's kicker: how long, how high at its lip's start and how steep.
  (double, double, double) _lip(double length) {
    final foot = kicker * length;
    final a = 2 * lipRound / (foot * foot);
    final h = (math.sqrt(1 + 4 * a * height) - 1) / (2 * a);
    return (foot, h, 2 * h / foot);
  }

  /// Where a car leaves it, how far into a piece [length] metres long: a
  /// jump's lip, a crest's top.
  double lipOf(double length) => kind == CrestKind.crest
      ? length / 2
      : back
      ? length - _lip(length).$1
      : _lip(length).$1;

  RoadCrest copyWith({CrestKind? kind, double? height, bool? back}) =>
      RoadCrest(
        kind: kind ?? this.kind,
        height: height ?? this.height,
        back: back ?? this.back,
      );

  /// Its size kept to what a piece [length] metres long takes (null: too
  /// short for one).
  RoadCrest? fittedTo(double length) {
    if (length < minLength) return null;
    final most = math.max(minHeight, maxHeightFor(kind, length));
    return copyWith(
      height: height.clamp(minHeight, most),
      back: back && kind == CrestKind.jump,
    );
  }

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'height': height,
    if (back) 'back': true,
  };

  static RoadCrest? fromJson(Object? j) {
    if (j is! Map) return null;
    final h = j['height'];
    return RoadCrest(
      kind: CrestKind.values.asNameMap()[j['kind']] ?? CrestKind.crest,
      height: h is num ? h.toDouble() : 1.5,
      back: j['back'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RoadCrest &&
      other.kind == kind &&
      other.height == height &&
      other.back == back;

  @override
  int get hashCode => Object.hash(kind, height, back);
}
