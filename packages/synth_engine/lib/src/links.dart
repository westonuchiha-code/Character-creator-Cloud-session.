// Anything moving anything: a link takes something that moves (an
// envelope, a wobble, how hard a key is pressed...) and lets it turn a
// control, as a hand on the knob would.
import 'dart:math' as math;

import 'params.dart';
import 'recording.dart';

/// Something that moves.
class Mover {
  const Mover(this.id, this.label, this.about, {this.bothWays = false});

  final String id, label, about;

  /// It goes from -1 to 1, and not from 0 to 1.
  final bool bothWays;
}

/// Everything that can move a control, in the order of `Moves`.
const movers = [
  Mover('amp', 'Loudness envelope', 'Follows the loudness of the note.'),
  Mover('fenv', 'Filter envelope', 'Follows the filter\'s envelope.'),
  Mover('menv', 'Third envelope', 'Follows the third envelope.'),
  Mover('lfo1', 'Wobble 1', 'Back and forth with LFO 1.', bothWays: true),
  Mover('lfo2', 'Wobble 2', 'Back and forth with LFO 2.', bothWays: true),
  Mover('velocity', 'Touch', 'How hard the key was pressed.'),
  Mover(
    'keys',
    'Which key',
    'Nothing at C4, all the way at four octaves above, the other way below.',
    bothWays: true,
  ),
  Mover('wheel', 'Mod wheel', 'The modulation wheel.'),
  Mover('bend', 'Bender', 'The pitch bender.', bothWays: true),
  Mover(
    'wander',
    'Wander',
    'Slow and aimless, different for every note.',
    bothWays: true,
  ),
  Mover('chance', 'Chance', 'Different on every note.', bothWays: true),
  Mover(
    'steps',
    'Pattern steps',
    'The `turn` row of the pattern, step by step.',
    bothWays: true,
  ),
  Mover(
    'finger',
    'Finger on the key',
    'Slid up or down the key after pressing it; each note has its own.',
    bothWays: true,
  ),
  Mover(
    'padx',
    'Pad, sideways',
    'The touch pad beside the keys, left to right (`pad.x`).',
    bothWays: true,
  ),
  Mover(
    'pady',
    'Pad, up and down',
    'The touch pad beside the keys, bottom to top (`pad.y`).',
    bothWays: true,
  ),
  Mover(
    'draw1',
    'Drawn curve 1',
    'Along the first curve you drew.',
    bothWays: true,
  ),
  Mover(
    'draw2',
    'Drawn curve 2',
    'Along the second curve you drew.',
    bothWays: true,
  ),
];

/// [from] turns [to] by [by] of its whole travel (1: from one end of the
/// knob to the other; below 0: the other way), as far as [through] lets
/// it, if there is one.
class Link {
  const Link(this.from, this.to, this.by, {this.through});

  final String from, to;
  final double by;
  final String? through;

  /// As many as a sound can have.
  static const most = 24;

  /// Whether [p] can be moved. Switches can't, nor what only counts
  /// when a note or a recording begins.
  static bool canMove(Param p) =>
      p.choices == null &&
      p.section != 'zone' &&
      !listRows.containsKey(p.section) &&
      p.section != 'pad' &&
      p.section != 'scale' &&
      p.section != 'chord' &&
      !const {
        'voice.notes',
        'voice.unison',
        'rec.root',
        'rec.copies',
        'arp.octaves',
        'arp.steps',
      }.contains(p.id) &&
      !Recording.controls.contains(p.id);

  Link copyWith({String? from, String? to, double? by, String? through}) =>
      Link(
        from ?? this.from,
        to ?? this.to,
        by ?? this.by,
        through: through ?? this.through,
      );

  Link withoutThrough() => Link(from, to, by);

  /// The lowest and highest [p] gets, set to [at], by this link alone.
  (double, double) reach(Param p, double at) {
    final both =
        movers.firstWhere((m) => m.id == from).bothWays ||
        through != null && movers.firstWhere((m) => m.id == through).bothWays;
    final a = moved(p, at, by), b = both ? moved(p, at, -by) : at;
    return a < b ? (a, b) : (b, a);
  }

  /// [p] at [v], turned by [turn] of its travel.
  static double moved(Param p, double v, double turn) {
    if (p.log) {
      final wide = math.log(p.max / p.min);
      final at = (math.log(v / p.min) / wide + turn).clamp(0.0, 1.0);
      return p.min * math.exp(at * wide);
    }
    return (v + turn * (p.max - p.min)).clamp(p.min, p.max);
  }

  Map<String, Object> toJson() => {
    'from': from,
    'to': to,
    'by': double.parse(by.toStringAsFixed(5)),
    'through': ?through,
  };

  /// Reads one from a sound file; throws words that say what is wrong.
  static Link fromJson(Object? j) {
    if (j is! Map) throw FormatException('a link is {"from", "to", "by"}');
    String mover(String name) {
      final id = j[name];
      if (movers.any((m) => m.id == id)) return id as String;
      throw FormatException(
        'link: nothing called "$id" moves '
        '(there are ${movers.map((m) => m.id).join(', ')})',
      );
    }

    final from = mover('from');
    final p = paramById['${j['to']}'];
    if (p == null) {
      throw FormatException(
        'link: no control "${j['to']}" (write it as filter.cutoff)',
      );
    }
    if (!canMove(p)) throw FormatException('link: ${p.id} can\'t be moved');
    final by = j['by'];
    if (by is! num || by.isNaN || by < -1 || by > 1) {
      throw FormatException('link to ${p.id}: "by" is from -1 to 1, not "$by"');
    }
    for (final k in j.keys) {
      if (!const {'from', 'to', 'by', 'through'}.contains(k)) {
        throw FormatException('link to ${p.id}: no "$k" in a link');
      }
    }
    return Link(
      from,
      p.id,
      by.toDouble(),
      through: j['through'] == null ? null : mover('through'),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Link &&
      other.from == from &&
      other.to == to &&
      other.by == by &&
      other.through == through;

  @override
  int get hashCode => Object.hash(from, to, by, through);
}
