/// The retro front (the owner's Japan photos, a kei truck dressed as an
/// old corrugated van): a pressed panel over the nose between the lamps
/// ([Grille.ribbed]), round lamps in buckets standing on ribbed cheeks
/// ([Headlights.roundPod]) and a deep square bumper
/// ([FrontBumper.chunky]). Each is a part of its own slot, and each
/// reads only the body's mounts: the nose's flat panel as the grille
/// publishes it ([OpeningMount.panel]), the lamp sockets, the bumper's
/// section. Nothing here is a badge or lettering.
part of 'kit_build.dart';

/// How far the retro panels stand off the nose.
const _retroOff = 0.004;

/// The retro panels' ribs: half as tall as this, standing this far off
/// their panel, about this far apart.
const _ribHalf = 0.012, _ribRise = 0.011, _ribPitch = 0.038;

/// How far a round pod lamp's rim stands before the nose's most forward
/// point behind it.
const _podDepth = 0.034;

/// The nose's flat panel as the retro parts find it: its rows from the
/// bumper's top up to where it turns back to the bonnet or the screen
/// (a cab-over's upper nose, leaning a little, is still panel).
class _Nose {
  _Nose._(this.rows, this.y0, this.y1);

  /// Null: the body gives no lamp sockets to place it by.
  static _Nose? of(CarMounts m) {
    final s = m.find(MountKind.headSocket, CarSide.right);
    if (s is! OpeningMount) return null;
    final g = m.find(MountKind.grille);
    var rows = g is OpeningMount ? g.panel : const <(double, double, double)>[];
    if (rows.length < 2) {
      // (Not given: a flat face round the sockets and the grille.)
      var lo = s.centre.y - s.height / 2, hi = s.centre.y + s.height / 2;
      if (g is OpeningMount) {
        lo = math.min(lo, g.centre.y - g.height / 2);
        hi = math.max(hi, g.centre.y + g.height / 2);
      }
      double x(double y) => s.centre.x + s.lean * (y - s.centre.y);
      final half = s.centre.z + s.width / 2 + 0.02;
      rows = [(lo - 0.03, x(lo - 0.03), half), (hi + 0.03, x(hi + 0.03), half)];
    }
    // Up the rows while the panel leans no more than a windscreen's foot.
    final used = [rows[0], rows[1]];
    for (var i = 2; i < rows.length; i++) {
      final (ya, xa, _) = rows[i - 1];
      final (yb, xb, _) = rows[i];
      if (yb - ya < 1e-6 || (xb - xa).abs() / (yb - ya) > 0.3) break;
      used.add(rows[i]);
    }
    final b = m.find(MountKind.bumperF);
    final foot = b is BumperMount
        ? math.max(used.first.$1, b.sections.last.y)
        : used.first.$1;
    return _Nose._(used, foot + 0.008, used.last.$1 - 0.008);
  }

  final List<(double y, double out, double half)> rows;

  /// The panel's foot and its top (a little inside the nose's own).
  final double y0, y1;

  double get height => y1 - y0;

  double _at(double y, double Function((double, double, double)) of) {
    if (y <= rows.first.$1) return of(rows.first);
    for (var i = 0; i + 1 < rows.length; i++) {
      final a = rows[i], b = rows[i + 1];
      if (y <= b.$1) {
        return of(a) + (of(b) - of(a)) * (y - a.$1) / (b.$1 - a.$1);
      }
    }
    return of(rows.last);
  }

  /// The nose's surface at [y]: how far forward, and its half width.
  double out(double y) => _at(y, (r) => r.$2);
  double half(double y) => _at(y, (r) => r.$3);

  /// How the surface leans at [y]: forward for each metre up.
  double lean(double y) {
    for (var i = 0; i + 1 < rows.length; i++) {
      if (y <= rows[i + 1].$1 || i + 2 == rows.length) {
        return (rows[i + 1].$2 - rows[i].$2) / (rows[i + 1].$1 - rows[i].$1);
      }
    }
    return 0;
  }

  /// The point [proud] off the surface at [y], [z] across.
  Vector3 at(double y, double z, [double proud = 0]) =>
      Vector3(out(y) + proud, y, z);

  /// Where the surface bends between [ya] and [yb].
  Iterable<double> kinks(double ya, double yb) sync* {
    for (var i = 1; i + 1 < rows.length; i++) {
      if (rows[i].$1 > ya + 1e-4 && rows[i].$1 < yb - 1e-4) yield rows[i].$1;
    }
  }

  /// [ya], the bends between, [yb].
  List<double> cuts(double ya, double yb) => [ya, ...kinks(ya, yb), yb];

  /// Whether a rib at [y] would lie across a bend.
  bool onKink(double y) =>
      kinks(y - _ribHalf - 0.004, y + _ribHalf + 0.004).isNotEmpty;
}

/// Something a rib stops at: a round thing at ([y], [z]), [r] out.
typedef _Stop = (double y, double z, double r);

extension _Retro on _Kit {
  /// Plain body paint (the nose's own place on the page carries the
  /// stock lamps' and the grille's surrounds).
  Cover get _nosePaint => skin.plain;

  /// A plate [proud] off the nose from [ya] to [yb], between [za] and
  /// [zb] across (each by its height), bent where the nose is.
  void _nosePlate(
    Facets to,
    _Nose nose,
    double ya,
    double yb,
    double Function(double y) za,
    double Function(double y) zb,
    double proud,
    Cover cover,
  ) {
    final ys = nose.cuts(ya, yb);
    for (var i = 0; i + 1 < ys.length; i++) {
      final a = ys[i], b = ys[i + 1];
      to.face(
        [
          nose.at(a, za(a), proud),
          nose.at(a, zb(a), proud),
          nose.at(b, zb(b), proud),
          nose.at(b, za(b), proud),
        ],
        cover,
        toward: Vector3(1, 0.2, 0),
      );
    }
  }

  /// A pressed rib at [y] from [za] to [zb] across, on a panel [proud]
  /// off the nose: two slopes and its ends.
  void _rib(
    Facets to,
    _Nose nose,
    double y,
    double za,
    double zb,
    double proud,
    Cover cover,
  ) {
    final lo = math.min(za, zb), hi = math.max(za, zb);
    if (hi - lo < 0.03) return;
    // (Its ends run out gently: a steep end reads as a tooth.)
    final e = math.min(0.03, (hi - lo) / 4);
    const off = 0.001;
    Vector3 foot(double yy, double z) => nose.at(yy, z, proud + off);
    Vector3 ridge(double z) => nose.at(y, z, proud + off + _ribRise);
    final a = foot(y - _ribHalf, lo), b = foot(y - _ribHalf, hi);
    final c = foot(y + _ribHalf, hi), d = foot(y + _ribHalf, lo);
    final r0 = ridge(lo + e), r1 = ridge(hi - e);
    to.face([a, b, r1, r0], cover, toward: Vector3(1, -1, 0));
    to.face([d, c, r1, r0], cover, toward: Vector3(1, 1, 0));
    to.face([a, d, r0], cover, toward: Vector3(1, 0, -0.3));
    to.face([b, c, r1], cover, toward: Vector3(1, 0, 0.3));
  }

  /// Ribs up a panel from [ya] to [yb], each from [za] to [zb] across (by
  /// its height) and broken where it meets one of [stops].
  void _ribs(
    Facets to,
    _Nose nose,
    double ya,
    double yb,
    double Function(double y) za,
    double Function(double y) zb,
    double proud,
    Cover cover, {
    List<_Stop> stops = const [],
  }) {
    final span = yb - ya - 2 * _ribHalf;
    if (span < 0) return;
    final n = (span / _ribPitch).floor() + 1;
    final step = n == 1 ? 0.0 : math.min(span / (n - 1), _ribPitch * 1.25);
    final first = (ya + yb) / 2 - step * (n - 1) / 2;
    for (var i = 0; i < n; i++) {
      final y = first + i * step;
      if (nose.onKink(y)) continue;
      // (Inside the panel's edge at the rib's foot and its top.)
      final a = [y - _ribHalf, y + _ribHalf];
      var runs = [(math.max(za(a[0]), za(a[1])), math.min(zb(a[0]), zb(a[1])))];
      for (final (sy, sz, sr) in stops) {
        final dy = math.max(0.0, (y - sy).abs() - _ribHalf);
        if (dy >= sr) continue;
        final w = math.sqrt(sr * sr - dy * dy);
        runs = [
          for (final (r0, r1) in runs) ...[
            (r0, math.min(r1, sz - w)),
            (math.max(r0, sz + w), r1),
          ],
        ];
      }
      for (final (r0, r1) in runs) {
        if (r1 - r0 >= 0.034) _rib(to, nose, y, r0, r1, proud, cover);
      }
    }
  }

  /// A vent's punched sheet standing on a panel [proud] off the nose.
  void _vent(
    Facets to,
    _Nose nose,
    double ya,
    double yb,
    double za,
    double zb,
    double proud,
  ) {
    final lo = math.min(za, zb), hi = math.max(za, zb);
    if (hi - lo < 0.04 || nose.kinks(ya, yb).isNotEmpty) return;
    final q = [
      nose.at(yb, lo, proud + flushGap),
      nose.at(yb, hi, proud + flushGap),
      nose.at(ya, hi, proud + flushGap),
      nose.at(ya, lo, proud + flushGap),
    ];
    to.face(q, const Whole(Atlas.grille), toward: Vector3(1, 0.2, 0));
  }

  /// Where the ribbed panel ends and a lamp's cheek begins, across: at
  /// the socket's inner edge. (A whole front's cheek is wider, by its
  /// lamps: it takes some of the grille's width too; a thin strip runs
  /// on nearly to the middle.)
  double? _cheekEdge() {
    final s = m.find(MountKind.headSocket, CarSide.right);
    if (s is! OpeningMount) return null;
    final edge = s.centre.z - s.width / 2 - 0.006;
    final g = m.find(MountKind.grille);
    final gh = g is OpeningMount ? g.width / 2 : edge;
    return switch (k.headlights) {
      Headlights.roundEyes ||
      Headlights.frogEye ||
      Headlights.boxFour => math.min(edge, math.max(0.62 * gh, edge - 0.085)),
      Headlights.slim => math.min(edge, math.max(0.3 * gh, 0.085)),
      _ => edge,
    };
  }

  /// How much of a tall nose's top the vents take.
  static const _ventBand = 0.095;

  // --- The ribbed panel -----------------------------------------------------

  /// [Grille.ribbed]: a plate over the nose between the lamps, a raised
  /// middle on it split down its centre, louvres pressed in each half;
  /// where the nose is tall, two punched vents over it.
  void _ribbedGrille() {
    final nose = _Nose.of(m);
    final zc = _cheekEdge();
    if (nose == null || zc == null || nose.height < 0.08) return;
    final panel = f('grille.panel', paint: true, onNose: true);
    final g = f('grille', onNose: true);
    final paint = _nosePaint;
    const seam = 0.004, lift = 0.009, bevel = 0.012;
    final y0 = nose.y0, y1 = nose.y1;
    final tall = nose.height >= 0.3;
    // The raised middle: from just over the bumper to under the vents.
    final t0 = y0 + 0.014, t1 = tall ? y1 - _ventBand - 0.012 : y1 - 0.012;
    final zt = zc - 0.03;
    // The seam down the middle, dark.
    _nosePlate(g, nose, y0, y1, (_) => -seam, (_) => seam, _retroOff, _black);
    for (final k in [1.0, -1.0]) {
      _nosePlate(
        panel,
        nose,
        y0,
        y1,
        (_) => k * seam,
        (_) => k * zc,
        _retroOff,
        paint,
      );
      const top = _retroOff + lift;
      final zi = k * (seam + 0.004), zo = k * zt, zf = k * (zt - bevel);
      // Its face, and its edges turned back to the plate.
      _nosePlate(
        panel,
        nose,
        t0 + bevel,
        t1 - bevel,
        (_) => zi,
        (_) => zf,
        top,
        paint,
      );
      final ys = nose.cuts(t0 + bevel, t1 - bevel);
      for (var i = 0; i + 1 < ys.length; i++) {
        final a = ys[i], b = ys[i + 1];
        final ao = i == 0 ? t0 : a, bo = i + 2 == ys.length ? t1 : b;
        panel.bent(
          nose.at(a, zf, top),
          nose.at(ao, zo, _retroOff + 0.0008),
          nose.at(bo, zo, _retroOff + 0.0008),
          nose.at(b, zf, top),
          paint,
          toward: Vector3(1, 0, k),
        );
        panel.face(
          [
            nose.at(a, zi, top),
            nose.at(b, zi, top),
            nose.at(b, zi, _retroOff + 0.0008),
            nose.at(a, zi, _retroOff + 0.0008),
          ],
          paint,
          toward: Vector3(0.3, 0, -k),
        );
      }
      for (final (edge, foot, way) in [
        (t1 - bevel, t1, 1.0),
        (t0 + bevel, t0, -1.0),
      ]) {
        panel.face(
          [
            nose.at(edge, zi, top),
            nose.at(edge, zf, top),
            nose.at(foot, zo, _retroOff + 0.0008),
            nose.at(foot, zi, _retroOff + 0.0008),
          ],
          paint,
          toward: Vector3(1, way, 0),
        );
      }
      // The louvres.
      _ribs(
        panel,
        nose,
        t0 + bevel + 0.008,
        t1 - bevel - 0.008,
        (_) => math.min(k * 0.026, k * (zt - bevel - 0.02)),
        (_) => math.max(k * 0.026, k * (zt - bevel - 0.02)),
        top,
        paint,
      );
      if (tall) {
        _vent(
          g,
          nose,
          y1 - _ventBand + 0.012,
          y1 - 0.02,
          k * 0.03,
          zo,
          _retroOff,
        );
      }
    }
  }

  /// How far forward [Grille.ribbed]'s panel reaches between the heights
  /// [ya] and [yb] (its louvres' ridges; null: no panel there).
  double? _ribbedFront(double ya, double yb) {
    final nose = _Nose.of(m);
    if (nose == null || nose.height < 0.08) return null;
    final lo = math.max(ya, nose.y0), hi = math.min(yb, nose.y1);
    if (hi <= lo) return null;
    var out = math.max(nose.out(lo), nose.out(hi));
    for (final y in nose.kinks(lo, hi)) {
      out = math.max(out, nose.out(y));
    }
    return out + _retroOff + 0.009 + _ribRise + 0.001;
  }

  // --- The round pods -------------------------------------------------------

  /// [Headlights.roundPod] on [side]: a ribbed cheek over the socket, a
  /// round lamp in a bucket standing on it (upright, however the nose
  /// leans), a round amber indicator under it or, on a low nose, beside
  /// it; a tall cheek has two punched vents at its top.
  void _pod(
    OpeningMount mount,
    Facets body,
    Facets lens,
    Facets ind,
    Facets glass, {
    bool ribs = true,
    bool bright = false,
    bool frog = false,
  }) {
    final nose = _Nose.of(m);
    final zi = _cheekEdge();
    if (nose == null || zi == null) return;
    final side = mount.side;
    final sg = side.sign;
    final pod = f('pod.${side.name}', paint: true, extra: true, onNose: true);
    final paint = _nosePaint;
    final y0 = nose.y0, y1 = nose.y1;
    double zo(double y) => nose.half(y) - 0.006;
    // The lamp: as big as the nose is tall, the indicator under it where
    // there is room, else beside it (the lamp outboard).
    // (On a low nose it stands up over the nose's top, as a frog-eye
    // does: by up to a third of itself.)
    // ([bright]: a smooth cheek, the bucket chromed. [frog]: a smooth
    // cheek, a long bucket in the body colour, the lamp as high as the
    // nose lets it stand.)
    const ri = 0.022;
    final grow = frog ? 1.14 : 1.1;
    final depth = frog ? 0.07 : (bright ? 0.04 : _podDepth);
    final fits = (nose.height - 0.012) / (2 * grow);
    final big = frog ? 0.088 : (bright ? 0.08 : 0.072);
    var r = math.min(big, fits);
    final under = nose.height - 2 * grow * r >= 0.11;
    if (!under) {
      r = math.max(
        r,
        frog
            ? math.min(0.08, fits * 1.9)
            : math.min(bright ? 0.07 : 0.062, fits * (bright ? 1.65 : 1.5)),
      );
    }
    final double yl, zl, yi, zn;
    if (under) {
      yl = frog
          ? math.max(
              y0 + grow * r + 0.075,
              math.min(y1 - grow * r - 0.012, mount.centre.y + 0.7 * r),
            )
          : mount.centre.y.clamp(y0 + grow * r + 0.075, y1 - grow * r - 0.012);
      final w = math.min(zo(yl - r), zo(yl + r)) - zi;
      r = math.min(r, w / 2 / grow - 0.006);
      zl = zi + w / 2;
      yi = yl - grow * r - 0.014 - ri - 0.012;
      zn = zl - 0.3 * r;
    } else {
      final w0 = math.min(zo(y0), zo(y1)) - zi;
      r = math.min(r, (w0 - 0.012 - 2 * ri - 0.024) / (2 * grow));
      // (Its foot on the nose, over the bumper.)
      final low = y0 + grow * r + 0.004;
      yl = frog
          ? math.max(low, y1 - 0.5 * r)
          : mount.centre.y.clamp(low, math.max(low, y1 - grow * r - 0.004));
      final w = math.min(zo(yl - r), zo(math.min(y1, yl + r))) - zi;
      zl = zi + w - 0.008 - grow * r;
      zn = (zi + zl - grow * r) / 2;
      yi = yl - 0.25 * r;
    }
    if (r < 0.03) return;
    // The cheek's plate (a smooth one: not behind the bucket's foot).
    _cheekSkin(
      pod,
      nose,
      sg,
      zi,
      zo,
      hole: ribs ? null : (yl, zl, 0.68 * grow * r, 0.68 * grow * r),
    );
    // The bucket: from the cheek out to an upright rim.
    final hole = _Hole(0, 0, r, r, 10, _sub(Atlas.head, 0, 0, 16, 16));
    var front = 0.0;
    for (final (_, y) in hole.ring(grow)) {
      front = math.max(front, nose.out(math.min(y1, yl + y)));
    }
    final fr = _Frame.facing(
      Vector3(front + _retroOff + depth, yl, sg * zl),
      Vector3(1, 0, 0),
      side: sg,
    );
    final rim = [for (final (x, y) in hole.ring()) fr.at(x, y)];
    final seat = [
      for (final (x, y) in hole.ring(grow))
        () {
          // (Over the nose's top: back to its top edge.)
          final p = fr.at(x, y);
          return nose.at(math.min(p.y, y1), p.z, _retroOff + 0.0008);
        }(),
    ];
    final mid = fr.at(0, 0, -depth / 2);
    for (var i = 0; i < rim.length; i++) {
      final j = (i + 1) % rim.length;
      final q = [seat[i], seat[j], rim[j], rim[i]];
      (bright ? body : pod).bent(
        q[0],
        q[1],
        q[2],
        q[3],
        bright ? _chrome : paint,
        toward: (q[0] + q[2]) / 2.0 - mid,
      );
    }
    // The bright ring, the bowl behind it, the reflector, the glass.
    const zRing = 0.003, zLens = -0.02, kLens = 0.72;
    final kIn = bright ? 0.8 : 0.87;
    final inner = [for (final (x, y) in hole.ring(kIn)) fr.at(x, y, zRing)];
    final back = [for (final (x, y) in hole.ring(kLens)) fr.at(x, y, zLens)];
    final c = fr.at(0, 0, zRing);
    for (var i = 0; i < rim.length; i++) {
      final j = (i + 1) % rim.length;
      body.face([rim[i], rim[j], inner[j], inner[i]], _chrome, toward: fr.n);
      final e = (inner[i] + inner[j]) / 2.0;
      body.face(
        [inner[i], inner[j], back[j], back[i]],
        _chrome,
        toward: (c - e) + fr.n * (c - e).length,
      );
    }
    lens.face(
      back,
      Mapped(_lensMap(fr, hole, kLens)),
      toward: fr.n,
      lamp: true,
    );
    glass.face(
      // (Inside the bowl where it is: a narrow bright bowl's is smaller.)
      [
        for (final (x, y) in hole.ring(bright ? 0.76 : 0.84))
          fr.at(x, y, -0.004),
      ],
      _none,
      toward: fr.n,
    );
    // The indicator: a small round lamp in a bright ring, on the cheek.
    final fi = _Frame.facing(
      nose.at(yi, sg * zn, _retroOff),
      Vector3(1, 0, 0),
      lean: nose.lean(yi),
      side: sg,
    );
    _drum(
      body,
      ind,
      fi,
      _Hole(0, 0, ri, ri, 6, _sub(Atlas.head, 16, 0, 16, 16)),
      0.016,
      wall: _chrome,
    );
    // The cheek's ribs, broken round the lamp and the indicator; a tall
    // cheek's vents.
    final vents = ribs && under && y1 - (yl + grow * r) >= 0.2;
    if (ribs) {
      _ribs(
        pod,
        nose,
        y0 + 0.01,
        vents ? y1 - _ventBand : y1 - 0.01,
        (y) => math.min(sg * (zi + 0.016), sg * (zo(y) - 0.016)),
        (y) => math.max(sg * (zi + 0.016), sg * (zo(y) - 0.016)),
        _retroOff,
        paint,
        stops: [(yl, sg * zl, grow * r + 0.012), (yi, sg * zn, ri + 0.012)],
      );
    }
    if (vents) {
      final ya = y1 - _ventBand + 0.012, yb = y1 - 0.02;
      final zm = (zi + zo(ya)) / 2;
      final v = f('grille.vent.${side.name}', onNose: true);
      _vent(v, nose, ya, yb, sg * (zi + 0.022), sg * (zm - 0.008), _retroOff);
      _vent(
        v,
        nose,
        ya,
        yb,
        sg * (zm + 0.008),
        sg * (zo(ya) - 0.022),
        _retroOff,
      );
    }
    // What covers it.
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
          [for (final (x, y) in hole.ring(0.95)) fr.at(x, y, 0.008)],
          _none,
          toward: fr.n,
        );
      case LightCovers.eyelids:
        // A peak over the top of the rim.
        final lid = f(
          'eyelid.${side.name}',
          paint: true,
          extra: true,
          onNose: true,
        );
        final out = hole.ring(1.07), under = hole.ring(1.015);
        for (var i = 0; i < out.length; i++) {
          final j = (i + 1) % out.length;
          if (out[i].$2 < 0.3 * r || out[j].$2 < 0.3 * r) continue;
          Vector3 o(int n, double z) => fr.at(out[n].$1, out[n].$2, z);
          Vector3 u(int n, double z) => fr.at(under[n].$1, under[n].$2, z);
          const z0 = -0.012, z1 = 0.03;
          final up = (o(i, 0) + o(j, 0)) / 2.0 - fr.at(0, 0);
          lid.face([o(i, z0), o(j, z0), o(j, z1), o(i, z1)], paint, toward: up);
          lid.face(
            [u(i, z0), u(j, z0), u(j, z1), u(i, z1)],
            paint,
            toward: -up,
          );
          lid.face(
            [o(i, z1), o(j, z1), u(j, z1), u(i, z1)],
            paint,
            toward: fr.n,
          );
        }
    }
  }

  // --- The chunky bumper ----------------------------------------------------

  /// [FrontBumper.chunky]'s section on [b]: a deep slab with a flat face
  /// as wide as the bumper at its widest, square at its edges, a flat
  /// top back to the body; moulded in the accent colour, ribbed along
  /// its face. [off]: how far it stands off a body that has its own.
  List<_Sec> _chunky(_Bumper b, double off) {
    const drop = 0.03;
    final y0 = b.y0, y1 = b.y1;
    final flat = b.outMax + off;
    final rib = Mapped(
      (p) => Atlas.accent.at(0.5, 1 - (p.y - (y0 - drop)) / (y1 - y0 + drop)),
    );
    final half = b.halfMax;
    final low = b.stock.first, top = b.stock.last;
    return [
      _Sec(y0 - drop, flat - 0.022, half - 0.02, low.end, rib),
      _Sec(y0 - drop + 0.02, flat, half, low.end, rib),
      _Sec(y1 - 0.014, flat, half, b.at(0.94).end, rib),
      _Sec(y1, flat - 0.012, half, top.end, rib),
      _Sec(y1, math.min(top.out, flat - 0.02), top.half, top.end),
    ];
  }
}
