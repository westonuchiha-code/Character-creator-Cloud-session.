/// Forks: where a road splits in two, or two run together into one, at a
/// small angle and at full speed. The second road ([RoomStreet.fork])
/// starts in the first one, edge on edge and the same way, and its own
/// pieces curve it away. As far as the two lie over each other they are
/// one road: the first one's surface, one kerb round both, its lines
/// carried on, a broken line across the mouth.
library;

import 'dart:math' as math;

import 'read.dart';

/// Whether a fork splits off the road it is on or runs into it (as that
/// road is laid).
enum ForkKind {
  split('Splits off it'),
  merge('Runs into it');

  const ForkKind(this.label);
  final String label;
}

/// A road's place on the road it forks from: that one's id, how far
/// along it ([at], metres) and to which side of the way it is laid it
/// parts. A [ForkKind.merge] is laid back from where the two are one.
class RoadFork {
  const RoadFork({
    required this.street,
    this.at = 10,
    this.right = true,
    this.kind = ForkKind.split,
  });
  final String street;
  final double at;
  final bool right;
  final ForkKind kind;

  RoadFork copyWith({
    String? street,
    double? at,
    bool? right,
    ForkKind? kind,
  }) => RoadFork(
    street: street ?? this.street,
    at: at ?? this.at,
    right: right ?? this.right,
    kind: kind ?? this.kind,
  );

  Map<String, Object?> toJson() => {
    'street': street,
    'at': at,
    'side': right ? 'right' : 'left',
    'kind': kind.name,
  };

  static RoadFork? fromJson(Object? j) {
    if (j is! Map || j['street'] is! String) return null;
    return RoadFork(
      street: j['street'] as String,
      at: math.max(0, numOf(j['at'])?.toDouble() ?? 10),
      right: j['side'] != 'left',
      kind: ForkKind.values.asNameMap()[j['kind']] ?? ForkKind.split,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RoadFork &&
      other.street == street &&
      other.at == at &&
      other.right == right &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(street, at, right, kind);
}

/// Where a fork lies over the road it is on: [len] metres of it, until
/// their edges have parted ([parts]: they do).
class ForkLead {
  ForkLead(this.host, this.way, this.right, this.on, {required this.parts});
  final int host;

  /// 1: it runs the way its road is laid; -1: against it.
  final double way;

  /// Which side of that road it parts to.
  final bool right;

  /// Every half metre of it: how far along that road, and how far to the
  /// right of its middle line.
  final List<(double, double)> on;
  final bool parts;
  static const step = 0.5, most = 160.0;

  double get len => (on.length - 1) * step;

  (double, double) at(double s) {
    final v = (s / step).clamp(0.0, on.length - 1.0);
    final k = math.min(v.floor(), on.length - 1);
    if (k == on.length - 1) return on.last;
    final (a, p) = on[k];
    final (b, q) = on[k + 1];
    return (a + (b - a) * (v - k), p + (q - p) * (v - k));
  }

  double hostS(double s) => at(s).$1;

  /// The stretch of its road it lies over (from, to along that).
  late final (double, double) over = (
    on.fold(double.infinity, (a, p) => math.min(a, p.$1)),
    on.fold(0.0, (a, p) => math.max(a, p.$1)),
  );
}
