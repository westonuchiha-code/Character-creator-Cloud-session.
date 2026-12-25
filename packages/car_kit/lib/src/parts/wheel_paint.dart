/// The wheels' tiles on the car's page: the polar picture of the tyre's
/// sidewall and the rim's face (`Atlas.wheel`, drawn to match the rim's
/// geometry: spokes where the spokes are), the tread (`Atlas.tread`) and
/// the small swatches (spokes' sides, the barrel, the brake, the
/// calliper). Every surface carries the grain of one of the owner's
/// photo tiles. No lettering, no badges: tyres are plain rubber.
library;

import 'dart:math' as math;

import 'package:skid_kit/skid_kit.dart' show TreadCell;

import '../paint/page.dart';
import '../paint/tiles.dart';
import 'wheels.dart';

/// The tyre's rubber.
const tyreBlack = 0xFF2A2A2E;

const _white = 0xFFFFFFFF, _hole = 0xFF141418;
const _polished = 0xFFD2D6DA, _chrome = 0xFFD8DCE0;
const _gold = 0xFFCDA548, _gunmetal = 0xFF4E5258;

/// A rim colour and whether it is bare metal (it reflects).
typedef _Finish = (int color, bool metal);

/// Paints [w]'s wheel tiles on [page]: the rim in [rim] where it is
/// painted, the calliper in [caliper].
void paintWheels(
  Page page,
  WheelSpec w, {
  required int rim,
  required int caliper,
}) {
  final rubber = grain('rubber'), worn = grain('tread');
  final chrome = grain('chrome'), steel = grain('gunmetal');
  final enamel = grain('plastic');
  final _Finish face = switch (w.finish) {
    RimFinish.chrome => (_chrome, true),
    RimFinish.gold => (_gold, true),
    RimFinish.gunmetal => (_gunmetal, true),
    _ => (rim, false),
  };
  // Deep dishes and mesh rims have their lips polished unless the whole
  // rim is one metal.
  final polishLip =
      w.finish == RimFinish.polishedLip ||
      (w.finish == RimFinish.painted &&
          (w.rim == RimStyle.deepDish || w.rim == RimStyle.mesh));
  final _Finish lip = polishLip ? (_polished, true) : face;

  // A rim surface at (x, y) on the page, (dy: up from the hub): bare
  // metal shows the sky above its middle and the ground below, with a
  // dark band between; paint is gloss with a soft grain.
  int surface(_Finish f, int x, int y, double dy, double r) {
    final (c, metal) = f;
    if (!metal) {
      return shade(enamel.tint(c, x, y, 0.05), 0.95 + 0.08 * dy / r);
    }
    final g = (c == _gunmetal ? steel : chrome).tint(c, x, y, 0.12);
    final t = dy / r;
    if (t > 0.35) return mix(g, _white, 0.22);
    if (t > -0.05) return g;
    if (t > -0.22) return shade(g, 0.55);
    return shade(g, 0.8);
  }

  final r = w.radius, rr = w.rimRadius, rb = w.barrel;
  page.fill(Atlas.wheel, (x, y, u, v) {
    final dx = (u - 0.5) * 2 * r, dy = (0.5 - v) * 2 * r;
    final rho = math.sqrt(dx * dx + dy * dy);
    final ang = math.atan2(dy, dx);
    if (rho > rr) return _tyre(w, rubber, x, y, rho, ang);
    if (rho > rb) {
      // The lip: a bright rolled edge; a deep dish's ring of bolts. (A
      // mesh rim's lip has its own tile.)
      if (w.rim.lattice.$1 > 0) return surface(lip, x, y, dy, r);
      if (rho > rr - 0.004) return mix(surface(lip, x, y, dy, r), _white, 0.3);
      if (w.rim == RimStyle.steelDome) {
        return shade(surface(face, x, y, dy, r), dy > 0 ? 0.5 : 0.66);
      }
      var c = surface(lip, x, y, dy, r);
      if (w.rim == RimStyle.deepDish) {
        const step = 2 * math.pi / 16;
        final near = (ang / step - (ang / step).round()).abs() * step * rho;
        if ((rho - (rr + rb) / 2).abs() < 0.004 && near < 0.004) {
          c = shade(c, 0.5);
        }
      }
      return c;
    }
    return _face(w, face, x, y, dx, dy, rho, ang, surface);
  });

  // The tread.
  page.fill(Atlas.tread, (x, y, u, v) {
    final tx = x - Atlas.tread.x.toInt(), ty = y - Atlas.tread.y.toInt();
    switch (w.tyre) {
      case TyreKind.slick:
        final c = worn.tint(tyreBlack, x, y, 0.06);
        return (ty - 7.5).abs() < 3 ? mix(c, 0xFF55555A, 0.1) : c;
      case TyreKind.offroad:
        // Big blocks, staggered, with deep grooves between.
        final row = ty < 8 ? 0 : 1;
        final block = ((tx + row * 2) ~/ 4).isEven;
        final edge = ty == 0 || ty == 15 || ty == 7 || ty == 8;
        if (!block || edge) return shade(tyreBlack, 0.4);
        return mix(worn.tint(tyreBlack, x, y, 0.2), 0xFF55555A, 0.16);
      case TyreKind.street || TyreKind.whitewall || TyreKind.stretched:
        // Two grooves round the tyre; sipes across its shoulders.
        var c = worn.tint(tyreBlack, x, y, 0.16);
        if (ty == 5 || ty == 10) return shade(tyreBlack, 0.4);
        if ((ty < 3 || ty > 12) && tx % 4 == 0) return shade(tyreBlack, 0.45);
        if (ty > 5 && ty < 10 && (tx + ty) % 8 == 0) c = shade(c, 0.6);
        return mix(c, 0xFF55555A, 0.12);
      default:
        // The newer treads, from their maps (skid_kit): each line one
        // step round, each character one step across; grooves as deep
        // as the street tyre's, sipes cut in, chunky blocks worn
        // lighter.
        final cell = w.tyre.tread.at(tx, ty);
        if (cell == TreadCell.groove) return shade(tyreBlack, 0.4);
        final chunky = w.tyre.chunky;
        var c = worn.tint(tyreBlack, x, y, chunky ? 0.2 : 0.16);
        if (cell == TreadCell.sipe) c = shade(c, 0.6);
        return mix(c, 0xFF55555A, chunky ? 0.16 : 0.12);
    }
  });

  // The swatches.
  final (fc, fm) = face;
  page.swatch(
    Atlas.rimPaint,
    fm ? chrome : enamel,
    shade(fc, fm ? 0.8 : 0.86),
    0.1,
  );
  page.swatch(Atlas.rimDeep, fm ? chrome : enamel, shade(fc, 0.42), 0.1);
  page.swatch(Atlas.hubDark, rubber, 0xFF18181C, 0.08);
  // The lip's metal, a little brighter than the face.
  final (lc, lm) = lip;
  page.fill(Atlas.rimLip, (x, y, u, v) {
    final c = (lm ? chrome : enamel).tint(lc, x, y, lm ? 0.1 : 0.05);
    return mix(c, _white, lm ? 0.12 : 0.04);
  });
  page.fill(Atlas.disc, (x, y, u, v) {
    final tx = x - Atlas.disc.x.toInt(), ty = y - Atlas.disc.y.toInt();
    if (w.brakes == Brakes.drum) {
      // A drum's face: cast iron, ribbed.
      final c = steel.tint(0xFF3E4146, x, y, 0.14);
      return tx % 4 == 0 ? shade(c, 0.6) : c;
    }
    final c = steel.tint(0xFF8A8E94, x, y, 0.16);
    // Machined rings; a big disc's drilled holes.
    if (ty.isEven) return shade(c, 0.88);
    if (w.brakes == Brakes.big && tx % 5 == 2 && ty % 4 == 1) return _hole;
    return c;
  });
  page.fill(Atlas.caliper, (x, y, u, v) {
    final tx = x - Atlas.caliper.x.toInt(), ty = y - Atlas.caliper.y.toInt();
    final c = enamel.tint(caliper, x, y, 0.08);
    // Its bridge's edges darker, a lighter top.
    if (tx < 2 || tx > 13 || ty < 2 || ty > 13) return shade(c, 0.7);
    return ty < 6 ? mix(c, _white, 0.12) : c;
  });
}

/// The tyre's sidewall at [rho] from the hub.
int _tyre(WheelSpec w, Grain rubber, int x, int y, double rho, double ang) {
  final r = w.radius, rr = w.rimRadius;
  final slick = w.tyre == TyreKind.slick;
  var c = rubber.tint(tyreBlack, x, y, slick ? 0.06 : 0.1);
  if (w.tyre.chunky && rho > r - 0.034) {
    // Shoulder blocks running down the sidewall.
    final k = (ang / (2 * math.pi) * 24).floor();
    final deep = rho > r - 0.02;
    return (k + (deep ? 1 : 0)).isEven
        ? mix(c, 0xFF55555A, 0.14)
        : shade(tyreBlack, 0.45);
  }
  if (rho > r - 0.018) c = shade(c, 0.8);
  if (w.tyre == TyreKind.whitewall) {
    final w0 = rr + 0.012, w1 = w0 + 0.45 * (r - 0.016 - rr);
    if (rho > w0 && rho < w1) {
      final white = rubber.tint(0xFFEDEBE2, x, y, 0.05);
      return (rho - w0 < 0.003 || w1 - rho < 0.003) ? shade(white, 0.8) : white;
    }
  } else if (!slick && w.tyre != TyreKind.stretched) {
    // A raised ring on the sidewall.
    final mid = (r - 0.016 + rr) / 2;
    if ((rho - mid).abs() < 0.006) c = mix(c, 0xFF6A6A70, 0.3);
  }
  if (rho < rr + 0.008) c = shade(c, 0.7);
  return c;
}

/// The rim's face inside its lip.
int _face(
  WheelSpec w,
  _Finish face,
  int x,
  int y,
  double dx,
  double dy,
  double rho,
  double ang,
  int Function(_Finish f, int x, int y, double dy, double r) surface,
) {
  final r = w.radius, rb = w.barrel;
  final base = surface(face, x, y, dy, r);
  final (color, _) = face;
  // Four wheel nuts round the middle.
  bool nut(double pitch, double size) {
    for (var k = 0; k < 4; k++) {
      final a = math.pi / 4 + k * math.pi / 2;
      final nx = dx - pitch * math.cos(a), ny = dy - pitch * math.sin(a);
      if (nx * nx + ny * ny < size * size) return true;
    }
    return false;
  }

  switch (w.rim) {
    case RimStyle.steelDome:
      // Pressed steel: a ring of vent holes, a domed cap and its nuts.
      if (rho > 0.062) {
        const holes = 8;
        final hole = 0.062 + (rb - 0.062) * 0.58;
        final step = 2 * math.pi / holes;
        final near = (ang / step - (ang / step).round()).abs() * step * rho;
        if ((rho - hole).abs() < 0.017 && near < 0.02) return _hole;
        var c = shade(base, 0.92 - 0.1 * (dy / r));
        if ((rho - hole).abs() < 0.026 && near < 0.03) c = shade(c, 0.8);
        if (rho > rb - 0.012) c = shade(c, 0.82);
        return c;
      }
      if (rho > 0.052) return shade(color, 0.45);
      if (nut(0.034, 0.008)) return shade(color, 0.4);
      return mix(base, _white, dy > 0.008 ? 0.45 : 0.2);
    case RimStyle.steelCap:
      // A full hubcap: a ring of slots, a ring where the dome starts.
      if (rho > rb - 0.004) return shade(base, 0.7);
      final step = 2 * math.pi / 10;
      final near = (ang / step - (ang / step).round()).abs() * step * rho;
      if (rho > 0.095 && rho < rb - 0.016 && near < 0.009) return _hole;
      if ((rho - 0.07).abs() < 0.003) return shade(base, 0.6);
      if (rho < 0.03) return mix(base, _white, 0.25);
      return rho < 0.07 ? mix(base, _white, 0.12) : base;
    case RimStyle.mesh || RimStyle.fineMesh || RimStyle.wire:
      // The lattice is real spokes (wheels.dart): their metal, plain,
      // round the cap. The holes are the dark back behind them.
      final rc = w.rim.cap;
      if (rho < rc) return _cap(base, color, rho, dx, dy, nut, rc);
      return base;
    case RimStyle.turbine:
      // Curved vanes round a plain cap.
      if (rho < 0.06) return _cap(base, color, rho, dx, dy, nut);
      final k = (ang * 12 / (2 * math.pi) + rho * 14) % 1;
      if (rho > rb - 0.006) return shade(base, 0.7);
      if (k < 0.18) return shade(base, 0.45);
      return shade(base, 0.8 + 0.3 * k);
    default:
      // Open rims: the spokes (drawn where the geometry has them).
      if (rho < centreCap) return _cap(base, color, rho, dx, dy, nut);
      final (wi, wo) = w.rim.spokeWidth;
      final t = ((rho - centreCap) / (rb - centreCap)).clamp(0.0, 1.0);
      final half = (wi + (wo - wi) * t) / 2;
      var best = double.infinity;
      for (final phi in w.rim.spokeAngles) {
        var d = (ang - phi) % (2 * math.pi);
        if (d > math.pi) d -= 2 * math.pi;
        best = math.min(best, (d * rho).abs());
      }
      if (best > half) return shade(base, 0.4);
      // Darker edges and a darker root give each spoke its shape.
      var c = base;
      if (half - best < 0.004) c = shade(c, 0.72);
      if (rho > rb - 0.008) c = shade(c, 0.85);
      if (w.rim.concave > 0) c = shade(c, 0.86 + 0.14 * t);
      return c;
  }
}

/// A centre cap: a plain dome, its wheel nuts showing round it.
int _cap(
  int base,
  int color,
  double rho,
  double dx,
  double dy,
  bool Function(double pitch, double size) nut, [
  double radius = centreCap,
]) {
  final k = radius / centreCap;
  if (rho > radius - 0.004) return shade(base, 0.62);
  if (rho < 0.022 * k) return mix(base, _white, dy > 0 ? 0.35 : 0.15);
  if (nut(0.034 * k, 0.0065)) return shade(color, 0.42);
  return base;
}
