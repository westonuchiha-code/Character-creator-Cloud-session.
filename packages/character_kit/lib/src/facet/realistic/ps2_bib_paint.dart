part of 'ps2_paint.dart';

// Dungarees: the bib and its straps, painted over whatever is worn inside
// them, in the trousers' own cloth.

extension _BibPaint on _Ps2Painter {
  // The top as it is worn: with a bib over it, if the bottoms have one.
  _Rgb _trunkWorn(_At p) {
    final c = topPaint._trunk(this, p);
    final dress = m.dress;
    if (!m.bottom.bib && !dress) return c;
    final cut = m.top.shape;
    final over = dress ? _bodiceOver : _bibOver;
    // (Under a hoodie, or a jacket: seen only where that is open.)
    if (cut == null && m.top.overHips) return c;
    if (cut != null && cut.gap.isNotEmpty) {
      final into = _coatGap(p) - p.x.abs();
      if (p.nz <= 0 || into < 0 || p.row > m.marks['hem']!) return c;
      return over(p, c, 0.05 + 0.3 * rSmooth(0.026 * s, 0, into));
    }
    return over(p, c, 0);
  }

  // A dress's bodice: cut as a tank, down into its skirt's waist, sewn in
  // the second colour, buttons of the third down the front.
  _Rgb _bodiceOver(_At p, _Rgb c, double shade) {
    // (In the dress's colours, not what is on under it.)
    onSkirt = true;
    final out = _bodice(p, c, shade);
    onSkirt = false;
    return out;
  }

  _Rgb _bodice(_At p, _Rgb c, double shade) {
    final look = m.wear.at(PartSlot.bottom)!.paint as LowSkirtPaint;
    final waist =
        f.hipsY - 0.004 + (m.wear.skirt!.cut as LowBottomCut).skirt!.rise * s;
    // (Under a jacket: on down to where the skirt comes out from it.)
    if (p.y < waist - 0.07 * s && !m.overHips) return c;
    // (A ribbon hangs down over it.)
    if (_ribbonOn(p) != null) return c;
    final (d, _) = _strapAt(look.bodice, p);
    if (d < -0.0021) return _mul(c, 1 - 0.3 * rSmooth(0.013, 0, -d));
    final front = p.nz > 0;
    var l = _Ps2Painter.lit(p) + 0.03 - shade, thread = 0.0;
    void row(double off, [double on = 0.85]) =>
        thread = math.max(thread, on * rBell(off, 0.0017));
    // (Soft folds, drawn in to the waist.)
    l += 0.16 * (_fbm(p.x * 11 + (front ? 1 : 6), p.y * 4) - 0.5);
    l +=
        0.09 *
        rSmooth(waist + 0.09 * s, waist, p.y) *
        math.sin(p.col * 0.3 + 4 * _noise(p.col * 0.03, 5));
    if (f.female && front) l += 0.8 * _herChest(p, 0.2);
    l += (shoulderLight(p) + 0.02 - shade - l) * _Ps2Painter.atShoulder(p);
    final sewn = look.sewn.contains(LowSkirtSewn.topstitch);
    if (sewn) row(d - 0.0065);
    l += _Ps2Painter.crease((d - 0.0105).abs(), 0.0024, 0.14);
    // The seam from under each arm, in over the chest, to the waist.
    final up = (p.y - waist) / (f.chestY - waist);
    final side = p.x.abs() - (0.062 + 0.03 * up.clamp(0.0, 1.6)) * s;
    if (d > 0.012) {
      l += _Ps2Painter.crease(side.abs(), 0.0026, 0.18);
      if (sewn) row(side - 0.0055, 0.6);
    }
    l -= 0.16 * rBell(p.y - waist, 0.006);
    final cloth = look.print == LowSkirtCloth.woven
        ? _woven(look.cloth, p, 0.12, l.clamp(0.3, 1.12))
        : _skirtCloth(
            look,
            p,
            _TrouserPaint._across(p) * (p.x < 0 ? -1 : 1),
            5 - p.y,
            0.1,
            l.clamp(0.3, 1.12),
          );
    var on = thread > 0
        ? _mix(cloth, _mul(_second, l.clamp(0.5, 1.05)), thread)
        : cloth;
    if (front && look.sewn.contains(LowSkirtSewn.buttons)) {
      if ((p.x.abs() - 0.016 * s).abs() < 0.0016) on = _mul(on, 0.8);
      final step = 0.062 * s, t = ((p.y - waist) / step) % 1.0 - 0.5;
      if (d > 0.012) on = _stud(on, p.x, t * step, 0.0068);
    }
    on = _onBodice(look, p, on, d, l, waist);
    return _mix(c, on, rSmooth(-0.0021, 0.0021, d));
  }

  _Rgb _bibOver(_At p, _Rgb c, double shade) {
    final look = jeans._look;
    if (look == null) return c;
    final waist = f.hipsY - 0.004 + m.bottom.rise;
    final front = p.nz > 0;
    // (Down to where the trousers' own cloth begins.)
    final from = m.marks['jeans'];
    if (p.y < waist && (from == null || p.row >= from)) return c;
    if (p.row < 2 && m.covered) return c;
    final x = p.x.abs() / s, v = (p.y - _upTo(0)) / s;
    final w0 = (waist - _upTo(0)) / s;
    final top = front ? 0.052 : 0.0;
    // How far in from the waist to its top, and half as wide as it is there:
    // cut away in a curve under the arms.
    final up = ((v - w0) / (top - w0)).clamp(0.0, 1.0);
    final wide = front
        ? 0.088 + 0.075 * math.pow(1 - up, 2.6)
        : 0.036 + 0.125 * math.pow(1 - up, 1.7);
    final body = math.max(x - wide, v - top);
    // The straps: over the shoulder, together behind.
    final at = front
        ? 0.074 + 0.018 * rSmooth(top, 0.15, v)
        : 0.022 + 0.07 * rSmooth(-0.01, 0.15, v);
    final strap = v > top - 0.03 ? (x - at).abs() - 0.0165 : 1.0;
    final d = math.min(body, strap);
    if (d > 0) {
      // (Its shade on what is under it.)
      return _mul(c, 1 - 0.3 * rSmooth(0.013, 0, d));
    }
    final onStrap = strap < 0 && (body > 0 || front);
    final fine = fineOf(look);
    var l = _Ps2Painter.lit(p) + 0.02 - shade, fade = 0.12, thread = 0.0;
    void row(double d, [double on = 0.85]) =>
        thread = math.max(thread, on * rBell(d * s, 0.0019));
    void seam(double d, [double deep = 0.2]) =>
        l += _Ps2Painter.crease(d.abs() * s, 0.0028, deep);
    // (Big soft folds, drawn up from the waist to the buttons.)
    l += 0.15 * (_fbm(p.x * 12 + (front ? 2 : 9), p.y * 5) - 0.5);
    for (final sx in const [1.0, -1.0]) {
      final f0 = _seg(p.x / s, v, sx * 0.07, top - 0.02, sx * 0.03, w0 + 0.03);
      l += _Ps2Painter.crease(f0 * s, 0.016, 0.06);
    }
    if (f.female && front && !onStrap) l += 0.7 * _herChest(p, 0);
    l += (shoulderLight(p) + 0.02 - shade - l) * _Ps2Painter.atShoulder(p);
    _Rgb? metal;
    if (onStrap) {
      l += 0.05 + 0.08 * rBell(strap + 0.003, 0.003);
      row(strap + 0.0065, 0.7);
      fade += 0.12;
      if (front) {
        // The button it hooks on to, and the slide above it.
        final r = math.sqrt(math.pow(x - at, 2) + math.pow(v - top + 0.014, 2));
        if (r < 0.0125) {
          metal = _mul(_third, r < 0.0045 ? 0.62 : 1.12 - 26 * (r - 0.0045));
        }
        final slide = _box(x, v, at, top + 0.024, 0.0165, 0.0095);
        if (slide < 0) {
          metal = slide > -0.0042 ? _mul(_third, 1.02) : null;
          if (slide < -0.0042) l -= 0.2;
        }
        // (Its end, hanging in the loop: the bib's own edge under it.)
        if (v < top - 0.026) seam(v - top + 0.03, 0.3);
      } else {
        // (Sewn on in a cross.)
        seam((v - top - 0.004), 0.16);
      }
    } else {
      // Its hem all round, sewn twice at the top.
      l += 0.07 * rBell(body + 0.003, 0.003);
      row(x - wide + 0.0075, 0.8);
      if (front) {
        seam(v - top + 0.024);
        row(v - top + 0.0055);
        row(v - top + 0.0195);
        // The big pocket: a flap across it, a slanting one on that.
        final pk = _poly(
          const [
            -0.054, 0.018, 0.054, 0.018, 0.054, -0.07, 0.04, -0.084, -0.04, //
            -0.084, -0.054, -0.07,
          ],
          p.x / s,
          v,
        );
        seam(pk, 0.22);
        if (pk > 0) {
          l -= 0.14 * rSmooth(0.01, 0, pk) * (v < 0 ? 1 : 0.5);
        } else {
          l += 0.03;
          fade += 0.1 + 0.16 * rBell(pk + 0.003, 0.004);
          row(pk + 0.0065);
          seam(v - 0.002, 0.16);
          row(v + 0.003);
          final y = v + 0.02 + 0.28 * p.x / s;
          if (p.x / s > -0.04) {
            seam(y, 0.16);
            row(y + 0.005, 0.7);
          }
          final r = math.sqrt(p.x * p.x / (s * s) + math.pow(v - 0.0095, 2));
          if (r < 0.0075) metal = _mul(_third, 1.12 - 45 * r);
        }
      } else {
        seam(x, 0.16);
        row(x - 0.0055, 0.6);
      }
      // (Sewn on to the waistband.)
      l -= 0.14 * rSmooth(0.012, 0, v - w0);
    }
    if (metal != null) return _mul(metal, 1 - shade);
    final lift = l.clamp(0.3, 1.13);
    if (fine) return fineWoven(look, p, fade, lift, thread: thread);
    final on = _woven(look, p, fade, lift);
    final ink = look.stitch ? _second : _mix(_cloth, (1, 0.93, 0.78), 0.6);
    return _mix(on, _mul(ink, lift), thread);
  }
}
