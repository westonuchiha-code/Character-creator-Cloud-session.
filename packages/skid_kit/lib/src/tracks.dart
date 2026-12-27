/// Tyre tracks in paint, in mud and in snow: what a tyre that has just run
/// through a puddle of paint, or mud, leaves on whatever it rolls over
/// next: every mark of every tread, as the blood versions are
/// ([bloodPieces], blood.dart), in the same six pieces.
///
/// A track is a map of tones ([trackTones]), so it can be any colour.
/// It is the paint or mud alone, solid or clear, laid over any ground
/// (and over that ground's own mark). Paint lies on the ground as a
/// raised print with drops thrown beside it, and runs out in streaks
/// along the track; mud comes off in lumps and crumbs.
part of 'marks.dart';

/// What the tyre ran through.
/// (Snow: carried on the tyre onto bare ground.)
enum TrackStuff { paint, mud, snow }

/// The tones of a track's map, in order.
const trackTones = ['clear', 'thin', 'light', 'body', 'shade', 'shine'];

/// A track strip's room past the tyre, each side (for what is thrown
/// beside it), its height, and the mark types there are.
const trackMargin = 8;
const trackStrip = skidTyre + 2 * trackMargin;
const trackMarks = _hard;

/// A track picture's size: the six pieces side by side, a row a mark
/// type of each tread.
final trackWidth = bloodPieces.length * skidPiece;
final trackHeight = treadPatterns.length * trackMarks.length * trackStrip;

/// Where [piece] (an index into [bloodPieces]) of [mark] of [tread] is
/// in a track picture: x, y, width, height in pixels.
List<int> trackRect(TreadPattern tread, SkidMark mark, int piece) => [
  piece * skidPiece,
  (treadPatterns.indexOf(tread) * trackMarks.length +
          trackMarks.indexOf(mark)) *
      trackStrip,
  skidPiece,
  trackStrip,
];

/// The track pictures' layout for a game (EXPORTS.md, "Tyre tracks in
/// paint and mud"): the same for every colour.
Map<String, Object?> trackLayoutJson() => {
  'size': [trackWidth, trackHeight],
  'strip': trackStrip,
  'tyre': [trackMargin, trackMargin + skidTyre],
  'widthPerTyreWidth': trackStrip / skidTyre,
  'lengthPerTyreWidth': skidPiece / skidTyre,
  'along': '+X (left to right: the way the tyre rolls away)',
  'pieces': bloodPieces,
  'wetness': bloodWetness,
  'tiles': ['wet', 'tacky', 'drying', 'faint'],
  'suggestedRepeats': 2,
  'over': 'any ground, and over that ground\'s own mark',
  'marks': {for (final m in trackMarks) m.name: m.note},
  'treads': [for (final t in treadPatterns) t.toJson()],
  'rects': {
    for (final t in treadPatterns)
      t.id: {
        for (final m in trackMarks)
          m.name: {
            for (var i = 0; i < bloodPieces.length; i++)
              bloodPieces[i]: trackRect(t, m, i),
          },
      },
  },
};

/// Every tread's every mark's six pieces in [stuff]: a tone
/// ([trackTones]) a pixel, [trackWidth] x [trackHeight].
Uint8List trackAtlas(TrackStuff stuff) {
  final out = Uint8List(trackWidth * trackHeight);
  for (final t in treadPatterns) {
    for (final m in trackMarks) {
      for (var piece = 0; piece < bloodPieces.length; piece++) {
        final r = trackRect(t, m, piece);
        final strip = trackStripTones(stuff, t, m, piece);
        for (var y = 0; y < trackStrip; y++) {
          out.setRange(
            (r[1] + y) * trackWidth + r[0],
            (r[1] + y) * trackWidth + r[0] + skidPiece,
            strip,
            y * skidPiece,
          );
        }
      }
    }
  }
  return out;
}

/// One piece ([piece]: an index into [bloodPieces]) of [mark] of
/// [tread] in [stuff]: [skidPiece] x [trackStrip] tones.
Uint8List trackStripTones(
  TrackStuff stuff,
  TreadPattern tread,
  SkidMark mark,
  int piece,
) {
  const w = skidPiece, h = trackStrip;
  final last = bloodPieces.length - 1;
  // (Each piece's cover with a column of what lies before and after it,
  // so the light on it runs on across the joins.)
  final here = _trackCover(stuff, tread, mark, piece);
  final before = piece == 0
      ? Uint8List(w * h)
      : piece == last
      ? _trackCover(stuff, tread, mark, last - 1)
      : here;
  final after = piece == last
      ? Uint8List(w * h)
      : piece == 0
      ? _trackCover(stuff, tread, mark, 1)
      : here;
  int at(int x, int y) {
    if (y < 0 || y >= h) return 0;
    if (x < 0) return before[y * w + x + w];
    if (x >= w) return after[y * w + x - w];
    return here[y * w + x];
  }

  final out = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final c = here[y * w + x];
      if (c == 0) continue;
      if (c == 1) {
        out[y * w + x] = 1;
        continue;
      }
      // Raised: lit on the edges toward the upper left, shaded on the
      // others.
      final up = at(x, y - 1) < 2 || at(x - 1, y) < 2;
      final down = at(x, y + 1) < 2 || at(x + 1, y) < 2;
      final wet = _vnoise(x, y, 8, 4, 131);
      if (stuff != TrackStuff.paint) {
        // (Lumpy all over, not only at its edges.)
        final lump =
            _vnoise(x, y, 4, 3, 137) - _vnoise(x + 1, y + 1, 4, 3, 137);
        out[y * w + x] = up && !down || lump > 0.13
            ? (wet > 0.86 ? 5 : 2)
            : down && !up || lump < -0.13
            ? 4
            : 3;
      } else {
        out[y * w + x] = up && !down
            ? (wet > 0.6 ? 5 : 2)
            : down && !up
            ? 4
            : 3;
      }
    }
  }
  return out;
}

/// What lies at each pixel of a piece: 0 nothing, 1 a film, 2 a body of
/// it.
Uint8List _trackCover(
  TrackStuff stuff,
  TreadPattern tread,
  SkidMark mark,
  int piece,
) {
  const w = skidPiece, h = trackStrip;
  final mud = stuff != TrackStuff.paint;
  final last = piece == bloodPieces.length - 1;
  final f = _Field(tread, mark, last ? 2 : 1, trackMargin);
  final out = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final band = y - trackMargin;
      final inTrack = band >= 0 && band < skidTyre;
      var wet = bloodWetness[piece];
      if (last && x > 3) wet *= _clamp((47 - x) / 43);
      if (wet <= 0) continue;
      var v = 0;
      if (piece == 0) {
        // The puddle it went through, drawn out the way the tyre left.
        final dx = (x - 22) / (x < 22 ? 17 : 23), dy = (band - 15.5) / 20.5;
        final edge = mud
            ? 0.55 + 0.75 * _vnoise(x, y, 8, 6, 139)
            : 0.62 + 0.62 * _vnoise(x, y, 16, 8, 61);
        // (Lobed, not a disc.)
        final turn = math.atan2(dy, dx);
        final lobes = 1 + 0.24 * math.sin(5 * turn + 1.3) * math.sin(3 * turn);
        if (dx * dx + dy * dy < edge * lobes * lobes) {
          out[y * w + x] = 2;
          continue;
        }
        // (Before it the tyre was clean.)
        if (dx < 0) {
          if (_dropped(x, y, 0.4, 149)) out[y * w + x] = 2;
          continue;
        }
      }
      if (!inTrack) {
        // Thrown beside it, less as the tyre runs out.
        if (_dropped(x, y, (mud ? 0.42 : 0.3) * wet * wet, 151)) v = 2;
        out[y * w + x] = v;
        continue;
      }
      final at = f.at(x, y);
      if (at.track && at.press > 0.04) {
        // (Paint runs out in streaks along the track, mud in patches as
        // its lumps drop off; what presses hardest prints longest.)
        final order = mud
            ? 0.65 * _vnoise(x, y, 8, 5, 157) + 0.35 * _vnoise(x, y, 4, 2, 163)
            : 0.55 * _hash(0, y ~/ 2, 83) +
                  0.3 * _vnoise(x, y, 16, 2, 89) +
                  0.15 * _vnoise(x, y, 4, 2, 97);
        final cover = math.pow(wet, 0.7) * (0.45 + 0.75 * at.press);
        if (wet >= 1 && at.press > 0.4 || order < cover) {
          v = at.press < 0.4 || (wet < 1 && order > cover - 0.09) ? 1 : 2;
        }
      } else if (wet >= 1 && at.track == false && piece == 0) {
        // (Fresh out of it: a film between the blocks, breaking up.)
        if (_vnoise(x, y, 16, 8, 79) > 0.35 + 0.65 * _clamp((x - 30) / 30)) {
          v = 1;
        }
      }
      // (Lumps out of a muddy tyre's grooves.)
      if (mud && v == 0 && _dropped(x, y, 0.3 * wet * wet, 167)) v = 2;
      out[y * w + x] = v;
    }
  }
  return out;
}

/// Whether a small round drop or crumb lies at a pixel: one may fall in
/// each 8 x 8 cell, [often] of them do.
bool _dropped(int x, int y, double often, int seed) {
  final cx = (x % skidPiece) ~/ 8, cy = y ~/ 8;
  if (_hash(cx, cy, seed) >= often) return false;
  final r = 0.8 + 1.4 * math.pow(_hash(cx, cy, seed + 1), 2);
  final dx = (x % 8) - (r + (7 - 2 * r) * _hash(cx, cy, seed + 2));
  final dy = (y % 8) - (r + (7 - 2 * r) * _hash(cx, cy, seed + 3));
  return dx * dx + dy * dy < r * r;
}
