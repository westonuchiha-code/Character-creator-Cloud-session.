/// Whole fronts (the owner's face photos; style only): lamps that take a
/// whole corner of the nose and not the body's small socket, a grille
/// that runs from lamp to lamp. Each is a part of its own slot and
/// reads only the body's mounts (the nose's panel, the sockets, the
/// bumper), so each is shaped again for every body:
///   [Headlights.boxFour]  two square lamps a side in a black box
///   [Headlights.slim]     a thin strip across the corner
///   [Headlights.popUp]    lamp boxes that rise out of the body ('lamps')
///   [Headlights.cutIn]    lamps sunk in funnels in a smooth nose
///   [Grille.chromeBar]    bright bars in a dark band, lamp to lamp
/// ([Headlights.roundEyes] and [Headlights.frogEye] are kit_retro.dart's
/// round pod, smooth.) Nothing here is a badge or lettering.
part of 'kit_build.dart';

/// How far a lid lies off the nose, and laps over its socket's edge.
const _lidOff = 0.004, _lidLap = 0.02;

/// How far a lid laps over [s]'s socket: over its top, under its foot,
/// inboard and outboard, each as far as the nose's panel has room.
(double top, double foot, double inner, double outer) _lidLaps(
  CarMounts m,
  OpeningMount s,
) {
  final nose = _Nose.of(m);
  if (nose == null) return (0.007, 0.007, 0.007, 0.007);
  double lap(double room) => (room - 0.006).clamp(0.005, _lidLap);
  final hh = s.height / 2, hw = s.width / 2;
  final g = m.find(MountKind.grille);
  return (
    lap(nose.y1 + 0.008 - (s.centre.y + hh)),
    lap(s.centre.y - hh - (nose.y0 - 0.008)),
    lap(g is OpeningMount ? s.centre.z - hw - g.width / 2 : _lidLap + 0.006),
    lap(nose.half(s.centre.y) - (s.centre.z + hw)),
  );
}

/// A pop-up headlamp's box on a body, in the car's side view (x toward
/// the nose, y up), shut: its lid lies on the bonnet (hinged at its
/// back edge) or, on a body with no bonnet, over the nose's socket
/// (hinged at its top edge), and turns up by [open] about the hinge.
/// The lamp is on the box's front face: under the lid's free edge, and
/// upright when the box is up.
class _PopUp {
  _PopUp({
    required this.hood,
    required this.hinge,
    required this.along,
    required this.length,
    required this.open,
    required this.face,
    required this.zi,
    required this.zo,
    required this.lift,
    required this.band,
  });

  /// On the bonnet (else: on the nose).
  final bool hood;

  /// The hinge and the unit way from it to the lid's free edge.
  final (double, double) hinge, along;

  /// The lid's length, how far it turns (radians), the lamp face's
  /// height.
  final double length, open, face;

  /// The lid's inner and outer edges across the car (from the middle).
  final double zi, zo;

  /// How much higher the lid lies [z] from the middle (a crowned
  /// bonnet).
  final double Function(double z) lift;

  /// The height of the indicator's band at the socket's foot.
  final double band;

  /// How far the lid's free edge stands over the lamp face (a brow).
  static const brow = 0.012;

  /// The lid's free edge, shut.
  (double, double) get free => at(length);

  /// The point [d] along the lid from the hinge, shut.
  (double, double) at(double d) =>
      (hinge.$1 + along.$1 * d, hinge.$2 + along.$2 * d);

  /// The lamp face's top and foot, shut: inside the body, leaning so
  /// that it is upright once the box is up.
  (double, double) get faceTop => at(length - brow);
  (double, double) get faceFoot {
    final t = faceTop;
    return (t.$1 - face * math.sin(open), t.$2 - face * math.cos(open));
  }

  /// Out of the lid's top (unit), and out of the lamp face, shut.
  (double, double) get normal => (-along.$2, along.$1);
  (double, double) get faceNormal => (math.cos(open), -math.sin(open));

  /// [p] turned with the box up.
  (double, double) up((double, double) p) {
    final dx = p.$1 - hinge.$1, dy = p.$2 - hinge.$2;
    final c = math.cos(open), s = math.sin(open);
    return (hinge.$1 + dx * c - dy * s, hinge.$2 + dx * s + dy * c);
  }

  /// The indicator band's height in [s]'s socket.
  static double bandOf(OpeningMount s) =>
      math.max(0.03, s.height * 0.28).clamp(0.0, s.height * 0.4);

  /// Null: the body gives no lamp sockets to place it by.
  static _PopUp? of(CarMounts m, OpeningMount s) {
    final band = bandOf(s);
    final b = m.find(MountKind.bonnet);
    if (b is PanelMount) {
      // The bonnet's side line, nose to hinge: its height and its half
      // width by how far forward.
      final line = [
        for (final p in b.outline)
          if (p.z > 0) p,
      ]..sort((p, q) => q.x.compareTo(p.x));
      if (line.length >= 2 && line.first.x - line.last.x >= 0.24) {
        (double, double) on(double x) {
          for (var i = 0; i + 1 < line.length; i++) {
            final p = line[i], q = line[i + 1];
            if (x <= p.x && x >= q.x && p.x - q.x > 1e-6) {
              final t = (p.x - x) / (p.x - q.x);
              return (p.y + (q.y - p.y) * t, p.z + (q.z - p.z) * t);
            }
          }
          final e = x > line.first.x ? line.first : line.last;
          return (e.y, e.z);
        }

        // (The lid is flat: it goes where the bonnet is flattest under
        // it, as near the nose as that is; over what swell is left it
        // lies on the swell's top.)
        double swellAt(double xf, double xh) {
          var most = 0.0;
          final yf = on(xf).$1, yh = on(xh).$1;
          for (var i = 1; i < 8; i++) {
            final x = xh + (xf - xh) * i / 8;
            most = math.max(
              most,
              on(x).$1 - (yh + (yf - yh) * (x - xh) / (xf - xh)),
            );
          }
          return most;
        }

        final back = line.last.x + 0.07;
        var xf = line.first.x - 0.035;
        var xh = math.max(xf - 0.165, back);
        var swell = swellAt(xf, xh);
        for (var x = xf - 0.01; swell > 0.005 && x - back >= 0.11; x -= 0.01) {
          final h = math.max(x - 0.165, back);
          final sw = swellAt(x, h);
          if (sw < swell - 1e-9) (xf, xh, swell) = (x, h, sw);
        }
        final yf = on(xf).$1, yh = on(xh).$1;
        final off = swell + _lidOff;
        final len = math.sqrt((xf - xh) * (xf - xh) + (yf - yh) * (yf - yh));
        final ux = (xf - xh) / len, uy = (yf - yh) / len;
        final w = s.width.clamp(0.16, 0.21);
        // (Clear of the nose's rounded corners.)
        final zo = [
          s.centre.z.abs() + w / 2,
          line.first.z - 0.012,
          on(xf).$2 - 0.03,
          on(xh).$2 - 0.03,
        ].reduce(math.min);
        final zi = math.max(zo - w, 0.1);
        const open = lampBoxHoodOpen;
        // The lamp face reaches from under the lid's brow down to where
        // the lid lay, the box up (just clear of it: over the opening
        // it leaves, never through it).
        final d = len - brow;
        final c = math.cos(open), sn = math.sin(open);
        final tx = xh + d * (ux * c - uy * sn);
        final ty = yh + off + d * (ux * sn + uy * c);
        final lay = yh + off + (tx - xh) * uy / ux;
        final face = (ty - lay - 0.002).clamp(0.03, 0.11);
        return _PopUp(
          hood: true,
          hinge: (xh, yh + off),
          along: (ux, uy),
          length: len,
          open: open,
          face: face,
          zi: zi,
          zo: zo,
          lift: b.crownAt,
          band: band,
        );
      }
    }
    // No bonnet: the lid is the plate over the socket (over the
    // indicator's band), the box swings out of the nose.
    final fr = _Frame.of(s);
    final (et, _, ei, eo) = _lidLaps(m, s);
    final hh = s.height / 2, hw = s.width / 2;
    final top = fr.at(0, hh + et, _lidOff),
        foot = fr.at(0, -hh + band, _lidOff);
    final len = (top - foot).length;
    final ux = (foot.x - top.x) / len, uy = (foot.y - top.y) / len;
    const open = lampBoxNoseOpen;
    final d = len - brow;
    final c = math.cos(open), sn = math.sin(open);
    // (No lower, up, than the lid's own foot shut: the indicator under
    // it stays in sight; no deeper, shut, than the nose has room.)
    final ty = top.y + d * (ux * sn + uy * c);
    final face = [
      0.07,
      ty - foot.y,
      (s.depth + 0.022 - _lidOff) / sn,
    ].reduce(math.min);
    final zc = s.centre.z.abs();
    return _PopUp(
      hood: false,
      hinge: (top.x, top.y),
      along: (ux, uy),
      length: len,
      open: open,
      face: math.max(face, 0.03),
      zi: zc - hw - ei,
      zo: zc + hw + eo,
      lift: (_) => 0,
      band: band,
    );
  }
}

/// [k]'s pieces that are inside the body until a part opens, by name:
/// the part's id (a pop-up lamp's box under its lid).
Map<String, String> kitShownWith(KitSpec k) => {
  if (k.headlights.lids)
    for (final s in const ['right', 'left']) ...{
      'lid.head.$s.under': lampLidsId,
      'lid.head.$s.box': lampLidsId,
      'light.head.$s': lampLidsId,
      'lens.head.$s': lampLidsId,
    },
};

/// [k]'s parts that open, on [m] (the pop-up lamps' boxes).
List<CarMover> kitMovers(KitSpec k, CarMounts m) {
  if (!k.headlights.lids) return const [];
  final s = m.find(MountKind.headSocket, CarSide.right);
  if (s is! OpeningMount) return const [];
  final box = _PopUp.of(m, s);
  if (box == null) return const [];
  // (One line across the car: the two boxes' hinges.)
  return [
    CarMover(
      lampLidsId,
      Vector3(box.hinge.$1, box.hinge.$2 + box.lift((box.zi + box.zo) / 2), 0),
      Vector3(0, 0, 1),
      box.open,
    ),
    // (Each box on a part of its own on that, about the same line: turned
    // back down by as much.)
    for (final side in const [CarSide.right, CarSide.left])
      CarMover(
        lampWinkId(side),
        Vector3(
          box.hinge.$1,
          box.hinge.$2 + box.lift((box.zi + box.zo) / 2),
          0,
        ),
        Vector3(0, 0, 1),
        -box.open,
        on: lampLidsId,
      ),
  ];
}

/// A corner of the nose under a smooth panel.
typedef _Cheek = ({
  _Nose nose,
  double zi,
  double Function(double y) zo,
  double sg,
  Facets plate,
});

extension _Faces on _Kit {
  /// The smooth panel over [side]'s corner of the nose (null: the body
  /// gives nothing to place it by).
  _Cheek? _cheekPlate(CarSide side) {
    final nose = _Nose.of(m);
    final zi = _cheekEdge();
    if (nose == null || zi == null) return null;
    final sg = side.sign;
    double zo(double y) => nose.half(y) - 0.006;
    final plate = f('pod.${side.name}', paint: true, extra: true, onNose: true);
    return (nose: nose, zi: zi, zo: zo, sg: sg, plate: plate);
  }

  /// A cheek's smooth panel on the nose from [zi] to [zo] across (on the
  /// side [sg]), cut into cells round [hole] (a thing standing on it at
  /// the height y, z across, half as tall and as wide as hh and hw):
  /// each cell is drawn in its own place, and none lies behind the
  /// thing's foot.
  void _cheekSkin(
    Facets to,
    _Nose nose,
    double sg,
    double zi,
    double Function(double y) zo, {
    (double y, double z, double hh, double hw)? hole,
  }) {
    final y0 = nose.y0, y1 = nose.y1;
    void cell(
      double ya,
      double yb,
      double Function(double y) za,
      double Function(double y) zb,
    ) {
      if (yb - ya < 0.002) return;
      if (zb(ya) - za(ya) < 0.002 && zb(yb) - za(yb) < 0.002) return;
      _nosePlate(
        to,
        nose,
        ya,
        yb,
        (y) => sg * za(y),
        (y) => sg * math.max(za(y), zb(y)),
        _retroOff,
        _nosePaint,
      );
    }

    if (hole == null) {
      cell(y0, y1, (_) => zi, zo);
      return;
    }
    final (yc, zc, hh, hw) = hole;
    final ya = (yc - hh).clamp(y0, y1).toDouble();
    final yb = (yc + hh).clamp(y0, y1).toDouble();
    final z0 = math.max(zi, zc - hw);
    double z1(double y) => math.min(zo(y), zc + hw);
    cell(y0, ya, (_) => zi, zo);
    cell(yb, y1, (_) => zi, zo);
    cell(ya, yb, (_) => zi, (_) => z0);
    cell(ya, yb, z1, zo);
  }

  /// An upright box standing on a cheek: [hw] by [hh] (halves) about
  /// ([yc], [zc] across), its face [depth] before the nose's most
  /// forward point behind it; its walls run back to the nose. Its
  /// face's frame.
  _Frame _standBox(
    Facets to,
    _Cheek c,
    double yc,
    double zc,
    double hw,
    double hh,
    double depth,
    Cover wall,
  ) {
    final nose = c.nose;
    var front = 0.0;
    for (final y in [yc - hh, yc + hh, ...nose.kinks(yc - hh, yc + hh)]) {
      front = math.max(front, nose.out(y.clamp(nose.y0, nose.y1)));
    }
    final fr = _Frame.facing(
      Vector3(front + _retroOff + depth, yc, c.sg * zc),
      Vector3(1, 0, 0),
      side: c.sg,
    );
    final ring = _Hole(0, 0, hw, hh, 4, Atlas.head).ring();
    final rim = [for (final (x, y) in ring) fr.at(x, y)];
    final seat = [
      for (final p in rim)
        nose.at(p.y.clamp(nose.y0, nose.y1), p.z, _retroOff + 0.0008),
    ];
    final mid = fr.at(0, 0, -depth / 2);
    for (var i = 0; i < 4; i++) {
      final j = (i + 1) % 4;
      to.bent(
        seat[i],
        seat[j],
        rim[j],
        rim[i],
        wall,
        toward: (seat[i] + rim[j]) / 2.0 - mid,
      );
    }
    return fr;
  }

  /// The covers a box of lamps takes: a clear sheet before it, or a lid
  /// over its top edge.
  void _boxCovers(CarSide side, _Frame fr, double hw, double hh) {
    // (Before the lamps' bezels.)
    const zc = 0.028;
    switch (k.covers) {
      case LightCovers.none || LightCovers.yellow:
        break;
      case LightCovers.clear || LightCovers.smoked:
        f(
          'cover.head.${side.name}',
          clear: k.covers == LightCovers.smoked ? smokedLens : lensTint,
          extra: true,
          onNose: true,
        ).face(
          [
            fr.at(-hw, hh, zc),
            fr.at(hw, hh, zc),
            fr.at(hw, -hh, zc),
            fr.at(-hw, -hh, zc),
          ],
          _none,
          toward: fr.n,
        );
      case LightCovers.eyelids:
        final lid = f(
          'eyelid.${side.name}',
          paint: true,
          extra: true,
          onNose: true,
        );
        // A brow out over the lamps' bezels, a lip down before them.
        final top = [
          fr.at(-hw - 0.004, hh + 0.003, -0.012),
          fr.at(hw + 0.004, hh + 0.003, -0.012),
          fr.at(hw + 0.004, hh + 0.003, zc),
          fr.at(-hw - 0.004, hh + 0.003, zc),
        ];
        final lip = [
          top[3],
          top[2],
          fr.at(hw + 0.004, hh * 0.45, zc),
          fr.at(-hw - 0.004, hh * 0.45, zc),
        ];
        lid.face(top, _nosePaint, toward: Vector3(0, 1, 0));
        lid.face(top, _black, toward: Vector3(0, -1, 0));
        lid.face(lip, _nosePaint, toward: fr.n);
        lid.face(lip, _black, toward: -fr.n);
    }
  }

  // --- Box four -------------------------------------------------------------

  /// [Headlights.boxFour] on [mount]'s side: a smooth cheek, a black box
  /// standing on it, two square lamps in bright frames in its face (the
  /// inner one the high beam), an amber indicator at its outer end.
  void _boxLamps(
    OpeningMount mount,
    Facets body,
    Facets lens,
    Facets ind,
    Facets glass,
  ) {
    final c = _cheekPlate(mount.side);
    if (c == null) return;
    final nose = c.nose;
    const gap = 0.008, wi = 0.022, depth = 0.026;
    final hh = math.min(0.06, (nose.height - 0.016) / 2);
    if (hh < 0.03) return;
    final double yc = mount.centre.y.clamp(
      nose.y0 + hh + 0.008,
      math.max(nose.y0 + hh + 0.008, nose.y1 - hh - 0.008),
    );
    final za = c.zi + 0.012;
    final zb = math.min(c.zo(yc - hh), c.zo(yc + hh)) - 0.01;
    final hw = (zb - za) / 2;
    if (hw < 0.07) return;
    _cheekSkin(
      c.plate,
      nose,
      c.sg,
      c.zi,
      c.zo,
      hole: (yc, (za + zb) / 2, hh - 0.004, hw - 0.004),
    );
    final fr = _standBox(body, c, yc, (za + zb) / 2, hw, hh, depth, _black);
    body.face(
      [fr.at(-hw, hh), fr.at(hw, hh), fr.at(hw, -hh), fr.at(-hw, -hh)],
      _black,
      toward: fr.n,
    );
    final a = _sub(Atlas.head, 0, 0, 16, 16);
    final b = _sub(Atlas.head, 16, 0, 16, 16);
    final lh = hh - gap, lw = (2 * hw - 4 * gap - wi) / 2;
    final xi = hw - gap - wi / 2;
    final x1 = hw - 2 * gap - wi - lw / 2, x2 = x1 - gap - lw;
    // (Deep bright bezels: each lens well behind its rim.)
    _drum(body, ind, fr, _Hole(xi, 0, wi / 2, lh, 4, b), 0.022, wall: _chrome);
    for (final (x, to) in [
      (x1, lens),
      (x2, f('light.head.${mount.side.name}.high', onNose: true)),
    ]) {
      final hole = _Hole(x, 0, lw / 2, lh, 4, a);
      _drum(body, to, fr, hole, 0.022, wall: _chrome);
      glass.face(
        [for (final (px, py) in hole.ring(0.74)) fr.at(px, py, 0.016)],
        _none,
        toward: fr.n,
      );
    }
    _boxCovers(mount.side, fr, hw, hh);
  }

  // --- Slim -----------------------------------------------------------------

  /// [Headlights.slim] on [mount]'s side: a smooth cheek, a thin dark
  /// strip standing a little off it right across, the lamp its whole
  /// face (the indicator its outer end).
  void _slimLamp(
    OpeningMount mount,
    Facets body,
    Facets lens,
    Facets ind,
    Facets glass,
  ) {
    final c = _cheekPlate(mount.side);
    if (c == null) return;
    final nose = c.nose;
    const hh = 0.021, depth = 0.016, rim = 0.004;
    if (nose.height < 2 * hh + 0.02) return;
    final double yc = (mount.centre.y + mount.height / 2 - hh).clamp(
      nose.y0 + hh + 0.01,
      nose.y1 - hh - 0.008,
    );
    final za = c.zi + 0.008;
    final zb = math.min(c.zo(yc - hh), c.zo(yc + hh)) - 0.006;
    final hw = (zb - za) / 2;
    if (hw < 0.06) return;
    _cheekSkin(
      c.plate,
      nose,
      c.sg,
      c.zi,
      c.zo,
      hole: (yc, (za + zb) / 2, hh - 0.004, hw - 0.004),
    );
    final fr = _standBox(body, c, yc, (za + zb) / 2, hw, hh, depth, _black);
    // The dark rim round the lamp.
    for (final (x0, x1, y0, y1) in [
      (-hw, hw, hh - rim, hh),
      (-hw, hw, -hh, -hh + rim),
      (-hw, -hw + rim, -hh + rim, hh - rim),
      (hw - rim, hw, -hh + rim, hh - rim),
    ]) {
      body.face(
        [fr.at(x0, y1), fr.at(x1, y1), fr.at(x1, y0), fr.at(x0, y0)],
        _black,
        toward: fr.n,
      );
    }
    // The lamp, set back in the rim: the stock lamp's picture, its amber
    // end outboard.
    final iw = hw - rim, ih = hh - rim;
    const zl = -0.012;
    final c0 = fr.at(0, 0, zl / 2);
    for (final (ax, ay, bx, by) in [
      (-iw, ih, iw, ih),
      (iw, ih, iw, -ih),
      (iw, -ih, -iw, -ih),
      (-iw, -ih, -iw, ih),
    ]) {
      final q = [
        fr.at(ax, ay),
        fr.at(bx, by),
        fr.at(bx, by, zl),
        fr.at(ax, ay, zl),
      ];
      body.face(q, _chrome, toward: c0 - (q[0] + q[2]) / 2.0);
    }
    final map = Mapped(_lensMap(fr, _Hole(0, 0, iw, ih, 4, Atlas.head), 1));
    final cut = iw * (1 - 2 * (9 - 0.3) / (Atlas.head.w - 0.6));
    void band(Facets to, double x0, double x1) => to.face(
      [
        fr.at(x0, ih, zl),
        fr.at(x1, ih, zl),
        fr.at(x1, -ih, zl),
        fr.at(x0, -ih, zl),
      ],
      map,
      toward: fr.n,
      lamp: true,
    );
    band(lens, -iw, cut);
    band(ind, cut, iw);
    for (final (x0, x1) in [(-iw, cut), (cut, iw)]) {
      glass.face(
        [
          fr.at(x0, ih, -0.003),
          fr.at(x1, ih, -0.003),
          fr.at(x1, -ih, -0.003),
          fr.at(x0, -ih, -0.003),
        ],
        _none,
        toward: fr.n,
      );
    }
    _boxCovers(mount.side, fr, hw, hh);
  }

  // --- Pop-up headlamps -----------------------------------------------------

  /// [Headlights.popUp] at [mount]'s corner ([fr], [hw] by [hh] halves):
  /// a lamp box that rises with [lampLidsId], on its own side's part
  /// ([lampWinkId]). Its lid, in the body
  /// colour, lies on the bonnet (on a body with none: over the nose's
  /// socket); the lamp is on the box's front face, hidden in the body
  /// until the box is up. The socket in the nose is plated over in the
  /// body colour; the indicator stays in a band at its foot, in sight
  /// with the lamps down. [tint]: the lamp's glass.
  void _lampBox(OpeningMount mount, _Frame fr, double hw, double hh, int tint) {
    final box = _PopUp.of(m, mount);
    if (box == null) return;
    final s = mount.side.name, sg = mount.side.sign;
    final rides = lampWinkId(mount.side);
    final lid = f('lid.head.$s', paint: true, extra: true, mover: rides);
    final under = f('lid.head.$s.under', extra: true, mover: rides);
    // (The box's sides, in the body colour: in the body, the box down.)
    final sides = f('lid.head.$s.box', paint: true, extra: true, mover: rides);
    final lens = f('light.head.$s', mover: rides);
    final glass = f('lens.head.$s', clear: tint, mover: rides);
    // (What lies on the nose sorts as the nose's other skins do.)
    final line = f('lamp.head.$s');
    final tile = Atlas.head;
    final (et, _, ei, eo) = _lidLaps(m, mount);
    final x0 = -hw - ei, x1 = hw + eo;
    final yBand = -hh + box.band, yTop = hh + et;

    // The indicator: a band across the socket's foot (the tile's outer
    // nine columns), set back in the socket as every lens is; over it a
    // shelf in the body colour from the plate (or the lid) back to it.
    const zInd = -0.013;
    f('pod.$s', paint: true, extra: true, onNose: true).face(
      [
        fr.at(x0, yBand, _lidOff),
        fr.at(x1, yBand, _lidOff),
        fr.at(hw, yBand, zInd),
        fr.at(-hw, yBand, zInd),
      ],
      _nosePaint,
      toward: -fr.u,
    );
    f('light.head.$s.ind', onNose: true).face(
      [
        fr.at(-hw, yBand, zInd),
        fr.at(hw, yBand, zInd),
        fr.at(hw, -hh, zInd),
        fr.at(-hw, -hh, zInd),
      ],
      Mapped((p) {
        final (x, y) = fr.of(p);
        return tile.at(
          (0.5 - x / (2 * hw)) * 9 / tile.w,
          (yBand - y) / box.band,
        );
      }),
      toward: fr.n,
      lamp: true,
    );

    // The box, shut. (Across: the lid's edges; the cheeks and the lamp
    // stand a little in from them.)
    Vector3 p((double, double) at, double z) =>
        Vector3(at.$1, at.$2 + box.lift(z), sg * z);
    final zi = box.zi, zo = box.zo;
    final n = Vector3(box.normal.$1, box.normal.$2, 0);
    // (The box lies on the bonnet, or on the nose, as a skin on a
    // bigger panel: it sorts as if well off it, its own pieces among
    // themselves by which is nearer.)
    final off = box.hood ? n * 0.5 : _onNose;
    for (final on in [lid, under, sides, lens, glass]) {
      on.sortBy = off;
    }
    // (What stays on the body under the box, its seam and the opening,
    // sorts between the panel and the box.)
    final onBody = box.hood ? n * 0.2 : _onNose;
    line.sortBy = onBody;
    final nf = Vector3(box.faceNormal.$1, box.faceNormal.$2, 0);
    final hinge = box.hinge, free = box.free;
    final top = box.faceTop, foot = box.faceFoot;
    final q = [p(hinge, zi), p(hinge, zo), p(free, zo), p(free, zi)];
    lid.face(q, _nosePaint, toward: n);
    under.face([for (final v in q) v - n * 0.0015], _black, toward: -n);
    // Round the lid: a dark line on the body. (With the box up its dark
    // floor lies over the opening it leaves. On the nose the line stops
    // at the lid's foot: the indicator's band is under it.)
    const edge = 0.004;
    final h0 = box.at(-edge), f0 = box.at(box.length + (box.hood ? edge : 0));
    final hl = box.at(0), fl = box.free;
    Vector3 low((double, double) at, double z) => p(at, z) - n * 0.002;
    for (final (i, (a, za, b, zb)) in [
      (h0, zi - edge, hl, zo + edge),
      (hl, zi - edge, fl, zi),
      (hl, zo, fl, zo + edge),
      (fl, zi - edge, f0, zo + edge),
    ].indexed) {
      if (i == 3 && !box.hood) continue;
      line.face(
        [low(a, za), low(a, zb), low(b, zb), low(b, za)],
        _black,
        toward: n,
      );
    }
    const inset = 0.007;
    final ci = zi + inset, co = zo - inset;
    for (final (z, out) in [(ci, -sg), (co, sg)]) {
      final t = [p(hinge, z), p(top, z), p(foot, z)];
      sides.face(t, _nosePaint, toward: Vector3(0, 0, out));
      under.face(
        [for (final v in t) v - Vector3(0, 0, out * 0.0015)],
        _black,
        toward: Vector3(0, 0, -out),
      );
    }
    // Its floor (seen from low down, the box up).
    under.face(
      [p(hinge, ci), p(hinge, co), p(foot, co), p(foot, ci)],
      _black,
      toward: -n,
    );
    // The front: a dark surround, the lamp in it, its glass.
    under.face(
      [p(top, ci), p(top, co), p(foot, co), p(foot, ci)],
      _black,
      toward: nf,
    );
    const rim = 0.008;
    final down = Vector3(foot.$1 - top.$1, foot.$2 - top.$2, 0) / box.face;
    Vector3 on(double z, double d, double off) =>
        p(top, z) + down * d + nf * off;
    final li = ci + rim, lo = co - rim;
    lens.face(
      [
        on(li, rim, 0.002),
        on(lo, rim, 0.002),
        on(lo, box.face - rim, 0.002),
        on(li, box.face - rim, 0.002),
      ],
      Mapped((v) {
        // (The tile's lamp: from its ninth column, the indicator's
        // end, outboard.)
        final across = ((lo - v.z.abs()) / (lo - li)).clamp(0.0, 1.0);
        final dn = (v - p(top, v.z.abs())).dot(down);
        return tile.at(
          (9.3 + across * (tile.w - 9.3)) / tile.w,
          (dn - rim) / (box.face - 2 * rim),
        );
      }),
      toward: nf,
      lamp: true,
    );
    glass.face(
      [
        on(li, rim, 0.004),
        on(lo, rim, 0.004),
        on(lo, box.face - rim, 0.004),
        on(li, box.face - rim, 0.004),
      ],
      _none,
      toward: nf,
    );

    if (box.hood) {
      // The socket's plate: the nose is smooth, lamps down or up.
      final plate = [
        fr.at(x0, yTop, _lidOff),
        fr.at(x1, yTop, _lidOff),
        fr.at(x1, yBand, _lidOff),
        fr.at(x0, yBand, _lidOff),
      ];
      f(
        'pod.$s',
        paint: true,
        extra: true,
        onNose: true,
      ).face(plate, _nosePaint, toward: fr.n);
    }
  }

  // --- Cut-in ---------------------------------------------------------------

  /// [Headlights.cutIn] in [mount]'s socket: the socket's mouth closed
  /// in the body colour, a round funnel cut in it to a round lamp at the
  /// socket's back, a small one beside it to the indicator.
  void _cutIn(
    OpeningMount mount,
    _Frame fr,
    double hw,
    double hh,
    double zLens,
    Facets lens,
    Facets ind,
    Facets glass,
    Tex a,
    Tex b,
  ) {
    final skin = f('pod.${mount.side.name}', paint: true, extra: true);
    const z = -0.0015;
    // The big lamp outboard, as big as the socket lets it be.
    final r = math.min(hh, 0.62 * hw) - 0.005;
    final split = hw - 2 * r - 0.016;
    final rs = math.min(0.6 * r, (split + hw) / 2 - 0.008);
    for (final (x0, x1, hole, to) in [
      (split, hw, _Hole((split + hw) / 2, 0, r, r, 8, a), lens),
      (-hw, split, _Hole((split - hw) / 2, 0, rs, rs, 8, b), ind),
    ]) {
      _unit(
        skin,
        to,
        fr,
        x0,
        x1,
        -hh,
        hh,
        hole,
        z,
        zLens,
        _nosePaint,
        bowl: _nosePaint,
      );
      glass.face(
        [for (final (x, y) in hole.ring(0.8)) fr.at(x, y, zLens + 0.007)],
        _none,
        toward: fr.n,
      );
    }
  }

  // --- The chrome bars ------------------------------------------------------

  /// [Grille.chromeBar]: a dark band across the nose at the lamps'
  /// height, from one lamp to the other, bright bars along it and a
  /// bright edge over and under it.
  void _barGrille() {
    final nose = _Nose.of(m);
    final zc = _cheekEdge();
    final s = m.find(MountKind.headSocket, CarSide.right);
    if (nose == null || zc == null || s is! OpeningMount) return;
    final g = f('grille', onNose: true);
    final want = math.max(s.height, 0.1) / 2 + 0.008;
    final ya = math.max(nose.y0, s.centre.y - want);
    final yb = math.min(nose.y1, s.centre.y + want);
    if (yb - ya < 0.05) return;
    const edge = 0.007;
    for (final k in [1.0, -1.0]) {
      _nosePlate(g, nose, ya, yb, (_) => 0, (_) => k * zc, _retroOff, _black);
      for (final (y0, y1) in [(ya, ya + edge), (yb - edge, yb)]) {
        _nosePlate(
          g,
          nose,
          y0,
          y1,
          (_) => 0,
          (_) => k * zc,
          _retroOff + 0.002,
          _chrome,
        );
      }
      _ribs(
        g,
        nose,
        ya + edge + 0.004,
        yb - edge - 0.004,
        (_) => math.min(k * 0.004, k * (zc - 0.01)),
        (_) => math.max(k * 0.004, k * (zc - 0.01)),
        _retroOff,
        _chrome,
      );
    }
  }
}
