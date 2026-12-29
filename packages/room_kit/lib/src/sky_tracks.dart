/// Race tracks that leave the ground (tracks.dart): a whole track, or
/// some of its pieces, laid as a deck in the air. The pieces, how they
/// snap and all a game reads of them are the Track kit's own; here is
/// how high a floating stretch runs, how it looks ([TrackSky]), what
/// holds it up ([skySupports]), what is wrong with one
/// ([skyTrackProblem]) and what a game needs to know besides
/// ([skyTrackData]). sky_track_build.dart builds it.
///
/// A floating stretch does not follow the land: each piece's rise takes
/// it on from where the last one ended, one slope running on into the
/// next (so a long downhill is one long run, not steps). It starts where
/// the ground piece before it ended, or [TrackSky.height] over the land
/// at its own start, and where a ground piece follows it comes down (or
/// up) to the land over its last stretch. The land under it is left as
/// it is, but for the first [skyLandIn] metres where it leaves the
/// ground.
library;

import 'dart:math' as math;

import 'design.dart';
import 'read.dart';

/// What a floating stretch is made of.
enum TrackSkyLook {
  plastic(
    'See-through plastic',
    0.34,
    'Slabs of coloured see-through plastic on solid ribs.',
  ),
  painted(
    'Painted',
    0.95,
    'A solid deck with big spray paint arrows, dots and drips.',
  ),
  capsule(
    'Rounded panels',
    0.95,
    'Smooth rounded panels with floating pods under them.',
  ),
  plain('Plain', 1.05, 'The track\'s own surface on a concrete deck.');

  const TrackSkyLook(this.label, this.depth, this.note);
  final String label, note;

  /// How thick its deck is in the middle (metres).
  final double depth;
}

/// What holds a floating stretch up.
enum TrackSupport {
  none('Nothing'),
  pylons('Thin pylons'),
  balloons('Balloons'),
  cables('Masts and cables');

  const TrackSupport(this.label);
  final String label;
}

/// A ready-made set of a floating stretch's colours: its deck, its
/// second colour and its lit edges.
class TrackSkyColours {
  const TrackSkyColours(this.id, this.label, this.deck, this.second, this.edge);
  final String id, label;
  final int deck, second, edge;
}

/// Each look's colourways (the first is its own).
const trackSkyColourways = <TrackSkyLook, List<TrackSkyColours>>{
  TrackSkyLook.plastic: [
    TrackSkyColours('ice', 'Ice', 0xFF48C8E8, 0xFFB46AF0, 0xFFFFF27A),
    TrackSkyColours('grape', 'Grape', 0xFF8A5CF0, 0xFF38C8C0, 0xFFFF7AD8),
    TrackSkyColours(
      'tangerine',
      'Tangerine',
      0xFFFF8A2C,
      0xFFF04C7C,
      0xFFB8FF5A,
    ),
    TrackSkyColours('lime', 'Lime', 0xFF86D838, 0xFF2CA8F0, 0xFFFFFFFF),
    TrackSkyColours('smoke', 'Smoke', 0xFF7C8494, 0xFF444C60, 0xFFFF5A3C),
  ],
  TrackSkyLook.painted: [
    TrackSkyColours('block', 'Block party', 0xFF2B2F6B, 0xFFFF5A36, 0xFF7CF5E0),
    TrackSkyColours('sherbet', 'Sherbet', 0xFF178F92, 0xFFFFC22E, 0xFFFF6FB0),
    TrackSkyColours(
      'bruise',
      'Violet and lime',
      0xFF5A2C82,
      0xFFB4E62C,
      0xFFFFB43C,
    ),
    TrackSkyColours(
      'brick',
      'Brick and sky',
      0xFF9C3428,
      0xFF6CC8F0,
      0xFFFFF08C,
    ),
    TrackSkyColours('ink', 'Ink and paper', 0xFF34343E, 0xFFF2EAD6, 0xFFFF4C4C),
  ],
  TrackSkyLook.capsule: [
    TrackSkyColours(
      'cream',
      'Cream and coral',
      0xFFF2E6C8,
      0xFFE8604A,
      0xFF8CF0FF,
    ),
    TrackSkyColours('mint', 'Mint', 0xFFCDEBD6, 0xFF2E8C8C, 0xFFFFD25A),
    TrackSkyColours(
      'sky',
      'Sky and mustard',
      0xFFCFE4F6,
      0xFFE0A020,
      0xFFFF8CC8,
    ),
    TrackSkyColours('olive', 'Olive', 0xFFC8C890, 0xFF5E6E3A, 0xFFFFA04C),
    TrackSkyColours(
      'plum',
      'Pink and plum',
      0xFFF6CEDA,
      0xFF7A3C78,
      0xFFB4FF8C,
    ),
  ],
  TrackSkyLook.plain: [
    TrackSkyColours('grey', 'Concrete', 0xFFD8D2C6, 0xFFB4AEA4, 0xFFFFE9B0),
    TrackSkyColours('red', 'Red sides', 0xFFC8483C, 0xFFB4AEA4, 0xFFFFFFFF),
    TrackSkyColours('blue', 'Blue sides', 0xFF3C6CB4, 0xFFAAB0BA, 0xFFA0F0FF),
    TrackSkyColours('green', 'Green sides', 0xFF4C8C5C, 0xFFB4AEA4, 0xFFFFF27A),
  ],
};

/// How a track's floating stretches are made.
class TrackSky {
  const TrackSky({
    this.look = TrackSkyLook.plastic,
    this.deck,
    this.second,
    this.edge,
    this.lights = true,
    this.support = TrackSupport.none,
    this.clouds = true,
    this.height = 24,
  });
  final TrackSkyLook look;

  /// Its colours (null: its look's own).
  final int? deck, second, edge;

  /// Lit edges: a bright line along each side, glowing at night.
  final bool lights;
  final TrackSupport support;

  /// Puffs of cloud round and under it.
  final bool clouds;

  /// How far over the land it starts (metres), where no ground piece
  /// leads up to it.
  final double height;

  static const minHeight = 3.0, maxHeight = 400.0;

  int get deckColour => deck ?? trackSkyColourways[look]!.first.deck;
  int get secondColour => second ?? trackSkyColourways[look]!.first.second;
  int get edgeColour => edge ?? trackSkyColourways[look]!.first.edge;

  TrackSky copyWith({
    TrackSkyLook? look,
    int? Function()? deck,
    int? Function()? second,
    int? Function()? edge,
    bool? lights,
    TrackSupport? support,
    bool? clouds,
    double? height,
  }) => TrackSky(
    look: look ?? this.look,
    deck: deck == null ? this.deck : deck(),
    second: second == null ? this.second : second(),
    edge: edge == null ? this.edge : edge(),
    lights: lights ?? this.lights,
    support: support ?? this.support,
    clouds: clouds ?? this.clouds,
    height: height ?? this.height,
  );

  TrackSky get fitted => copyWith(height: height.clamp(minHeight, maxHeight));

  Map<String, Object?> toJson() => {
    'look': look.name,
    if (deck != null) 'deck': colourHex(deck!),
    if (second != null) 'second': colourHex(second!),
    if (edge != null) 'edge': colourHex(edge!),
    'lights': lights,
    'support': support.name,
    'clouds': clouds,
    'height': height,
  };

  static TrackSky fromJson(Object? j) {
    if (j is! Map) return const TrackSky();
    T named<T extends Enum>(List<T> all, Object? v, T fallback) =>
        all.where((e) => e.name == v).firstOrNull ?? fallback;
    int? colour(Object? v) {
      if (v is! String || !RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(v)) {
        return null;
      }
      return 0xFF000000 | int.parse(v.substring(1), radix: 16);
    }

    return TrackSky(
      look: named(TrackSkyLook.values, j['look'], TrackSkyLook.plastic),
      deck: colour(j['deck']),
      second: colour(j['second']),
      edge: colour(j['edge']),
      lights: j['lights'] != false,
      support: named(TrackSupport.values, j['support'], TrackSupport.none),
      clouds: j['clouds'] != false,
      height: numOf(j['height'])?.toDouble() ?? 24,
    ).fitted;
  }

  @override
  bool operator ==(Object other) =>
      other is TrackSky &&
      other.look == look &&
      other.deck == deck &&
      other.second == second &&
      other.edge == edge &&
      other.lights == lights &&
      other.support == support &&
      other.clouds == clouds &&
      other.height == height;

  @override
  int get hashCode =>
      Object.hash(look, deck, second, edge, lights, support, clouds, height);
}

/// How far a floating deck runs past the track's edge where no barrier
/// stands on it (metres): its rim.
const skyRim = 0.5;

/// Over how many metres the land eases away from a floating stretch
/// where it leaves the ground.
const skyLandIn = 12.0;

/// The room a car needs between two decks, one over the other (metres).
const skyClearance = 5.0;

/// The runs of floating pieces of [l] (each its pieces' indexes in
/// order; round the join of a loop one run goes on).
List<List<int>> skyRuns(TrackLine l) {
  final t = l.track;
  final out = <List<int>>[];
  for (var i = 0; i < t.pieces.length; i++) {
    if (!t.pieceFloats(i)) continue;
    if (out.isNotEmpty && out.last.last == i - 1) {
      out.last.add(i);
    } else {
      out.add([i]);
    }
  }
  if (l.joined &&
      out.length > 1 &&
      out.first.first == 0 &&
      out.last.last == t.pieces.length - 1) {
    out.last.addAll(out.removeAt(0));
  }
  return out;
}

/// Lays [l]'s floating stretches: each one's samples' heights
/// ([TrackSample.base], nothing lifted over it but its jumps), and how
/// far they still hold the land ([TrackSample.hold]). The ground
/// pieces' are laid already.
void layFloating(TrackLine l) {
  final t = l.track;
  final n = t.pieces.length;
  final bySample = [for (var i = 0; i < n; i++) <TrackSample>[]];
  for (final q in l.samples) {
    if (q.piece >= 0) bySample[q.piece].add(q);
  }
  final loop = l.joined;
  for (final run in skyRuns(l)) {
    final whole = loop && run.length == n;
    int? beside(int i, int step) {
      if (whole) return null;
      final k = i + step;
      if (k >= 0 && k < n) return k;
      return loop ? (k + n) % n : null;
    }

    final before = beside(run.first, -1), after = beside(run.last, 1);
    // (The slope of the ground track where they meet.)
    double grade(List<TrackSample> q, int a, int b) {
      final ds = q[b].s - q[a].s;
      if (ds < 1e-6) return 0;
      return ((q[b].base + q[b].lift - q[a].base - q[a].lift) / ds).clamp(
        -0.2,
        0.2,
      );
    }

    final lens = [for (final i in run) t.pieces[i].lengthM];
    final rise = [
      for (final i in run)
        t.pieces[i].kind == TrackPieceKind.jump ? 0.0 : t.pieces[i].rise,
    ];
    final h = <double>[];
    double d0 = 0, d1 = 0;
    if (before != null) {
      final q = bySample[before];
      h.add(q.last.base + q.last.lift);
      if (q.length > 1) d0 = grade(q, q.length - 2, q.length - 1);
    } else {
      h.add(bySample[run.first].first.base + t.sky.height);
    }
    for (final r in rise) {
      h.add(h.last + r);
    }
    final end = bySample[run.last].last;
    double? target;
    if (whole) {
      target = h.first;
    } else if (after != null) {
      // (The land there, where the ground piece takes over.)
      target = end.base;
      final q = bySample[after];
      if (q.length > 1) d1 = grade(q, 0, 1);
    }
    // (A little off, where its last piece goes that way anyway: that
    // piece falls, or climbs, that much more or less, so it lands
    // without a dip. More than it has room for is eased in below.)
    if (target != null && !whole) {
      final last = rise.last, to = target - h[h.length - 2];
      if (last * to > 0 && to.abs() <= TrackPiece.maxRiseFor(lens.last)) {
        rise.last = to;
        h.last = target;
      }
    }
    // Each joint's slope: one run into the next where both go the same
    // way (never steeper than the steeper of the two), level at a crest,
    // a dip, a level piece and a jump.
    double meet(int a, int b) {
      final ga = rise[a] / lens[a], gb = rise[b] / lens[b];
      if (ga * gb <= 0) return 0;
      return (lens[a] + lens[b]) / (lens[a] / ga + lens[b] / gb);
    }

    final slope = [
      whole ? meet(run.length - 1, 0) : d0,
      for (var k = 1; k < run.length; k++) meet(k - 1, k),
      whole ? meet(run.length - 1, 0) : d1,
    ];
    // What is left between where its rises take it and where it must
    // end, eased in over its last stretch: as long as a ramp that high
    // needs, all of it at most.
    final total = lens.fold(0.0, (a, b) => a + b);
    final off = target == null ? 0.0 : target - h.last;
    final need = math.min(
      total,
      math.max(
        20.0,
        1.6 * off.abs() / math.tan(TrackPiece.maxGrade * math.pi / 180),
      ),
    );
    var s0 = 0.0;
    for (final (k, i) in run.indexed) {
      final len = lens[k], p = t.pieces[i];
      for (final q in bySample[i]) {
        final u = q.t, u2 = u * u, u3 = u2 * u;
        final s = s0 + len * u;
        var y =
            h[k] * (2 * u3 - 3 * u2 + 1) +
            slope[k] * len * (u3 - 2 * u2 + u) +
            h[k + 1] * (3 * u2 - 2 * u3) +
            slope[k + 1] * len * (u3 - u2);
        final e = ((s - (total - need)) / math.max(1e-6, need)).clamp(0.0, 1.0);
        y += off * e * e * (3 - 2 * e);
        final jump = p.kind == TrackPieceKind.jump ? q.lift : 0.0;
        q
          ..land = q.base
          ..base = y
          ..lift = jump
          ..float = true;
        // (How much of the land still meets it here.)
        final near = math.min(
          before == null ? double.infinity : s,
          after == null ? double.infinity : total - s,
        );
        final v = (1 - near / skyLandIn).clamp(0.0, 1.0);
        q.hold = v * v * (3 - 2 * v);
      }
      s0 += len;
    }
  }
}

/// A thing that holds a floating stretch up, or a cloud beside it.
class SkySupport {
  const SkySupport(
    this.kind,
    this.s,
    this.at,
    this.top,
    this.forward, {
    this.side = 0,
    this.size = 0,
  });

  /// `pylon`, `balloon`, `mast` or `cloud`.
  final String kind;

  /// Where along the track.
  final double s;

  /// A pylon's or a mast's foot on the land; a balloon's or a cloud's
  /// middle.
  final (double, double, double) at;

  /// How high its top is (a pylon's: the deck's underside).
  final double top;

  /// The way the track runs there (level).
  final (double, double) forward;

  /// Which side of the track (-1 left, 1 right, 0 under it).
  final int side;

  /// Its radius (metres).
  final double size;
}

final _supports = Expando<List<SkySupport>>();

/// What stands under and round [l]'s floating stretches: its supports
/// ([TrackSky.support]) and its clouds. Each is put where nothing is in
/// its way: no track's deck (its own or another's), street or building
/// is run through, and one that finds no such place near its own is left
/// out.
List<SkySupport> skySupports(TrackLine l) => _supports[l] ??= _place(l);

/// Whether something from [y0] to [y1] high and [r] round stands clear
/// at ([x], [z]) of every track of [d], and with its foot [onLand] of
/// its streets and buildings.
bool _clear(
  RoomDesign d,
  double x,
  double z,
  double r,
  double y0,
  double y1, {
  bool onLand = false,
  TrackLine? own,
  double ownS = 0,
  double ownNear = 0,
}) {
  final hw = d.widthM / 2, hd = d.depthM / 2;
  if (x.abs() > hw - r || z.abs() > hd - r) return false;
  for (final l in trackLinesOf(d)) {
    for (final q in l.samples) {
      if (identical(l, own)) {
        var ds = (q.s - ownS).abs();
        if (l.joined) ds = math.min(ds, l.length - ds);
        if (ds < ownNear) continue;
      }
      final dx = x - q.x, dz = z - q.z;
      final reach = q.width / 2 + trackShoulder + r + 0.6;
      if (dx * dx + dz * dz > reach * reach) continue;
      // (Its deck, and the room a car takes over it.)
      final y = q.base + q.lift;
      final up = q.width / 2 * math.sin(q.bank.abs()) * 2;
      if (y - 1.4 < y1 && y + up + skyClearance > y0) return false;
    }
  }
  if (!onLand) return true;
  if (d.streets.isNotEmpty && gradeNetOf(d).outside(x, z) < r + 0.5) {
    return false;
  }
  for (final p in buildingPadsOf(d)) {
    if (x < p.x0 - r || x > p.x1 + r || z < p.z0 - r || z > p.z1 + r) continue;
    if (p.outside(d, x, z) < r + 0.5) return false;
  }
  return true;
}

double _landAt(RoomDesign d, double x, double z) => soilAtGrid(
  d,
  (x + d.widthM / 2) / RoomDesign.cell,
  (z + d.depthM / 2) / RoomDesign.cell,
);

List<SkySupport> _place(TrackLine l) {
  final d = l.design, sky = l.track.sky;
  final out = <SkySupport>[];
  final spans = l.pieceSpans;
  for (final run in skyRuns(l)) {
    final from = spans[run.first].$1;
    final total = run.fold(0.0, (a, i) => a + spans[i].$2 - spans[i].$1);
    // (Every [gap] metres, nudged along to where [put] finds room.)
    void every(double gap, bool Function(double s) put) {
      final n = math.max(1, (total / gap).round());
      for (var k = 0; k < n; k++) {
        final s = total * (k + 0.5) / n;
        for (final nudge in const [0.0, 3.0, -3.0, 6.0, -6.0]) {
          final at = s + nudge;
          if (at < 1 || at > total - 1) continue;
          final along = from + at;
          final q = l.sampleAt(along);
          if (q.gap || !q.float) continue;
          if (put(l.joined ? along % l.length : along)) break;
        }
      }
    }

    switch (sky.support) {
      case TrackSupport.none:
        break;
      case TrackSupport.pylons:
        every(24, (s) {
          final q = l.sampleAt(s);
          final foot = _landAt(d, q.x, q.z);
          final top = q.y(0) - sky.look.depth + 0.12;
          if (top - foot < 1.6) return false;
          if (!_clear(
            d,
            q.x,
            q.z,
            0.7,
            foot,
            top - 0.2,
            onLand: true,
            own: l,
            ownS: s,
            ownNear: 14, //
          )) {
            return false;
          }
          out.add(SkySupport('pylon', s, (q.x, foot, q.z), top, (q.fx, q.fz)));
          return true;
        });
      case TrackSupport.balloons:
        every(26, (s) {
          final q = l.sampleAt(s);
          if (q.y(0) - _landAt(d, q.x, q.z) < 3) return false;
          const r = 2.1;
          var any = false;
          for (final side in const [-1, 1]) {
            final o = side * (q.width / 2 + skyRim + r + 0.7);
            final (rx, rz) = q.right;
            final x = q.x + rx * o, z = q.z + rz * o;
            final y = q.y(q.width / 2 * side) + 7.2;
            if (!_clear(
              d,
              x,
              z,
              r,
              y - 6,
              y + r,
              own: l,
              ownS: s,
              ownNear: 12, //
            )) {
              continue;
            }
            out.add(
              SkySupport(
                'balloon',
                s,
                (x, y, z),
                y + r,
                (q.fx, q.fz),
                side: side,
                size: r, //
              ),
            );
            any = true;
          }
          return any;
        });
      case TrackSupport.cables:
        every(38, (s) {
          final q = l.sampleAt(s);
          final feet = <SkySupport>[];
          for (final side in const [-1, 1]) {
            final o = side * (q.width / 2 + skyRim + 1.1);
            final (rx, rz) = q.right;
            final x = q.x + rx * o, z = q.z + rz * o;
            final foot = _landAt(d, x, z);
            final top = q.y(q.width / 2 * side) + 9;
            if (top - 9 - foot < 1.6) return false;
            if (!_clear(
              d,
              x,
              z,
              0.35,
              foot,
              top,
              onLand: true,
              own: l,
              ownS: s,
              ownNear: 12, //
            )) {
              return false;
            }
            feet.add(
              SkySupport(
                'mast',
                s,
                (x, foot, z),
                top,
                (q.fx, q.fz),
                side: side,
                size: 0.3, //
              ),
            );
          }
          out.addAll(feet);
          return true;
        });
    }
    if (!sky.clouds) continue;
    var k = 0;
    every(17, (s) {
      k++;
      final q = l.sampleAt(s);
      // (The same clouds every time.)
      final rnd = math.Random(k * 7919 + run.first * 31 + l.track.id.length);
      final r = 2.2 + rnd.nextDouble() * 2.2;
      final side = k.isEven ? 1 : -1;
      final o =
          side * (q.width / 2 + skyRim + r * 1.5 + 1 + rnd.nextDouble() * 5);
      final (rx, rz) = q.right;
      final x = q.x + rx * o, z = q.z + rz * o;
      final y = q.y(0) - 2.4 - rnd.nextDouble() * 4;
      if (y - r - _landAt(d, x, z) < 3) return false;
      if (!_clear(d, x, z, r * 1.4, y - r * 0.7, y + r * 0.7)) return false;
      out.add(
        SkySupport(
          'cloud',
          s,
          (x, y, z),
          y + r * 0.7,
          (q.fx, q.fz),
          side: side,
          size: r, //
        ),
      );
      return true;
    });
  }
  return out;
}

final _problems = Expando<List<String?>>();

/// What is wrong with [l]'s floating stretches (null: nothing): a piece
/// too steep, into the land, or with too little room over or under
/// another.
String? skyTrackProblem(TrackLine l) => (_problems[l] ??= [_problem(l)]).single;

String? _problem(TrackLine l) {
  if (!l.track.anyFloats) return null;
  final q = l.samples;
  for (var i = 1; i < q.length; i++) {
    final a = q[i - 1], b = q[i];
    if (!b.float || b.s - a.s < 0.2) continue;
    if (l.track.pieces[b.piece].kind == TrackPieceKind.jump) continue;
    final deg =
        math.atan(((b.base - a.base) / (b.s - a.s)).abs()) * 180 / math.pi;
    if (deg > TrackPiece.maxGrade + 0.8) {
      return 'Piece ${b.piece + 1} is ${deg.round()}° steep to meet what '
          'comes after it: give the floating pieces before it more of the '
          'way ${b.base < a.base ? 'down' : 'up'}, or add a piece.';
    }
  }
  for (final p in q) {
    // (Its road under the land: a gentle landing's underside may be in it,
    // as a bridge's end is.)
    if (p.float && p.hold == 0 && p.base < p.land + 0.02) {
      return 'Piece ${p.piece + 1} runs into the land: start higher, or '
          'let it fall less before there.';
    }
  }
  final d = l.design;
  for (final m in trackLinesOf(d)) {
    final own = identical(l, m);
    for (final a in q) {
      for (final b in m.samples) {
        if (!a.float && !b.float) continue;
        final dy = (a.base + a.lift - b.base - b.lift).abs();
        if (dy >= skyClearance + 1) continue;
        final reach = (a.width + b.width) / 2 + skyRim;
        final dx = a.x - b.x, dz = a.z - b.z;
        if (dx * dx + dz * dz >= reach * reach) continue;
        if (own) {
          var ds = (a.s - b.s).abs();
          if (l.joined) ds = math.min(ds, l.length - ds);
          // (Near along it: a bend's own two ends, not a crossing.)
          if (ds < reach * 1.8) continue;
        }
        return 'Piece ${a.piece + 1} is only ${dy.toStringAsFixed(1)} m '
            'from ${own ? '' : 'track ${m.track.id}\'s '}piece '
            '${b.piece + 1}, one over the other: leave '
            '${(skyClearance + 1).round()} m for the cars.';
      }
    }
  }
  return null;
}

/// How far under the track a car that last passed a respawn point has
/// to be to have fallen off (metres).
const skyFall = 8.0;

/// What a game needs of [l]'s floating stretches (null: it has none):
/// EXPORTS.md, "Sky tracks".
Map<String, Object?>? skyTrackData(TrackLine l) {
  final t = l.track;
  if (!t.anyFloats) return null;
  final sky = t.sky;
  final spans = l.pieceSpans;
  List<double> p3((double, double, double) p) => [
    round4(p.$1),
    round4(p.$2),
    round4(p.$3),
  ];
  final edges = <Map<String, Object?>>[];
  for (final right in const [false, true]) {
    var pts = <List<double>>[];
    var from = 0.0, to = 0.0;
    void close() {
      if (pts.length >= 2) {
        edges.add({
          'side': right ? 'right' : 'left',
          'from': round4(from),
          'to': round4(to),
          'points': pts,
        });
      }
      pts = [];
    }

    for (final q in l.samples) {
      if (!q.float || q.gap || l.sideAt(q.piece, right: right).solid) {
        close();
        continue;
      }
      if (pts.isEmpty) from = q.s;
      to = q.s;
      pts.add(p3(q.at((q.width / 2 + skyRim) * (right ? 1 : -1))));
    }
    close();
  }
  return {
    'look': sky.look.name,
    'colours': {
      'deck': colourHex(sky.deckColour),
      'second': colourHex(sky.secondColour),
      'edge': colourHex(sky.edgeColour),
    },
    'lights': sky.lights,
    'support': sky.support.name,
    'deckDepth': sky.look.depth,
    'stretches': [
      for (final run in skyRuns(l))
        () {
          final q = [
            for (final q in l.samples)
              if (run.contains(q.piece)) q,
          ];
          final hs = [for (final s in q) s.base + s.lift];
          return {
            'pieces': run,
            'from': round4(spans[run.first].$1),
            'to': round4(spans[run.last].$2),
            'lowest': round4(hs.reduce(math.min)),
            'highest': round4(hs.reduce(math.max)),
            'overLand': round4(
              [for (final s in q) s.base - s.land].reduce(math.max),
            ),
          };
        }(),
    ],
    'openEdges': edges,
    'supports': [
      for (final s in skySupports(l))
        if (s.kind != 'cloud')
          {
            'kind': s.kind,
            's': round4(s.s),
            if (s.side != 0) 'side': s.side > 0 ? 'right' : 'left',
            'position': p3(s.at),
            'top': round4(s.top),
            if (s.size > 0) 'radius': s.size,
          },
    ],
  };
}
