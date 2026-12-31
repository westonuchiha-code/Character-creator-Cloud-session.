/// Skid marks: the marks a tyre leaves, drawn from its tread
/// (treads.dart), for every kind of ground ([skidSets]).
///
/// Each mark is a strip a game lays behind a wheel along its path: a
/// middle piece that tiles along the track, a start piece (the mark
/// coming in: a braking skid's faint start, a burnout's black blot) and
/// an end piece (it going out: a braking skid's blunt stop, a burnout
/// catching grip). The pieces are [skidPiece] pixels long, the strip's
/// tyre [skidTyre] pixels across (two pixels a step of the tread's map),
/// so a middle piece covers two tyre widths of track. On soft ground the
/// strip is wider ([SkidSet.margin] each side) for what the tyre pushes
/// aside. Each start piece's right edge meets the middle piece's left
/// edge and the middle's right edge the end's left, pixel for pixel.
///
/// Pixel art in the suite's look: a few tones a set, dithered, sharp
/// pixels (nearest filtering); straight (not premultiplied) alpha, laid
/// over the ground.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'treads.dart';

part 'blood.dart';
part 'snow.dart';
part 'tracks.dart';

/// A piece's length along the track, in pixels.
const skidPiece = 64;

/// The tyre's width across a strip, in pixels (two a step of the map).
const skidTyre = 32;

/// The kinds of mark.
enum SkidMark {
  print('Rolling print', 'The tread pressed into the ground as it rolls'),
  brake(
    'Braking skid',
    'A locked wheel sliding straight on: a faint start, solid stripes '
        'where its ribs dragged, a blunt end where it stopped',
  ),
  yaw(
    'Yaw (sideways slide)',
    'A wheel sliding sideways round a curve: stripes slanting across, '
        'its outer edge heavier',
  ),
  scuff('Scuff', 'A rolling wheel slipping a little: a smeared, broken print'),
  burnout(
    'Burnout',
    'A wheel spinning on the spot then pulling away: a black blot, a '
        'heavy smear, then it grips and leaves its print',
  ),
  abs(
    'ABS dashes',
    'Anti-lock brakes: short skids with gaps between as the wheel locks '
        'and lets go',
  ),
  flat(
    'Flat tyre',
    'A flat tyre rolling on: wide smeared rubber, its edges wavy and '
        'heavier where the folded sidewalls drag, the tread smudged',
  ),
  rimScrape(
    'Rim scrape',
    'A bare rim on the ground (its tyre gone): two gouges where its '
        'flanges cut, scratches between and beside them, a little rubber '
        'smeared from the shreds; a light scrape on hard ground, a narrow '
        'rut on soft',
  );

  const SkidMark(this.label, this.note);
  final String label, note;
}

/// A kind of ground's marks: its id, name, the mark types that make
/// sense on it and how wide its strips are past the tyre ([margin] each
/// side: what the tyre pushes aside).
class SkidSet {
  const SkidSet(this.id, this.label, this.note, this.marks, {this.margin = 0});
  final String id, label, note;
  final List<SkidMark> marks;
  final int margin;

  /// A strip's height in pixels (across the track).
  int get strip => skidTyre + 2 * margin;

  /// Its picture's size: the three pieces side by side, a row a mark
  /// type of each tread.
  int get width => 3 * skidPiece;
  int get height => treadPatterns.length * marks.length * strip;

  /// Where [piece] (0 start, 1 middle, 2 end) of [mark] of [tread] is in
  /// the picture: x, y, width, height in pixels.
  List<int> rect(TreadPattern tread, SkidMark mark, int piece) {
    final row =
        treadPatterns.indexOf(tread) * marks.length + marks.indexOf(mark);
    return [piece * skidPiece, row * strip, skidPiece, strip];
  }

  /// Its layout for a game (EXPORTS.md, "Skid marks"); [file]: the
  /// picture's file name.
  Map<String, Object?> toJson({String? file}) => {
    'label': label,
    'note': note,
    'file': ?file,
    'size': [width, height],
    'strip': strip,
    'tyre': [margin, margin + skidTyre],
    'widthPerTyreWidth': strip / skidTyre,
    'marks': [for (final m in marks) m.name],
    'rects': {
      for (final t in treadPatterns)
        t.id: {
          for (final m in marks)
            m.name: {
              'start': rect(t, m, 0),
              'middle': rect(t, m, 1),
              'end': rect(t, m, 2),
            },
        },
    },
  };
}

const _hard = [
  SkidMark.print,
  SkidMark.brake,
  SkidMark.yaw,
  SkidMark.scuff,
  SkidMark.burnout,
  SkidMark.abs,
  SkidMark.flat,
  SkidMark.rimScrape,
];
const _softMarks = [
  SkidMark.print,
  SkidMark.brake,
  SkidMark.yaw,
  SkidMark.burnout,
  SkidMark.flat,
  SkidMark.rimScrape,
];

/// Every kind of ground's marks.
const skidSets = <SkidSet>[
  SkidSet(
    'rubber',
    'Rubber',
    'Black rubber on hard ground (asphalt, concrete, paving, floors); its '
        'print is a wet or dirty tyre\'s',
    _hard,
  ),
  SkidSet(
    'slush',
    'Slush',
    'A dark wet track cleared through slush or frost, slush pushed '
        'aside',
    _softMarks,
    margin: 8,
  ),
  SkidSet(
    'turf',
    'Torn turf',
    'Grass pressed flat as it rolls; torn to the dirt when it skids',
    _softMarks,
    margin: 8,
  ),
  SkidSet(
    'mud',
    'Mud',
    'Ruts in dirt and earth, wet mud pushed up beside them',
    _softMarks,
    margin: 8,
  ),
  SkidSet(
    'sand',
    'Sand',
    'Grooves in dry sand, sand heaped beside them',
    _softMarks,
    margin: 8,
  ),
  SkidSet(
    'wetSand',
    'Wet sand',
    'A sharp print in wet sand, water shining in the ruts',
    _softMarks,
    margin: 8,
  ),
  SkidSet(
    'gravel',
    'Gravel',
    'Stones pushed aside to the dirt under them',
    _softMarks,
    margin: 8,
  ),
  SkidSet(
    'snow',
    'Snow',
    'Deep snow, packed down in the tracks, heaped beside them',
    _softMarks,
    margin: 8,
  ),
  ...snowSets,
];

/// The set called [id] (null: none, or no marks).
SkidSet? skidSetById(String? id) =>
    skidSets.where((s) => s.id == id).firstOrNull;

/// What a game needs to read the sets: the mark types and the treads
/// (with their maps and which tyres have them).
Map<String, Object?> skidMarksInfo() => {
  'version': 1,
  'piece': skidPiece,
  'tyre': skidTyre,
  'lengthPerTyreWidth': skidPiece / skidTyre,
  'along': '+X (left to right: start, middle, end)',
  'blend': 'alpha (straight), over the ground',
  'filter': 'nearest',
  // (Turn its opacity down to fade a mark away.)
  'fade': 'opacity',
  // (Marks on a thing are lit as it is: EXPORTS.md, Effects: Light.)
  'light': 'scene',
  'types': {for (final m in SkidMark.values) m.name: m.note},
  'treads': [for (final t in treadPatterns) t.toJson()],
};

/// A set's picture: [SkidSet.width] × [SkidSet.height] ARGB pixels
/// (straight alpha), every tread's every mark's three pieces.
Uint32List paintSkidAtlas(SkidSet set) {
  final w = set.width, px = Uint32List(w * set.height);
  for (final t in treadPatterns) {
    for (final m in set.marks) {
      for (var piece = 0; piece < 3; piece++) {
        final r = set.rect(t, m, piece);
        final strip = paintSkidStrip(set, t, m, piece);
        for (var y = 0; y < r[3]; y++) {
          for (var x = 0; x < r[2]; x++) {
            px[(r[1] + y) * w + r[0] + x] = strip[y * skidPiece + x];
          }
        }
      }
    }
  }
  return px;
}

/// One piece ([piece]: 0 start, 1 middle, 2 end) of [mark] of [tread]
/// on [set]'s ground: [skidPiece] × [SkidSet.strip] ARGB pixels.
Uint32List paintSkidStrip(
  SkidSet set,
  TreadPattern tread,
  SkidMark mark,
  int piece,
) {
  final h = set.strip, out = Uint32List(skidPiece * h);
  final f = _Field(tread, mark, piece, set.margin);
  final tones = _tones[set.id]!;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < skidPiece; x++) {
      out[y * skidPiece + x] = tones(f.at(x, y), x, y, mark);
    }
  }
  return out;
}

// ---------------------------------------------------------------------
// The field: what the tyre did at each pixel.

/// At a pixel: how hard the tyre pressed or how much rubber it left
/// ([press], 0-1, in its track), how much it heaped up beside it
/// ([pile], 0-1, in the margins), and a clump or crumb flung there
/// ([bit]).
typedef _Mark = ({double press, double pile, bool bit, bool track});

class _Field {
  _Field(this.t, this.m, this.piece, this.margin) : ribs = t.ribs;
  final TreadPattern t;
  final SkidMark m;
  final int piece, margin;
  final List<double> ribs;

  static const _none = (press: 0.0, pile: 0.0, bit: false, track: false);

  /// The print at [x], step [s] across: the tread's cell there.
  double print(int x, int s) => t.at(x ~/ 2, s).contact;

  /// The locked tyre's stripes: each step across by how much rubber
  /// drags there all the way round, a little streaky along.
  double drag(int x, int s) {
    final v = _vnoise(x, s, 16, 1, 7);
    return (0.3 + 0.7 * ribs[s]) * (0.8 + 0.2 * v);
  }

  _Mark at(int x, int y) {
    final band = y - margin;
    final inTrack = band >= 0 && band < skidTyre;
    final s = inTrack ? band ~/ 2 : 0;
    // (How far out of the track, in pixels, and on which side: -1 the
    // top (the tyre's outer shoulder), 1 the bottom.)
    final out = band < 0 ? -band : band - skidTyre + 1;
    final side = band < 0 ? -1 : 1;
    final n = _hash(x, y, 3);
    switch (m) {
      case SkidMark.print:
        final e = _ramp(piece, x, 8, 48);
        if (e <= 0) return _none;
        if (inTrack) {
          final p = print(x, s) * (0.88 + 0.12 * _vnoise(x, y, 8, 4, 1));
          return _cut(p, e, x, y);
        }
        return _heap(out, 0.3 * e, x, y, 0.02);
      case SkidMark.brake:
        if (piece == 2 && x >= 48) return _none;
        // (Its end: where the wheel stopped, a blunt, heavier stop with
        // rounded corners.)
        var e = 1.0;
        var heavy = 1.0;
        if (piece == 0) e = 0.2 + 0.8 * _clamp((x - 6) / 50);
        if (piece == 2 && x >= 38) {
          heavy = 1.18;
          final dx = (x - 38) / 10, dy = (band - 15.5) / 16;
          if (dx * dx * dx * dx + dy * dy * dy * dy > 1) return _none;
        }
        if (piece == 0 && x < 6) return _none;
        if (inTrack) {
          // (Impending: the print shows through where it starts.)
          var p = drag(x, s) * heavy;
          if (piece == 0) {
            final k = _clamp((x - 6) / 40);
            p = p * k + 0.55 * print(x, s) * (1 - k);
          }
          return _cut(p, e, x, y);
        }
        final pile = piece == 2 && x >= 30 && x < 48
            ? 0.7 + 0.3 * _clamp((x - 30) / 12)
            : 0.55;
        return _heap(out, pile * e, x, y, 0.04);
      case SkidMark.yaw:
        // A sliding tyre: stripes slanting across, its leading (outer)
        // edge heavier; narrow and faint coming in and going out.
        final e = _ramp(piece, x, 0, 56);
        if (e <= 0) return _none;
        final half = 8 * e + 0.5;
        if (inTrack) {
          if ((s - 7.5).abs() > half) return _none;
          final k = ((band + x * 0.75) / 2).floor() % TreadPattern.across;
          var p = 0.25 + 0.65 * ribs[k];
          if (((band + x * 0.75) ~/ 3).isOdd) p *= 0.86;
          p *= 0.8 + 0.4 * (1 - s / 15);
          return _cut(p, math.min(1, e * 1.4), x, y);
        }
        if (e < 0.7) return _none;
        return _heap(out, side < 0 ? 1.0 : 0.3, x, y, 0.05);
      case SkidMark.scuff:
        final e = _ramp(piece, x, 4, 40);
        if (e <= 0 || !inTrack) return _none;
        final smear = [
          print(x, s),
          print(x - 2, s),
          print(x - 4, s),
        ].reduce(math.max);
        final patch = _vnoise(x, y, 16, 8, 11);
        final p = 0.65 * smear * _clamp((patch - 0.3) / 0.3);
        return _cut(p, e, x, y);
      case SkidMark.burnout:
        // Start: the wheel spinning on the spot, a black blot; end: it
        // grips and its print takes over, then fades.
        if (piece == 0) {
          if (x < 4) return _none;
          final dx = (x - 22) / 18, dy = (band - 15.5) / 17;
          // (Its edge ragged, where the spinning tyre wandered.)
          final blot = dx * dx + dy * dy;
          if (x < 22 && blot > 0.8 + 0.5 * _vnoise(x, y, 8, 4, 7)) {
            return inTrack || out > 4
                ? _none
                : (press: 0.0, pile: 0.0, bit: n < 0.18, track: false);
          }
        }
        if (inTrack) {
          var p = 0.78 + 0.2 * ribs[s];
          if (_vnoise(x, y, 8, 8, 5) > 0.72) p = 1;
          if (piece == 0 && x < 40) p = math.max(p, 0.97);
          if (piece == 2) {
            final k = _clamp((x - 12) / 24);
            p = p * (1 - k) + 0.6 * print(x, s) * k;
            final fade = _clamp((60 - x) / 14);
            return _cut(p, fade, x, y);
          }
          return _cut(p, 1, x, y);
        }
        // (Crumbs or clumps flung out, more near the track.)
        final fade = piece == 2 ? _clamp((48 - x) / 30) : 1.0;
        final flung = n < (0.34 - 0.04 * out) * fade;
        final h = _heap(out, 0.8 * fade, x, y, 0.0);
        return (press: 0.0, pile: h.pile, bit: flung, track: false);
      case SkidMark.flat:
        // A flat rolling: the tread smeared over the wide contact patch,
        // its edges wandering in and out (two waves a piece, so it
        // tiles) and heavier where the folded walls drag; a heavier
        // smudge where the fold slaps down once a turn.
        final e = _ramp(piece, x, 4, 44);
        if (e <= 0) return _none;
        final t = 2 * math.pi * x / (skidPiece / 2);
        final top = 1.5 + 1.5 * math.sin(t),
            bottom = 30.5 - 1.5 * math.sin(t + 2);
        if (inTrack) {
          if (band < top || band > bottom) return _none;
          final edge = math.min(band - top, bottom - band);
          final smear = math.max(print(x, s), print(x - 3, s));
          var p = 0.42 + 0.3 * smear;
          if (edge < 3) p = 0.85;
          if (_vnoise(x, y, 16, 32, 19) > 0.78) p = math.max(p, 0.9);
          return _cut(p, e, x, y);
        }
        return _heap(out, 0.6 * e, x, y, 0.03);
      case SkidMark.rimScrape:
        // A bare rim: its two flanges cut gouges (wandering a pixel), fine
        // scratches between and beside them, rubber smudged from the
        // shreds here and there.
        final e = _ramp(piece, x, 2, 24);
        if (e <= 0) return _none;
        if (inTrack) {
          final wob = (_vnoise(x, 0, 8, 1, 23) - 0.5) * 2.4;
          final g1 = 4 + wob, g2 = 27 + wob;
          if ((band - g1).abs() < 1.2 || (band - g2).abs() < 1.2) {
            return _cut(1, e, x, y);
          }
          if ((band - g1).abs() < 2.2 || (band - g2).abs() < 2.2) {
            return _cut(0.7, e, x, y);
          }
          // (A scratch: a row of its own, broken along.)
          final row = _hash(0, band, 29);
          if (row < 0.22 && _vnoise(x, band, 8, 1, 31) > 0.35) {
            return _cut(0.45, e, x, y);
          }
          if (_vnoise(x, y, 16, 8, 37) > 0.86) return _cut(0.3, e, x, y);
          return _none;
        }
        return _heap(out, 0.25 * e, x, y, 0.0);
      case SkidMark.abs:
        if (piece == 2 && x >= 44) return _none;
        if (piece == 0 && x < 8) return _none;
        if (!inTrack) return _none;
        final on = x % 32 < 20 && !(piece == 0 && x < 32);
        if (on) return _cut(drag(x, s), 1, x, y);
        final e = piece == 0 ? _clamp((x - 8) / 24) : 1.0;
        return _cut(0.35 * print(x, s), e, x, y);
    }
  }

  /// [p] in the track, faded by [e]: streaks drop out along their
  /// length, each pair of rows at its own place (as a skid's ribs start
  /// and stop one by one), never a dither.
  _Mark _cut(double p, double e, int x, int y) {
    if (e < 1) {
      final t =
          0.12 + 0.7 * _hash(0, y ~/ 2, 41) + 0.18 * _vnoise(x, y, 8, 2, 43);
      if (e < t) return _none;
    }
    return (press: p.clamp(0.0, 1.0), pile: 0.0, bit: false, track: true);
  }

  /// What is heaped [out] pixels from the track's edge ([h]: how high
  /// at the edge), with a few bits flung further ([bits]: how often).
  _Mark _heap(int out, double h, int x, int y, double bits) {
    if (margin == 0 || out > margin) return _none;
    final shape =
        h * (1 - (out - 1) / 6) * (0.75 + 0.5 * _vnoise(x, y, 8, 4, 9));
    final bit = _hash(x, y, 13) < bits * (margin - out);
    return (press: 0.0, pile: shape.clamp(0.0, 1.0), bit: bit, track: false);
  }
}

// ---------------------------------------------------------------------
// Each set's tones.

/// A colour with alpha [a] (0-1).
int _argb(int rgb, double a) =>
    ((a * 255).round().clamp(0, 255) << 24) | (rgb & 0xFFFFFF);

/// Picks a tone from [levels] (low to high) for [v] (0-1): flat steps,
/// their edges wandering in streaks along the track (never a dither).
int _pick(double v, int levels, int x, int y) {
  final q = v * (levels - 1) + (_vnoise(x, y, 8, 2, 47) - 0.5) * 0.7;
  return q.round().clamp(0, levels - 1);
}

typedef _Tones = int Function(_Mark f, int x, int y, SkidMark mark);

final _tones = <String, _Tones>{
  ..._snowTones,
  'rubber': (f, x, y, mark) {
    if (mark == SkidMark.rimScrape) {
      // Scratched road, lighter than the road: the gouges' bottoms a
      // darker grey, rubber smudges near black.
      if (!f.track || f.press <= 0.04) return 0;
      if (f.press > 0.9) return _argb(0x7E7C76, 0.85);
      if (f.press > 0.6) return _argb(0xC4C2BA, 0.75);
      if (f.press > 0.4) return _argb(0xB6B4AC, 0.5);
      return _argb(0x1A1A1E, 0.45);
    }
    if (!f.track) {
      // (A burnout's crumbs.)
      return f.bit ? _argb(0x141416, 0.8) : 0;
    }
    if (f.press <= 0.04) return 0;
    // Rubber laid down: five strengths, the heaviest nearly black.
    const a = [0.0, 0.22, 0.4, 0.58, 0.76, 0.9];
    final k = _pick(f.press, a.length, x, y);
    return k == 0 ? 0 : _argb(k >= 5 ? 0x0E0E10 : 0x1A1A1E, a[k]);
  },
  'slush': (f, x, y, mark) => _soft(
    f,
    x,
    y,
    deep: (0x2A2D34, 0.82),
    mid: (0x3E434C, 0.66),
    raised: (0xC9CFD6, 0.7),
    crest: (0xEEF1F4, 0.85),
    shadow: (0x98A0AA, 0.6),
    bits: const [0xE4E8EC, 0xB8BEC6],
  ),
  'turf': (f, x, y, mark) => mark == SkidMark.print
      // Rolling: grass pressed flat, darker, the odd tuft torn.
      ? _soft(
          f,
          x,
          y,
          deep: (0x3B5A26, 0.75),
          mid: (0x47682E, 0.55),
          raised: (0x6E9A44, 0.0),
          crest: (0x76A64A, 0.5),
          shadow: (0x34502A, 0.4),
          bits: const [0x6B4A2E, 0x3D5E26],
        )
      // Skidding: torn down to the dirt, clumps of turf thrown up.
      : _soft(
          f,
          x,
          y,
          deep: (0x4A3220, 0.95),
          mid: (0x6B4A2E, 0.9),
          raised: (0x4C6B2E, 0.7),
          crest: (0x5C8A3A, 0.9),
          shadow: (0x3D5E26, 0.85),
          bits: const [0x6B4A2E, 0x3D5E26, 0x5C8A3A],
        ),
  'mud': (f, x, y, mark) => _soft(
    f,
    x,
    y,
    deep: (0x35261B, 0.9),
    mid: (0x4C3628, 0.8),
    raised: (0x6E5036, 0.75),
    crest: (0x8A6A4A, 0.85),
    shadow: (0x3B2A1E, 0.7),
    bits: const [0x6E5036, 0x4C3628],
    sheen: (0x6A6A62, 0.6),
  ),
  'sand': (f, x, y, mark) => _soft(
    f,
    x,
    y,
    deep: (0x6E5636, 0.5),
    mid: (0x8A7048, 0.34),
    raised: (0xFFF2D4, 0.32),
    crest: (0xFFF6E0, 0.5),
    shadow: (0x7A6040, 0.32),
    bits: const [0xE8D4A8, 0xB89C70],
  ),
  'wetSand': (f, x, y, mark) => _soft(
    f,
    x,
    y,
    deep: (0x45362A, 0.6),
    mid: (0x5E4A34, 0.44),
    raised: (0xD8C8A0, 0.36),
    crest: (0xE4D6B0, 0.45),
    shadow: (0x4A3A26, 0.38),
    bits: const [0x8A7656, 0x5E4A34],
    sheen: (0x8C9CAC, 0.45),
  ),
  'gravel': (f, x, y, mark) {
    // Stones pushed aside: the dirt under them in the track, stones
    // heaped and scattered beside it.
    const stones = [0x9A948A, 0x5A5650, 0xB8B2A6, 0x7C756A];
    final n = _hash(x, y, 21);
    if (f.track) {
      if (f.press <= 0.05) return 0;
      if (n < 0.06) return _argb(stones[(n * 67).floor() % 4], 1);
      const a = [0.0, 0.3, 0.5, 0.7];
      final k = _pick(f.press, a.length, x, y);
      return k == 0 ? 0 : _argb(k == 3 ? 0x5C5246 : 0x6A5E50, a[k]);
    }
    if (f.bit || n < f.pile * 0.55) {
      final s = stones[(_hash(x, y, 22) * 4).floor() % 4];
      return _argb(_hash(x, y + 1, 21) < f.pile * 0.55 ? s : stones[1], 1);
    }
    return 0;
  },
  'snow': (f, x, y, mark) => _soft(
    f,
    x,
    y,
    deep: (0xA4B6D2, 0.7),
    mid: (0xC2D0E6, 0.6),
    raised: (0xFFFFFF, 0.55),
    crest: (0xFFFFFF, 0.8),
    shadow: (0x94A8C6, 0.5),
    bits: const [0xFFFFFF, 0xDCE4F0],
  ),
};

/// Soft ground's tones: the track pressed in ([deep] where it pressed
/// hardest, [mid] lighter, [raised] where the grooves left it standing,
/// [sheen] water in the deepest bits), the heap beside it ([crest] at
/// its top, [shadow] on its outer side) and flung [bits].
int _soft(
  _Mark f,
  int x,
  int y, {
  required (int, double) deep,
  required (int, double) mid,
  required (int, double) raised,
  required (int, double) crest,
  required (int, double) shadow,
  required List<int> bits,
  (int, double)? sheen,
}) {
  if (f.track) {
    if (f.press <= 0.02) return 0;
    final k = _pick(f.press, 4, x, y);
    final (int, double) c = switch (k) {
      0 => raised,
      1 => mid,
      2 => mid,
      _ => deep,
    };
    // (Water lying in the deepest ruts: thin glints along them.)
    if (k == 3 && sheen != null && _vnoise(x, y, 8, 2, 17) > 0.8) {
      return _argb(sheen.$1, sheen.$2);
    }
    return c.$2 <= 0 ? 0 : _argb(c.$1, c.$2);
  }
  if (f.bit) return _argb(bits[(_hash(x, y, 31) * bits.length).floor()], 1);
  if (f.pile <= 0.08) return 0;
  final k = _pick(f.pile, 3, x, y);
  return switch (k) {
    0 => 0,
    1 => _argb(shadow.$1, shadow.$2),
    _ => _argb(crest.$1, crest.$2),
  };
}

// ---------------------------------------------------------------------
// Little helpers: all repeat every [skidPiece] along, so the middle
// piece tiles and the pieces meet.

double _clamp(double v) => v.clamp(0.0, 1.0);

/// A piece's fade: the start coming in from [a] to [b], the middle
/// whole, the end going out from [a] to [b] (mirrored: whole at its
/// left edge).
double _ramp(int piece, int x, int a, int b) => switch (piece) {
  0 => _clamp((x - a) / (b - a)),
  1 => 1,
  _ => _clamp((skidPiece - a - x) / (b - a)),
};

/// 0-1 from a pixel and a seed, the same every run.
double _hash(int x, int y, int seed) {
  var h = (x % skidPiece) * 374761393 + y * 668265263 + seed * 2147483647;
  h = (h ^ (h >> 13)) * 1274126177;
  h = h ^ (h >> 16);
  return (h & 0xFFFF) / 65536;
}

/// Smooth noise 0-1: a lattice [cx] by [cy] pixels, wrapping along.
double _vnoise(int x, int y, int cx, int cy, int seed) {
  final gx = (x % skidPiece) / cx, gy = y / cy;
  final x0 = gx.floor(), y0 = gy.floor();
  final fx = gx - x0, fy = gy - y0;
  final cells = skidPiece ~/ cx;
  double at(int i, int j) => _hash((i % cells) * cx, j * 977, seed);
  final sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy);
  final a = at(x0, y0) + (at(x0 + 1, y0) - at(x0, y0)) * sx;
  final b = at(x0, y0 + 1) + (at(x0 + 1, y0 + 1) - at(x0, y0 + 1)) * sx;
  return a + (b - a) * sy;
}
