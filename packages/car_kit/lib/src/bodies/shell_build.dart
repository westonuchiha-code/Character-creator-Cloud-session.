/// A body built from its [Shape]: panels with shut lines between them,
/// glass, lamp sockets, a plain cabin (driver on the design's side), and
/// its doors, bonnet and back opening as moving parts. The same build
/// for every body, as the Hot Hatch's is for it (hot_hatch_build.dart):
/// the bumpers, lamps, mirrors, seats and engine are the parts', from
/// the mounts.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/page.dart';
import '../parts/kit.dart';
import '../parts/kit_build.dart' show KitSkin;
import '../pose.dart';
import 'shell.dart';

/// The frame [s]'s paint is mapped over.
PaintFrame shellPaintFrame(Shape s) => PaintFrame(
  length: s.length,
  halfWidth: s.w2,
  y0: s.base,
  y1: s.height,
  frontY1: s.hasBonnet ? s.cowlY : s.height,
);

/// How the kit's painted parts are skinned on [s].
KitSkin shellKitSkin(Shape s) => KitSkin(
  modelled: true,
  byNormal: shellPaintFrame(s).byNormal,
  plain: Fitted(shellPlain(s)),
);

/// A plain patch of [s]'s paint on its page: the bonnet's (a cab-over:
/// the roof's).
Tex shellPlain(Shape s) {
  final (ps, pz) = shellPlainAt(s);
  final x = Atlas.top.x + ps / s.length * Atlas.top.w;
  final y = Atlas.top.y + (pz + s.w2) / (2 * s.w2) * Atlas.top.h;
  var x0 = (x - 8).roundToDouble(), x1 = x0 + 16;
  if (s.hasBonnet) {
    // (A short bonnet: inside its front edge's line and before its
    // washer jets, or the patch carries them onto what it paints.)
    double at(double back) => Atlas.top.x + back / s.length * Atlas.top.w;
    final lo = (at(s.bonnetS0) + 2).ceilToDouble();
    final hi = (at(s.bonnetS1 - 0.112) - 1).floorToDouble();
    if (hi - lo >= 4) {
      if (x0 < lo) x0 = lo;
      if (x1 > hi) x1 = hi;
    }
  }
  return Tex(x0, (y - 5).roundToDouble(), x1 - x0, 10);
}

/// Where that patch is: metres back, out from the middle.
(double, double) shellPlainAt(Shape s) => s.hasBonnet
    ? ((s.bonnetS0 + s.bonnetS1) / 2 - 0.05, s.bonnetZ * 0.55)
    : ((s.headerS + s.roofRearS) / 2, s.roofFlatZ * 0.55);

/// [s]'s pieces and moving parts for [drive].
(List<CarPiece>, List<CarMover>) buildShell(
  Shape s,
  Drive drive, [
  KitSpec kit = const KitSpec(),
]) {
  final b = _Build(s, drive, kit)..all();
  return (b.finish(), b.movers);
}

final _up = Vector3(0, 1, 0), _down = Vector3(0, -1, 0);
final _fwd = Vector3(1, 0, 0), _aft = Vector3(-1, 0, 0);

final _trim = Fitted(Atlas.trim), _dark = Fitted(Atlas.dark);
final _under = Fitted(Atlas.under, density: 40), _bay = Fitted(Atlas.bay);
final _chrome = Fitted(Atlas.chrome), _well = Fitted(Atlas.well);
final _jamb = Fitted(Atlas.jamb), _seal = Fitted(Atlas.seal);
final _plastic = Fitted(Atlas.plastic);
final _carpet = Fitted(Atlas.carpet, density: 55);
final _liner = Fitted(Atlas.headliner, density: 50);
final _none = Mapped((_) => (0.0, 0.0));

/// A polygon in (s, y) kept between the heights [lo] and [hi].
List<(double, double)> _clipY(
  List<(double, double)> poly,
  double lo,
  double hi,
) {
  List<(double, double)> half(List<(double, double)> p, double y, bool above) {
    final out = <(double, double)>[];
    for (var i = 0; i < p.length; i++) {
      final a = p[i], b = p[(i + 1) % p.length];
      final ia = above ? a.$2 >= y - 1e-9 : a.$2 <= y + 1e-9;
      final ib = above ? b.$2 >= y - 1e-9 : b.$2 <= y + 1e-9;
      if (ia) out.add(a);
      if (ia != ib && (b.$2 - a.$2).abs() > 1e-9) {
        final t = (y - a.$2) / (b.$2 - a.$2);
        out.add((a.$1 + (b.$1 - a.$1) * t, y));
      }
    }
    return out;
  }

  var p = poly;
  if (lo.isFinite) p = half(p, lo, true);
  if (hi.isFinite && p.isNotEmpty) p = half(p, hi, false);
  return p;
}

double _area(List<(double, double)> p) {
  var a = 0.0;
  for (var i = 0; i < p.length; i++) {
    final (x0, y0) = p[i];
    final (x1, y1) = p[(i + 1) % p.length];
    a += x0 * y1 - x1 * y0;
  }
  return a.abs() / 2;
}

class _Build {
  _Build(this.S, this.drive, this.kit);
  // ignore: non_constant_identifier_names
  final Shape S;
  final Drive drive;
  final KitSpec kit;

  late final frame = shellPaintFrame(S);
  final _facets = <String, Facets>{};
  final _mover = <String, String>{};
  final _glass = <String>{}, _extra = <String>{};

  Facets f(
    String name, {
    String? mover,
    bool glass = false,
    bool extra = false,
  }) {
    if (mover != null) _mover[name] = mover;
    if (glass) _glass.add(name);
    if (extra) _extra.add(name);
    return _facets[name] ??= Facets(page: pageTexels.toDouble())
      ..byNormal = frame.byNormal;
  }

  /// The driver's side: 1 right, -1 left.
  double get d => drive == Drive.rhd ? 1 : -1;

  ShellCabin get C => S.cabin;

  /// The cab's back wall (a truck's).
  double get cabBackS => S.rearFootS;

  final movers = <CarMover>[];

  List<CarPiece> finish() => [
    for (final e in _facets.entries)
      if (!e.value.isEmpty)
        CarPiece(
          e.key,
          e.value.build(),
          glass: _glass.contains(e.key),
          mover: _mover[e.key],
          extra: _extra.contains(e.key),
        ),
  ];

  void all() {
    for (final k in [1.0, -1.0]) {
      side(k);
      glasshouse(k);
      for (final door in S.doors) {
        this.door(k, door);
      }
      well(k, S.frontAxle);
      well(k, S.rearAxle);
    }
    nose();
    if (S.hasBonnet) bonnet();
    screen();
    roof();
    tail();
    switch (S.rear) {
      case HatchRear r:
        hatch(r);
      case BootRear r:
        boot(r);
      case BedRear r:
        cabBack(r);
        bed(r);
      case DeckRear r:
        backLight(r);
        deck(r);
      case PanelDeckRear r:
        topBack(r);
        panelDeck(r);
    }
    underside();
    cabin();
    dash();
    controls();
    if (S.hasBonnet) bay();
  }

  // --- The sides --------------------------------------------------------

  /// The stretches of the side's skin: from, to, and whether it is the
  /// apron under a truck's bed.
  List<(double, double, bool)> get runs => switch (S.rear) {
    BedRear r => [(S.cornerS, cabBackS, false), (r.s0, S.tailCornerS, true)],
    _ => [(S.cornerS, S.tailCornerS, false)],
  };

  /// The top of the side's skin at [s] (the belt; an apron: under the
  /// bed's side).
  double sideTop(double s, bool apron) =>
      apron ? (S.rear as BedRear).floorY - 0.005 : S.beltY(s);

  ShellDoor? doorAt(double s) {
    for (final door in S.doors) {
      if (s > door.s0 - shutGap && s < door.s1 + shutGap) return door;
    }
    return null;
  }

  /// Stations between [a] and [b]: the arches' corners, the doors'
  /// edges, the belt's corners, and no stretch over [most] long.
  List<double> stations(double a, double b, {double most = 0.42}) {
    final at = <double>{a, b};
    for (final axle in [S.frontAxle, S.rearAxle]) {
      for (final (s, _) in S.arch(axle)) {
        at.add(s);
      }
    }
    for (final door in S.doors) {
      at
        ..add(door.s0 - shutGap)
        ..add(door.s1 + shutGap);
    }
    for (final (s, _) in S.belt) {
      at.add(s);
    }
    if (S.hasBonnet) {
      for (final (s, _) in S.bonnetLine!) {
        at.add(s);
      }
      at.add(S.cowlS);
    }
    if (S.plan != null) {
      for (final (s, _) in S.plan!) {
        at.add(s);
      }
    }
    final sorted = [
      for (final s in at)
        if (s >= a - 1e-9 && s <= b + 1e-9) s,
    ]..sort();
    final out = <double>[];
    for (final s in sorted) {
      if (out.isNotEmpty) {
        if (s - out.last < 1e-6) continue;
        final n = ((s - out.last) / most).ceil();
        final from = out.last;
        for (var i = 1; i < n; i++) {
          out.add(from + (s - from) * i / n);
        }
      }
      out.add(s);
    }
    return out;
  }

  void side(double k) {
    final name = k > 0 ? 'right' : 'left';
    Vector3 p(double s, double y, double z) => S.at(s, y, k * z);
    Vector3 ps(double s, double y) => p(s, y, S.sideZ(s, y));
    final out = Vector3(0, 0, k);
    final fa = S.arch(S.frontAxle), ra = S.arch(S.rearAxle);
    final firstDoor = S.doors.first;

    Facets panel(double s, double y, bool apron) {
      if (y < S.crease && s < S.frontAxle) return f('bumper.front');
      if (y < S.crease && s > S.rearAxle) return f('bumper.rear');
      if (apron) return f('apron.$name');
      return f(s < firstDoor.s1 ? 'wing.$name' : 'quarter.$name');
    }

    for (final (r0, r1, apron) in runs) {
      final at = stations(r0, r1);
      for (var i = 0; i + 1 < at.length; i++) {
        final sa = at[i], sb = at[i + 1], m = (sa + sb) / 2;
        final door = doorAt(m);
        var ba = S.bottomY(sa), bb = S.bottomY(sb);
        // The sill between the arches.
        final between =
            sa >= fa.last.$1 - 1e-6 &&
            sb <= ra.first.$1 + 1e-6 &&
            S.sillY > S.base + 0.01;
        if (between) {
          f('sill.$name').face(
            [ps(sa, S.base), ps(sb, S.base), ps(sb, S.sillY), ps(sa, S.sillY)],
            null,
            toward: out,
          );
          ba = bb = S.sillY + shutGap;
        }
        final ta = door == null ? sideTop(sa, apron) : door.y0 - shutGap;
        final tb = door == null ? sideTop(sb, apron) : door.y0 - shutGap;
        if (ta - ba < 0.003 && tb - bb < 0.003) continue;
        final quad = [(sa, ba), (sb, bb), (sb, tb), (sa, ta)];
        for (final (lo, hi) in [
          (double.negativeInfinity, S.crease),
          (S.crease, double.infinity),
        ]) {
          final poly = _clipY(quad, lo, hi);
          if (poly.length < 3 || _area(poly) < 1e-6) continue;
          final ym = poly.fold(0.0, (a, q) => a + q.$2) / poly.length;
          panel(
            m,
            ym,
            apron,
          ).face([for (final (s, y) in poly) ps(s, y)], null, toward: out);
        }
      }
    }

    // The belt under the glass (beside a bonnet: the wing's top), where
    // no door is.
    final wing = f('wing.$name'), quarter = f('quarter.$name');
    final shelf0 = S.hasBonnet ? S.cowlS : S.cornerS;
    final shelf1 = S.rear is BedRear ? cabBackS : S.tailCornerS;
    final shelf = stations(shelf0, shelf1, most: 0.7);
    for (var i = 0; i + 1 < shelf.length; i++) {
      final sa = shelf[i], sb = shelf[i + 1], m = (sa + sb) / 2;
      if (doorAt(m) != null) continue;
      final ya = S.beltY(sa), yb = S.beltY(sb);
      (m < firstDoor.s1 ? wing : quarter).face(
        [
          p(sa, ya, S.glassZ(ya)),
          p(sb, yb, S.glassZ(yb)),
          p(sb, yb, S.shoulderZ(sb)),
          p(sa, ya, S.shoulderZ(sa)),
        ],
        null,
        toward: _up,
      );
    }
    final cs = S.cornerS;
    if (S.hasBonnet) {
      final edge = S.bonnetZ + shutGap;
      final tops = stations(cs, S.cowlS, most: 0.5);
      for (var i = 0; i + 1 < tops.length; i++) {
        final sa = tops[i], sb = tops[i + 1];
        wing.face(
          [
            p(sa, S.beltY(sa), edge),
            p(sb, S.beltY(sb), edge),
            p(sb, S.beltY(sb), S.shoulderZ(sb)),
            p(sa, S.beltY(sa), S.shoulderZ(sa)),
          ],
          null,
          toward: _up,
        );
      }
    }

    // The nose's corner: the wing wraps it above the bumper, row by row
    // up the panel.
    final rows = [for (final q in S.nose) q.$1];
    final top = S.beltY(cs);
    Vector3 corner(double y, bool last) =>
        last ? p(cs, top, S.shoulderZ(cs)) : ps(cs, math.min(y, top));
    for (var i = 0; i + 1 < rows.length; i++) {
      final ya = rows[i], yb = rows[i + 1], last = i + 2 == rows.length;
      wing.bent(
        p(S.panelS(ya), ya, S.panelZ(ya)),
        corner(ya, false),
        corner(yb, last),
        p(S.panelS(yb), yb, S.panelZ(yb)),
        null,
        toward: Vector3(1, 0, k),
      );
    }
    final y1 = S.panelY1;
    final wingFront = p(S.panelS(y1), y1, S.panelZ(y1));
    if (S.hasBonnet) {
      final edge = S.bonnetZ + shutGap;
      wing.bent(
        p(
          S.bonnetS0 - 0.0035,
          S.bonnetY(S.bonnetS0) - 0.002,
          S.bonnetNoseZ + 0.003,
        ),
        p(cs, top, edge),
        p(cs, top, S.shoulderZ(cs)),
        wingFront,
        null,
        toward: _up,
      );
    } else {
      // (A cab-over: the corner's top, under the windscreen's pillar.)
      wing.face(
        [wingFront, p(cs, top, S.shoulderZ(cs)), p(cs, top, S.glassZ(top))],
        null,
        toward: _up,
      );
    }
    // The tail's corner.
    final tc = S.tailCornerS;
    final apron = S.rear is BedRear;
    final tr = [for (final q in S.tail) q.$1];
    final ttop = sideTop(tc, apron);
    for (var i = 0; i + 1 < tr.length; i++) {
      final ya = tr[i], yb = tr[i + 1], last = i + 2 == tr.length;
      (apron ? f('apron.$name') : quarter).bent(
        ps(tc, math.min(ya, ttop)),
        p(S.tailS(ya), ya, S.tailZ(ya)),
        p(S.tailS(yb), yb, S.tailZ(yb)),
        last && !apron
            ? p(tc, ttop, S.shoulderZ(tc))
            : ps(tc, math.min(yb, ttop)),
        null,
        toward: Vector3(-1, 0, k),
      );
    }
    if (S.rear is DeckRear) {
      // (A deck: the corner's top, beside the deck's end.)
      final y1 = S.tailY1;
      quarter.face(
        [
          p(tc, ttop, S.glassZ(ttop)),
          p(S.tailS(y1), y1, S.tailZ(y1)),
          p(tc, ttop, S.shoulderZ(tc)),
        ],
        null,
        toward: _up,
      );
    } else if (S.rear is HatchRear) {
      final ty = S.rearFootY;
      quarter.face(
        [
          p(tc, ttop, S.glassZ(ttop)),
          p(S.rearFootS, ty, S.glassZ(ty)),
          p(S.rearFootS, ty, S.tailZ(ty)),
          p(tc, ttop, S.shoulderZ(tc)),
        ],
        null,
        toward: _up,
      );
    }
    // (The bumpers' faces round the nose and the tail are the kit's:
    // parts/kit_build.dart, from the sections the mounts publish.)
  }

  // --- The glasshouse's sides -------------------------------------------

  void glasshouse(double k) {
    final name = k > 0 ? 'right' : 'left';
    Vector3 g(double s, double y, [double inset = 0]) =>
        S.at(s, y, k * (S.glassZ(y) - inset));
    final out = Vector3(0, 0, k), inn = Vector3(0, 0, -k);
    final body = f('body');
    final top = S.roofEdgeY;
    const lip = 0.03;
    final railY = S.frameTopY + shutGap, gt = S.glassTopY;
    void outer(List<(double, double)> poly, {bool inner = true}) {
      body.face([for (final (s, y) in poly) g(s, y)], null, toward: out);
      if (inner) {
        body.face(
          [for (final (s, y) in poly) g(s, y, lip)],
          _plastic,
          toward: inn,
        );
      }
    }

    void jamb(double sa, double ya, double sb, double yb, Vector3 way) {
      body.face(
        [g(sa, ya), g(sb, yb), g(sb, yb, lip), g(sa, ya, lip)],
        _jamb,
        toward: way,
      );
    }

    // The A pillar, between the windscreen and the first door's frame.
    final d0 = S.doors.first;
    final a1 = d0.s0 - shutGap, aTop = (d0.topS ?? d0.s0) - shutGap;
    outer([
      (S.cowlS, S.cowlY),
      (a1, S.beltY(a1)),
      (aTop, railY),
      (aTop, top),
      (S.screenS(top), top),
    ]);
    jamb(a1, S.beltY(a1), aTop, railY, Vector3(-1, -1, 0));
    // Each door's rail and the pillar behind it.
    var at = 0.0;
    for (final (i, door) in S.doors.indexed) {
      final f0 = (door.topS ?? door.s0) - shutGap, b0 = door.s1 + shutGap;
      // (A gullwing door takes its rail up with it.)
      if (door.kind != DoorKind.gullwing) {
        outer([(f0, railY), (b0, railY), (b0, top), (f0, top)], inner: false);
      }
      jamb(b0, S.beltY(b0), b0, railY, _fwd);
      at = b0;
      if (i + 1 < S.doors.length) {
        final n0 = S.doors[i + 1].s0 - shutGap;
        outer([(b0, S.beltY(b0)), (n0, S.beltY(n0)), (n0, top), (b0, top)]);
        jamb(n0, S.beltY(n0), n0, railY, _aft);
      }
    }
    // The fixed windows behind the doors, the pillars between them and
    // the last pillar.
    for (final (i, (w0, w1)) in S.windows.indexed) {
      final last = i + 1 == S.windows.length;
      outer([(at, S.beltY(at)), (w0, S.beltY(w0)), (w0, top), (at, top)]);
      final y0 = S.beltY(w0) + 0.003;
      final e0 = last ? S.rearFootS - S.pillarC - 0.002 : w1;
      final e1 = last ? S.backS(gt) - S.pillarC : w1;
      final ey = S.beltY(e0) + 0.003;
      outer([(w0, gt), (e1, gt), (e1, top), (w0, top)]);
      f(
        'glass.quarter.$name${S.windows.length > 1 ? '.$i' : ''}',
        glass: true,
      ).face(
        [
          for (final (s, y) in [(w0, y0), (e0, ey), (e1, gt), (w0, gt)])
            g(s, y, 0.015),
        ],
        _none,
        toward: out,
      );
      if (last) {
        outer([
          (e0, ey),
          (S.rearFootS, S.rearFootY),
          (S.backS(top), top),
          (e1, top),
          (e1, gt),
        ]);
      }
      at = e1;
    }
    if (S.windows.isEmpty) {
      outer([
        (at, S.beltY(at)),
        (S.rearFootS, S.rearFootY),
        (S.backS(top), top),
        (at, top),
      ]);
    }
    // The last pillar's back edge, beside the hatch.
    if (S.rear is HatchRear) {
      Vector3 h(double y, double z) => S.at(S.backS(y), y, k * z);
      final fy = S.rearFootY;
      body.face(
        [
          h(fy, S.hatchZ(fy) + shutGap),
          h(fy, S.glassZ(fy)),
          h(top, S.glassZ(top)),
          h(top, S.hatchZ(top) + shutGap),
        ],
        null,
        toward: _aft,
      );
    }
  }

  // --- The doors --------------------------------------------------------

  void door(double k, ShellDoor dr) {
    final name = k > 0 ? 'right' : 'left';
    final id = '${dr.id}.$name';
    Vector3 p(double s, double y, double z) => S.at(s, y, k * z);
    Vector3 ps(double s, double y) => p(s, y, S.sideZ(s, y));
    Vector3 g(double s, double y, [double inset = 0]) =>
        p(s, y, S.glassZ(y) - inset);
    final out = Vector3(0, 0, k), inn = Vector3(0, 0, -k);
    final door = f(id, mover: id);
    final s0 = dr.s0, s1 = dr.s1, y0 = dr.y0, c = S.crease;
    final card = S.w2 - C.doorCard;
    double sh(double s) => S.shoulderZ(s);
    switch (dr.kind) {
      case DoorKind.sliding:
        movers.add(
          CarMover(
            id,
            S.at(s0, 0, k * S.w2),
            Vector3(0, 1, 0),
            0,
            slide: Vector3(-dr.open, 0, k * 0.075),
          ),
        );
      case DoorKind.gullwing:
        // Hinged along the roof.
        final hz = S.roofEdgeZ - dr.roofZ, ms = (s0 + s1) / 2;
        movers.add(
          CarMover(
            id,
            S.at(ms, S.roofY(ms, hz), k * hz),
            Vector3(1, 0, 0),
            -k * dr.open,
          ),
        );
      default:
        movers.add(
          CarMover(id, S.at(s0, 0, k * S.w2), Vector3(0, 1, 0), k * dr.open),
        );
    }
    // The skin.
    final n = math.max(2, ((s1 - s0) / 0.37).round());
    for (var i = 0; i < n; i++) {
      final sa = s0 + (s1 - s0) * i / n, sb = s0 + (s1 - s0) * (i + 1) / n;
      final quad = [(sa, y0), (sb, y0), (sb, S.beltY(sb)), (sa, S.beltY(sa))];
      for (final (lo, hi) in [
        (double.negativeInfinity, c),
        (c, double.infinity),
      ]) {
        final poly = _clipY(quad, lo, hi);
        if (poly.length < 3 || _area(poly) < 1e-6) continue;
        door.face([for (final (s, y) in poly) ps(s, y)], null, toward: out);
      }
    }
    // Its top (the window's seal), its card, its edges.
    final t0 = S.beltY(s0), t1 = S.beltY(s1);
    door.face(
      [p(s0, t0, card), p(s1, t1, card), p(s1, t1, sh(s1)), p(s0, t0, sh(s0))],
      _seal,
      toward: _up,
    );
    door.face(
      [p(s0, t0, card), p(s1, t1, card), p(s1, y0, card), p(s0, y0, card)],
      Whole(Atlas.doorCard),
      toward: inn,
    );
    for (final (s, t, way) in [(s0, t0, _fwd), (s1, t1, _aft)]) {
      door.face(
        [
          ps(s, y0),
          if (c > y0 + 0.01) ps(s, c),
          p(s, t, sh(s)),
          p(s, t, card),
          p(s, y0, card),
        ],
        _jamb,
        toward: way,
      );
    }
    door.face(
      [ps(s0, y0), ps(s1, y0), p(s1, y0, card), p(s0, y0, card)],
      _jamb,
      toward: _down,
    );
    if (!dr.framed) return;
    // The window frame and its glass.
    final ft = S.frameTopY, gt = S.glassTopY;
    final topS = dr.topS ?? s0;
    double frontS(double y) => s0 + (y - t0) * (topS - s0) / (ft - t0);
    final o1 = (s0, t0), o2 = (s1, t1), o3 = (s1, ft), o4 = (topS, ft);
    final g1 = (frontS(t0 + 0.003) + 0.04, t0 + 0.003);
    final g2 = (s1 - 0.035, S.beltY(s1 - 0.035) + 0.003);
    final g3 = (s1 - 0.035, gt), g4 = (frontS(gt) + 0.04, gt);
    for (final q in [
      [o1, g1, g4, o4],
      [o4, g4, g3, o3],
      [o3, g3, g2, o2],
    ]) {
      door.face([for (final (s, y) in q) g(s, y)], _trim, toward: out);
      door.face([for (final (s, y) in q) g(s, y, 0.03)], _trim, toward: inn);
    }
    f('glass.$id', mover: id, glass: true).face(
      [
        for (final (s, y) in [g1, g2, g3, g4]) g(s, y, 0.015),
      ],
      _none,
      toward: out,
    );
    if (dr.kind != DoorKind.gullwing) return;
    // A gullwing door: its frame's top up to the roof's edge, and the
    // roof out from its hinge (glass in a frame).
    final top = S.roofEdgeY;
    final rail = [(topS, ft), (s1, ft), (s1, top), (topS, top)];
    door.face([for (final (s, y) in rail) g(s, y)], _trim, toward: out);
    door.face([for (final (s, y) in rail) g(s, y, 0.03)], _trim, toward: inn);
    const band = 0.035, deep = 0.02;
    final hz = S.roofEdgeZ - dr.roofZ + shutGap, ez = S.roofEdgeZ;
    final rows = [
      topS,
      topS + band,
      for (final (s, _) in S.roof)
        if (s > topS + band + 0.02 && s < s1 - band - 0.02) s,
      s1 - band,
      s1,
    ];
    final zs = [hz, hz + band, ez - band, ez];
    Vector3 r(double s, double z, [double drop = 0]) =>
        S.at(s, S.roofY(s, z) - drop, k * z);
    final pane = f('glass.$id', mover: id, glass: true);
    for (var i = 0; i + 1 < rows.length; i++) {
      for (var j = 0; j + 1 < zs.length; j++) {
        final sa = rows[i], sb = rows[i + 1], za = zs[j], zb = zs[j + 1];
        final glass = j == 1 && i > 0 && i + 2 < rows.length;
        (glass ? pane : door).bent(
          r(sa, za),
          r(sa, zb),
          r(sb, zb),
          r(sb, za),
          glass ? _none : _trim,
          toward: _up,
        );
        if (!glass) {
          door.bent(
            r(sa, za, deep),
            r(sa, zb, deep),
            r(sb, zb, deep),
            r(sb, za, deep),
            _trim,
            toward: _down,
          );
        }
      }
    }
  }

  // --- The wheel wells --------------------------------------------------

  void well(double k, double axle) {
    Vector3 p(double s, double y, double z) => S.at(s, y, k * z);
    Vector3 lipAt(double s, double y) => p(s, y, S.sideZ(s, y) - 0.004);
    final body = f('well');
    final a = S.arch(axle);
    final hub = S.at(axle, S.hubY, 0);
    final w = S.wellZ, base = S.base;
    // (A body that stands high: the well's ends come down only to it.)
    final foot = math.min(base, S.hubY);
    for (var i = 0; i + 1 < a.length; i++) {
      final (sa, ya0) = a[i];
      final (sb, yb0) = a[i + 1];
      final ya = math.max(ya0, base), yb = math.max(yb0, base);
      if (ya <= base && yb <= base) continue;
      final mid = S.at((sa + sb) / 2, (ya + yb) / 2, 0);
      body.face(
        [p(sa, ya, w), p(sb, yb, w), lipAt(sb, yb), lipAt(sa, ya)],
        _well,
        toward: Vector3(hub.x - mid.x, hub.y - mid.y, 0),
      );
    }
    if (base < S.hubY) {
      for (final (s, way) in [(a.first.$1, _aft), (a.last.$1, _fwd)]) {
        body.face(
          [p(s, foot, w), p(s, S.hubY, w), lipAt(s, S.hubY), lipAt(s, foot)],
          _well,
          toward: way,
        );
      }
    }
    // Its inner wall.
    body.face(
      [
        for (final (s, y) in a)
          if (y >= base - 1e-9) p(s, y, w) else p(s, base, w),
      ],
      _well,
      toward: Vector3(0, 0, k),
    );
  }

  // --- The nose ---------------------------------------------------------

  void nose() {
    final panel = f('panel.front');
    Vector3 q(double y, double z, [double depth = 0]) =>
        S.at(S.panelS(y) + depth, y, z);
    final y0 = S.panelY0;
    final hy0 = S.head.y0, hy1 = S.head.y1, hz0 = S.head.z0, hz1 = S.head.z1;
    final gz = S.grille.z, gy0 = S.grille.y0, gy1 = S.grille.y1;
    final lampTop = S.nose[1].$1;
    for (final k in [1.0, -1.0]) {
      void flat(double ya, double yb, double za, double zb) {
        panel.face(
          [q(ya, k * za), q(ya, k * zb), q(yb, k * zb), q(yb, k * za)],
          null,
          toward: _fwd,
        );
      }

      void wide(double ya, double yb, [double from = 0]) {
        if (yb - ya < 1e-6) return;
        panel.face(
          [
            q(ya, k * from),
            q(ya, k * S.panelZ(ya)),
            q(yb, k * S.panelZ(yb)),
            q(yb, k * from),
          ],
          null,
          toward: _fwd,
        );
      }

      // The panel round the lamp socket and the grille slot.
      wide(y0, hy0);
      wide(hy0, hy1, hz1);
      flat(hy0, hy1, gz, hz0);
      flat(hy0, gy0, 0, gz);
      flat(gy1, hy1, 0, gz);
      wide(hy1, lampTop);
      // (A cab-over: on up to the windscreen's foot.)
      for (var i = 1; i + 1 < S.nose.length; i++) {
        final ya = S.nose[i].$1, yb = S.nose[i + 1].$1;
        panel.face(
          [
            q(ya, 0),
            q(ya, k * S.panelZ(ya)),
            q(yb, k * S.panelZ(yb)),
            q(yb, 0),
          ],
          null,
          toward: Vector3(1, 0.3, 0),
        );
      }
      // The socket's walls (the lamp set back in it is the kit's).
      final sd = S.socketDepth;
      void wall(double ya, double za, double yb, double zb, Vector3 way) {
        panel.face(
          [q(ya, k * za), q(yb, k * zb), q(yb, k * zb, sd), q(ya, k * za, sd)],
          _chrome,
          toward: way,
        );
      }

      wall(hy0, hz0, hy0, hz1, _up);
      wall(hy1, hz0, hy1, hz1, _down);
      wall(hy0, hz0, hy1, hz0, Vector3(0, 0, k));
      wall(hy0, hz1, hy1, hz1, Vector3(0, 0, -k));
      // The grille slot's side wall.
      final gd = S.grilleDepth;
      if (kit.grilleSurround) {
        panel.face(
          [
            q(gy0, k * gz),
            q(gy1, k * gz),
            q(gy1, k * gz, gd),
            q(gy0, k * gz, gd),
          ],
          _trim,
          toward: Vector3(0, 0, -k),
        );
      }
    }
    final gd = S.grilleDepth;
    if (kit.grilleSurround) {
      panel.face(
        [q(gy0, -gz), q(gy0, gz), q(gy0, gz, gd), q(gy0, -gz, gd)],
        _trim,
        toward: _up,
      );
      panel.face(
        [q(gy1, -gz), q(gy1, gz), q(gy1, gz, gd), q(gy1, -gz, gd)],
        _trim,
        toward: _down,
      );
    }
    // The number plate, standing off the bumper.
    final py = S.plateFY;
    f('plate.front').face(
      [
        S.at(0, py + 0.0825, 0.165),
        S.at(0, py + 0.0825, -0.165),
        S.at(0, py - 0.0825, -0.165),
        S.at(0, py - 0.0825, 0.165),
      ],
      Whole(Atlas.plate),
      toward: _fwd,
    );
    // The scuttle between the bonnet and the windscreen.
    if (S.hasBonnet) {
      f('cowl').quad(
        S.at(S.bonnetS1 + shutGap, S.cowlY, -S.bonnetZ),
        S.at(S.bonnetS1 + shutGap, S.cowlY, S.bonnetZ),
        S.at(S.cowlS, S.cowlY, S.bonnetZ),
        S.at(S.cowlS, S.cowlY, -S.bonnetZ),
        Fitted(Atlas.cowl, turn: true),
        toward: _up,
      );
    }
  }

  // --- The bonnet -------------------------------------------------------

  static const bonnetOpen = 50 * math.pi / 180;

  /// The bonnet's underside at [s]: 25 mm under its top, thinner where
  /// it comes down to the nose's top (it stays clear above it).
  double _bonnetUnder(double s) {
    final top = S.bonnetY(s);
    return math.max(top - 0.025, math.min(top - 0.008, S.panelY1 + 0.006));
  }

  void bonnet() {
    final lid = f('bonnet', mover: 'bonnet');
    final s0 = S.bonnetS0, s1 = S.bonnetS1, bz = S.bonnetZ;
    final nz = S.bonnetNoseZ, cs = S.cornerS;
    movers.add(
      CarMover(
        'bonnet',
        S.at(s1, S.bonnetY(s1), 0),
        Vector3(0, 0, 1),
        bonnetOpen,
      ),
    );
    Vector3 t(double s, double z) =>
        S.at(s, S.bonnetY(s) + S.bonnetCrown(z), z);
    Vector3 u(double s, double z) => S.at(s, _bonnetUnder(s), z);
    final rows = <double>{
      s0,
      cs,
      for (final (s, _) in S.bonnetLine!)
        if (s > cs + 0.02) s,
      if (s1 - cs > 0.5) (cs + s1) / 2,
    }.toList()..sort();
    for (final k in [1.0, -1.0]) {
      // The skin: crowned along its middle.
      for (var i = 0; i + 1 < rows.length; i++) {
        final sa = rows[i], sb = rows[i + 1];
        lid.face(
          [t(sa, 0), t(sa, k * 0.3), t(sb, k * 0.3), t(sb, 0)],
          null,
          toward: _up,
        );
        lid.face(
          [
            t(sa, k * 0.3),
            t(sa, k * (i == 0 ? nz : bz)),
            t(sb, k * bz),
            t(sb, k * 0.3),
          ],
          null,
          toward: _up,
        );
      }
      // Its underside and its edges (seen when it is open).
      final i0 = s0 + 0.014, i1 = s1 - 0.01, iz = bz - 0.015;
      lid.face(
        [
          u(i0, 0),
          u(i0, k * (nz - 0.01)),
          u(cs + 0.005, k * iz),
          u(i1, k * iz),
          u(i1, 0),
        ],
        _bay,
        toward: _down,
      );
      lid.face(
        [t(s0, 0), t(s0, k * nz), u(i0, k * (nz - 0.01)), u(i0, 0)],
        _bay,
        toward: Vector3(1, -1, 0),
      );
      lid.face(
        [
          t(s0, k * nz),
          t(cs, k * bz),
          u(cs + 0.005, k * iz),
          u(i0, k * (nz - 0.01)),
        ],
        _bay,
        toward: Vector3(1, -1, k),
      );
      lid.face(
        [t(cs, k * bz), t(s1, k * bz), u(i1, k * iz), u(cs + 0.005, k * iz)],
        _bay,
        toward: Vector3(0, -1, k),
      );
    }
  }

  // --- The windscreen and the roof ----------------------------------------

  Vector3 _w(double y, double z) => S.at(S.screenS(y), y, z);

  /// The windscreen's glass: its foot and its top, its pillars' width.
  double get screenY1 => S.cowlY + 0.035;
  double get screenY2 => S.roofEdgeY - 0.005;
  static const screenPillar = 0.045;

  void screen() {
    final body = f('body');
    final way = Vector3(S.headerY - S.cowlY, S.headerS - S.cowlS, 0);
    final y0 = S.cowlY, y1 = screenY1, y2 = screenY2, hs = S.headerS;
    final fz = S.roofFlatZ;
    const pillar = screenPillar;
    for (final k in [1.0, -1.0]) {
      double gz(double y) => k * S.glassZ(y);
      body.quad(
        _w(y0, 0),
        _w(y0, gz(y0)),
        _w(y1, gz(y1)),
        _w(y1, 0),
        _trim,
        toward: way,
        slab: 0.26,
      );
      body.face(
        [
          _w(y1, gz(y1) - k * pillar),
          _w(y1, gz(y1)),
          _w(y2, gz(y2)),
          _w(y2, gz(y2) - k * pillar),
        ],
        null,
        toward: way,
      );
      body.face(
        [
          _w(y2, 0),
          _w(y2, k * fz),
          _w(S.roofY(hs, fz), k * fz),
          _w(S.roofY(hs, 0), 0),
        ],
        null,
        toward: way,
      );
      body.face(
        [
          _w(y2, k * fz),
          _w(y2, gz(y2)),
          _w(S.roofEdgeY, gz(S.roofEdgeY)),
          _w(S.roofY(hs, fz), k * fz),
        ],
        null,
        toward: way,
      );
    }
    f('glass.windscreen', glass: true).quad(
      _w(y1, -(S.glassZ(y1) - pillar)),
      _w(y1, S.glassZ(y1) - pillar),
      _w(y2, S.glassZ(y2) - pillar),
      _w(y2, -(S.glassZ(y2) - pillar)),
      _none,
      toward: way,
    );
  }

  Vector3 _r(double s, double z) => (s - S.headerS).abs() < 1e-9
      ? _w(S.roofY(s, z), z)
      : S.at(s, S.roofY(s, z), z);

  void roof() {
    final roof = f('roof');
    // (Gullwing doors: the roof is cut along their hinges and round
    // what they take of it.)
    final gull = [
      for (final d in S.doors)
        if (d.kind == DoorKind.gullwing)
          ((d.topS ?? d.s0) - shutGap, d.s1 + shutGap, S.roofEdgeZ - d.roofZ),
    ];
    final zs = <double>{
      0.0,
      S.roofFlatZ,
      for (final g in gull) g.$3,
      S.roofEdgeZ,
    }.toList()..sort();
    zs.removeWhere((z) => zs.any((o) => o < z && z - o < 1e-6));
    final rows = <double>{
      S.headerS,
      for (final q in S.roof)
        if (q.$1 > S.headerS + 1e-6 && q.$1 < S.roofRearS - 1e-6) q.$1,
      for (final g in gull) ...[g.$1, g.$2],
      S.roofRearS,
    }.toList()..sort();
    for (final k in [1.0, -1.0]) {
      for (var i = 0; i + 1 < rows.length; i++) {
        for (var j = 0; j + 1 < zs.length; j++) {
          final ms = (rows[i] + rows[i + 1]) / 2;
          if (gull.any((g) => ms > g.$1 && ms < g.$2 && zs[j] > g.$3 - 1e-6)) {
            continue;
          }
          roof.bent(
            _r(rows[i], k * zs[j]),
            _r(rows[i], k * zs[j + 1]),
            _r(rows[i + 1], k * zs[j + 1]),
            _r(rows[i + 1], k * zs[j]),
            null,
            toward: _up,
          );
        }
      }
    }
  }

  // --- The tail ---------------------------------------------------------

  Vector3 _t(double y, double z, [double depth = 0]) =>
      S.at(S.tailS(y) - depth, y, z);

  /// How far the rear plate stands in front of the tail (negative: out
  /// behind it): 4 mm, and clear of the tail where it bulges out
  /// between the plate's top and bottom.
  double get _plateOut {
    final y0 = S.plateRY - 0.0825, y1 = S.plateRY + 0.0825;
    final s0 = S.tailS(y0), s1 = S.tailS(y1);
    var bulge = 0.0;
    for (final (y, s, _) in S.tail) {
      if (y <= y0 || y >= y1) continue;
      bulge = math.max(bulge, s - (s0 + (s1 - s0) * (y - y0) / (y1 - y0)));
    }
    return -0.004 - bulge;
  }

  void tail() {
    final panel = f('panel.rear');
    final y0 = S.tailY0, top = S.tailY1;
    final hatch = S.rear is HatchRear ? S.rear as HatchRear : null;
    final yh = hatch == null ? y0 : hatch.y0 - shutGap;
    final lz = hatch == null ? 0.0 : hatch.lowZ + shutGap;
    final tz0 = S.tailLamp.z0, tz1 = S.tailLamp.z1;
    final ty0 = S.tailLamp.y0, ty1 = S.tailLamp.y1;
    for (final k in [1.0, -1.0]) {
      void flat(
        double ya,
        double yb,
        double za,
        double zb,
        double zc,
        double zd,
      ) {
        if (yb - ya < 1e-6) return;
        panel.face(
          [_t(ya, k * za), _t(ya, k * zb), _t(yb, k * zc), _t(yb, k * zd)],
          null,
          toward: _aft,
        );
      }

      // Under the hatch; round the lamp's socket (the lamp is the kit's,
      // as is the exhaust's tip).
      if (hatch != null) flat(y0, yh, 0, lz, lz, 0);
      flat(y0, ty0, lz, S.tailZ(y0), S.tailZ(ty0), lz);
      flat(ty0, ty1, lz, tz0, tz0, lz);
      flat(ty0, ty1, tz1, S.tailZ(ty0), S.tailZ(ty1), tz1);
      final over = [
        ty1,
        for (final q in S.tail)
          if (q.$1 > ty1 + 1e-6 && q.$1 < top - 1e-6) q.$1,
        top,
      ];
      for (var i = 0; i + 1 < over.length; i++) {
        final ya = over[i], yb = over[i + 1];
        flat(ya, yb, lz, S.tailZ(ya), S.tailZ(yb), lz);
      }
      final sd = S.socketDepth;
      void wall(double ya, double za, double yb, double zb, Vector3 way) {
        panel.face(
          [
            _t(ya, k * za),
            _t(yb, k * zb),
            _t(yb, k * zb, sd),
            _t(ya, k * za, sd),
          ],
          _chrome,
          toward: way,
        );
      }

      wall(ty0, tz0, ty0, tz1, _up);
      wall(ty1, tz0, ty1, tz1, _down);
      wall(ty0, tz0, ty1, tz0, Vector3(0, 0, k));
      wall(ty0, tz1, ty1, tz1, Vector3(0, 0, -k));
    }
  }

  // --- The hatch --------------------------------------------------------

  void hatch(HatchRear r) {
    final lid = f('hatch', mover: 'hatch');
    Vector3 h(double y, double z, [double depth = 0]) =>
        S.at(S.backS(y) - depth, y, z);
    final y0 = r.y0, yb = S.rearFootY, lz = r.lowZ - shutGap;
    final top = S.roofEdgeY;
    final g0 = yb + 0.04, g1 = top - 0.04, g2 = top - 0.005;
    const rail = 0.04, low = 0.035, in3 = 0.03;
    final up = yb + shutGap;
    double hz(double y) => S.hatchZ(y);
    final front = S.roofRearS + 0.006;
    double roofEnd(double z) => S.roofY(S.roofRearS, z) - 0.004;
    switch (r.kind) {
      case DoorKind.barn:
        movers.add(
          CarMover(
            'hatch',
            S.at(S.tailS(y0), y0, hz(yb)),
            Vector3(0, 1, 0),
            r.open,
          ),
        );
      default:
        movers.add(
          CarMover(
            'hatch',
            S.at(front, top + 0.02, 0),
            Vector3(0, 0, 1),
            -r.open,
          ),
        );
    }
    for (final k in [1.0, -1.0]) {
      // Below the belt: the skin, its edges and its inner face.
      lid.face(
        [_t(y0, 0), _t(y0, k * lz), _t(yb, k * lz), _t(yb, 0)],
        null,
        toward: _aft,
      );
      lid.face(
        [
          _t(y0, 0, low),
          _t(y0, k * lz, low),
          _t(yb, k * lz, low),
          _t(yb, 0, low),
        ],
        _plastic,
        toward: _fwd,
      );
      lid.face(
        [_t(y0, 0), _t(y0, k * lz), _t(y0, k * lz, low), _t(y0, 0, low)],
        _jamb,
        toward: _down,
      );
      lid.face(
        [
          _t(y0, k * lz),
          _t(yb, k * lz),
          _t(yb, k * lz, low),
          _t(y0, k * lz, low),
        ],
        _jamb,
        toward: Vector3(0, 0, k),
      );
      // Above it: the frame round the glass, and its inner faces.
      final frame = [
        [h(up, 0), h(up, k * hz(up)), h(g0, k * hz(g0)), h(g0, 0)],
        [
          h(g0, k * (hz(g0) - rail)),
          h(g0, k * hz(g0)),
          h(g1, k * hz(g1)),
          h(g1, k * (hz(g1) - rail)),
        ],
        [h(g1, 0), h(g1, k * hz(g1)), h(g2, k * hz(g2)), h(g2, 0)],
      ];
      for (final q in frame) {
        lid.face(q, _trim, toward: _aft);
      }
      for (final (ya, yc) in [(up, g0), (g1, g2)]) {
        lid.face(
          [
            h(ya, 0, in3),
            h(ya, k * (hz(ya) - 0.01), in3),
            h(yc, k * (hz(yc) - 0.01), in3),
            h(yc, 0, in3),
          ],
          _plastic,
          toward: _fwd,
        );
      }
      lid.face(
        [
          h(g0, k * (hz(g0) - rail), in3),
          h(g0, k * (hz(g0) - 0.01), in3),
          h(g1, k * (hz(g1) - 0.01), in3),
          h(g1, k * (hz(g1) - rail), in3),
        ],
        _plastic,
        toward: _fwd,
      );
      // Its shoulder's underside, where it widens over the lamps.
      lid.face(
        [
          h(up, k * lz),
          h(up, k * hz(up)),
          h(up, k * (hz(up) - 0.01), in3),
          h(up, k * lz, in3),
        ],
        _jamb,
        toward: _down,
      );
      // Its top, up to the roof's edge.
      final zs = [0.0, S.roofFlatZ, hz(g2)];
      for (var j = 0; j + 1 < zs.length; j++) {
        final za = zs[j], zb = zs[j + 1];
        lid.bent(
          h(g2, k * za),
          h(g2, k * zb),
          S.at(front, roofEnd(zb), k * zb),
          S.at(front, roofEnd(za), k * za),
          null,
          toward: Vector3(-0.3, 1, 0),
        );
      }
    }
    f('glass.hatch', mover: 'hatch', glass: true).quad(
      h(g0, -(hz(g0) - rail), 0.012),
      h(g0, hz(g0) - rail, 0.012),
      h(g1, hz(g1) - rail, 0.012),
      h(g1, -(hz(g1) - rail), 0.012),
      _none,
      toward: _aft,
    );
    // The number plate.
    final py = S.plateRY;
    f('plate.rear', mover: 'hatch').face(
      [
        _t(py + 0.0825, -0.165, _plateOut),
        _t(py + 0.0825, 0.165, _plateOut),
        _t(py - 0.0825, 0.165, _plateOut),
        _t(py - 0.0825, -0.165, _plateOut),
      ],
      Whole(Atlas.plate),
      toward: _aft,
    );
  }

  // --- A notchback: the back glass, the deck and its lid ---------------------

  void boot(BootRear r) {
    final body = f('body');
    Vector3 h(double y, double z, [double depth = 0]) =>
        S.at(S.backS(y) - depth, y, z);
    final yb = S.rearFootY, top = S.roofEdgeY;
    final g0 = yb + 0.05, g1 = top - 0.045, g2 = top - 0.005;
    const rail = 0.05, in3 = 0.03;
    double gz(double y) => S.glassZ(y);
    for (final k in [1.0, -1.0]) {
      // The panel round the back glass, and its inner faces.
      for (final (ya, yc, from) in [
        (yb, g0, 0.0),
        (g0, g1, -1.0),
        (g1, g2, 0),
      ]) {
        double z0(double y) => from < 0 ? gz(y) - rail : 0;
        body.face(
          [
            h(ya, k * z0(ya)),
            h(ya, k * gz(ya)),
            h(yc, k * gz(yc)),
            h(yc, k * z0(yc)),
          ],
          null,
          toward: _aft,
        );
        body.face(
          [
            h(ya, k * z0(ya), in3),
            h(ya, k * (gz(ya) - 0.01), in3),
            h(yc, k * (gz(yc) - 0.01), in3),
            h(yc, k * z0(yc), in3),
          ],
          _plastic,
          toward: _fwd,
        );
      }
      // Its top, up to the roof's edge.
      final zs = [0.0, S.roofFlatZ, gz(g2)];
      for (var j = 0; j + 1 < zs.length; j++) {
        final za = zs[j], zb = zs[j + 1];
        body.bent(
          h(g2, k * za),
          h(g2, k * zb),
          S.at(S.roofRearS, S.roofY(S.roofRearS, zb), k * zb),
          S.at(S.roofRearS, S.roofY(S.roofRearS, za), k * za),
          null,
          toward: Vector3(-0.3, 1, 0),
        );
      }
    }
    f('glass.back', glass: true).quad(
      h(g0, -(gz(g0) - rail), 0.012),
      h(g0, gz(g0) - rail, 0.012),
      h(g1, gz(g1) - rail, 0.012),
      h(g1, -(gz(g1) - rail), 0.012),
      _none,
      toward: _aft,
    );

    // The deck, round the lid, back to the tail's top.
    final deck = f('deck');
    final tc = S.tailCornerS, endS = S.tailS(S.tailY1);
    final l0 = r.s0, l1 = r.s1, lz = r.lidZ;
    Vector3 d(double s, double z) => S.at(s, S.beltY(s), z);
    double edge(double s) => S.glassZ(S.beltY(s));
    List<double> rowsIn(double a, double b) => <double>{
      a,
      b,
      for (final s in [l0, l1])
        if (s > a && s < b) s,
      for (final (s, _) in S.belt)
        if (s > a + 1e-6 && s < b - 1e-6) s,
    }.toList()..sort();
    final rows = rowsIn(S.rearFootS, tc);
    for (final k in [1.0, -1.0]) {
      for (var i = 0; i + 1 < rows.length; i++) {
        final sa = rows[i], sb = rows[i + 1], m = (sa + sb) / 2;
        final from = m > l0 && m < l1 ? lz : 0.0;
        deck.face(
          [
            d(sa, k * from),
            d(sa, k * edge(sa)),
            d(sb, k * edge(sb)),
            d(sb, k * from),
          ],
          null,
          toward: _up,
        );
      }
      deck.face(
        [
          d(tc, 0),
          d(tc, k * S.shoulderZ(tc)),
          S.at(endS, S.tailY1, k * S.tailZ(S.tailY1)),
          S.at(endS, S.tailY1, 0),
        ],
        null,
        toward: _up,
      );
    }

    // The lid, hinged along its front edge.
    final cover = S.body.engine != EnginePlace.front;
    final id = cover ? CarPose.engineCover : 'hatch';
    const g = shutGap, deep = 0.02;
    final a = l0 + g, b = l1 - g, z = lz - g;
    final lid = f('bootLid', mover: id);
    movers.add(CarMover(id, d(a, 0), Vector3(0, 0, 1), -r.open));
    Vector3 u(double s, double zz) => S.at(s, S.beltY(s) - deep, zz);
    final lr = rowsIn(a, b);
    for (var i = 0; i + 1 < lr.length; i++) {
      final sa = lr[i], sb = lr[i + 1];
      lid.face([d(sa, -z), d(sa, z), d(sb, z), d(sb, -z)], null, toward: _up);
      lid.face([u(sa, -z), u(sa, z), u(sb, z), u(sb, -z)], _bay, toward: _down);
      for (final k in [1.0, -1.0]) {
        lid.face(
          [u(sa, k * z), u(sb, k * z), d(sb, k * z), d(sa, k * z)],
          _bay,
          toward: Vector3(0, 0, k),
        );
      }
    }
    lid.face([u(b, -z), u(b, z), d(b, z), d(b, -z)], _bay, toward: _aft);

    // The engine's bay under it: its floor and walls.
    if (cover) {
      final (b0, b1, by0, _, bz) = S.bay!;
      final bay = f('bay');
      double wall(double s) => S.beltY(s) - 0.03;
      bay.quad(
        S.at(b0, by0, -bz),
        S.at(b0, by0, bz),
        S.at(b1, by0, bz),
        S.at(b1, by0, -bz),
        _under,
        toward: _up,
      );
      for (final (s, way) in [(b0, _aft), (b1, _fwd)]) {
        bay.quad(
          S.at(s, by0, -bz),
          S.at(s, by0, bz),
          S.at(s, wall(s), bz),
          S.at(s, wall(s), -bz),
          _bay,
          toward: way,
        );
      }
      final wr = rowsIn(b0, b1);
      for (final k in [1.0, -1.0]) {
        bay.face(
          [
            S.at(b0, by0, k * bz),
            S.at(b1, by0, k * bz),
            for (final s in wr.reversed) S.at(s, wall(s), k * bz),
          ],
          _bay,
          toward: Vector3(0, 0, -k),
        );
      }
    }
    // The number plate, on the tail's panel.
    final py = S.plateRY;
    f('plate.rear').face(
      [
        _t(py + 0.0825, -0.165, _plateOut),
        _t(py + 0.0825, 0.165, _plateOut),
        _t(py - 0.0825, 0.165, _plateOut),
        _t(py - 0.0825, -0.165, _plateOut),
      ],
      Whole(Atlas.plate),
      toward: _aft,
    );
  }

  // --- A truck: the cab's back and the bed --------------------------------

  void cabBack(BedRear r) {
    final body = f('body');
    final s = cabBackS, w = r.window, top = S.roofEdgeY;
    Vector3 q(double y, double z, [double inset = 0]) => S.at(s - inset, y, z);
    final belt = S.beltY(s), hl = C.headlinerY;
    for (final k in [1.0, -1.0]) {
      double gz(double y) => k * S.glassZ(y);
      // Below the belt, out to the side's skin (in bands: the one
      // behind the bed's front board is cut as the board is).
      final b0 = r.floorY - 0.05, b1 = r.railY;
      body.face(
        [
          q(S.base, 0),
          q(S.base, k * S.sideZ(s, S.base)),
          q(S.crease, k * S.sideZ(s, S.crease)),
          q(b0, k * S.sideZ(s, b0)),
          q(b0, 0),
        ],
        null,
        toward: _aft,
      );
      body.quad(
        q(b0, 0),
        q(b0, k * S.sideZ(s, b0)),
        q(b1, k * S.sideZ(s, b1)),
        q(b1, 0),
        null,
        toward: _aft,
      );
      body.quad(
        q(b1, 0),
        q(b1, k * S.sideZ(s, b1)),
        q(belt, k * S.shoulderZ(s)),
        q(belt, 0),
        null,
        toward: _aft,
      );
      // Round the window.
      void band(double ya, double yb, double from) {
        body.face(
          [q(ya, k * from), q(ya, gz(ya)), q(yb, gz(yb)), q(yb, k * from)],
          null,
          toward: _aft,
        );
      }

      band(belt, w.y0, 0);
      band(w.y0, w.y1, w.z1);
      band(w.y1, top, 0);
      body.face(
        [
          q(top, 0),
          q(top, gz(top)),
          q(S.roofY(s, S.roofFlatZ), k * S.roofFlatZ),
          q(S.roofY(s, 0), 0),
        ],
        null,
        toward: _aft,
      );
      // Inside: the trim under the window and over it.
      const lip = 0.03;
      for (final (ya, yb) in [(C.floorY, w.y0), (w.y1, hl)]) {
        body.face(
          [
            q(ya, 0, lip),
            q(ya, k * C.trimZ, lip),
            q(yb, k * C.trimZ, lip),
            q(yb, 0, lip),
          ],
          _plastic,
          toward: _fwd,
        );
      }
    }
    f('glass.back', glass: true).quad(
      q(w.y0, -w.z1, 0.012),
      q(w.y0, w.z1, 0.012),
      q(w.y1, w.z1, 0.012),
      q(w.y1, -w.z1, 0.012),
      _none,
      toward: _aft,
    );
  }

  /// The engine's well under a lid (a bed's, a deck's): its floor and
  /// its walls up to [top].
  void engineWell(double top) {
    final (b0, b1, by0, _, bz) = S.bay!;
    final bay = f('bay');
    Vector3 p(double s, double y, double z) => S.at(s, y, z);
    bay.quad(
      p(b0, by0, -bz),
      p(b0, by0, bz),
      p(b1, by0, bz),
      p(b1, by0, -bz),
      _under,
      toward: _up,
    );
    // (Its walls have an outside too: nothing of the engine shows
    // through the gap between the cab and the bed, or from below.)
    const skin = 0.006;
    bay.quad(
      p(b0 - skin, by0 - skin, -bz - skin),
      p(b0 - skin, by0 - skin, bz + skin),
      p(b1 + skin, by0 - skin, bz + skin),
      p(b1 + skin, by0 - skin, -bz - skin),
      _under,
      toward: _down,
    );
    for (final (s, way, e) in [(b0, _aft, -skin), (b1, _fwd, skin)]) {
      bay.quad(
        p(s, by0, -bz),
        p(s, by0, bz),
        p(s, top, bz),
        p(s, top, -bz),
        _bay,
        toward: way,
      );
      bay.quad(
        p(s + e, by0 - skin, -bz - skin),
        p(s + e, by0 - skin, bz + skin),
        p(s + e, top, bz + skin),
        p(s + e, top, -bz - skin),
        _under,
        toward: -way,
      );
    }
    for (final k in [1.0, -1.0]) {
      bay.quad(
        p(b0, by0, k * bz),
        p(b1, by0, k * bz),
        p(b1, top, k * bz),
        p(b0, top, k * bz),
        _bay,
        toward: Vector3(0, 0, -k),
      );
      bay.quad(
        p(b0 - skin, by0 - skin, k * (bz + skin)),
        p(b1 + skin, by0 - skin, k * (bz + skin)),
        p(b1 + skin, top, k * (bz + skin)),
        p(b0 - skin, top, k * (bz + skin)),
        _under,
        toward: Vector3(0, 0, k),
      );
    }
  }

  /// The bed's back end (the tailgate's outer face).
  double get bedEndS => S.tailS(S.tailY1);

  void bed(BedRear r) {
    final bed = f('bed');
    final s0 = r.s0, s1 = bedEndS, t = r.wall;
    final fy = r.floorY, ry = r.railY, y0 = fy + 0.004;
    final zo = S.w2 - r.inset, zi = zo - t;
    Vector3 p(double s, double y, double z) => S.at(s, y, z);
    // The floor (round the engine's lid).
    void floor(double sa, double sb, double za, double zb) => bed.quad(
      p(sa, fy, za),
      p(sa, fy, zb),
      p(sb, fy, zb),
      p(sb, fy, za),
      null,
      toward: _up,
      slab: 0.75,
    );
    if (r.lid case (final l0, final l1, final lz)) {
      floor(s0 + t, l0, -zi, zi);
      floor(l0, l1, -zi, -lz);
      floor(l0, l1, lz, zi);
      floor(l1, s1 - t, -zi, zi);
      const g = shutGap, deep = 0.02;
      final lid = f('engineCover', mover: CarPose.engineCover);
      movers.add(
        CarMover(
          CarPose.engineCover,
          p(l0 + g, fy, 0),
          Vector3(0, 0, 1),
          -72 * math.pi / 180,
        ),
      );
      final a = l0 + g, b = l1 - g, z = lz - g;
      lid.quad(
        p(a, fy, -z),
        p(a, fy, z),
        p(b, fy, z),
        p(b, fy, -z),
        null,
        toward: _up,
      );
      lid.quad(
        p(a, fy - deep, -z),
        p(a, fy - deep, z),
        p(b, fy - deep, z),
        p(b, fy - deep, -z),
        _bay,
        toward: _down,
      );
      lid.quad(
        p(b, fy - deep, -z),
        p(b, fy - deep, z),
        p(b, fy, z),
        p(b, fy, -z),
        _bay,
        toward: _aft,
      );
      for (final k in [1.0, -1.0]) {
        lid.quad(
          p(a, fy - deep, k * z),
          p(b, fy - deep, k * z),
          p(b, fy, k * z),
          p(a, fy, k * z),
          _bay,
          toward: Vector3(0, 0, k),
        );
      }
      engineWell(fy - 0.03);
    } else {
      floor(s0 + t, s1 - t, -zi, zi);
    }
    // The front board.
    bed.quad(
      p(s0, fy - 0.05, -zo),
      p(s0, fy - 0.05, zo),
      p(s0, ry, zo),
      p(s0, ry, -zo),
      _jamb,
      toward: _fwd,
    );
    bed.quad(
      p(s0 + t, fy, -zi),
      p(s0 + t, fy, zi),
      p(s0 + t, ry, zi),
      p(s0 + t, ry, -zi),
      null,
      toward: _aft,
    );
    bed.quad(
      p(s0, ry, -zi),
      p(s0, ry, zi),
      p(s0 + t, ry, zi),
      p(s0 + t, ry, -zi),
      _jamb,
      toward: _up,
    );
    for (final k in [1.0, -1.0]) {
      final out = Vector3(0, 0, k);
      final side = f('bed.${k > 0 ? 'right' : 'left'}');
      // A drop side: outside, inside, top and ends.
      side.quad(
        p(s0, y0, k * zo),
        p(s1, y0, k * zo),
        p(s1, ry, k * zo),
        p(s0, ry, k * zo),
        null,
        toward: out,
      );
      side.quad(
        p(s0 + t, fy, k * zi),
        p(s1 - t, fy, k * zi),
        p(s1 - t, ry, k * zi),
        p(s0 + t, ry, k * zi),
        null,
        toward: -out,
      );
      side.quad(
        p(s0, ry, k * zi),
        p(s1, ry, k * zi),
        p(s1, ry, k * zo),
        p(s0, ry, k * zo),
        _jamb,
        toward: _up,
      );
      side.face(
        [
          p(s1, y0, k * zi),
          p(s1, y0, k * zo),
          p(s1, ry, k * zo),
          p(s1, ry, k * zi),
        ],
        null,
        toward: _aft,
      );
      side.face(
        [
          p(s1 - t, fy, k * zi),
          p(s1, y0, k * zi),
          p(s1, ry, k * zi),
          p(s1 - t, ry, k * zi),
        ],
        _jamb,
        toward: -out,
      );
      // The shelf under it, on the apron's top.
      final ay = fy - 0.005;
      f('apron.${k > 0 ? 'right' : 'left'}').quad(
        p(s0, ay, k * (zi - 0.01)),
        p(S.tailCornerS, ay, k * (zi - 0.01)),
        p(S.tailCornerS, ay, k * S.shoulderZ(S.tailCornerS)),
        p(s0, ay, k * S.shoulderZ(s0)),
        _jamb,
        toward: _up,
      );
    }
    // The tailgate: between the sides, hinged along its foot.
    final gate = f('tailgate', mover: 'hatch');
    final gz = zi - shutGap, g0 = s1 - t;
    movers.add(CarMover('hatch', p(s1, fy, 0), Vector3(0, 0, 1), math.pi / 2));
    gate.quad(
      p(s1, y0, -gz),
      p(s1, y0, gz),
      p(s1, ry, gz),
      p(s1, ry, -gz),
      null,
      toward: _aft,
    );
    gate.quad(
      p(g0, y0, -gz),
      p(g0, y0, gz),
      p(g0, ry, gz),
      p(g0, ry, -gz),
      _jamb,
      toward: _fwd,
    );
    gate.quad(
      p(g0, ry, -gz),
      p(g0, ry, gz),
      p(s1, ry, gz),
      p(s1, ry, -gz),
      _jamb,
      toward: _up,
    );
    gate.quad(
      p(g0, y0, -gz),
      p(g0, y0, gz),
      p(s1, y0, gz),
      p(s1, y0, -gz),
      _jamb,
      toward: _down,
    );
    for (final k in [1.0, -1.0]) {
      gate.face(
        [
          p(g0, y0, k * gz),
          p(s1, y0, k * gz),
          p(s1, ry, k * gz),
          p(g0, ry, k * gz),
        ],
        _jamb,
        toward: Vector3(0, 0, k),
      );
    }
    // The guard frame behind the cab: two posts and a rail.
    final guard = f('bed.guard');
    final gs = s0 + t / 2, gy = S.roofEdgeY - 0.06, gzz = zo - 0.05;
    for (final k in [1.0, -1.0]) {
      guard.bar(
        p(gs, ry, k * gzz),
        p(gs, gy, k * gzz),
        0.03,
        _trim,
        open: 'first',
      );
    }
    guard.bar(
      p(gs, gy + 0.015, -(gzz - 0.015)),
      p(gs, gy + 0.015, gzz - 0.015),
      0.03,
      _trim,
    );
    // The number plate, on the tail's panel.
    final py = S.plateRY;
    f('plate.rear').face(
      [
        _t(py + 0.0825, -0.165, _plateOut),
        _t(py + 0.0825, 0.165, _plateOut),
        _t(py - 0.0825, 0.165, _plateOut),
        _t(py - 0.0825, -0.165, _plateOut),
      ],
      Whole(Atlas.plate),
      toward: _aft,
    );
  }

  // --- A coupe: the back window and the deck behind it ---------------------

  /// The back window's glass: its foot and top, its pillars' width.
  double get lightY0 => S.rearFootY + 0.035;
  double get lightY1 => S.roofEdgeY - 0.04;
  static const lightPillar = 0.045;

  void backLight(DeckRear r) {
    final body = f('body');
    Vector3 h(double y, double z, [double depth = 0]) =>
        S.at(S.backS(y) - depth, y, z);
    final fy = S.rearFootY, top = S.roofEdgeY;
    final g0 = lightY0, g1 = lightY1, fz = S.roofFlatZ;
    final way = Vector3(-(top - fy), S.rearFootS - S.backTopS, 0);
    const rail = lightPillar, lip = 0.03;
    for (final k in [1.0, -1.0]) {
      double gz(double y) => k * S.glassZ(y);
      // Round the glass, and up to the roof's end.
      for (final (ya, yb, from) in [(fy, g0, 0.0), (g1, top, 0.0)]) {
        body.face(
          [h(ya, from), h(ya, gz(ya)), h(yb, gz(yb)), h(yb, from)],
          null,
          toward: way,
        );
        body.face(
          [
            h(ya, 0, lip),
            h(ya, gz(ya) - k * 0.01, lip),
            h(yb, gz(yb) - k * 0.01, lip),
            h(yb, 0, lip),
          ],
          _plastic,
          toward: _fwd,
        );
      }
      body.face(
        [
          h(g0, gz(g0) - k * rail),
          h(g0, gz(g0)),
          h(g1, gz(g1)),
          h(g1, gz(g1) - k * rail),
        ],
        null,
        toward: way,
      );
      body.face(
        [
          h(top, 0),
          h(top, gz(top)),
          S.at(S.roofRearS, S.roofY(S.roofRearS, fz), k * fz),
          S.at(S.roofRearS, S.roofY(S.roofRearS, 0), 0),
        ],
        null,
        toward: way,
      );
    }
    f('glass.back', glass: true).quad(
      h(g0, -(S.glassZ(g0) - rail), 0.012),
      h(g0, S.glassZ(g0) - rail, 0.012),
      h(g1, S.glassZ(g1) - rail, 0.012),
      h(g1, -(S.glassZ(g1) - rail), 0.012),
      _none,
      toward: way,
    );
    // The fins behind the pillars, down to the deck's sides.
    if (r.sailS case final ss?) {
      final foot = [
        (S.rearFootS, fy),
        for (final (s, y) in S.belt)
          if (s > S.rearFootS && s < ss) (s, y),
        (ss, S.beltY(ss)),
      ];
      for (final k in [1.0, -1.0]) {
        Vector3 g(double s, double y, [double inset = 0]) =>
            S.at(s, y, k * (S.glassZ(y) - inset));
        final poly = [...foot, (S.backTopS, top)];
        body.face(
          [for (final (s, y) in poly) g(s, y)],
          null,
          toward: Vector3(0, 0, k),
        );
        body.face(
          [for (final (s, y) in poly) g(s, y, lip)],
          null,
          toward: Vector3(0, 0, -k),
        );
        final (es, ey) = foot.last;
        body.face(
          [
            g(S.backTopS, top),
            g(es, ey),
            g(es, ey, lip),
            g(S.backTopS, top, lip),
          ],
          null,
          toward: way,
        );
      }
    }
    // Inside: the wall behind the seats and the shelf under the glass.
    final c = f('cabin');
    final b1 = C.endS, tz = C.trimZ, shelf = fy - 0.02;
    final sz = S.glassZ(fy) - 0.02;
    c.quad(
      S.at(b1, C.floorY, -tz),
      S.at(b1, C.floorY, tz),
      S.at(b1, shelf, tz),
      S.at(b1, shelf, -tz),
      _plastic,
      toward: _fwd,
    );
    c.quad(
      S.at(b1, shelf, -sz),
      S.at(b1, shelf, sz),
      S.at(S.rearFootS, shelf, sz),
      S.at(S.rearFootS, shelf, -sz),
      _carpet,
      toward: _up,
    );
  }

  void deck(DeckRear r) {
    final deck = f('deck');
    final s0 = S.rearFootS, tc = S.tailCornerS, s1 = S.tailS(S.tailY1);
    final (l0, l1, lz) = r.lid;
    double dy(double s) => s >= s1 - 1e-9 ? S.tailY1 : S.beltY(s);
    // (Out to the shelf along the side's top; its end as wide as the
    // tail.)
    double dz(double s) {
      final at = S.glassZ(S.beltY(tc));
      return s <= tc
          ? S.glassZ(S.beltY(s))
          : at + (S.tailZ(S.tailY1) - at) * (s - tc) / (s1 - tc);
    }

    Vector3 p(double s, double z, [double drop = 0]) =>
        S.at(s, dy(s) - drop, z);
    final rows = <double>{
      s0,
      l0,
      l1,
      tc,
      s1,
      for (final (s, _) in S.belt)
        if (s > s0 && s < s1) s,
    }.toList()..sort();
    for (final k in [1.0, -1.0]) {
      for (var i = 0; i + 1 < rows.length; i++) {
        final sa = rows[i], sb = rows[i + 1], m = (sa + sb) / 2;
        final from = m > l0 && m < l1 ? k * lz : 0.0;
        deck.bent(
          p(sa, from),
          p(sa, k * dz(sa)),
          p(sb, k * dz(sb)),
          p(sb, from),
          null,
          toward: _up,
        );
      }
    }
    // The lid, hinged at its front.
    const g = shutGap, deep = 0.02;
    final id = r.engine ? CarPose.engineCover : 'hatch';
    final lid = f(r.engine ? 'engineCover' : 'bootLid', mover: id);
    final a = l0 + g, b = l1 - g, z = lz - g;
    movers.add(CarMover(id, p(a, 0), Vector3(0, 0, 1), -r.open));
    lid.quad(p(a, -z), p(a, z), p(b, z), p(b, -z), null, toward: _up);
    lid.quad(
      p(a, -z, deep),
      p(a, z, deep),
      p(b, z, deep),
      p(b, -z, deep),
      _bay,
      toward: _down,
    );
    lid.quad(
      p(b, -z, deep),
      p(b, z, deep),
      p(b, z),
      p(b, -z),
      _bay,
      toward: _aft,
    );
    for (final k in [1.0, -1.0]) {
      lid.quad(
        p(a, k * z, deep),
        p(b, k * z, deep),
        p(b, k * z),
        p(a, k * z),
        _bay,
        toward: Vector3(0, 0, k),
      );
    }
    if (r.engine && S.bay != null) {
      engineWell(math.min(dy(S.bay!.$1), dy(S.bay!.$2)) - 0.03);
    }
    // The number plate, on the tail's panel.
    final py = S.plateRY;
    f('plate.rear').face(
      [
        _t(py + 0.0825, -0.165, _plateOut),
        _t(py + 0.0825, 0.165, _plateOut),
        _t(py - 0.0825, 0.165, _plateOut),
        _t(py - 0.0825, -0.165, _plateOut),
      ],
      Whole(Atlas.plate),
      toward: _aft,
    );
  }

  // --- A deck behind the cabin: the top's back and the deck ----------------

  void topBack(PanelDeckRear r) {
    final body = f('body');
    final w = r.window, fy = S.rearFootY, top = S.roofEdgeY;
    Vector3 h(double y, double z, [double inset = 0]) =>
        S.at(S.backS(y) - inset, y, z);
    final way = Vector3(-(top - fy), S.rearFootS - S.backTopS, 0);
    final fz = S.roofFlatZ, rs = S.roofRearS;
    for (final k in [1.0, -1.0]) {
      double gz(double y) => k * S.glassZ(y);
      // Round the window, out to the last pillars.
      void band(double ya, double yb, double from) {
        body.face(
          [h(ya, k * from), h(ya, gz(ya)), h(yb, gz(yb)), h(yb, k * from)],
          null,
          toward: way,
        );
        body.face(
          [
            h(ya, k * from, 0.025),
            h(ya, gz(ya) - k * 0.03, 0.025),
            h(yb, gz(yb) - k * 0.03, 0.025),
            h(yb, k * from, 0.025),
          ],
          _liner,
          toward: -way,
        );
      }

      band(fy, w.y0, 0);
      band(w.y0, w.y1, w.z1);
      band(w.y1, top, 0);
      // Up to the roof's back edge.
      body.face(
        [
          h(top, 0),
          h(top, k * fz),
          S.at(rs, S.roofY(rs, fz), k * fz),
          S.at(rs, S.roofY(rs, 0), 0),
        ],
        null,
        toward: way,
      );
      body.face(
        [h(top, k * fz), h(top, gz(top)), S.at(rs, S.roofY(rs, fz), k * fz)],
        null,
        toward: way,
      );
    }
    f('glass.back', glass: true).quad(
      h(w.y0, -w.z1, 0.012),
      h(w.y0, w.z1, 0.012),
      h(w.y1, w.z1, 0.012),
      h(w.y1, -w.z1, 0.012),
      _none,
      toward: way,
    );
    // Inside: the wall behind the seats and the shelf under the window.
    final c = f('cabin');
    final b1 = C.endS, shelfY = fy - 0.012, sz = S.glassZ(fy) - 0.02;
    c.quad(
      S.at(b1, C.floorY, -C.trimZ),
      S.at(b1, C.floorY, C.trimZ),
      S.at(b1, shelfY, C.trimZ),
      S.at(b1, shelfY, -C.trimZ),
      _plastic,
      toward: _fwd,
    );
    c.quad(
      S.at(b1, shelfY, -sz),
      S.at(b1, shelfY, sz),
      S.at(S.rearFootS - 0.012, shelfY, sz),
      S.at(S.rearFootS - 0.012, shelfY, -sz),
      _carpet,
      toward: _up,
    );
  }

  void panelDeck(PanelDeckRear r) {
    final deck = f('deck');
    final (l0, l1, lz) = r.lid;
    final tc = S.tailCornerS, s0 = S.rearFootS;
    Vector3 p(double s, double z) => S.at(s, S.beltY(s), z);
    // The deck's skin between the sides' shoulders, round the lid.
    final at = <double>{
      s0,
      l0,
      l1,
      tc,
      for (final (s, _) in S.belt)
        if (s > s0 && s < tc) s,
    }.toList()..sort();
    for (final k in [1.0, -1.0]) {
      for (var i = 0; i + 1 < at.length; i++) {
        final sa = at[i], sb = at[i + 1], m = (sa + sb) / 2;
        final from = m > l0 && m < l1 ? lz : 0.0;
        deck.bent(
          p(sa, k * from),
          p(sa, k * S.glassZ(S.beltY(sa))),
          p(sb, k * S.glassZ(S.beltY(sb))),
          p(sb, k * from),
          null,
          toward: _up,
        );
      }
      // Its end, down to the tail's top edge.
      final ty = S.tailY1;
      deck.bent(
        p(tc, 0),
        p(tc, k * S.shoulderZ(tc)),
        _t(ty, k * S.tailZ(ty)),
        _t(ty, 0),
        null,
        toward: _up,
      );
    }
    // The lid, hinged along its front.
    const g = shutGap, deep = 0.02;
    final lid = f('engineCover', mover: CarPose.engineCover);
    final a = l0 + g, b = l1 - g, z = lz - g;
    movers.add(
      CarMover(CarPose.engineCover, p(a, 0), Vector3(0, 0, 1), -r.open),
    );
    Vector3 u(double s, double zz) => S.at(s, S.beltY(s) - deep, zz);
    lid.quad(p(a, -z), p(a, z), p(b, z), p(b, -z), null, toward: _up);
    lid.quad(u(a, -z), u(a, z), u(b, z), u(b, -z), _bay, toward: _down);
    for (final (s, way) in [(a, _fwd), (b, _aft)]) {
      lid.quad(u(s, -z), u(s, z), p(s, z), p(s, -z), _bay, toward: way);
    }
    for (final k in [1.0, -1.0]) {
      lid.quad(
        u(a, k * z),
        u(b, k * z),
        p(b, k * z),
        p(a, k * z),
        _bay,
        toward: Vector3(0, 0, k),
      );
    }
    // The bay under it: its floor and walls (with an outside: nothing
    // of the engine shows from below).
    final (b0, b1, by0, _, bz) = S.bay!;
    final bay = f('bay');
    final top = math.min(S.beltY(b0), S.beltY(b1)) - 0.03;
    const skin = 0.006;
    Vector3 q(double s, double y, double zz) => S.at(s, y, zz);
    bay.quad(
      q(b0, by0, -bz),
      q(b0, by0, bz),
      q(b1, by0, bz),
      q(b1, by0, -bz),
      _under,
      toward: _up,
    );
    bay.quad(
      q(b0 - skin, by0 - skin, -bz - skin),
      q(b0 - skin, by0 - skin, bz + skin),
      q(b1 + skin, by0 - skin, bz + skin),
      q(b1 + skin, by0 - skin, -bz - skin),
      _under,
      toward: _down,
    );
    for (final (s, way, e) in [(b0, _aft, -skin), (b1, _fwd, skin)]) {
      bay.quad(
        q(s, by0, -bz),
        q(s, by0, bz),
        q(s, top, bz),
        q(s, top, -bz),
        _bay,
        toward: way,
      );
      bay.quad(
        q(s + e, by0 - skin, -bz - skin),
        q(s + e, by0 - skin, bz + skin),
        q(s + e, top, bz + skin),
        q(s + e, top, -bz - skin),
        _under,
        toward: -way,
      );
    }
    for (final k in [1.0, -1.0]) {
      bay.quad(
        q(b0, by0, k * bz),
        q(b1, by0, k * bz),
        q(b1, top, k * bz),
        q(b0, top, k * bz),
        _bay,
        toward: Vector3(0, 0, -k),
      );
      bay.quad(
        q(b0 - skin, by0 - skin, k * (bz + skin)),
        q(b1 + skin, by0 - skin, k * (bz + skin)),
        q(b1 + skin, top, k * (bz + skin)),
        q(b0 - skin, top, k * (bz + skin)),
        _under,
        toward: Vector3(0, 0, k),
      );
    }
    // The number plate, on the tail's panel.
    final py = S.plateRY;
    f('plate.rear').face(
      [
        _t(py + 0.0825, -0.165, _plateOut),
        _t(py + 0.0825, 0.165, _plateOut),
        _t(py - 0.0825, 0.165, _plateOut),
        _t(py - 0.0825, -0.165, _plateOut),
      ],
      Whole(Atlas.plate),
      toward: _aft,
    );
  }

  // --- The underside ----------------------------------------------------

  void underside() {
    final u = f('under');
    final y = S.base, w = S.wellZ;
    final z = S.w2 - S.tuck;
    final f0 = S.frontAxle - S.archR, f1 = S.frontAxle + S.archR;
    final r0 = S.rearAxle - S.archR, r1 = S.rearAxle + S.archR;
    void rect(double sa, double sb, double half) => u.quad(
      S.at(sa, y, -half),
      S.at(sa, y, half),
      S.at(sb, y, half),
      S.at(sb, y, -half),
      _under,
      toward: _down,
      slab: 0.75,
    );
    rect(f0, f1, w);
    rect(f1, r0, z);
    rect(r0, r1, w);
    final (_, fs, fh) = S.bumperFront.first;
    final (_, rs, rh) = S.bumperRear.first;
    for (final k in [1.0, -1.0]) {
      u.face(
        [
          S.at(fs, y, 0),
          S.at(fs, y, k * fh),
          if (S.cornerS < f0 - 0.01) S.at(S.cornerS, y, k * z),
          S.at(f0, y, k * z),
          S.at(f0, y, 0),
        ],
        _under,
        toward: _down,
      );
      u.face(
        [
          S.at(r1, y, 0),
          S.at(r1, y, k * z),
          if (S.tailCornerS > r1 + 0.01) S.at(S.tailCornerS, y, k * z),
          S.at(rs, y, k * rh),
          S.at(rs, y, 0),
        ],
        _under,
        toward: _down,
      );
    }
  }

  // --- The cabin's floor, walls and roof lining -----------------------------

  void cabin() {
    final c = f('cabin');
    final fy = C.floorY, tz = C.trimZ, b0 = C.bulkheadS, b1 = C.endS;
    final first = S.doors.first, last = S.doors.last;
    final j0 = first.s0 - 0.002, j1 = last.s1 + shutGap;
    final kickY = S.beltY(first.s0) - 0.01;
    final trimY = math.min(S.beltY(j1), S.beltY(b1)) + 0.0 - 0.04;
    // (Under a seat box there is no floor to see.)
    final floorEnd = C.seatBox?.$1 ?? b1;
    // A wheel arch that rises into a cabin wider than its wells: the
    // floor and side trim stop at the well over it and a hump closes it.
    final wz = S.wellZ - 0.005, humpY = S.hubY + S.archR + 0.01;
    final humps = S.cabinHumps;
    // [a]..[b] without the humps' spans.
    List<(double, double)> clear(double a, double b) {
      final out = <(double, double)>[];
      var at = a;
      for (final (h0, h1) in humps) {
        if (h1 <= at || h0 >= b) continue;
        if (h0 > at) out.add((at, h0));
        at = math.max(at, h1);
      }
      if (at < b) out.add((at, b));
      return out;
    }

    // [a]..[b] cut where the humps start and end (and at [more]), each
    // piece with whether it is over one.
    List<(double, double, bool)> pieces(
      double a,
      double b, [
      List<double> more = const [],
    ]) {
      final cuts = <double>{
        a,
        b,
        for (final m in more)
          if (m > a && m < b) m,
      };
      for (final (h0, h1) in humps) {
        if (h0 > a && h0 < b) cuts.add(h0);
        if (h1 > a && h1 < b) cuts.add(h1);
      }
      final xs = cuts.toList()..sort();
      return [
        for (var i = 0; i + 1 < xs.length; i++)
          (
            xs[i],
            xs[i + 1],
            humps.any((h) => h.$1 < xs[i + 1] - 1e-9 && h.$2 > xs[i] + 1e-9),
          ),
      ];
    }

    final fz = humps.isEmpty ? tz : wz;
    c.quad(
      S.at(b0, fy, -fz),
      S.at(b0, fy, fz),
      S.at(floorEnd, fy, fz),
      S.at(floorEnd, fy, -fz),
      _carpet,
      toward: _up,
      slab: C.seatBox == null ? 0.55 : 0.3,
    );
    c.quad(
      S.at(b0, fy, -fz),
      S.at(b0, fy, fz),
      S.at(b0, C.dashTopY - 0.005, fz),
      S.at(b0, C.dashTopY - 0.005, -fz),
      _dark,
      toward: _aft,
    );
    if (humps.isNotEmpty) {
      final overFront = humps.any((h) => h.$1 <= b0 + 1e-9);
      for (final k in [1.0, -1.0]) {
        Vector3 p(double s, double y, double z) => S.at(s, y, k * z);
        for (final (a, b) in clear(b0, floorEnd)) {
          c.quad(
            p(a, fy, wz),
            p(b, fy, wz),
            p(b, fy, tz),
            p(a, fy, tz),
            _carpet,
            toward: _up,
          );
        }
        final wy = overFront ? humpY : fy;
        c.face(
          [
            p(b0, wy, wz),
            p(b0, wy, tz),
            p(b0, C.dashTopY - 0.005, tz),
            p(b0, C.dashTopY - 0.005, wz),
          ],
          _dark,
          toward: _aft,
        );
        // (Behind a seat box's front a hump rises from the box's top,
        // not from the floor inside it.)
        double base(double s) => switch (C.seatBox) {
          (final bs, final by) when s >= bs - 1e-9 => by,
          _ => fy,
        };
        for (final (h0, h1) in humps) {
          c.quad(
            p(h0, humpY, wz),
            p(h1, humpY, wz),
            p(h1, humpY, tz),
            p(h0, humpY, tz),
            _plastic,
            toward: _up,
          );
          final bs = C.seatBox?.$1;
          for (final (a, b) in [
            if (bs != null && bs > h0 + 1e-9 && bs < h1 - 1e-9) ...[
              (h0, bs),
              (bs, h1),
            ] else
              (h0, h1),
          ]) {
            final y0 = base(a);
            c.quad(
              p(a, y0, wz),
              p(b, y0, wz),
              p(b, humpY, wz),
              p(a, humpY, wz),
              _plastic,
              toward: Vector3(0, 0, -k),
            );
          }
          for (final (s, way, end) in [(h0, _fwd, false), (h1, _aft, true)]) {
            if (s <= b0 + 1e-9 || s >= b1 - 1e-9) continue;
            final y0 = base(end ? s - 1e-6 : s);
            c.face(
              [p(s, y0, wz), p(s, y0, tz), p(s, humpY, tz), p(s, humpY, wz)],
              _plastic,
              toward: way,
            );
          }
        }
      }
    }
    var hz = C.trimZ + 0.06 < S.roofEdgeZ ? S.roofEdgeZ - 0.032 : C.trimZ;
    // (Never out through the sides at the roof's edge: a cabin trimmed
    // wider than its glass lines leans in to there.)
    hz = math.min(hz, S.roofEdgeZ - 0.032);
    // (Between gullwing doors: only under what stays of the roof.)
    for (final d in S.doors) {
      if (d.kind == DoorKind.gullwing) {
        hz = math.min(hz, S.roofEdgeZ - d.roofZ - 0.01);
      }
    }
    // (A cab: it stops at the back wall's trim.)
    final linerEnd = S.rear is BedRear ? cabBackS - 0.03 : S.roofRearS + 0.01;
    // (From behind the windscreen's glass at its height.)
    final linerS = math.max(S.headerS - 0.04, S.screenS(C.headlinerY) + 0.01);
    f('headliner').quad(
      S.at(linerS, C.headlinerY, -hz),
      S.at(linerS, C.headlinerY, hz),
      S.at(linerEnd, C.headlinerY, hz),
      S.at(linerEnd, C.headlinerY, -hz),
      _liner,
      toward: _down,
    );
    // The step the seats stand on.
    if (C.seatBox case (final bs, final by)) {
      c.quad(
        S.at(bs, fy, -tz),
        S.at(bs, fy, tz),
        S.at(bs, by, tz),
        S.at(bs, by, -tz),
        _plastic,
        toward: _fwd,
      );
      // (Over a hump that rises through it, only out to the well: the
      // hump's top stands over the rest.)
      for (final (a, b, over) in pieces(bs, b1)) {
        final z = over ? wz : tz;
        c.quad(
          S.at(a, by, -z),
          S.at(a, by, z),
          S.at(b, by, z),
          S.at(b, by, -z),
          _carpet,
          toward: _up,
          slab: 0.22,
        );
      }
    }
    final hatch = S.rear is HatchRear ? S.rear as HatchRear : null;
    // The boot's end: under the hatch's opening and beside it.
    final sillTop = (hatch?.y0 ?? 0) - 0.005,
        hlz = (hatch?.lowZ ?? 0) + shutGap;
    if (hatch != null) {
      c.quad(
        S.at(b1, fy, -tz),
        S.at(b1, fy, tz),
        S.at(b1, sillTop, tz),
        S.at(b1, sillTop, -tz),
        _plastic,
        toward: _fwd,
      );
      c.quad(
        S.at(b1, sillTop, -hlz),
        S.at(b1, sillTop, hlz),
        S.at(S.tailS(sillTop) - 0.009, sillTop, hlz),
        S.at(S.tailS(sillTop) - 0.009, sillTop, -hlz),
        _jamb,
        toward: _up,
      );
    }
    // A notchback: the wall behind the seats and the shelf under the
    // back glass.
    if (S.rear is BootRear) {
      final sy = S.rearFootY - 0.012, sz = S.glassZ(sy) - 0.02;
      c.face(
        [
          S.at(b1, fy, -tz),
          S.at(b1, fy, tz),
          S.at(b1, trimY, tz),
          S.at(b1, sy, sz),
          S.at(b1, sy, -sz),
          S.at(b1, trimY, -tz),
        ],
        _plastic,
        toward: _fwd,
      );
      c.quad(
        S.at(b1, sy, -sz),
        S.at(b1, sy, sz),
        S.at(S.rearFootS, sy, sz),
        S.at(S.rearFootS, sy, -sz),
        _plastic,
        toward: _up,
      );
    }
    for (final k in [1.0, -1.0]) {
      Vector3 p(double s, double y, double z) => S.at(s, y, k * z);
      final inn = Vector3(0, 0, -k);
      // (Inside the body's side where the floor meets it: a low floor
      // stays within the sill's skin.)
      var sillZ = S.w2 - 0.015;
      for (final door in S.doors) {
        for (final s in [door.s0, (door.s0 + door.s1) / 2, door.s1]) {
          sillZ = math.min(sillZ, S.sideZ(s, fy) - 0.008);
        }
      }
      // Beside the seats: out to the doors, the sill's top (a high
      // door: a wall up to its foot).
      for (final door in S.doors) {
        final a = door == first ? j0 : door.s0 - shutGap;
        final b = door.s1 + shutGap;
        final step = door.y0 - 0.005;
        if (step > fy + 0.02) {
          c.quad(
            p(a, fy, tz),
            p(b, fy, tz),
            p(b, step, tz),
            p(a, step, tz),
            _plastic,
            toward: inn,
          );
          c.quad(
            p(a, step, tz),
            p(b, step, tz),
            p(b, step, sillZ),
            p(a, step, sillZ),
            _trim,
            toward: _up,
          );
        } else {
          final mid = math.min(0.6, sillZ - 0.03);
          c.quad(
            p(a, fy, tz),
            p(b, fy, tz),
            p(b, fy, mid),
            p(a, fy, mid),
            _carpet,
            toward: _up,
            slab: 0.55,
          );
          c.quad(
            p(a, fy, mid),
            p(b, fy, mid),
            p(b, fy, sillZ),
            p(a, fy, sillZ),
            _trim,
            toward: _up,
          );
        }
      }
      // Ahead of the door: the footwell's side and the door's front
      // post.
      for (final (a, b, over) in pieces(b0, j0)) {
        final y = over ? humpY : fy;
        c.face(
          [p(a, y, tz), p(b, y, tz), p(b, kickY, tz), p(a, kickY, tz)],
          _plastic,
          toward: inn,
        );
      }
      // (A high door: the posts from its step up; below it is the
      // body's side, round the wheel's well.)
      double postFoot(ShellDoor d) => math.max(fy, d.y0 - 0.005);
      final f0 = postFoot(first), f1 = postFoot(last);
      c.face(
        [
          p(j0, f0, tz),
          p(j0, f0, sillZ),
          p(j0, kickY, sillZ),
          p(j0, kickY, tz),
        ],
        _jamb,
        toward: _aft,
      );
      // Behind it: the back post, the side trim and its top under the
      // glass.
      final jy = S.beltY(j1) - 0.004;
      c.face(
        [p(j1, f1, tz), p(j1, f1, sillZ), p(j1, jy, sillZ), p(j1, jy, tz)],
        _jamb,
        toward: _fwd,
      );
      if (b1 - j1 > 0.03) {
        // (Over a seat box: from its top, clear of the wheel wells.)
        double foot(double s) => switch (C.seatBox) {
          (final bs, final by) when bs <= s + 1e-9 => by,
          _ => fy,
        };
        for (final (a, b, over) in pieces(j1, b1, [?C.seatBox?.$1])) {
          final y = over ? math.max(foot(a), humpY) : foot(a);
          c.quad(
            p(a, y, tz),
            p(b, y, tz),
            p(b, trimY, tz),
            p(a, trimY, tz),
            _plastic,
            toward: inn,
          );
        }
        double shelfZ(double s) => S.glassZ(S.beltY(s)) - 0.02;
        c.bent(
          p(j1, trimY, tz),
          p(b1, trimY, tz),
          p(b1, S.beltY(b1) + 0.001, shelfZ(b1)),
          p(j1, S.beltY(j1) + 0.001, shelfZ(j1)),
          _plastic,
          toward: _up,
        );
      }
      // Beside the hatch's opening.
      if (hatch != null) {
        c.face(
          [
            p(b1, sillTop, hlz),
            p(b1, sillTop, tz),
            p(b1, trimY, tz),
            p(b1, trimY, hlz),
          ],
          _plastic,
          toward: _fwd,
        );
        c.face(
          [
            p(b1, sillTop, hlz),
            p(S.tailS(sillTop) - 0.002, sillTop, hlz),
            p(S.tailS(S.rearFootY) - 0.002, S.rearFootY, hlz),
            p(b1, S.rearFootY, hlz),
          ],
          _jamb,
          toward: inn,
        );
      }
    }
  }

  // --- The dash ---------------------------------------------------------

  void dash() {
    final dash = f('dash');
    final b0 = C.bulkheadS, j0 = S.doors.first.s0 + 0.006, ds = C.dashS;
    final half = math.min(S.glassZ(S.cowlY) - 0.07, S.w2 - 0.1);
    final wide = half + 0.06;
    final topY = C.dashTopY, browY = topY - 0.06, lowY = topY - 0.2;
    final brow = ds - C.brow;
    final footY = lowY - 0.04;
    double shelfY(double s) => topY - 0.003 + (s - b0) * 0.003 / (brow - b0);
    // Its top, from the windscreen's foot back to the brow (wider ahead
    // of the doors).
    dash.quad(
      S.at(b0, shelfY(b0), -half),
      S.at(b0, shelfY(b0), half),
      S.at(brow, topY, half),
      S.at(brow, topY, -half),
      _dark,
      toward: _up,
      slab: 0.26,
    );
    final j = math.min(S.doors.first.s0 - shutGap, brow);
    final back = math.max(j0, b0 + 0.02);
    for (final k in [1.0, -1.0]) {
      if (j > b0 + 0.02) {
        dash.face(
          [
            S.at(b0, shelfY(b0), k * half),
            S.at(b0, shelfY(b0), k * wide),
            S.at(j, shelfY(j), k * wide),
            S.at(j, shelfY(j), k * half),
          ],
          _dark,
          toward: _up,
        );
      }
      dash.face(
        [
          S.at(back, shelfY(back), k * half),
          S.at(brow, topY, k * half),
          S.at(ds, browY, k * half),
          S.at(ds, lowY, k * half),
          S.at(back, footY, k * half),
        ],
        _dark,
        toward: Vector3(0, 0, k),
      );
    }
    dash.quad(
      S.at(brow, topY, -half),
      S.at(brow, topY, half),
      S.at(ds, browY, half),
      S.at(ds, browY, -half),
      _dark,
      toward: Vector3(-1, 1, 0),
    );
    // Its face: the dials on the driver's side (a lamp of their own:
    // backlit with the lights on).
    wholeParts(
      [
        S.at(ds, browY, -half),
        S.at(ds, browY, half),
        S.at(ds, lowY, half),
        S.at(ds, lowY, -half),
      ],
      Whole(Atlas.dash, flip: d < 0),
      dashDials,
      (i) => i == 1 ? f('dials') : dash,
      toward: _aft,
    );
    dash.quad(
      S.at(ds, lowY, -half),
      S.at(ds, lowY, half),
      S.at(back, footY, half),
      S.at(back, footY, -half),
      _dark,
      toward: _down,
    );
    // The hood over the dials.
    final zd = d * C.hipZ;
    final hw = math.min(0.14, half - zd.abs() - 0.01);
    dash.box(
      S.at(brow, topY + 0.0008, zd - hw),
      S.at(brow - math.min(0.08, brow - b0 - 0.012), topY + 0.04, zd + hw),
      _dark,
      skip: {'-y'},
    );
  }

  // --- The pedals ---------------------------------------------------------
  // (The seats, the steering wheel and the gear lever are the interior
  // parts': parts/interior_build.dart, from the cabin mount.)

  void controls() {
    final zd = d * C.hipZ;
    final fy = C.floorY, s = C.bulkheadS;
    final pedals = f('pedals');
    for (final (z, w, top) in [
      (-0.1, 0.03, 0.125),
      (0.0, 0.035, 0.125),
      (0.1, 0.022, 0.155),
    ]) {
      pedals.box(
        S.at(s + 0.05, fy + 0.055, zd + z - w),
        S.at(s + 0.035, fy + top, zd + z + w),
        Fitted(Atlas.pedal),
      );
    }
  }

  // --- The engine bay (under a bonnet) --------------------------------------

  void bay() {
    final bay = f('bay');
    final nose = S.noseBox ?? S.bay!;
    final (s0, s1, y0, z) = S.frontTub ?? (nose.$1, nose.$2, nose.$3, nose.$5);
    // (Under the bonnet's underside, which runs straight from its nose
    // to its back edge however the bonnet's top curves.)
    final i0 = S.bonnetS0 + 0.014, i1 = S.bonnetS1 - 0.01;
    final u0 = _bonnetUnder(i0), u1 = _bonnetUnder(i1);
    double lid(double s) {
      final c = s.clamp(S.bonnetS0, S.bonnetS1);
      final under = u0 + (u1 - u0) * ((c - i0) / (i1 - i0)).clamp(0.0, 1.0);
      return math.min(S.bonnetY(c) - 0.03, under - 0.008);
    }

    final slamY = lid(s0) - 0.008;
    // (The bulkhead: up under the bonnet's underside.)
    final backY = math.min(S.cowlY - 0.02, lid(s1));
    final n0 = S.panelS(S.panelY1) + 0.008, n1 = s0 - 0.028;
    // Its floor, the bulkhead, the slam panel and the ledge behind the
    // nose.
    bay.quad(
      S.at(s0, y0, -z),
      S.at(s0, y0, z),
      S.at(s1, y0, z),
      S.at(s1, y0, -z),
      _under,
      toward: _up,
    );
    bay.quad(
      S.at(s1, y0, -z),
      S.at(s1, y0, z),
      S.at(s1, backY, z),
      S.at(s1, backY, -z),
      _bay,
      toward: _fwd,
    );
    bay.quad(
      S.at(s0, y0, -z),
      S.at(s0, y0, z),
      S.at(s0, slamY, z),
      S.at(s0, slamY, -z),
      _bay,
      toward: _aft,
    );
    bay.quad(
      S.at(n1, slamY, -z),
      S.at(n1, slamY, z),
      S.at(s0, slamY, z),
      S.at(s0, slamY, -z),
      _bay,
      toward: _up,
    );
    final nz = math.min(S.panelZ(S.panelY1) - 0.01, z + 0.035);
    bay.quad(
      S.at(n0, S.panelY1 - 0.002, -nz),
      S.at(n0, S.panelY1 - 0.002, nz),
      S.at(n1, slamY, z),
      S.at(n1, slamY, -z),
      _bay,
      toward: _up,
    );
    for (final k in [1.0, -1.0]) {
      Vector3 p(double s, double y, double zz) => S.at(s, y, k * zz);
      final inn = Vector3(0, 0, -k);
      final c = math.max(S.cornerS, s0 + 0.02), b1 = S.bonnetS1;
      // The inner wing: its wall, its ledge under the bonnet's edge.
      bay.face(
        [
          p(s0, y0, z),
          p(s1, y0, z),
          p(s1, lid(s1), z),
          p(c, lid(c), z),
          p(s0, slamY, z),
        ],
        _bay,
        toward: inn,
      );
      final e = S.bonnetZ + 0.002;
      bay.face(
        [
          p(c, lid(c), z),
          p(b1, lid(b1), z),
          p(b1, lid(b1), e),
          p(c, lid(c), e),
        ],
        _bay,
        toward: _up,
      );
      bay.face(
        [
          p(c, lid(c), e),
          p(b1, lid(b1), e),
          p(b1, lid(b1) + 0.028, e),
          p(c, lid(c) + 0.028, e),
        ],
        _bay,
        toward: inn,
      );
    }
  }
}
