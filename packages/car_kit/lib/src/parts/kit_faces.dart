/// Whole fronts (the owner's face photos; style only): lamps that take a
/// whole corner of the nose and not the body's small socket, a grille
/// that runs from lamp to lamp. Each is a part of its own slot and
/// reads only the body's mounts (the nose's panel, the sockets, the
/// bumper), so each is shaped again for every body:
///   [Headlights.boxFour]  two square lamps a side in a black box
///   [Headlights.slim]     a thin strip across the corner
///   [Headlights.popUp]    lids over the lamps that swing up ('lamps')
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

/// [k]'s parts that open, on [m] (the lamps' lids).
List<CarMover> kitMovers(KitSpec k, CarMounts m) {
  if (!k.headlights.lids) return const [];
  final s = m.find(MountKind.headSocket, CarSide.right);
  if (s is! OpeningMount) return const [];
  final fr = _Frame.of(s);
  final hinge = fr.at(0, s.height / 2 + _lidLaps(m, s).$1, _lidOff);
  // (One line across the car: the two lids' hinges.)
  return [
    CarMover(
      lampLidsId,
      Vector3(hinge.x, hinge.y, 0),
      Vector3(0, 0, 1),
      lampLidsOpen,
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
      case LightCovers.clear:
        f(
          'cover.head.${side.name}',
          clear: lensTint,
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

  // --- Pop-up lids ----------------------------------------------------------

  /// [Headlights.popUp]'s lid over [mount]'s socket ([fr], [hw] by [hh]
  /// halves): a plate in the body colour lying on the nose, a dark line
  /// round it, a cheek down each end; it turns up about its top edge
  /// with [lampLidsId].
  void _lampLid(OpeningMount mount, _Frame fr, double hw, double hh) {
    final s = mount.side.name;
    final lid = f('lid.head.$s', paint: true, extra: true, mover: lampLidsId);
    final under = f('lid.head.$s.under', extra: true, mover: lampLidsId);
    const z = _lidOff;
    // (Across, the frame's first way is outboard.)
    final (et, eb, ei, eo) = _lidLaps(m, mount);
    final x0 = -hw - ei, x1 = hw + eo, y0 = -hh - eb, y1 = hh + et;
    final q = [
      fr.at(x0, y1, z),
      fr.at(x1, y1, z),
      fr.at(x1, y0, z),
      fr.at(x0, y0, z),
    ];
    lid.face(q, _nosePaint, toward: fr.n);
    under.face([for (final p in q) p - fr.n * 0.001], _black, toward: -fr.n);
    // Its ends: with the lid up they close its sides (shut, they lie in
    // the socket).
    final back = math.min(0.026, mount.depth - 0.004);
    if (back > 0.008) {
      for (final x in [-hw + 0.003, hw - 0.003]) {
        final t = [
          fr.at(x, hh - 0.002, z - 0.001),
          fr.at(x, -hh + 0.002, z - 0.001),
          fr.at(x, hh - 0.002, -back),
        ];
        final out = fr.a * (x < 0 ? -1.0 : 1.0);
        lid.face(t, _nosePaint, toward: out);
        under.face(t, _black, toward: -out);
      }
    }
    // The line round the lid: a dark margin on the nose.
    const m0 = 0.004;
    final line = f('lamp.head.$s');
    for (final (a0, a1, b0, b1) in [
      (x0 - m0, x1 + m0, y1, y1 + m0),
      (x0 - m0, x1 + m0, y0 - m0, y0),
      (x0 - m0, x0, y0, y1),
      (x1, x1 + m0, y0, y1),
    ]) {
      line.face(
        [
          fr.at(a0, b1, 0.0015),
          fr.at(a1, b1, 0.0015),
          fr.at(a1, b0, 0.0015),
          fr.at(a0, b0, 0.0015),
        ],
        _black,
        toward: fr.n,
      );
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
