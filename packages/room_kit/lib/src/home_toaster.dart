/// The toaster ([homeObjects]' `hmToaster`): a two-slot toaster with its
/// toast down (the original), popped up (the swap) or taken out (the
/// third look).
part of 'home_objects.dart';

/// Its body: half its length (without its ends) and half its depth, its
/// top, and its slots (half their length and width, their middles' z,
/// how deep they are seen into).
const _tsL = 0.125, _tsD = 0.085, _tsTop = 0.19;
const _tsSlotL = 0.058, _tsSlotW = 0.013, _tsSlotZ = 0.03, _tsDeep = 0.05;

/// How far the toast stands out of its slots popped up, and how much of its
/// crust with the lever down (metres over the top).
const _tsUp = 0.05, _tsDown = 0.008;

/// The slices are the Item Creator's slice of toast (item_kit's
/// plain_food.dart), its size and outline: half of it, from the middle of
/// its top down to where it goes out of sight.
const _sliceTop = <_P>[
  (0, 0.05),
  (0.022, 0.052),
  (0.036, 0.0515),
  (0.0455, 0.0465),
  (0.05, 0.037),
  (0.05, 0.026),
  (0.0465, 0.018),
];
const _sliceThick = 0.016, _sliceHigh = 0.052;
const _breadC = 0xFFE4B468, _breadCrust = 0xFFB8702E;

/// The body's side seen from its end, from the front's foot over the top
/// to the back's: (z, y).
const _tsSide = <_P>[
  (_tsD - 0.004, 0.018),
  (_tsD, 0.03),
  (_tsD, 0.142),
  (0.079, 0.168),
  (0.066, 0.184),
  (0.052, _tsTop),
];

void _toaster(ShapeKit k) {
  const c = _toasterCols;
  final chrome = _ph('silver_chrome'), plastic = _ph('plastic');
  // The shell: up the front and over the shoulder, the same behind.
  final shell = AgGeo();
  for (final s in [1.0, -1.0]) {
    var u = 0.0;
    for (var i = 0; i + 1 < _tsSide.length; i++) {
      final (z0, y0) = _tsSide[i];
      final (z1, y1) = _tsSide[i + 1];
      final l = math.sqrt((z1 - z0) * (z1 - z0) + (y1 - y0) * (y1 - y0));
      _tsStrip(
        shell,
        -_tsL,
        _tsL,
        (s * z0, y0),
        (s * z1, y1),
        u,
        l,
        _v(0, z0 - z1 + 1e-4, s * (y1 - y0) + 1e-4 * s),
      );
      u += l;
    }
  }
  // Its top, round the two slots.
  final flat = _tsSide.last.$1;
  void top(double x0, double x1, double z0, double z1) =>
      _tsStrip(shell, x0, x1, (z0, _tsTop), (z1, _tsTop), z0, z1 - z0, _up);
  top(-_tsL, -_tsSlotL, -flat, flat);
  top(_tsSlotL, _tsL, -flat, flat);
  const a = _tsSlotZ - _tsSlotW, b = _tsSlotZ + _tsSlotW;
  top(-_tsSlotL, _tsSlotL, -flat, -b);
  top(-_tsSlotL, _tsSlotL, -a, a);
  top(-_tsSlotL, _tsSlotL, b, flat);
  _geo(k, shell, c.body, tex: _ph('enamel'));

  // The slots: dark inside, their wires aglow while the toast is down.
  final well = AgGeo();
  const y0 = _tsTop - _tsDeep;
  for (final z in [-_tsSlotZ, _tsSlotZ]) {
    for (final s in [1.0, -1.0]) {
      final zz = z + s * _tsSlotW;
      _tsStrip(
        well,
        -_tsSlotL,
        _tsSlotL,
        (zz, y0),
        (zz, _tsTop),
        0,
        _tsDeep,
        _v(0, 0, -s),
      );
      well.quad(
        _v(s * _tsSlotL, y0, z - _tsSlotW),
        _v(s * _tsSlotL, y0, z + _tsSlotW),
        _v(s * _tsSlotL, _tsTop, z + _tsSlotW),
        _v(s * _tsSlotL, _tsTop, z - _tsSlotW),
        (0, 0),
        (0.1, 0),
        (0.1, 0.1),
        (0, 0.1),
        _v(-s, 0, 0),
      );
    }
    _tsStrip(
      well,
      -_tsSlotL,
      _tsSlotL,
      (z - _tsSlotW, y0),
      (z + _tsSlotW, y0),
      0,
      _tsSlotW * 2,
      _up,
    );
  }
  void inside(int colour, Set<int> looks) => k.mesh(
    well.build(Matrix4.identity()),
    colour,
    tex: _ph('gunmetal'),
    map: const TexMap.mesh(),
    inLooks: looks,
  );
  inside(0xFFE86A28, const {0});
  inside(0xFF3A3636, const {1, 2});

  // Its ends: plastic, a little proud of the shell all round.
  final ends = AgGeo();
  final rim = [
    for (final (z, y) in _tsSide) (z + 0.003, y + (y > 0.15 ? 0.003 : 0)),
    for (final (z, y) in _tsSide.reversed)
      (-z - 0.003, y + (y > 0.15 ? 0.003 : 0)),
  ];
  for (final s in [1.0, -1.0]) {
    ends.tris.addAll(
      _slabZ(rim, 0, 0.018, back: true)
          .moved(
            _at(s * (_tsL - 0.001), 0, 0) * Matrix4.rotationY(s * math.pi / 2),
          )
          .tris,
    );
  }
  _geo(k, ends, c.trim!, tex: plastic);
  for (final x in [-0.105, 0.105]) {
    for (final z in [-0.06, 0.06]) {
      _bx(k, 0.03, 0.017, 0.025, _rubberC, x, 0.0085, z, tex: _ph('rubber'));
    }
  }

  // The lever in its slot, and the dial under it, on the right end.
  const face = _tsL + 0.017;
  _bx(k, 0.002, 0.1, 0.012, 0xFF1C1A1E, face + 0.001, 0.115, 0);
  for (final (y, looks) in const [
    (0.074, {0}),
    (0.15, {1, 2}),
  ]) {
    k.mesh(
      boxMesh(0.024, 0.015, 0.05),
      c.accent!,
      at: _v(face + 0.0145, y, 0),
      tex: chrome,
      map: _phMap('silver_chrome'),
      inLooks: looks,
    );
  }
  _geo(
    k,
    _lathe([
      (0.013, 0),
      (0.013, 0.011),
      (0.01, 0.015),
      (0, 0.016),
    ], _rightAt(face, 0.042, 0)),
    c.accent!,
    tex: chrome,
  );

  // The toast.
  for (final (out, looks) in const [
    (_tsDown, {0}),
    (_tsUp, {1}),
  ]) {
    final bread = AgGeo(), crust = AgGeo();
    final mid = _tsTop + out - _sliceHigh;
    final right = [
      for (final (x, y) in _sliceTop) (x, mid + y),
      (_sliceTop.last.$1, _tsTop - _tsDeep + 0.002),
    ];
    final outline = [
      ...right.reversed,
      for (final (x, y) in right.skip(1)) (-x, y),
    ];
    for (final z in [-_tsSlotZ, _tsSlotZ]) {
      final n = outline.length;
      for (final s in [1.0, -1.0]) {
        final zz = z + s * _sliceThick / 2;
        // (Its face in bands from side to side: no long thin triangles.)
        for (var i = 0; i + 1 < n ~/ 2; i++) {
          final (x0, y0) = outline[i];
          final (x1, y1) = outline[i + 1];
          AgP uv(double x, double y) => (x / 0.06, -(y - mid) / 0.06);
          bread.quad(
            _v(-x0, y0, zz),
            _v(x0, y0, zz),
            _v(x1, y1, zz),
            _v(-x1, y1, zz),
            uv(-x0, y0),
            uv(x0, y0),
            uv(x1, y1),
            uv(-x1, y1),
            _v(0, 0, s),
          );
        }
      }
      for (var i = 0; i + 1 < n; i++) {
        final (x0, y0) = outline[i];
        final (x1, y1) = outline[i + 1];
        const t = _sliceThick / 2;
        crust.quad(
          _v(x0, y0, z - t),
          _v(x0, y0, z + t),
          _v(x1, y1, z + t),
          _v(x1, y1, z - t),
          (0, i * 0.3),
          (0.3, i * 0.3),
          (0.3, i * 0.3 + 0.3),
          (0, i * 0.3 + 0.3),
          _v((x0 + x1) / 2, (y0 + y1) / 2 - mid, 0),
        );
      }
    }
    for (final (g, col, tex) in [
      (bread, _breadC, 'bk_crumb'),
      (crust, _breadCrust, 'bk_crust'),
    ]) {
      k.mesh(
        g.build(Matrix4.identity()),
        col,
        tex: tex,
        map: const TexMap.mesh(),
        inLooks: looks,
      );
    }
  }
}

final _up = Vector3(0, 1, 0);

/// A strip from [x0] to [x1] between two (z, y) places, facing [out], its
/// picture [u] metres on, [l] wide; cut across, so none is long.
void _tsStrip(
  AgGeo g,
  double x0,
  double x1,
  _P from,
  _P to,
  double u,
  double l,
  Vector3 out,
) {
  final n = math.max(1, ((x1 - x0) / 0.09).ceil());
  const rep = 0.4;
  for (var i = 0; i < n; i++) {
    final a = x0 + (x1 - x0) * i / n, b = x0 + (x1 - x0) * (i + 1) / n;
    g.quad(
      _v(a, from.$2, from.$1),
      _v(b, from.$2, from.$1),
      _v(b, to.$2, to.$1),
      _v(a, to.$2, to.$1),
      (a / rep, u / rep),
      (b / rep, u / rep),
      (b / rep, (u + l) / rep),
      (a / rep, (u + l) / rep),
      out,
    );
  }
}
