// The picture of a beard that is a piece of its own, and its roots on the
// face: the same strands in the beard's colour, thinning out up the cheek.
part of 'ps2_paint.dart';

/// How a beard's hair lies.
class LowBeardLook {
  const LowBeardLook({
    this.strands = 1,
    this.waves = 0,
    this.sway = 0,
    this.braid = 0,
    this.curls = 0,
  });

  /// How clearly its strands show (0-1), how many waves there are down it
  /// and how far they swing (a share of its width).
  final double strands, waves, sway;

  /// The crossings of the braid it is in (0: loose).
  final int braid;

  /// How tightly it curls: small coils all over in place of strands (0:
  /// it does not; 1: about a centimetre each).
  final double curls;
}

class LowBeardPaint extends LowPaint {
  const LowBeardPaint(this.look);
  final LowBeardLook look;
}

extension _BeardPaint on _Ps2Painter {
  /// The beard's colour: its own, or the hair's until one is chosen.
  _Rgb get beardBrown =>
      _rgb(m.wear.colorOf(m.wear.at(PartSlot.beard)!, ColorChannel.beard));

  // Its roots over the skin [c] of the head at [deg], [h]; [inFace]: how
  // much of the face's own picture (which has them round the mouth) there
  // is here.
  _Rgb beardRoots(
    _Rgb c,
    double deg,
    double h,
    double hx,
    double inFace,
    double l,
  ) {
    final b = m.beard;
    if (b == null) return c;
    final ad = deg.abs();
    final line = rTab(b.line, ad);
    final hairs = _noise(deg * 0.9, h * 34) - 0.5;
    var a =
        rSmooth(line + 0.045, line - 0.012, h + 0.05 * hairs) *
        (b.sides < 90
            ? rSmooth(b.sides, b.sides - 10, ad + 5 * hairs)
            : rSmooth(101, 90, ad + 7 * hairs)) *
        0.92;
    a *= 1 - inFace * rSmooth(0.19, 0.165, hx.abs());
    if (a <= 0) return c;
    return _mix(
      c,
      _mul(
        beardBrown,
        (0.62 + 0.45 * _noise(deg * 2.1, h * 26)) * (0.5 + 0.5 * l),
      ),
      a,
    );
  }

  // Tight curls at [x], [y] (metres), [many] to the metre: small coils
  // packed together, each lit on top, its hairs running round it, dark
  // where it meets the next.
  double _coils(double x, double y, double many) {
    double any(int i, int j, int k) {
      final v = math.sin(i * 127.1 + j * 311.7 + k * 74.7) * 43758.5453;
      return v - v.floorToDouble();
    }

    // (Pushed about, so no rows show.)
    final px = x * many + 0.7 * _noise(x * many * 0.6, y * many * 0.6 + 82);
    final py = y * many + 0.7 * _noise(x * many * 0.6 + 50, y * many * 0.6);
    final cx = px.floor(), cy = py.floor();
    var near = 9.0, next = 9.0, turn = 0.0, up = 0.0, own = 0.0;
    for (var j = cy - 1; j <= cy + 1; j++) {
      for (var i = cx - 1; i <= cx + 1; i++) {
        final dx = px - i - any(i, j, 1);
        final dy = py - j - any(i, j, 2);
        final d = math.sqrt(dx * dx + dy * dy);
        if (d < near) {
          next = near;
          near = d;
          turn = math.atan2(dy, dx);
          up = -dy;
          own = any(i, j, 3);
        } else if (d < next) {
          next = d;
        }
      }
    }
    return 0.5 +
        0.42 * rSmooth(0, 0.4, next - near) +
        0.3 * up +
        0.24 * (own - 0.5) +
        0.13 * math.sin(turn + near * 11 + own * 6);
  }

  Uint8List beardPicture(int size) {
    final n = size * 2;
    final b = m.beard!;
    final part = m.wear.at(PartSlot.beard)!;
    final look = (part.paint as LowBeardPaint).look;
    final base = m.beardSheets.firstWhere((s) => s.name == 'beard');
    final uv = base.uv!, cols = base.cols;
    final last = (base.rows - 1) * cols;
    const pic = BeardAtlas.front, back = BeardAtlas.back;
    const tail = BeardAtlas.tail, tie = BeardAtlas.tie;
    // (Each column ends at its own place down the picture.)
    double endAt(double u) {
      var j = 0;
      while (j + 2 < cols && uv[last + j + 1].$1 < u) {
        j++;
      }
      final (a, va) = uv[last + j];
      final (c, vc) = uv[last + j + 1];
      return va + (vc - va) * ((u - a) / math.max(1e-6, c - a)).clamp(0.0, 1.0);
    }

    final wide = m.beardLong; // (Metres down the picture.)
    final tone = Float32List(n * n), solid = Float32List(n * n);
    final tied = Uint8List(n * n), tips = Float32List(n);
    for (var x = 0; x < n; x++) {
      final u = (x + 0.5) / n, e = endAt(u);
      // How ragged its edges are here: whole locks and single hairs.
      final lock = _noise(u * 46, 61), hair = _noise(u * 170, 62);
      final top =
          (0.0015 + 0.0055 * (0.55 * lock + 0.45 * hair)) / wide * pic.h;
      // (Less off its short sides: they end under the jaw.)
      final tip =
          b.cut *
          e *
          rSmooth(0.55, 0.95, e / pic.h) *
          rSmooth(0.72, 0.4, (2 * u - 1).abs()) *
          (0.65 * _noise(u * 24, 63) + 0.35 * hair);
      // (Its back is whole up its slanting sides, where a cut would show
      // light between the two.)
      tips[x] = e - 0.4 * tip + 0.01;
      for (var y = 0; y < pic.h * n; y++) {
        final v = (y + 0.5) / n, down = (v / e).clamp(0.0, 1.0);
        final long = v / pic.h;
        final turn =
            2 * math.pi * (look.waves * long + 0.8 * _noise(u * 9, 64)) +
            1.2 * _noise(long * 6, u * 5 + 65);
        final on = rSmooth(0.1, 0.35, down);
        final s =
            u +
            look.sway * math.sin(turn) * on +
            0.012 * (_noise(long * 7, u * 6 + 66) - 0.5);
        final broad = _noise(s * 15, 67) - 0.5;
        final mid = _noise(s * 58, 68) - 0.5;
        final fine = _noise(s * 150, 69) - 0.5;
        var t =
            0.9 +
            look.strands * (0.2 * broad + 0.36 * mid + 0.5 * fine) -
            0.16 * rSmooth(0.75, 1, down);
        if (look.waves > 0) t *= 1 + 0.1 * math.cos(turn) * on;
        if (look.curls > 0) {
          t =
              _coils(u * 0.3, long * wide, 110 * look.curls) -
              0.12 * rSmooth(0.75, 1, down);
        }
        final i = y * n + x;
        tone[i] = t;
        // (Beside the ear it ends in strands too.)
        final side = 0.01 + 0.03 * _noise(long * 60, 74);
        solid[i] = v > top && v < e - tip && u > side && u < 1 - side ? 1 : 0;
      }
    }
    // (Its back is its front's, in the dark.)
    for (var y = (back.y * n).floor() - 2; y < n; y++) {
      for (var x = 0; x < (back.x + back.w) * n + 2; x++) {
        final u = ((x + 0.5) / n / back.w).clamp(0.0, 0.999);
        final v = (((y + 0.5) / n - back.y) / back.h).clamp(0.0, 0.999);
        final i = y * n + x;
        final from = (v * pic.h * n).floor() * n + (u * n).floor();
        tone[i] = 0.62 * tone[from];
        // (Fuller than the front there, so nothing shows between them.)
        solid[i] = v * pic.h < tips[(u * n).floor()] ? 1 : 0;
      }
    }
    double frac(double v) => v - v.floorToDouble();
    for (var y = (tail.y * n).floor() - 2; y < n; y++) {
      for (var x = (tail.x * n).floor() - 2; x < n; x++) {
        final px = (x + 0.5) / n, i = y * n + x;
        final band = px > (tail.x + tail.w + tie.x) / 2;
        final r = band ? tie : tail;
        final u = ((px - r.x) / r.w).clamp(0.0, 1.0);
        final v = (((y + 0.5) / n - r.y) / r.h).clamp(0.0, 1.0);
        final edge = (2 * u - 1).abs();
        solid[i] = 1;
        if (band) {
          tied[i] = 1;
          tone[i] =
              (0.75 + 0.4 * rBell(v - 0.4, 0.3)) *
              (1 - 0.25 * edge * edge) *
              (0.92 + 0.16 * _noise(u * 9, v * 14));
          continue;
        }
        final tails = b.tails.isEmpty ? null : b.tails.first;
        final stop = 1 - (tails?.brush ?? 0) * 1.1;
        if (look.braid > 0 && v < stop) {
          final left = u < 0.5;
          final s = v / stop * look.braid + (left ? 0 : 0.5) + 0.55 * edge;
          final q = frac(s);
          tone[i] =
              (0.5 + 0.62 * math.sin(math.pi * q)) *
                  (1 - 0.25 * rSmooth(0.12, 0, (u - 0.5).abs())) +
              0.26 * (_noise(q * 9 + 13.0 * s.floor(), 71) - 0.5);
        } else {
          tone[i] =
              0.84 +
              0.5 * (_noise(u * 9, 72) - 0.5) +
              0.45 * (_noise(u * 26, 73) - 0.5) -
              0.15 * edge;
        }
      }
    }
    // The light on its front, from how it lies.
    final light = Float32List(n * n)..fillRange(0, n * n, 1);
    final at = [for (final c in m.corners) c.at], nor = m.normalsAt(at);
    final t = m.triangles(base, at);
    for (var i = 0; i < t.length; i += 3) {
      final (ax, ay) = uv[t[i]];
      final (bx, by) = uv[t[i + 1]];
      final (cx, cy) = uv[t[i + 2]];
      final d = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy);
      if (d.abs() < 1e-12) continue;
      double of(int c) {
        final v = nor[base.ids[c]];
        final l = math.sqrt(v.$1 * v.$1 + v.$2 * v.$2 + v.$3 * v.$3);
        if (l < 1e-9) return 0.9;
        return 0.92 + 0.2 * v.$2 / l - 0.16 * (v.$1 / l).abs();
      }

      final la = of(t[i]), lb = of(t[i + 1]), lc = of(t[i + 2]);
      final y0 = math.max(0, (math.min(ay, math.min(by, cy)) * n).floor() - 1);
      final y1 = math.min(n, (math.max(ay, math.max(by, cy)) * n).ceil() + 1);
      final x0 = math.max(0, (math.min(ax, math.min(bx, cx)) * n).floor() - 1);
      final x1 = math.min(n, (math.max(ax, math.max(bx, cx)) * n).ceil() + 1);
      for (var y = y0; y < y1; y++) {
        for (var x = x0; x < x1; x++) {
          final u = (x + 0.5) / n, v = (y + 0.5) / n;
          final p = ((by - cy) * (u - cx) + (cx - bx) * (v - cy)) / d;
          final q = ((cy - ay) * (u - cx) + (ax - cx) * (v - cy)) / d;
          if (p < -0.03 || q < -0.03 || p + q > 1.03) continue;
          light[y * n + x] = la * p + lb * q + lc * (1 - p - q);
        }
      }
    }
    final own = beardBrown, bright = _mix(own, (1, 0.95, 0.88), 0.3);
    final band = part.own.containsKey(ColorChannel.beardTie)
        ? this.own(PartSlot.beard, ColorChannel.beardTie)
        : own;
    final out = Uint8List(size * size * 4);
    int byte(double v) => (v * 255).round().clamp(0, 255);
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        var a = 0.0, w = 0.0, r = 0.0, g = 0.0, bl = 0.0;
        for (var k = 0; k < 4; k++) {
          final i = (y * 2 + (k >> 1)) * n + x * 2 + (k & 1);
          final q = math.max(0.12, tone[i]), c0 = tied[i] == 1 ? band : own;
          final c = _mul(
            q <= 1 ? _mul(c0, q) : _mix(c0, bright, math.min(1, (q - 1) * 1.6)),
            light[i],
          );
          final e = solid[i] + 1e-3;
          a += solid[i] / 4;
          w += e;
          r += c.$1 * e;
          g += c.$2 * e;
          bl += c.$3 * e;
        }
        final o = (y * size + x) * 4;
        out[o] = byte(r / w);
        out[o + 1] = byte(g / w);
        out[o + 2] = byte(bl / w);
        out[o + 3] = a >= 0.5 ? 255 : 0;
      }
    }
    return out;
  }
}
