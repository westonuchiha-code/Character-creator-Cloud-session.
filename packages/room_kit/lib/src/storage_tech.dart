part of 'storage_objects.dart';

// The bigger old tech (storage_objects.dart's library): two beige
// drives, a carton of tapes, a home computer of our own with its
// monitor and data recorder, and four CD racks.

const _beige = 0xFFE2D6BA, _beigeDark = 0xFF4A4650, _kraft = 0xFFC8A070;
const _boardIn = 0xFF9C7C54, _caseGrey = 0xFF3A3A42, _keyPlate = 0xFF2A2830;
const _rackBlack = 0xFF2A2A30, _wire = 0xFFF06AAE, _acrylic = 0xFFF0C030;
const _wood = 0xFFB07A44;

// ------------------------------------------------------ beige drives

/// A box [w] × [h] × [d] standing on y = 0, front at +z: its top and
/// sides in [shell] (the top as [top]), its front in [frontTex] (swapped
/// for [frontAlt]) with the hole [hole] (s0, t0, s1, t1) left open and
/// [depth] deep inside it (its walls [inner], its back [back]).
List<_Pc> _cabinet(
  double w,
  double h,
  double d, {
  required _Look top,
  required _Look shell,
  required String frontTex,
  required String frontAlt,
  required (double, double, double, double) hole,
  required double depth,
  required _Look inner,
  required _Look back,
}) {
  final x0 = -w / 2, x1 = w / 2, z1 = d / 2;
  final front = _Look(_pic, tex: frontTex, alt: frontAlt);
  final (s0, t0, s1, t1) = hole;
  final hx0 = x0 + s0 * w, hx1 = x0 + s1 * w;
  final hy1 = h * (1 - t0), hy0 = h * (1 - t1);
  final zi = z1 - depth;
  return [
    ..._box(
      x0,
      x1,
      0,
      h,
      -d / 2,
      z1,
      top: _F.plain(top, nu: 3, nv: 4),
      back: _F.plain(shell, nu: 2),
      left: _F.plain(shell, nu: 3),
      right: _F.plain(shell, nu: 3),
      front: _F(
        (s, t) => _inR(hole, s, t) ? null : front,
        ss: _cuts([s0, s1, 0.5]),
        ts: _cuts([t0, t1]),
      ),
    ),
    // The hole's walls and its back.
    ..._face(
      _v(hx0, hy1, zi),
      _v(hx1 - hx0, 0, 0),
      _v(0, 0, depth),
      _all(inner),
      ss: _even(3),
    ),
    ..._face(
      _v(hx0, hy0, z1),
      _v(hx1 - hx0, 0, 0),
      _v(0, 0, -depth),
      _all(inner),
      ss: _even(3),
    ),
    ..._face(
      _v(hx0, hy1, zi),
      _v(0, 0, depth),
      _v(0, hy0 - hy1, 0),
      _all(inner),
    ),
    ..._face(
      _v(hx1, hy1, z1),
      _v(0, 0, -depth),
      _v(0, hy0 - hy1, 0),
      _all(inner),
    ),
    ..._face(
      _v(hx0, hy1, zi),
      _v(hx1 - hx0, 0, 0),
      _v(0, hy0 - hy1, 0),
      _all(back),
      ss: _even(3),
    ),
  ];
}

/// A beige 5.25 inch drive of our own: a dark band round the slot, a
/// disk pushed half in (its label end out), the latch up.
void _drive525(ShapeKit k) {
  const w = 0.205, h = 0.08, d = 0.26, depth = 0.012;
  const hole = (0.125, 0.48, 0.875, 0.6);
  const shell = _Look(_beige, tex: 'sg_plastic');
  final ps = <_Pc>[
    ..._cabinet(
      w,
      h,
      d,
      top: const _Look(_beige, tex: 'sg_beigeTop'),
      shell: shell,
      frontTex: 'sg_d5FrontA',
      frontAlt: 'sg_d5FrontB',
      hole: hole,
      depth: depth,
      inner: const _Look(_beigeDark),
      back: const _Look(0xFF16141A),
    ),
  ];
  // The disk: from just short of the slot's back to 55 mm out.
  const z1 = d / 2 + 0.055, z0 = d / 2 - depth + 0.0005;
  const y0 = h * (1 - 0.6) + 0.002;
  const label = (0.32, 0.5, 0.92, 0.92);
  const labelL = _Look(
    _pic,
    tex: 'sg_f5LabelB',
    alt: 'sg_f5LabelA',
    rect: label,
  );
  const sleeve = _Look(_sleeveBlack, tex: 'sg_sleeve');
  const edge = _Look(_sleeveBlack, tex: _edgeLook);
  final (cs, ct) = _rectCuts([label], nu: 3, nv: 2);
  ps.addAll(
    _box(
      -0.0665,
      0.0665,
      y0,
      y0 + 0.0016,
      z0,
      z1,
      top: _F((s, t) => _inR(label, s, t) ? labelL : sleeve, ss: cs, ts: ct),
      front: _F.plain(edge, nu: 2),
      left: _F.plain(edge),
      right: _F.plain(edge),
    ),
  );
  // The latch, turned up out of the slot's way.
  const lx = 0.062, ly = h * (1 - 0.48) + 0.002;
  ps.addAll(
    _box(
      lx,
      lx + 0.028,
      ly,
      ly + 0.006,
      d / 2,
      d / 2 + 0.01,
      top: _F.plain(const _Look(_dark)),
      front: _F.plain(const _Look(_dark)),
      left: _F.plain(const _Look(_dark)),
      right: _F.plain(const _Look(_dark)),
      bottom: _F.plain(const _Look(_dark)),
    ),
  );
  _add(k, ps, Matrix4.rotationY(0.2));
}

/// A beige box drive of our own for the big cartridges: a slot closed
/// by its dark flap, an eject button, lights, louvres on top.
void _cartDrive(ShapeKit k) {
  const w = 0.165, h = 0.055, d = 0.25;
  const hole = (0.094, 0.318, 0.898, 0.59);
  final ps = _cabinet(
    w,
    h,
    d,
    top: const _Look(_beige, tex: 'sg_beigeTop'),
    shell: const _Look(_beige, tex: 'sg_plastic'),
    frontTex: 'sg_cdFrontA',
    frontAlt: 'sg_cdFrontB',
    hole: hole,
    depth: 0.003,
    inner: const _Look(_beigeDark),
    back: const _Look(_beigeDark, tex: 'sg_cdFlap'),
  );
  _add(k, ps, Matrix4.rotationY(-0.2));
}

// --------------------------------------------------------- tape box

/// A cassette in its box standing on its long edge at [x] (spine up):
/// the card's spine (row [row] of the spines) on top, the card's front
/// (card [card]) on its sides, the box's ends.
List<_Pc> _standingCase(double x, double z, int row, int card) {
  const t = 0.017, h = 0.069, l = 0.111;
  final spine = _Look(
    _pic,
    tex: 'sg_tSpinesA',
    alt: 'sg_tSpinesB',
    pic: (0, row / tSpineRows, 1, (row + 1) / tSpineRows),
  );
  final face = _Look(
    _pic,
    tex: 'sg_tCards',
    pic: (card / 4, 0, (card + 1) / 4, 1),
  );
  const end = _Look(_caseGrey, tex: 'sg_tEnd');
  // (The spine's picture runs along the box: its top turned a quarter.)
  return [
    ..._face(
      _v(x - t / 2, h + 0.004, z + l / 2),
      _v(0, 0, -l),
      _v(t, 0, 0),
      (_, _) => spine,
      ss: _even(2),
    ),
    ..._box(
      x - t / 2,
      x + t / 2,
      0.004,
      h + 0.004,
      z - l / 2,
      z + l / 2,
      front: _F.plain(end),
      back: _F.plain(end),
      left: _F.plain(face, nu: 2),
      right: _F.plain(face, nu: 2),
    ),
  ];
}

/// A cassette box lying flat on [y]: the card under its clear lid, the
/// card's spine at its front, the box's ends.
List<_Pc> _lyingCase(double y, int row, int card) {
  const x = 0.0555, h = 0.017, z = 0.0345;
  final spine = _Look(
    _pic,
    tex: 'sg_tSpinesA',
    alt: 'sg_tSpinesB',
    pic: (0, row / tSpineRows, 1, (row + 1) / tSpineRows),
  );
  final face = _Look(
    _pic,
    tex: 'sg_tCards',
    pic: (card / 4, 0, (card + 1) / 4, 1),
  );
  const end = _Look(_caseGrey, tex: 'sg_tEnd');
  // (The card's front picture stands upright: turned a quarter.)
  return [
    ..._box(
      -x,
      x,
      y,
      y + h,
      -z,
      z,
      top: _F.plain(const _Look(_microClear, group: 'clear'), nu: 2, nv: 2),
      front: _F.plain(spine, nu: 2),
      back: _F.plain(end, nu: 2),
      left: _F.plain(end),
      right: _F.plain(end),
    ),
    ..._face(
      _v(-x + 0.002, y + h - 0.0024, z - 0.002),
      _v(0, 0, -2 * z + 0.004),
      _v(2 * x - 0.004, 0, 0),
      (_, _) => face,
      ss: _even(2),
      ts: _even(2),
    ),
  ];
}

/// An open carton of cassettes: sixteen boxes standing in a row (their
/// hand-written spines up), three more lying on them, the flaps folded
/// out, TAPES in marker on its sides.
void _tapeBox(ShapeKit k) {
  const w = 0.31, d = 0.19, h = 0.12, t = 0.004;
  const kraft = _Look(_kraft, tex: 'sg_board');
  const print = _Look(_pic, tex: 'sg_carton');
  const inside = _Look(_boardIn, tex: 'sg_board');
  final ps = <_Pc>[
    ..._box(
      -w / 2,
      w / 2,
      0,
      h,
      -d / 2,
      d / 2,
      front: _F.plain(print, nu: 3, nv: 2),
      back: _F.plain(print, nu: 3, nv: 2),
      left: _F.plain(kraft, nu: 2, nv: 2),
      right: _F.plain(kraft, nu: 2, nv: 2),
    ),
    // The walls' insides (facing in) and the floor.
    ..._face(
      _v(w / 2 - t, h, d / 2 - t),
      _v(-(w - 2 * t), 0, 0),
      _v(0, -(h - t), 0),
      _all(inside),
      ss: _even(4),
      ts: _even(2),
    ),
    ..._face(
      _v(-w / 2 + t, h, -d / 2 + t),
      _v(w - 2 * t, 0, 0),
      _v(0, -(h - t), 0),
      _all(inside),
      ss: _even(4),
      ts: _even(2),
    ),
    ..._face(
      _v(-w / 2 + t, h, d / 2 - t),
      _v(0, 0, -(d - 2 * t)),
      _v(0, -(h - t), 0),
      _all(inside),
      ss: _even(2),
      ts: _even(2),
    ),
    ..._face(
      _v(w / 2 - t, h, -d / 2 + t),
      _v(0, 0, d - 2 * t),
      _v(0, -(h - t), 0),
      _all(inside),
      ss: _even(2),
      ts: _even(2),
    ),
    ..._face(
      _v(-w / 2 + t, t, -d / 2 + t),
      _v(w - 2 * t, 0, 0),
      _v(0, 0, d - 2 * t),
      _all(inside),
      ss: _even(6),
      ts: _even(3),
    ),
  ];
  // The rim: the board's cut edge on top of each wall.
  for (final (x0, x1, z0, z1) in [
    (-w / 2, w / 2, d / 2 - t, d / 2),
    (-w / 2, w / 2, -d / 2, -d / 2 + t),
    (-w / 2, -w / 2 + t, -d / 2 + t, d / 2 - t),
    (w / 2 - t, w / 2, -d / 2 + t, d / 2 - t),
  ]) {
    ps.addAll(
      _face(
        _v(x0, h, z0),
        _v(x1 - x0, 0, 0),
        _v(0, 0, z1 - z0),
        _all(const _Look(0xFFE0C89C)),
        ss: _even(3),
      ),
    );
  }
  // The flaps, folded out and down on their hinges (the walls' outer
  // top edges), each a little shorter than its side.
  List<_Pc> flap(double len, double tall) => _box(
    -len / 2,
    len / 2,
    0,
    tall,
    -t,
    0,
    front: _F.plain(kraft, nu: 2),
    back: _F.plain(inside, nu: 2),
    top: _F.plain(const _Look(0xFFE0C89C), nu: 2),
    left: _F.plain(kraft),
    right: _F.plain(kraft),
  );
  for (final (yaw, len, tall, out, fold) in [
    (0.0, w - 2 * t - 0.002, 0.09, d / 2, 1.95),
    (math.pi, w - 2 * t - 0.002, 0.09, d / 2, 2.15),
    (math.pi / 2, d - 2 * t - 0.002, 0.08, w / 2, 1.85),
    (-math.pi / 2, d - 2 * t - 0.002, 0.08, w / 2, 2.2),
  ]) {
    ps.addAll(
      _moved(
        flap(len, tall),
        Matrix4.rotationY(yaw) *
            Matrix4.translation(_v(0, h, out)) *
            Matrix4.rotationX(fold),
      ),
    );
  }
  // The cassettes: a row standing, three lying on them.
  for (var i = 0; i < 16; i++) {
    final x = -w / 2 + t + 0.0095 + i * 0.01845;
    final z = ((_hashI(i) % 9) - 4) * 0.0022;
    ps.addAll(_standingCase(x, z, i % tSpineRows, i % 4));
  }
  for (final (x, y, z, yaw, row, card) in [
    (-0.07, 0.073, -0.02, 0.1, 2, 1),
    (0.06, 0.073, 0.03, -0.2, 5, 3),
    (-0.01, 0.09, 0.0, 0.5, 6, 0),
  ]) {
    ps.addAll(
      _moved(
        _lyingCase(0, row, card),
        Matrix4.translation(_v(x, y, z)) * Matrix4.rotationY(yaw),
      ),
    );
  }
  _add(k, ps, Matrix4.rotationY(0.15));
}

int _hashI(int i) {
  var h = (i * 374761393 + 668265263) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
  return h ^ (h >> 16);
}

// --------------------------------------------------- home computer

/// A key at ([x], [z]) on the keyboard's slope (its own space: x across,
/// z down the slope, y off it): [cell] of the keys' picture (column,
/// row, columns wide), [u] key widths wide.
List<_Pc> _key(double x, double z, (double, int, double) cell, double u) {
  const pitch = 0.019, gap = 0.003, h = 0.007;
  final (c, r, cw) = cell;
  final top = _Look(
    _pic,
    tex: 'sg_kbKeys',
    pic: (c / kbCols, r / kbRows, (c + cw) / kbCols, (r + 1) / kbRows),
  );
  const side = _Look(0xFF2E2C36);
  return _box(
    x + gap / 2,
    x + u * pitch - gap / 2,
    0,
    h,
    z + gap / 2,
    z + pitch - gap / 2,
    top: _F.plain(top),
    front: _F.plain(side),
    back: _F.plain(side),
    left: _F.plain(side),
    right: _F.plain(side),
  );
}

/// The home computer of our own: a cream wedge, the dark key well with
/// five rows of keys (coloured function keys, a long space bar), its
/// name plate along the back.
void _computer(ShapeKit k) {
  const w = 0.42, zf = 0.11, zb = -0.11, zs = -0.07, zl = 0.09;
  const yb = 0.065, yf = 0.035;
  const body = _Look(_beige, tex: 'sg_plastic');
  const well = _Look(_keyPlate, tex: 'sg_plastic');
  final ps = <_Pc>[
    // Front, back, the palm rest and the plate along the back.
    ..._face(
      _v(-w / 2, yf, zf),
      _v(w, 0, 0),
      _v(0, -yf, 0),
      _all(body),
      ss: _even(4),
    ),
    ..._face(
      _v(w / 2, yb, zb),
      _v(-w, 0, 0),
      _v(0, -yb, 0),
      _all(body),
      ss: _even(4),
    ),
    ..._face(
      _v(-w / 2, yf, zl),
      _v(w, 0, 0),
      _v(0, 0, zf - zl),
      _all(body),
      ss: _even(4),
    ),
    ..._face(
      _v(-w / 2, yb, zb),
      _v(w, 0, 0),
      _v(0, 0, zs - zb),
      _all(const _Look(_pic, tex: 'sg_kbPlate')),
      ss: _even(4),
    ),
  ];
  // The sides: the wedge's outline, a fan from its middle.
  final outline = [
    (zf, 0.0),
    (zf, yf),
    (zl, yf),
    (zs, yb),
    (zb, yb),
    (zb, 0.0),
  ];
  for (final sx in [-1.0, 1.0]) {
    final g = AgGeo();
    const cz = 0.0, cy = 0.03;
    for (var i = 0; i < outline.length; i++) {
      final (z0, y0) = outline[i];
      final (z1, y1) = outline[(i + 1) % outline.length];
      g.tri(
        _v(sx * w / 2, cy, cz),
        _v(sx * w / 2, y0, z0),
        _v(sx * w / 2, y1, z1),
        (0.5, 0.5),
        (z0 * 5, y0 * 5),
        (z1 * 5, y1 * 5),
        _v(sx, 0, 0),
      );
    }
    ps.add(_Pc(g, body));
  }
  // The key well on the slope, then the keys on it (the slope's own
  // space: down it toward the front).
  final len = math.sqrt(math.pow(zl - zs, 2) + math.pow(yb - yf, 2));
  final slope =
      Matrix4.translation(_v(0, yb, zs)) *
      Matrix4.rotationX(math.atan2(yb - yf, zl - zs));
  final keys = <_Pc>[
    ..._face(
      _v(-w / 2, 0, 0),
      _v(w, 0, 0),
      _v(0, 0, len),
      _all(well),
      ss: _even(10),
      ts: _even(5),
    ),
  ];
  const p = 0.019;
  const z0 = 0.03;
  // Rows: numbers, three of letters (shift keys either side of the
  // last), the coloured function keys and the space bar.
  const x0 = -6.5 * p;
  for (var c = 0; c < 12; c++) {
    keys.addAll(_key(x0 + c * p, z0, (c.toDouble(), 0, 1), 1));
  }
  for (var c = 0; c < 10; c++) {
    keys.addAll(_key(x0 + (c + 1.5) * p, z0 + p, (c.toDouble(), 1, 1), 1));
  }
  keys.addAll(_key(x0 + 11.5 * p, z0 + p, (5.5, 4, 2), 1.5));
  for (var c = 0; c < 10; c++) {
    keys.addAll(_key(x0 + (c + 1.75) * p, z0 + 2 * p, (c.toDouble(), 2, 1), 1));
  }
  keys.addAll(_key(x0 + 0.25 * p, z0 + 2 * p, (12, 4, 1), 1.5));
  for (var c = 0; c < 10; c++) {
    keys.addAll(_key(x0 + (c + 2) * p, z0 + 3 * p, (c.toDouble(), 3, 1), 1));
  }
  keys.addAll(_key(x0 + 0.25 * p, z0 + 3 * p, (8.5, 4, 2), 1.75));
  keys.addAll(_key(x0 + 12 * p, z0 + 3 * p, (8.5, 4, 2), 1.75));
  for (var c = 0; c < 4; c++) {
    keys.addAll(_key(x0 + c * p, z0 + 4 * p, (c.toDouble(), 4, 1), 1));
  }
  keys.addAll(_key(x0 + 4.5 * p, z0 + 4 * p, (13, 4, 1), 7));
  ps.addAll(_moved(keys, slope));
  _add(k, ps, Matrix4.rotationY(0.08));
}

/// The computer's monitor: a cream cabinet, the screen sunk in its
/// bezel, two knobs, the tube's housing tapering away behind.
void _monitor(ShapeKit k) {
  const w = 0.3, h = 0.27, zf = 0.13, zm = 0.01, zb = -0.15;
  const screen = (0.12, 0.1, 0.88, 0.78), sunk = 0.012;
  const shell = _Look(_beige, tex: 'sg_plastic');
  const vents = _Look(_beige, tex: 'sg_monBack');
  const inner = _Look(0xFF3A3842);
  const front = _Look(_pic, tex: 'sg_monFront');
  final (s0, t0, s1, t1) = screen;
  final sx0 = -w / 2 + s0 * w, sx1 = -w / 2 + s1 * w;
  final sy1 = h * (1 - t0), sy0 = h * (1 - t1);
  // The tube's housing: from (±0.13, 0.02..0.25) at the cabinet's back
  // to (±0.09, 0.06..0.22) at its own.
  const ax = 0.13, ay0 = 0.02, ay1 = 0.25, bx = 0.09, by0 = 0.07, by1 = 0.22;
  final ps = <_Pc>[
    ..._box(
      -w / 2,
      w / 2,
      0,
      h,
      zm,
      zf,
      top: _F.plain(shell, nu: 3, nv: 2),
      left: _F.plain(shell, nu: 2, nv: 2),
      right: _F.plain(shell, nu: 2, nv: 2),
      front: _F(
        (s, t) => _inR(screen, s, t) ? null : front,
        ss: _cuts([s0, s1, 0.5]),
        ts: _cuts([t0, t1]),
      ),
      back: _F(
        (s, t) {
          final x = w / 2 - s * w, y = h - t * h;
          return x.abs() < ax && y > ay0 && y < ay1 ? null : shell;
        },
        ss: _cuts([(w / 2 - ax) / w, (w / 2 + ax) / w]),
        ts: _cuts([(h - ay1) / h, (h - ay0) / h]),
      ),
    ),
    // The screen's well and the screen.
    ..._face(
      _v(sx0, sy1, zf - sunk),
      _v(sx1 - sx0, 0, 0),
      _v(0, 0, sunk),
      _all(inner),
      ss: _even(3),
    ),
    ..._face(
      _v(sx0, sy0, zf),
      _v(sx1 - sx0, 0, 0),
      _v(0, 0, -sunk),
      _all(inner),
      ss: _even(3),
    ),
    ..._face(
      _v(sx0, sy1, zf - sunk),
      _v(0, 0, sunk),
      _v(0, sy0 - sy1, 0),
      _all(inner),
      ts: _even(2),
    ),
    ..._face(
      _v(sx1, sy1, zf),
      _v(0, 0, -sunk),
      _v(0, sy0 - sy1, 0),
      _all(inner),
      ts: _even(2),
    ),
    ..._face(
      _v(sx0, sy1, zf - sunk),
      _v(sx1 - sx0, 0, 0),
      _v(0, sy0 - sy1, 0),
      _all(const _Look(_pic, tex: 'sg_screenA', alt: 'sg_screenB')),
      ss: _even(3),
      ts: _even(3),
    ),
    // The housing's four sloping sides and its back.
    for (final (a, b, c, d) in [
      (_v(-ax, ay1, zm), _v(ax, ay1, zm), _v(bx, by1, zb), _v(-bx, by1, zb)),
      (_v(ax, ay0, zm), _v(-ax, ay0, zm), _v(-bx, by0, zb), _v(bx, by0, zb)),
      (_v(ax, ay1, zm), _v(ax, ay0, zm), _v(bx, by0, zb), _v(bx, by1, zb)),
      (_v(-ax, ay0, zm), _v(-ax, ay1, zm), _v(-bx, by1, zb), _v(-bx, by0, zb)),
    ])
      _Pc(
        AgGeo()..quad(
          a,
          b,
          c,
          d,
          (0, 0),
          (1, 0),
          (1, 1),
          (0, 1),
          (b - a).cross(d - a),
        ),
        vents,
      ),
    ..._face(
      _v(bx, by1, zb),
      _v(-2 * bx, 0, 0),
      _v(0, by0 - by1, 0),
      _all(vents),
      ss: _even(2),
      ts: _even(2),
    ),
  ];
  // Two knobs under the screen, right.
  for (final x in [0.07, 0.1]) {
    ps.addAll(
      _box(
        x - 0.008,
        x + 0.008,
        0.018,
        0.034,
        zf,
        zf + 0.01,
        top: _F.plain(const _Look(_dark)),
        front: _F.plain(const _Look(0xFF3A3842)),
        left: _F.plain(const _Look(_dark)),
        right: _F.plain(const _Look(_dark)),
        bottom: _F.plain(const _Look(_dark)),
      ),
    );
  }
  // (All of it bigger: about 35 cm high, as such a monitor is beside a
  // grown-up.)
  _add(k, ps, Matrix4.rotationY(-0.1)..scaleByDouble(1.3, 1.3, 1.3, 1));
}

/// The computer's data recorder: a cream box, a cassette behind the
/// door's window on top, the counter, six piano keys on a step at the
/// front.
void _dataRecorder(ShapeKit k) {
  const w = 0.19, h = 0.05, zb = -0.065, zr = 0.035, zf = 0.065;
  const step = 0.035;
  const shell = _Look(_beige, tex: 'sg_plastic');
  final ps = <_Pc>[
    ..._box(
      -w / 2,
      w / 2,
      0,
      h,
      zb,
      zr,
      top: _F.plain(
        const _Look(_pic, tex: 'sg_recTopA', alt: 'sg_recTopB'),
        nu: 3,
        nv: 3,
      ),
      back: _F.plain(shell, nu: 2),
      left: _F.plain(shell, nu: 2),
      right: _F.plain(shell, nu: 2),
      front: _F(
        (s, t) => t < (h - step) / h ? shell : null,
        ss: _even(4),
        ts: _cuts([(h - step) / h]),
      ),
    ),
    ..._box(
      -w / 2,
      w / 2,
      0,
      step,
      zr,
      zf,
      top: _F.plain(shell, nu: 4),
      front: _F.plain(shell, nu: 4),
      left: _F.plain(shell),
      right: _F.plain(shell),
    ),
  ];
  for (var i = 0; i < 6; i++) {
    final x = -0.072 + i * 0.024;
    final face = _Look(
      _pic,
      tex: 'sg_recKeys',
      pic: (i / 6, 0, (i + 1) / 6, 1),
    );
    final cap = _Look(i == 0 ? 0xFFD8282E : 0xFF3A3842);
    ps.addAll(
      _box(
        x + 0.001,
        x + 0.023,
        step,
        step + 0.011,
        zr,
        zr + 0.022,
        top: _F.plain(cap),
        front: _F.plain(face),
        left: _F.plain(cap),
        right: _F.plain(cap),
      ),
    );
  }
  _add(k, ps, Matrix4.rotationY(0.15));
}

// ----------------------------------------------------------- CD racks

/// A closed jewel case lying in a rack, its spine to the front (+z):
/// [w] across, [d] deep, at ([x], [y], [z]) turned [yaw]; spine row
/// [row], cover [cover] through its lid.
List<_Pc> _rackCase(
  double x,
  double y,
  double z,
  int row, {
  double yaw = 0,
  int cover = 0,
  double w = 0.125,
  double d = 0.142,
  bool back = false,
  int cut = 1,
}) {
  const h = 0.0104;
  final spine = _Look(
    _pic,
    tex: 'sg_spinesA',
    alt: 'sg_spinesB',
    pic: (0, row / cdSpineRows, 1, (row + 1) / cdSpineRows),
  );
  final lid = _Look(
    _pic,
    tex: 'sg_covers',
    pic: (
      (cover % 2) / 2,
      (cover ~/ 2) / 2,
      (cover % 2 + 1) / 2,
      (cover ~/ 2 + 1) / 2,
    ),
  );
  const tray = _Look(_caseGrey, tex: _edgeLook);
  return _moved(
    _box(
      -w / 2,
      w / 2,
      0,
      h,
      -d / 2,
      d / 2,
      top: _F.plain(lid, nu: cut, nv: cut),
      front: _F.plain(spine, nu: 2 * cut),
      back: back ? _F.plain(tray, nu: cut) : null,
      left: _F.plain(tray, nu: cut),
      right: _F.plain(tray, nu: cut),
    ),
    Matrix4.translation(_v(x, y, z)) * Matrix4.rotationY(yaw),
  );
}

/// A tall twin-column CD tower: a black base, three uprights and a top,
/// two columns of cases (a few gone) with their spines out.
void _cdTower(ShapeKit k) {
  const base = 0.02, top = 0.93, pitch = 0.013, levels = 70;
  const black = _Look(_rackBlack, tex: 'sg_plastic');
  final ps = <_Pc>[
    ..._box(
      -0.16,
      0.16,
      0,
      base,
      -0.085,
      0.085,
      top: _F.plain(black, nu: 4, nv: 2),
      front: _F.plain(black, nu: 4),
      back: _F.plain(black, nu: 4),
      left: _F.plain(black),
      right: _F.plain(black),
    ),
    ..._box(
      -0.16,
      0.16,
      top,
      top + 0.015,
      -0.08,
      -0.02,
      top: _F.plain(black, nu: 4),
      front: _F.plain(black, nu: 4),
      back: _F.plain(black, nu: 4),
      left: _F.plain(black),
      right: _F.plain(black),
      bottom: _F.plain(black, nu: 4),
    ),
  ];
  for (final x in [-0.153, 0.0, 0.153]) {
    final half = x == 0 ? 0.012 : 0.007;
    ps.addAll(
      _box(
        x - half,
        x + half,
        base,
        top,
        -0.08,
        -0.02,
        front: _F.plain(black, nv: 8),
        back: _F.plain(black, nv: 8),
        left: _F.plain(black, nv: 8),
        right: _F.plain(black, nv: 8),
      ),
    );
  }
  for (final (side, cx) in [(0, -0.0765), (1, 0.0765)]) {
    for (var i = 0; i < levels; i++) {
      final n = _hashI(i * 2 + side);
      if (n % 23 == 0 || (side == 1 && i > levels - 5)) continue;
      final dz = ((n >> 3) % 5 - 2) * 0.0015;
      ps.addAll(
        _rackCase(
          cx,
          base + 0.001 + i * pitch,
          dz,
          (i * 5 + side * 3) % cdSpineRows,
          cover: n % 4,
        ),
      );
    }
  }
  _add(k, ps, Matrix4.rotationY(0.1));
}

/// A corner rack on a turntable: a quarter-round base and top, wooden
/// panels down its two straight sides, cases nested in the corner
/// (their spines out to the front either way).
void _cdCorner(ShapeKit k) {
  const r = 0.21, t = 0.012, y0 = 0.032, y1 = 0.44, pitch = 0.0135;
  const black = _Look(_rackBlack, tex: 'sg_plastic');
  const wood = _Look(_wood, tex: 'sg_wood');
  // The quarter-round: apex at (-t, -t), out along x and z.
  final pie = <AgP>[
    (-t, -t),
    for (var i = 0; i <= 8; i++)
      (r * math.cos(math.pi / 2 * i / 8), r * math.sin(math.pi / 2 * i / 8)),
  ];
  pie[1] = (r, -t);
  pie[9] = (-t, r);
  List<_Pc> slab(double ya, double yb, {bool under = false}) {
    final g = AgGeo(), s = AgGeo();
    for (var i = 1; i + 1 < pie.length; i++) {
      final a = pie[i], b = pie[i + 1];
      g.tri(
        _v(pie[0].$1, yb, pie[0].$2),
        _v(a.$1, yb, a.$2),
        _v(b.$1, yb, b.$2),
        (0, 0),
        (a.$1 * 5, a.$2 * 5),
        (b.$1 * 5, b.$2 * 5),
        _v(0, 1, 0),
      );
      if (under) {
        g.tri(
          _v(pie[0].$1, ya, pie[0].$2),
          _v(a.$1, ya, a.$2),
          _v(b.$1, ya, b.$2),
          (0, 0),
          (a.$1 * 5, a.$2 * 5),
          (b.$1 * 5, b.$2 * 5),
          _v(0, -1, 0),
        );
      }
    }
    for (var i = 0; i < pie.length; i++) {
      final a = pie[i], b = pie[(i + 1) % pie.length];
      final out = _v(b.$2 - a.$2, 0, -(b.$1 - a.$1));
      s.quad(
        _v(a.$1, ya, a.$2),
        _v(b.$1, ya, b.$2),
        _v(b.$1, yb, b.$2),
        _v(a.$1, yb, a.$2),
        (0, 1),
        (1, 1),
        (1, 0),
        (0, 0),
        out,
      );
    }
    return [_Pc(g, black), _Pc(s, black)];
  }

  final ps = <_Pc>[
    // The turntable under the base, then the base and the top.
    _Pc(_wall(0, 0.02, 0.075, cx: 0.075, cz: 0.075, seg: 16), black),
    ...slab(0.02, y0),
    ...slab(y1, y1 + 0.012, under: true),
    // The wooden panels.
    ..._box(
      -t,
      r,
      y0,
      y1,
      -t,
      0,
      back: _F.plain(wood, nu: 3, nv: 3),
      front: _F.plain(wood, nu: 3, nv: 3),
      right: _F.plain(wood, nv: 3),
      left: _F.plain(wood, nv: 3),
    ),
    ..._box(
      -t,
      0,
      y0,
      y1,
      0,
      r,
      left: _F.plain(wood, nu: 3, nv: 3),
      right: _F.plain(wood, nu: 3, nv: 3),
      front: _F.plain(wood, nv: 3),
    ),
  ];
  final levels = ((y1 - y0 - 0.012) / pitch).floor();
  for (var i = 0; i < levels; i++) {
    if (i % 9 == 4) continue;
    final n = _hashI(i + 40);
    // (Turns: even levels' spines face along z, odd levels' along x.)
    final odd = i.isOdd;
    ps.addAll(
      _rackCase(
        odd ? 0.0715 : 0.0635,
        y0 + 0.0015 + i * pitch,
        odd ? 0.0635 : 0.0715,
        (i * 7 + 2) % cdSpineRows,
        yaw: odd ? math.pi / 2 : 0,
        cover: n % 4,
      ),
    );
  }
  _add(
    k,
    ps,
    Matrix4.translation(_v(0, 0, -0.09)) * Matrix4.rotationY(-math.pi / 4),
  );
}

/// A spiral CD tower: a pink pole on a round base, the cases held out
/// round it on wire cradles, each a twelfth of a turn on from the one
/// below.
void _cdSpiral(ShapeKit k) {
  const pole = 0.011, levels = 30, pitch = 0.0175, y0 = 0.03;
  const top = y0 + levels * pitch + 0.02;
  const pink = _Look(_wire);
  final ps = <_Pc>[
    _Pc(_wall(0, 0.012, 0.11, seg: 24), pink),
    _Pc(_ring(0.012, pole, 0.11, seg: 24), pink),
    // (The pole in short lengths, a level each: long faces among the
    // cases sort badly.)
    for (var y = 0.012; y < top - 1e-6; y += pitch)
      _Pc(_wall(y, math.min(top, y + pitch), pole, seg: 10), pink),
    _Pc(_ring(top, 0, pole, seg: 10), pink),
  ];
  for (var i = 0; i < levels; i++) {
    final y = y0 + i * pitch;
    final turn = Matrix4.rotationY(i * math.pi / 6);
    ps.addAll(
      _moved(
        _rackCase(
          0,
          y,
          0.085,
          i % cdSpineRows,
          cover: i % 4,
          back: true,
          cut: 3,
        ),
        turn,
      ),
    );
    const rr = 0.0015;
    final wy = y - rr;
    final cradle = agTube(
      [
        _v(0.05, wy + 0.006, 0.1615),
        _v(0.05, wy, 0.158),
        _v(0.05, wy, 0.013),
        _v(-0.05, wy, 0.013),
        _v(-0.05, wy, 0.158),
        _v(-0.05, wy + 0.006, 0.1615),
      ],
      rr,
      sides: 4,
    );
    ps.add(_Pc(cradle, pink).moved(turn));
  }
  _add(k, ps);
}

/// A curved acrylic rack: two clear coloured panels curving front to
/// back on a clear foot, cases slid through the slots in them.
void _cdAcrylic(ShapeKit k) {
  const xi = 0.065, xo = 0.07, foot = 0.006, top = 0.58;
  const half = 0.08, holeHalf = 0.07, holeH = 0.014;
  const clear = _Look(_acrylic, group: 'clear');
  double zc(double y) => 0.035 * math.sin(2 * math.pi * y / 0.6);
  final holes = [for (var i = 0; i < 9; i++) 0.04 + i * 0.058];
  final ys = <double>{foot, top};
  for (var y = foot; y < top; y += 0.02) {
    ys.add(y);
  }
  for (final h in holes) {
    ys
      ..add(h)
      ..add(h + holeH);
  }
  final cuts = <double>[];
  for (final y in ys.toList()..sort()) {
    if (holes.any((h) => y > h + 1e-6 && y < h + holeH - 1e-6)) continue;
    if (cuts.isNotEmpty && y - cuts.last < 1e-6) continue;
    cuts.add(y);
  }
  final ps = <_Pc>[
    ..._box(
      -0.09,
      0.09,
      0,
      foot,
      -0.1,
      0.1,
      top: _F.plain(clear, nu: 3, nv: 3),
      front: _F.plain(clear, nu: 2),
      back: _F.plain(clear, nu: 2),
      left: _F.plain(clear),
      right: _F.plain(clear),
    ),
  ];
  for (final sx in [-1.0, 1.0]) {
    final g = AgGeo();
    void quad(Vector3 a, Vector3 b, Vector3 c, Vector3 d, Vector3 out) =>
        g.quad(a, b, c, d, (0, 0), (1, 0), (1, 1), (0, 1), out);
    for (var i = 0; i + 1 < cuts.length; i++) {
      final ya = cuts[i], yb = cuts[i + 1];
      final isHole = holes.any((h) => (h - ya).abs() < 1e-6);
      final za = zc(ya), zb = zc(yb);
      final spans = isHole
          ? [(-half, -holeHalf), (holeHalf, half)]
          : [(-half, half)];
      for (final (a, b) in spans) {
        for (final (x, out) in [(sx * xo, sx), (sx * xi, -sx)]) {
          quad(
            _v(x, ya, za + a),
            _v(x, ya, za + b),
            _v(x, yb, zb + b),
            _v(x, yb, zb + a),
            _v(out, 0, 0),
          );
        }
      }
      // The panel's front and back edges.
      for (final (e, out) in [(half, 1.0), (-half, -1.0)]) {
        quad(
          _v(sx * xi, ya, za + e),
          _v(sx * xo, ya, za + e),
          _v(sx * xo, yb, zb + e),
          _v(sx * xi, yb, zb + e),
          _v(0, (zb - za) * -out, (yb - ya) * out),
        );
      }
      if (isHole) {
        // The slot's walls: its floor, its roof, its two ends.
        quad(
          _v(sx * xi, ya, za - holeHalf),
          _v(sx * xo, ya, za - holeHalf),
          _v(sx * xo, ya, za + holeHalf),
          _v(sx * xi, ya, za + holeHalf),
          _v(0, 1, 0),
        );
        quad(
          _v(sx * xi, yb, zb - holeHalf),
          _v(sx * xo, yb, zb - holeHalf),
          _v(sx * xo, yb, zb + holeHalf),
          _v(sx * xi, yb, zb + holeHalf),
          _v(0, -1, 0),
        );
        for (final (e, out) in [(holeHalf, -1.0), (-holeHalf, 1.0)]) {
          quad(
            _v(sx * xi, ya, za + e),
            _v(sx * xo, ya, za + e),
            _v(sx * xo, yb, zb + e),
            _v(sx * xi, yb, zb + e),
            _v(0, 0, out),
          );
        }
      }
    }
    // The top edge.
    final zt = zc(top);
    quad(
      _v(sx * xi, top, zt - half),
      _v(sx * xo, top, zt - half),
      _v(sx * xo, top, zt + half),
      _v(sx * xi, top, zt + half),
      _v(0, 1, 0),
    );
    ps.add(_Pc(g, clear));
  }
  for (final (i, h) in holes.indexed) {
    if (i == 6) continue;
    ps.addAll(
      _rackCase(
        0,
        h + 0.0018,
        zc(h + holeH / 2),
        (i * 3 + 1) % cdSpineRows,
        w: 0.142,
        d: 0.125,
        cover: i % 4,
        back: true,
      ),
    );
  }
  _add(k, ps, Matrix4.rotationY(0.3));
}
