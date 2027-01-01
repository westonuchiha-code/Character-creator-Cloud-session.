// ignore_for_file: library_private_types_in_public_api
part of 'ps2_shape.dart';

// The pieces made from the owner's photos, each shaped round the figure's
// own measurements so either body wears it.

typedef _Row = void Function(
  double y,
  V3 Function(double deg) at, {
  Map<int, double> Function(V3 p)? weight,
  String? mark,
});

typedef _LegRing = void Function(
  double y,
  ({double front, double out, double back, double inn}) r, {
  double shift,
  double? cz,
  double rise,
  Map<int, double>? weight,
});

typedef _ArmRing = void Function(double t, double ease);

extension _Ps2Garments on Ps2Model {
  // The rows over her chest in whatever she wears, under the three her arm
  // leaves the trunk between ([herUpper] is the last of those): at the
  // bare chest's own heights, its own columns ([Ps2Model._bustDeg]).
  // [cloth]: the cloth on her ribs, on [ps2ChestOn] already.
  void _herRows(
    _Row row,
    V3 Function(double) Function(double y) cloth, {
    bool Function(double y)? keep,
  }) {
    final pit = f.shoulderY + top.armRoot(this)[3];
    for (final (i, d) in _herChest.indexed) {
      final y = f.chestY + d * _size;
      if (keep != null && !keep(y)) continue;
      final at = cloth(y);
      row(y, (deg) {
        final p = at(Ps2Model._bustDeg(deg));
        // (Under the arm its first rows keep under the armhole's edge.)
        final a = deg > 180 ? 360 - deg : deg.abs();
        final under = rSmooth(50, 67, a) * rSmooth(130, 113, a);
        final over = math.max(0.0, y - (pit - 0.007 * (i + 1) * _size));
        return (p.$1, p.$2 - over * under, p.$3);
      });
    }
  }

  static const _herChest = [
    0.069, 0.049, 0.031, 0.01, -0.012, -0.03, -0.044, //
  ];

  /// The last row over her chest: where nothing of it has begun.
  double get herUpper => f.shoulderY - 0.052 * _size;

  // How wide and how deep her ribs and waist are at [y], as her bare trunk
  // has them (`_waistRound`; the hips are the trousers').
  ({double w, double zf, double zb, double zm, double sq}) _herBody(double y) {
    final b = _body(math.max(y, f.crotchY)), up = y - f.hipsY;
    final k = rSmooth(0.022, 0.045, up) * rSmooth(0.185, 0.15, up);
    if (k == 0) return b;
    return (
      w: b.w * _lerp(1, rTab(Ps2Model._hipIn, up), k),
      zf: b.zf + 0.007 * k * rBell(up - 0.045, 0.07),
      zb: b.zb,
      zm: b.zm,
      sq: b.sq,
    );
  }

  // ------------------------------------------------ the hoodie

  void _hoodieTrunk(
    _Row row,
    V3 Function(double) Function(double, double) lower,
  ) {
    final nk = f.neckY, sh = f.shoulderY, ch = f.chestY;
    final sp = f.spineY, hp = f.hipsY;
    double front(double deg) => math.cos(deg * math.pi / 180);
    final wBox = math.max(_body(hp).w, _body(ch + 0.05).w);
    final zfBox = _body(ch).zf, zbBox = _body(ch).zb;
    final her = f.female;
    V3 Function(double) cloth(double y, double ease, {double box = 0.3}) {
      final b = her ? _herBody(y) : _body(y);
      // (From the side the cloth hangs off the chest, falls in under it
      // and bags out over its band; without, a board from the collar to
      // the hem.)
      final full = 0.013 * rBell(y - ch - 0.004, 0.062);
      final fall =
          0.008 * rBell(y - hoodieHem - 0.08, 0.058) -
          0.006 * rBell(y - sp - 0.005, 0.062);
      return (deg) {
        final p = Ps2Model._ring(
          deg,
          y,
          _lerp(b.w, wBox, box) + ease,
          _lerp(b.zf, math.max(b.zf, zfBox), box * 0.7) + ease,
          _lerp(b.zb, math.min(b.zb, zbBox), box * 0.7) - ease * 0.9,
          b.zm,
          2.7,
        );
        final ahead = rSmooth(0, 0.09, p.$3);
        if (her) {
          final q = (p.$1, p.$2, p.$3 + ahead * fall);
          return ps2ChestOn(q, f, drape: top.drape);
        }
        // (each side of the chest its own, a little flatter between)
        final chest = 0.7 + 0.55 * rBell(p.$1.abs() - 0.085, 0.07);
        return (p.$1, p.$2, p.$3 + ahead * (full * chest + fall));
      };
    }

    // The hood, lying on the back: a lump under the collar.
    V3 hood(V3 p, double deg, double deep, [double wide = 62]) {
      var d = deg;
      if (d < 0) d += 360;
      return (p.$1, p.$2, p.$3 - deep * rBell(d - 180, wide));
    }

    final k = f.headH;
    final nw = f.neck.$1 * k, nd = f.neck.$3 * k, nz = f.neck.$5 * k;
    // The collar: the hood's rim round the neck, standing off it,
    // lower in front.
    row(
      nk + 0.03,
      (deg) => Ps2Model._ring(
        deg,
        nk + 0.034 - 0.045 * rSmooth(0.2, 1, front(deg)),
        nw + 0.013,
        nz + nd + 0.012,
        nz - nd - 0.014,
        nz,
        2,
      ),
      weight: (_) => {FJ.chest: 1},
    );
    row(
      nk + 0.035,
      (deg) => hood(
        Ps2Model._ring(
          deg,
          nk + 0.042 - 0.05 * rSmooth(0.2, 1, front(deg)),
          nw + 0.034,
          nz + nd + 0.034,
          nz - nd - 0.04,
          nz,
          2.1,
        ),
        deg,
        0.012,
      ),
      weight: (_) => {FJ.chest: 1},
    );
    row(
      nk - 0.012,
      (deg) => hood(
        Ps2Model._ring(
          deg,
          nk - 0.008 - 0.03 * rSmooth(0.2, 1, front(deg)),
          nw + 0.046,
          _body(nk - 0.03).zf + 0.006,
          _body(nk - 0.03).zb - 0.02,
          nz,
          2.2,
        ),
        deg,
        0.052,
      ),
      weight: (_) => {FJ.chest: 1},
    );
    // (The three rows an arm leaves the trunk between.)
    row(sh + 0.02, (deg) {
      // (The shoulders slope away from the neck.)
      final p = hood(cloth(sh + 0.02, 0.008, box: 0)(deg), deg, 0.07, 44);
      return (
        p.$1,
        p.$2 -
            0.016 * rSmooth(0.07, 0.17, p.$1.abs()) -
            0.036 * rSmooth(0.2, 1, front(deg)),
        p.$3,
      );
    }, mark: 'arm');
    row(sh - 0.028, (deg) {
      final p = hood(cloth(sh - 0.028, 0.014, box: 0.1)(deg), deg, 0.08, 44);
      return (p.$1, p.$2 - 0.016 * rSmooth(0.2, 1, front(deg)), p.$3);
    });
    if (her) {
      final lie = [
        (ch + sp) / 2, 0.0, ch - 0.01, 0.02, sh - 0.082, 0.062, sh, 0.075, //
      ];
      V3 Function(double) on(double y) {
        final k = ((y - ch + 0.01) / 0.068).clamp(0.0, 1.0);
        final at = cloth(y, 0.026 - 0.004 * k, box: 0.3 - 0.1 * k);
        return (deg) => hood(at(deg), deg, math.max(0, rTab(lie, y)), 50);
      }

      row(herUpper, on(herUpper));
      _herRows(row, on);
    } else {
      row(
        sh - 0.082,
        (deg) => hood(cloth(sh - 0.082, 0.022, box: 0.2)(deg), deg, 0.062, 50),
      );
      row(ch - 0.01, (deg) => hood(cloth(ch - 0.01, 0.026)(deg), deg, 0.02));
    }
    row((ch + sp) / 2, cloth((ch + sp) / 2, 0.026));
    row(sp, cloth(sp, 0.024));
    // (It blouses over its ribbed band.)
    final hem = hoodieHem;
    row(hem + 0.115, cloth(hem + 0.115, 0.03));
    row(
      hem + 0.055,
      (deg) => _seat(cloth(hem + 0.055, 0.03)(Ps2Model._seatDeg(deg)), 1.1),
      weight: (_) => {FJ.hips: 1},
      mark: 'band',
    );
    row(
      hem,
      (deg) => _seat(cloth(hem, 0.022)(Ps2Model._seatDeg(deg)), 1.12),
      weight: (_) => {FJ.hips: 1},
      mark: 'hem',
    );
    // The band's under side, in to the jeans.
    row(
      hem + 0.012,
      lower(hem + 0.012, 0.016),
      weight: (_) => {FJ.hips: 1},
      mark: 'under',
    );
    for (final (y, ease) in [(hem - 0.045, 0.02), (_crotchY, 0.024)]) {
      row(y, lower(y, ease), weight: (p) => _hipWeight(p.$2, p.$1));
    }
  }

  void _hoodieSleeves(_ArmRing ring, void Function() hem) {
    // (The sleeve hangs close to the upper arm, breaks at the elbow,
    // fills again over the fore arm and bunches above the cuff.)
    ring(0.34, 0.009);
    ring(0.55, 0.005);
    ring(0.85, 0.003);
    ring(1.0, 0.004);
    ring(1.18, 0.008);
    ring(1.5, 0.007);
    ring(1.77, 0.018);
    ring(1.9, 0.0075);
    ring(2.0, 0.006);
    // (Turned in against the skin: no gap to see into, bent or not.)
    ring(1.985, -0.004);
  }

  // ------------------------------------------------ the crop tank

  // ([tank]: false, the trunk as it is with no top on.)
  void _tankTrunk(
    _Row row,
    V3 Function(double) Function(double, double) lower, {
    bool tank = true,
  }) {
    final nk = f.neckY, sh = f.shoulderY, ch = f.chestY;
    // The crop tank: the skin itself, a little off it, its hem
    // standing off; a bare waist; low jeans.
    // (Her neck is slim and runs out into the shoulders in a slope: as
    // wide as measured at so few corners it was a stump on a shelf.)
    V3 slope(V3 p, double wide) => (p.$1 * wide, p.$2, p.$3);
    row(
      nk + 0.02,
      (deg) => slope(_skin(deg, nk + 0.02, 0), 0.86),
      weight: (_) => {FJ.chest: 1},
    );
    row(
      nk - 0.006,
      (deg) => slope(_skin(deg, nk - 0.006, 0), 0.8),
      weight: (_) => {FJ.chest: 1},
    );
    // (Her chest is one form of its own on the ribs, `ps2ChestOn`: the
    // rows here are the ribs alone, flat from the collar bones down to
    // where it begins.)
    final own = !f.female;
    // (The three rows an arm leaves the trunk between.)
    row(
      sh + 0.014,
      (deg) => _skin(deg, sh + 0.014, tank ? 0.002 : 0, breasts: own),
      mark: 'arm',
    );
    row(
      sh - 0.018,
      (deg) => _skin(deg, sh - 0.018, tank ? 0.004 : 0, breasts: own),
    );
    row(sh - 0.052, (deg) {
      final p = _skin(deg, sh - 0.052, tank ? 0.005 : 0, breasts: own);
      return own ? p : ps2ChestOn(p, f, drape: top.drape);
    });
    // (The cloth over the chest: smoother than the skin under it.)
    V3 Function(double) over(double y, double off) => (deg) {
      var p = (0.0, 0.0, 0.0);
      for (final d in const [-0.024, -0.012, 0.0, 0.012, 0.024]) {
        p = _add(
          p,
          _mul(_skin(deg, y + d, tank ? off : 0.001, breasts: own), 0.2),
        );
      }
      if (!tank || f.female) return p;
      // (Round in front, not a point at its one fullest row.)
      final by =
          rBell(y - ch + 0.012, 0.018) * 0.007 -
          rBell(y - ch - 0.022, 0.014) * 0.003;
      final at = rBell(p.$1.abs() - 0.07, 0.05);
      return (p.$1, p.$2, p.$3 > 0 ? p.$3 + by * at : p.$3);
    };
    if (!tank && f.female) {
      // Her chest with no top on: two round forms, a valley between them
      // and a fold under each, two columns to each one's crown.
      for (final d in const [
        0.026, 0.006, -0.012, -0.03, -0.047, -0.062, -0.074, -0.086, //
      ]) {
        final y = ch + (d + ps2BustLift) * _size;
        row(y, (deg) => ps2ChestOn(over(y, 0)(Ps2Model._bustDeg(deg)), f));
      }
    } else if (f.female) {
      // The same chest under the tank's thin cloth.
      _herRows(row, (y) {
        final at = over(y, rTab([-0.043, 0.01, 0.069, 0.005], y - ch));
        return (deg) => ps2ChestOn(at(deg), f, drape: top.drape);
      });
    } else {
      row(ch + 0.052, over(ch + 0.052, 0.005));
      row(ch + 0.022, over(ch + 0.022, 0.007));
      row(ch - 0.01, over(ch - 0.01, 0.009));
      row(ch - 0.04, over(ch - 0.04, 0.014));
    }
    if (tank) {
      row(ch - 0.072, (deg) => _skin(deg, ch - 0.072, 0.013), mark: 'hem');
      row(ch - 0.064, (deg) => _skin(deg, ch - 0.064, 0), mark: 'under');
    } else {
      row(ch - 0.072, (deg) => _skin(deg, ch - 0.072, 0));
    }
    _bareWaist(row);
  }

  // (The hip bones round the waist out into the hips, not a cone, and
  // she is widest at the top of her thighs, not at her belt.)
  // (Her belly is a little round, not hollow under the ribs.)
  V3 _waistRound(V3 p) => (
    p.$1 * rTab(Ps2Model._hipIn, p.$2 - f.hipsY),
    p.$2,
    p.$3 +
        (p.$3 > 0
            ? 0.007 * rBell(p.$2 - f.hipsY - 0.045, 0.07) * rBell(p.$1, 0.09)
            : 0),
  );

  // The waist with nothing over it, and the trousers from their belt down
  // ([from]: only what is lower than this; [off]: how far their top stands
  // off the hip).
  void _bareWaist(
    _Row row, {
    double from = double.infinity,
    double off = 0.01,
  }) {
    final hp = f.hipsY, sp = f.spineY, cr = f.crotchY;
    // (High-waisted trousers come up over it, the rows above them closer.)
    final rise = bottom.rise, belt = hp - 0.004 + rise;
    const cloth = LowBottomCut.cloth;
    if (bottom.close) off = cloth;
    double lift(double y) =>
        belt + (y - hp + 0.004) * (sp + 0.052 - belt) / (sp + 0.056 - hp);
    for (final y in [
      sp + 0.052,
      sp + 0.01,
      sp - 0.022,
      (sp + hp) / 2 - 0.005,
      hp + 0.022,
    ].map((y) => rise == 0 || bottom.close ? y : lift(y))) {
      if (y > from - 0.012) continue;
      // (On the body they stay the body's own rows, those under the belt
      // the trousers'.)
      if (bottom.close && y < belt + 0.012) continue;
      row(y, (deg) => _waistRound(_seat(_skin(deg, y, 0))));
    }
    if (belt < from - 0.001) {
      row(
        belt,
        (deg) => _waistRound(_seat(_skin(Ps2Model._seatDeg(deg), belt, 0))),
        mark: 'waist',
      );
    }
    // (The jeans' top stands a little off the hip.)
    row(
      belt - 0.008,
      (deg) => _waistRound(
        _seat(
          _skin(Ps2Model._seatDeg(deg), belt - 0.008, bottom.bare ? 0 : off),
        ),
      ),
      weight: rise == 0 ? (_) => {FJ.hips: 1} : null,
      mark: 'jeans',
    );
    for (final y in [
      if (bottom.close) ...[
        for (final y in [(sp + hp) / 2 - 0.005, hp + 0.022, hp - 0.012])
          if (y < belt - 0.02) y,
      ] else if (rise > 0)
        hp - 0.004 + rise * 0.3,
    ]) {
      row(
        y,
        (deg) => _waistRound(
          _seat(_skin(Ps2Model._seatDeg(deg), y, bottom.close ? cloth : 0.009)),
        ),
      );
    }
    // (Towards the thighs the hips fill out at their corners, front and
    // back, to where the two thighs are: an oval there is thinner than
    // the legs under it and leaves a step in the outline.)
    V3 thigh(V3 p, double ahead, double behind) {
      final a = math.atan2(p.$1.abs(), p.$3) * 180 / math.pi;
      final k = 1 + ahead * rBell(a - 47, 22) + behind * rBell(a - 143, 18);
      return (p.$1 * k, p.$2, p.$3 * k);
    }

    for (final (y, ahead, behind) in [
      (hp - 0.043, 0.0, 0.0),
      (hp - 0.073, 0.015, 0.0),
      (hp - 0.099, 0.045, 0.012),
    ]) {
      row(
        y,
        (deg) => thigh(
          _waistRound(
            _seat(
              _skin(
                Ps2Model._seatDeg(deg),
                y,
                bottom.bare
                    ? 0.001
                    : bottom.close
                    ? 0.001 + cloth
                    : loose
                    ? _lerp(0.012, 0.024, (hp - 0.03 - y) / 0.08)
                    : 0.008,
              ),
            ),
          ),
          ahead,
          behind,
        ),
        weight: (p) => _hipWeight(p.$2, p.$1),
      );
    }
    final skin = bottom.bare
        ? 0.004
        : bottom.close
        ? 0.004 - cloth
        : 0.0;
    final b = _body(cr);
    final wide = loose && !bottom.close;
    row(
      _crotchY,
      (deg) => thigh(
        _waistRound(
          _seat(
            Ps2Model._ring(
              Ps2Model._seatDeg(deg),
              _crotchY,
              b.w + (wide ? 0.024 : 0.006) - skin,
              b.zf + (wide ? 0.022 : 0.004) - skin,
              b.zb - (wide ? 0.024 : 0.011) + skin,
              b.zm,
              2.5,
            ),
          ),
        ),
        0.082,
        0.025,
      ),
      weight: (p) => _hipWeight(p.$2, p.$1),
    );
  }

  void _bareArms(_ArmRing ring, void Function() hem) {
    // (Slim: under the figure's own arm.)
    // (The shoulder's cap, in under it, the elbow narrow and the fore
    // arm full below it, down to a slim wrist: a straight taper is a
    // tube.)
    ring(0.34, -0.0005);
    ring(0.6, -0.004);
    ring(0.86, -0.0045);
    ring(1.0, -0.0035);
    ring(1.15, 0.001);
    ring(1.32, 0.0005);
    ring(1.6, -0.0025);
    ring(1.8, -0.002);
  }

  // ------------------------------------------------ the first jeans

  // The leg in its jeans at [y], [ease] off it.
  ({double front, double out, double back, double inn}) _slim(
    double y,
    double ease, [
    double flare = 0,
  ]) {
    final kn = f.kneeY, yc = _crotchY, s = _size;
    final b = _legBody(y);
    // (A leg has a shape through its jeans: the thigh full in front, the
    // knee narrow with the cloth in behind it, the calf standing out
    // behind below it. One width all the way down is a column.)
    final k = s * (f.female ? 1.0 : 0.8);
    final front = 0.009 * k * rBell(y - (yc + kn) / 2 - 0.03 * s, 0.13 * s);
    final behind =
        0.013 * k * rBell(y - kn + 0.135 * s, 0.085 * s) -
        0.010 * k * rBell(y - kn - 0.01 * s, 0.07 * s);
    final side = -0.007 * k * rBell(y - kn, 0.1 * s);
    return (
      front: b.front + ease + front + flare * 0.058 * s,
      out:
          b.out +
          ease +
          side +
          flare * 0.04 * s -
          (f.female ? 0.006 * rSmooth(f.kneeY, _crotchY, y) : 0),
      // (The thigh is full right under the seat.)
      back:
          b.back +
          ease +
          behind +
          flare * 0.042 * s +
          (f.female ? 0.014 : 0.009) * s * rBell(y - yc + 0.05 * s, 0.1 * s),
      inn: b.inn + ease + side * 0.7 + flare * 0.03 * s,
    );
  }

  // The bare legs.
  void _skinLegs(_LegRing ring) {
    final kn = f.kneeY, s = _size, top = _crotchY - 0.05 * s;
    for (final y in [
      top,
      top - 0.07 * s,
      (top + kn) / 2,
      kn + 0.055,
      kn,
      kn - 0.055,
      kn - 0.14 * s,
      kn - 0.24 * s,
      0.14 * s,
      0.05 * s,
    ]) {
      ring(y, _skinLeg(y));
    }
  }

  // How much of the leg's own shape trousers on the body have at [y]: all
  // of it at the hips, none from the knee down (slim) or a hand under the
  // crotch (loose). [end]: where shorts stand open.
  double _onLeg(double y, [double end = 0]) {
    final kn = f.kneeY, s = _size, yc = _crotchY;
    if (loose) return rSmooth(yc - 0.16 * s, yc - 0.01 * s, y);
    final from = math.max(kn - 0.16 * s, end);
    return rSmooth(from, math.min(from + 0.19 * s, yc), y);
  }

  // [r] as trousers on the body are at [y] ([_onLeg]).
  ({double front, double out, double back, double inn}) _hug(
    double y,
    ({double front, double out, double back, double inn}) r, [
    double end = 0,
  ]) {
    final k = _onLeg(y, end), b = _skinLeg(y);
    const e = LowBottomCut.cloth;
    return (
      front: _lerp(r.front, b.front + e, k),
      out: _lerp(r.out, b.out + e, k),
      back: _lerp(r.back, b.back + e, k),
      inn: _lerp(r.inn, b.inn + e, k),
    );
  }

  _LegRing _fromHips(_LegRing ring) =>
      (y, r, {shift = 0, weight, cz, rise = 0}) =>
          ring(y, _hug(y, r), shift: shift, weight: weight, cz: cz, rise: rise);

  // The bare leg at [y].
  ({double front, double out, double back, double inn}) _skinLeg(double y) {
    final kn = f.kneeY, s = _size;
    final b = _legBody(math.max(y, 0.085 * s)), a = _slim(math.max(y, kn), 0);
    final k = rSmooth(kn + 0.04, kn + 0.18 * s, y);
    return (
      front: _lerp(b.front, a.front, k),
      out: _lerp(b.out, a.out, k),
      back: _lerp(b.back, a.back, k),
      inn: _lerp(b.inn, a.inn, k),
    );
  }

  void _relaxedLegs(_LegRing ring) {
    final kn = f.kneeY, yc = _crotchY, s = _size;
    // Relaxed and straight: it follows the leg, a little loose, and
    // stacks a little on the shoe.
    final top = yc - 0.06;
    ring(top, _slim(top, 0.016));
    ring((top + kn) / 2 + 0.03, _slim((top + kn) / 2 + 0.03, 0.018));
    // (Above, at and under the knee: three to go round its bend.)
    ring(kn + 0.055, _slim(kn + 0.055, 0.022));
    ring(kn, _slim(kn, 0.0245));
    ring(kn - 0.055, _slim(kn - 0.055, 0.0265));
    ring(kn - 0.15, _slim(kn - 0.15, 0.028, 0.1));
    ring(0.2 * s, _slim(0.2 * s, 0.03, 0.3));
    ring(0.125 * s, _slim(0.125 * s, 0.03, 0.46));
    ring(0.08 * s, _slim(0.1 * s, 0.026, 0.4), cz: 0.006, rise: 0.042 * s);
    ring(0.03 * s, _slim(0.08 * s, 0.03, 0.56), cz: 0.012, rise: 0.074 * s);
    ring(0.045 * s, _slim(0.08 * s, 0.004, 0.2), cz: 0.004, rise: 0.07 * s);
  }

  void _flaredLegs(_LegRing ring) {
    final kn = f.kneeY, yc = _crotchY, s = _size;
    // Slim to the knee, flared from it to the ground.
    // (The bare leg's own rows.)
    for (final y in [yc - 0.05 * s, yc - 0.12 * s, (yc - 0.05 * s + kn) / 2]) {
      ring(y, _slim(y, 0.007));
    }
    // (Above, at and under the knee: three to go round its bend.)
    ring(kn + 0.055, _slim(kn + 0.055, 0.007));
    ring(kn, _slim(kn, 0.0085));
    ring(kn - 0.055, _slim(kn - 0.055, 0.0095));
    ring(kn - 0.15, _slim(kn - 0.15, 0.012, 0.12));
    ring(0.2 * s, _slim(0.2 * s, 0.012, 0.5));
    ring(0.1 * s, _slim(0.1 * s, 0.012, 0.85), cz: 0.004, rise: 0.014 * s);
    ring(0.022 * s, _slim(0.08 * s, 0.012, 1.12), cz: 0.01, rise: 0.05 * s);
    ring(0.036 * s, _slim(0.08 * s, 0.004, 0.2), cz: 0.004, rise: 0.05 * s);
  }

  void _wristband() {
    // Her wristband: a band of its own round the left arm, just above
    // the wrist's bend (over it, it folded flat).
    final band = <List<int>>[];
    for (final (t, ease) in const [
      (1.63, -0.006),
      (1.635, 0.001),
      (1.735, 0.0025),
      (1.74, -0.005),
    ]) {
      final row = <int>[
        for (var j = 0; j + 1 < Ps2Model.armPsi.length; j++)
          _c(
            _armPoint(t, Ps2Model.armPsi[j], ease + _overSleeve),
            {FJ.lowerArmL: 1},
            arm: 1,
            side: 1,
          ),
      ];
      row.add(row.first);
      band.add(row);
    }
    _sheet(
      'band',
      PAtlas.band,
      band,
      colP: Ps2Model.armPsi,
      rowP: const [1.63, 1.635, 1.735, 1.74],
    );
  }

  // ------------------------------------------------ the layered tee

  // The tee's arm opening: a dropped, loose shoulder.
  List<double> get _teeRoot => f.female
      ? const [-0.012, 0.018, 0.0, -0.062, 0.05, 0.048, -0.007]
      : const [-0.012, 0.024, 0.0, -0.078, 0.063, 0.061, -0.007];

  /// The tee's hem and the hem of the long-sleeved shirt under it.
  double get _teeHem => f.crotchY + 0.006;
  double get _underHem => f.crotchY - 0.02;

  void _teeTrunk(_Row row, V3 Function(double) Function(double, double) lower) {
    final nk = f.neckY, sh = f.shoulderY, ch = f.chestY;
    final sp = f.spineY, hp = f.hipsY;
    final k = f.headH, s = _size;
    final nw = f.neck.$1 * k, nd = f.neck.$3 * k, nz = f.neck.$5 * k;
    final wBox = math.max(_body(hp).w, _body(ch + 0.03).w);
    final zfBox = _body(ch).zf, zbBox = _body(ch).zb;
    double front(double deg) => math.cos(deg * math.pi / 180);

    // Jersey: it hangs from the shoulders and the chest, nearly straight
    // to the hem, a little in at the waist.
    final her = f.female;
    V3 Function(double) cloth(double y, double ease, {double box = 0.6}) {
      final b = her ? _herBody(y) : _body(math.max(y, f.crotchY));
      final hang = _lerp(b.zf, math.max(b.zf, zfBox), box);
      final full = 0.009 * rBell(y - ch - 0.002, 0.06);
      final fall = f.female
          ? 0.004 * rBell(y - _teeHem - 0.1, 0.08)
          : 0.004 * rBell(y - _teeHem - 0.08, 0.07);
      return (deg) {
        final p = Ps2Model._ring(
          deg,
          y,
          _lerp(b.w, math.max(b.w, wBox), box) + ease,
          hang + ease * 0.8,
          _lerp(b.zb, math.min(b.zb, zbBox), box * 0.75) - ease * 0.8,
          b.zm,
          2.5,
        );
        final ahead = rSmooth(0, 0.08 * s, p.$3);
        if (her) {
          final q = (p.$1, p.$2, p.$3 + ahead * fall);
          return ps2ChestOn(q, f, drape: top.drape);
        }
        final at = 0.45 + 0.75 * rBell(p.$1.abs() - 0.07 * s, 0.06 * s);
        return (p.$1, p.$2, p.$3 + ahead * (full * at + fall));
      };
    }

    // The crew neck: a narrow ribbed edge, lower in front.
    double dip(double deg) => 0.036 * s * rSmooth(0.1, 1, front(deg));
    for (final (dy, out, deep) in [
      (0.008, 0.007, 0.008),
      (0.013, 0.013, 0.015),
      (-0.006, 0.026, 0.026),
    ]) {
      row(
        nk + dy,
        (deg) => Ps2Model._ring(
          deg,
          nk + dy * s - dip(deg),
          nw + out * s,
          nz + nd + deep * s,
          nz - nd - deep * s,
          nz,
          2.1,
        ),
        weight: (_) => {FJ.chest: 1},
      );
    }
    // (The three rows an arm leaves the trunk between.)
    row(sh + 0.018 * s, (deg) {
      final p = cloth(sh + 0.018 * s, 0.006, box: 0)(deg);
      return (
        p.$1,
        p.$2 -
            0.014 * s * rSmooth(0.07 * s, 0.17 * s, p.$1.abs()) -
            0.03 * s * rSmooth(0.2, 1, front(deg)),
        p.$3,
      );
    }, mark: 'arm');
    row(sh - 0.026 * s, (deg) {
      final p = cloth(sh - 0.026 * s, 0.009, box: 0.08)(deg);
      return (p.$1, p.$2 - 0.016 * s * rSmooth(0.2, 1, front(deg)), p.$3);
    });
    if (her) {
      row(herUpper, cloth(herUpper, 0.012, box: 0.16));
      _herRows(row, (y) {
        final k = ((y - ch) / (0.064 * s)).clamp(0.0, 1.0);
        return cloth(y, 0.015 - 0.002 * k, box: 0.4 - 0.2 * k);
      });
    } else {
      row(sh - 0.076 * s, cloth(sh - 0.076 * s, 0.013, box: 0.2));
      row(ch, cloth(ch, 0.015, box: 0.4));
    }
    row((ch + sp) / 2, cloth((ch + sp) / 2, 0.016));
    row(sp, cloth(sp, 0.017));
    // (Below the hips it goes with the thighs, as the cloth lying on them
    // does.)
    V3 Function(double) skirt(double y, double ease) {
      final at = cloth(y, ease, box: 0.7);
      return (deg) => _seat(at(Ps2Model._seatDeg(deg)), 0.6);
    }

    Map<int, double> withLegs(V3 p) => _hipWeight(p.$2, p.$1);
    final hem = _teeHem, low = _underHem;
    row(hp + 0.01, skirt(hp + 0.01, 0.017), weight: (_) => {FJ.hips: 1});
    row((hp + hem) / 2, skirt((hp + hem) / 2, 0.02), weight: withLegs);
    row(hem, skirt(hem, 0.025), weight: withLegs, mark: 'hem');
    // In to the shirt under it, down to its hem, and in to the jeans.
    row(hem + 0.005, skirt(hem + 0.005, 0.015), weight: withLegs, mark: 'in');
    row(low, skirt(low, 0.0165), weight: withLegs, mark: 'low');
    final ease = loose ? 0.0 : -0.005;
    row(
      low + 0.006,
      lower(low + 0.006, 0.008 + ease),
      weight: withLegs,
      mark: 'under',
    );
    row(_crotchY, lower(_crotchY, 0.014 + ease), weight: withLegs);
  }

  // The tee's wide short sleeve to just over the elbow, then the long
  // sleeve of the shirt under it, down to the wrist.
  void _teeSleeves(_ArmRing ring, void Function() hem) {
    ring(0.34, 0.014);
    ring(0.56, 0.017);
    hem();
    ring(0.8, 0.021);
    ring(0.79, 0.005);
    ring(0.9, 0.0035);
    ring(1.0, 0.0045);
    ring(1.14, 0.0065);
    ring(1.46, 0.0055);
    ring(1.74, 0.0095);
    ring(1.9, 0.0055);
    ring(2.0, 0.0055);
    // (Turned in against the skin, as the hoodie's.)
    ring(1.985, -0.004);
  }

  // How far what is on a wrist stands out for the sleeve under it.
  double get _overSleeve => top.overSleeve;

  // ------------------------------------------------ the baggy jeans

  // Wide and straight from the seat to the ground, turned up at the hem,
  // bunched on the shoe.
  void _baggyLegs(_LegRing ring) {
    final kn = f.kneeY, s = _size;
    ({double front, double out, double back, double inn}) wide(
      double y,
      double at, [
      double off = 0,
    ]) {
      final b = _legBody(math.max(y, 0.1 * s));
      double hang(double own, double least) =>
          math.max(own + 0.014, least * s * at) + off;
      return (
        front: hang(b.front, 0.079),
        out: hang(b.out, 0.079),
        back:
            hang(b.back, 0.084) +
            0.008 * s * rBell(y - _crotchY + 0.05 * s, 0.1 * s),
        inn: hang(b.inn, 0.079),
      );
    }

    final top = _crotchY - 0.05 * s;
    ring(top, wide(top, 0.94));
    final mid = (top + kn) / 2 + 0.03 * s;
    ring(mid, wide(mid, 0.98));
    // (Above, at and under the knee: three to go round its bend.)
    ring(kn + 0.055, wide(kn + 0.055, 0.97));
    ring(kn, wide(kn, 0.97));
    ring(kn - 0.055, wide(kn - 0.055, 0.985));
    ring(kn - 0.17 * s, wide(kn - 0.17 * s, 1.01));
    ring(0.2 * s, wide(0.2 * s, 1.03));
    ring(0.135 * s, wide(0.135 * s, 1.09), rise: 0.018 * s, cz: 0.004);
    // The turned-up cuff: it stands off the leg over it.
    ring(0.086 * s, wide(0.086 * s, 1.04), rise: 0.05 * s, cz: 0.006);
    ring(0.09 * s, wide(0.09 * s, 1.05, 0.007), rise: 0.05 * s, cz: 0.008);
    ring(0.03 * s, wide(0.03 * s, 1.08, 0.008), rise: 0.062 * s, cz: 0.01);
    ring(0.045 * s, wide(0.045 * s, 0.6), rise: 0.055 * s, cz: 0.004);
  }

  // ------------------------------------------------ canvas low tops

  void _canvasShoes() {
    final len = f.footLen * 1.13, hw = f.footW * 0.6;
    final hk = f.footLen / 0.264;
    final cx = f.legX + f.stance;
    int c(V3 p) => _c(p, const {FJ.footL: 1.0}, leg: 1, side: 1, foot: true);
    V3 at(double z, double x, double y) => (cx + x, y, z * len + 0.014);
    final grid = <List<int>>[];
    final rowP = <double>[];
    void point(double z, double y) {
      final p = c(at(z, 0, y));
      grid.add([for (var j = 0; j <= 8; j++) p]);
      rowP.add(z);
    }

    point(-0.306, 0.02 * hk);
    // (Along it: where, how wide, how high, how square on top. A flat
    // sole, a low round toe under its rubber cap.)
    for (final (z, wide, high, square) in const [
      (-0.296, 0.5, 0.05, 0.92),
      (-0.255, 0.7, 0.068, 0.92),
      (-0.08, 0.76, 0.082, 0.88),
      (0.1, 0.86, 0.092, 0.8),
      (0.3, 1.0, 0.074, 0.8),
      (0.48, 1.03, 0.054, 0.8),
      (0.6, 0.93, 0.044, 0.82),
      (0.67, 0.72, 0.037, 0.85),
    ]) {
      final w = hw * wide, h = high * hk;
      final row = <int>[
        c(at(z, 0, 0)),
        c(at(z, w * 0.96, 0)),
        c(at(z, w, 0.028 * hk)),
        c(at(z, w * 0.68, math.max(0.03 * hk, h * square))),
        c(at(z, 0, h)),
        c(at(z, -w * 0.68, math.max(0.03 * hk, h * square))),
        c(at(z, -w, 0.028 * hk)),
        c(at(z, -w * 0.96, 0)),
      ];
      row.add(row.first);
      grid.add(row);
      rowP.add(z);
    }
    point(0.69, 0.006 * hk);
    _sheet(
      'shoe',
      PAtlas.shoe,
      grid,
      colP: const [0, 1, 2, 3, 4, 5, 6, 7, 8],
      rowP: rowP,
      both: true,
    );
  }

  // ------------------------------------------------ the wrist

  // A square watch on a link strap and a string of beads, both round the
  // left wrist (over a sleeve, over its cuff).
  void _watch() {
    void round(
      String name,
      PRect rect,
      List<(double, double)> rings, {
      double face = 0,
    }) {
      final grid = <List<int>>[];
      for (final (i, (t, ease)) in rings.indexed) {
        final row = <int>[
          for (var j = 0; j + 1 < Ps2Model.armPsi.length; j++)
            () {
              // (Its case: flat, on the back of the wrist.)
              final psi = Ps2Model.armPsi[j];
              final on =
                  face > 0 &&
                  (psi - 450).abs() < 50 &&
                  i > 0 &&
                  i + 1 < rings.length;
              return _c(
                _armPoint(t, psi, ease + _overSleeve + (on ? face : 0)),
                {FJ.lowerArmL: 1},
                arm: 1,
                side: 1,
              );
            }(),
        ];
        row.add(row.first);
        grid.add(row);
      }
      _sheet(
        name,
        rect,
        grid,
        colP: Ps2Model.armPsi,
        rowP: [for (final (t, _) in rings) t],
      );
    }

    round('watch', PAtlas.watch, const [
      (1.525, -0.005),
      (1.53, 0.0015),
      (1.625, 0.002),
      (1.63, -0.005),
    ], face: 0.0045);
    round('beads', PAtlas.band, const [
      (1.665, -0.004),
      (1.675, 0.004),
      (1.71, 0.004),
      (1.72, -0.004),
    ]);
  }

  // ------------------------------------------------ shaggy hair

  static const _shagCols = 24;

  void _shag() {
    final k = f.headH, s = _size;
    double deg(int j) => -180 + 360 * j / _shagCols;
    // A lock at height [h], [off] metres off the head.
    V3 at(double d, double h, double off, double flick) {
      final a = d.abs();
      final from = math.max(h, 0.5);
      final p = _headAt(d <= -180 ? 180 : d, from, off);
      final fallen = math.max(0.0, 0.5 - h);
      // (Under the skull's fullest it hangs straight at the sides and
      // falls in to the neck behind; the ends flick out.)
      final inn =
          1 -
          fallen * (0.12 + 0.62 * rSmooth(110, 165, a)) +
          flick * rSmooth(50, 90, a);
      final zm = f.headZ - 0.05 * k;
      return (
        d.abs() == 180 ? 0.0 : p.$1 * (1 - 0.1 * fallen + flick * 0.6),
        f.chinY + h * k,
        zm + (p.$3 - zm) * inn,
      );
    }

    Map<int, double> weight(double h) {
      final low = 0.35 * rSmooth(-0.02, -0.3, h);
      return {FJ.head: 1 - low, if (low > 0) FJ.neck: low};
    }

    final grid = <List<int>>[];
    final rowP = <double>[];
    void add(double tag, V3 Function(double d, double end) p) {
      final row = <int>[
        for (var j = 0; j < _shagCols; j++)
          () {
            final v = p(deg(j), _shagEnd(deg(j)));
            return _c(v, weight((v.$2 - f.chinY) / k), head: 1);
          }(),
      ];
      row.add(row.first);
      grid.add(row);
      rowP.add(tag);
    }

    // How full it is: more behind and at the sides, close on the brow.
    double full(double d) =>
        (0.018 + 0.016 * rSmooth(35, 85, d.abs())) * s +
        0.0075 * s * math.sin((d / 15).round() * 2.4 + 0.6);
    const top = 0.9;
    // (Its inner side, back up against the head.)
    add(0, (d, end) {
      final h = end + 0.14;
      return h > 0.2
          ? _headAt(d <= -180 ? 180 : d, h, -0.004)
          : at(d, h, full(d) - 0.03 * s, 0);
    });
    // (Every other lock's tip flicks out.)
    add(1, (d, end) {
      final out = (d / 15).round().isEven ? 0.13 : 0.0;
      return at(d, end, full(d) * 0.6, out * rSmooth(60, 100, d.abs()));
    });
    // (Under a hat a row more: it bends where the edge holds it.)
    final under = hat != null && hat!.band == 0 && !hat!.cups;
    for (final (tag, own) in [
      (2.0, 0.16),
      (3.0, 0.42),
      if (under) (3.5, -1.0),
      (4.0, 0.72),
      (5.0, 1.0),
    ]) {
      add(tag, (d, end) {
        final t = own < 0
            ? ((_held(d) - end) / (top - end)).clamp(0.47, 0.67)
            : own;
        final h = _lerp(end, top, t);
        // (Full over the ears, thinned out to its ends.)
        final thin = 0.013 * s * rSmooth(0.45, 0.1, t);
        return at(d, h, full(d) + 0.012 * s * rBell(t - 0.5, 0.3) - thin, 0);
      });
    }
    // The crown: rounded over.
    for (final (tag, wide, h, z) in const [
      (6.0, 0.9, 1.0, -0.02),
      (7.0, 0.62, 1.07, -0.035),
    ]) {
      final last = grid[rowP.indexOf(5)], zm = f.headZ + z * k;
      final row = <int>[
        for (var j = 0; j < _shagCols; j++)
          () {
            final p = corners[last[j]].at;
            return _c(
              (
                p.$1 * wide,
                f.chinY + (h + 0.012 * math.sin(j * 2.4)) * k,
                zm + (p.$3 - zm) * wide,
              ),
              const {FJ.head: 1},
              head: 1,
            );
          }(),
      ];
      row.add(row.first);
      grid.add(row);
      rowP.add(tag);
    }
    final tip = _c(
      (0, f.chinY + 1.105 * k, f.headZ - 0.05 * k),
      const {FJ.head: 1},
      head: 1,
    );
    grid.add([for (var j = 0; j <= _shagCols; j++) tip]);
    rowP.add(8);
    _sheet(
      'cap',
      PAtlas.cap,
      grid,
      colP: [for (var j = 0; j <= _shagCols; j++) deg(j)],
      rowP: rowP,
    );
  }
}

/// How low each lock ends (shares of the head's height over the chin),
/// by how far round from the front: a fringe swept across the brow, the
/// sides past the jaw, the back on the neck, no two the same length.
double _shagEnd(double deg) {
  final lock = (deg / 15).round();
  const cut = [0.0, 0.1, 0.02, 0.13, -0.02, 0.07, 0.03, 0.12];
  final own = cut[(lock + 12) % 8] - 0.05;
  return rTab(const [
        -180, -0.25, -150, -0.24, -120, -0.17, -95, -0.09, -75, 0.06, //
        -60, 0.27, -45, 0.45, -30, 0.53, -15, 0.58, 0, 0.62, 15, 0.68, //
        30, 0.68, 45, 0.55, 60, 0.3, 75, 0.07, 95, -0.07, 120, -0.17, //
        150, -0.24, 180, -0.25,
      ], deg) +
      own * (deg.abs() > 50 ? 1.15 : 0.55);
}

// ---------------------------------------------------- the cuts
//
// How each piece is made on the figure: what `low_parts.dart`'s parts
// carry. A new garment is a cut here, its paint (`ps2_wear_paint.dart`)
// and its part there; the figure itself knows none of them by name.

/// How a piece is shaped on the low-poly figure.
sealed class LowCut {
  const LowCut();
}

class LowTopCut extends LowCut {
  LowTopCut._(
    this.crotch,
    this.trunk,
    this.sleeves,
    this.armRoot, {
    required this.armEase,
    this.covered = true,
    this.neckFoot = (1, 1),
    this.overSleeve = 0,
    this.coversWrists = false,
    this.drape,
  }) : shape = null,
       longSleeves = covered,
       overHips = covered;

  /// One of `ps2_tops.dart`'s.
  LowTopCut(LowTop cut)
    : shape = cut,
      crotch = ((m) => m._topCrotch(cut)),
      trunk = ((m, row, lower) => m._cutTrunk(row, lower, cut)),
      sleeves = ((m, ring, hem) => m._cutSleeves(ring, hem, cut)),
      armRoot = ((m) => m._topRoot(cut)),
      armEase = cut.sleeve == 0 ? -0.002 : cut.wide * 0.75,
      covered = cut.neck != LowNeck.open,
      longSleeves = cut.long,
      overHips = _Ps2Tops._overHips(cut),
      neckFoot = cut.neck == LowNeck.crew || cut.neck == LowNeck.collar
          ? const (1.06, 1.04)
          : const (1, 1),
      overSleeve = cut.long ? 0.009 : 0,
      coversWrists = cut.sleeve >= 1.9 && cut.wide > 0.0135,
      drape = 0.12 + 0.73 * rSmooth(0.005, 0.024, cut.ease);

  final LowTop? shape;

  /// It as it is worn inside dungarees (`LowTop.inside`).
  late final LowTopCut inside = switch (shape) {
    final LowTop cut when !identical(cut.inside, cut) => LowTopCut(cut.inside),
    _ => this,
  };

  /// It as it is worn under braces: in at the waist, all else as it is.
  late final LowTopCut braced = switch (shape) {
    final LowTop cut when !identical(cut.inside, cut) => LowTopCut(
      cut.tuckedIn(hood: cut.hood),
    ),
    _ => this,
  };

  /// Where the trousers' legs part under it.
  final double Function(Ps2Model m) crotch;

  /// Its rows from the neck down, and the trousers' top below its hem.
  final void Function(
    Ps2Model m,
    _Row row,
    V3 Function(double) Function(double y, double ease) lower,
  )
  trunk;
  final void Function(Ps2Model m, _ArmRing ring, void Function() hem) sleeves;

  /// The edge of the arm's opening, off the shoulder's joint.
  final List<double> Function(Ps2Model m) armRoot;
  final double armEase;

  /// Whether it has a collar the neck comes up out of (else the skin runs
  /// on from the neck), long sleeves over the wrists, and a hem over the
  /// trousers (else their waist is seen).
  final bool covered, longSleeves, overHips;

  /// How wide and deep the neck is where it goes down into the collar.
  final (double, double) neckFoot;

  /// How far a watch stands off the arm to clear its sleeve.
  final double overSleeve;

  /// Whether its sleeves are loose and come down over the wrists: what is
  /// worn there is under them and not seen. (Over a close sleeve, or a
  /// bare wrist, it shows.)
  final bool coversWrists;

  /// How loose it is on her chest (0-1): it bridges the two and falls from
  /// them, not in under them (`ps2ClothBust`). Null: skin.
  final double? drape;

  static final hoodie = LowTopCut._(
    (m) => math.min(m.f.crotchY - 0.025, m.hoodieHem - 0.04),
    (m, row, lower) => m._hoodieTrunk(row, lower),
    (m, ring, hem) => m._hoodieSleeves(ring, hem),
    (m) => const [-0.012, 0.012, 0.006, -0.084, 0.066, 0.064, -0.008],
    armEase: 0.01,
    neckFoot: (1.2, 1.12),
    overSleeve: 0.013,
    coversWrists: true,
    drape: 0.8,
  );
  static final cropTank = LowTopCut._(
    (m) => m.f.crotchY - (m.loose ? 0.026 : 0.014),
    (m, row, lower) => m._tankTrunk(row, lower),
    (m, ring, hem) => m._bareArms(ring, hem),
    (m) => m.f.armRoot,
    armEase: -0.002,
    covered: false,
    drape: 0.12,
  );

  /// No top on.
  static final bare = LowTopCut._(
    (m) => m.f.crotchY - (m.loose ? 0.026 : 0.014),
    (m, row, lower) => m._tankTrunk(row, lower, tank: false),
    (m, ring, hem) => m._bareArms(ring, hem),
    (m) => m.f.armRoot,
    armEase: -0.002,
    covered: false,
  );
  static final layeredTee = LowTopCut._(
    (m) => m.f.crotchY - 0.052,
    (m, row, lower) => m._teeTrunk(row, lower),
    (m, ring, hem) => m._teeSleeves(ring, hem),
    (m) => m._teeRoot,
    armEase: 0.013,
    neckFoot: (1.06, 1.04),
    overSleeve: 0.0085,
    drape: 0.6,
  );
}

class LowBottomCut extends LowCut {
  /// How thick its cloth is.
  static const cloth = 0.003;

  const LowBottomCut._(this.legs, {this.loose = true, this.bare = false})
    : rise = 0,
      bib = false,
      shape = null,
      close = !bare,
      skirt = null;

  /// A skirt (`low_skirt.dart`): a piece of its own over the bare legs.
  /// ([bib]: a dress's, its bodice painted on over the top.)
  LowBottomCut.skirt(LowSkirt this.skirt, {this.bib = false})
    : shape = null,
      close = false,
      rise = 0,
      loose = false,
      bare = true,
      legs = ((m, ring) => m._skinLegs(ring));

  /// A pair of `ps2_trousers.dart`'s: its [shape], and how much higher
  /// than low jeans its waist is ([rise], metres).
  LowBottomCut(
    LowLegs cut, {
    this.loose = true,
    this.rise = 0,
    this.close = true,
    this.bib = false,
  }) : shape = cut,
       skirt = null,
       bare = false,
       legs = ((m, ring) => m._cutLegs(ring, cut));
  final double rise;
  final LowLegs? shape;
  final LowSkirt? skirt;
  final void Function(Ps2Model m, _LegRing ring) legs;
  final bool loose;

  /// Whether it goes on up over the top as a bib on straps
  /// (`ps2_bib_paint.dart`): what hangs loose is then worn inside it.
  final bool bib;

  /// Whether it lies on the body: from the waist to the crotch the body's
  /// own rows, [cloth] off it, so whatever the hips are the trousers are
  /// too. A slim leg stays on the body's to the knee, a [loose] one falls
  /// from the top of the thigh into its own width.
  final bool close;

  /// Nothing on the legs but the skin (and underwear painted on it).
  final bool bare;

  static final skin = LowBottomCut._(
    (m, ring) => m._skinLegs(ring),
    loose: false,
    bare: true,
  );
  static final relaxed = LowBottomCut._(
    (m, ring) => m._relaxedLegs(m._fromHips(ring)),
  );
  static final flared = LowBottomCut._(
    (m, ring) => m._flaredLegs(m._fromHips(ring)),
    loose: false,
  );
  static final baggy = LowBottomCut._(
    (m, ring) => m._baggyLegs(m._fromHips(ring)),
  );
}

class LowShoeCut extends LowCut {
  const LowShoeCut._(this.build) : shape = null;

  /// One of `ps2_shoes.dart`'s.
  LowShoeCut(LowShoe this.shape) : build = ((m) => m._cutShoe(shape));
  final LowShoe? shape;
  final void Function(Ps2Model m) build;

  static final skate = LowShoeCut._((m) => m._sneakers(chunky: true));
  static final sneaker = LowShoeCut._((m) => m._sneakers(chunky: false));
  static final canvas = LowShoeCut._((m) => m._canvasShoes());
}

/// Round the leg, in the shoe (`ps2_shoes.dart`).
class LowSockCut extends LowCut {
  const LowSockCut(this.shape);
  final LowSock shape;
}

class LowHairCut extends LowCut {
  const LowHairCut._(this.build, this.line, {this.ears = true, this.ends})
    : shape = null;

  /// One of `ps2_hair.dart`'s.
  LowHairCut(LowHair this.shape)
    : build = ((m) => m._hair(shape)),
      line = shape.line,
      ears = shape.ears,
      ends = shape.endAt;
  final LowHair? shape;
  final void Function(Ps2Model m) build;

  /// Where it begins on the head, by degrees round from the front.
  final List<double> line;

  /// Whether the ears show.
  final bool ears;

  /// How low its loose locks end, by degrees round (shares of the head's
  /// height over the chin).
  final double Function(double deg)? ends;

  static const _hairline = <double>[
    0, 0.845, 22.5, 0.842, 45, 0.805, 67.5, 0.73, 90, 0.61, //
    112.5, 0.42, 135, 0.22, 180, 0.12,
  ];
  static final beanie = LowHairCut._((m) => m._capHair(beanie: true), const [
    0, 0.665, 45, 0.655, 90, 0.6, 135, 0.45, 180, 0.38, //
  ]);

  /// The bare scalp, the ears showing: bald, or a shaved head's stubble
  /// painted on it.
  static final bald = LowHairCut._((m) => m._scalp(), const [0, 1, 180, 1]);
  static final ponytail = LowHairCut._(
    (m) => m._capHair(beanie: false),
    _hairline,
  );
  static final shag = LowHairCut._(
    (m) => m._shag(),
    _hairline,
    ears: false,
    ends: _shagEnd,
  );
}

/// On the head, over the hair (`ps2_hair.dart`).
class LowHatCut extends LowCut {
  const LowHatCut(this.shape);
  final LowHat shape;
}

/// Before the eyes, or up on the hair (`ps2_glasses.dart`).
class LowGlassesCut extends LowCut {
  const LowGlassesCut(this.shape);
  final LowGlasses shape;
}

class LowWristCut extends LowCut {
  const LowWristCut._(this.build);
  final void Function(Ps2Model m) build;

  static final band = LowWristCut._((m) => m._wristband());
  static final watch = LowWristCut._((m) => m._watch());
}

/// Gloves: painted on the hands in every shape they take, and up over the
/// wrist; no mesh of their own.
class LowGloveCut extends LowCut {
  const LowGloveCut();
}

/// Painted only: a chain lying on the chest.
class LowPaintCut extends LowCut {
  const LowPaintCut();
}
