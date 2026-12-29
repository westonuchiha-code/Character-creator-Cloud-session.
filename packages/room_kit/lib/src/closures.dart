// Closed-off roads (master list 10j5, step 3; owner, 2026-12-22: "make
// these roads more fun like ramps and closed off sections that you can
// break through"): a street closed across its whole road at a spot
// along it by something a car smashes through: road-works barriers and
// cones, a builder's hoarding, a chain-link fence (with or without its
// gate) or stacked crates. Each piece across it is a catalogue object of
// its own (stunt_props.dart, fence_props.dart) in its damage states,
// whole and as chunks, as the fences are; closure_build.dart builds
// them, road_stunts.dart says what a game needs (`closures`).
library;

import 'dart:math' as math;

import 'design.dart';
import 'street_objects.dart' show chainLength, gateLength, hoardingLength;
import 'read.dart';

/// The most closed roads an area has.
const maxClosures = 32;

/// What closes a road off.
enum ClosureKind {
  roadworks('Road works'),
  hoarding('Builder\'s hoarding'),
  chainLink('Chain-link fence'),
  crates('Stacked crates');

  const ClosureKind(this.label);
  final String label;

  static ClosureKind byName(Object? n) => ClosureKind.values.firstWhere(
    (k) => k.name == n,
    orElse: () => ClosureKind.roadworks,
  );
}

/// A street closed off at [at] (0 its start, 1 its end) along it.
class RoomClosure {
  const RoomClosure({
    required this.id,
    required this.street,
    this.kind = ClosureKind.roadworks,
    this.at = 0.5,
    this.gate = false,
    this.colourway,
  });
  final String id, street;
  final ClosureKind kind;
  final double at;

  /// A chain-link closure's gate in its middle (wide enough for a car).
  final bool gate;

  /// Its pieces' colourway (null: their own look).
  final String? colourway;

  RoomClosure copyWith({
    String? id,
    String? street,
    ClosureKind? kind,
    double? at,
    bool? gate,
    String? Function()? colourway,
  }) => RoomClosure(
    id: id ?? this.id,
    street: street ?? this.street,
    kind: kind ?? this.kind,
    at: at ?? this.at,
    gate: gate ?? this.gate,
    colourway: colourway == null ? this.colourway : colourway(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'street': street,
    'kind': kind.name,
    'at': round4(at),
    if (gate) 'gate': true,
    'colourway': ?colourway,
  };

  static RoomClosure? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'], street = j['street'];
    if (id is! String || id.isEmpty || street is! String) return null;
    return RoomClosure(
      id: id,
      street: street,
      kind: ClosureKind.byName(j['kind']),
      at: (numOf(j['at'])?.toDouble() ?? 0.5).clamp(0.0, 1.0),
      gate: j['gate'] == true,
      colourway: j['colourway'] is String ? j['colourway'] as String : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RoomClosure &&
      other.id == id &&
      other.street == street &&
      other.kind == kind &&
      other.at == at &&
      other.gate == gate &&
      other.colourway == colourway;

  @override
  int get hashCode => Object.hash(id, street, kind, at, gate, colourway);
}

/// One thing standing across a closed road: its catalogue object, its
/// node's id (`obj_<id>`), where its middle stands (x, y, z), its turn
/// about +Y (radians: its own +x across the road, its front along it),
/// and, for a panel, its length and whose posts it has.
class ClosurePiece {
  const ClosurePiece({
    required this.id,
    required this.object,
    required this.x,
    required this.y,
    required this.z,
    required this.turn,
    this.length = 0,
    this.left = true,
    this.right = true,
    this.lean = 0,
  });
  final String id, object;
  final double x, y, z, turn, length;

  /// How far it leans with a banked road (degrees; more than 0: the
  /// road's right side is the lower).
  final double lean;
  final bool left, right;
}

/// A closure laid out: its street's index and the station along it, the
/// road's middle and way there, its width across, and its pieces.
class ClosureLayout {
  const ClosureLayout(
    this.closure,
    this.street,
    this.s,
    this.at,
    this.way,
    this.left,
    this.right,
    this.pieces,
  );
  final RoomClosure closure;
  final int street;
  final double s;
  final (double, double, double) at;
  final (double, double) way;

  /// The road's edges either side of its middle line there (metres).
  final double left, right;
  final List<ClosurePiece> pieces;
}

/// [d]'s closures laid out (those on a street it has).
List<ClosureLayout> closureLayout(RoomDesign d) {
  if (!d.outdoor || d.closures.isEmpty || d.streets.isEmpty) return const [];
  final net = streetNetOf(d);
  final hw = d.widthM / 2, hd = d.depthM / 2;
  final out = <ClosureLayout>[];
  for (final c in d.closures) {
    final i = net.streets.indexWhere((s) => s.id == c.street);
    if (i < 0) continue;
    final len = net.length(i);
    final s = (c.at * len).clamp(0.0, len);
    final (x, z, fx, fz) = net.frameAt(i, s);
    final sc = net.sectionAt(i, s);
    // (A little past each edge of its road: no gap at the kerb.)
    final l = sc.left + 0.3, r = sc.right + 0.3;
    double y(double px, double pz) => net.isOffLand(i, s)
        ? streetSurfaceAt(d, net, i, s, net.spot(i, px, pz).o)
        : landAtGrid(
                d,
                (px + hw) / RoomDesign.cell,
                (pz + hd) / RoomDesign.cell,
              ) +
              streetLift;
    // (Across from its left edge to its right: o > 0 is right.)
    (double, double) across(double o) => (x - fz * o, z + fx * o);
    // (Its own +x runs from the road's right to its left, its front
    // along the road.)
    final turn = math.atan2(fx, fz);
    final pieces = <ClosurePiece>[];
    void put(
      String object,
      double o, {
      double along = 0,
      double len = 0,
      bool left = true,
      bool right = true,
    }) {
      final (px0, pz0) = across(o);
      final px = px0 + fx * along, pz = pz0 + fz * along;
      pieces.add(
        ClosurePiece(
          id: '${c.id}_${pieces.length + 1}',
          object: object,
          x: px,
          y: y(px, pz),
          z: pz,
          turn: turn,
          length: len,
          left: left,
          right: right,
          lean: net.bankAt(i, s),
        ),
      );
    }

    final width = l + r;
    // (Panels laid from the right edge (+o) to the left: a panel's own
    // +x runs right to left, its left post at the right-hand end.)
    // (Beside a gate, the gate's own post stands at that end.)
    void panels(
      String object,
      double from,
      double to,
      double each, {
      bool firstPost = true,
      bool lastPost = true,
    }) {
      final span = to - from;
      if (span < 0.6) return;
      final n = math.max(1, (span / each).round());
      final pl = span / n;
      for (var k = 0; k < n; k++) {
        final o = to - pl * (k + 0.5);
        put(
          object,
          o,
          len: pl,
          left: k > 0 || firstPost,
          right: k == n - 1 && lastPost,
        );
      }
    }

    switch (c.kind) {
      case ClosureKind.roadworks:
        // Barriers end to end across it, a row of cones a few metres
        // out on each side.
        final n = math.max(1, (width / 1.75).ceil());
        final step = width / n;
        for (var k = 0; k < n; k++) {
          put('cbBarrier', r - step * (k + 0.5));
        }
        final m = math.max(2, (width / 1.4).round());
        for (final side in const [-1.0, 1.0]) {
          for (var k = 0; k < m; k++) {
            put('sfCone', r - width * (k + 0.5) / m, along: 3.0 * side);
          }
        }
      case ClosureKind.hoarding:
        panels('cbHoarding', -l, r, hoardingLength);
      case ClosureKind.chainLink:
        if (c.gate && width >= gateLength + 1.4) {
          const g = gateLength / 2;
          panels('fcChain', g, r, chainLength, lastPost: false);
          put('fcChainGate', 0, len: gateLength);
          panels('fcChain', -l, -g, chainLength, firstPost: false);
        } else {
          panels('fcChain', -l, r, chainLength);
        }
      case ClosureKind.crates:
        // Stacks across it, a gap a person (not a car) slips through.
        final n = math.max(1, (width / 1.5).ceil());
        for (var k = 0; k < n; k++) {
          put('cbCrates', r - width * (k + 0.5) / n);
        }
    }
    out.add(ClosureLayout(c, i, s, (x, y(x, z), z), (fx, fz), l, r, pieces));
  }
  return out;
}
