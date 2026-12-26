part of 'extras_build.dart';

/// What is hung on the nose (extras.dart): a chin under the bumper in
/// its forms, canards on its corners, an oil cooler before it, a spare
/// wheel above it. All of it is laid against the nose as built, with
/// whatever bumper is fitted.
extension _NoseMods on _Extras {
  List<CarPiece> get _outside => [
    for (final p in [...shell, ...kit])
      if (!p.wheel && !p.cabin && !p.engine && !p.bay) p,
  ];
  ShellProbe get _noseAll =>
      _noseProbe ??= ShellProbe(_outside, 0, 1, glass: false, fitted: true);
  ShellProbe get _underAll =>
      _underProbe ??= ShellProbe(_outside, 1, -1, glass: false, fitted: true);

  /// The nose's low edge: for stations across the car, the bumper's
  /// front at its foot and how low it comes there. Null: no bumper to
  /// hang anything on.
  ({List<double> z, List<double> x, double low, double half, double drop})?
  get _foot {
    final bumper = m.find(MountKind.bumperF);
    if (bumper is! BumperMount || bumper.sections.isEmpty) return null;
    final yb = bumper.sections.first.y + 0.03;
    // How far across the nose's face is still there (not round its
    // corner), by the face a third of the way out (a winch or a hook in
    // the middle stands proud of it).
    final ref = _noseAll.at(yb, 0.3) ?? _noseAll.at(yb, 0.2);
    if (ref == null) return null;
    final mid = _noseAll.at(yb, 0) ?? ref;
    var half = 0.0;
    for (var z = 0.0; z < 0.9; z += 0.02) {
      final x = _noseAll.at(yb, z);
      if (z > 0.3 && (x == null || x < ref - 0.16)) break;
      half = z;
    }
    if (half < 0.3) return null;
    half -= 0.02;
    final zs = [for (var i = -4; i <= 4; i++) half * i / 4];
    var low = yb;
    final xs = <double>[];
    for (final z in zs) {
      final x = _noseAll.at(yb, z) ?? mid;
      xs.add(x);
      final y = _underAll.at(x - 0.04, z);
      if (y != null) low = math.min(low, y);
    }
    // (A plate hung below the bumper: under it too.)
    final edge = low;
    for (final p in shell.where((p) => p.name == 'plate.front')) {
      if (p.mesh.vertexCount == 0) continue;
      final y = p.mesh.bounds[1] + p.position.y;
      if (y < low + 0.004 && y > low - 0.15) low = y - 0.004;
    }
    return (z: zs, x: xs, low: low, half: half, drop: edge - low);
  }

  void noseMods() {
    chin();
    canards();
    oilCooler();
    showCooler();
    noseSpare();
  }

  /// A slab under the bumper following its front: [reach] ahead of it
  /// at each station (-1..1 across), [t] thick.
  void _blade(Facets f, double Function(double u) reach, double t) {
    final foot = _foot!;
    final top = foot.low - flushGap;
    final bottom = math.max(top - t, 0.05);
    final rings = <List<Vector3>>[];
    for (var i = 0; i < foot.z.length; i++) {
      final z = foot.z[i], xb = foot.x[i] - 0.1;
      final xf = foot.x[i] + reach(z / foot.half);
      rings.add([
        Vector3(xb, top, z),
        Vector3(xf, top, z),
        Vector3(xf, bottom, z),
        Vector3(xb, bottom, z),
      ]);
    }
    f.loft(rings, _fin);
    if (foot.drop > 0.004) {
      // Its riser: up to the bumper's foot behind the plate.
      f.loft([
        for (var i = 0; i < foot.z.length; i++)
          [
            Vector3(foot.x[i] - 0.1, top + foot.drop - flushGap, foot.z[i]),
            Vector3(foot.x[i] - 0.02, top + foot.drop - flushGap, foot.z[i]),
            Vector3(foot.x[i] - 0.02, top, foot.z[i]),
            Vector3(foot.x[i] - 0.1, top, foot.z[i]),
          ],
      ], _fin);
    }
  }

  void chin() {
    if (e.chin == ChinSpoiler.none) return;
    final foot = _foot;
    if (foot == null) return;
    final f = _facets();
    final mid = foot.z.length ~/ 2;
    final x0 = foot.x[mid], low = foot.low, half = foot.half;
    double face(double y, double z) => (_noseAll.at(y, z) ?? x0) + flushGap;
    switch (e.chin) {
      case ChinSpoiler.none:
        return;
      case ChinSpoiler.splitter:
        _blade(f, (u) => 0.1, 0.012);
        // Its rods: from the blade's front edge up to the bumper.
        final rods = _facets();
        for (final k in [1.0, -1.0]) {
          final z = k * half * 0.5;
          final i = k > 0 ? mid + 2 : mid - 2;
          // (Clear of the bumper all the way up.)
          var xr = foot.x[i];
          for (var y = low; y <= low + 0.15; y += 0.02) {
            xr = math.max(xr, face(y, z));
          }
          rods.bar(
            Vector3(math.max(xr + 0.03, foot.x[i] + 0.085), low + 0.006, z),
            Vector3(xr + 0.008, low + 0.13, z),
            0.008,
            _chrome,
          );
        }
        _add('chin.rods', rods);
      case ChinSpoiler.deppa:
        _blade(
          f,
          (u) => u.abs() < 0.75 ? 0.34 : 0.34 - (u.abs() - 0.75) * 0.6,
          0.04,
        );
      case ChinSpoiler.deppaPoint:
        _blade(f, (u) => 0.38 - 0.3 * u.abs(), 0.04);
      case ChinSpoiler.jaws || ChinSpoiler.tusks:
        final open = e.chin == ChinSpoiler.jaws;
        final dark = _facets();
        final horns = _facets();
        final h = open ? 0.2 : 0.14, reach = open ? 0.24 : 0.2;
        for (final k in [1.0, -1.0]) {
          final za = k * half * 0.3, zb = k * half * 0.96;
          final yb = math.max(low + 0.006, 0.05), yt = yb + h;
          // (Its back flat, against the nose where the nose comes
          // furthest forward behind it.)
          var xn = x0;
          for (var i = 0; i <= 6; i++) {
            for (var j = 0; j <= 4; j++) {
              xn = math.max(xn, face(yb + h * j / 4, za + (zb - za) * i / 6));
            }
          }
          Vector3 back(double y, double z) => Vector3(xn, y, z);
          final xf = xn + reach;
          final b = [back(yb, za), back(yb, zb), back(yt, zb), back(yt, za)];
          // (A scoop's top falls to its mouth; a block's is flat.)
          final drop = open ? 0.05 : 0.0;
          final fr = [
            Vector3(xf, yb, za),
            Vector3(xf - 0.03, yb, zb),
            Vector3(xf - 0.07, yt - drop, zb),
            Vector3(xf - 0.04, yt - drop, za),
          ];
          f.loft([b, fr], _fin, open: open ? 'both' : 'first');
          if (open) {
            // Its mouth: a dark throat a little way in.
            final c = fr.fold(Vector3.zero(), (a, b) => a + b) / 4.0;
            final lip = [for (final p in fr) c + (p - c) * 0.86];
            final deep = [for (final p in lip) p - Vector3(0.09, 0, 0)];
            for (var i = 0; i < 4; i++) {
              final j = (i + 1) % 4;
              f.face(
                [fr[i], fr[j], lip[j], lip[i]],
                _fin,
                toward: Vector3(1, 0, 0),
              );
              dark.face(
                [lip[i], lip[j], deep[j], deep[i]],
                _black,
                toward: c - (lip[i] + lip[j]) / 2.0,
              );
            }
            dark.face(deep, _black, toward: Vector3(1, 0, 0));
          } else {
            // Its tusk: up and forward from the block's outer end.
            final root = Vector3(xf - 0.13, yt + flushGap, k * half * 0.78);
            horns.loft(
              _tube(
                [
                  root,
                  root + Vector3(0.02, 0.07, 0),
                  root + Vector3(0.1, 0.17, 0),
                  root + Vector3(0.14, 0.32, 0),
                ],
                const [0.034, 0.03, 0.02, 0.004],
                5,
              ),
              _chrome,
            );
          }
        }
        _add('chin.dark', dark);
        _add('chin.tusks', horns);
      case ChinSpoiler.billboard:
        // A board across the nose, leaning back a little, on two arms.
        final w = half - 0.04;
        final yb = math.max(low + 0.02, 0.06);
        const h = 0.28;
        var xn = x0;
        for (final z in [-w, 0.0, w]) {
          for (var y = yb; y <= yb + h; y += 0.06) {
            xn = math.max(xn, _noseAll.at(y, z) ?? x0);
          }
        }
        final xf = xn + 0.14;
        const lean = 0.05, t = 0.02;
        Vector3 at(double u, double v, double d) =>
            Vector3(xf - lean * v - d, yb + h * v, w * u);
        f.loft([
          [at(-1, 0, 0), at(1, 0, 0), at(1, 1, 0), at(-1, 1, 0)],
          [at(-1, 0, t), at(1, 0, t), at(1, 1, t), at(-1, 1, t)],
        ], _fin);
        for (final k in [1.0, -1.0]) {
          final z = k * w * 0.6;
          f.bar(
            Vector3(xf - lean * 0.5 - t, yb + h * 0.5, z),
            Vector3(face(yb + h * 0.5, z) - flushGap, yb + h * 0.5, z),
            0.022,
            _trim,
            open: 'both',
          );
        }
        // The words: the sign board's, in a band across it.
        final band = math.min(0.94, (2 * w / 5) / h);
        final words = Facets(page: pageTexels.toDouble());
        final v0 = 0.5 - band / 2, v1 = 0.5 + band / 2;
        words.face(
          [
            // (Read from the front: its left is the car's right.)
            at(0.97, v1, -0.004),
            at(-0.97, v1, -0.004),
            at(-0.97, v0, -0.004),
            at(0.97, v0, -0.004),
          ],
          const Whole(signTile),
          toward: Vector3(1, 0, 0),
        );
        out.add(
          CarPiece('chin.words', words.build(), engine: true, extra: true),
        );
    }
    _add('chin', f, fin: true);
  }

  void canards() {
    if (e.canards == Canards.none) return;
    final foot = _foot;
    if (foot == null) return;
    final x0 = foot.x[foot.z.length ~/ 2];
    // (The front wheels' front.)
    var wheelAt = -1e9, wheelTop = -1e9;
    for (final a in m.arches) {
      if (a.axle != Axle.front) continue;
      wheelAt = math.max(wheelAt, a.hub.x + a.archRadius);
      wheelTop = math.max(wheelTop, a.hub.y + a.archRadius);
    }
    for (final side in [CarSide.right, CarSide.left]) {
      final k = side.sign;
      final probe = ShellProbe(_outside, 2, k, glass: false, fitted: true);
      final f = _facets();
      final rows = e.canards == Canards.twin ? [0.06, 0.17] : [0.1];
      for (final dy in rows) {
        // Its root along the corner's side, rising to the back.
        final ya = foot.low + dy, yb = ya + 0.045;
        Vector3? root(double x, double y) {
          final z = probe.at(x, y);
          return z == null ? null : Vector3(x, y, z + k * flushGap);
        }

        // (Where the corner's side is there for it, before the front
        // wheel: further back, a little higher or a shorter wing where
        // it is not; on a nose too short for that, above the wheel.)
        Vector3? a, b;
        find:
        for (final (clear, lift) in [
          (wheelAt + 0.04, 0.0),
          (-1e9, math.max(0.0, wheelTop + 0.07 - foot.low - rows.first)),
          (-1e9, 0.0),
        ]) {
          for (final chord in [0.26, 0.2, 0.15, 0.1]) {
            for (final up in [lift, lift + 0.04, lift + 0.08]) {
              for (var back = 0.04; back < 0.46; back += 0.03) {
                if (x0 - back - chord < clear) break;
                final p = root(x0 - back, ya + up);
                final q = root(x0 - back - chord, yb + up);
                // (Not round a corner turned too far for a flat wing.)
                if (p == null || q == null || (p.z - q.z).abs() > 0.12) {
                  continue;
                }
                a = p;
                b = q;
                break find;
              }
            }
          }
        }
        if (a == null || b == null) continue;
        final o = Vector3(0, 0, k);
        // (Stood off where the side bulges between its ends.)
        var bulge = 0.0;
        for (var i = 0; i <= 6; i++) {
          final p = a + (b - a) * (i / 6);
          for (final dy in [0.0, -0.009]) {
            final z = probe.at(p.x, p.y + dy);
            if (z != null) bulge = math.max(bulge, (z - p.z) * k + flushGap);
          }
        }
        a = a + o * bulge;
        b = b + o * bulge;
        final ta = a + o * 0.06 + _up * 0.004;
        final tb = b + o * 0.13 + _up * 0.025;
        const t = 0.009;
        f.loft([
          [a, ta, ta - _up * t, a - _up * t],
          [b, tb, tb - _up * t, b - _up * t],
        ], _fin);
      }
      _add('canard.${side.name}', f, fin: true);
    }
  }

  void oilCooler() {
    if (e.oilCooler == OilCooler.none) return;
    final foot = _foot;
    final bumper = m.find(MountKind.bumperF);
    if (foot == null || bumper is! BumperMount) return;
    if (e.oilCooler == OilCooler.pipe) return _coolerPipe(foot, bumper);
    // To one side of the middle, before the bumper's face.
    final zc = -foot.half * 0.42;
    const hw = 0.12, hh = 0.045, deep = 0.03;
    final yc = foot.low + 0.02 + hh;
    var xb = foot.x[foot.z.length ~/ 2];
    for (final z in [zc - hw, zc, zc + hw]) {
      for (final y in [yc - hh, yc, yc + hh]) {
        xb = math.max(xb, _noseAll.at(y, z) ?? xb);
      }
    }
    xb += 0.02;
    final f = _facets();
    f.box(
      Vector3(xb, yc - hh, zc - hw),
      Vector3(xb + deep, yc + hh, zc + hw),
      _trim,
      covers: {'+x': const Fitted(Atlas.grille), '-x': _black},
    );
    // End tanks, and the two lines: out of the tanks' tops, looping
    // forward and up, back into the nose over the bumper.
    final top = bumper.sections.last.y + 0.03;
    for (final k in [1.0, -1.0]) {
      final z = zc + k * (hw + 0.012 + flushGap);
      f.box(
        Vector3(xb - 0.002, yc - hh - 0.004, z - 0.012),
        Vector3(xb + deep + 0.002, yc + hh + 0.004, z + 0.012),
        _chrome,
        // (Its face against the cooler is never seen.)
        skip: {k > 0 ? '-z' : '+z'},
      );
      final zl = z + k * 0.02;
      final into = (_noseAll.at(top, zl) ?? xb) + 0.004;
      f.loft(
        _tube(
          [
            Vector3(xb + deep / 2, yc + hh + 0.004 + flushGap, z),
            Vector3(xb + deep / 2 + 0.03, yc + hh + 0.05, zl),
            Vector3(math.max(into, xb) + 0.05, (yc + hh + top) / 2 + 0.03, zl),
            Vector3(into + 0.035, top + 0.01, zl),
            Vector3(into, top, zl),
          ],
          const [0.011, 0.011, 0.011, 0.011, 0.011],
          // (Five sides: none of them in a plane of the nose's own.)
          5,
        ),
        const Fitted(Atlas.cable),
        // (One end on the tank, the other on the nose.)
        open: 'both',
      );
    }
    _add('cooler.oil', f);
  }

  /// The oil cooler's pipe alone: out of the bumper's face low down, to
  /// one side of the plate, a hand's width forward and a little out and
  /// down, bright, dark in its mouth (photo 29).
  void _coolerPipe(
    ({List<double> z, List<double> x, double low, double half, double drop})
    foot,
    BumperMount bumper,
  ) {
    // (Photo 29: a fat bright pipe out of the bumper's foot beside the
    // plate, a hand's length out.)
    const r = 0.038;
    final zc = -foot.half * 0.42;
    final y0 = bumper.sections.first.y, y1 = bumper.sections.last.y;
    final y = math.max(y0 + r + 0.01, y0 + 0.25 * (y1 - y0));
    final face = _noseAll.at(y, zc);
    if (face == null) return;
    // (It stands on the bumper's face, never through it: the sort
    // cannot cut a pipe that runs into the face. The face's foremost
    // point under the pipe's foot.)
    var x0 = face;
    for (final dy in [-r, 0.0, r]) {
      for (final dz in [-r, 0.0, r]) {
        x0 = math.max(x0, _noseAll.at(y + dy, zc + dz) ?? x0);
      }
    }
    final from = Vector3(x0 + flushGap, y, zc);
    final way = Vector3(1, -0.08, -0.12).normalized();
    final to = from + way * 0.15;
    final f = _facets();
    f.loft(
      _tube([from, from + way * 0.02, to], const [r, r, r], 8),
      _chrome,
      open: 'last',
    );
    // (Dark in its mouth.)
    final across = way.cross(_up).normalized();
    final upw = across.cross(way).normalized();
    f.face(
      [
        for (var i = 0; i < 8; i++)
          to -
              way * 0.006 +
              across * (r * 0.8 * math.cos((i + 0.5) * math.pi / 4)) +
              upw * (r * 0.8 * math.sin((i + 0.5) * math.pi / 4)),
      ],
      _black,
      toward: way,
    );
    _add('cooler.oil', f);
  }

  /// A front-mount intercooler on a body whose engine is not in front
  /// (a cab-over's under the seats, a mid or rear engine): a show core
  /// out on the nose, as on the owner's kei cars and vans (photos 45,
  /// 48, 51, 52). Hung before the bumper (to one side of an oil cooler),
  /// or in the grille's slot when the grille is its core; a thick hose
  /// out of each end loops forward and down (lying on a chin spoiler
  /// where there is one) and back in under the nose.
  void showCooler() {
    if (!e.frontCooler) return;
    final bay = m.find(MountKind.engineBay);
    if (bay is BoxMount && bay.place == EnginePlace.front) return;
    final foot = _foot;
    final bumper = m.find(MountKind.bumperF);
    if (foot == null || bumper is! BumperMount) return;
    final f = _facets();
    final top = bumper.sections.last.y, low = foot.low;
    var xf = foot.x.reduce(math.max);
    // (Each hose's start, the way across it leaves.)
    final starts = <(Vector3, double)>[];
    final grille = m.find(MountKind.grille);
    if (e.grilleCore && grille is OpeningMount) {
      final hw = grille.width / 2 * 0.9;
      final y = grille.centre.y - grille.height / 2 + 0.03;
      for (final k in [1.0, -1.0]) {
        final z = grille.centre.z + k * hw;
        final x = (_noseAll.at(y, z) ?? grille.centre.x) + 0.004;
        starts.add((Vector3(x, y, z), k));
        xf = math.max(xf, x);
      }
    } else {
      final beside = e.oilCooler != OilCooler.none;
      final zc = beside ? foot.half * 0.42 : 0.0;
      final hw = beside
          ? math.min(0.13, foot.half * 0.3)
          : math.min(0.24, foot.half * 0.55);
      const hh = 0.055, deep = 0.045, tank = 0.024;
      final yc = low + 0.015 + hh;
      var xb = foot.x[foot.z.length ~/ 2];
      for (final z in [zc - hw - tank, zc - hw, zc, zc + hw, zc + hw + tank]) {
        for (final y in [yc - hh, yc, yc + hh]) {
          xb = math.max(xb, _noseAll.at(y, z) ?? xb);
        }
      }
      xb += 0.02;
      f.box(
        Vector3(xb, yc - hh, zc - hw),
        Vector3(xb + deep, yc + hh, zc + hw),
        _trim,
        covers: {'+x': const Fitted(Atlas.grille), '-x': _black},
        skip: const {'-z', '+z'},
      );
      for (final k in [1.0, -1.0]) {
        final z0 = zc + k * (hw + flushGap), z1 = zc + k * (hw + tank);
        f.box(
          Vector3(xb - 0.003, yc - hh - 0.006, math.min(z0, z1)),
          Vector3(xb + deep + 0.003, yc + hh + 0.006, math.max(z0, z1)),
          _chrome,
        );
        starts.add((
          Vector3(xb + deep / 2, yc + hh * 0.3, z1 + k * flushGap),
          k,
        ));
      }
      xf = math.max(xf, xb + deep);
    }
    // (On a chin: the loop lies on it and goes back into the bumper's
    // foot; else it hangs near the ground and goes back under the nose.)
    final chin = e.chin != ChinSpoiler.none;
    final yg = chin ? low + 0.022 : math.max(0.07, low - 0.15);
    const r = 0.022;
    for (final (a, k) in starts) {
      final zl = a.z + k * 0.035;
      final path = _smooth([
        a,
        Vector3(a.x + 0.04, a.y + 0.012, a.z + k * 0.02),
        if (a.y > top + 0.02) Vector3(xf + 0.08, top + 0.03, zl),
        Vector3(xf + 0.15, (math.min(a.y, top) + yg) / 2, zl),
        Vector3(xf + 0.09, yg, zl),
        Vector3(xf - (chin ? 0.03 : 0.1), yg + (chin ? 0 : 0.02), zl),
        if (!chin) Vector3(xf - 0.24, low - 0.03, zl),
      ]);
      f.loft(
        // (Five sides: none of them in a plane of the nose's own.)
        _tube(path, [for (final _ in path) r], 5),
        // (Black rubber.)
        Fitted(Atlas.dark),
        // (Its start on the core; its far end in under the nose.)
        open: 'first',
      );
    }
    _add('cooler.show', f);
  }

  void noseSpare() {
    if (e.noseSpare == NoseSpare.none) return;
    final bumper = m.find(MountKind.bumperF);
    final foot = _foot;
    if (foot == null || bumper is! BumperMount) return;
    const r = 0.2, w = 0.1;
    final yc = bumper.sections.last.y + r + 0.012;
    // Against the nose where it comes furthest forward behind the
    // wheel.
    double? xb;
    for (var i = 0; i < 8; i++) {
      final ang = i * math.pi / 4;
      for (final q in [0.0, 0.5, 0.95]) {
        final x = _noseAll.at(
          yc + r * q * math.sin(ang),
          r * q * math.cos(ang),
        );
        if (x != null && (xb == null || x > xb)) xb = x;
      }
    }
    if (xb == null) return;
    final a = Vector3(xb + 0.022, yc, 0), b = Vector3(xb + 0.022 + w, yc, 0);
    final f = Facets(page: pageTexels.toDouble());
    final ey = Vector3(0, 1, 0), ez = Vector3(0, 0, 1);
    List<Vector3> ring(Vector3 c, double rr) => [
      for (var i = 0; i < 10; i++)
        c +
            ey * (rr * math.sin((i + 0.5) * math.pi / 5)) +
            ez * (rr * math.cos((i + 0.5) * math.pi / 5)),
    ];
    Cover disc(Vector3 c) => Mapped(
      (q) => Atlas.wheel.at(
        0.5 + (q - c).dot(ez) / (2 * r),
        0.5 - (q - c).dot(ey) / (2 * r),
      ),
    );
    f.loft(
      [ring(a, r), ring(b, r)],
      const Fitted(Atlas.tread, turn: true),
      open: 'both',
    );
    f.face(ring(b, r), disc(b), toward: Vector3(1, 0, 0));
    f.face(ring(a, r), _black, toward: Vector3(-1, 0, 0));
    // Its carrier: a post from the nose to the hub.
    final post = _facets();
    post.box(
      Vector3(xb + flushGap, yc - 0.03, -0.03),
      Vector3(xb + 0.022 - flushGap, yc + 0.03, 0.03),
      _trim,
      skip: const {'-x', '+x'},
    );
    out.add(CarPiece('spare.nose', f.build(), extra: true));
    _add('spare.nose.post', post);
  }
}

/// A smooth path through [pts] (Catmull-Rom, [per] steps a span).
List<Vector3> _smooth(List<Vector3> pts, {int per = 4}) {
  final out = <Vector3>[pts.first];
  for (var i = 0; i + 1 < pts.length; i++) {
    final p0 = pts[math.max(0, i - 1)], p1 = pts[i], p2 = pts[i + 1];
    final p3 = pts[math.min(pts.length - 1, i + 2)];
    for (var j = 1; j <= per; j++) {
      final t = j / per, t2 = t * t, t3 = t2 * t;
      out.add(
        (p1 * 2 +
                (p2 - p0) * t +
                (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t2 +
                (p1 * 3 - p0 - p2 * 3 + p3) * t3) *
            0.5,
      );
    }
  }
  return out;
}
