/// A body's texture page from its [Shape]: paint with its shut lines,
/// crease strip, handles and lamp surrounds laid over the car in world
/// space, then the cabin's tiles and the swatches (as the Hot Hatch's:
/// hot_hatch_paint.dart). Every surface carries the grain of one of the
/// owner's photo tiles; nothing here is a badge, a name or lettering.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../design.dart';
import '../paint/finish.dart';
import '../paint/livery.dart';
import '../paint/page.dart';
import '../paint/patterns.dart';
import '../paint/tiles.dart';
import '../parts/kit.dart';
import '../parts/kit_paint.dart';
import '../parts/shell_cuts.dart' show hasHardtop;
import '../mounts.dart' show DoorKind, EnginePlace;
import '../registry.dart';
import 'shell.dart';
import 'shell_build.dart';

const _white = 0xFFFFFFFF, _amber = 0xFFF2A030;
const _hole = 0xFF131317, _chrome = 0xFFC4C8CE;

/// The lines [s]'s liveries follow.
LiveryFrame shellLiveryFrame(Shape s) => LiveryFrame(
  body: s.body,
  frame: shellPaintFrame(s),
  crease: s.crease,
  stripTop: s.crease + 0.036,
  sill: s.sillY,
);

/// Distance from ([px], [py]) to the segment a-b.
double _seg(double px, double py, double ax, double ay, double bx, double by) {
  final dx = bx - ax, dy = by - ay;
  final l = dx * dx + dy * dy;
  final t = l < 1e-12
      ? 0.0
      : (((px - ax) * dx + (py - ay) * dy) / l).clamp(0.0, 1.0);
  final qx = ax + dx * t - px, qy = ay + dy * t - py;
  return math.sqrt(qx * qx + qy * qy);
}

double _outline(double px, double py, List<(double, double)> poly) {
  var best = double.infinity;
  for (var i = 0; i < poly.length; i++) {
    final (ax, ay) = poly[i];
    final (bx, by) = poly[(i + 1) % poly.length];
    best = math.min(best, _seg(px, py, ax, ay, bx, by));
  }
  return best;
}

bool _inside(double px, double py, List<(double, double)> poly) {
  var inside = false;
  for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    final (xi, yi) = poly[i];
    final (xj, yj) = poly[j];
    if ((yi > py) != (yj > py) && px < (xj - xi) * (py - yi) / (yj - yi) + xi) {
      inside = !inside;
    }
  }
  return inside;
}

/// [S]'s page for [d]: ARGB, `pageTexels` square.
// ignore: non_constant_identifier_names
Uint32List paintShell(Shape S, CarDesign d) {
  int col(String id) => CarKit.channel(id)!.valueIn(d) | 0xFF000000;
  final paint = col('paint'), paint2 = col('paint2'), trim = col('trim');
  final interior = col('interior'), accent = col('accent');
  final finish = PaintFinish.of(d), tone = TwoTone.of(d);
  final trimStyle = TrimStyle.of(d);
  final kit = KitSpec.of(d);
  final frontArt = kit.frontArt, rearArt = kit.rearArt;
  final faceF = S.bumperFront.last.$3, faceR = S.bumperRear.last.$3;
  double artV(double h) => (h - S.base) / (S.crease - S.base);
  final faceH = S.crease - S.base;
  final coat = Coat(finish, paint, shift: col('paintShift'));
  final coat2 = tone == TwoTone.mono
      ? coat
      : SecondFinish.of(d).coat(finish, paint2);
  final lf = shellLiveryFrame(S);
  final livery = LiveryPaint(CarKit.liveryOf(d), lf);
  final page = Page();
  final plastic = grain('plastic'), chrome = grain('chrome');
  final rubber = grain('rubber');
  final enamel = grain('enamel');
  final fr = shellPaintFrame(S);
  final l = S.length, w2 = S.w2;
  final bed = S.rear is BedRear ? S.rear as BedRear : null;
  final hatch = S.rear is HatchRear ? S.rear as HatchRear : null;
  final deck = S.rear is DeckRear ? S.rear as DeckRear : null;
  final gullwing = S.doors.any((dr) => dr.kind == DoorKind.gullwing);
  final pdeck = S.rear is PanelDeckRear ? S.rear as PanelDeckRear : null;
  final cabEnd = S.rear is HatchRear ? l : S.rearFootS;
  // A folding top's fabric (the second colour's, when the top wears it).
  // (A top on the roof comes with a hardtop: no fabric, the top is the
  // body's own hard roof: parts/shell_cuts.dart's hardtopOn.)
  final soft = (pdeck?.softTop ?? false) && !hasHardtop(d);
  final vinyl = grain('vinyl');
  final fabric = tone.top ? shade(paint2, 0.8) : 0xFF2B2B31;
  int fabricAt(int x, int y) => vinyl.tint(fabric, x, y, 0.05);
  final d0 = S.doors.first;
  // (Where the top begins on the side: behind the windscreen's pillar.)
  double topFrontS(double h) =>
      d0.s0 +
      (h - S.beltY(d0.s0)) *
          ((d0.topS ?? d0.s0) - d0.s0) /
          (S.frameTopY - S.beltY(d0.s0));

  int line(int c) => shade(c, 0.4);

  final trimBase = switch (trimStyle) {
    TrimStyle.plastic => trim,
    TrimStyle.chrome => _chrome,
    TrimStyle.body => coat.base,
  };
  int trimAt(int x, int y) => switch (trimStyle) {
    TrimStyle.plastic => plastic.tint(trim, x, y, 0.1),
    TrimStyle.chrome => chrome.tint(_chrome, x, y, 0.16),
    TrimStyle.body => coat.at(x, y, 0.6),
  };
  int pillarAt(int x, int y) => trimStyle == TrimStyle.plastic
      ? plastic.tint(trim, x, y, 0.1)
      : plastic.tint(0xFF1C1C20, x, y, 0.1);
  int accentAt(int x, int y) => enamel.tint(accent, x, y, 0.03);

  final splitY = tone == TwoTone.halves ? S.crease : S.split;
  Coat lowAt(double h) => tone.lower && h < splitY ? coat2 : coat;
  final splitLine = tone == TwoTone.sills || tone == TwoTone.roofSills;
  // (A microcar's nose and bumper: one moulding in the first colour.)
  final oneNose = kit.bumperF.oneNose;
  final roofCoat = tone.top ? coat2 : coat;
  // (The bonnet in the second colour; with no bonnet, the nose panel.)
  final bonnetTone = tone == TwoTone.bonnet && S.hasBonnet;
  final nosePanel = tone == TwoTone.bonnet && !S.hasBonnet;

  /// The side's top at [s] (the belt; behind a truck's cab: its bed's
  /// rail).
  double top(double s) => bed != null && s > cabEnd ? bed.railY : S.beltY(s);

  int bodyAt(int x, int y, double s, double h, PanelFace face) {
    final belt = top(s);
    final bumper = h < S.crease && (s < S.wrapF || s > S.wrapR);
    final light = ((h - S.base) / (belt - S.base)).clamp(0.0, 1.0) * 0.9;
    final nose = oneNose && h < S.crease && s < S.wrapF;
    final co =
        livery.coat(face, s, h, face == PanelFace.sideL ? -w2 : w2, x, y) ??
        (nose ? coat : lowAt(h));
    var c = co.at(x, y, light, on: bumper ? plastic : null);
    if (h <= S.crease) {
      final t = (S.crease - h) / (S.crease - S.base);
      c = shade(c, 0.97 - 0.13 * t);
      if (nose) {
        c = microShade(c, artV(h), (fr.y1 - fr.y0) / Atlas.sideR.h / faceH);
      } else if (splitLine && (h - S.split).abs() < 0.009) {
        c = line(c);
      }
    } else if (h < belt) {
      final t = (h - S.crease) / (belt - S.crease);
      if (t > 0.62 && t < 0.86 && co.gloss > 0) {
        c = mix(c, _white, (dither(x, y, 0.5) ? 0.16 : 0.1) * co.gloss);
      }
    }
    return c;
  }

  // The doors' outlines on the side (s, y), the fixed windows.
  final ft = S.frameTopY, gt = S.glassTopY;
  final doorCuts = [
    for (final dr in S.doors)
      [
        (dr.s0 - 0.002, dr.y0 - 0.002),
        (dr.s0 - 0.002, S.beltY(dr.s0)),
        if (dr.framed) ((dr.topS ?? dr.s0) - 0.002, ft + 0.002),
        if (dr.framed) (dr.s1 + 0.002, ft + 0.002),
        if (!dr.framed) (dr.s1 + 0.002, S.beltY(dr.s1)),
        (dr.s1 + 0.002, dr.y0 - 0.002),
      ],
  ];
  final windows = [
    for (final (i, (w0, w1)) in S.windows.indexed)
      i + 1 == S.windows.length
          ? [
              (w0, S.beltY(w0)),
              (S.rearFootS - S.pillarC, S.beltY(S.rearFootS - S.pillarC)),
              (S.backS(gt) - S.pillarC, gt),
              (w0, gt),
            ]
          : [(w0, S.beltY(w0)), (w1, S.beltY(w1)), (w1, gt), (w0, gt)],
  ];
  // The black pillars: behind a door that has glass behind it.
  final pillars = [
    for (final (i, dr) in S.doors.indexed)
      if (i + 1 < S.doors.length)
        (dr.s1, S.doors[i + 1].s0)
      else if (S.windows.isNotEmpty)
        (dr.s1, S.windows.first.$1 + 0.004),
  ];
  final flap =
      S.flap ??
      (
        S.rearAxle - 0.245,
        S.rearAxle - 0.115,
        S.crease + 0.17,
        S.crease + 0.28,
      );
  final flapBox = [
    (flap.$1, flap.$3),
    (flap.$2, flap.$3),
    (flap.$2, flap.$4),
    (flap.$1, flap.$4),
  ];
  final texel = l / 192;
  final repS = S.hasBonnet ? S.cowlS + 0.03 : S.cornerS + 0.03;
  final repY = S.hasBonnet ? S.crease + 0.13 : S.head.y1 + 0.07;

  for (final left in [false, true]) {
    final face = left ? PanelFace.sideL : PanelFace.sideR;
    page.fill(left ? Atlas.sideL : Atlas.sideR, (x, y, u, v) {
      final s = u * l, h = fr.y1 - v * (fr.y1 - fr.y0);
      final belt = S.beltY(s);
      var c = bodyAt(x, y, s, h, face);
      if (bed != null && s > cabEnd) {
        // A truck's bed: the apron under it, the drop side with its
        // pressed ribs and latch posts.
        final ay = bed.floorY - 0.005;
        if (h > ay) {
          if ((h - bed.floorY).abs() < 0.008) return line(c);
          final t = (h - bed.floorY) / (bed.railY - bed.floorY);
          for (final rib in [0.3, 0.68]) {
            if ((t - rib).abs() < 0.035) c = shade(c, 0.86);
            if ((t - rib - 0.07).abs() < 0.035) c = mix(c, _white, 0.12);
          }
          if (t > 0.9) c = mix(c, _white, 0.1);
          final run = (s - bed.s0) / (l - bed.s0);
          for (final post in [0.035, 0.5, 0.955]) {
            if ((run - post).abs() < 0.012) c = shade(c, 0.7);
          }
          return c;
        }
      } else if (h > belt + 0.004) {
        // The glasshouse: body-colour pillars, a black one behind a
        // door, rubber round the fixed windows.
        c = (livery.coat(face, s, h, left ? -w2 : w2, x, y) ?? roofCoat).at(
          x,
          y,
          0.95,
        );
        for (final (a, b) in pillars) {
          if (s > a && s < b) c = pillarAt(x, y);
        }
        for (final w in windows) {
          if (_inside(s, h, w) || _outline(s, h, w) < texel * 0.9) {
            c = rubber.tint(0xFF1A1A1E, x, y, 0.08);
          }
        }
        if (soft && s > topFrontS(h) - 0.004 && s < S.backS(h) + 0.012) {
          // The top's side: a seam down it behind the door, its
          // binding along the foot.
          c = fabricAt(x, y);
          if ((s - (S.doors.last.s1 + 0.05)).abs() < texel * 0.5 ||
              (s > S.doors.last.s1 && h < belt + 0.025)) {
            c = shade(c, 0.72);
          }
        }
      }
      if (h <= top(s) + 0.004) {
        // The crease strip between the bumpers.
        // (Its upper half a pinstripe in the accent colour.)
        if (S.strip &&
            h > S.crease &&
            h < S.crease + 0.036 &&
            s > S.wrapF &&
            s < S.wrapR) {
          c = h > S.crease + 0.018 ? accentAt(x, y) : trimAt(x, y);
        }
        // The arches' lips.
        for (final axle in [S.frontAxle, S.rearAxle]) {
          final r = math.sqrt(math.pow(s - axle, 2) + math.pow(h - S.hubY, 2));
          if (r < S.archR + texel * 1.1 && h > S.hubY - 0.01) {
            c = shade(c, 0.72);
          }
        }
        // The bumpers' joints, the sill's.
        if ((h - S.crease).abs() < 0.008 && (s < S.wrapF || s > S.wrapR)) {
          c = line(c);
        }
        if ((h - (S.sillY + 0.003)).abs() < 0.008 &&
            s > S.frontAxle + S.archR &&
            s < S.rearAxle - S.archR) {
          c = line(c);
        }
        // The door handles, the side repeater, the fuel flap.
        for (final dr in S.doors) {
          final hy = S.handleY ?? S.beltY(dr.s1) - 0.105;
          final front = dr.kind == DoorKind.sliding;
          final h0 = front ? dr.s0 + 0.045 : dr.s1 - 0.145;
          if (s > h0 && s < h0 + 0.1 && h > hy && h < hy + 0.045) {
            c = h > hy + 0.03 ? shade(trimBase, 0.5) : trimAt(x, y);
          }
        }
        if (s > repS && s < repS + 0.04 && h > repY && h < repY + 0.025) {
          c = _amber;
        }
        if (left && _outline(s, h, flapBox) < texel * 0.5) c = line(c);
        // An intake's slats.
        if (S.sideVent case (final v0, final v1, final y0, final y1)) {
          if (s > v0 && s < v1 && h > y0 && h < y1) {
            c = ((h - y0) / 0.034).floor().isEven
                ? rubber.tint(_hole, x, y, 0.08)
                : shade(c, 0.78);
          }
        }
        // The side intake: a dark mouth with two slats across it.
        if (S.sideIntake case (final v0, final v1, final vy0, final vy1)) {
          if (s > v0 && s < v1 && h > vy0 && h < vy1) {
            final t = (h - vy0) / (vy1 - vy0) * 3;
            c = t - t.floor() > 0.72 && t < 2.5 ? shade(c, 0.7) : _hole;
          } else if (s > v0 - texel &&
              s < v1 + texel &&
              h > vy0 - 0.012 &&
              h < vy1 + 0.012) {
            c = line(c);
          }
        }
      }
      for (final cut in doorCuts) {
        if (_outline(s, h, cut) < texel * 0.5 && h < ft + 0.01) {
          c = line(bodyAt(x, y, s, h, face));
        }
      }
      return c;
    });
  }

  // The top: bonnet, scuttle, windscreen surround, roof; a truck's bed.
  final bonnet = S.hasBonnet
      ? [
          (S.bonnetS0, -S.bonnetNoseZ),
          (S.bonnetS0, S.bonnetNoseZ),
          (S.cornerS, S.bonnetZ),
          (S.bonnetS1, S.bonnetZ),
          (S.bonnetS1, -S.bonnetZ),
          (S.cornerS, -S.bonnetZ),
        ]
      : const <(double, double)>[];
  final roofFrom = S.hasBonnet ? S.cowlS + 0.02 : 0.0;
  final ribZ = [S.roofFlatZ * 0.28, S.roofFlatZ * 0.76];
  page.fill(Atlas.top, (x, y, u, v) {
    final s = u * l, z = (v - 0.5) * 2 * w2;
    final a = z.abs();
    final roofs = s > roofFrom && s <= cabEnd;
    final b = S.body;
    final (_, topH, _) = lf.at(PanelFace.top, u, v);
    var c =
        (livery.coat(PanelFace.top, s, topH, z, x, y) ??
                (roofs
                    ? roofCoat
                    : (bonnetTone && _inside(s, z, bonnet) ? coat2 : coat)))
            .at(x, y, roofs ? 1 : 0.85);
    if (bed != null && s > cabEnd) {
      // The bed's floor: pressed ribs along it, scuffed duller.
      c = shade(c, 0.9);
      if (((a + 0.035) % 0.1) < 0.022) c = shade(c, 0.8);
      if (((a + 0.012) % 0.1) < 0.022) c = mix(c, _white, 0.1);
      return c;
    }
    if (S.hasBonnet) {
      if (_outline(s, z, bonnet) < texel * 0.55) return line(c);
      if (s < S.bonnetS1) {
        // Washer jets.
        if ((s - (S.bonnetS1 - 0.1)).abs() < 0.012 &&
            (a - 0.22).abs() < 0.012) {
          return _hole;
        }
        return c;
      }
    }
    if (pdeck != null) {
      if (s > cabEnd) {
        // The deck: the lid's cut, two banks of slots over the engine.
        c = coat.at(x, y, 0.85);
        final (l0, l1, lz) = pdeck.lid;
        final lid = [(l0, -lz), (l0, lz), (l1, lz), (l1, -lz)];
        if (_outline(s, z, lid) < texel * 0.55) return line(c);
        final run = ((s - l0) / texel).floor();
        if (s > l0 + 0.1 &&
            s < l1 - 0.1 &&
            a > 0.07 &&
            a < lz - 0.1 &&
            b.engine != EnginePlace.front) {
          return run % 4 < 2 ? _hole : c;
        }
        return c;
      }
      if (soft &&
          s > S.headerS + 0.012 &&
          s < S.roofRearS + 0.03 &&
          a < S.roofEdgeZ + 0.02) {
        // The folding top: seams over its bows, its edge's binding.
        c = fabricAt(x, y);
        final run = S.roofRearS - S.headerS;
        for (final bow in [0.36, 0.72]) {
          if ((s - S.headerS - run * bow).abs() < texel * 0.5) {
            c = shade(c, 0.72);
          }
        }
        if (a > S.roofEdgeZ - 0.03 || s < S.headerS + 0.012 + texel) {
          c = shade(c, 0.8);
        }
        return c;
      }
    }
    if (s > S.headerS + 0.1 && s < S.roofRearS) {
      // The roof: pressed ribs, the gutters.
      if (!gullwing &&
          S.roofRibs &&
          s > S.headerS + 0.2 &&
          s < S.roofRearS - 0.14) {
        for (final rib in ribZ) {
          if ((a - rib).abs() < 0.012) c = shade(c, 0.84);
          if ((a - rib - 0.024).abs() < 0.012) c = mix(c, _white, 0.14);
        }
      }
      if (a > S.roofEdgeZ - 0.033) c = shade(c, 0.8);
    }
    if (hatch != null && (s - (S.roofRearS + 0.003)).abs() < 0.009) {
      c = line(c);
    }
    if (deck != null) {
      // The deck's lid; over an engine: two banks of slats in it.
      final (l0, l1, lz) = deck.lid;
      final box = [(l0, -lz), (l0, lz), (l1, lz), (l1, -lz)];
      if (_outline(s, z, box) < texel * 0.55) return line(c);
      if (deck.engine &&
          s > l0 + 0.07 &&
          s < l1 - 0.13 &&
          a > 0.07 &&
          a < lz - 0.07) {
        return ((s - l0) / texel).floor().isEven
            ? rubber.tint(_hole, x, y, 0.08)
            : shade(c, 0.8);
      }
    }
    return c;
  });

  // The front: bumper (plate between two intakes), the lamp panel.
  page.fill(Atlas.front, (x, y, u, v) {
    final z = (u - 0.5) * 2 * w2, h = fr.y0 + (1 - v) * (fr.frontY1 - fr.y0);
    final a = z.abs();
    final light = 0.3 + 0.5 * (h - fr.y0) / (fr.frontY1 - fr.y0);
    var c =
        (livery.coat(PanelFace.front, 0, h, z, x, y) ??
                (h > S.cowlY
                    ? roofCoat
                    : (nosePanel && h > S.crease
                          ? coat2
                          : (oneNose && h < S.crease ? coat : lowAt(h)))))
            .at(x, y, light, on: h < S.crease ? plastic : null);
    final ty = (fr.frontY1 - fr.y0) / Atlas.front.h;
    if (h < S.crease) {
      // (A microcar's: its moulding, nothing else on it.)
      if (oneNose) return microShade(c, artV(h), ty / faceH);
      if (splitLine && (h - S.split).abs() < ty * 0.5) c = line(c);
      // The bumper's intakes, as the kit's bumper has them.
      final mark = bumperArtAt(
        frontArt,
        z / faceF,
        artV(h),
        x,
        y,
        accent: accentAt(x, y),
      );
      if (mark != null) return mark;
      if ((h - S.crease).abs() < ty * 0.5) c = line(c);
      return c;
    }
    if (h < S.head.y1 + 0.03) {
      // Dark surrounds round the lamps and the grille.
      final lamp =
          a > S.head.z0 - 0.024 &&
          a < S.head.z1 + 0.024 &&
          h > S.head.y0 - 0.02 &&
          h < S.head.y1 + 0.02;
      final slot =
          a < S.grille.z + 0.024 &&
          h > S.grille.y0 - 0.02 &&
          h < S.grille.y1 + 0.02;
      if ((lamp && kit.lampSurround) || (slot && kit.grilleSurround)) {
        return trimAt(x, y);
      }
    }
    return c;
  });

  // The back: bumper, the lamp panels, what opens between or over them.
  page.fill(Atlas.back, (x, y, u, v) {
    final z = (u - 0.5) * 2 * w2, h = fr.y1 - v * (fr.y1 - fr.y0);
    final a = z.abs();
    final light = 0.3 + 0.5 * (h - fr.y0) / (fr.y1 - fr.y0);
    final upper = bed != null ? h > bed.railY : h > S.rearFootY;
    final co =
        livery.coat(PanelFace.back, l, h, z, x, y) ??
        (upper ? roofCoat : lowAt(h));
    var c = co.at(x, y, light, on: h < S.crease ? plastic : null);
    const tx = 0.022;
    final ty = (fr.y1 - fr.y0) / Atlas.back.h;
    if (h < S.crease) {
      if (splitLine && (h - S.split).abs() < ty * 0.5) c = line(c);
      final mark = bumperArtAt(
        rearArt,
        z / faceR,
        artV(h),
        x,
        y,
        accent: accentAt(x, y),
      );
      if (mark != null) return mark;
      if ((h - S.crease).abs() < ty * 0.5) c = line(c);
      return c;
    }
    final tl = S.tailLamp;
    if (h < S.tailY1) {
      final lamp =
          a > tl.z0 - 0.024 &&
          a < tl.z1 + 0.024 &&
          h > tl.y0 - 0.022 &&
          h < tl.y1 + 0.022;
      if (lamp) return trimAt(x, y);
      if (hatch != null) {
        // The hatch's cut; the grip over the plate.
        if ((a - hatch.lowZ).abs() < tx * 0.5 && h > hatch.y0) return line(c);
        if ((h - hatch.y0).abs() < ty * 0.5 && a < hatch.lowZ) return line(c);
        final gy = S.plateRY + 0.115;
        if (a < 0.2 && h > gy && h < gy + 0.045) {
          return h > gy + 0.03 ? shade(trimBase, 0.5) : trimAt(x, y);
        }
      }
      return c;
    }
    if (pdeck != null) {
      // The top's back: a folding top's fabric, its window sewn in.
      if (soft) c = fabricAt(x, y);
      final w = pdeck.window;
      final dz = a - w.z1, dy = math.max(w.y0 - h, h - w.y1);
      if (dz < 0.022 && dy < 0.022) {
        return soft
            ? shade(c, dz > 0.008 || dy > 0.008 ? 1.25 : 0.7)
            : rubber.tint(0xFF1A1A1E, x, y, 0.08);
      }
      return c;
    }
    if (bed != null) {
      if (h < bed.railY) {
        // The tailgate: its pressed panel, its latches.
        if ((h - bed.floorY).abs() < ty * 0.6) return line(c);
        final gz = w2 - bed.inset - bed.wall;
        if ((a - gz).abs() < tx * 0.6) return line(c);
        final t = (h - bed.floorY) / (bed.railY - bed.floorY);
        if (a < gz - 0.07 && t > 0.2 && t < 0.8) {
          c = (t < 0.27 || a > gz - 0.1)
              ? shade(c, 0.86)
              : mix(c, _white, 0.05);
        }
        if (a > gz - 0.045 && a < gz && t > 0.72 && t < 0.9) {
          return shade(trimBase, 0.55);
        }
        return c;
      }
      // The cab's back: rubber round its window.
      final w = bed.window;
      if (a < w.z1 + 0.02 && h > w.y0 - 0.02 && h < w.y1 + 0.02) {
        return rubber.tint(0xFF1A1A1E, x, y, 0.08);
      }
      return c;
    }
    if (deck != null) {
      // Rubber round the back window.
      if (h > S.rearFootY + 0.017 &&
          h < S.roofEdgeY - 0.022 &&
          a < S.glassZ(h) - 0.027) {
        return rubber.tint(0xFF1A1A1E, x, y, 0.08);
      }
      return c;
    }
    if ((h - (S.rearFootY + 0.003)).abs() < ty * 0.5 &&
        hatch != null &&
        a > hatch.lowZ) {
      return line(c);
    }
    return c;
  });

  // The cabin.
  page.swatch(Atlas.carpet, grain('carpet'), shade(interior, 0.55), 0.2);
  page.swatch(
    Atlas.headliner,
    grain('paper'),
    mix(interior, 0xFFE8E4DA, 0.78),
    0.06,
  );
  final dash = shade(interior, 0.62);
  page.fill(Atlas.dash, (x, y, u, v) {
    final tx = x - Atlas.dash.x.toInt(), ty = y - Atlas.dash.y.toInt();
    var c = plastic.tint(dash, x, y, 0.1);
    if (ty == 0) return mix(c, _white, 0.1);
    // Glovebox.
    if (tx >= 5 && tx <= 24 && ty >= 4 && ty <= 13) {
      if (tx == 5 || tx == 24 || ty == 4 || ty == 13) return shade(dash, 0.6);
      if (tx == 15 && ty == 6) return 0xFFB8BCC0;
    }
    // End vents.
    if ((tx == 1 || tx == 2 || tx == 61 || tx == 62) && ty > 2 && ty < 7) {
      return ty.isEven ? _hole : shade(dash, 0.7);
    }
    // The middle: two vents, heater slides, a blanking plate.
    if (tx >= 27 && tx <= 36) {
      if (ty >= 2 && ty <= 4) {
        return (tx == 31 || tx == 32)
            ? c
            : (ty == 3 ? shade(dash, 0.7) : _hole);
      }
      if (ty == 7) return tx.isEven ? 0xFFB8BCC0 : _hole;
      if (ty >= 10 && ty <= 13) {
        return (tx == 27 || tx == 36 || ty == 10 || ty == 13)
            ? shade(dash, 0.55)
            : shade(dash, 0.8);
      }
    }
    // The dials: speed and revs.
    if (tx >= 39 && tx <= 59 && ty >= 2 && ty <= 11) {
      for (final (cx, cy, r) in [(44.0, 6.5, 4.0), (54.0, 6.5, 4.0)]) {
        final dx = tx + 0.5 - cx - 0.5, dy = ty + 0.5 - cy - 0.5;
        final q = math.sqrt(dx * dx + dy * dy);
        if (q < r - 0.9) {
          if ((dx - dy).abs() < 0.6 && dx <= 0 && dy <= 0) return 0xFFF06020;
          return 0xFF101014;
        }
        if (q < r) return 0xFFD8DCE0;
      }
      return 0xFF1A1A1E;
    }
    return c;
  });

  // The swatches.
  page.fill(Atlas.trim, (x, y, u, v) => trimAt(x, y));
  page.swatch(Atlas.dark, plastic, dash, 0.1);
  page.swatch(Atlas.under, rubber, 0xFF26272B, 0.1);
  page.swatch(Atlas.bay, enamel, shade(coat.base, 0.74), 0.05);
  page.swatch(Atlas.alloy, grain('chrome'), 0xFFA4A8AE, 0.14);
  page.swatch(Atlas.iron, grain('gunmetal'), 0xFF50545A, 0.14);
  page.fill(Atlas.cover, (x, y, u, v) {
    final c = plastic.tint(0xFF3A3D44, x, y, 0.1);
    return y % 4 == 0
        ? shade(c, 0.62)
        : (y % 4 == 1 ? mix(c, _white, 0.14) : c);
  });
  page.fill(Atlas.battery, (x, y, u, v) {
    final ty = y - Atlas.battery.y.toInt();
    return ty < 5
        ? plastic.tint(0xFFD8D4C8, x, y, 0.08)
        : plastic.tint(0xFF24262C, x, y, 0.1);
  });
  page.fill(Atlas.mirror, (x, y, u, v) => mix(0xFFC4D8E4, 0xFF7890A4, v));
  page.swatch(Atlas.chrome, grain('chrome'), 0xFFC4C8CE, 0.16);
  page.swatch(Atlas.well, rubber, 0xFF1B1B1F, 0.08);
  page.swatch(Atlas.jamb, enamel, shade(coat.base, 0.88), 0.03);
  page.swatch(Atlas.seal, rubber, 0xFF18181C, 0.08);
  page.fill(Atlas.cowl, (x, y, u, v) {
    final c = plastic.tint(0xFF222428, x, y, 0.1);
    return x.isEven ? shade(c, 0.6) : c;
  });
  page.fill(Atlas.radiator, (x, y, u, v) {
    final c = grain('chrome').tint(0xFF70767C, x, y, 0.1);
    return x.isEven ? shade(c, 0.55) : c;
  });
  page.swatch(Atlas.plastic, plastic, interior, 0.1);
  page.fill(Atlas.pedal, (x, y, u, v) {
    final c = rubber.tint(0xFF1C1C20, x, y, 0.08);
    return y % 3 == 0 ? shade(c, 0.6) : c;
  });
  return page.px;
}
