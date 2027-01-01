// The glasses' own picture: the frame's plastic or metal, and the lenses.
part of 'ps2_paint.dart';

/// How a pair of glasses is painted.
class LowGlassesLook {
  const LowGlassesLook({
    this.metal = false,
    this.shell = false,
    this.halves = false,
    this.clear = false,
    this.lens = 0.85,
    this.fade = 0.35,
    this.studs = false,
    this.spotted = false,
    this.spiral = false,
    this.faded = false,
    this.wireBridge = false,
  });

  /// The frame is wire or metal; patterned like tortoiseshell; its lower
  /// half and arms' tips metal; see-through plastic.
  final bool metal, shell, halves, clear;

  /// How dark the lenses are (0: plain glass, 1: nothing shows through),
  /// and how much lighter they get toward the foot.
  final double lens, fade;

  /// A metal stud at each outer corner.
  final bool studs;

  /// The frame printed as a leopard's coat; joke lenses with a spiral on
  /// them; the frame's second colour coming in from below.
  final bool spotted, spiral, faded;

  /// A metal bridge between plastic rims, held by two studs a side.
  final bool wireBridge;
}

class LowGlassesPaint extends LowPaint {
  const LowGlassesPaint(this.look);
  final LowGlassesLook look;
}

extension _GlassesPaint on _Ps2Painter {
  _Rgb glassAt(_At p) {
    final part = m.wear.at(PartSlot.face)!;
    final look = (part.paint as LowGlassesPaint).look, shape = m.glasses!;
    _Rgb of(String ch) => own(PartSlot.face, ch);
    final name = p.sheet.name;
    final k = f.headH;
    if (name == 'lens') {
      // (Where on the lens it is, straight across and up: -1 to 1.)
      final n = shape.square, x = p.rowP.clamp(-1.0, 1.0);
      final tall = math.pow(1 - math.pow(x.abs(), n), 1 / n).toDouble();
      final y = p.col * tall;
      final edge = math
          .pow(math.pow(x.abs(), n) + math.pow(y.abs(), n), 1 / n)
          .toDouble();
      if (look.spiral) {
        final turn = math.atan2(y, x) / (2 * math.pi);
        final on = (edge * 4.2 - turn + 10) % 1.0 < 0.5;
        if (edge > 0.93) return of(ColorChannel.frame);
        return on ? of(ColorChannel.lens) : of(ColorChannel.frame2);
      }
      final own = of(ColorChannel.lens);
      final light = (
        math.pow(own.$1, 0.45).toDouble(),
        math.pow(own.$2, 0.45).toDouble(),
        math.pow(own.$3, 0.45).toDouble(),
      );
      // Lighter toward the foot, a soft window's shine across the top.
      var c = _mix(own, light, look.fade * rSmooth(0.45, -1, y));
      final band = x * 0.7 + y - 0.35;
      final shine = rBell(band, 0.15) * 0.22 + rBell(band + 0.42, 0.05) * 0.14;
      c = _mix(c, (0.86, 0.93, 1), shine);
      return _mul(c, 1 - 0.2 * rSmooth(0.84, 1, edge));
    }
    var c = of(look.metal ? ColorChannel.frameMetal : ColorChannel.frame);
    var metal = look.metal;
    if (look.shell) {
      final n =
          0.6 * _noise(p.x / k * 34 + 9, p.y / k * 34) +
          0.4 * _noise(p.x / k * 80, p.y / k * 60 + 5);
      c = _mix(c, of(ColorChannel.frame2), rSmooth(0.5, 0.68, n));
    }
    if (look.spotted) {
      final n = _noise(p.x / k * 40 + 9, p.y / k * 44 + p.z / k * 40);
      if (n > 0.58) c = of(ColorChannel.frame2);
    }
    if (look.faded && name == 'rim') {
      final low = rSmooth(0.45, -0.6, math.sin(p.col * math.pi / 180));
      c = _mix(c, of(ColorChannel.frame2), low);
    }
    if (look.halves) {
      final low = name == 'rim'
          ? rSmooth(0.02, -0.1, math.sin(p.col * math.pi / 180))
          : name == 'bridge'
          ? 1.0
          : 0.0;
      c = _mix(c, of(ColorChannel.frameMetal), low);
      metal = low > 0.5;
    }
    if (look.wireBridge && name == 'bridge') {
      c = of(ColorChannel.frameMetal);
      metal = true;
    }
    var l = 0.86;
    switch (name) {
      case 'rim':
        // (Its front bright toward the outer edge, its side in shade.)
        l = p.rowP < 1
            ? _lerpT(0.62, 0.95, p.rowP)
            : _lerpT(1.08, 0.72, p.rowP - 1);
        l += 0.12 * math.sin(p.col * math.pi / 180);
        if (look.studs && p.rowP > 0.9) {
          final d = _Ps2Painter._wrap(p.col - 24);
          final on = 1 - rSmooth(5, 7, d.abs());
          // (On a metal frame the rivets are the frame's own second colour.)
          c = _mix(
            c,
            of(look.metal ? ColorChannel.frame : ColorChannel.frameMetal),
            on,
          );
          l += 0.15 * on;
        }
        if (look.wireBridge && p.rowP > 1) {
          // (On the rim's front by the nose, one over the other.)
          final d = math.min(
            _Ps2Painter._wrap(p.col - 158).abs(),
            _Ps2Painter._wrap(p.col - 178).abs(),
          );
          final on = 1 - rSmooth(3.5, 5.5, d);
          c = _mix(c, of(ColorChannel.frameMetal), on);
          l += 0.15 * on;
        }
      case 'arm':
        final face = p.col;
        l = face < 1
            ? 1.05
            : face < 2
            ? _lerpT(1.0, 0.78, face - 1)
            : 0.55;
        // (A hinge's line, and darker over the ear.)
        l -= 0.3 * rBell(p.rowP - 0.23, 0.012);
      default:
        l = p.col < 1 ? 0.95 : 0.7;
    }
    if (metal) {
      final gleam = 0.5 + 0.5 * math.sin(p.col * math.pi / 26 + p.y / k * 40);
      l = 0.72 * l + 0.5 * gleam * gleam;
      return _mix(_mul(c, l), (1, 1, 1), 0.28 * math.pow(gleam, 4) * 1.0);
    }
    if (shape.up) l -= 0.02;
    return _mul(c, l);
  }

  static double _lerpT(double a, double b, double t) => a + (b - a) * t;
}
