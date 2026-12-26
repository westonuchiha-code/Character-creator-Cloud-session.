/// Blood versions of the skid marks: every mark of every tread on every
/// kind of ground ([skidSets]), as left by a tyre that has just run
/// through blood.
///
/// A strip has six pieces, left to right as a game lays them behind the
/// wheel ([bloodPieces]): `start` (a pool and smear where the tyre met
/// the blood, the mark leaving it wet), then four middle pieces as the
/// tyre dries (`wet`, `tacky`, `drying`, `faint`; each tiles along the
/// track with itself, so a game chooses how many metres each lasts) and
/// `end` (the last of it fading to nothing: on soft ground to the bare
/// rut). The blood is in the mark's own shape: a rolling tyre prints its
/// tread in it, a locked one drags its stripes. Wet blood is dark red
/// with a little shine; drying, it thins in streaks and browns.
///
/// On hard ground (`rubber`) the strip is the blood alone; on soft
/// ground it is the ground's own mark with the blood lying in it, so it
/// is laid in place of the plain mark. The pieces are the plain marks'
/// size ([skidPiece] long, [SkidSet.strip] across).
part of 'marks.dart';

/// The pieces of a blood strip, in the order they are laid.
const bloodPieces = ['start', 'wet', 'tacky', 'drying', 'faint', 'end'];

/// How wet the tyre still is in each piece (1: fresh from the pool; the
/// end runs from `faint`'s down to none).
const bloodWetness = [1.0, 1.0, 0.72, 0.48, 0.28, 0.28];

/// A blood picture's size for [set]: the six pieces side by side, a row
/// a mark type of each tread (the plain picture's rows).
int bloodWidth(SkidSet set) => bloodPieces.length * skidPiece;
int bloodHeight(SkidSet set) => set.height;

/// Where [piece] (an index into [bloodPieces]) of [mark] of [tread] is
/// in [set]'s blood picture: x, y, width, height in pixels.
List<int> bloodRect(SkidSet set, TreadPattern tread, SkidMark mark, int piece) {
  final r = set.rect(tread, mark, 0);
  return [piece * skidPiece, r[1], skidPiece, set.strip];
}

/// [set]'s blood picture's layout for a game (EXPORTS.md, "Skid marks:
/// blood"); [file]: the picture's file name.
Map<String, Object?> bloodJson(SkidSet set, {String? file}) => {
  'file': ?file,
  'size': [bloodWidth(set), bloodHeight(set)],
  'strip': set.strip,
  'pieces': bloodPieces,
  // (How wet each piece is, 1 to 0: a game dries a tyre down this in
  // its own time; `suggestedRepeats` of each tiling piece fades it over
  // a few metres.)
  'wetness': bloodWetness,
  'tiles': ['wet', 'tacky', 'drying', 'faint'],
  'suggestedRepeats': 2,
  'over': set.margin == 0
      ? 'blood alone: lay it over the ground (and over a plain mark)'
      : 'the ground\'s own mark with blood in it: lay it in place of '
            'the plain mark',
  'rects': {
    for (final t in treadPatterns)
      t.id: {
        for (final m in set.marks)
          m.name: {
            for (var i = 0; i < bloodPieces.length; i++)
              bloodPieces[i]: bloodRect(set, t, m, i),
          },
      },
  },
};

/// [set]'s blood picture: [bloodWidth] × [bloodHeight] ARGB pixels
/// (straight alpha), every tread's every mark's six pieces.
Uint32List paintSkidBloodAtlas(SkidSet set) {
  final w = bloodWidth(set), px = Uint32List(w * bloodHeight(set));
  for (final t in treadPatterns) {
    for (final m in set.marks) {
      for (var piece = 0; piece < bloodPieces.length; piece++) {
        final r = bloodRect(set, t, m, piece);
        final strip = paintSkidBloodStrip(set, t, m, piece);
        for (var y = 0; y < r[3]; y++) {
          px.setRange(
            (r[1] + y) * w + r[0],
            (r[1] + y) * w + r[0] + skidPiece,
            strip,
            y * skidPiece,
          );
        }
      }
    }
  }
  return px;
}

/// One piece ([piece]: an index into [bloodPieces]) of [mark] of
/// [tread] in blood on [set]'s ground: [skidPiece] × [SkidSet.strip]
/// ARGB pixels.
Uint32List paintSkidBloodStrip(
  SkidSet set,
  TreadPattern tread,
  SkidMark mark,
  int piece,
) {
  final h = set.strip, out = Uint32List(skidPiece * h);
  final soft = set.margin > 0;
  // (The mark under the blood is under way: its middle, and its own end
  // in the last piece.)
  final last = piece == bloodPieces.length - 1;
  final f = _Field(tread, mark, last ? 2 : 1, set.margin);
  final tones = _tones[set.id]!;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < skidPiece; x++) {
      final at = f.at(x, y);
      final ground = soft ? tones(at, x, y, mark) : 0;
      final blood = _blood(at, x, y, piece, set.margin, soft);
      out[y * skidPiece + x] = _over(blood, ground);
    }
  }
  return out;
}

// Blood's tones: fresh (dark, the thickest nearly black-red, a glint
// where it lies wet) and dried (browner, thinner).
const _bloodDeep = 0x4A0508, _bloodBody = 0x74090E, _bloodThin = 0x8E1418;
const _bloodShine = 0xB23A36;
const _driedDeep = 0x4C100C, _driedBody = 0x641812;

/// The blood at a pixel of piece [piece]: 0 for none.
int _blood(_Mark at, int x, int y, int piece, int margin, bool soft) {
  final band = y - margin;
  final inTrack = band >= 0 && band < skidTyre;
  var wet = bloodWetness[piece];
  if (piece == 5) {
    // (The last of it: gone by three quarters along.)
    wet *= _clamp((46 - x) / 46);
    if (wet <= 0) return 0;
  }
  if (piece == 0) {
    // The pool the tyre went through: a ragged blot across the track
    // and a little past it, the tyre's smear leaving it; droplets flung
    // round it.
    // (Longer along the track than across: the tyre drew it out.)
    final dx = (x - 22) / (x < 22 ? 17 : 24);
    final dy = (band - 15.5) / (17.0 + margin * 0.6);
    final edge =
        0.5 + 0.7 * _vnoise(x, y, 16, 8, 61) + 0.25 * _vnoise(x, y, 4, 4, 63);
    // (A splat, not a disc: lobes thrown out round it.)
    final turn = math.atan2(dy, dx);
    final lobes = 1 + 0.28 * math.sin(5 * turn + 1.3) * math.sin(3 * turn);
    final d = (dx * dx + dy * dy) / (lobes * lobes);
    if (d < edge) {
      if (d < edge * 0.45 && _vnoise(x, y, 8, 2, 67) > 0.9) {
        return _argb(_bloodShine, 0.85);
      }
      return _argb(d < edge * 0.72 ? _bloodDeep : _bloodBody, 0.94);
    }
    if (x < 44) {
      // (Droplets: fewer further out.)
      final n = _hash(x, y, 71);
      if (n < 0.1 / (1 + 3 * (d - edge))) return _argb(_bloodBody, 0.9);
      // (Before the pool the tyre was clean.)
      if (dx < 0) return 0;
    }
  }
  if (!inTrack || !at.track || at.press <= 0.04) {
    // (Flung past the track's edge while it is wet, on ground that
    // shows a margin.)
    if (soft && !inTrack && wet > 0.9 && at.pile > 0.3) {
      return _hash(x, y, 73) < 0.07 ? _argb(_bloodBody, 0.85) : 0;
    }
    // (Wet: a thin film between the tread's blocks, broken.)
    if (inTrack &&
        piece == 0 &&
        _vnoise(x, y, 16, 8, 79) > 0.4 + 0.6 * _clamp((x - 30) / 30)) {
      return _argb(_bloodThin, 0.42);
    }
    return 0;
  }
  // As it dries the print thins: whole streaks drop out along the
  // track (each pair of rows at its own time), the heaviest contact
  // last. Each drier piece is a part of the wetter one.
  // (Never a dither: streaks.)
  final order =
      0.55 * _hash(0, y ~/ 2, 83) +
      0.3 * _vnoise(x, y, 16, 2, 89) +
      0.15 * _vnoise(x, y, 4, 2, 97);
  final cover = math.pow(wet, 0.7) * (0.45 + 0.75 * at.press);
  if (wet < 1 && order > cover) return 0;
  final k = _pick(at.press, 3, x, y);
  if (wet > 0.85 && k == 2 && _vnoise(x, y, 8, 2, 101) > 0.92) {
    return _argb(_bloodShine, 0.8);
  }
  final fresh = wet > 0.55;
  final rgb = switch (k) {
    0 => fresh ? _bloodThin : _driedBody,
    1 => fresh ? _bloodBody : _driedBody,
    _ => fresh ? _bloodDeep : _driedDeep,
  };
  const strong = [0.6, 0.8, 0.94];
  return _argb(rgb, strong[k] * (0.5 + 0.5 * math.pow(wet, 0.5)));
}

/// [top] over [under] (straight alpha both).
int _over(int top, int under) {
  final ta = (top >>> 24) / 255;
  if (ta <= 0) return under;
  final ua = (under >>> 24) / 255;
  if (ua <= 0) return top;
  final a = ta + ua * (1 - ta);
  int ch(int s) {
    final t = (top >> s & 255) * ta, u = (under >> s & 255) * ua * (1 - ta);
    return ((t + u) / a).round().clamp(0, 255);
  }

  return ((a * 255).round() << 24) | (ch(16) << 16) | (ch(8) << 8) | ch(0);
}
