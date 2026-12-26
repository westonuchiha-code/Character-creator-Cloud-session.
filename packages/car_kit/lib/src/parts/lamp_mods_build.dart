part of 'extras_build.dart';

// Lamps for show: day lights round or under the headlamps, a strip or
// a lamp band across the nose between them, a light bar or louvres
// across the tail between the tail lamps. Each is laid on the body's
// face as it is there, in short lengths, and what lies on a panel that
// opens moves with it.

/// Their lenses on the page: white diodes, red diodes, a fluted band.
const lampShowWhite = Tex(192, 186, 16, 6);
const lampShowRed = Tex(208, 186, 16, 6);
const lampShowBand = Tex(224, 186, 16, 6);

void _fillLampShow(Page page, bool lit) {
  void tile(Tex t, int a, int b, int rim) {
    page.fill(t, (x, y, u, v) {
      final ty = y - t.y.toInt(), tx = x - t.x.toInt();
      if (ty == 0 || ty == 5) return rim;
      return tx % 4 == 3 ? b : a;
    });
  }

  if (lit) {
    tile(lampShowWhite, 0xFFFFFFFF, 0xFFD8ECFF, 0xFFB8D0E8);
    tile(lampShowRed, 0xFFFF4A30, 0xFFFF2010, 0xFFD01810);
    tile(lampShowBand, 0xFFFFF6D0, 0xFFFFE8A0, 0xFFE8C870);
  } else {
    tile(lampShowWhite, 0xFFE6ECF0, 0xFFA4AEB6, 0xFF6C747C);
    tile(lampShowRed, 0xFFB01A18, 0xFF741010, 0xFF4C0C0C);
    tile(lampShowBand, 0xFFD6DACE, 0xFFB4BAB0, 0xFF7C8278);
  }
}

/// The show lamps' lenses on [page].
void paintLampShow(Page page) => _fillLampShow(page, false);

/// The same on the lit page [lit]: glowing.
void litLampShow(Uint32List lit) => _fillLampShow(Page(lit), true);

extension _LampMods on _Extras {
  void lampMods() {
    if (e.dayLights != DayLights.none) _dayLights();
    if (e.noseStrip != NoseStrip.none) _noseStrip();
    if (e.rearBar != RearBar.none) _rearBar();
  }

  /// The body's face seen from its [sign] end, by what each panel moves
  /// with (null: fixed).
  List<(String?, ShellProbe)> _faces(double sign, {bool fitted = false}) {
    final by = <String?, List<CarPiece>>{};
    for (final p in [...shell, ...kit]) {
      (by[p.mover] ??= []).add(p);
    }
    return [
      for (final g in by.entries)
        (g.key, ShellProbe(g.value, 0, sign, glass: false, fitted: fitted)),
    ];
  }

  /// The face at ([y], [z]) of [faces] seen from the [sign] end: where
  /// it is and what it moves with.
  (double, String?)? _faceAt(
    List<(String?, ShellProbe)> faces,
    double sign,
    double y,
    double z,
  ) {
    (double, String?)? best;
    for (final (id, probe) in faces) {
      final x = probe.at(y, z);
      if (x != null && (best == null || x * sign > best.$1 * sign)) {
        best = (x, id);
      }
    }
    return best;
  }

  /// A band across the car's end ([sign]: 1 the nose, -1 the tail) at
  /// height [y], [h] tall, from [z0] to [z1], [proud] of the face, in
  /// lengths that follow it: [back] its body, [lens] its face (null:
  /// none), [slats] ribs across it. Named [name] and [lamp], with what
  /// each length moves with after it.
  void _band(
    double sign,
    double y,
    double h,
    double z0,
    double z1, {
    required String name,
    String? lamp,
    Tex? lens,
    double proud = 0.01,
    int slats = 0,
    String tag = '',
    bool fitted = false,
  }) {
    if (z1 - z0 < 0.06) return;
    final faces = _faces(sign, fitted: fitted);
    final n = ((z1 - z0) / 0.1).ceil().clamp(1, 16);
    final at = <(double, String?)?>[];
    for (var i = 0; i < n; i++) {
      final za = z0 + (z1 - z0) * i / n, zb = z0 + (z1 - z0) * (i + 1) / n;
      (double, String?)? hit;
      for (final z in [za + 0.004, (za + zb) / 2, zb - 0.004]) {
        for (final dy in [-h / 2, 0.0, h / 2]) {
          final q = _faceAt(faces, sign, y + dy, z);
          if (q != null && (hit == null || q.$1 * sign > hit.$1 * sign)) {
            hit = q;
          }
        }
      }
      at.add(hit);
    }
    // (Over a gap in the face, a grille's mouth: carried across from
    // the lengths beside it.)
    for (var i = 0; i < n; i++) {
      if (at[i] != null) continue;
      for (var d = 1; d < n && at[i] == null; d++) {
        for (final j in [i - d, i + d]) {
          if (j >= 0 && j < n && at[j] != null) at[i] = at[j];
        }
      }
    }
    if (at.every((q) => q == null)) return;
    final backs = <String?, Facets>{}, lenses = <String?, Facets>{};
    final ribs = <String?, Facets>{};
    for (var i = 0, j = 0; i < n; i = j + 1) {
      final (x, mover) = at[i]!;
      // (Lengths on one flat face: one piece of it.)
      j = i;
      while (j + 1 < n && at[j + 1]!.$1 == x && at[j + 1]!.$2 == mover) {
        j++;
      }
      final za = z0 + (z1 - z0) * i / n, zb = z0 + (z1 - z0) * (j + 1) / n;
      final xf = x + sign * proud;
      final b = backs[mover] ??= _facets();
      b.box(
        Vector3(math.min(x + sign * flushGap, xf), y - h / 2, za),
        Vector3(math.max(x + sign * flushGap, xf), y + h / 2, zb),
        _black,
        skip: {
          sign > 0 ? '-x' : '+x',
          // (Its ends: only the band's own.)
          if (i > 0 && at[i - 1]!.$1 == x) '-z',
          if (j + 1 < n && at[j + 1]!.$1 == x) '+z',
          if (lens != null && slats == 0) sign > 0 ? '+x' : '-x',
        },
      );
      if (lens != null) {
        final l = lenses[mover] ??= Facets(page: pageTexels.toDouble());
        final xl = xf + sign * 0.0005;
        l.face(
          [
            Vector3(xl, y - h / 2, za),
            Vector3(xl, y - h / 2, zb),
            Vector3(xl, y + h / 2, zb),
            Vector3(xl, y + h / 2, za),
          ],
          Whole(lens),
          toward: Vector3(sign, 0, 0),
          lamp: true,
        );
      }
      for (var s = 0; s < slats; s++) {
        final ys = y - h / 2 + h * (s + 0.5) / slats;
        final t = h / slats * 0.3;
        (ribs[mover] ??= _facets()).face(
          [
            Vector3(xf + sign * 0.002, ys + t, za),
            Vector3(xf + sign * 0.002, ys + t, zb),
            Vector3(xf + sign * 0.016, ys - t, zb),
            Vector3(xf + sign * 0.016, ys - t, za),
          ],
          skin.plain,
          toward: Vector3(sign, 1, 0),
        );
      }
    }
    for (final g in backs.entries) {
      _add(
        g.key == null ? '$name$tag' : '$name$tag.${g.key}',
        g.value,
        mover: g.key,
      );
    }
    for (final g in ribs.entries) {
      _add(
        g.key == null ? '$name.slats$tag' : '$name.slats$tag.${g.key}',
        g.value,
        paint: true,
        mover: g.key,
      );
    }
    for (final g in lenses.entries) {
      if (g.value.isEmpty) continue;
      out.add(
        CarPiece(
          g.key == null ? '$lamp$tag' : '$lamp$tag.${g.key}',
          g.value.build(),
          extra: true,
          mover: g.key,
        ),
      );
    }
  }

  /// [_band] from side to side between [half] and its mirror, either
  /// side of the number plate [plate] where that is in its way.
  void _across(
    double sign,
    double y,
    double h,
    double half,
    String plate, {
    required String name,
    String? lamp,
    Tex? lens,
    double proud = 0.01,
    int slats = 0,
  }) {
    var spans = [(-half, half, '')];
    final p = [...shell, ...kit].where((q) => q.name == plate).firstOrNull;
    if (p != null) {
      final pts = _points(p);
      final y0 = pts.map((q) => q.y).reduce(math.min);
      final y1 = pts.map((q) => q.y).reduce(math.max);
      final z0 = pts.map((q) => q.z).reduce(math.min);
      final z1 = pts.map((q) => q.z).reduce(math.max);
      if (y + h / 2 > y0 - 0.006 && y - h / 2 < y1 + 0.006) {
        spans = [(-half, z0 - 0.012, '.a'), (z1 + 0.012, half, '.b')];
      }
    }
    for (final (a, b, tag) in spans) {
      _band(
        sign,
        y,
        h,
        a,
        b,
        name: name,
        lamp: lamp,
        lens: lens,
        proud: proud,
        slats: slats,
        tag: tag,
      );
    }
  }

  /// The sockets of [kind], right then left (empty: the body has none).
  List<OpeningMount> _sockets(MountKind kind) => [
    for (final side in [CarSide.right, CarSide.left])
      if (m.find(kind, side) case final OpeningMount s) s,
  ];

  // --- Day lights ----------------------------------------------------------------

  void _dayLights() {
    final sockets = _sockets(MountKind.headSocket);
    if (sockets.isEmpty) return;
    final faces = [
      (null as String?, ShellProbe([...shell, ...kit], 0, 1, fitted: true)),
    ];
    for (final s in sockets) {
      final c = s.centre;
      final side = s.side.name;
      if (e.dayLights == DayLights.ledStrips) {
        // A strip of diodes under each headlamp (over it where there is
        // no face under it).
        final w = math.max(0.12, s.width * 0.9);
        for (final dy in [
          -s.height / 2 - 0.034,
          -s.height / 2 - 0.06,
          s.height / 2 + 0.034,
        ]) {
          final before = out.length;
          _band(
            1,
            c.y + dy,
            0.03,
            c.z - w / 2,
            c.z + w / 2,
            name: 'lamp.day.$side',
            lamp: 'light.day.$side',
            lens: lampShowWhite,
            proud: 0.008,
            // (On the bumper or the lamp's surround as fitted.)
            fitted: true,
          );
          if (out.length > before) break;
        }
        continue;
      }
      // A ring of light round the lamp, on its face.
      final r = (math.min(s.width, s.height) * 0.46).clamp(0.05, 0.085);
      const n = 10;
      var x = -double.infinity;
      for (var i = 0; i < n; i++) {
        final a = 2 * math.pi * i / n;
        for (final rr in [r, r - 0.014]) {
          final q = _faceAt(
            faces,
            1,
            c.y + rr * math.sin(a),
            c.z + rr * math.cos(a),
          );
          if (q != null) x = math.max(x, q.$1);
        }
      }
      if (!x.isFinite) continue;
      x += 0.006;
      final ring = Facets(page: pageTexels.toDouble());
      final rim = _facets();
      Vector3 p(double rr, int i, double dx) => Vector3(
        x + dx,
        c.y + rr * math.sin(2 * math.pi * i / n),
        c.z + rr * math.cos(2 * math.pi * i / n),
      );
      for (var i = 0; i < n; i++) {
        ring.face(
          [
            p(r - 0.014, i, 0),
            p(r - 0.014, i + 1, 0),
            p(r, i + 1, 0),
            p(r, i, 0),
          ],
          Whole(lampShowWhite),
          toward: Vector3(1, 0, 0),
          lamp: true,
        );
        // (Its edge, back toward the lamp.)
        final mid = (p(r, i, 0) + p(r, i + 1, 0)) / 2.0;
        rim.face(
          [p(r, i, 0), p(r, i + 1, 0), p(r, i + 1, -0.01), p(r, i, -0.01)],
          _chrome,
          toward: mid - Vector3(x, c.y, c.z),
        );
      }
      _add('lamp.day.$side', rim);
      out.add(CarPiece('light.day.$side', ring.build(), extra: true));
    }
  }

  // --- Across the nose, between the headlamps ------------------------------------

  void _noseStrip() {
    final sockets = _sockets(MountKind.headSocket);
    if (sockets.length < 2) return;
    final s = sockets.first;
    if (e.noseStrip == NoseStrip.redLamps) return _redLamps(s);
    final half = s.centre.z.abs() - s.width / 2 - 0.012;
    final band = e.noseStrip == NoseStrip.lampBand;
    _across(
      1,
      s.centre.y,
      band ? (s.height * 0.8).clamp(0.06, 0.13) : 0.026,
      half,
      'plate.front',
      name: 'lamp.strip',
      lamp: 'light.strip',
      lens: band ? lampShowBand : lampShowWhite,
      proud: band ? 0.014 : 0.01,
    );
  }

  /// Two round red lamps on the nose between the headlamps (their
  /// socket [s] on the right), low in the lamps' band: each a black cup
  /// on the face, a red dome in it, lit as a beacon
  /// (`light.beacon.right.front`, `light.beacon.left.front`, flashed side
  /// to side with the beacons' switch).
  void _redLamps(OpeningMount s) {
    final inner = s.centre.z.abs() - s.width / 2;
    final r = math.min(0.045, math.min(s.height * 0.42, inner * 0.3));
    if (r < 0.02) return;
    final z = math.max(r + 0.03, inner - r - 0.03);
    final y = s.centre.y - s.height / 2 + r + 0.004;
    final faces = _faces(1);
    const n = 10;
    for (final (side, k) in [('right', 1.0), ('left', -1.0)]) {
      // (The face under the whole lamp: its foremost point.)
      (double, String?)? hit;
      for (final dy in [-r, 0.0, r]) {
        for (final dz in [-r, 0.0, r]) {
          final q = _faceAt(faces, 1, y + dy, k * z + dz);
          if (q != null && (hit == null || q.$1 > hit.$1)) hit = q;
        }
      }
      if (hit == null) continue;
      final (x, mover) = hit;
      List<Vector3> ring(double rad, double dx) => [
        for (var i = 0; i < n; i++)
          Vector3(
            x + flushGap + dx,
            y + rad * math.sin(2 * math.pi * i / n),
            k * z + rad * math.cos(2 * math.pi * i / n),
          ),
      ];
      final cup = _facets();
      cup.loft(
        [ring(r + 0.008, 0), ring(r + 0.008, 0.016), ring(r, 0.016)],
        _black,
        open: 'both',
      );
      final lens = Facets(page: pageTexels.toDouble());
      lens.loft(
        [ring(r, 0.012), ring(r * 0.86, 0.028), ring(r * 0.45, 0.036)],
        Fitted(k > 0 ? Atlas.beacon2 : Atlas.beacon, turn: true),
        lamp: true,
        // (Its back is inside the cup: never seen.)
        open: 'first',
      );
      final tag = mover == null ? '' : '.$mover';
      _add('lamp.beacon.$side.front$tag', cup, mover: mover);
      out.add(
        CarPiece(
          'light.beacon.$side.front$tag',
          lens.build(),
          extra: true,
          mover: mover,
        ),
      );
    }
  }

  // --- Across the tail, between the tail lamps -----------------------------------

  void _rearBar() {
    final sockets = _sockets(MountKind.tailSocket);
    if (sockets.length < 2) return;
    final s = sockets.first;
    final half = s.centre.z.abs() - s.width / 2 - 0.012;
    final louvres = e.rearBar == RearBar.louvres;
    _across(
      -1,
      s.centre.y,
      louvres ? (s.height * 0.9).clamp(0.08, 0.2) : 0.036,
      half,
      'plate.rear',
      name: louvres ? 'louvre.tail' : 'lamp.bar',
      lamp: louvres ? null : 'light.bar',
      lens: louvres ? null : lampShowRed,
      proud: louvres ? 0.006 : 0.01,
      slats: louvres ? 4 : 0,
    );
  }
}
