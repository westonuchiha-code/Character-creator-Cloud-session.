// A model materialising: the timing and shape of a model appearing piece
// by piece while an effect plays (a summon's cloud). Plain data with JSON,
// written into the effect's sidecar (`reveal`), so a game can run the same
// reveal on its own model (a dissolve shader, or triangles switched on).
//
// Each piece of the model (a triangle; in a shader, a pixel) gets a key
// from 0 to 1: where it sits in the model's box (from the bottom, the top,
// out from the middle or from the front back, see [RevealFrom]) mixed with a random number
// ([noise] of the way). As the reveal runs, its front sweeps the keys from
// 0 to 1: pieces behind the front are shown, the ones in a band [edge]
// wide just behind it glow in [edgeColour], the rest are not there yet.

/// Where a reveal starts on the model.
enum RevealFrom {
  /// From the ground up.
  bottom,

  /// From the top down.
  top,

  /// Out from the middle (across, in the model's own ground plane).
  centre,

  /// From the front (the way the model faces) back, at a steady pace: a
  /// model walking out through a doorway (a portal) as it walks, its front
  /// through first. The model walks its own length in the reveal's
  /// seconds, its front at the doorway at the start.
  front,
}

/// What a piece of the model is doing at one moment of a reveal.
enum RevealState { hidden, edge, shown }

/// A model materialising over [seconds], starting [start] seconds into the
/// effect it belongs to.
class Reveal {
  const Reveal({
    this.start = 0,
    this.seconds = 1,
    this.from = RevealFrom.bottom,
    this.noise = 0.3,
    this.edge = 0.1,
    this.edgeColour = 0xFFE8DCFF,
  });

  /// When it starts (seconds into the effect) and how long it takes.
  final double start, seconds;
  final RevealFrom from;

  /// How ragged the front is: 0 sweeps in a straight line, 1 is random
  /// specks all over.
  final double noise;

  /// The glowing band behind the front, as a part of the sweep (0..1).
  final double edge;

  /// The glow's colour (0xAARRGGBB): the pieces in the band are drawn in
  /// it, unlit.
  final int edgeColour;

  double get end => start + seconds;

  /// How far along it is at [t] seconds into the effect: 0 (nothing
  /// there) to 1 (all of it), eased in and out ([RevealFrom.front]:
  /// steady, as the model walks).
  double progress(double t) {
    final f = ((t - start) / seconds).clamp(0.0, 1.0);
    if (from == RevealFrom.front) return f;
    return f * f * (3 - 2 * f);
  }

  /// A piece's key, from where it sits in the model's box: [height] 0 at
  /// the bottom to 1 at the top, [out] 0 at the middle to 1 at the box's
  /// edge (across), [random] 0..1 (its own, fixed for the piece) and
  /// [depth] 0 at the back to 1 at the front (the way the model faces).
  double key(double height, double out, double random, [double depth = 0]) {
    final base = switch (from) {
      RevealFrom.bottom => height,
      RevealFrom.top => 1 - height,
      RevealFrom.centre => out,
      RevealFrom.front => 1 - depth,
    }.clamp(0.0, 1.0);
    return base * (1 - noise) + random.clamp(0.0, 1.0) * noise;
  }

  /// The state of a piece with key [key] when the reveal is [progress]
  /// along: the front stands at progress x (1 + edge), so at 0 nothing
  /// shows and at 1 everything does.
  RevealState stateOf(double progress, double key) {
    final front = progress * (1 + edge);
    if (key >= front) return RevealState.hidden;
    if (key >= front - edge) return RevealState.edge;
    return RevealState.shown;
  }

  Map<String, Object?> toJson() => {
    'start': start,
    'seconds': seconds,
    'from': from.name,
    'noise': noise,
    'edge': edge,
    'edgeColour':
        '#${edgeColour.toRadixString(16).padLeft(8, '0').toUpperCase()}',
  };

  factory Reveal.fromJson(Map<String, Object?> j) => Reveal(
    start: (j['start'] as num? ?? 0).toDouble(),
    seconds: (j['seconds'] as num? ?? 1).toDouble(),
    from: RevealFrom.values.byName(j['from'] as String? ?? 'bottom'),
    noise: (j['noise'] as num? ?? 0.3).toDouble(),
    edge: (j['edge'] as num? ?? 0.1).toDouble(),
    edgeColour: int.parse(
      (j['edgeColour'] as String? ?? '#FFE8DCFF').replaceFirst('#', ''),
      radix: 16,
    ),
  );
}
