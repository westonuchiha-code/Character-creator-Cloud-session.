// The pictures of the hair and the hats that are pieces of their own
// (`ps2_hair.dart`): strands, waves, ringlets, coils and braids drawn by
// where on the head a texel is, and knit, cotton and crochet.
part of 'ps2_paint.dart';

/// How a hairstyle's locks are drawn.
enum LowStrands { straight, wavy, ringlets, coils, crimped, braids, soft, fall }

class LowHairLook {
  const LowHairLook(
    this.strands, {
    this.part,
    this.layers = const [],
    this.streaks = 0,
    this.cut = 0,
    this.waves = 3,
    this.lock = 15,
    this.fade = false,
    this.texels = 0,
    this.tones = 0,
    this.sheen = 1,
    this.short,
    this.sweep = 0,
    this.wisp = 0.5,
    this.picture,
    this.sleek,
    this.stubble = 1,
    this.razor = const [],
  });
  final LowStrands strands;

  /// Where the parting is (metres to the figure's left of the middle).
  final double? part;

  /// Where along the locks (0-1) shorter ones end, lying over the rest.
  final List<double> layers;

  /// How much of it is in the streaks' colour ([ColorChannel.hairLight]).
  final double streaks;

  /// How far up (0-1 of a lock) its ends are cut into separate points.
  final double cut;

  /// Waves or curls in a head's height, and how wide a lock is (degrees).
  final double waves, lock;

  /// Shaved close below the ball it stands up in.
  final bool fade;

  /// More than 0: its picture is only this many texels a side, and has
  /// only [tones] shades of each colour.
  final int texels, tones;

  /// Cut short on the head itself below its locks: how low that goes, by
  /// degrees round (the sideburns, over the ears, the nape).
  final List<double>? short;

  /// With [LowStrands.fall]: how far (degrees in a head's height) the
  /// hair over the brow is swept to one side, and how much of each cut end
  /// is loose thin strands (0-1).
  final double sweep, wisp;

  /// How much of the hair cut short shows (0: shaved to the skin).
  final double stubble;

  /// Lines shaved into the hair cut short, from (degrees round, height) to
  /// (degrees, height).
  final List<(double, double, double, double)> razor;

  /// How a plain haircut without a painted picture is drawn.
  final LowSleek? sleek;

  /// Its painted picture ([LowHairPictures]), for a plain haircut.
  final String? picture;

  /// How strong the band of light round the crown is.
  final double sheen;
}

enum LowHatStuff {
  knit,
  cap,
  bucket,
  newsboy,
  crochet,
  bandana,
  terry,
  cups,
  felt,

  /// The funny ones (`ps2_piece_paint.dart`): panels in three colours, a
  /// jester's or a cap's; a melon's rind; a frog; a cap with a net back;
  /// bands up a tall hat; a toadstool; fur.
  jester,
  panels,
  melon,
  frog,
  trucker,
  topper,
  toadstool,
  fur,

  /// Knitted: a band of pattern round it; thick cables. A sun hat with loops
  /// of webbing; a leopard's fur; felt with a ribbon and a bound edge;
  /// herringbone tweed.
  folk,
  cables,
  boonie,
  leopard,
  dress,
  tweed,

  /// A long cloth wound round the head.
  wound,

  /// Plaited straw.
  straw,

  /// Sewn canvas, its brim turned up all round.
  canvas,
  helmet,

  /// Hard and shiny, ribs over its top; a uniform's: a band, a badge, a
  /// shiny peak; a cook's pleats; plain cloth, stripes round it; camouflage.
  hard,
  uniform,
  pleated,
  plain,
  camo,
}

/// Smooth fine strands from root to tip, drawn for a plain haircut.
class LowSleek {
  const LowSleek({
    this.strands = 1,
    this.sweep = 0,
    this.waves = 0,
    this.deep = 0.012,
    this.curl = 0,
    this.locks = 30,
    this.shades = const [],
    this.sides = const [],
    this.pieces = const [],
    this.coils = 0,
    this.rows = 0,
    this.parts = const [],
  });

  /// How clearly they show (0-1), and how far the front is combed over
  /// (degrees).
  final double strands, sweep;

  /// Waves in the longest hair's length, and how far they swing (a share of
  /// the way round).
  final double waves, deep;

  /// How much of it is in ringlets (0-1), [locks] of them round the head.
  final double curl, locks;

  /// Down the hair (0 the roots, 1 the longest ends) the colour it has
  /// there, by its place in [hairColors]; between them it runs from one to
  /// the next.
  final List<(double, int)> shades;

  /// What its braids, buns and beads are made of ([LowPiece.slot]).
  final List<LowWoven> pieces;

  /// How much of it is fine coils with no strands to see (0-1).
  final double coils;

  /// Cornrows running in to where it is tied (0: none), the skin of the
  /// head showing between them.
  final int rows;

  /// Partings showing the skin of the head: from (degrees round, how far
  /// down the hair 0-1) to (degrees, how far).
  final List<(double, double, double, double)> parts;

  /// From so many degrees round to so many, hair in a colour of its own.
  final List<(double, double, int)> sides;
}

enum LowWeave {
  strands,
  braid,
  twist,
  coils,
  ringlet,
  curls,
  bun,
  chain,
  smooth,
}

/// What a piece on a haircut is made of.
class LowWoven {
  const LowWoven(
    this.weave, {
    this.colors = const [0],
    this.count = 10,
    this.shades = const [],
  });
  final LowWeave weave;

  /// Its colours by their place in [hairColors], one strand after another.
  final List<int> colors;

  /// How many crossings, turns or rings it has down its length; of coils:
  /// how many times longer it is than half way round it.
  final double count;

  /// Or colours down its length, as [LowSleek.shades].
  final List<(double, int)> shades;
}

/// The colours a haircut can have: its own, up to three more, and what is
/// worn in it.
const hairColors = [
  ColorChannel.hair,
  ColorChannel.hairLight,
  ColorChannel.hairThird,
  ColorChannel.hairFourth,
  ColorChannel.jewel,
  ColorChannel.jewel2,
];

class LowHatLook {
  const LowHatLook(
    this.stuff, {
    this.stripes = const [],
    this.turned = 0,
    this.badge = false,
    this.backwards = false,
    this.brimColor = 0,
    this.underColor = 0,
    this.print = true,
    this.ribbon = false,
    this.clear = false,
  });
  final LowHatStuff stuff;

  /// Of clear plastic: see-through itself (`clearHatAt`).
  final bool clear;

  /// A wide ribbon round it, over its edge.
  final bool ribbon;

  /// Up it (0 the edge, 1 the top): where each stripe ends and its colour
  /// (0 the hat's, 1 the accent's, 2 the trim's).
  final List<(double, int)> stripes;

  /// The colours of the turned-up edge, the brim and its under side.
  final int turned, brimColor, underColor;

  /// A plain round badge on the front.
  final bool badge;

  /// A cap worn back to front: the strap's gap over the brow.
  final bool backwards;
  final bool print;
}

class LowHatPaint extends LowPaint {
  const LowHatPaint(this.look);
  final LowHatLook look;
}

/// The picture of the hair, the hat or the glasses (frame and lenses on
/// one) that is a piece of its own.
class LowHeadPicture {
  LowHeadPicture._(this._o, this.page, this._at);
  final int _at;

  /// ([gear]: which of `Ps2Model.gearPages`.)
  static LowHeadPicture of(
    Ps2Model m,
    RPage page,
    RFaceLook look, {
    int gear = 0,
  }) => LowHeadPicture._(_Ps2Painter(m, look), page, gear);

  final _Ps2Painter _o;
  final RPage page;
  bool get _hair => page == RPage.hair;
  bool get _gear => page == RPage.gear;
  bool get _glass => page == RPage.frame || page == RPage.lens;

  PartSlot get _slot => page == RPage.beard
      ? PartSlot.beard
      : _gear
      ? _o.m.gear.keys.first
      : _hair
      ? PartSlot.hair
      : _glass
      ? PartSlot.face
      : PartSlot.head;

  /// How much shows of the glasses themselves, over what is behind them
  /// (1: nothing through them).
  double get cover {
    if (!_glass) return 1;
    final paint = _o.m.wear.at(PartSlot.face)!.paint as LowGlassesPaint;
    if (page == RPage.lens) return 0.1 + 0.88 * paint.look.lens;
    return paint.look.clear ? 0.55 : 1;
  }

  /// Whether some of it is cut away (its picture has holes).
  bool get open =>
      page == RPage.beard ||
      _gear ||
      film ||
      _hair && (_plain || _o.hairPaint.look!.cut > 0);

  /// Whether it is a clear hat: how much of it shows is its alpha.
  bool get film =>
      page == RPage.hat &&
      (_o.m.wear.at(PartSlot.head)!.paint as LowHatPaint).look.clear;
  bool get _plain => _hair && _o.m.hair.shape?.plain != null;

  static final _made = <String, Uint8List>{};

  /// It, [size] texels a side.
  Uint8List at(int size) {
    final m = _o.m;
    final key =
        '${m.sex.name} ${m.form.hashCode} ${m.wear.paintKey} '
        '${_gear ? 'gear$_at' : _slot.name} $size '
        '${_o.look.key}${_plain ? ' ${LowHairPictures._turn}' : ''}';
    if (_made.length > 8) _made.clear();
    return _made.putIfAbsent(key, () => _paint(size));
  }

  Uint8List _paint(int size) {
    if (_plain) return _o.plainPicture(size);
    if (page == RPage.beard) return _o.beardPicture(size);
    final px = Float32List(size * size * 4);
    const n = _Ps2Painter.sub * _Ps2Painter.sub;
    final all = _hair
        ? _o.m.hairSheets
        : _gear
        ? [for (final on in _o.m.gearPages[_at]) ..._o.m.gear[on]!]
        : _glass
        ? [..._o.m.glassSheets, ..._o.m.lensSheets]
        : _o.m.hatSheets;
    // (A tail on each side: one picture for both.)
    final seen = <String>{};
    final sheets = [
      for (final s in all)
        if (seen.add(s.name)) s,
    ];
    final hit = Uint8List(size * size);
    _o.samples(size, sheets, (s, tx, ty, p) {
      if (film) {
        final (c, a) = _o.clearHatAt(p);
        final o = (ty * size + tx) * 4;
        hit[ty * size + tx] = 1;
        px[o] += c.$1 / n;
        px[o + 1] += c.$2 / n;
        px[o + 2] += c.$3 / n;
        px[o + 3] += a / n;
        return;
      }
      final (_Rgb, bool)? cut = _gear ? _o.gearAt(p) : null;
      final c = cut != null
          ? cut.$1
          : _hair
          ? _o.locksAt(p)
          : _glass
          ? _o.glassAt(p)
          : _o.hatAt(p);
      final o = (ty * size + tx) * 4;
      hit[ty * size + tx] = 1;
      px[o] += c.$1 / n;
      px[o + 1] += c.$2 / n;
      px[o + 2] += c.$3 / n;
      px[o + 3] += ((cut?.$2 ?? (!open || _o.lockSolid(p))) ? 1 : 0) / n;
    });
    final k = size / HAtlas.size;
    for (final s in sheets) {
      _Ps2Painter._soften(
        px,
        size,
        (s.rect.x * k).round(),
        (s.rect.y * k).round(),
        (s.rect.w * k).round(),
        (s.rect.h * k).round(),
        4,
      );
    }
    final coarse = _hair ? _o.hairPaint.look!.texels : 0;
    if (coarse > 0 && coarse < size) {
      final b = size ~/ coarse, tones = _o.hairPaint.look!.tones;
      for (var by = 0; by < size; by += b) {
        for (var bx = 0; bx < size; bx += b) {
          var r = 0.0, g = 0.0, bl = 0.0, a = 0.0, n = 0;
          for (var y = by; y < by + b; y++) {
            for (var x = bx; x < bx + b; x++) {
              if (hit[y * size + x] == 0) continue;
              final o = (y * size + x) * 4;
              r += px[o];
              g += px[o + 1];
              bl += px[o + 2];
              a += px[o + 3];
              n++;
            }
          }
          if (n == 0) continue;
          double q(double v) =>
              tones > 0 ? (v / n * tones).roundToDouble() / tones : v / n;
          for (var y = by; y < by + b; y++) {
            for (var x = bx; x < bx + b; x++) {
              final o = (y * size + x) * 4;
              hit[y * size + x] = 1;
              px[o] = q(r);
              px[o + 1] = q(g);
              px[o + 2] = q(bl);
              px[o + 3] = a / n;
            }
          }
        }
      }
    }
    final none = _hair
        ? _mul(_o.hairBrown, 0.6)
        : _mul(_o.own(_slot, _o.m.wear.at(_slot)!.own.keys.first), 0.7);
    final out = Uint8List(size * size * 4);
    int b(double v) => (v * 255).round().clamp(0, 255);
    for (var i = 0; i < size * size; i++) {
      final on = hit[i] == 1;
      out[i * 4] = b(on ? px[i * 4] : none.$1);
      out[i * 4 + 1] = b(on ? px[i * 4 + 1] : none.$2);
      out[i * 4 + 2] = b(on ? px[i * 4 + 2] : none.$3);
      out[i * 4 + 3] = !open || (on && px[i * 4 + 3] >= 0.5) ? 255 : 0;
    }
    // The edges carried on past the pieces: what is cut away stays away
    // right to the edge, and what is there does too.
    for (var pass = 0; pass < 4; pass++) {
      final had = Uint8List.fromList(hit);
      for (var y = 0; y < size; y++) {
        for (var x = 0; x < size; x++) {
          final i = y * size + x;
          if (had[i] == 1) continue;
          for (final from in [
            if (x > 0) i - 1,
            if (x + 1 < size) i + 1,
            if (y > 0) i - size,
            if (y + 1 < size) i + size,
          ]) {
            if (had[from] == 0) continue;
            out.setRange(i * 4, i * 4 + 4, out, from * 4);
            hit[i] = 1;
            break;
          }
        }
      }
    }
    return out;
  }
}

double _wave01(double v) => 0.5 + 0.5 * math.sin(v * 2 * math.pi);
// Up and down in straight lines, 0-1.
double _zig(double v) => ((v - v.floorToDouble()) * 2 - 1).abs();

extension _HairPaint on _Ps2Painter {
  LowHairLook get hairLook => hairPaint.look!;

  // A strand's lightness (0-1) at [col] degrees round, [y] head heights
  // down from the crown.
  double _strand(double col, double y) {
    final c = col + 9 * (_noise(col * 0.03 + 3, y * 1.4) - 0.5);
    return 0.42 * _noise(c * 0.95, y * 1.6) +
        0.33 * _noise(c * 0.45 + 4, y * 1.3) +
        0.25 * _noise(c * 0.17 + 9, y * 1.1);
  }

  static final _lock = Float64List(4);

  // A pointed piece of hair at [p]: its drawing, read into [_lock] (the
  // under side has the same one, turned).
  void _lockOf(_At p) => RFaceArt.hairLock(
    hairLook.strands == LowStrands.wavy
        ? 1
        : hairLook.strands == LowStrands.ringlets
        ? 2
        : hairLook.strands == LowStrands.coils
        ? 3
        : 0,
    p.sheet.name.codeUnitAt(5) - 48,
    p.col > 1 ? 2 - p.col : (p.col + 1) / 2,
    p.rowP,
    _lock,
  );

  // Its strands in the hair's colour: near black in the gaps between them,
  // the hair's light where they shine.
  _Rgb _chunkAt(_At p) {
    if (hairLook.strands == LowStrands.soft) {
      // A few broad soft locks along it, darker under it and at its root.
      final n = p.sheet.name.codeUnitAt(5) - 48;
      final under = p.col > 1;
      final u = under ? 2 - p.col : (p.col + 1) / 2;
      final v =
          0.6 * _noise(u * 2.6 + n * 7.3, p.rowP * 0.9 + n) +
          0.4 * _noise(u * 6 + n * 3.1, p.rowP * 1.6 + 5);
      final l = _Ps2Painter.lit(p) + 0.04;
      if (under) return _mul(hairBrown, 0.34 + 0.16 * v);
      final edge = 1 - 0.2 * rSmooth(0.7, 1, (u - 0.5).abs() * 2);
      final c = _mix(
        _mul(hairBrown, 0.7 + 0.42 * v),
        hairLight,
        0.3 * hairLook.sheen * rBell(p.rowP - 0.38, 0.2) * (0.3 + 0.7 * v),
      );
      return _mul(c, (0.74 + 0.6 * (l - 0.6)) * edge);
    }
    _lockOf(p);
    final v = _lock[0];
    if (p.col > 1) return _mul(hairBrown, 0.25 + 0.3 * v);
    final root = 0.62 + 0.38 * rSmooth(0, 0.28, p.rowP);
    final base = _mul(hairBrown, root * (0.22 + 1.55 * v));
    return _mix(base, hairLight, 0.55 * rSmooth(0.55, 0.95, v) * root);
  }

  // Hair that falls from a parting ([LowStrands.fall]): which strand is at
  // [p], counted round the parting (below 0 on the figure's right of it),
  // how far from the parting it is seen from above, and the count at the
  // middle of the back.
  (double, double, double) _fall(_At p) {
    final k = f.headH, look = hairLook;
    final px = (look.part ?? 0) * s;
    final zf = f.headZ + 0.26 * k, zc = f.headZ - 0.14 * k, rho = 0.3 * k;
    const unit = 180 / math.pi;
    final dx = p.x - px, ax = dx.abs();
    final long = (zf - zc) / rho * unit;
    double id, d;
    if (p.z > zf) {
      id = math.atan2(ax, p.z - zf) * unit;
      d = math.sqrt(ax * ax + (p.z - zf) * (p.z - zf));
    } else if (p.z > zc) {
      id = 90 + (zf - p.z) / rho * unit;
      d = ax;
    } else {
      id = long + math.atan2(ax, p.z - zc) * unit;
      d = math.sqrt(ax * ax + (p.z - zc) * (p.z - zc));
    }
    // (Over the brow it is swept across.)
    final h = (p.y - f.chinY) / k;
    id +=
        (dx < 0 ? 1 : -1) *
        look.sweep *
        (0.95 - h).clamp(0.0, 0.45) *
        rSmooth(150, 20, _Ps2Painter._wrap(p.col).abs());
    return (dx < 0 ? -id - 400 : id, d, 180 + long);
  }

  _Rgb locksAt(_At p) {
    if (p.sheet.name.startsWith('chunk')) return _chunkAt(p);
    if (hairLook.strands == LowStrands.fall && p.sheet.name != 'tail') {
      final (id, _, back) = _fall(p);
      final c = _locksAt(p, id);
      // (The two sides meet at the back: one runs into the other.)
      final a = id < 0 ? -id - 400 : id;
      final near = rSmooth(back - 26, back, a);
      if (near == 0) return c;
      final other = 2 * back - a;
      return _mix(c, _locksAt(p, id < 0 ? other : -other - 400), 0.5 * near);
    }
    final c = _locksAt(p, p.col);
    if (p.sheet.name == 'tail' || p.col <= 145) return c;
    // (Its two edges meet at the back: one runs into the other.)
    return _mix(c, _locksAt(p, p.col - 360), rSmooth(145, 180, p.col));
  }

  _Rgb _locksAt(_At p, double round) {
    final name = p.sheet.name;
    final l = _Ps2Painter.lit(p) + 0.04;
    if (name == 'lining') {
      return _mul(
        hairBrown,
        0.3 + 0.22 * _strand(round, p.rowP * 2) + 0.06 * p.rowP,
      );
    }
    final k = f.headH, look = hairLook;
    final h = (p.y - f.chinY) / k;
    final tail = name == 'tail';
    final col = tail ? round * 0.35 : round;
    final y = tail ? p.rowP * 2.2 : 1.1 - h;
    // (At the hairline there is no length to it.)
    final along = tail
        ? p.rowP
        : p.rowP * rSmooth(0.75, 0.5, m.hair.ends!(_Ps2Painter._wrap(p.col)));
    var v = 0.5; // how light
    var dark = 1.0; // the gaps between locks
    final soft = look.strands == LowStrands.soft;
    switch (look.strands) {
      case LowStrands.fall:
        // Crisp strands in locks: light ones, and dark gaps between locks.
        final c = col + 5 * (_noise(col * 0.03 + 3, y * 1.2) - 0.5);
        v =
            0.3 * _noise(c * 1.3, y * 1.2) +
            0.4 * _noise(c * 0.5 + 4, y * 1.0) +
            0.3 * _noise(c * 0.16 + 9, y * 0.8);
        v = (v - 0.5) * 1.3 + 0.5;
        final ridge = 1 - (2 * _noise(c * 0.2 + 20, y * 0.6) - 1).abs();
        dark = 1 - 0.5 * rSmooth(0.86, 0.98, ridge);
        // (Darker to its ends and under.)
        dark *= 1 - 0.22 * rSmooth(0.55, 1, along);
      case LowStrands.soft:
        // Broad soft locks, as hair is in a small photograph: no strands.
        final c = col + 14 * (_noise(col * 0.02 + 3, y * 0.9) - 0.5);
        v =
            0.5 * _noise(c * 0.075, y * 0.7) +
            0.32 * _noise(c * 0.17 + 4, y * 1.0) +
            0.18 * _noise(c * 0.4 + 9, y * 1.5);
      case LowStrands.straight:
        v = _strand(col, y);
      case LowStrands.wavy:
        final turn = 0.6 * _noise(col * 0.05, y * 0.8 + 3) + col / 70;
        final w = math.sin((y * look.waves + turn) * 2 * math.pi);
        final on = tail ? 1.0 : rSmooth(0.15, 0.45, along);
        v = _strand(col + 7 * w * on, y);
        v += 0.2 * on * math.cos((y * look.waves + turn) * 2 * math.pi);
      case LowStrands.crimped:
        final z = _zig(y * look.waves + 1.6 * _noise(col * 0.16, y * 1.5));
        v = 0.8 * _strand(col + 6 * z, y * 2) + 0.24 * z;
        dark = 0.8 + 0.2 * _noise(col * 0.12, y * 3);
      case LowStrands.ringlets:
        // Ropes of curl, no two turning alike, some over others.
        final u0 =
            col / look.lock + 0.5 * math.sin(y * 5 + 6 * _noise(col * 0.04, 2));
        final id = u0.floor(), u = u0 - id;
        final q =
            y * look.waves * (0.8 + 0.5 * _hash(id, 3)) +
            u * 0.75 +
            _hash(id, 5) * 3 +
            0.7 * _noise(col * 0.1 + 5, y * 3);
        final on = tail ? 1.0 : rSmooth(-0.02, 0.2, along);
        final turn = _wave01(q);
        v = _lerpN(
          _strand(col, y),
          0.1 +
              0.5 * turn * turn +
              0.42 * _strand(col + 14 * turn, y * 3) +
              0.2 * (_hash(id, 9) - 0.4),
          on,
        );
        dark = 1 - 0.45 * on * rSmooth(0.28, 0.5, (u - 0.5).abs());
      case LowStrands.coils:
        final arc = p.ny.abs() > 0.75
            ? (p.x, p.z)
            : (col * math.pi / 180 * 0.13, p.y);
        v =
            0.6 * _noise(arc.$1 * 150 + 40, arc.$2 * 150) +
            0.4 * _noise(arc.$1 * 60 + 11, arc.$2 * 60);
        v = (v - 0.5) * 1.35 + 0.5;
      case LowStrands.braids:
        final u0 = col / look.lock;
        final u = (u0 - u0.floor() - 0.5).abs() * 2;
        final q = y * look.waves + u * 0.55 + (u0.floor().isOdd ? 0.5 : 0);
        v = 0.25 + 0.65 * _wave01(q) * (1 - 0.4 * u);
        dark = 1 - 0.72 * rSmooth(0.7, 0.96, u);
    }
    v = v.clamp(0.0, 1.1);
    // A soft ring of light round the crown, broken by the strands.
    final rough = look.strands == LowStrands.coils;
    final shine = rough
        ? 0.12
        : look.strands == LowStrands.fall
        ? look.sheen *
              (1.5 * rBell(h - 0.86, 0.085) * (0.1 + 1.0 * v) +
                  0.6 * rBell(along - 0.72, 0.14) * v)
        : soft
        ? look.sheen *
              (1.5 * rBell(h - 0.93, 0.11) * (0.25 + 0.6 * v) +
                  0.5 * rBell(along - 0.6, 0.2) * (0.2 + 0.8 * v))
        : rBell(h - 0.9, 0.09) * (0.15 + 0.9 * v) +
              0.4 * rBell(along - 0.72, 0.16) * v;
    var base = hairBrown;
    if (look.streaks > 0) {
      // (Thin ones, never one broad patch.)
      // (Of braids, whole ones.)
      final s = look.strands == LowStrands.braids
          ? _hash((col / look.lock).floor(), 21)
          : 0.6 * _strand(col * 1.9 + 131, y * 0.4) +
                0.4 * _strand(col * 0.8 + 57, y * 0.4);
      final at = 1 - look.streaks;
      base = _mix(
        base,
        own(PartSlot.hair, ColorChannel.hairLight),
        (look.strands == LowStrands.braids
                ? (s > at ? 0.85 : 0.0)
                : rSmooth(at - 0.2, at + 0.2, s)) *
            rSmooth(0.0, 0.3, along + 0.12),
      );
    }
    var c = _mix(
      _mul(
        base,
        rough
            ? 0.55 + 0.75 * v
            : soft
            ? 0.7 + 0.42 * v
            : 0.56 + 0.8 * v,
      ),
      base == hairBrown ? hairLight : _mix(base, (1, 0.96, 0.88), 0.35),
      (0.7 * shine).clamp(0.0, 0.8),
    );
    // Shorter layers' ragged ends over the long locks.
    if (!tail) {
      for (final (n, at) in look.layers.indexed) {
        final edge =
            at +
            0.2 * (_noise(col * 0.09, n + 3) - 0.5) +
            0.16 * (_noise(col * 0.34, n + 7) - 0.5);
        final d = along - edge; // > 0: under it.
        dark *= d > 0
            ? 1 - 0.3 * rSmooth(0.14, 0, d)
            : 1 + 0.16 * rSmooth(-0.09, -0.01, d) * v;
      }
    }
    if (look.strands == LowStrands.fall) c = _mul(c, 1 + 0.5 * shine);
    c = _mul(c, (0.74 + 0.6 * (l - 0.6)) * dark);
    // (Cut short below it: its edge runs into the head's own.)
    if ((soft || look.strands == LowStrands.fall) &&
        look.short != null &&
        !tail) {
      c = _mix(c, _mul(hairBrown, 0.6 + 0.3 * l), rSmooth(0.45, 1, p.rowP));
    }
    if (tail) {
      if ((along - 0.1).abs() < 0.03) return (0.1, 0.1, 0.12);
      return c;
    }
    // The parting: the skin of the head between.
    if (look.strands == LowStrands.fall) {
      if (look.part != null && h > 0.8) {
        final (_, d, _) = _fall(p);
        final on = rSmooth(f.headZ - 0.16 * k, f.headZ - 0.1 * k, p.z);
        c = _mul(c, 1 - 0.4 * rBell(d, 0.007) * on);
        c = _mix(
          c,
          _mul(skinLit(0.8), 0.8),
          0.7 * rSmooth(0.0026, 0.001, d) * on,
        );
      }
    } else if (look.part case final x?) {
      if (h > 0.8 && p.z > f.headZ - 0.03) {
        final d = (p.x - x * s).abs();
        c = _mul(c, 1 - 0.35 * rBell(d, 0.006));
        c = _mix(c, _mul(skinLit(0.8), 0.8), 0.75 * rSmooth(0.0028, 0.001, d));
      }
    }
    // Darker at the roots by the face.
    return c;
  }

  static double _lerpN(double a, double b, double t) => a + (b - a) * t;

  /// Whether there is hair there: the ends are cut into points.
  bool lockSolid(_At p) {
    if (p.sheet.name == 'tail') return true;
    if (p.sheet.name.startsWith('chunk')) {
      if (hairLook.strands == LowStrands.soft) {
        // Its end cut into two or three blunt points.
        final n = p.sheet.name.codeUnitAt(5) - 48;
        final u = (p.col > 1 ? 2 - p.col : (p.col + 1) / 2) * 2.5 + n * 0.37;
        final tooth = 1 - (u - u.floor() - 0.5).abs() * 2;
        final deep = hairLook.cut * (0.5 + 0.5 * _hash(u.floor() + n * 5, 2));
        return p.rowP < 1 - deep * (1 - tooth);
      }
      _lockOf(p);
      return _lock[3] > 0.5;
    }
    if (hairLook.strands == LowStrands.soft) return true;
    if (hairLook.strands == LowStrands.fall) {
      final look = hairLook;
      final end = m.hair.ends!(_Ps2Painter._wrap(p.col));
      if (end > 0.8) return true;
      // (As deep on a short lock as on a long one.)
      final long = math.max(0.12, 0.87 - end);
      final deep = (look.cut * (0.3 + 0.7 * rSmooth(0.2, 1, long)) / long)
          .clamp(0.0, 0.6);
      final (id, _, _) = _fall(p);
      final y = 1.1 - (p.y - f.chinY) / f.headH;
      final c = id + 5 * (_noise(id * 0.03 + 3, y * 1.2) - 0.5);
      // Locks of uneven length, each ending in loose strands.
      final lock =
          0.3 * _noise(c * 0.07 + 11, 4) +
          0.4 * _noise(c * 0.2 + 31, 2) +
          0.3 * _noise(c * 0.55, 5);
      final from = 1 - deep * (0.2 + 0.8 * lock);
      if (p.sheet.name == 'lining') return p.rowP < from - 0.03;
      if (p.rowP < from) return true;
      if (p.rowP > 0.97) return false;
      final t = (p.rowP - from) / math.max(1e-6, 1 - from);
      final strand = 0.6 * _noise(c * 0.9 + 7, 3) + 0.4 * _noise(c * 0.33, 9);
      return strand > 1 - look.wisp + (0.35 + look.wisp) * t;
    }
    // (Between two braids you see the ones behind, not through them.)
    if (hairLook.strands == LowStrands.braids && p.sheet.name == 'lining') {
      return p.rowP < 0.95;
    }
    final look = hairLook, deg = _Ps2Painter._wrap(p.col);
    final end = m.hair.ends!(deg);
    if (end > 0.7) return true;
    final along = p.rowP;
    if (look.strands == LowStrands.braids) {
      if (along < 1 - look.cut) return true;
      final u0 = p.col / look.lock;
      final u = (u0 - u0.floor() - 0.5).abs() * 2;
      return u < 0.93 && along < 1 - 0.12 * _hash(u0.floor(), 8);
    }
    final u = p.col / 7.5;
    final tooth = 1 - (u - u.floor() - 0.5).abs() * 2;
    // (Where the ends climb steeply the points would be cut into frames.)
    final climb = (m.hair.ends!(deg + 7.5) - m.hair.ends!(deg - 7.5)).abs();
    final deep =
        look.cut *
        (0.35 + 0.65 * _hash(u.floor(), 2)) *
        (1 - rSmooth(0.08, 0.3, climb));
    return along < 1 - deep * (1 - tooth);
  }

  // The skin under it: hair from its line up, the locks' shade.
  _Rgb underHair(_At p, _Rgb c, double l) {
    final deg = _Ps2Painter._wrap(p.col), h = p.rowP;
    final line = m.capLine(deg), look = hairLook;
    if (m.hair.shape!.puff == null) {
      var shade = 0.0;
      for (final d in const [-12.0, -4.0, 4.0, 12.0]) {
        final end = m.hair.ends!(deg + d);
        shade += rSmooth(end - 0.13, end + 0.01, h) / 4;
      }
      c = _mul(c, 1 - (look.short == null ? 0.24 : 0.06) * shade);
    } else {
      c = _mul(c, 1 - 0.16 * rSmooth(line - 0.12, line, h));
    }
    var grow = rSmooth(
      line - 0.05,
      line - 0.005,
      h + 0.02 * (_noise(deg * 0.5, 1) - 0.5),
    );
    if (look.fade && m.hair.shape!.plain == null) {
      // Shaved close round the back and the sides, up to the box.
      final low = rTab(const [
        55, 0.72, 70, 0.6, 80, 0.42, 92, 0.58, 106, 0.5, 125, 0.28, 180, 0.2, //
      ], deg.abs());
      grow = math.max(
        grow,
        rSmooth(low - 0.02, low + 0.2, h) *
            0.95 *
            rSmooth(50, 62, deg.abs()) *
            (0.8 + 0.2 * _noise(deg * 0.7, h * 40)),
      );
    }
    if (look.short case final t?) {
      final low = rTab(t, deg.abs()) + 0.025 * (_noise(deg * 0.4, 7) - 0.5);
      grow = math.max(
        grow,
        rSmooth(low - 0.035, low + 0.03, h) *
            (0.9 + 0.1 * _noise(deg * 0.5, h * 30)),
      );
    }
    var on = 0.6 + 0.3 * l;
    if (m.hair.shape!.plain != null) {
      on = plainShort(p) * (0.88 + 0.24 * _strand(deg * 1.6, 3 * h));
      if (look.fade && look.short != null) {
        // Clipped shorter and shorter down to its edge.
        final low = rTab(look.short!, deg.abs());
        final top = m.hair.ends!(deg);
        grow *= _lerpN(
          0.35,
          1,
          math.max(rSmooth(low, top - 0.04, h), rSmooth(62, 48, deg.abs())),
        );
      }
    }
    for (final (a0, h0, a1, h1) in look.razor) {
      // (A degree round is about a 170th of the head's height.)
      final px = deg / 170 - a0 / 170, py = h - h0;
      final bx = (a1 - a0) / 170, by = h1 - h0;
      final q = ((px * bx + py * by) / math.max(1e-6, bx * bx + by * by)).clamp(
        0.0,
        1.0,
      );
      final dx = px - bx * q, dy = py - by * q;
      grow *= rSmooth(0.009, 0.02, math.sqrt(dx * dx + dy * dy));
    }
    final roots =
        m.hair.shape!.plain == null ||
            m.wear.hair.own[ColorChannel.hairRoots] == null
        ? hairBrown
        : own(PartSlot.hair, ColorChannel.hairRoots);
    return _mix(c, _mul(roots, on), grow * look.stubble);
  }

  // ------------------------------------------------------------ hats

  _Rgb _hatColor(int n) {
    final part = m.wear.at(PartSlot.head)!;
    final ch = const [
      ColorChannel.hat,
      ColorChannel.hatAccent,
      ColorChannel.hatTrim,
    ][n];
    return part.own.containsKey(ch) ? own(PartSlot.head, ch) : _hatColor(0);
  }

  _Rgb hatAt(_At p) {
    final look = (m.wear.at(PartSlot.head)!.paint as LowHatPaint).look;
    final deg = _Ps2Painter._wrap(p.col), t = p.rowP;
    final name = p.sheet.name;
    var l = _Ps2Painter.lit(p) + 0.03;
    if (name.startsWith('piece')) return _pieceAt(p, l);
    if (const {
      LowHatStuff.jester,
      LowHatStuff.panels,
      LowHatStuff.melon,
      LowHatStuff.frog,
      LowHatStuff.trucker,
      LowHatStuff.topper,
      LowHatStuff.toadstool,
      LowHatStuff.fur,
      LowHatStuff.folk,
      LowHatStuff.cables,
      LowHatStuff.boonie,
      LowHatStuff.leopard,
      LowHatStuff.dress,
      LowHatStuff.tweed,
      LowHatStuff.hard,
      LowHatStuff.uniform,
      LowHatStuff.pleated,
      LowHatStuff.plain,
      LowHatStuff.camo,
    }.contains(look.stuff)) {
      return _funnyAt(look, p, deg, t, l);
    }
    if (look.stuff == LowHatStuff.cups) {
      if (name == 'crown') {
        // The arch: a padded band, a seam along each edge of its top.
        l += 0.06 * (_noise(t * 260, p.col * 9) - 0.5);
        if (p.col > 1 && p.col < 2) {
          l -= 0.22 * rBell((p.col - 1.5).abs() - 0.34, 0.05);
        } else {
          l *= 0.82;
        }
        return _mul(_hatColor(2), l);
      }
      if (t < 2.5) {
        // The cushion, dark where the shell stands on it.
        l += 0.05 * (_noise(p.col * 0.7, t * 20) - 0.5);
        return _mul(_hatColor(1), l * (t > 2 ? 0.55 : 1));
      }
      // The shell: hard and shiny, a pressed ring round its outer side.
      l += 0.1 * rBell(t - 3.9, 0.22) - 0.26 * rBell(t - 5.05, 0.09);
      if (t > 5.1) l += 0.05;
      return _mul(_hatColor(0), l * (0.8 + 0.2 * rSmooth(2.5, 3.1, t)));
    }
    final rad = deg * math.pi / 180;
    final hem = m.hat!.band > 0;
    // How far round from the front, in metres.
    final arc = rad * 0.085 * s;
    double stitch(double d) =>
        rBell(d, 0.0022) * (0.5 + 0.5 * math.cos(arc * 900));
    if (look.stuff == LowHatStuff.helmet) return _helmetAt(p, t, l);
    if (look.stuff == LowHatStuff.straw && !(name == 'crown' && t < -2)) {
      // (Plaits wound round and round, from the crown out over the brim.)
      final ring = name == 'crown' ? p.y / 0.0075 : t * 9.0;
      final f = ring % 1.0, n = ring.floor();
      final plait = math.sin(deg * 0.9 + n * 2.1);
      if (name == 'crown' && t >= 0 && t < 0.42) {
        l += 0.05 * math.cos(p.y * 2 * math.pi / 0.006);
        return _mul(_hatColor(1), l);
      }
      if (name == 'under') l = 0.68;
      l += 0.1 * plait - 0.24 * rBell(math.min(f, 1 - f), 0.14);
      return _mul(_hatColor(0), l);
    }
    if (name == 'brim' || name == 'under') {
      final top = name == 'brim';
      var c = _hatColor(top ? look.brimColor : look.underColor);
      l = top ? l : 0.72;
      // Rows of stitching round it.
      final rows = look.stuff == LowHatStuff.newsboy ? 2.0 : 6.0;
      l -= 0.09 * rBell((t * rows) % 1.0 - 0.5, 0.14);
      l -= 0.16 * rSmooth(0.12, 0, t);
      l += 0.07 * rSmooth(0.94, 1, t);
      l += 0.05 * (_noise(arc * 300, t * 30) - 0.5);
      return _mul(c, l);
    }
    if (name == 'knot') {
      final fold = _noise(p.col * 0.06, t * 3);
      return _mul(
        _hatColor(look.stuff == LowHatStuff.crochet ? 1 : 0),
        l * (0.7 + 0.4 * fold),
      );
    }
    // (Its inner edge, against the head.)
    if (hem ? (t < 1 || t > 2) : t < -2) return _mul(_hatColor(0), 0.4);
    switch (look.stuff) {
      case LowHatStuff.knit:
        // (The stripes lie a little lower behind, as its edge does.)
        final h = (p.y - f.chinY) / f.headH + 0.11 * (1 - math.cos(rad));
        final up = ((h - 0.72) / (m.hat!.peak - 0.74)).clamp(0.0, 1.0);
        var n = 0;
        if (t < 0) {
          n = look.turned;
        } else {
          for (final (to, colour) in look.stripes) {
            n = colour;
            if (up < to) break;
          }
        }
        final rib = 0.5 + 0.5 * math.cos(rad * (t < 0 ? 44 : 40));
        l *= 0.78 + 0.26 * rib;
        l += 0.05 * (_noise(arc * 260, p.y * 330) - 0.5);
        if (t >= 0 && m.hat!.turned > 0) {
          l -= 0.25 * rSmooth(0.1, 0, t);
        }
        l -= 0.14 * rSmooth(1.6, 2, t) * (1 - rib);
        var c = _mul(_hatColor(n), l);
        if (look.badge && t < 0) {
          final line = m.hatLine(deg) + m.hat!.turned * 0.5;
          final dy = p.y - (f.chinY + line * f.headH);
          final d = math.sqrt(arc * arc + dy * dy);
          c = _mix(c, _mul(_hatColor(1), 0.95), rSmooth(0.0125, 0.0112, d));
          c = _mul(c, 1 - 0.35 * rBell(d - 0.009, 0.0012));
        }
        return c;
      case LowHatStuff.cap || LowHatStuff.newsboy:
        final n = look.stuff == LowHatStuff.cap ? 6 : 8;
        final u = (deg / 360 * n + 100.5) % 1.0;
        final seam = math.min(u, 1 - u) * 2 * math.pi / n * 0.09;
        final close = rSmooth(2, 1.2, t);
        l -= 0.22 * rBell(seam, 0.0016) * close;
        l -= 0.1 * stitch(seam - 0.005) * close;
        l += 0.07 * (_fbm(arc * 40, p.y * 40) - 0.5);
        if (look.stuff == LowHatStuff.newsboy) {
          // It sags over its band.
          l +=
              0.16 * (_noise(deg * 0.09, t * 2.2) - 0.5) * rSmooth(1.8, 0.8, t);
          if (t < 0.12) l *= 0.82;
        } else {
          // The sweatband's seam; an eyelet in each panel.
          l -= 0.1 * stitch(t * 0.09 - 0.012);
          final e = math.sqrt(
            math.pow((u - 0.5) * 2 * math.pi / n * 0.07, 2) +
                math.pow((t - 1.12) * 0.05, 2),
          );
          l -= 0.4 * rSmooth(0.0042, 0.0026, e);
        }
        var c = _mul(_hatColor(0), l);
        if (t > 1.9) c = _mul(_hatColor(look.brimColor), l);
        if (look.backwards) {
          // The gap over the strap: the hair (or the head) through it.
          final d = math.sqrt(
            math.pow(deg / 25, 2) + math.pow((t - 0.17) / 0.4, 2),
          );
          if (t > 0.17 && d < 1) {
            c = _mul(hairBrown, 0.55 + 0.3 * _strand(deg, 1));
          } else if (t > 0.17 && d < 1.14) {
            c = _mul(c, 0.72);
          } else if (t <= 0.17 && deg.abs() < 26) {
            final hole = _box(
              (deg / 5.2) % 1.0 - 0.5,
              (t - 0.09) * 4,
              0,
              0,
              0.1,
              0.1,
            );
            c = _mul(_hatColor(look.brimColor), hole < 0 ? 0.45 : l);
          }
        }
        return c;
      case LowHatStuff.bucket:
        final u = (deg / 360 * 2 + 100.5) % 1.0;
        final seam = math.min(u, 1 - u) * math.pi * 0.09;
        l -= 0.2 * rBell(seam, 0.0016) * rSmooth(1.35, 1.2, t);
        l -= 0.2 * rBell(t - 1.0, 0.05) + 0.12 * rBell(t - 0.05, 0.05);
        l += 0.14 * (_fbm(arc * 34 + 3, p.y * 34) - 0.5);
        l += 0.05 * (_noise(arc * 330, p.y * 330) - 0.5);
        return _mul(_hatColor(0), l);
      case LowHatStuff.crochet:
        // Rings of open shells round the crown.
        final ring = t * 5.5, n = ring.floor();
        final a = (deg / (t > 1.4 ? 30 : 15) + (n.isOdd ? 0.5 : 0)) % 1.0 - 0.5;
        final b = ring - n - 0.5;
        final d = math.sqrt(a * a + b * b);
        final thread = rBell(d - 0.36, 0.1) + 0.8 * rBell(b.abs() - 0.5, 0.09);
        var c = _mix(
          _mul(_mix(hairBrown, _hatColor(0), 0.62), 0.8),
          _mul(_hatColor(0), l + 0.05),
          (0.25 + thread).clamp(0.0, 1.0),
        );
        // A bunch of flowers at one side.
        for (final (x, y, r) in const [
          (52.0, 0.28, 0.021),
          (72.0, 0.62, 0.018),
          (40.0, 0.7, 0.015),
        ]) {
          final dx = (deg - x) * math.pi / 180 * 0.09;
          final dy = (t - y) * 0.075;
          final q = math.sqrt(dx * dx + dy * dy) / r;
          final petal = 0.8 + 0.2 * math.cos(math.atan2(dy, dx) * 5);
          if (q < petal + 0.12) c = _mul(c, 0.72);
          if (q < petal) c = _mul(_hatColor(1), 0.8 + 0.25 * q);
          if (q < 0.26) c = _mul(_hatColor(2), 0.95);
        }
        return c;
      case LowHatStuff.bandana:
        l += 0.2 * (_noise(deg * 0.1, t * 1.4) - 0.5);
        var c = _hatColor(0);
        if (look.print) {
          // An all-over print of its own: diamonds in rows, dots between.
          final gx = arc / 0.023, gy = (hem ? t * 1.5 : p.y / 0.023);
          final row = gy.floor();
          final x = (gx + (row.isOdd ? 0.5 : 0)) % 1.0 - 0.5;
          final y = gy - row - 0.5;
          final d = x.abs() + y.abs();
          final on = math.max(
            rSmooth(0.05, 0.02, (d - 0.24).abs()),
            math.max(
              rSmooth(0.1, 0.06, d),
              rSmooth(0.09, 0.06, (x.abs() - 0.5).abs() + y.abs()),
            ),
          );
          c = _mix(c, _hatColor(1), 0.9 * on);
        }
        if (hem) l -= 0.18 * rBell((t - 1.5).abs() - 0.5, 0.05);
        return _mul(c, l);
      case LowHatStuff.terry:
        l += 0.24 * (_noise(arc * 420, p.y * 420) - 0.5);
        l -= 0.2 * rBell((t - 1.5).abs() - 0.5, 0.09);
        var c = _hatColor(0);
        if (look.stripes.isNotEmpty && (t - 1.5).abs() < 0.16) c = _hatColor(1);
        return _mul(c, l);
      case LowHatStuff.wound:
        return _woundAt(p, deg, t, l);
      case LowHatStuff.felt || LowHatStuff.canvas:
        return _feltAt(look, p, deg, t, l);
      case _:
        return _hatColor(0);
    }
  }
}
