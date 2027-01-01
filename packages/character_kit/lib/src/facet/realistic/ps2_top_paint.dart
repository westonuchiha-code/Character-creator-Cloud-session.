part of 'ps2_paint.dart';

// How the tops of `ps2_tops.dart` are painted: a cloth, what is woven or
// printed on it, and what is sewn on. The same rules run on over the
// sleeves, so nothing breaks at the shoulder.

/// What a top is made of.
enum LowTopCloth {
  jersey,
  fleece,
  ribbed,
  chunky,
  shiny,
  cotton,
  leather,

  /// Denim, washed.
  denim,

  /// Sports cloth, knitted in small holes.
  mesh,

  /// Long fur; velvet, its light along the folds' edges.
  fur,
  velvet,

  /// Corduroy, ribbed fine.
  cord,
}

/// What is woven in or printed all over ([LowTopLook.at] apart).
enum LowTopWeave {
  plain,

  /// Even stripes, wide ones, thin lines far apart, bands of four colours.
  stripes,
  wide,
  lines,
  bands,
  leaves,
  skulls,
  dots,
  camo,

  /// Two colours in slanting flashes out from the middle.
  flashes,

  /// A checked flannel; big diamonds in five colours; a marbled print.
  plaid,
  diamonds,
  swirl,

  /// Tie-dyed: a spiral of four colours, bleeding into the pale cloth.
  tieDye,

  /// Thin lines down it, wide apart.
  pins,

  /// Broken checks in two colours.
  houndstooth,

  /// Bright shapes scattered over it; a woven blanket's bands of stepped
  /// diamonds.
  shapes,
  blanket,

  /// Spattered with paint in three colours.
  splatter,

  /// Striped and knitted open, rows of holes in it.
  openKnit,

  // (`ps2_photo_paint.dart`'s.) Wide slanting stripes; small flowers and big
  // open ones; four colours in ripples; rows of splinters; fish; clouds;
  // little drawings; tweed, flecked; suns and rings; bands of zigzags;
  // pieces of cut paper.
  slant,
  flowers,
  tropic,
  ripples,
  shards,
  fish,
  clouds,
  doodles,
  spots,
  gingham,
  pinstripes,
  rainbow,
  brocade,
  tweed,
  sunburst,
  zigzags,
  cutPaper,

  /// Squares of two colours, turn about; rings linked in one another; a
  /// leopard's spots.
  checker,

  /// Patches of a cow's hide; diamonds with hearts and thin lines; our own
  /// unreadable brushed letters; tufted net like a pot scrubber; knitted
  /// squares; a snake's scales; odd scraps sewn together.
  /// Also a tiger's stripes, broad dry brushstrokes, squares with a skull
  /// in every other one.
  tiger,
  brush,
  skullSquares,
  hide,
  argyle,
  scrawl,
  scrub,
  squares,
  snake,
  scraps,
  mail,
  leopard,

  /// Sequins; an open knit of six-sided holes, lined; washed out in clouds;
  /// rows of eyes.
  sequins,
  honeycomb,
  washed,
  eyes,

  /// Crocheted squares: rounds of three colours, holes between the
  /// stitches, a plain top (the fourth colour) seen through them.
  crochet,
}

/// The one big picture on its chest (all our own).
enum LowTopPrint {
  none,
  star,
  sunset,
  comet,
  ball,
  waves,
  badge,

  /// A number, on the back too.
  /// A round face, all of the front: a star for an eye, a wink, a
  /// crooked grin with its tongue out.
  face,

  number,

  /// A teddy bear sitting; a cat's face.
  teddy,
  kitten,

  /// A name in thorns, too wild to read; a horned thing grinning in a
  /// bonfire; a round sign of two halves, dripping.
  thorns,
  bonfire,
  drips,

  /// A small horned doll; two ribbons.
  imp,
  twoBows,
}

/// What is sewn on.
enum LowTopSewn {
  /// Three buttons down from the collar; buttons all the way.
  placket,
  buttons,

  /// A chest pocket.
  pocket,

  /// A checked band round the hem.
  checkHem,

  /// Sleeves of net the skin shows through.
  sheerSleeves,

  /// Turned-up sleeves.
  rolled,

  /// Frills along its edge, and shirred cloth under them.
  frills,

  /// A white frilled bib top over it, its straps over the shoulders.
  bib,

  /// Two big patch pockets on the chest, metal press studs down the front.
  patches,

  /// Four big buttons down the front.
  bigButtons,

  /// A ribbon tied at the collar: two loops, two long ends.
  ribbon,

  /// A sailor's collar, square behind, striped along its edge as the hems
  /// are, a scarf tied under it.
  sailor,

  /// A knit's neck and hems striped in the second colour.
  knitTrim,

  /// A knit's neck in bands of the second colour, its hem too.
  cricket,

  /// Pieces of the second and third colours slanting across the chest and
  /// down the sleeves.
  chevrons,

  /// Its sides cut in the second colour.
  sidePanels,

  /// A flying suit's: a zip up the front, two slanting ones on the chest, a
  /// striped patch.
  flight,

  /// Tied in front: a knot and its two ends; a small bow of string.
  knot,
  bow,

  /// Bones in it like a corset's (laced behind), laced in front, or
  /// closed there with metal studs.
  bones,
  laces,
  busk,

  /// A corset over it, up to under the arms.
  corset,

  /// Long strands from under the chest; short ones round its top.
  fringe,
  fringeTop,

  /// Drawn up along its sides.
  ruched,

  /// Little metal stars round its band.
  charms,

  /// Its edge striped in two colours.
  stripedEdge,

  /// A jacket's: a zip up the front, two chest pockets with flaps, two
  /// slanting ones at the hips, a star sewn on the chest, wide pointed
  /// lapels, its ribs striped, colours set in blocks.
  zip,
  flaps,
  hipPockets,
  patch,
  lapels,
  stripedRibs,
  blocks,

  /// A suit jacket's: peaked lapels and a collar, one front over the other
  /// on two rows of buttons, pockets with flaps, a silk square, buttons at
  /// the wrists, a slit up the back.
  tailored,

  /// A denim jacket's: a yoke, two pointed pocket flaps, two seams from each
  /// slanting in to a waistband, all sewn in the second colour.
  trucker,

  /// Padded, sewn across in puffed bands.
  quilted,

  /// A sports shirt's: panels down its sides and along its shoulders,
  /// bands round its sleeves, a wedge in its neck.
  sporty,
}

/// How a top without a collar is cut away at the neck.
enum LowTopLine {
  none,
  scoop,
  vee,
  shoulders,

  // Off the shoulders and folded over in a deep band, a lace camisole seen
  // over it.
  foldover,

  // Without sleeves (`ps2_strap_paint.dart`): thin straps, thin straps
  // over a heart-shaped edge, that cut higher on wider straps, wide straps, high at the neck, open down the
  // front, tied behind the neck, that and tied in front, two triangles on
  // strings, no straps at all.
  cami,
  sweetheart,
  heart,
  tank,
  high,
  vest,
  halter,
  tieFront,
  strings,
  strapless,

  // Square in front, on wide straps (a pinafore's).
  square,

  // One wide strap, the other side with none.
  oneShoulder,

  // A butterfly's wings over the chest, on strings.
  butterfly,

  // A bat's wings; tongues of flame.
  bat,
  flames,

  // A round piece over the chest, on a wide band round the neck.
  disc,

  // Up to the neck behind, open in front (a jacket with no sleeves).
  waistcoat,
}

/// A top worn under a clear one: how it is cut and painted, and which of
/// the clear one's colours each of its own is.
class LowBeneath {
  const LowBeneath(
    this.cut,
    this.look, [
    this.colors = const {ColorChannel.top: ColorChannel.under},
  ]);
  final LowTop cut;
  final LowTopLook look;
  final Map<String, String> colors;
}

class LowTopLook {
  const LowTopLook({
    this.cloth = LowTopCloth.jersey,
    this.weave = LowTopWeave.plain,
    this.at = 0.03,
    this.print = LowTopPrint.none,
    this.sewn = const {},
    this.line = LowTopLine.none,
    this.folds = 1,
    this.bound = 0,
    this.over,
    this.sleeves,
    this.ring,
    this.collar,
    this.trims = const {},
    this.vee,
    this.beneath,
  });

  /// What else is sewn on it.
  final Set<LowTopTrim> trims;

  /// What is really worn under a clear one ([LowTopTrim.clear]): the body
  /// has this on, and the clear one is a see-through piece over it.
  final LowBeneath? beneath;

  /// Cut to a V over a shirt in [ColorChannel.under]: how low over the
  /// chest it ends (metres on her figure).
  final double? vee;
  final LowTopCloth cloth;
  final LowTopWeave weave;

  /// How far apart its stripes are (metres).
  final double at;
  final LowTopPrint print;
  final Set<LowTopSewn> sewn;
  final LowTopLine line;

  /// How deep its folds are.
  final double folds;

  /// How wide the edge bound in another colour is (metres).
  final double bound;

  /// The top seen where this one is open.
  final LowInner? over;

  /// Its sleeves and its collar in another of its colours.
  final String? sleeves, ring;

  /// Its turned-down collar's (and its cuffs'), when that is not the second
  /// one.
  final String? collar;
}

extension _TopPaint on _Ps2Painter {
  _Rgb _topColour(String ch) {
    final has = m.wear.at(PartSlot.top)!.own;
    return own(PartSlot.top, has.containsKey(ch) ? ch : ColorChannel.top);
  }

  // The cloth's colour [u] metres round and [v] metres down it.
  _Rgb _topWeave(LowTopLook w, double u, double v) {
    final main = _topColour(ColorChannel.top);
    final second = _topColour(ColorChannel.accent);
    final third = _topColour(ColorChannel.trim);
    final at = w.at * s;
    if (w.weave.index >= LowTopWeave.slant.index) {
      return _photoWeave(w.weave, u, v, at);
    }
    switch (w.weave) {
      case LowTopWeave.plaid || LowTopWeave.diamonds || LowTopWeave.swirl:
        return _coatWeave(w.weave, u, v, at);
      case LowTopWeave.plain:
        return main;
      case LowTopWeave.tieDye:
        // (Twisted up from the middle of the chest.)
        final y = v - 0.19 * s, r = math.sqrt(u * u + y * y);
        final bleed = _fbm(u * 24 + 2, v * 24) - 0.5;
        final arm = math.atan2(y, u) / (2 * math.pi) * 2 + r / 0.115;
        final t = (arm + 0.55 * bleed) % 1.0 * 4;
        final inks = [
          second,
          third,
          _topColour(ColorChannel.under),
          _topColour(ColorChannel.outer),
        ];
        final ink = inks[t.floor() % 4], k = t - t.floor();
        // (Pale where it was folded, in fine rays out from the middle.)
        final ray = _noise(arm * 9 + 4 * bleed, r * 30);
        final pale =
            rSmooth(0.3, 0.02, k) + rSmooth(0.72, 1.0, k) + 0.9 * (ray - 0.55);
        return _mix(ink, main, pale.clamp(0.0, 0.92));
      case LowTopWeave.houndstooth:
        // (A check with its corners drawn out along the slant.)
        final a = (u / at) % 1.0, b = (v / at) % 1.0;
        final dark = a < 0.5 && b < 0.5
            ? true
            : a >= 0.5 && b >= 0.5
            ? false
            : ((a - b) * 2) % 1.0 < 0.5;
        return dark ? second : main;
      case LowTopWeave.pins:
        final t = ((u.abs() / at) % 1.0 - 0.5).abs() * at;
        return _mix(main, second, 0.75 * rSmooth(0.0022, 0.0009, t));
      case LowTopWeave.stripes:
        final t = (v / at) % 1.0;
        return _mix(
          main,
          second,
          rSmooth(0.0, 0.07, t) * rSmooth(0.45, 0.38, t),
        );
      case LowTopWeave.wide:
        final t = (v / at) % 1.0;
        return _mix(
          main,
          second,
          rSmooth(0.0, 0.035, t) * rSmooth(0.5, 0.465, t),
        );
      case LowTopWeave.lines:
        // (Two thin lines of one colour, one of the other.)
        final t = (v / at) % 1.0;
        var c = main;
        if (t > 0.1 && t < 0.22) c = second;
        if (t > 0.3 && t < 0.36) c = third;
        return c;
      case LowTopWeave.bands:
        final t = (v / at) % 1.0;
        final fourth = _topColour(ColorChannel.under);
        return t < 0.34
            ? main
            : t < 0.56
            ? second
            : t < 0.8
            ? third
            : fourth;
      case LowTopWeave.leaves:
        // (Broad leaves lying every way, in two shades.)
        var c = main;
        const cell = 0.075;
        final i0 = (u / cell).floor(), j0 = (v / cell).floor();
        for (var i = i0 - 1; i <= i0 + 1; i++) {
          for (var j = j0 - 1; j <= j0 + 1; j++) {
            final a = _hash(i, j) * 2 * math.pi;
            final x0 = (i + 0.5 + 0.5 * (_hash(i + 7, j) - 0.5)) * cell;
            final y0 = (j + 0.5 + 0.5 * (_hash(i, j + 7) - 0.5)) * cell;
            final dx = u - x0, dy = v - y0;
            final along = (dx * math.cos(a) + dy * math.sin(a)) / 0.046;
            final off = (dy * math.cos(a) - dx * math.sin(a)) / 0.017;
            if (along.abs() >= 1) continue;
            final edge = 1 - along * along;
            if (off.abs() < edge) {
              c = _hash(j, i + 3) < 0.5 ? second : third;
              if (off.abs() < 0.1) c = _mul(c, 0.86);
            }
          }
        }
        return c;
      case LowTopWeave.skulls:
        const cell = 0.036;
        final j = (v / cell).floor();
        final x = u / cell + 0.5 * (j % 2), i = x.floor();
        final dx = (x - i - 0.5) * 2, dy = (v / cell - j - 0.5) * 2;
        final head = dx * dx / 0.3 + (dy + 0.12) * (dy + 0.12) / 0.26 < 1;
        final jaw = dx.abs() < 0.27 && dy > 0 && dy < 0.62;
        if (!head && !jaw) return main;
        final eye = math.pow(dx.abs() - 0.24, 2) + math.pow(dy + 0.05, 2);
        return eye < 0.026 ? main : second;
      case LowTopWeave.shapes:
        final fourth = _topColour(ColorChannel.under);
        return _printed(
          u,
          v,
          on: main,
          colours: [second, third, fourth, const (0.09, 0.09, 0.11)],
        );
      case LowTopWeave.openKnit:
        // (Two rows of holes a stripe, set over one another.)
        final row = (v / at * 2).floor();
        final x = (u / at * 1.7 + 0.5 * (row % 2)) % 1.0 - 0.5;
        final y = (v / at * 2) % 1.0 - 0.5;
        final hole = rSmooth(0.32, 0.2, math.sqrt(x * x + y * y));
        final c = (v / at / 2) % 1.0 < 0.5 ? main : second;
        return _mul(c, 1 - 0.42 * hole);
      case LowTopWeave.splatter:
        final inks = [second, third, _topColour(ColorChannel.under)];
        final i0 = (u / at).floor(), j0 = (v / at).floor();
        for (var k = 0; k < 9; k++) {
          final i = i0 + k % 3 - 1, j = j0 + k ~/ 3 - 1;
          final h = _hash(i, j), h2 = _hash(i + 19, j + 3);
          final x = u - (i + 0.2 + 0.6 * h) * at;
          final y = v - (j + 0.2 + 0.6 * h2) * at;
          final a = math.atan2(y, x), r = math.sqrt(x * x + y * y) / at;
          final ray = math.pow(
            0.5 + 0.5 * math.sin(a * (7 + (h * 4).floor()) + h2 * 20),
            3,
          );
          final long = 0.3 + 0.55 * _hash((a * 1.6).floor() + i * 5, j);
          final drop = (r - long * 0.95).abs() < 0.045 && ray > 0.75;
          if (r < (0.17 + 0.14 * h) + 0.3 * long * ray || drop) {
            return inks[((h * 7 + h2 * 11) % 3).floor()];
          }
        }
        return main;
      case LowTopWeave.blanket:
        // (Everything in steps, as threads go.)
        final fourth = _topColour(ColorChannel.under);
        const thread = 0.0052;
        final a = (u / thread).floor() * thread;
        final band = v / at, n = band.floor(), t = band - n;
        final step = ((t * 20).floor() + 0.5) / 20;
        if (t < 0.1 || t > 0.9) return third;
        if (t < 0.16 || t > 0.84) return fourth;
        final x = ((a / 0.062 + 100.5) % 1.0 - 0.5).abs() * 2;
        final high = (step - 0.5).abs() / 0.34;
        final d = x + high;
        if (d < 0.28) return third;
        if (d < 0.55) return n.isEven ? fourth : second;
        if (d < 0.8) return n.isEven ? second : fourth;
        if (d > 1.32) return n.isEven ? fourth : third;
        return main;
      case LowTopWeave.dots:
        final row = (v / at).floor();
        final dx = ((u / at + 0.5 * (row % 2)) % 1.0 - 0.5) * at;
        final dy = (v / at - row - 0.5) * at;
        final r = math.sqrt(dx * dx + dy * dy) / at;
        return _mix(main, second, rSmooth(0.36, 0.3, r));
      case LowTopWeave.camo:
        double blot(double k) => _fbm(u * 17 + k, v * 30 + k * 2);
        if (blot(3) > 0.6) return third;
        if (blot(11) > 0.52) return second;
        return blot(23) > 0.62 ? _mul(second, 0.55) : main;
      case LowTopWeave.flashes:
        final ax = u.abs() / s, y = (v - (f.neckY - f.chestY)) / s + 0.02;
        if (ax < 0.012) return second;
        final turn = math.atan2(-y, ax - 0.004) + 0.5 * ax;
        final t = (turn / 0.62 + 0.18) % 1.0;
        return t < 0.36 + 1.2 * ax ? main : second;
      default:
        return main;
    }
  }

  // The light on its cloth: its grain, its ribs, its shine.
  _Rgb _topCloth(LowTopLook w, _Rgb c, double u, double v, double l) {
    if (w.sewn.contains(LowTopSewn.quilted)) {
      final t = (v / s / 0.074) % 1.0, near = math.min(t, 1 - t);
      l += 0.17 * math.sin(t * math.pi * 2 + 0.5) * rSmooth(0, 0.12, near);
      l -= 0.34 * rBell(near, 0.035);
      l +=
          0.16 *
          rBell(near, 0.2) *
          (_noise(u / s * 90, (v / s / 0.074).roundToDouble() * 5) - 0.5);
    }
    switch (w.cloth) {
      case LowTopCloth.jersey || LowTopCloth.cotton:
        l *= 1 + 0.05 * (_noise(u * 420, v * 420) - 0.5);
      case LowTopCloth.denim:
        final wash = _fbm(u * 30, v * 19) - 0.5;
        final grain = _fbm(u * 260, v * 60) - 0.5;
        c = wash > 0
            ? _mix(c, (0.97, 0.985, 1), 0.35 * wash)
            : _mul(c, 1 + 0.35 * wash);
        l *= 1 + 0.16 * grain;
      case LowTopCloth.mesh:
        final j = (v / 0.0065).floor();
        final dx = (u / 0.0065 + 0.5 * (j % 2)) % 1.0 - 0.5;
        final dy = v / 0.0065 - j - 0.5;
        l *= 1.02 - 0.13 * rSmooth(0.34, 0.16, math.sqrt(dx * dx + dy * dy));
      case LowTopCloth.fur:
        // (Tufts lying down, one row over the next.)
        final turn = 5 * _noise(u * 7, v * 7);
        final lay = _noise(u * 210 + turn, v * 24) - 0.5;
        final tuft = _fbm(u * 46 + turn, v * 17) - 0.5;
        l += 0.36 * lay + 0.34 * tuft;
      case LowTopCloth.cord:
        l *= 1 + 0.1 * math.sin(u * 2 * math.pi / 0.0078);
        l *= 1 + 0.12 * (_fbm(u * 28, v * 12) - 0.5);
      case LowTopCloth.velvet:
        // (Deep where it faces you, bright where it turns away.)
        final t = ((l - 0.55) / 0.5).clamp(0.0, 1.0);
        final sheen = rSmooth(0.45, 0.75, _fbm(u * 18 + 9, v * 7));
        return _mix(_mul(c, 0.42 + 0.6 * t), (1, 0.97, 1), 0.2 * sheen * t);
      case LowTopCloth.fleece:
        l *= 1 + 0.09 * (_noise(u * 240, v * 240) - 0.5);
      case LowTopCloth.ribbed:
        l *= 1 + 0.085 * math.sin(u * 2 * math.pi / 0.014);
      case LowTopCloth.chunky:
        // (Knit stitches leaning in to each other, rib by rib.)
        final rib = u / 0.03, k = (rib % 1.0 - 0.5).abs() * 2;
        l *= 0.8 + 0.3 * (1 - k * k);
        l += 0.1 * math.sin((v / 0.02 + k * 0.7) * 2 * math.pi);
      case LowTopCloth.leather:
        // (Dark, with soft glints lying along its folds.)
        final glint = _fbm(u * 21 + 3, v * 5 + 2);
        final t = ((l - 0.5) / 0.5).clamp(0.0, 1.5);
        final shine = rSmooth(0.5, 0.8, glint) * math.min(1, t * t);
        return _mix(_mul(c, 0.5 + 0.5 * math.min(1, t)), (
          0.86,
          0.89,
          1,
        ), (0.05 * t * t + 0.24 * shine).clamp(0.0, 0.5));
      case LowTopCloth.shiny:
        // (Broad soft streaks of light, running with its folds.)
        final streak = _fbm(u * 24 + 3, v * 5) - 0.5;
        final t = ((l - 0.62) / 0.42 + 0.9 * streak).clamp(0.0, 1.0);
        return _mix(_mul(c, 0.45 + 0.5 * t), (1, 1, 1), 0.3 * t * t);
    }
    // (Dark cloth still shows its folds: a little of the light lies on it.)
    final lum = 0.3 * c.$1 + 0.59 * c.$2 + 0.11 * c.$3;
    final lift = 0.3 * rSmooth(0.3, 0.05, lum) * (l - 0.72).clamp(0.0, 0.5);
    final lit = _mul(c, l.clamp(0.3, 1.12));
    return (lit.$1 + lift, lit.$2 + lift, lit.$3 + lift * 1.1);
  }

  // The print at ([x], [y]) in its own units (1: half its size), or null.
  _Rgb? _topPrint(LowTopPrint w, double x, double y) {
    if (x.abs() > 1.5 || y.abs() > 1.4) return null;
    final a = _topColour(ColorChannel.accent);
    final b = _topColour(ColorChannel.trim);
    final r = math.sqrt(x * x + y * y);
    switch (w) {
      case LowTopPrint.none:
        return null;
      case LowTopPrint.teddy:
        return _teddy(x, y, a, b);
      case LowTopPrint.kitten:
        return _kitten(x, y, a, b);
      case LowTopPrint.thorns:
        return _thorns(x, y, a, b);
      case LowTopPrint.bonfire:
        return _bonfire(x, y, a, b, _topColour(ColorChannel.outer));
      case LowTopPrint.drips:
        return _dripping(x, y, a, b);
      case LowTopPrint.imp:
        return _imp(x, y, a, b);
      case LowTopPrint.twoBows:
        return _twoBows(x, y, a);
      case LowTopPrint.number:
        // (Six, four: square strokes, their corners cut, an edge round.)
        var d = double.infinity;
        for (final (cx, cy, w, h) in const [
          (-0.86, 0.0, 0.15, 1.0),
          (-0.22, -0.42, 0.15, 0.58),
          (-0.54, 0.85, 0.47, 0.15),
          (-0.54, 0.02, 0.47, 0.15),
          (-0.54, -0.85, 0.47, 0.15),
          (0.24, 0.42, 0.15, 0.58),
          (0.88, 0.0, 0.15, 1.0),
          (0.56, -0.02, 0.47, 0.15),
        ]) {
          d = math.min(d, _box(x, y, cx, cy, w, h));
        }
        if (x < 0) d = math.max(d, (x + 0.54).abs() + y.abs() - 1.33);
        return d < 0
            ? a
            : d < 0.09
            ? b
            : null;
      case LowTopPrint.face:
        y -= 0.16;
        final star = _poly(
          [
            for (var i = 0; i < 10; i++) ...[
              -0.42 + (i.isEven ? 0.27 : 0.12) * math.sin(i * math.pi / 5),
              0.32 + (i.isEven ? 0.27 : 0.12) * math.cos(i * math.pi / 5),
            ],
          ],
          x,
          y,
        );
        if (star < 0) return a;
        // (The wink: an arch.)
        final wx = x - 0.42, wy = y - 0.2 - 0.17 * (1 - wx * wx / 0.05);
        if (wx.abs() < 0.24 && wy.abs() < 0.055) return a;
        final my = -0.2 - 0.2 * (1 - x * x / 0.36) + 0.1 * x;
        if (x.abs() < 0.66 && (y - my).abs() < 0.05) return a;
        final tx = (x - 0.22) / 0.15, ty = (y - my + 0.1) / 0.2;
        if (y < my && tx * tx + ty * ty < 1) {
          return tx.abs() < 0.12 && ty > -0.4 ? _mul(b, 0.75) : b;
        }
        return null;
      case LowTopPrint.star:
        final d = _poly(
          [
            for (var i = 0; i < 10; i++) ...[
              (i.isEven ? 1.05 : 0.48) * math.sin(i * math.pi / 5),
              (i.isEven ? 1.05 : 0.48) * math.cos(i * math.pi / 5),
            ],
          ],
          x,
          y,
        );
        if (d > 0.03) return null;
        return d > -0.09 ? b : a;
      case LowTopPrint.sunset:
        // (The sun going down behind bars of itself, a line of sea.)
        if (y < -0.55) {
          final sea = y > -0.72 && x.abs() < 1.3 || y < -0.84 && y > -0.95;
          return sea && x.abs() < 1.3 ? b : null;
        }
        if (r > 1) return null;
        final slit = y < 0.25 && ((y + 0.55) / 0.27) % 1.0 < 0.3;
        return slit ? null : _mix(b, a, rSmooth(-0.5, 0.7, y));
      case LowTopPrint.comet:
        final hx = x - 0.42, hy = y - 0.4;
        final head = math.sqrt(hx * hx + hy * hy);
        if (head < 0.42) return head < 0.27 ? b : a;
        // (Three tails.)
        for (final (off, end) in const [
          (0.3, 0.75),
          (0.0, 1.1),
          (-0.3, 0.75),
        ]) {
          final cx = 0.42 + off * 0.7, cy = 0.4 - off * 0.7;
          final d = _seg(x, y, cx, cy, cx - end, cy - end);
          if (d < 0.085) return off == 0 ? b : a;
        }
        for (final (sx, sy) in const [(-0.75, 0.65), (0.75, -0.55)]) {
          final dx = (x - sx).abs(), dy = (y - sy).abs();
          if (math.sqrt(dx) + math.sqrt(dy) < 0.45) return b;
        }
        return null;
      case LowTopPrint.ball:
        if (r < 0.62) {
          final seam =
              x.abs() < 0.05 ||
              y.abs() < 0.05 ||
              ((x.abs() - 0.78).abs() < 0.42 &&
                  (math.sqrt(math.pow(x.abs() - 0.85, 2) + y * y) - 0.5).abs() <
                      0.045);
          return seam ? null : a;
        }
        // (Three speed bars each side.)
        for (final (h, end) in const [(0.3, 1.2), (0.0, 1.4), (-0.3, 1.2)]) {
          if ((y - h).abs() < 0.085 && x.abs() > 0.78 && x.abs() < end) {
            return b;
          }
        }
        return null;
      case LowTopPrint.waves:
        for (final (h, c) in [(0.45, a), (0.0, b), (-0.45, a)]) {
          final t = (x / 0.66) % 1.0;
          final z = h + 0.32 * ((t - 0.5).abs() * 2 - 0.5);
          if (x.abs() < 1.1 && (y - z).abs() < 0.15) return c;
        }
        return null;
      case LowTopPrint.badge:
        // (An arch of blocks over a shield.)
        final cy = y + 0.75, arc = math.sqrt(x * x + cy * cy);
        final ang = math.atan2(x, cy);
        if (arc > 1.3 && arc < 1.75 && ang.abs() < 0.78) {
          if (((ang + 0.78) / 0.26) % 1.0 < 0.16) return null;
          return arc > 1.37 && arc < 1.68 ? a : b;
        }
        final d = _poly(
          const [
            -0.5, 0.35, 0.5, 0.35, 0.5, -0.35, 0, -0.95, -0.5, -0.35, //
          ],
          x,
          y,
        );
        if (d > 0) return null;
        if (d > -0.09) return b;
        return (x + y).abs() < 0.13 ? b : a;
    }
  }

  // How high its hem is.
  double get _topHemY =>
      m.sheets.firstWhere((s) => s.name == 'trunk').rowP[m.marks['hem']!];

  // How far below its neck's line a place is (above it: skin).
  double _topLine(LowTopLook w, _At p) {
    final front = p.nz > 0;
    final sh = f.shoulderY, ch = f.chestY, ax = p.x.abs() / s;
    // (Beside the neck its edge runs on over the top of the shoulder, front
    // to back.)
    double over(double edge, double at, double k) =>
        math.max(at, p.y) + (ax - edge) * k * s;
    final y = switch (w.line) {
      LowTopLine.none => p.row < 0.2 ? p.y - 1 : double.infinity,
      LowTopLine.scoop =>
        ax > 0.093
            ? over(0.093, front ? ch + 0.167 : sh + 0.05 - 0.022 * s, 1)
            : front
            ? ch +
                  (0.052 + 0.115 * (1 - math.sqrt(1 - math.pow(ax / 0.093, 3))))
            : sh -
                  0.022 * s +
                  0.05 * (1 - math.sqrt(1 - math.pow(ax / 0.093, 3))),
      LowTopLine.vee =>
        ax > 0.078
            ? over(0.078, front ? ch + 0.1685 * s : sh + 0.0272 * s, 1.8)
            : front
            ? ch + 0.032 * s + 1.75 * ax * s
            : sh - 0.004 * s + 0.4 * ax * s,
      LowTopLine.shoulders => sh - 0.058 * s + 0.008 * s * math.cos(ax * 20),
      LowTopLine.foldover =>
        sh - 0.056 * s - (front ? 0.066 : 0.012) * s * rBell(ax, 0.06),
      _ => p.y + _strapAt(w.line, p).$1,
    };
    return y - p.y;
  }

  // The light on her chest through cloth, where her chest is
  // (`ps2ClothBust`): soft over each side, the shade round under each and
  // between the two. [tight]: how close the cloth is (0-1).
  double _herChest(_At p, double tight) {
    final ax = p.x.abs() / s, dy = (p.y - f.chestY) / s - ps2BustLift;
    final ex = (ax - 0.063) / 0.058;
    final fold = dy + 0.068 - 0.02 * ex * ex;
    return (0.05 + 0.08 * tight) * rBell(ex, 0.8) * rBell(dy - 0.012, 0.036) -
        (0.09 + 0.06 * tight) *
            rBell(fold, fold > 0 ? 0.024 : 0.034 - 0.018 * tight) *
            rSmooth(1.35, 0.75, ex.abs()) -
        (0.02 + 0.06 * tight) * rBell(ax, 0.016) * rBell(dy + 0.012, 0.045);
  }

  // The trousers (or the skin) under its hem.
  _Rgb _belowTop(LowTopLook w, _At p, double hem) {
    if (suit(p) case final c?) return c;
    if (_hanging(w, p) case final c?) return c;
    final c = _underTop(w, p, hem);
    final shade = _hangShade(w, p);
    return shade == 0 ? c : _mul(c, 1 - shade);
  }

  _Rgb _underTop(LowTopLook w, _At p, double hem) {
    final cut = m.top.shape!;
    if (cut.hem == LowTopHem.tucked) {
      // (Going in at the belt, not a line of skin.)
      if (p.row < hem + 1) {
        return _mul(own(PartSlot.top, ColorChannel.top), 0.5);
      }
      if (jeans._under case final under?) {
        return _wearing(under, p, bareLight(p));
      }
      return trunkBare(p, null);
    }
    final edge = own(PartSlot.top, ColorChannel.top);
    if (w.line == LowTopLine.strings ||
        _backless.contains(w.line) ||
        w.line == LowTopLine.disc) {
      return trunkBare(p, null);
    }
    if (!m.overHips) {
      if (p.row < hem + 1) return _mul(edge, 0.3);
      return _mul(
        trunkBare(p, null),
        1 - 0.28 * rSmooth(hem + 1.7, hem + 1, p.row),
      );
    }
    var from = hem;
    if (cut.tail) {
      var white = _topColour(ColorChannel.under);
      if (w.sewn.contains(LowTopSewn.patches)) {
        // (A striped shirt.)
        final t = (_TrouserPaint._across(p) / 0.017) % 1.0;
        if (t < 0.42) white = _topColour(ColorChannel.outer);
      }
      final low = m.marks['low']! + 0.0;
      if (p.row < hem + 1) return _mul(white, 0.4);
      if (p.row <= low) {
        final d = p.row - hem - 1;
        return _mul(
          white,
          (_Ps2Painter.lit(p) + 0.03 - 0.3 * rSmooth(0.6, 0, d)).clamp(
            0.3,
            1.05,
          ),
        );
      }
      from = low;
    }
    final gap = p.nz > 0 ? _coatGap(p) - p.x.abs() : -1.0;
    if (gap > 0 && p.row < from + 1) return _behindFringe(p);
    final hung = w.sewn.contains(LowTopSewn.fringe) || gap > 0;
    if (hung && p.row < from + 1) return _behindFringe(p);
    if (p.row < from + 1) return _mul(edge, 0.35);
    final c = jeansHips(p, f.hipsY + 0.02, belt: false);
    final shade = hung ? 0.14 : 0.36;
    return _mul(c, 1 - shade * rSmooth(from + 2, from + 1, p.row));
  }

  _Rgb topTrunk(LowTopLook w, _At p) {
    final cut = m.top.shape!;
    if (cut.sleeve == 0 && cut.neck != LowNeck.open) {
      // (No sleeves under a collar or a hood: bound armholes, the shoulder's
      // skin outside them.)
      const soft = 0.0021;
      final d = _armholeAt(p);
      if (d < soft) {
        final skin = skinLit(skinLight(p) - 0.14 * rSmooth(0.012, 0, -d));
        if (d <= -soft) return skin;
        return _mix(skin, _topAt(w, p), rSmooth(-soft, soft, d));
      }
      if (d < 0.0085) {
        final rim = _topColour(ColorChannel.top);
        final dark = _Ps2Painter.crease(d - 0.0075, 0.002, 0.2);
        return _mul(rim, _Ps2Painter.lit(p) + 0.06 + dark);
      }
    }
    if (p.row > m.marks['hem']! || !_strapCuts.containsKey(w.line)) {
      return _topAt(w, p);
    }
    // (Soft where it ends on the skin: thin straps are only a few of the
    // picture's dots wide.)
    const soft = 0.0021;
    final (down, _) = _strapAt(w.line, p);
    if (down > soft) return _topAt(w, p);
    if (_hanging(w, p) case final c?) return c;
    final skin = skinLit(
      skinLight(p) - 0.12 * rSmooth(0.012, 0, -down) - _hangShade(w, p),
    );
    final bare = _netSkin(w, p, skin);
    if (down < -soft) return bare;
    return _mix(bare, _topAt(w, p), rSmooth(-soft, soft, down));
  }

  // ([coat]: what is worn open, even where it is not.)
  _Rgb _topAt(LowTopLook w, _At p, {bool coat = false}) {
    final cut = m.top.shape!;
    final hem = m.marks['hem']! + 0.0;
    if (p.row > hem) return _belowTop(w, p, hem);
    if (_hanging(w, p) case final c?) return c;
    if (w.over != null && p.nz > 0 && !coat) {
      // (Soft at its edge, only a few of the picture's dots.)
      const soft = 0.0024;
      final into = _coatGap(p) - p.x.abs();
      if (into > -soft && _coatGap(p) > 0) {
        final open = _coatOpen(w, p, into);
        if (into > soft) {
          _filmCover = 0;
          return open;
        }
        return _mix(_topAt(w, p, coat: true), open, rSmooth(-soft, soft, into));
      }
    }
    final nk = f.neckY, sh = f.shoulderY, ch = f.chestY, sp = f.spineY;
    final front = p.nz > 0, ax = p.x.abs();
    final deg = _Ps2Painter._wrap(p.col);
    // (Thin lines go by the figure's own columns: straight down it, however
    // round it is.)
    final u = w.weave == LowTopWeave.pins
        ? deg * 0.0028
        : _TrouserPaint._across(p) * (p.x < 0 ? -1 : 1);
    final v = nk - p.y;
    final has = w.sewn.contains;
    var c = _photoBase(w, p, _topWeave(w, u, v));
    var l = _Ps2Painter.lit(p) + 0.03;

    // The neck.
    if (cut.neck == LowNeck.open) {
      final cuts = _strapCuts.containsKey(w.line);
      final (down, strap) = cuts
          ? _strapAt(w.line, p)
          : (_topLine(w, p), false);
      if (!cuts && down < 0) {
        final near = -down;
        if (w.line == LowTopLine.foldover) {
          return _laceCami(p, near);
        }
        final skin = skinLit(skinLight(p) - 0.12 * rSmooth(0.012, 0, near));
        return w.trims.contains(LowTopTrim.netUnder)
            ? _netOver(skin, u, v, l)
            : skin;
      }
      if (cuts) {
        // (Its bound edge; its straps are of the same.)
        final edge = w.bound * s;
        if (strap || down < edge) {
          if (w.bound > 0) c = _topColour(ColorChannel.trim);
          if (has(LowTopSewn.stripedEdge)) {
            final t = ((p.x.abs() + p.y) / 0.0165) % 1.0;
            if (t < 0.5) c = _topColour(ColorChannel.under);
          }
          l += strap ? 0.02 : 0;
          if (strap) return _topCloth(w, c, u, v, l);
        }
        l += w.bound > 0
            ? _Ps2Painter.crease((down - edge).abs(), 0.002, 0.14)
            : _Ps2Painter.crease((down - 0.006).abs(), 0.002, 0.1);
      } else if (down < (w.line == LowTopLine.vee ? 0.018 : 0.009) &&
          !has(LowTopSewn.sailor) &&
          !has(LowTopSewn.knitTrim) &&
          !has(LowTopSewn.cricket) &&
          w.line != LowTopLine.foldover &&
          w.line != LowTopLine.shoulders) {
        c = _mix(c, _topColour(ColorChannel.accent), 1);
        l -= down > 0.0075 && w.line == LowTopLine.scoop ? 0.1 : 0;
      }
    } else if (p.row < 2) {
      final accent = w.ring != null
          ? _coatRing(w, p)
          : cut.neck == LowNeck.collar
          ? _topColour(w.collar ?? ColorChannel.accent)
          : _topColour(ColorChannel.top);
      if (p.row < 1) {
        final inside = cut.tail && cut.neck == LowNeck.crew
            ? _topColour(ColorChannel.under)
            : accent;
        return _mul(inside, 0.5 + 0.3 * p.row);
      }
      l += _Ps2Painter.crease((p.row - 1.9).abs() * 0.02, 0.003, 0.25);
      if (cut.neck == LowNeck.collar) {
        // (Open at the throat.)
        if (front && ax < 0.012 * s && !_shut(w)) return skinLit(0.72);
        return _mul(accent, l.clamp(0.3, 1.1));
      }
      if (cut.neck == LowNeck.roll) {
        l += _Ps2Painter.crease((p.row - 1.5).abs() * 0.03, 0.004, 0.14);
      }
      final rib = 0.95 + 0.05 * math.cos(deg * math.pi / 180 * 60);
      return _mul(
        w.cloth == LowTopCloth.shiny ? _mul(accent, 0.85) : accent,
        (l * rib - 0.02).clamp(0.3, 1.1),
      );
    }

    // Folds: long soft ones from the shoulders and the chest, in to the
    // armpits, and gathered where a band or the belt draws it in.
    final k = w.folds;
    l += 0.17 * k * (_fbm(p.x * 10 + (front ? 0 : 5), p.y * 2.6) - 0.5);
    l +=
        0.07 *
        k *
        math.sin(deg * 0.2 + 4 * _noise(deg * 0.02, 7)) *
        rSmooth(hem - 0.2, hem - 2.2, p.row) *
        rSmooth(sp + 0.06, sp - 0.08, p.y);
    for (final sx in const [1.0, -1.0]) {
      final d = _seg(p.x, p.y, sx * 0.17, sh - 0.12, sx * 0.05, sp + 0.02);
      l += _Ps2Painter.crease(d, 0.024, 0.045 * k) * (front ? 1 : 0.6);
    }
    if (f.female && front) {
      // (Shiny cloth throws every shade back twice over.)
      l += w.cloth == LowTopCloth.shiny
          ? 0.5 * _herChest(p, 0)
          : _herChest(p, rSmooth(0.014, 0.004, cut.ease));
    }
    l -=
        0.2 *
        rSmooth(0.75, 1.02, ax / (f.shoulderX + 0.03)) *
        rSmooth(sp - 0.05, ch, p.y) *
        rSmooth(sh - 0.02, sh - 0.1, p.y);
    final up = hem - p.row;
    if (cut.hem != LowTopHem.open && !(cut.suit && m.suited)) {
      final pull = rSmooth(cut.hem == LowTopHem.tucked ? 1.4 : 2.4, 0.6, up);
      l += 0.1 * pull * math.sin(deg * 0.32 + 5 * _noise(deg * 0.03, 11));
    }

    // Its print.
    final number = w.print == LowTopPrint.number;
    if (w.print != LowTopPrint.none && (front || number)) {
      // (Off the shoulders: lower and a little smaller, clear of the edge.)
      final off = w.line == LowTopLine.shoulders;
      final size = (off ? 0.08 : (number && !front ? 0.105 : 0.09)) * s;
      final cy = ch - ((f.female ? 0.004 : 0.016) + (off ? 0.028 : 0)) * s;
      final x = front ? p.x : -p.x;
      final ink = _topPrint(w.print, x / size, (p.y - cy) / size);
      if (ink != null) {
        c = ink;
        l = 0.96 + 0.45 * (l - 0.96);
      } else if (w.weave == LowTopWeave.washed) {
        // (A print sits on plain cloth: the wash fades out round it.)
        final far = math.sqrt(x * x + math.pow(p.y - cy, 2)) / size;
        c = _mix(_topColour(ColorChannel.top), c, rSmooth(1.0, 1.5, far));
      }
    }

    // What is sewn on.
    if (cut.neck == LowNeck.collar &&
        front &&
        !has(LowTopSewn.lapels) &&
        !has(LowTopSewn.tailored)) {
      // The collar's points, turned down over the chest.
      final wing = _poly(
        [
          0.008, nk - 0.032 * s, 0.05 * s, nk + 0.012, 0.088 * s, //
          nk - 0.022 * s, 0.05 * s, nk - 0.08 * s,
        ],
        ax,
        p.y,
      );
      if (wing < 0) {
        c = _topColour(w.collar ?? ColorChannel.accent);
        l = _Ps2Painter.lit(p) + 0.05;
        l += _Ps2Painter.crease((wing + 0.006).abs(), 0.0022, 0.1);
      } else if (wing < 0.012) {
        l -= 0.22 * (1 - wing / 0.012);
      }
      // (The skin in its opening.)
      final throat = nk - 0.05 * s;
      if (w.over == null &&
          !_shut(w) &&
          wing > 0 &&
          p.y > throat &&
          ax < (p.y - throat) * 0.55) {
        return skinLit(0.82);
      }
    }
    final all = has(LowTopSewn.buttons);
    if (has(LowTopSewn.sporty)) (c, l) = _sporty(w, p, c, l);
    if (w.over != null || w.ring != null) (c, l) = _coatSewn(w, p, c, l);
    if (front && (all || has(LowTopSewn.placket)) && _coatGap(p) == 0) {
      final from = nk - 0.05 * s, to = all ? -1.0 : ch + 0.012 * s;
      if (p.y < from && p.y > to) {
        final x = p.x + 0.004;
        l += _Ps2Painter.crease((x.abs() - 0.013).abs(), 0.0025, 0.2);
        if (!all && (p.y - to).abs() < 0.003) l -= 0.15;
        final step = (all ? 0.075 : 0.036) * s;
        final t = ((from - p.y) / step) % 1.0 - 0.5;
        if (x * x + math.pow(t * step, 2) < 0.000024 && x.abs() < 0.013) {
          c = _topColour(ColorChannel.under);
          l = 1.02;
        }
      }
    }
    (c, l) = _moreSewn(w, p, c, l, u, up);
    (c, l) = _photoSewn(w, p, c, l, u, up);
    if (front && has(LowTopSewn.pocket)) {
      final d = _poly(
        [
          -0.036, 0.03, 0.036, 0.03, 0.036, -0.036, 0, -0.046, -0.036, //
          -0.036,
        ],
        p.x - 0.085 * s,
        p.y - ch - 0.012 * s,
      );
      l += _Ps2Painter.crease(d.abs(), 0.003, 0.18);
    }
    if (has(LowTopSewn.checkHem) && up < 0.6) {
      final t = up * 6 / 0.6;
      if (t < 4) {
        final on = (u / 0.011).floor() + (t / 2).floor();
        c = on.isEven
            ? _topColour(ColorChannel.trim)
            : _topColour(ColorChannel.top);
      }
    }
    if (has(LowTopSewn.frills)) {
      // Shirred: rows of small gathers, a frill at its top and its hem.
      final ends = math.min(_topLine(w, p), up * 0.05);
      final wave = math.sin(u * 2 * math.pi / 0.021 + 3 * _noise(u * 40, 2));
      if (ends < 0.026) {
        l += 0.13 * wave - 0.14 * rBell(ends - 0.026, 0.004);
      } else {
        l += 0.05 * wave + 0.05 * math.sin(p.y * 2 * math.pi / 0.0105);
      }
    }
    if (has(LowTopSewn.fringe)) {
      final from = _upTo(-0.055);
      if (p.y < from) {
        final to = _topHemY + 0.012;
        return _fringe(c, p, u, from, to, l, () => _behindFringe(p));
      }
      l += _Ps2Painter.crease((p.y - from - 0.004).abs(), 0.003, 0.2);
    }
    if (has(LowTopSewn.fringeTop)) {
      final from = _upTo(0.05), to = _upTo(-0.03);
      final under = _topCloth(
        w,
        c,
        u,
        v,
        l - 0.2 * rSmooth(to - 0.05, to, p.y),
      );
      if (p.y > to - 0.03) {
        return _fringe(c, p, u, from, to, l + 0.08, () => under);
      }
      l -= 0.2 * rSmooth(to - 0.05, to, p.y);
    }
    if (has(LowTopSewn.corset)) {
      // (Up to under the arms, in a soft point between.)
      final edge = _upTo(
        0.012 + (front ? 0.03 * rBell(ax / s - 0.075, 0.035) : 0),
      );
      final over = edge - p.y;
      if (over > 0) {
        (c, l) = _corset(w, p, u, _topColour(ColorChannel.accent), l);
        l += _Ps2Painter.crease((over - 0.006).abs(), 0.002, 0.16);
      } else {
        l -= 0.16 * rSmooth(-0.014, 0, over);
      }
    } else if (has(LowTopSewn.bones)) {
      (c, l) = _corset(w, p, u, c, l);
    }
    if (has(LowTopSewn.ruched)) {
      final side = rSmooth(0.4, 0.95, p.nx.abs());
      l +=
          (0.04 + 0.1 * side) *
          math.sin(p.y * 2 * math.pi / 0.017 + 4 * _noise(u * 18, p.y * 9)) *
          rSmooth(ch, ch - 0.05, p.y);
    }
    if (has(LowTopSewn.charms)) {
      final y = p.y - _upTo(-0.046);
      l += _Ps2Painter.crease((y - 0.018 * s).abs(), 0.002, 0.16);
      final cell = 0.052 * s, x = ((u / cell + 0.5) % 1.0 - 0.5) * cell;
      final d = _poly(
        [
          for (var i = 0; i < 10; i++) ...[
            (i.isEven ? 1.0 : 0.46) * math.sin(i * math.pi / 5),
            (i.isEven ? 1.0 : 0.46) * math.cos(i * math.pi / 5),
          ],
        ],
        x / 0.0125,
        y / 0.0125,
      );
      if (d < 0) {
        c = _topColour(ColorChannel.trim);
        l = 0.8 + 0.3 * rSmooth(-0.6, 0.6, (x + y) / 0.0125);
      } else {
        l -= 0.14 * rSmooth(0.3, 0, d);
      }
    }
    l -= _hangShade(w, p);
    if (has(LowTopSewn.knot) && front) {
      // (Drawn in to its knot.)
      final dx = ax, dy = p.y - _upTo(-0.046);
      final r = math.sqrt(dx * dx + dy * dy), a = math.atan2(dy, dx);
      l += 0.12 * math.sin(a * 13 + 1) * rSmooth(0.085 * s, 0.02 * s, r);
    }
    if (has(LowTopSewn.bib)) {
      final on = _bib(p, u, up);
      if (on != null) return on;
    }
    if (cut.hem == LowTopHem.gathered) {
      final band = m.marks['band']! + 0.0;
      if (p.row >= band) {
        l *= 0.93 + 0.07 * math.cos(deg * math.pi / 180 * 56);
        l -= 0.04;
        if (has(LowTopSewn.stripedRibs)) {
          c = _ribStripe((p.row - band) / (hem - band));
        } else if (m.wear
                .at(PartSlot.top)!
                .own
                .containsKey(ColorChannel.trim) &&
            w.ring == null &&
            w.weave == LowTopWeave.plain &&
            w.print == LowTopPrint.none) {
          c = _topColour(ColorChannel.trim);
        }
      }
      l += _Ps2Painter.crease((p.row - band).abs() * 0.05, 0.004, 0.2);
    } else if (cut.hem == LowTopHem.open && !has(LowTopSewn.frills)) {
      l += _Ps2Painter.crease((up - 0.16).abs() * 0.07, 0.003, 0.14);
    }
    l += (shoulderLight(p) + 0.03 - l) * _Ps2Painter.atShoulder(p);
    final cloth = _topCloth(
      w,
      c,
      w.line == LowTopLine.foldover ? _foldRib(p, u) : u,
      v,
      l,
    );
    if (w.trims.contains(LowTopTrim.clear)) {
      final turn = 1 - p.nz.abs();
      if (_asFilm) return _filmTop(w, c, cloth, u, p.y, turn, l);
      return _photoClear(w, _photoUnder(w, p), c, cloth, u, p.y, turn, l);
    }
    return cloth;
  }

  // The white bib top: ruffled round its low neck and its straps, drawn
  // in at the waist, a short skirt to it.
  _Rgb? _bib(_At p, double u, double up) {
    final white = _topColour(ColorChannel.under);
    final ch = f.chestY, ax = p.x.abs();
    final front = p.nz > 0;
    final top = front ? ch + 0.05 * s : ch + 0.06 * s;
    final strap = (ax - 0.092 * s).abs();
    final on = p.y > top ? strap - 0.016 * s : p.y - top;
    if (p.row < 2 || on > 0.011) return null;
    final frill = on > -0.013;
    // (Along the strap: up the front, over the shoulder and down again.)
    final along = p.y + (front ? -p.z : p.z);
    final wave = math.sin((p.y > top ? along : u) * 2 * math.pi / 0.017);
    if (on > 0.004 * wave + 0.005) return null;
    var l = _Ps2Painter.lit(p) + 0.05;
    l += frill ? 0.12 * wave : 0.12 * (_fbm(u * 26, p.y * 7) - 0.5);
    l -= 0.14 * rBell(on + 0.014, 0.003);
    final waist = f.spineY + 0.012 * s;
    l += _Ps2Painter.crease((p.y - waist).abs(), 0.005, 0.2);
    l += 0.1 * math.sin(u * 2 * math.pi / 0.026) * rBell(p.y - waist, 0.045);
    if (front && ax < 0.006 && p.y < top) {
      final t = ((top - p.y) / (0.032 * s)) % 1.0;
      l -= (t - 0.5).abs() < 0.16 ? 0.25 : 0.05;
    }
    return _mul(white, l.clamp(0.4, 1.06));
  }

  _Rgb topArm(LowTopLook w, _At p) {
    final cut = m.top.shape!;
    if (cut.sleeve == 0) return armBare(p);
    final has = w.sewn.contains;
    final psi = p.col % 360, t = p.rowP;
    final last = p.sheet.rows - 2.0;
    final short = cut.sleeve < 1.9;
    final hem = short ? m.marks['sleeve']! + 0.0 : last;
    if ((w.line == LowTopLine.shoulders || w.line == LowTopLine.foldover) &&
        _topLine(w, p) < 0) {
      return armBare(p);
    }
    if (w.trims.contains(LowTopTrim.netBody)) {
      // (All of it net, off the shoulders with a strapless one.)
      final off = w.line == LowTopLine.strapless ? 0.19 : -1.0;
      final arm = armBare(p);
      if (t < off) return arm;
      final band = t < off + 0.028 || t > 1.95 && t <= 2.0;
      final v = t <= 1 ? t * f.upperArm : f.upperArm + (t - 1) * f.foreArm;
      return band
          ? _mul(_topColour(ColorChannel.under), _Ps2Painter.lit(p))
          : _netOver(arm, (psi - 90) * 0.00085, v, 0.95);
    }
    final turn = (psi - 90) * 0.00085;
    final v = t <= 1 ? t * f.upperArm : f.upperArm + (t - 1) * f.foreArm;
    if (p.row > hem) {
      if (!cut.longUnder) {
        if (short) {
          if (p.row < hem + 1) {
            return _mul(_topColour(ColorChannel.top), 0.35);
          }
          return _mul(armBare(p), 1 - 0.2 * rSmooth(hem + 1.8, hem + 1, p.row));
        }
        return _mul(_topColour(ColorChannel.top), 0.35);
      }
      if (p.row < hem + 1 || p.row >= last) {
        return _mul(_topColour(ColorChannel.under), 0.4);
      }
      // The long sleeve of the shirt under it.
      var c = _topColour(ColorChannel.under);
      if (m.wear.at(PartSlot.top)!.own[ColorChannel.trim] != null &&
          w.print == LowTopPrint.waves) {
        final k = (v / (0.034 * s)) % 1.0;
        if (k < 0.5) c = _topColour(ColorChannel.trim);
      }
      final l =
          _sleeveLight(p, psi, t, 1) -
          0.24 * rSmooth(hem + 1.9, hem + 1, p.row);
      return _mul(c, l.clamp(0.35, 1.08));
    }
    var c = _moreSleeve(
      w,
      t,
      _coatSleeve(w, p, psi, t, _topWeave(w, turn, v + 0.03 * s)),
    );
    var l = short
        ? _Ps2Painter.lit(p) + 0.03
        : _sleeveLight(p, psi, t, w.folds);
    if (has(LowTopSewn.sporty)) (c, l) = _sportySleeve(p, t, c, l);
    (c, l) = _photoSleeve(w, p, psi, t, c, l);
    if (has(LowTopSewn.trucker)) {
      // (The seam behind it, the cuff's two rows.)
      final seam = (psi - 150).abs() * 0.0009;
      l += _Ps2Painter.crease(seam, 0.0026, 0.2);
      final row = math.max(
        rBell((psi - 143) * 0.0009, 0.0016),
        rBell((t - 1.905) * f.foreArm, 0.0016),
      );
      c = _mix(c, _topColour(ColorChannel.accent), 0.8 * row);
    }
    if (has(LowTopSewn.tailored) && t > 1.6) {
      // (Its buttons, behind the wrist.)
      final dx = (psi - 135) * 0.0009;
      for (final at in const [1.79, 1.85, 1.91]) {
        final r = math.sqrt(dx * dx + math.pow((t - at) * f.foreArm, 2));
        if (r < 0.0052) {
          return _mul(_topColour(ColorChannel.trim), 1.1 - 40 * r);
        }
      }
    }
    if (short) {
      l -= 0.14 * rBell(psi - 270, 70) * rSmooth(0.7, 0.1, t);
      l += 0.15 * w.folds * (_fbm(psi * 0.035, t * 2.2) - 0.5);
      for (final (a, b) in const [(60.0, 0.1), (200.0, 0.2), (330.0, 0.05)]) {
        final d = _seg(psi, t * 160, a, b * 160, a + 50, 110);
        l += _Ps2Painter.crease(d * 0.0011, 0.009, 0.1 * w.folds);
      }
      final up = hem - p.row;
      if (has(LowTopSewn.rolled)) {
        l += _Ps2Painter.crease((up - 0.45).abs() * 0.07, 0.004, 0.25);
        if (up < 0.45) l += 0.05;
      } else if (has(LowTopSewn.frills)) {
        l += 0.12 * math.sin(psi * math.pi / 180 * 14);
      } else {
        l += _Ps2Painter.crease((up - 0.2).abs() * 0.06, 0.003, 0.14);
      }
      if (cut.neck == LowNeck.collar &&
          w.over == null &&
          w.weave != LowTopWeave.leaves &&
          up < 0.35) {
        c = _topColour(ColorChannel.accent);
      }
      if (_edgeStripe(w, up * 0.07)) c = _topColour(ColorChannel.accent);
    } else if (t > 1.885) {
      if (cut.cuffed) {
        if (has(LowTopSewn.stripedRibs)) c = _ribStripe((t - 1.885) / 0.115);
        if (w.collar case final own?) c = _topColour(own);
        l *= 0.92 + 0.08 * math.cos(psi * math.pi / 180 * 22);
        l -= 0.03 + 0.14 * rBell(t - 1.89, 0.02);
      } else {
        l += _Ps2Painter.crease((t - 1.955).abs() * 0.25, 0.003, 0.18);
      }
    }
    l += (shoulderLight(p) + 0.03 - l) * _Ps2Painter.atShoulder(p);
    final cloth = _topCloth(w, c, turn, v, l);
    if (w.trims.contains(LowTopTrim.netUnder)) {
      // (Torn off short: the net's long sleeve from there.)
      final torn = 0.34 + 0.16 * (_noise(psi * 0.06, 3) - 0.5) * 2;
      if (t > torn) {
        final shade = 0.25 * rSmooth(torn + 0.1, torn, t);
        return _netOver(_mul(armBare(p), 1 - shade), turn, v, 0.95);
      }
      if (t > torn - 0.03) return _mix(cloth, (1, 1, 1), 0.22);
    }
    if (w.trims.contains(LowTopTrim.clear)) {
      if (_asFilm) return _filmTop(w, c, cloth, turn, v, 0.2, l);
      // (The tee's short sleeve under it.)
      final inner = w.over;
      final behind = inner != null
          ? t < inner.sleeves
                ? _mul(_innerInk(inner, turn, v), _Ps2Painter.lit(p))
                : armBare(p)
          : t < 0.62
          ? _mul(_topColour(ColorChannel.under), _Ps2Painter.lit(p))
          : armBare(p);
      return _photoClear(w, behind, c, cloth, turn, v, 0.3, l);
    }
    if (has(LowTopSewn.sheerSleeves) && t > 0.12 && t < 1.885) {
      // (Net: the arm through it, darkest where it turns away.)
      final skinny = armBare(p);
      final net = 0.5 + 0.09 * math.sin(psi * 1.1) * math.sin(t * 210);
      final away = 0.3 * (1 - p.nz.abs());
      return _mix(skinny, cloth, net + away * 0.5);
    }
    return cloth;
  }

  // A long sleeve: creased at the elbow, bunched above the wrist.
  double _sleeveLight(_At p, double psi, double t, double k) {
    var l = _Ps2Painter.lit(p) + 0.03;
    l -= 0.14 * rBell(psi - 270, 70) * rSmooth(0.7, 0.1, t);
    l += 0.09 * k * (_fbm(psi * 0.03, t * 3) - 0.5);
    for (final (at, deep) in const [(0.93, 0.1), (1.02, 0.15), (1.12, 0.1)]) {
      final wob = 0.05 * math.sin(psi * math.pi / 180 + at * 9);
      l +=
          _Ps2Painter.crease((t - at - wob).abs() * 0.27, 0.009, deep * k) *
          (0.3 + 0.7 * _noise(psi * 0.03, at * 40));
    }
    return l +
        0.12 *
            k *
            rSmooth(1.35, 1.7, t) *
            rSmooth(1.93, 1.87, t) *
            math.sin(t * 2 * math.pi / 0.11 + 2.5 * _noise(psi * 0.02, t * 5));
  }
}
