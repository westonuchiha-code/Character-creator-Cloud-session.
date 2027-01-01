part of 'ps2_paint.dart';

// Work clothes, uniforms, school and night clothes, rainwear and ponchos,
// from the owner's photos: what is woven or printed on them and what is
// sewn on. (Their cuts are `ps2_tops.dart`'s, as every top's are.)

/// What is sewn on a top of these.
enum LowTopTrim {
  /// A spine and ribs printed down the back.
  spine,

  /// Two rows of buttons, one front over the other (a cook's).
  doubleButtons,

  /// A tie under the collar, plain or in slanting stripes; a bow tie; a
  /// ribbon in a bow.
  tie,
  stripedTie,
  bowTie,
  neckBow,

  /// (With [LowTopSewn.tailored]:) a blazer, one row of buttons, patch
  /// pockets, its edges bound.
  blazer,

  /// Worked in thread in the second colour: a band down from the neck with
  /// small buttons, its collar's edge, its hem and the slits at its sides.
  threadwork,

  /// Lapels along its opening ([LowTopLook.vee]).
  lapels,

  /// A loop on each shoulder; a badge on the chest; a name sewn on.
  epaulettes,
  badge,
  nameTag,

  /// Big pockets at the hips; one at the chest; a flap over each.
  hipPockets,
  chestPocket,
  pocketFlaps,

  /// The shoulders, or they and the sleeves, in the second colour.
  yoke,
  yokeSleeves,

  /// Bright tape round it and over the shoulders.
  reflective,

  /// Its edges, collar and cuffs piped.
  piping,

  /// Studs down a covered front.
  poppers,

  /// A pouch across the front; the hood's cords.
  pouch,
  cords,

  /// A wedge down the front, the sides under it in a third colour; a
  /// three-cornered piece at one side.
  wedge,
  corner,

  /// Bands slanting round the sleeves.
  sleeveBands,

  /// A bib apron over it.
  apron,

  /// Braid across the front, a row of buttons on it; rings at the cuffs.
  frogs,
  cuffRings,

  /// A belt of its own; a sash tied in front.
  belt,
  sash,

  /// Braid along every edge.
  braid,

  /// Cables knitted down it; a fringe along the hem and the sleeves.
  cables,
  fringed,

  /// See-through: what is under it shows, in its tint.
  clear,

  /// A jumper round the shoulders, its sleeves tied in front.
  tiedJumper,

  /// Made-up letters across the chest.
  letters,

  /// Its hem and cuffs waved like a lettuce's edge.
  lettuce,

  /// Drawn in at the waist by a cord.
  drawnWaist,

  /// Buttons down one side of the front (a kitchen tunic's).
  sideButtons,

  /// Lace at the neck's edge; that edge in zigzags, and scalloped; big cloth
  /// flowers along it.
  laceEdge,
  zigEdge,
  scallop,
  flowerEdge,

  /// A small opening at the throat; a band of net over the ribs; the cloth
  /// twisted together over the chest.
  keyhole,
  netWaist,
  twist,

  /// Its body in slanting bands of the second and third colours.
  bodyBands,

  // (Punk and club clothes: `ps2_punk_paint.dart`.) Metal studs thick on
  // the shoulders, lapels and hem, a few elsewhere; all over it.
  studs,
  studAll,

  /// Every edge, lapel and pocket piped in the second colour; zips slanting
  /// over the chest.
  whiteEdge,
  slantZips,

  /// Lapels of leopard.
  leopardLapels,

  /// Patches sewn on, pins and a big one on the back; the armholes and hem
  /// torn off and fraying.
  patches,
  frayed,

  /// Torn, a fishnet top under it; straps crossing under a crop top's hem.
  netUnder,
  netHem,

  /// Teeth bared across the back, a knotted cord and tassel over them.
  fangsBack,

  /// Its colour turning into the second and the third with the light.
  pearl,

  // (`ps2_harness_paint.dart`.) A harness over it: straps to rings, two
  // chains; straps crossed over the chest; straps caging a bare back.
  harnessRings,
  harnessCross,
  cageBack,

  /// Chains hanging across the ribs; buttons in pairs, chains between them.
  chainSwags,
  chainFront,

  /// Straps buckled across the front (over net: right round).
  buckles,

  /// Cones all over the chest, or up from the edge; rivets along its edges.
  cupStuds,
  spikeEdge,
  rivets,

  /// Only a band over the chest is cloth, the rest and the sleeves net.
  netBody,

  /// Its yoke and sleeves in an arch over a strapless top in the second
  /// colour; a cord laced across that.
  arch,
  archLaced,

  /// A square-necked bodice in the second colour over it, six buttons.
  pinafore,

  /// Curved plates over the hips; three slits under the neck, rings beside.
  hipPlates,
  slashes,

  /// Seams sewn in the second colour; dyed fur along the top, in points;
  /// two ribbons down the front; a small bow at the neck's middle.
  contrast,
  furEdge,
  ribbonFront,
  smallBow,

  // (On clear plastic: `ps2_film_paint.dart`.) Milky; bubble wrap; its
  // seams welded in the second colour; pockets of instant photos; two big
  // pockets on the hips in the second colour.
  frosted,
  bubbles,
  welded,
  photos,
  bigPockets,
}

extension _PhotoPaint on _Ps2Painter {
  // How far in from its edge, in metres. (The back of some cuts is drawn
  // from its middle out, and that middle is no edge.)
  double _photoEdge(LowTopLook w, _At p) {
    final whole = p.nz > 0 && w.line != LowTopLine.strapless;
    if (whole || p.x.abs() >= 0.05 * s) return _topLine(w, p) / s;
    final q = _At()
      ..x = 0.05 * s
      ..y = p.y
      ..z = p.z
      ..nz = p.nz
      ..ny = p.ny
      ..row = p.row;
    return _topLine(w, q) / s;
  }

  double _photoLine(double d, [double deep = 0.18]) =>
      _Ps2Painter.crease(d.abs() * s, 0.0026, deep);

  // The prints, [u] metres round and [v] down.
  _Rgb _photoWeave(LowTopWeave weave, double u, double v, double at) =>
      _photoPrint(weave, u, v, at, [
        _topColour(ColorChannel.top),
        _topColour(ColorChannel.accent),
        _topColour(ColorChannel.trim),
        _topColour(ColorChannel.under),
      ]);

  _Rgb _photoPrint(
    LowTopWeave weave,
    double u,
    double v,
    double at,
    List<_Rgb> inks,
  ) {
    final main = inks[0];
    if (weave == LowTopWeave.camo) {
      final k = 1.65 / at;
      double blot(double n) => _fbm(u * k + n, v * k * 1.7 + n * 2);
      if (blot(3) > 0.58) return inks[2];
      if (blot(11) > 0.5) return inks[1];
      return blot(23) > 0.6 ? inks[3] : main;
    }
    // (One thing in each square of a net, every other row set over.)
    ({double x, double y, double h, double k}) cell(double wide, double high) {
      final j = (v / high).floor();
      final a = u / wide + 0.5 * (j % 2), i = a.floor();
      return (
        x: (a - i - 0.5) * 2,
        y: -(v / high - j - 0.5) * 2,
        h: _hash(i, j),
        k: _hash(i + 17, j + 5),
      );
    }

    switch (weave) {
      case LowTopWeave.slant:
        final t = ((v + 0.62 * u) / at) % 1.0;
        return _mix(
          main,
          inks[1],
          rSmooth(0.0, 0.04, t) * rSmooth(0.5, 0.46, t),
        );
      case LowTopWeave.flowers:
        final c = cell(at, at * 0.9);
        final a = c.h * 6.28, dx = c.x - 0.25 * (c.k - 0.5);
        final dy = c.y - 0.25 * (c.h - 0.5);
        final r = math.sqrt(dx * dx + dy * dy), t = math.atan2(dy, dx) + a;
        final petal = 0.42 + 0.16 * math.cos(t * 5);
        if (r < 0.15) return inks[2];
        if (r < petal) {
          final p = c.k < 0.5 ? inks[1] : _mix(inks[1], inks[2], 0.5);
          return _mul(p, 0.82 + 0.3 * r / petal);
        }
        // (A leaf on either side.)
        final q = (math.cos(t - 1) * r).abs();
        final w = (math.sin(t - 1) * r).abs();
        if (q > 0.4 && q < 0.86 && w < 0.17 * (1 - ((q - 0.63) / 0.24).abs())) {
          return inks[3];
        }
        return main;
      case LowTopWeave.ripples:
        final wave =
            0.35 * math.sin(u * 34 + 2 * _noise(u * 9, v * 5)) +
            0.8 * (_fbm(u * 9 + 3, v * 9) - 0.5);
        final t = (v / at + wave) % 4.0;
        final e = t - t.floor();
        if (e < 0.07) return _mul(main, 0.35);
        return inks[t.floor() % 4];
      case LowTopWeave.shards:
        final j = (v / at).floor(), f = v / at - j;
        final k = u / (at * 0.55) + 3 * _hash(j, 2);
        final tooth = ((k % 1.0) - 0.5).abs() * 2;
        final h = 0.25 + 0.75 * _hash(k.floor(), j);
        return f < tooth * h ? inks[1] : main;
      case LowTopWeave.fish:
        final c = cell(at * 1.5, at * 0.85);
        final way = c.k < 0.5 ? 1.0 : -1.0;
        final x = c.x * way * 1.15, y = c.y * 1.25;
        final body = x * x / 0.3 + y * y / (0.2 - 0.12 * x) - 1;
        final tail = _poly(
          const [-0.42, 0, -0.86, 0.42, -0.74, 0, -0.86, -0.42],
          x,
          y,
        );
        final fin = _poly(const [-0.1, 0.3, 0.2, 0.36, -0.2, 0.72], x, y);
        final ink = inks[1 + (c.h * 2.99).floor()];
        if (math.pow(x - 0.32, 2) + math.pow(y - 0.08, 2) < 0.006) {
          return (0.08, 0.08, 0.1);
        }
        if (body < 0) {
          return y < -0.08 ? _mix(ink, (1, 1, 1), 0.55) : ink;
        }
        return math.min(tail, fin) < 0 ? _mul(ink, 0.7) : main;
      case LowTopWeave.clouds:
        final c = cell(at * 1.7, at);
        var d = 9.0;
        for (final (x, y, r) in const [
          (-0.42, -0.12, 0.3),
          (0.0, 0.1, 0.42),
          (0.42, -0.1, 0.28),
        ]) {
          d = math.min(
            d,
            math.sqrt(math.pow(c.x - x, 2) + math.pow((c.y - y) * 0.8, 2)) - r,
          );
        }
        if (c.y < -0.34) d = math.max(d, -0.34 - c.y);
        return _mix(main, inks[1], rSmooth(0.05, -0.03, d));
      case LowTopWeave.doodles:
        // (A sleepy moon, a star, a slice of cake, a mug: little drawings.)
        final c = cell(at, at), x = c.x * 1.35, y = c.y * 1.35;
        const ink = (0.12, 0.1, 0.16);
        final r = math.sqrt(x * x + y * y);
        double edge(double d) => d.abs();
        switch ((c.h * 4).floor()) {
          case 0:
            final d = math.max(
              r - 0.62,
              0.5 - math.sqrt(math.pow(x - 0.34, 2) + math.pow(y - 0.16, 2)),
            );
            if (edge(d) < 0.07) return ink;
            return d < 0 ? inks[2] : main;
          case 1:
            final d = _poly(
              [
                for (var i = 0; i < 10; i++) ...[
                  (i.isEven ? 0.68 : 0.32) * math.sin(i * math.pi / 5),
                  (i.isEven ? 0.68 : 0.32) * math.cos(i * math.pi / 5),
                ],
              ],
              x,
              y,
            );
            if (edge(d) < 0.06) return ink;
            return d < 0 ? inks[1] : main;
          case 2:
            final d = _poly(const [-0.6, -0.3, 0.6, -0.42, 0.5, 0.24], x, y);
            if (edge(d) < 0.06) return ink;
            if (d < 0) return y > -0.05 ? inks[1] : inks[3];
            final cherry = math.sqrt(
              math.pow(x - 0.32, 2) + math.pow(y - 0.4, 2),
            );
            return cherry < 0.15 ? inks[2] : main;
          default:
            final d = _box(x, y, -0.08, -0.08, 0.38, 0.42);
            final ring = (math.sqrt(math.pow(x - 0.36, 2) + y * y) - 0.22)
                .abs();
            if (edge(d) < 0.06 || d > 0 && ring < 0.07) return ink;
            return d < 0 ? (y > 0.16 ? inks[2] : inks[3]) : main;
        }
      case LowTopWeave.spots:
        final c = cell(at, at * 0.8);
        final r = math.sqrt(c.x * c.x + c.y * c.y * 0.64);
        return _mix(main, inks[1], rSmooth(0.36, 0.28, r));
      case LowTopWeave.gingham:
        final a = (u / at) % 2.0 < 1, b = (v / at) % 2.0 < 1;
        return a && b ? inks[1] : (a || b ? _mix(main, inks[1], 0.5) : main);
      case LowTopWeave.pins:
        final t = ((u / at) % 1.0 - 0.5).abs() * at;
        return _mix(main, inks[1], 0.9 * rSmooth(0.0034, 0.0014, t));
      case LowTopWeave.pinstripes:
        final t = ((u / at) % 1.0 - 0.5).abs();
        return _mix(main, inks[1], rSmooth(0.24, 0.18, t));
      case LowTopWeave.rainbow:
        // (Stripes down it, each of the four colours, thin lines between.)
        final t = (u / at + 0.5) % 4.0, i = t.floor(), f = t - i;
        return f > 0.86 ? _mix(inks[i], (1, 1, 1), 0.7) : inks[i];
      case LowTopWeave.brocade:
        // (Curling leaves in the second colour, shining on the ground.)
        final c = cell(at, at * 1.15);
        final x = c.x.abs(), y = c.y;
        final r = math.sqrt(math.pow(x - 0.36, 2) + math.pow(y - 0.18, 2));
        final t = math.atan2(y - 0.18, x - 0.36) / (2 * math.pi);
        final curl = r < 0.44 && ((r / 0.24 - t) % 1.0 - 0.5).abs() < 0.24;
        final stem = (x - 0.1 * (1 - y)).abs() < 0.07 && y < 0.5;
        final leaf = _poly(const [0.1, -0.8, 0.5, -0.62, 0.62, -0.2], x, y);
        final bud = x * x + math.pow(y - 0.72, 2) < 0.04;
        if (bud) return inks[2];
        return curl || stem || leaf < 0
            ? _mix(inks[1], main, 0.25 * _noise(u * 500, v * 90))
            : main;
      case LowTopWeave.tweed:
        final n = _hash((u / 0.0042).floor(), (v / 0.0042).floor());
        if (n > 0.965) return inks[2];
        final loop = _noise(u * 300, v * 300);
        return _mix(main, inks[1], n > 0.86 ? 0.55 : 0.22 * loop);
      case LowTopWeave.sunburst:
        final c = cell(at * 1.2, at * 1.2);
        final r = math.sqrt(c.x * c.x + c.y * c.y);
        final t = math.atan2(c.y, c.x) + c.h * 6;
        if (c.h < 0.42) {
          // Rings, petals round them.
          if (r < 0.16) return inks[3];
          if (r < 0.34) return inks[2];
          if (r < 0.6 + 0.12 * math.cos(t * 9)) return inks[1];
          return main;
        }
        final ray = 0.42 + 0.5 * math.pow((math.sin(t * 5)).abs(), 1.6);
        if (r < 0.24) return inks[2];
        if (r < ray) return r < ray * 0.7 ? inks[1] : inks[3];
        return main;
      case LowTopWeave.tropic:
        // (Big open flowers, leaves between.)
        final c = cell(at * 1.7, at * 1.5);
        final r = math.sqrt(c.x * c.x + c.y * c.y);
        final t = math.atan2(c.y, c.x) + c.h * 6;
        final petal = 0.52 + 0.32 * math.cos(t * 5);
        if (r < 0.13) return _mul(inks[2], 1.0);
        if (r < petal) {
          final base = c.k < 0.5 ? inks[1] : inks[2];
          final vein = rBell(math.sin(t * 5), 0.25);
          return _mul(base, 1 - 0.24 * vein * rSmooth(0.6, 0.15, r));
        }
        final leaf = math.sin(t * 3 + 1) * r;
        return leaf.abs() < 0.2 && r > 0.6 ? inks[3] : main;
      case LowTopWeave.zigzags:
        // (Bands of zigzags of many heights and colours.)
        final z = (((u / (at * 1.3)) % 1.0) - 0.5).abs() * 0.7;
        final t = (v / at + z) % 4.0, i = t.floor(), f = t - i;
        if (f < 0.5) return inks[1 + i % 3];
        return f > 0.62 && f < 0.7 ? inks[1 + (i + 1) % 3] : main;
      case LowTopWeave.cutPaper:
        // (Pieces cut from paper, laid over one another.)
        final a = u / at, b = v / at;
        final n = _fbm(a * 0.8 + 4, b * 0.8), m = _fbm(a * 0.7 + 30, b * 0.9);
        final i = a.floor(), j = b.floor();
        final ring = math.sqrt(
          math.pow(a - i - 0.5, 2) + math.pow(b - j - 0.5, 2),
        );
        const ink = (0.09, 0.08, 0.12);
        if (_hash(i, j) > 0.7 && ring < 0.38) {
          return ring < 0.14
              ? inks[2]
              : ring < 0.27
              ? ink
              : inks[1];
        }
        if (_hash(i + 9, j) > 0.72 && (b * 4) % 1.0 < 0.5) return ink;
        return n > 0.56
            ? inks[1]
            : m > 0.58
            ? inks[2]
            : main;
      case LowTopWeave.checker:
        return ((u / at).floor() + (v / at).floor()).isEven ? main : inks[1];
      case LowTopWeave.mail:
        // (Rings in rows, each lying over the ones above it.)
        final c = cell(at, at * 0.62);
        final r = math.sqrt(c.x * c.x + c.y * c.y * 0.6);
        final on = rBell(r - 0.74, 0.22);
        final up = 0.5 + 0.5 * c.y;
        return _mix(_mul(main, 0.3 + 0.75 * on * (0.55 + 0.6 * up)), (
          1,
          1,
          1,
        ), 0.5 * on * rSmooth(0.7, 1, up));
      case LowTopWeave.leopard:
        final c = cell(at, at * 0.82);
        final x = c.x - 0.3 * (c.k - 0.5), y = c.y - 0.3 * (c.h - 0.5);
        final t = math.atan2(y, x);
        final r =
            math.sqrt(x * x + y * y) * (1 + 0.18 * math.sin(t * 3 + c.h * 9));
        final gap = math.cos(t * 1.5 + c.k * 6).abs() < 0.28;
        if (r > 0.42 && r < 0.72 && !gap) return inks[1];
        return r <= 0.42 ? inks[2] : main;
      case LowTopWeave.tiger:
        // (Stripes that wander, thin out and end in points.)
        final bend = 0.5 * math.sin(u * 13 + 1.5) + 1.2 * _fbm(u * 8, v * 5);
        final t = ((v / at + bend) % 1.0 - 0.5).abs() * 2;
        final thick = 0.62 * _fbm(u * 17 + 9, (v / at + bend).floor() * 3.7);
        final pale = _mix(main, inks[2], rSmooth(0.55, 1.0, t) * 0.55);
        return t < thick + 0.02 ? inks[1] : pale;
      case LowTopWeave.brush:
        final j = (v / at + 0.6 * _noise(u * 7, 3)).floor();
        final f = (v / at + 0.6 * _noise(u * 7, 3)) - j;
        final from = 2.6 * _hash(j, 4), x = u / at * 0.55 + from;
        final i = x.floor();
        final hairs = _noise(f * 46 + j * 9, x * 1.3 + 4);
        final dry = rSmooth(0.35, 0.95, x - i);
        final edge = (f - 0.5).abs() * 2 < 0.86 - 0.12 * hairs;
        if (!edge || _hash(i, j) < 0.28 || hairs < 0.25 + 0.45 * dry) {
          return main;
        }
        return _mul(
          inks[1 + (_hash(i + 5, j) * 2.99).floor()],
          0.9 + 0.2 * hairs,
        );
      case LowTopWeave.skullSquares:
        final i = (u / at).floor(), j = (v / at).floor();
        final x = (u / at - i - 0.5) * 2, y = -(v / at - j - 0.5) * 2;
        final e = math.max(x.abs(), y.abs());
        final knit = 0.93 + 0.1 * math.sin(v * 1500 + 2 * math.sin(u * 900));
        if (e > 0.93) {
          return _mul(inks[3], ((u + v) * 160) % 1.0 < 0.6 ? 1 : 0.5);
        }
        final odd = (i + j).isEven;
        final ground = odd ? main : inks[1 + (_hash(i, j) * 1.99).floor()];
        if (odd) {
          final ax = x.abs();
          final dome = ax * ax / 0.27 + math.pow(y - 0.14, 2) / 0.25 < 1;
          final jaw = ax < 0.29 && y < 0 && y > -0.56;
          final eye = math.pow(ax - 0.22, 2) + math.pow(y - 0.06, 2) < 0.02;
          final nose = ax < 0.06 && y < -0.1 && y > -0.2;
          final teeth = y < -0.34 && ((ax / 0.12) % 1.0) < 0.2;
          if ((dome || jaw) && !eye && !nose && !teeth) return inks[3];
        }
        return _mul(ground, knit);
      case LowTopWeave.hide:
        final n = _fbm(u / at * 0.9 + 5, v / at * 0.9 + 2);
        final hair = 0.94 + 0.12 * _noise(u * 900, v * 160);
        return _mul(_mix(main, inks[1], rSmooth(0.505, 0.525, n)), hair);
      case LowTopWeave.argyle:
        final i = (u / at + 0.5).floor(), j = (v / (at * 1.4) + 0.5).floor();
        final x = (u / at - i) * 2, y = (v / (at * 1.4) - j) * 2;
        final on = x.abs() + y.abs() < 1;
        final lines = math.min(
          ((x + y).abs() % 2.0 - 0).abs(),
          ((x - y).abs() % 2.0 - 0).abs(),
        );
        if ((i + j).isEven && on) {
          // (A heart in it.)
          final hx = x.abs() * 2.4, hy = -y * 2.4 * 1.2 + 0.1;
          final q = hx * hx + math.pow(hy - 0.7 * math.sqrt(hx), 2);
          return q < 0.62 ? inks[2] : inks[1];
        }
        return lines < 0.07 ? inks[2] : main;
      case LowTopWeave.scrawl:
        // (Strokes, bowls and drips, as if painted in a hurry: no letters.)
        final c = cell(at, at * 1.15);
        final x = c.x + 0.1 * (_noise(u * 60, v * 60) - 0.5), y = c.y;
        double bar(double a, double b, double p, double q) =>
            _seg(x, y, a, b, p, q);
        final d = switch ((c.h * 5).floor()) {
          0 => math.min(bar(-0.5, 0.7, -0.4, -0.7), bar(-0.45, 0.1, 0.5, 0.6)),
          1 => (math.sqrt(x * x + y * y * 0.7) - 0.52).abs(),
          2 => math.min(bar(-0.6, 0.6, 0.55, -0.6), bar(-0.5, -0.6, 0.6, 0.65)),
          3 => math.min(
            math.min(bar(-0.6, -0.7, -0.2, 0.7), bar(-0.2, 0.7, 0.2, -0.3)),
            bar(0.2, -0.3, 0.6, 0.7),
          ),
          _ => math.min(bar(-0.55, 0.6, 0.6, 0.62), bar(0.0, 0.6, 0.1, -0.7)),
        };
        final wide = 0.13 + 0.05 * _noise(u * 90, v * 90);
        if (d < wide) return c.k < 0.72 ? inks[1] : inks[2];
        final drip = (c.x - 0.6 * (c.k - 0.5)).abs();
        return drip < 0.03 && c.y < -0.2 && c.k > 0.4 ? inks[1] : main;
      case LowTopWeave.scrub:
        // (Net gathered to tufts, a square of each colour.)
        final c = cell(at, at);
        final r = math.sqrt(c.x * c.x + c.y * c.y);
        final t = math.atan2(c.y, c.x);
        final ink = inks[(c.h * 3.99).floor()];
        final fold =
            0.72 +
            0.3 * math.sin(t * 11 + 5 * _noise(t * 3 + c.k * 9, r * 4)) * r +
            0.25 * rSmooth(0.1, 0.8, r);
        final net = 0.9 + 0.2 * _noise(u * 1500, v * 1500);
        return _mul(ink, (fold * net).clamp(0.4, 1.2));
      case LowTopWeave.squares:
        final i = (u / at).floor(), j = (v / at).floor();
        final fx = (u / at - i - 0.5).abs(), fy = (v / at - j - 0.5).abs();
        final knit = 0.93 + 0.1 * math.sin(v * 1500 + 2 * math.sin(u * 900));
        final e = math.max(fx, fy);
        final ink = inks[(i * 2 + j * 3) % 4];
        return _mul(
          e < 0.2 && _hash(i, j) > 0.55 ? inks[(i * 2 + j * 3 + 1) % 4] : ink,
          knit * (e > 0.475 ? 0.75 : 1),
        );
      case LowTopWeave.snake:
        final n = _fbm(u / at * 1.1 + 7, v / at * 0.7);
        final m = _fbm(u / at * 2.2 + 31, v / at * 1.6);
        final base = n > 0.55 ? inks[1] : (n > 0.5 || m > 0.6 ? inks[2] : main);
        const k = 0.0075;
        final row = (v / k).floor();
        final sx = ((u / k + 0.5 * (row % 2)) % 1.0 - 0.5).abs() * 2;
        final sy = (v / k) % 1.0;
        return _mul(
          base,
          1.06 - 0.34 * rSmooth(0.62, 1.0, sx * 0.8 + sy * 0.5),
        );
      case LowTopWeave.scraps:
        // (Each place is of the nearest scrap; stitches where two meet.)
        final a = u / at, b = v / at;
        var one = 9.0, two = 9.0;
        var ci = 0, cj = 0;
        for (var i = a.floor() - 1; i <= a.floor() + 1; i++) {
          for (var j = b.floor() - 1; j <= b.floor() + 1; j++) {
            final x = a - i - 0.15 - 0.7 * _hash(i, j);
            final y = b - j - 0.15 - 0.7 * _hash(i + 31, j + 7);
            final d = x.abs() + 0.8 * y.abs() + 0.25 * (x + y).abs();
            if (d < one) {
              (two, one) = (one, d);
              (ci, cj) = (i, j);
            } else if (d < two) {
              two = d;
            }
          }
        }
        if (two - one < 0.09) {
          return (two - one > 0.03 && ((a + b) * 9) % 1.0 < 0.55)
              ? (0.95, 0.9, 0.78)
              : _mul(main, 0.5);
        }
        final ink = inks[(_hash(ci, cj) * 3.99).floor()];
        final other = inks[(_hash(ci + 3, cj) * 3.99).floor()];
        final kind = _hash(ci + 11, cj + 5);
        if (kind < 0.25) {
          return (a * 7 + b * 7) % 1.0 < 0.4 ? _mix(ink, other, 0.8) : ink;
        }
        if (kind < 0.45) {
          final dx = (a * 6) % 1.0 - 0.5, dy = (b * 6) % 1.0 - 0.5;
          return dx * dx + dy * dy < 0.07 ? (0.96, 0.93, 0.85) : ink;
        }
        return ink;
      case LowTopWeave.sequins:
        final c = cell(at, at * 0.8);
        final r = math.sqrt(c.x * c.x + math.pow(c.y - 0.2, 2));
        final turn = 0.62 + 0.7 * c.h;
        final edge = 1 - 0.4 * rSmooth(0.75, 1.05, r);
        final glint = c.k > 0.86 ? 0.65 : 0.0;
        return _mix(_mul(c.k < 0.12 ? inks[1] : main, turn * edge), (
          1,
          0.99,
          0.95,
        ), glint);
      case LowTopWeave.honeycomb:
        final c = cell(at, at * 0.87);
        final ax = c.x.abs(), ay = c.y.abs();
        final d = math.max(ax, ax * 0.5 + ay * 0.866);
        return _mix(inks[1], main, rSmooth(0.56, 0.74, d));
      case LowTopWeave.crochet:
        final i = (u / at).floor(), j = (v / at).floor();
        final x = (u / at - i - 0.5) * 2, y = (v / at - j - 0.5) * 2;
        final r = math.sqrt(x * x + y * y);
        final edge = math.max(x.abs(), y.abs());
        // (Round in its middle, square further out.)
        final out = r + (edge - r) * rSmooth(0.35, 0.8, r);
        final ring = out < 0.24
            ? 0
            : out < 0.52
            ? 1
            : out < 0.84
            ? 2
            : 3;
        final on = [inks[1], inks[2], (i + j).isEven ? inks[1] : inks[2], main];
        final turn = math.atan2(y, x) / (2 * math.pi);
        final beads = const [1, 8, 12, 24][ring];
        final gap = (turn * beads + 0.5) % 1.0 - 0.5;
        final mid = const [0.0, 0.38, 0.68, 0.94][ring];
        final hole = ring == 0 || ring == 3
            ? 0.0
            : rSmooth(0.2, 0.06, gap.abs()) *
                  rSmooth(0.15, 0.08, (out - mid).abs());
        final seam =
            0.24 * rBell(out - 0.24, 0.03) +
            0.24 * rBell(out - 0.52, 0.03) +
            0.3 * rBell(out - 0.84, 0.03) +
            0.2 * rSmooth(0.96, 1, edge);
        return _mix(_mul(on[ring], 1 - seam), _mul(inks[3], 0.85), hole);
      case LowTopWeave.washed:
        final n = _fbm(u / at + 5, v / at) + 0.4 * (_fbm(u * 90, v * 90) - 0.5);
        return _mix(main, inks[1], rSmooth(0.42, 0.68, n));
      case LowTopWeave.eyes:
        final c = cell(at, at * 0.9);
        final r = math.sqrt(c.x * c.x + c.y * c.y);
        if (r < 0.2) return const (0.1, 0.08, 0.12);
        if (r < 0.44) return inks[1];
        if (r < 0.72) return inks[2];
        final lash = ((math.atan2(c.y, c.x) * 2.55) % 1.0 - 0.5).abs() < 0.16;
        return r < 0.8 || lash && r < 0.94 && c.y > 0 ? _mul(main, 0.4) : main;
      default:
        return main;
    }
  }

  // Whether its collar is shut (a tie or a bow in it, a shirt under it).
  bool _shut(LowTopLook w) =>
      w.vee != null ||
      m.wear.at(PartSlot.neck)?.cut is LowTieCut ||
      w.trims.any(
        const {
          LowTopTrim.tie,
          LowTopTrim.stripedTie,
          LowTopTrim.bowTie,
          LowTopTrim.neckBow,
        }.contains,
      );

  // What colour the cloth is where it is pieced.
  _Rgb _photoBase(LowTopLook w, _At p, _Rgb c) {
    final has = w.trims.contains;
    if (w.trims.isEmpty && w.vee == null) return c;
    final front = p.nz > 0, x = p.x.abs() / s, v = (p.y - _upTo(0)) / s;
    if (has(LowTopTrim.pearl)) return _pearl(p.x + p.z, p.y, c);
    if (has(LowTopTrim.yoke) || has(LowTopTrim.yokeSleeves)) {
      if (v > _yokeAt(front, x)) return _topColour(ColorChannel.accent);
    }
    if (has(LowTopTrim.wedge)) {
      final e = _wedgeAt(x, v);
      if (front && e < 0) return _topColour(ColorChannel.trim);
      if (v > 0.085) return _topColour(ColorChannel.accent);
    }
    if (has(LowTopTrim.corner) && _cornerAt(p, v) < 0) {
      return _topColour(ColorChannel.accent);
    }
    return c;
  }

  double _yokeAt(bool front, double x) => front ? 0.028 : 0.05;
  double _wedgeAt(double x, double v) => x - 0.018 - 0.42 * (v + 0.13);
  double _cornerAt(_At p, double v) => p.nz <= 0
      ? 9
      : _poly(const [0.045, 0.02, 0.16, 0.055, 0.16, -0.13], p.x / s, v);

  // How far in from the opening's edge a place is (below 0: in it).
  double _veeAt(LowTopLook w, double x, double v) {
    final low = w.vee!;
    final top = 0.19, wide = 0.062;
    final t = ((v - low) / (top - low)).clamp(0.0, 1.0);
    if (v < low) return math.sqrt(x * x + (v - low) * (v - low));
    return (x - wide * math.pow(t, 0.8)) * 0.9;
  }

  // The tie's edge (below 0: on it): a knot, then the blade to [end].
  double _tieAt(double x, double v, double end) {
    final top = (f.neckY - 0.045 * s - _upTo(0)) / s;
    final knot = _poly(
      [-0.013, top, 0.013, top, 0.0085, top - 0.026, -0.0085, top - 0.026],
      x,
      v,
    );
    final blade = _poly(
      [
        -0.007, top - 0.024, 0.007, top - 0.024, 0.021, end + 0.03, 0, end, //
        -0.021, end + 0.03,
      ],
      x,
      v,
    );
    return math.min(knot, blade);
  }

  // What is sewn on its body.
  (_Rgb, double) _photoSewn(
    LowTopLook w,
    _At p,
    _Rgb c,
    double l,
    double u,
    double up,
  ) {
    if (w.trims.isEmpty && w.vee == null) return (c, l);
    final has = w.trims.contains;
    final front = p.nz > 0, x = p.x.abs() / s, sx = p.x / s;
    final v = (p.y - _upTo(0)) / s;
    final h = (f.hipsY - _upTo(0)) / s;
    final waist = (f.spineY - _upTo(0)) / s;
    final hem = (_topHemY - _upTo(0)) / s;
    final second = _topColour(ColorChannel.accent);
    final third = _topColour(ColorChannel.trim);
    final under = _topColour(ColorChannel.under);
    final outer = _topColour(ColorChannel.outer);
    final cut = m.top.shape!;
    double line(double d, [double deep = 0.18]) => _photoLine(d, deep);
    if (_punkSewn(w, p, c, l, u, up) case final on?) (c, l) = on;
    if (_harnessSewn(w, p, c, l, u, up) case final on?) (c, l) = on;
    if (has(LowTopTrim.threadwork)) (c, l) = _threadwork(p, c, l, v, hem);
    // The collar's points (as `_topAt` turns them down).
    final wing = cut.neck == LowNeck.collar && front
        ? _poly(
            [
              0.008, f.neckY - 0.032 * s, 0.05 * s, f.neckY + 0.012, //
              0.088 * s, f.neckY - 0.022 * s, 0.05 * s, f.neckY - 0.08 * s,
            ],
            p.x.abs(),
            p.y,
          )
        : 1.0;

    if (cut.hood && !front) {
      // (Lying down the back: its edge in a curve, the way in to it.)
      final d = v - (0.012 + 5.5 * x * x);
      if (d > 0 && x < 0.13) {
        if (w.ring != null) c = _topColour(w.ring!);
        l += 0.05 + 0.1 * rBell(d - 0.006, 0.005);
        l += line(d - 0.014, 0.1);
        final fold = v - 0.105 - 2.5 * x * x;
        l -= 0.34 * rBell(fold, 0.008);
        l += 0.07 * rBell(fold + 0.024, 0.014);
        l += line(x, 0.12);
      } else {
        l -= 0.34 * rSmooth(-0.026, 0, d) * rSmooth(0.14, 0.11, x);
      }
    }

    // The shirt in its opening.
    if (w.vee != null && front && wing > 0) {
      final e = _veeAt(w, x, v);
      if (v > w.vee! && e < 0) {
        c = under;
        l -= 0.22 * rSmooth(-0.012, 0, e) + 0.02;
        l += line(sx - 0.008, 0.1);
      } else if (v > w.vee! - 0.03) {
        if (has(LowTopTrim.lapels)) {
          final wide = 0.04 * rSmooth(w.vee!, w.vee! + 0.06, v);
          if (e < wide) {
            if (w.collar == ColorChannel.accent) c = second;
            l += 0.09 + 0.16 * rBell(e - wide + 0.003, 0.002);
            // (The notch.)
            l -= 0.45 * rBell(v - 0.105 - 0.4 * (x - 0.05), 0.0035);
          } else {
            l -= 0.24 * rSmooth(wide + 0.014, wide, e);
          }
        } else if (w.cloth == LowTopCloth.fleece) {
          // (A knit's band along it.)
          if (e < 0.018) {
            if (e > 0.004 && e < 0.008 || e > 0.011 && e < 0.015) c = second;
            l -= 0.05;
          }
          l += line(e - 0.018, 0.14);
        } else {
          l += line(e - 0.006, 0.12);
        }
      }
    }
    if (has(LowTopTrim.yoke) || has(LowTopTrim.yokeSleeves)) {
      final d = v - _yokeAt(front, x);
      l += line(d, 0.22);
    }
    if (has(LowTopTrim.wedge) && front) l += line(_wedgeAt(x, v), 0.2);
    if (has(LowTopTrim.wedge) && v < 0.09) l += line(v - 0.085, 0.16);
    if (has(LowTopTrim.corner)) l += line(_cornerAt(p, v), 0.2);
    if (has(LowTopTrim.cables)) {
      // (Two strands crossing over each other, a moss stitch between.)
      final cx = ((u / s / 0.094 + 0.5) % 1.0 - 0.5) * 0.094;
      final wave = 0.0125 * math.sin(v * 2 * math.pi / 0.085);
      final a = (cx - wave).abs(), b = (cx + wave).abs();
      if (cx.abs() < 0.027) {
        final near = math.min(a, b);
        l += 0.24 * rSmooth(0.0115, 0.003, near) - 0.17;
        l -= 0.22 * rBell(cx.abs() - 0.0265, 0.0025);
      } else {
        l += 0.07 * math.sin(u * 900 / s * 0.6) * math.sin(v * 540);
      }
    }
    if (has(LowTopTrim.reflective)) {
      for (final at in [waist + 0.05, waist - 0.035]) {
        final d = (v - at).abs();
        if (d < 0.021) c = second;
        if (d < 0.0125) {
          c = (0.86, 0.88, 0.9);
          l = 0.96 + 0.2 * (l - 0.9) + 0.05 * math.sin((u + p.y) * 900);
        }
      }
      final d = (x - 0.075).abs();
      if (v > waist + 0.05 && d < 0.021) {
        c = d < 0.0125 ? (0.86, 0.88, 0.9) : second;
      }
    }
    if (has(LowTopTrim.pocketFlaps) || has(LowTopTrim.chestPocket)) {
      final flaps = has(LowTopTrim.pocketFlaps);
      if (front && (flaps || sx > 0)) {
        final box = _box(x, v, 0.082, 0.004, 0.031, 0.036);
        if (box < 0) {
          l += 0.03 + line(box + 0.005, 0.08);
        } else {
          l -= 0.2 * rSmooth(0.008, 0, box) * (v < 0.03 ? 1 : 0.5);
        }
        if (flaps) {
          final flap = _poly(
            const [
              0.05, 0.043, 0.114, 0.043, 0.114, 0.022, 0.082, 0.012, 0.05, //
              0.022,
            ],
            x,
            v,
          );
          if (flap < 0) {
            l += 0.05;
          } else {
            l -= 0.24 * rSmooth(0.009, 0, flap);
          }
          final r = math.sqrt(math.pow(x - 0.082, 2) + math.pow(v - 0.019, 2));
          if (r < 0.0045) return (third, 1.1 - 40 * r);
        } else if (box < 0 && (v - 0.031).abs() < 0.0022) {
          c = has(LowTopTrim.piping) ? second : c;
        }
      }
    }
    if (has(LowTopTrim.hipPockets) && front) {
      final at = math.max(h + 0.028, hem + 0.066);
      final box = _box(x, v, 0.086, at, 0.04, 0.046);
      if (box < 0) {
        l += 0.03 + line(box + 0.005, 0.08);
        final flap = v - at - 0.022;
        if (flap > 0) l += 0.04;
        l -= 0.26 * rSmooth(-0.012, 0, flap) * (flap < 0 ? 1 : 0);
        if ((v - at - 0.031).abs() < 0.0024 && has(LowTopTrim.piping)) {
          c = second;
        }
      } else {
        l -= 0.22 * rSmooth(0.009, 0, box) * (v < at ? 1 : 0.5);
      }
    }
    if (has(LowTopTrim.pouch) && front) {
      final box = _box(x, v, 0, -0.105, 0.098, 0.085);
      if (box < 0) {
        l += 0.03 + line(v + 0.055, 0.3);
        l -= 0.1 * rSmooth(-0.055, -0.07, v) * rSmooth(-0.09, -0.07, v);
      } else {
        l -= 0.22 * rSmooth(0.01, 0, box);
      }
    }
    if (has(LowTopTrim.poppers) && front) {
      // A strip over the zip, studs down it.
      l += line(x - 0.021, 0.2);
      if (x < 0.021 && has(LowTopTrim.yokeSleeves)) l += 0.02;
      final t = ((v - 0.12) / 0.07) % 1.0;
      final dy = (t > 0.5 ? t - 1 : t) * 0.07;
      final r = math.sqrt(sx * sx + dy * dy);
      if (r < 0.0085 && v > hem + 0.01) return (third, 1.14 - 45 * r);
      if (r < 0.012) l -= 0.16;
    }
    if (has(LowTopTrim.doubleButtons) && front) {
      final e = sx + 0.05 + 0.12 * math.max(0, v - 0.06);
      l += line(e, 0.28);
      l -= 0.1 * rSmooth(-0.014, 0, e) * (e < 0 ? 1 : 0);
      final t = (v - 0.105) / 0.058, n = t.round();
      if (n <= 0 && n > -5) {
        final dy = (t - n) * 0.058;
        final r = math.sqrt(math.pow(x - 0.042, 2) + dy * dy);
        if (r < 0.0078) return (third, 1.14 - 40 * r);
        if (r < 0.0115) l -= 0.18;
      }
    }
    if (has(LowTopTrim.sideButtons) && front) {
      final e = sx - 0.05;
      l += line(e, 0.26);
      if (e.abs() < 0.0065) c = second;
      final t = (v - 0.13) / 0.05, dy = (t - t.round()) * 0.05;
      final r = math.sqrt(math.pow(e + 0.018, 2) + dy * dy);
      if (v > -0.03 && r < 0.007) return (third, 1.12 - 40 * r);
    }
    if (has(LowTopTrim.frogs) && front) {
      final t = (v - 0.115) / 0.036, n = t.round();
      final dy = (t - n) * 0.036;
      final wide = 0.082 - 0.0 * v;
      if (n <= 0 && v > hem + 0.012) {
        final rope = (dy.abs() - 0.0036 * rSmooth(0.0, 0.03, x)).abs();
        final loop = math.sqrt(math.pow(x - wide, 2) + dy * dy);
        if (x < wide && rope < 0.0032 || (loop - 0.0068).abs() < 0.003) {
          c = second;
          l += 0.1 * math.sin(x * 1500) + 0.04;
        }
        for (final bx in [0.0, 0.052]) {
          final r = math.sqrt(math.pow(x - bx, 2) + dy * dy);
          if (r < 0.0072) return (third, 1.18 - 50 * r);
        }
      }
    }
    if (has(LowTopTrim.piping) && front) {
      final edge = sx - 0.02;
      if (edge.abs() < 0.0026 && wing > 0) c = second;
      l += line(edge + 0.005, 0.12);
      final t = (v - 0.06) / 0.068, dy = (t - t.round()) * 0.068;
      final r = math.sqrt(sx * sx + dy * dy);
      if (r < 0.0062 && v < 0.07 && v > hem + 0.01) {
        return (second, 1.12 - 45 * r);
      }
    }
    if (has(LowTopTrim.piping)) {
      if (front && wing < 0 && wing > -0.0068 && wing < -0.0025) c = second;
    }
    if (has(LowTopTrim.braid)) {
      // (Down the front, round the hem and the neck.)
      final gap = _coatGap(p) / s;
      final near = math.min(
        front && gap > 0 ? x - gap : 9.0,
        math.min(up * 0.07, p.row < 2.2 ? 0.0 : 9.0),
      );
      if (near < 0.017) {
        c = second;
        final a = front && gap > 0 && x - gap < 0.017 ? v : u;
        l += 0.16 * math.sin(a * 2 * math.pi / 0.011) - 0.03;
      } else {
        l -= 0.2 * rSmooth(0.024, 0.017, near);
      }
      if (front) {
        final at = h + 0.075;
        final welt = _box(x, v, 0.088, at, 0.026, 0.006);
        if (welt < 0) c = second;
        l -= 0.18 * rSmooth(0.008, 0, welt) * (welt > 0 ? 1 : 0);
      }
    }
    if (has(LowTopTrim.epaulettes)) {
      final sh = (f.shoulderY - _upTo(0)) / s;
      final strip = p.z.abs() / s - 0.019;
      if (v > sh - 0.045 && x > 0.075 && x < 0.145) {
        if (strip < 0) l += 0.07;
        l += line(strip, 0.22);
        final r = math.sqrt(math.pow(x - 0.086, 2) + math.pow(p.z / s, 2));
        if (r < 0.006) return (third, 1.1);
      }
    }
    if (has(LowTopTrim.badge) && front) {
      final bx = sx - 0.082, by = v - 0.066;
      final d = _poly(
        const [
          -0.015, 0.013, 0, 0.019, 0.015, 0.013, 0.013, -0.008, 0, -0.02, //
          -0.013, -0.008,
        ],
        bx,
        by,
      );
      if (d < 0) {
        final r = math.sqrt(bx * bx + by * by);
        return (
          third,
          r < 0.0065 ? 0.7 : 0.95 + 0.25 * rBell(d + 0.003, 0.002),
        );
      }
      l -= 0.2 * rSmooth(0.006, 0, d);
    }
    if (has(LowTopTrim.nameTag) && front) {
      final bx = -sx - 0.082, by = v - 0.058;
      final e = math.pow(bx / 0.025, 2) + math.pow(by / 0.0125, 2);
      if (e < 1) {
        // (A name in thread, no letters to read.)
        final pen = 0.0035 * math.sin(bx * 900) * math.sin(bx * 310 + 1);
        final ink = (by - pen).abs() < 0.0022 && bx.abs() < 0.016;
        return (e > 0.72 || ink ? second : (0.95, 0.94, 0.9), l + 0.06);
      }
    }
    if (has(LowTopTrim.cords) && front) {
      for (final (cx, end) in const [(0.032, 0.01), (-0.032, 0.03)]) {
        final sway = 0.003 * math.sin(v * 60 + cx * 90);
        final d = (sx - cx - sway).abs();
        final top = (f.neckY - _upTo(0)) / s - 0.03;
        if (v < top && v > end) {
          if (d < 0.0032) return (outer, 0.95 + 0.12 * math.sin(v * 900));
          l -= 0.14 * rSmooth(0.009, 0.003, d);
        }
        final knob = _box(sx, v, cx + sway, end, 0.0048, 0.009);
        if (knob < 0) return (outer, 0.75);
      }
    }
    if (has(LowTopTrim.belt) || has(LowTopTrim.sash)) {
      final d = (v - waist - 0.005).abs();
      final wide = has(LowTopTrim.sash) ? 0.02 : 0.0165;
      if (d < wide) {
        c = has(LowTopTrim.sash) ? second : third;
        l += 0.03 + 0.1 * rBell(d - wide + 0.003, 0.002);
        if (has(LowTopTrim.belt) && front && x < 0.024) {
          final ring = _box(sx, v - waist - 0.005, 0, 0, 0.019, 0.014).abs();
          if (ring < 0.0035) return ((0.88, 0.74, 0.36), l + 0.15);
        }
      } else {
        l -= 0.26 * rSmooth(wide + 0.012, wide, d);
      }
      if (has(LowTopTrim.sash) && front) {
        final y = v - waist - 0.005;
        final loop = _poly(
          const [0, 0.004, 0.03, 0.02, 0.05, 0.012, 0.046, -0.014, 0.02, -0.01],
          x,
          y,
        );
        final tail = _poly(
          const [0, 0, 0.011, -0.002, 0.034, -0.1, 0.014, -0.106],
          x,
          y + (sx > 0 ? 0.02 : 0),
        );
        final e = math.min(math.min(loop, tail), _box(x, y, 0, 0, 0.01, 0.011));
        if (e < 0) return (second, l + 0.06 + 0.2 * rBell(e + 0.003, 0.002));
        l -= 0.22 * rSmooth(0.009, 0, e);
      }
    }
    if (has(LowTopTrim.drawnWaist)) {
      final d = v - waist - 0.004;
      l += line(d, 0.24);
      l += 0.13 * math.sin(u * 2 * math.pi / 0.019) * rBell(d, 0.022);
    }
    if (has(LowTopTrim.letters) && front) {
      // (Our own: a snore, three Zs, each bigger than the last.)
      for (final (cx, cy, k) in const [
        (-0.062, 0.018, 0.019),
        (-0.012, 0.024, 0.024),
        (0.052, 0.03, 0.03),
      ]) {
        final a = (sx - cx) / k, b = (v - cy) / k;
        if (a.abs() > 1.15 || b.abs() > 1.3) continue;
        final d = math.min(
          math.min(
            _box(a, b, 0, 0.8, 0.85, 0.24),
            _box(a, b, 0, -0.8, 0.85, 0.24),
          ),
          _poly(const [-0.85, -0.7, -0.2, -0.7, 0.85, 0.7, 0.2, 0.7], a, b),
        );
        if (d < 0) return (second, 0.95 + 0.4 * (l - 0.95));
        if (d < 0.17) return (third, 0.95 + 0.4 * (l - 0.95));
      }
    }
    if (has(LowTopTrim.fringed)) {
      final near = up * 0.07;
      if (near < 0.05) {
        final t = (u / 0.0085) % 1.0;
        l += 0.24 * (0.5 - (t - 0.5).abs() * 2) - 0.12;
        l += line(near - 0.05, 0.3);
      }
    }
    if (has(LowTopTrim.lettuce)) {
      final near = up * 0.07;
      if (near < 0.014) l += 0.17 * math.sin(u * 2 * math.pi / 0.016);
      l += line(near - 0.014, 0.12);
    }
    if (has(LowTopTrim.laceEdge)) {
      final near = _photoEdge(w, p);
      if (near < 0.016) {
        c = second;
        final n = _noise(u * 330, p.y * 330);
        l += n > 0.55 ? 0.05 : -0.1;
      }
      l += line(near - 0.016, 0.16);
    }
    if (has(LowTopTrim.bodyBands)) {
      final d = v + 0.03 + (front ? 0.75 : -0.35) * x;
      final n = (d / 0.05).floor();
      if (n == 0 || n == -2) c = n == 0 ? second : third;
      if (n < -2) c = second;
      l += line(d - (d / 0.05).round() * 0.05, n > 0 || n < -3 ? 0 : 0.14);
    }
    if (has(LowTopTrim.netWaist)) {
      final d = (v + 0.095).abs() - 0.035;
      if (d < 0) {
        final a = ((u + p.y) / 0.0052) % 1.0, b = ((u - p.y) / 0.0052) % 1.0;
        final hole = a > 0.3 && b > 0.3;
        c = _mix(_topColour(ColorChannel.top), skinLit(1), hole ? 0.62 : 0.15);
      }
      l += line(d, 0.2);
    }
    if (has(LowTopTrim.twist) && front) {
      final y = v + 0.012, r = math.sqrt(x * x + y * y);
      l +=
          0.15 *
          math.sin(math.atan2(y, x + 0.004) * 11) *
          rSmooth(0.1, 0.015, r);
      final knot = x * x / 0.000169 + y * y / 0.000484;
      l += knot < 1 ? 0.08 * (1 - knot) : -0.24 * rSmooth(2.2, 1, knot);
    }
    if (has(LowTopTrim.zigEdge) || has(LowTopTrim.scallop)) {
      final near = _photoEdge(w, p), a = u / 0.017;
      final tooth = has(LowTopTrim.zigEdge)
          ? 0.0085 * ((a % 1.0) - 0.5).abs() * 2
          : 0.006 * math.sin(a * math.pi).abs();
      if (near < 0.0095 + tooth) {
        c = near < 0.0045 ? third : second;
        l += 0.04;
      }
      l += line(near - 0.011 - tooth, 0.14);
    }
    if (has(LowTopTrim.flowerEdge)) {
      const step = 0.053;
      final near = _photoEdge(w, p);
      final n = (u / s / step).round(), dx = u / s - n * step;
      final dy = near - 0.022 - 0.006 * (n % 2);
      final r = math.sqrt(dx * dx + dy * dy), t = math.atan2(dy, dx) + n;
      final petal = 0.021 * (0.78 + 0.26 * math.cos(t * 5));
      if (r < 0.0055) return (third, 1.15 - 30 * r);
      if (r < petal) {
        final vein = rBell(math.cos(t * 5) + 1, 0.5);
        return (second, 1 - 0.28 * vein - 0.12 * rBell(r - petal, 0.003));
      }
      l -= 0.3 * rSmooth(petal + 0.007, petal, r);
    }
    if (has(LowTopTrim.keyhole) && front) {
      final e =
          math.sqrt(math.pow(x / 0.019, 2) + math.pow((v - 0.088) / 0.034, 2)) -
          1;
      if (e < 0) {
        return (skinLit(1), skinLight(p) - 0.2 * rSmooth(-0.35, 0, e));
      }
      l += line(e * 0.02 - 0.004, 0.2);
      final r = math.sqrt(sx * sx + math.pow(v - 0.128, 2));
      if (r < 0.006) return (third, 1.12 - 40 * r);
    }
    if (has(LowTopTrim.tie) || has(LowTopTrim.stripedTie)) {
      if (front && wing > 0) {
        // (Down in to a waistcoat or a jacket's opening, else to the belt.)
        final end = w.vee == null ? waist - 0.03 : -0.6;
        final d = _tieAt(sx, v, end);
        final shown = w.vee == null || _veeAt(w, x, v) < 0 && v > w.vee!;
        if (shown && d < 0) {
          var ink = outer;
          if (has(LowTopTrim.stripedTie) &&
              ((v + sx * 0.8) / 0.026) % 1.0 < 0.36) {
            ink = third;
          }
          return (ink, l + 0.04 + 0.14 * rBell(d + 0.004, 0.003));
        }
        if (shown) l -= 0.2 * rSmooth(0.007, 0, d);
      }
    }
    if ((has(LowTopTrim.bowTie) || has(LowTopTrim.neckBow)) && front) {
      final top = (f.neckY - 0.05 * s - _upTo(0)) / s, y = v - top;
      final soft = has(LowTopTrim.neckBow);
      var d = _poly(
        soft
            ? const [
                0,
                0.005,
                0.03,
                0.021,
                0.05,
                0.014,
                0.046,
                -0.014,
                0,
                -0.005,
              ]
            : const [0, 0.0055, 0.034, 0.0165, 0.034, -0.0165, 0, -0.0055],
        x,
        y,
      );
      if (soft) {
        d = math.min(
          d,
          _poly(const [0.001, 0, 0.01, 0, 0.026, -0.055, 0.012, -0.052], x, y),
        );
      }
      final knot = _box(x, y, 0, 0, 0.0075, 0.0085);
      final e = math.min(d, knot);
      if (e < 0) {
        return (
          outer,
          l + 0.08 - 0.3 * rBell(knot, 0.0025) + 0.2 * rBell(e + 0.003, 0.002),
        );
      }
      l -= 0.22 * rSmooth(0.008, 0, e);
    }
    if (has(LowTopTrim.apron)) {
      final bibTop = 0.075;
      final wide = v > waist ? 0.08 + 0.05 * rSmooth(-0.05, waist, v) : 0.2;
      final on = front ? math.max(x - wide, v - bibTop) : 1.0;
      final strap = front
          ? _seg(x, v, 0.07, bibTop, 0.052, 0.19) - 0.0085
          : (v > 0.13 ? 1.0 : 9.0);
      final tie = (v - waist).abs() - 0.0085;
      final e = math.min(on, math.min(front ? strap : 9.0, tie));
      if (e < 0) {
        c = second;
        l += 0.03 + line(on + 0.006, 0.1) * (on < 0 ? 1 : 0);
        if (on < 0) {
          l += line(tie, 0.18);
          final pocket = _box(x, v, 0, waist - 0.075, 0.07, 0.034);
          if (pocket < 0) l += 0.03;
          l += line(pocket, 0.2) + (pocket < 0 ? line(x, 0.14) : 0);
        }
      } else {
        l -= 0.24 * rSmooth(0.01, 0, e);
      }
      if (!front) {
        final y = v - waist;
        final loop = _poly(
          const [0, 0.004, 0.03, 0.02, 0.05, 0.012, 0.046, -0.014, 0, -0.004],
          x,
          y,
        );
        final tail = _poly(
          const [0, 0, 0.008, 0, 0.026, -0.085, 0.014, -0.09],
          x,
          y,
        );
        if (math.min(loop, tail) < 0) return (second, l + 0.08);
      }
    }
    if (has(LowTopTrim.tiedJumper)) {
      final double d;
      if (front) {
        final arm = _seg(x, v, 0.115, 0.165, 0.004, 0.05) - 0.026;
        final tail = _poly(
          const [0.0, 0.045, 0.02, 0.045, 0.06, -0.085, 0.024, -0.095],
          x,
          v + (sx > 0 ? 0.0 : 0.018),
        );
        final knot = _box(x, v, 0, 0.046, 0.021, 0.022);
        d = math.min(math.min(arm, tail), knot);
        if (d < 0) {
          l = _Ps2Painter.lit(p) + 0.03 + line(knot, 0.3);
          l += line(math.max(arm, -0.03), 0.12);
        }
      } else {
        d = -(v - (-0.035 + 1.6 * x * x));
        if (d < 0) l = _Ps2Painter.lit(p) + 0.03;
      }
      if (d < 0) {
        c = second;
        l += 0.07 * math.sin((front ? v - x : u) * 2 * math.pi / 0.0125);
      } else {
        l -= 0.3 * rSmooth(0.014, 0, d);
      }
    }
    return (c, l);
  }

  // Its sleeves ([t]: 0 the shoulder, 1 the elbow, 2 the wrist).
  (_Rgb, double) _photoSleeve(
    LowTopLook w,
    _At p,
    double psi,
    double t,
    _Rgb c,
    double l,
  ) {
    if (w.trims.isEmpty) return (c, l);
    final has = w.trims.contains;
    final second = _topColour(ColorChannel.accent);
    final third = _topColour(ColorChannel.trim);
    final end = m.top.shape!.sleeve;
    final up = (end - t) * (end > 1 ? f.foreArm : f.upperArm) / s;
    if (has(LowTopTrim.yokeSleeves) || has(LowTopTrim.wedge)) {
      c = second;
    } else if (has(LowTopTrim.yoke) && t < 0.12) {
      c = second;
    }
    if (has(LowTopTrim.pearl)) c = _pearl(psi * 0.0009, t * 0.25, c);
    if (_punkSleeve(w, psi, t, up, c, l) case final on?) return on;
    if (has(LowTopTrim.reflective) && (up - 0.1).abs() < 0.019) {
      return ((up - 0.1).abs() < 0.0115 ? (0.86, 0.88, 0.9) : second, l);
    }
    if (has(LowTopTrim.sleeveBands)) {
      final d = t - 0.98 - 0.0011 * (psi - 90).abs();
      if (d > 0 && d < 0.48) {
        c = d < 0.16
            ? second
            : d < 0.32
            ? third
            : _topColour(ColorChannel.under);
      }
    }
    if (has(LowTopTrim.piping)) {
      l += _photoLine(up - 0.04, 0.1);
      if ((up - 0.036).abs() < 0.0026) c = second;
    }
    if (has(LowTopTrim.cuffRings)) {
      for (final at in const [0.045, 0.06, 0.075]) {
        if ((up - at).abs() < 0.004) return (third, l + 0.08);
      }
    }
    if (has(LowTopTrim.frogs)) {
      final e = up - 0.05 + 0.0003 * (psi - 90).abs();
      if (e < 0) c = second;
      l += _photoLine(e, 0.16);
    }
    if (has(LowTopTrim.braid)) {
      final seam = (psi - 90).abs() * 0.0009 - 0.009;
      if (seam < 0 || up < 0.017) {
        c = second;
        final a = seam < 0 ? t * 0.25 : psi * 0.0009;
        l += 0.16 * math.sin(a * 2 * math.pi / 0.011);
      }
    }
    if (has(LowTopTrim.fringed) && up < 0.045) {
      l += 0.22 * (0.5 - (((psi / 7) % 1.0) - 0.5).abs() * 2) - 0.1;
      l += _photoLine(up - 0.045, 0.3);
    }
    if (has(LowTopTrim.lettuce) && up < 0.014) {
      l += 0.16 * math.sin(psi * math.pi / 180 * 22);
    }
    if (has(LowTopTrim.cables)) {
      final cx = (psi - 90) * 0.0009;
      final wave = 0.0085 * math.sin(t * 2 * math.pi / 0.24);
      if (cx.abs() < 0.019) {
        final near = math.min((cx - wave).abs(), (cx + wave).abs());
        l += 0.13 * rSmooth(0.008, 0.002, near) - 0.1;
      }
    }
    return (c, l);
  }

  // What shows through a see-through one on the body.
  _Rgb _photoUnder(LowTopLook w, _At p) {
    final v = (p.y - _upTo(0)) / s, x = p.x.abs() / s;
    if (w.over case final inner?) {
      final neck = p.nz > 0 ? inner.neck + inner.round * x * x * 9 : 0.115;
      final arm = 0.137 - 0.42 * math.max(0, v);
      if (v > neck || inner.tank && v > -0.02 && x > arm) {
        final d = v > neck ? v - neck : x - arm;
        return skinLit(skinLight(p) - 0.12 * rSmooth(0.012, 0, d));
      }
      final end = switch (inner.end) {
        LowInnerEnd.chest => _upTo(-0.066),
        LowInnerEnd.belt => f.hipsY - 0.004 + m.bottom.rise,
        LowInnerEnd.hips => f.hipsY - 0.03 * s,
      };
      if (p.y < end) return _behindFringe(p);
      final rib = inner.tank && inner.weave == LowTopWeave.plain
          ? 0.05 * math.sin(x * 2 * math.pi / 0.0085)
          : 0.0;
      final edge = math.min(neck - v, inner.tank && v > -0.02 ? arm - x : 9.0);
      return _mul(
        _innerInk(inner, p.x, p.y),
        _Ps2Painter.lit(p) + rib - 0.14 * rBell(edge - 0.009, 0.0022),
      );
    }
    final belt = f.hipsY - 0.004 + m.bottom.rise;
    final neck = (p.nz > 0 ? 0.128 : 0.168) + 11 * x * x;
    if (v > neck) return skinLit(skinLight(p));
    if (p.y > belt - 0.02) {
      return _mul(_topColour(ColorChannel.under), _Ps2Painter.lit(p));
    }
    return _behindFringe(p);
  }

  // The film over it; what is sewn on it ([on], another colour than the
  // film's) nearly solid.
  _Rgb _photoClear(
    LowTopLook w,
    _Rgb behind,
    _Rgb on,
    _Rgb cloth,
    double u,
    double v,
    double turn,
    double l,
  ) {
    final has = w.trims.contains;
    final tint = has(LowTopTrim.pearl) ? on : _topColour(ColorChannel.top);
    var c = _film(
      behind,
      tint,
      u,
      v,
      turn: turn,
      haze: has(LowTopTrim.frosted) ? 0.36 : 0.1,
      l: l,
    );
    if (on != tint) c = _mix(c, cloth, 0.88);
    if (has(LowTopTrim.bubbles)) {
      // (Bubble wrap: round lenses in rows, each lit on its shoulder.)
      const at = 0.0115;
      final j = (v / at).floor();
      final x = ((u / at + 0.5 * (j % 2)) % 1.0 - 0.5) * 2;
      final y = (v / at - j - 0.5) * 2, r = math.sqrt(x * x + y * y);
      final spot = rBell(
        math.sqrt(math.pow(x + 0.3, 2) + math.pow(y - 0.35, 2)),
        0.3,
      );
      c = _mix(c, (1, 1, 1), 0.14 * rSmooth(1, 0.8, r) + 0.6 * spot);
      c = _mul(c, 1 - 0.16 * rBell(r - 0.92, 0.12));
    }
    return c;
  }
}
