/// Builds a potion or drink: the container's body (a hollow glass or
/// plastic shell with a real neck, or a closed can, box or pouch), the
/// liquid inside it, floaties, vape smoke and fizz in the liquid, the cap,
/// labels, emboss, droplets, and a carton or opener beside it. Layers
/// stand [gap] apart and nothing cuts through anything
/// (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook, facetShade;
import 'package:engine3d/engine3d.dart';

import 'book_build.dart';
import 'box_build.dart';
import 'containers.dart';
import 'chest_build.dart';
import 'desk_build.dart';
import 'design.dart';
import 'coins.dart';
import 'gems.dart';
import 'geometry.dart';
import 'keys.dart';
import 'model.dart';
import 'mushroom_build.dart';
import 'orb_build.dart';
import 'paint.dart';
import 'plain_build.dart';
import 'registry.dart';
import 'spikeball_build.dart';

/// The space between two layers (glass and liquid, glass and label, a
/// cap and its neck): more than the sort slack and the flat-layer check.
const gap = 0.0015;

/// A glass or plastic wall's thickness.
const wall = 0.0012;

const _round = Section();

ItemModel buildItem(GameItemDesign raw, FacetLook look) {
  final d = ItemKit.repair(raw);
  return switch (d.family) {
    'key' => buildKey(d, look),
    'coin' => buildCoin(d, look),
    'gem' => buildGem(d, look),
    'book' => buildBook(d, look),
    'box' => buildBox(d, look),
    'spikeball' => buildSpikeBall(d, look),
    'orb' => buildOrb(d, look),
    'mushroom' => buildMushroom(d, look),
    'desk' => buildDeskToy(d, look),
    'chest' => buildChest(d, look),
    'cure' ||
    'supply' ||
    'keyitem' ||
    'scrap' ||
    'drop' ||
    'material' ||
    'trinket' ||
    'food' ||
    'ammo' ||
    'bomb' ||
    'pickup' => buildPlain(d, look),
    _ => _Builder(d, look).build(),
  };
}

class _Builder {
  _Builder(this.d, this.look)
    : c = containerOf(d.container),
      shape = _shapeOf(d) {
    prof = c.outline(shape);
    sec = c.section;
  }

  final GameItemDesign d;
  final FacetLook look;
  final ContainerSpec c;
  final Shape shape;
  late final Profile prof;
  late final Section sec;

  final _f = <String, (Facets, Surf)>{};
  final pieces = <ItemPiece>[];
  final carrierPieces = <ItemPiece>[];

  String p(String slot) => ItemKit.slot(slot)!.valueIn(d);
  double sl(String id) => ItemKit.slider(id)!.valueIn(d);

  static Shape _shapeOf(GameItemDesign d) {
    final spec = containerOf(d.container);
    double v(String id) =>
        spec.sliders.contains(id) ? ItemKit.slider(id)!.valueIn(d) : 0;
    final size = 1 + 0.4 * v('size');
    return Shape(
      hK: (1 + 0.35 * v('height')) * size,
      rK: (1 + 0.35 * v('width')) * size,
      neckLen: 1 + 0.55 * v('neckLen'),
      neckW: 1 + 0.3 * v('neckWidth'),
      round: 0.5 + 0.5 * v('shoulder'),
    );
  }

  Facets f(String name, Surf s) =>
      _f.putIfAbsent(name, () => (Facets(pageTexels.toDouble()), s)).$1;

  List<Knot> get knots => prof.knots;
  double get h => prof.h;

  /// The body is a hollow shell with an open neck (corks and straws go in).
  bool get hollow => c.mouth == Mouth.bore && sec.sz >= 0.7 && sec.sx >= 0.7;
  bool get clear =>
      const {'glass', 'plastic', 'frosted'}.contains(p('material'));
  String get cap => p('cap');
  bool get strawIn => hollow && (cap == 'straw' || cap == 'boba');
  double get strawR => cap == 'boba' ? 0.0055 : 0.0028;

  /// How far in from the outside the liquid starts.
  double get inset => hollow ? wall + gap : gap;

  /// The furthest any point of the section is from the axis, per unit
  /// of profile radius.
  late final double reach = () {
    var m = 0.0;
    for (var k = 0; k < sec.sides; k++) {
      final (x, z) = sec.unit(k);
      m = math.max(
        m,
        math.sqrt(x * x * sec.sx * sec.sx + z * z * sec.sz * sec.sz),
      );
    }
    return m;
  }();

  /// The widest the outside gets between [y0] and [y1] (true distance
  /// from the axis).
  double outerMax(double y0, double y1) {
    var m = 0.0;
    for (var i = 0; i <= 8; i++) {
      final y = y0 + (y1 - y0) * i / 8;
      m = math.max(m, radiusAt(knots, y, most: true) ?? 0);
    }
    for (final (y, r) in knots) {
      if (y >= y0 - 1e-9 && y <= y1 + 1e-9) m = math.max(m, r);
    }
    return m * reach;
  }

  /// The narrowest the inside gets between [y0] and [y1] (the biggest
  /// round thing that passes).
  double boreMin(double y0, double y1) {
    var m = double.infinity;
    for (var i = 0; i <= 8; i++) {
      final y = y0 + (y1 - y0) * i / 8;
      m = math.min(m, radiusAt(knots, y) ?? m);
    }
    for (final (y, r) in knots) {
      if (y >= y0 - 1e-9 && y <= y1 + 1e-9) m = math.min(m, r);
    }
    return sec.inscribed(m, -wall);
  }

  /// How deep corks and stoppers go into the neck.
  double get plugDepth => math.min(0.012, (h - prof.neckLo) * 0.7);

  /// The highest the liquid may go.
  double get liquidMax {
    var top = hollow
        ? h - plugDepth - 2 * gap
        : c.mouth == Mouth.lid
        ? h - 0.006
        : prof.neckLo - gap;
    if (prof.fillTop != null) top = math.min(top, prof.fillTop!);
    return top;
  }

  double get liquidLo => (hollow ? wall : 0) + gap;
  late final double fillY = liquidLo + sl('fill') * (liquidMax - liquidLo);

  /// The liquid's span (a hung bag fills from its port end).
  late final (double, double) liquidSpan = c.hangs
      ? (liquidMax - sl('fill') * (liquidMax - liquidLo), liquidMax)
      : (liquidLo, fillY);

  late final bool insides = clear && c.mouth != Mouth.lid;

  // ------------------------------------------------------------ build

  late double capBottom = h;
  double capTop = 0;
  Vector3? strawTip;

  ItemModel build() {
    _body();
    if (insides) _liquid();
    _cap();
    _labels();
    _emboss();
    _drops();
    if (c.handle) _handle();
    if (c.fin) _fish();

    // Placing: laid down or hung, then stood on the ground.
    final placing = _placing();
    final out = <ItemPiece>[];
    for (final e in _f.entries) {
      final (fc, s) = e.value;
      if (fc.isEmpty) continue;
      final m = fc.build();
      final motion = e.key == 'smoke' ? Motion.smoke : Motion.none;
      if (motion == Motion.none) _place(m, placing);
      out.add(ItemPiece(e.key, m, s, motion: motion));
    }
    out.addAll(pieces);

    // The item's bounds (placed), then the carton or opener beside it.
    final lo = Vector3.all(double.infinity), hi = Vector3.all(-double.infinity);
    for (final pc in out) {
      final pos = pc.motion == Motion.none
          ? pc.position
          : placing.apply(pc.position);
      final b = pc.mesh.bounds;
      lo.x = math.min(lo.x, b[0] + pos.x);
      lo.y = math.min(lo.y, b[1] + pos.y);
      lo.z = math.min(lo.z, b[2] + pos.z);
      hi.x = math.max(hi.x, b[3] + pos.x);
      hi.y = math.max(hi.y, b[4] + pos.y);
      hi.z = math.max(hi.z, b[5] + pos.z);
    }
    final carrier = p('carrier');
    if (carrier == 'carton') _carton(out, lo, hi);
    if (carrier == 'opener') _opener(lo, hi);
    out.addAll(carrierPieces);

    final plan = PaintPlan(
      design: d,
      bodyV0: 1 - prof.bodyHi / h,
      bodyV1: 1 - prof.bodyLo / h,
      labelAspect: _labelAspect,
      bodyAspect:
          (_perimeter((prof.bodyLo + prof.bodyHi) / 2, 0) / Atlas.body.w) /
          (h / Atlas.body.h),
      neckAspect: _neckAspect,
      clear: clear,
    );
    final page = paintItem(plan, look.textureScale);
    premultiply(page);
    final info = _info(placing, lo, hi);
    return ItemModel(
      design: d,
      look: look,
      pieces: out,
      page: page,
      pageSize: pageTexels * look.textureScale,
      info: info,
      shots: _shots(out, placing, lo, hi),
      room: _room,
      placing: placing,
      clearBody: !clear
          ? null
          : switch (p('material')) {
              'glass' =>
                p('chill') == 'frost'
                    ? const Clear(
                        tint: 0.75,
                        cover: 0.42,
                        edge: 0.5,
                        shine: 0.6,
                      )
                    : Clear.glass,
              'plastic' =>
                p('chill') == 'frost'
                    ? const Clear(
                        tint: 0.75,
                        cover: 0.45,
                        edge: 0.4,
                        shine: 0.4,
                      )
                    : Clear.plastic,
              _ => const Clear(tint: 0.75, cover: 0.5, edge: 0.35, shine: 0.3),
            },
      clarity: p('clarity'),
      frosted: p('chill') == 'frost',
    );
  }

  // ------------------------------------------------------------ body

  (double, double) Function(double, Pt) get _bodyUv =>
      (u, pt) => Atlas.body.at(u, 1 - pt.y / h);

  Pt _pt(double r, double y, {double off = 0, double lobeAt = -1}) =>
      Pt(r, y, off: off, lobe: prof.lobeAt(lobeAt < 0 ? y : lobeAt));

  void _body() {
    final out = <Pt>[];
    final k = knots;
    if (k.first.$2 > 0) out.add(Pt(0, k.first.$1));
    for (final (y, r) in k) {
      out.add(_pt(r, y));
    }
    if (hollow) {
      // Down the inside of the neck and the body.
      final ys = ringHeights(k, wall, h, extra: 2).reversed;
      for (final y in ys) {
        out.add(
          _pt(
            clearRadius(k, y, wall),
            y,
            off: -wall,
            lobeAt: math.max(0, y - wall),
          ),
        );
      }
      out.add(Pt(0, wall));
    } else if (k.last.$2 > 0) {
      out.add(Pt(0, k.last.$1));
    }
    lathe(f('body', clear ? Surf.body : Surf.solid), out, sec, _bodyUv);
  }

  // ------------------------------------------------------------ liquid

  FloatRoom? _room;

  /// Liquid rings between [y0] and [y1], [extra] in from the outside.
  List<Pt> _inside(double y0, double y1, double extra) {
    final out = <Pt>[];
    final feet = prof.lobeTop;
    final ys = ringHeights(knots, y0, y1, extra: 3);
    if (feet > y0 && feet < y1 && !ys.contains(feet)) {
      ys
        ..add(feet)
        ..sort();
    }
    for (final y in ys) {
      final r = clearRadius(knots, y, inset + extra);
      final off = -(inset + extra);
      // (Round inside the petal feet: clear of every valley.)
      if (y <= feet) out.add(Pt(r * (1 - prof.lobeAt(0)), y, off: off - gap));
      if (y >= feet) out.add(Pt(r, y, off: off));
    }
    return out;
  }

  void _liquid() {
    final (y0, y1) = liquidSpan;
    if (y1 - y0 < 0.002) return;
    final glow = p('glow') == 'on';
    final rings = _inside(y0, y1, 0);
    final hole = strawIn ? strawR + gap : 0.0;
    final out = <Pt>[Pt(0, y0, off: hole), ...rings, Pt(0, y1, off: hole)];
    lathe(
      f('liquid', Surf.liquid),
      out,
      sec,
      (u, pt) => Atlas.liquid.at(u, 0.5),
      lamp: glow,
    );
    _floaties(y0, y1, hole);
    if (p('smoke') == 'on' && !c.lying) _smoke(y0, y1, hole);
    if (prof.chamber != null) _marble();
  }

  /// The furthest a ball of radius [b] may sit from the axis at [y].
  double _ballRoom(double y, double b) {
    final r = clearRadius(knots, y, inset + gap + b);
    return math.max(
      0,
      sec.inscribed(r * (1 - prof.lobeAt(math.max(0, y - b))), -(inset + gap)) -
          b,
    );
  }

  void _floaties(double y0, double y1, double hole) {
    final kind = p('floaties');
    final fizz = p('fizz') == 'on';
    if (c.lying) return;
    final mid = _ballRoom((y0 + y1) / 2, 0);
    if (kind != 'none') {
      final n = sl('count').round();
      final orb = kind == 'orbitz';
      final b = orb
          ? (mid * 0.2).clamp(0.0022, 0.006)
          : (mid * 0.22).clamp(0.003, 0.0065);
      final lo = y0 + gap + b, hi = y1 - gap - b;
      if (hi > lo) {
        final ys = [for (var i = 0; i <= 12; i++) lo + (hi - lo) * i / 12];
        _room = FloatRoom(
          ys,
          [for (final y in ys) _ballRoom(y, b)],
          hole + gap + b,
          b,
        );
        final spots = orb ? _scatter(n, b, lo, hi) : _settle(n, b, lo, hi);
        final uv = flat(orb ? Atlas.floaty : Atlas.boba);
        for (final (i, s) in spots.indexed) {
          final m = Facets(pageTexels.toDouble())
            ..ball(Vector3.zero(), b, uv, sides: orb ? 6 : 7, bands: 4);
          pieces.add(
            ItemPiece(
              'floatie_$i',
              m.build(),
              Surf.solid,
              position: s,
              motion: orb ? Motion.orbitz : Motion.boba,
              seed: 101 + i * 7,
            ),
          );
        }
      }
    }
    if (fizz) {
      const b = 0.0016;
      final lo = y0 + gap + b, hi = y1 - gap - b;
      if (hi > lo) {
        final ys = [for (var i = 0; i <= 12; i++) lo + (hi - lo) * i / 12];
        _room ??= FloatRoom(
          ys,
          [for (final y in ys) _ballRoom(y, b)],
          hole + gap + b,
          b,
        );
        final bubbleRoom = FloatRoom(
          ys,
          [for (final y in ys) _ballRoom(y, b)],
          hole + gap + b,
          b,
        );
        final r = math.Random(5);
        var made = 0;
        for (var tries = 0; tries < 300 && made < 14; tries++) {
          final y = lo + (hi - lo) * r.nextDouble();
          final lim = bubbleRoom.at(y);
          if (lim <= bubbleRoom.rMin) continue;
          final a = r.nextDouble() * 2 * math.pi;
          final dd =
              bubbleRoom.rMin + (lim - bubbleRoom.rMin) * r.nextDouble() * 0.8;
          final m = Facets(pageTexels.toDouble())
            ..ball(Vector3.zero(), b, flat(Atlas.bubble), sides: 4, bands: 2);
          pieces.add(
            ItemPiece(
              'bubble_$made',
              m.build(),
              Surf.solid,
              position: Vector3(dd * math.sin(a), y, dd * math.cos(a)),
              motion: Motion.bubble,
              seed: 300 + made,
            ),
          );
          made++;
        }
      }
    }
  }

  /// [n] balls of radius [b] spread through the liquid, none touching.
  List<Vector3> _scatter(int n, double b, double lo, double hi) {
    final room = _room!;
    final r = math.Random(42 + n);
    final out = <Vector3>[];
    for (var tries = 0; tries < 900 && out.length < n; tries++) {
      final y = lo + (hi - lo) * r.nextDouble();
      final lim = room.at(y);
      if (lim < room.rMin) continue;
      final dd = room.rMin + (lim - room.rMin) * math.sqrt(r.nextDouble());
      final a = r.nextDouble() * 2 * math.pi;
      final q = Vector3(dd * math.sin(a), y, dd * math.cos(a));
      if (out.any((o) => (o - q).length < 2 * b + 0.0012)) continue;
      out.add(q);
    }
    return out;
  }

  /// [n] balls of radius [b] settled in layers on the bottom.
  List<Vector3> _settle(int n, double b, double lo, double hi) {
    final room = _room!;
    final out = <Vector3>[];
    var y = lo;
    var layer = 0;
    while (out.length < n && y <= hi) {
      final lim = room.at(y);
      final rings = <Vector3>[];
      // Rings of balls out from the middle (or round a straw).
      for (var ring = 0; ; ring++) {
        final rr = ring == 0 && room.rMin < b
            ? 0.0
            : room.rMin + ring * (2 * b + 0.0008);
        if (rr > lim) break;
        final count = rr == 0
            ? 1
            : math.max(1, (2 * math.pi * rr / (2 * b + 0.0008)).floor());
        for (var i = 0; i < count; i++) {
          final a = 2 * math.pi * (i + layer * 0.5) / count;
          rings.add(Vector3(rr * math.sin(a), y, rr * math.cos(a)));
        }
      }
      for (final q in rings) {
        if (out.length >= n) break;
        out.add(q);
      }
      y += 2 * b + 0.0008;
      layer++;
    }
    // (A hung bag settles at its port end, built on top.)
    if (c.hangs) {
      return [for (final q in out) Vector3(q.x, lo + hi - q.y, q.z)];
    }
    return out;
  }

  void _smoke(double y0, double y1, double hole) {
    // Two strands of smoke twisting round inside the liquid.
    final ylo = y0 + gap * 2, yhi = y1 - gap * 2;
    if (yhi - ylo < 0.01) return;
    var room = double.infinity;
    for (var i = 0; i <= 10; i++) {
      room = math.min(room, _ballRoom(ylo + (yhi - ylo) * i / 10, 0));
    }
    final rOut = room * 0.85, rIn = math.max(hole + gap, room * 0.35);
    if (rOut - rIn < 0.002) return;
    final m = f('smoke', Surf.smoke);
    const seg = 28;
    final uv = flat(Atlas.smoke);
    for (final start in [0.0, math.pi]) {
      for (var i = 0; i < seg; i++) {
        Vector3 at(int j, double r) {
          final t = j / seg;
          final a = start + t * 2 * math.pi * 1.5;
          final rr = r * (0.75 + 0.25 * math.sin(t * math.pi));
          return Vector3(
            rr * math.sin(a),
            ylo + (yhi - ylo) * t,
            rr * math.cos(a),
          );
        }

        final q = [at(i, rIn), at(i, rOut), at(i + 1, rOut), at(i + 1, rIn)];
        final mid = q.fold(Vector3.zero(), (a, b) => a + b) / 4;
        m.face(q, uv, inside: mid - Vector3(0, 1e-4, 0));
      }
    }
  }

  void _marble() {
    final ch = prof.chamber!;
    final cr = sec.inscribed(ch.r, -wall) - gap;
    final m = math.min(cr - 0.0004, (ch.y1 - ch.y0) / 2 - gap);
    if (m <= 0.002) return;
    final y = (ch.y0 + ch.y1) / 2;
    final fc = Facets(pageTexels.toDouble())
      ..ball(Vector3.zero(), m, flat(Atlas.marble), sides: 8, bands: 5);
    final spare = cr - m;
    _room ??= FloatRoom([y - 0.001, y + 0.001], [spare, spare], 0, spare);
    pieces.add(
      ItemPiece(
        'marble',
        fc.build(),
        Surf.gem,
        position: Vector3(0, y, 0),
        motion: Motion.marble,
        seed: 9,
      ),
    );
  }

  // ------------------------------------------------------------ caps

  /// A cap's inside radius: clear of the outside from [y0] up to the top.
  double _capIn(double y0) => outerMax(y0, h) + gap;

  /// A hollow cap: inside [ri] up to [inTop], outside [ro] from [y0] to
  /// [y1]; [teeth] crimps on its skirt.
  void _shell(
    Facets fc,
    double ri,
    double inTop,
    double ro,
    double y0,
    double y1, {
    Tex side = const Tex(0, 0, 1, 1),
    bool useSide = false,
    int teeth = 0,
    double flare = 0,
  }) {
    final s = teeth > 0 ? Section(sides: teeth * 2, lobes: teeth) : _round;
    final out = <Pt>[
      Pt(0, inTop),
      Pt(ri, inTop),
      Pt(ri, y0),
      Pt(ro + flare, y0, lobe: teeth > 0 ? 0.12 : 0),
      if (flare > 0) Pt(ro, y0 + (y1 - y0) * 0.45),
      Pt(ro, y1),
      Pt(0, y1),
    ];
    final top = Atlas.capTop;
    lathe(fc, out, s, (u, pt) {
      if (pt.y == y1 && pt != out[out.length - 2]) {
        return top.at(0.5, 0.5);
      }
      if (pt.y == y1) {
        final a = 2 * math.pi * u + math.pi;
        final rr = pt.r / ro * 0.5;
        return top.at(0.5 + rr * math.sin(a), 0.5 - rr * math.cos(a));
      }
      return useSide ? side.mid : Atlas.cap.mid;
    });
    capBottom = math.min(capBottom, y0);
    capTop = math.max(capTop, y1);
  }

  /// A plug in the neck's bore ([depth] down), [r] wide.
  void _plug(
    Facets fc,
    double r,
    double depth,
    double top,
    double topR,
    Tex tex, {
    double topR2 = -1,
  }) {
    final out = <Pt>[
      Pt(0, h - depth),
      Pt(r, h - depth),
      Pt(r, h + gap),
      Pt(topR, h + gap),
      Pt(topR2 < 0 ? topR * 1.04 : topR2, top),
      Pt(0, top),
    ];
    lathe(fc, out, _round, (u, pt) => tex.mid);
    capTop = math.max(capTop, top);
  }

  void _cap() {
    if (c.mouth == Mouth.lid) {
      if (cap == 'tab') _tab();
      capTop = h;
      return;
    }
    if (!hollow) {
      _topMounted();
      return;
    }
    final lip = prof.mouthR * reach;
    final fc = f('cap', Surf.solid);
    final depth = plugDepth;
    final bore = boreMin(h - depth - gap, h) - gap;
    switch (cap) {
      case 'screw':
        final y0 =
            h - math.max(0.009, math.min(lip * 0.9, h - prof.neckLo - 0.001));
        final ri = _capIn(y0);
        final t = math.max(0.0015, lip * 0.14);
        _shell(fc, ri, h + gap, ri + t, y0, h + gap + t, teeth: 14);
      case 'crown':
        final y0 = h - 0.0055;
        final ri = _capIn(y0);
        _shell(
          fc,
          ri,
          h + gap,
          ri + 0.0012,
          y0,
          h + gap + 0.0012,
          teeth: 11,
          flare: 0.0012,
        );
      case 'sports':
        final y0 = h - math.min(0.012, h - prof.neckLo - 0.001);
        final ri = _capIn(y0);
        final t = 0.0035;
        _shell(fc, ri, h + gap, ri + t, y0, h + gap + 0.012, teeth: 18);
        // The pull spout on top.
        final sr = ri * 0.32;
        lathe(
          f('cap2', Surf.solid),
          [
            Pt(0, capTop + gap),
            Pt(sr, capTop + gap),
            Pt(sr, capTop + gap + 0.008),
            Pt(sr * 0.7, capTop + gap + 0.011),
            Pt(0, capTop + gap + 0.011),
          ],
          _round,
          (u, pt) => Atlas.cap2.mid,
        );
        capTop += gap + 0.011;
      case 'dome':
        final y0 = h - math.min(0.01, h - prof.neckLo - 0.001);
        final ri = _capIn(y0);
        final ro = ri + 0.0025;
        final out = <Pt>[
          Pt(0, h + gap),
          Pt(ri, h + gap),
          Pt(ri, y0),
          Pt(ro, y0),
          Pt(ro, h + 0.008),
          for (final (y, r) in curve(
            h + 0.008,
            ro,
            h + 0.022,
            ro * 0.35,
            0.8,
            steps: 4,
          ))
            Pt(r, y),
          Pt(ro * 0.2, h + 0.022),
          Pt(ro * 0.2, h + 0.028),
          Pt(0, h + 0.028),
        ];
        lathe(
          fc,
          out,
          _round,
          (u, pt) => (pt.y > h + 0.021 ? Atlas.cap2 : Atlas.cap).mid,
        );
        capBottom = y0;
        capTop = h + 0.028;
      case 'foil':
        final y0 = h - math.min(0.007, h - prof.neckLo - 0.001);
        final ri = _capIn(y0);
        _shell(
          fc,
          ri,
          h + gap,
          ri + 0.0009,
          y0,
          h + gap + 0.0009,
          useSide: true,
          side: Atlas.foil,
        );
        // The pull tab.
        f('cap2', Surf.solid).box(
          Vector3(ri + 0.0009 + gap, y0 + 0.0005, -0.003),
          Vector3(ri + 0.0009 + gap + 0.007, y0 + 0.0014, 0.003),
          flat(Atlas.foil),
        );
      case 'cork' || 'wax':
        final top = h + gap + 0.012;
        final topR = math.max(bore, prof.mouthR * 0.98);
        _plug(fc, bore, depth, top, topR, Atlas.cork);
        capBottom = h - depth;
        if (cap == 'wax') {
          final y0 = h - math.min(0.008, h - prof.neckLo - 0.001);
          final ri = math.max(_capIn(y0), topR * 1.04 + gap);
          _shell(
            f('wax', Surf.solid),
            ri,
            top + gap,
            ri + 0.002,
            y0,
            top + gap + 0.002,
            useSide: true,
            side: Atlas.wax,
          );
          // Drips under the skirt.
          final br = 0.0009;
          final rr = ri + 0.001;
          if (outerMax(y0 - 0.006, y0) + gap < ri) {
            for (var i = 0; i < 5; i++) {
              final a = i * 1.3 + 0.4;
              f('wax', Surf.solid).ball(
                Vector3(
                  rr * math.sin(a),
                  y0 - br - gap - (i % 3) * 0.0012,
                  rr * math.cos(a),
                ),
                br,
                flat(Atlas.wax),
                sides: 5,
                bands: 3,
              );
            }
          }
        }
      case 'crystal':
        final flange = h + gap + 0.003;
        final topR = math.max(bore, prof.mouthR * 0.95);
        _plug(
          f('stopper', Surf.gem),
          bore,
          depth,
          flange,
          topR,
          Atlas.marble,
          topR2: topR,
        );
        final gR = math.max(topR * 1.6, 0.012);
        final gy = flange + gap;
        lathe(
          f('stopper', Surf.gem),
          [
            Pt(0, gy),
            Pt(gR * 0.6, gy),
            Pt(gR, gy + gR * 0.7),
            Pt(gR * 0.5, gy + gR * 1.7),
            Pt(0, gy + gR * 2.0),
          ],
          const Section(sides: 6),
          (u, pt) => Atlas.marble.mid,
        );
        capBottom = h - depth;
        capTop = gy + gR * 2.0;
      case 'paper':
        final y0 = h - math.min(0.005, h - prof.neckLo - 0.001);
        final ri = _capIn(y0);
        _shell(fc, ri, h + gap, ri + 0.0009, y0, h + gap + 0.0009);
        final bi = ri + 0.0009 + gap;
        lathe(
          f('cap2', Surf.solid),
          [
            Pt(bi, y0 + 0.001),
            Pt(bi + 0.0012, y0 + 0.001),
            Pt(bi + 0.0012, y0 + 0.0042),
            Pt(bi, y0 + 0.0042),
          ],
          _round,
          (u, pt) => Atlas.cap2.mid,
        );
      case 'straw' || 'boba':
        final sr = math.min(strawR, bore - 0.0004);
        final y0 = wall + gap;
        final top = h + (cap == 'boba' ? 0.05 : 0.04);
        final fs = f('straw', Surf.solid);
        lathe(
          fs,
          [Pt(0, y0), Pt(sr, y0), Pt(sr, top), Pt(0, top)],
          const Section(sides: 8),
          (u, pt) => Atlas.straw.mid,
        );
        if (cap == 'straw') {
          // A bend at the top.
          fs.tube(
            [
              Vector3(0, top + gap + 0.001, 0),
              Vector3(0.003, top + gap + 0.007, 0),
              Vector3(0.016, top + gap + 0.011, 0),
            ],
            sr * 2,
            flat(Atlas.straw),
          );
          strawTip = Vector3(0.016, top + gap + 0.011, 0);
          capTop = top + gap + 0.011 + sr;
        } else {
          strawTip = Vector3(0, top, 0);
          capTop = top;
        }
      case 'ramune':
        final y0 = h - math.min(0.014, (h - prof.neckLo) * 0.5);
        final ri = _capIn(y0);
        _shell(fc, ri, h + gap, ri + 0.0022, y0, h + gap + 0.003);
        // The push ring on top.
        final ry = capTop + gap;
        lathe(
          f('cap2', Surf.solid),
          [
            Pt(ri * 0.35, ry),
            Pt(ri * 0.75, ry),
            Pt(ri * 0.75, ry + 0.003),
            Pt(ri * 0.35, ry + 0.003),
          ],
          _round,
          (u, pt) => Atlas.cap2.mid,
        );
        capTop = ry + 0.003;
      case 'spout':
        _spoutOn(h + gap, bore);
      case 'tab' || 'none':
        capTop = h;
    }
  }

  /// A tube spout with its cap, standing on [y] ([bore]: into a neck).
  void _spoutOn(double y, double bore) {
    const tr = 0.0035;
    final fs = f('spout', Surf.solid);
    final base = hollow ? h - math.min(0.006, plugDepth) : y;
    final r = hollow ? math.min(tr, bore) : tr;
    lathe(
      fs,
      [Pt(0, base), Pt(r, base), Pt(r, y + 0.024), Pt(0, y + 0.024)],
      const Section(sides: 8),
      (u, pt) => Atlas.chrome.mid,
    );
    // A clamp round the tube, and its cap.
    lathe(
      f('cap', Surf.solid),
      [
        Pt(r + gap, y + 0.006),
        Pt(r + gap + 0.003, y + 0.006),
        Pt(r + gap + 0.003, y + 0.011),
        Pt(r + gap, y + 0.011),
      ],
      _round,
      (u, pt) => Atlas.cap.mid,
    );
    lathe(
      f('cap', Surf.solid),
      [
        Pt(0, y + 0.024 + gap),
        Pt(r + gap + 0.0012, y + 0.024 + gap),
        Pt(r + gap + 0.0012, y + 0.034),
        Pt(0, y + 0.034),
      ],
      _round,
      (u, pt) => Atlas.cap2.mid,
    );
    capBottom = math.min(capBottom, base);
    capTop = y + 0.034;
    strawTip = Vector3(0, capTop, 0);
  }

  /// Caps on a closed box or pouch: they stand on its top.
  void _topMounted() {
    final y = h + gap;
    switch (cap) {
      case 'straw' || 'boba':
        final sr = strawR;
        final fs = f('straw', Surf.solid);
        final top = y + (cap == 'boba' ? 0.045 : 0.03);
        lathe(
          fs,
          [Pt(0, y), Pt(sr, y), Pt(sr, top), Pt(0, top)],
          const Section(sides: 8),
          (u, pt) => Atlas.straw.mid,
        );
        if (cap == 'straw') {
          fs.tube(
            [
              Vector3(0, top + gap + 0.001, 0),
              Vector3(0.003, top + gap + 0.007, 0),
              Vector3(0.018, top + gap + 0.01, 0),
            ],
            sr * 2,
            flat(Atlas.straw),
          );
          strawTip = Vector3(0.018, top + gap + 0.01, 0);
          capTop = top + gap + 0.01 + sr;
        } else {
          strawTip = Vector3(0, top, 0);
          capTop = top;
        }
      case 'spout':
        _spoutOn(y, 0.0035);
      case 'screw':
        // A short round neck with a screw cap on it.
        const nr = 0.0065;
        lathe(
          f('neck', Surf.solid),
          [Pt(0, y), Pt(nr, y), Pt(nr, y + 0.009), Pt(0, y + 0.009)],
          _round,
          (u, pt) => Atlas.chrome.mid,
        );
        _shell(
          f('cap', Surf.solid),
          nr + gap,
          y + 0.009 + gap,
          nr + gap + 0.002,
          y + 0.003,
          y + 0.009 + gap + 0.002,
          teeth: 12,
        );
        capBottom = h;
        strawTip = Vector3(0, capTop, 0);
      default:
        capTop = h;
    }
  }

  void _tab() {
    final lidY = h - 0.004 + gap;
    final r = prof.maxR * 0.76;
    final fc = f('cap', Surf.solid);
    // A pull tab lying on the lid, and its rivet.
    fc.box(
      Vector3(-0.0045, lidY, -r * 0.62),
      Vector3(0.0045, lidY + 0.0009, r * 0.1),
      flat(Atlas.chrome),
    );
    fc.box(
      Vector3(-0.0035, lidY, r * 0.2),
      Vector3(0.0035, lidY + 0.0006, r * 0.55),
      flat(Atlas.black),
    );
    strawTip = Vector3(0, h, r * 0.38);
  }

  // ------------------------------------------------------------ labels

  double _labelAspect = 1, _neckAspect = 1;

  /// The section's perimeter at [y], [off] out.
  double _perimeter(double y, double off) {
    final r = radiusAt(knots, y, most: true) ?? 0;
    final ring = ringOf(Pt(r, y, off: off), sec);
    var s = 0.0;
    for (var i = 0; i < ring.length; i++) {
      s += (ring[i] - ring[(i + 1) % ring.length]).length;
    }
    return s;
  }

  /// A band [off] outside the body from [y0] to [y1]: its outside in
  /// [tex], its back plain paper; [from]..[to]: only part way round.
  void _band(
    String name,
    double y0,
    double y1,
    Tex tex,
    double off, {
    int? from,
    int? to,
    Surf surf = Surf.solid,
    bool back = true,
  }) {
    if (y1 - y0 < 0.004) return;
    final pts = [
      for (final y in ringHeights(knots, y0, y1, extra: 1))
        _pt(clearRadius(knots, y, off, most: true), y, off: off),
    ];
    final n = sec.sides;
    final u0 = from == null ? 0.0 : from / n, u1 = to == null ? 1.0 : to / n;
    final fc = f(name, surf);
    // (A hung bag is upside down: its print is turned to read.)
    final turn = c.hangs;
    lathe(
      fc,
      pts,
      sec,
      (u, pt) {
        final uu = (u - u0) / (u1 - u0), vv = (y1 - pt.y) / (y1 - y0);
        return turn ? tex.at(1 - uu, 1 - vv) : tex.at(uu, vv);
      },
      open: true,
      from: from,
      to: to,
    );
    if (back) {
      lathe(
        fc,
        pts,
        sec,
        (u, pt) => Atlas.paper.mid,
        open: true,
        flip: true,
        from: from,
        to: to,
      );
    }
  }

  /// The top a label may reach (under the cap).
  double get labelTop => math.min(capBottom - gap * 2, h - 0.004);

  void _labels() {
    final style = p('label');
    final lo = prof.bodyLo, hi = math.min(prof.bodyHi, labelTop);
    final span = hi - lo;
    final wy0 = lo + span * 0.12, wy1 = hi - span * 0.1;
    _labelAspect =
        (_perimeter((wy0 + wy1) / 2, gap) / Atlas.label.w) /
        (math.max(0.004, wy1 - wy0) / Atlas.label.h);
    switch (style) {
      case 'wrap':
        _band('label', wy0, wy1, Atlas.label, gap);
      case 'sleeve':
        final y0 = math.max(prof.lobeTop + 0.002, 0.004);
        final y1 = math.min(prof.neckLo + (h - prof.neckLo) * 0.3, labelTop);
        _labelAspect =
            (_perimeter((y0 + y1) / 2, gap) / Atlas.label.w) /
            ((y1 - y0) / Atlas.label.h);
        _band('label', y0, y1, Atlas.label, gap);
      case 'printed':
        if (clear) _band('label', wy0, wy1, Atlas.label, gap, back: false);
      case 'sticker':
        final n = sec.sides;
        final half = math.max(1, (n * 0.12).round());
        final sy0 = lo + span * 0.3, sy1 = hi - span * 0.25;
        _band(
          'label',
          sy0,
          sy1,
          Atlas.sticker,
          gap,
          from: n ~/ 2 - half,
          to: n ~/ 2 + half,
        );
    }
    if (!c.lying && hollow) {
      switch (p('neckLabel')) {
        case 'band':
          final y0 = prof.neckLo + (h - prof.neckLo) * 0.15;
          final y1 = math.min(prof.neckLo + (h - prof.neckLo) * 0.6, labelTop);
          _neckAspect =
              (_perimeter((y0 + y1) / 2, gap) / Atlas.neck.w) /
              (math.max(0.004, y1 - y0) / Atlas.neck.h);
          _band('neckLabel', y0, y1, Atlas.neck, gap);
        case 'tag':
          _tag();
      }
    }
  }

  void _tag() {
    // A string round the neck and a paper card hanging in front.
    final ys = prof.neckLo + (h - prof.neckLo) * 0.3;
    if (ys + 0.002 > labelTop) return;
    final ri = outerMax(ys - 0.002, ys + 0.002) + gap;
    final fc = f('tag', Surf.solid);
    lathe(
      fc,
      [
        Pt(ri, ys - 0.0008),
        Pt(ri + 0.001, ys - 0.0008),
        Pt(ri + 0.001, ys + 0.0008),
        Pt(ri, ys + 0.0008),
      ],
      const Section(sides: 10),
      (u, pt) => Atlas.string.mid,
    );
    final cw = 0.026 * math.max(0.7, shape.rK),
        ch = 0.034 * math.max(0.7, shape.hK);
    final top = ys - 0.008;
    final bottom = math.max(0.004, top - ch);
    final zc = outerMax(bottom, top + 0.004) + gap + 0.001;
    (double, double) uv(Vector3 q) =>
        Atlas.tag.at((q.x + cw / 2) / cw, (top - q.y) / (top - bottom));
    fc.box(Vector3(-cw / 2, bottom, zc), Vector3(cw / 2, top, zc + 0.0008), uv);
    fc.bar(
      Vector3(0, ys - 0.0012, ri + 0.0015),
      Vector3(0, top + gap, zc + 0.0004),
      0.0007,
      flat(Atlas.string),
    );
  }

  // ------------------------------------------------------------ emboss

  void _emboss() {
    if (p('emboss') != 'creature') return;
    // A little lizard of glass beads climbing the shoulder.
    final y0 = math.max(
      prof.bodyHi - (prof.bodyHi - prof.bodyLo) * 0.25,
      prof.bodyLo,
    );
    final y1 = math.min(prof.neckLo + (h - prof.neckLo) * 0.15, labelTop);
    if (y1 - y0 < 0.01) return;
    final fc = f('emboss', clear ? Surf.body : Surf.solid);
    final uv = flat(clear ? Atlas.clearBody : Atlas.bodySolid);
    final beads = <(Vector3, double)>[];
    void bead(double y, double a, double br) {
      final rr = outerMax(y - br, y + br) + 2 * gap + 0.0004 + br;
      final q = Vector3(rr * math.sin(a), y, rr * math.cos(a));
      if (beads.any((b) => (b.$1 - q).length < b.$2 + br + 0.0006)) return;
      beads.add((q, br));
      fc.ball(q, br, uv, sides: 6, bands: 3);
    }

    final br = 0.0026 * math.max(0.6, shape.rK);
    for (var i = 0; i < 9; i++) {
      final t = i / 8;
      final y = y0 + (y1 - y0) * t;
      final a = 0.45 * math.sin(t * 5);
      bead(y, a, br * (t > 0.7 ? 1.25 : (0.55 + 0.6 * t)));
      if (i == 3 || i == 6) {
        bead(y, a + 0.5, br * 0.6);
        bead(y, a - 0.5, br * 0.6);
      }
    }
  }

  // ------------------------------------------------------------ drops

  void _drops() {
    if (p('chill') != 'drops') return;
    final r = math.Random(17);
    final fc = f('drops', Surf.gem);
    final hasLabel =
        p('label') != 'none' && !(p('label') == 'printed' && !clear);
    final placed = <Vector3>[];
    final hi = math.min(prof.bodyHi, labelTop - 0.002);
    for (var i = 0; i < 40 && placed.length < 16; i++) {
      final y = prof.bodyLo + (hi - prof.bodyLo) * r.nextDouble();
      final a = r.nextDouble() * 2 * math.pi;
      const br = 0.0011;
      final rr =
          outerMax(y - br, y + br) + (hasLabel ? gap * 2 + 0.0004 : gap) + br;
      final q = Vector3(rr * math.sin(a), y, rr * math.cos(a));
      if (placed.any((o) => (o - q).length < br * 2 + 0.0008)) continue;
      placed.add(q);
      fc.ball(q, br, flat(Atlas.drop), sides: 4, bands: 2);
    }
  }

  // ------------------------------------------------------------ extras

  void _handle() {
    // A loop on the right side of the jug.
    final ya = prof.bodyHi * 0.62,
        yb = prof.neckLo - (prof.neckLo - prof.bodyHi) * 0.25;
    const t = 0.012;
    final ra = outerMax(ya - t, ya + t) + gap + t / 2;
    final rb = outerMax(yb - t, yb + t) + gap + t / 2;
    final out = math.max(ra, rb) + 0.03;
    f('handle', Surf.solid).tube(
      [
        Vector3(ra, ya, 0),
        Vector3(ra + 0.012, ya + 0.004, 0),
        Vector3(out, ya + 0.02, 0),
        Vector3(out, yb - 0.02, 0),
        Vector3(rb + 0.012, yb - 0.004, 0),
        Vector3(rb, yb, 0),
      ],
      t,
      flat(clear ? Atlas.cap : Atlas.bodySolid),
      sides: 6,
    );
  }

  void _fish() {
    // The tail fin under the tail end, eyes on the head.
    final rt = prof.knots.first.$2;
    final fw = math.max(rt * 2.2, 0.01);
    final fc = f('fin', Surf.solid);
    fc.face(
      [
        Vector3(0, -gap, -0.0006),
        Vector3(fw, -gap - 0.016, -0.0006),
        Vector3(-fw, -gap - 0.016, -0.0006),
      ],
      flat(Atlas.cap),
      inside: Vector3(0, -0.008, 0),
    );
    fc.face(
      [
        Vector3(0, -gap, 0.0006),
        Vector3(fw, -gap - 0.016, 0.0006),
        Vector3(-fw, -gap - 0.016, 0.0006),
      ],
      flat(Atlas.cap),
      inside: Vector3(0, -0.008, 0),
    );
    fc.box(
      Vector3(-fw * 0.15, -gap - 0.002, -0.0006),
      Vector3(fw * 0.15, -gap, 0.0006),
      flat(Atlas.cap),
    );
    final ey = h * 0.74;
    const er = 0.0018;
    for (final s in [1.0, -1.0]) {
      final side = (radiusAt(knots, ey, most: true) ?? 0) * sec.sz;
      fc.ball(
        Vector3(0, ey, s * (side + gap + er)),
        er,
        flat(Atlas.black),
        sides: 5,
        bands: 3,
      );
    }
  }

  void _carton(List<ItemPiece> item, Vector3 lo, Vector3 hi) {
    // A 12-pack tray beside the item, holding twelve of it.
    final cell = (hi.x - lo.x) + 0.004;
    final cellZ = (hi.z - lo.z) + 0.004;
    const cols = 4, rows = 3, t = 0.002;
    final w = cell * cols + 2 * t, dz = cellZ * rows + 2 * t;
    final x0 = lo.x - 0.03 - w, z0 = -dz / 2;
    final wallH = (hi.y - lo.y) * 0.4;
    final fc = Facets(pageTexels.toDouble());
    (double, double) art(Vector3 q) => Atlas.carton.at(
      ((q.x - x0) / w + (q.z - z0) / dz) % 1.0,
      1 - (q.y - lo.y) / wallH,
    );
    // Floor inside the walls; long walls front and back, short ends.
    fc.box(
      Vector3(x0 + t, lo.y, z0 + t),
      Vector3(x0 + w - t, lo.y + t, z0 + dz - t),
      flat(Atlas.cardboardIn),
    );
    fc.box(Vector3(x0, lo.y, z0), Vector3(x0 + w, lo.y + wallH, z0 + t), art);
    fc.box(
      Vector3(x0, lo.y, z0 + dz - t),
      Vector3(x0 + w, lo.y + wallH, z0 + dz),
      art,
    );
    fc.box(
      Vector3(x0, lo.y, z0 + t),
      Vector3(x0 + t, lo.y + wallH, z0 + dz - t),
      art,
    );
    fc.box(
      Vector3(x0 + w - t, lo.y, z0 + t),
      Vector3(x0 + w, lo.y + wallH, z0 + dz - t),
      art,
    );
    carrierPieces.add(
      ItemPiece('carton', fc.build(), Surf.solid, carrier: true),
    );
    final lift = t + gap;
    var i = 0;
    for (var r = 0; r < rows; r++) {
      for (var k = 0; k < cols; k++) {
        final at = Vector3(
          x0 + t + cell * (k + 0.5) - (lo.x + hi.x) / 2,
          lift,
          z0 + t + cellZ * (r + 0.5) - (lo.z + hi.z) / 2,
        );
        for (final pc in item) {
          if (pc.motion != Motion.none) continue;
          carrierPieces.add(
            ItemPiece(
              'pack${i}_${pc.name}',
              pc.mesh,
              pc.surf,
              position: pc.position + at,
              carrier: true,
            ),
          );
        }
        i++;
      }
    }
  }

  void _opener(Vector3 lo, Vector3 hi) {
    // A bottle opener lying on the ground beside it.
    final fc = Facets(pageTexels.toDouble());
    final x = hi.x + 0.03, z = (lo.z + hi.z) / 2 + 0.02;
    fc.transform = (q) => Vector3(q.x + x, q.y + lo.y, q.z + z);
    lathe(
      fc,
      [Pt(0.0075, 0), Pt(0.012, 0), Pt(0.012, 0.002), Pt(0.0075, 0.002)],
      const Section(sides: 12),
      (u, pt) => Atlas.opener.mid,
    );
    fc.box(
      Vector3(0.012 + gap, 0, -0.004),
      Vector3(0.07, 0.0025, 0.004),
      flat(Atlas.labelAccent),
    );
    carrierPieces.add(
      ItemPiece('opener', fc.build(), Surf.solid, carrier: true),
    );
  }

  // ------------------------------------------------------------ placing

  Placing _placing() {
    if (c.lying) {
      final r = prof.maxR * reach;
      return Placing(
        -math.pi / 2,
        Vector3(-h / 2, r * sec.sx / reach + 0.0, 0),
      );
    }
    if (c.hangs) {
      return Placing(math.pi, Vector3(0, math.max(capTop, h), 0));
    }
    return Placing.none;
  }

  void _place(Mesh m, Placing pl) {
    if (pl.turn == 0 && pl.offset.length2 == 0) return;
    final p = m.positions, n = m.normals, col = m.colors;
    for (var i = 0; i < p.length; i += 3) {
      final q = pl.apply(Vector3(p[i], p[i + 1], p[i + 2]));
      p[i] = q.x;
      p[i + 1] = q.y;
      p[i + 2] = q.z;
      final nn = Placing(
        pl.turn,
        Vector3.zero(),
      ).apply(Vector3(n[i], n[i + 1], n[i + 2]));
      n[i] = nn.x;
      n[i + 1] = nn.y;
      n[i + 2] = nn.z;
      if (col != null) {
        final v = i ~/ 3;
        if ((col[v] & 0xFF) == 255) continue;
        final s = (facetShade(nn).clamp(0.0, 1.0) * 255).round();
        col[v] = 0xFF000000 | (s << 16) | (s << 8) | s;
      }
    }
  }

  // ------------------------------------------------------------ info

  double _volume(double y0, double y1, double off) {
    if (y1 <= y0) return 0;
    // The unit section's area.
    var a1 = 0.0;
    for (var k = 0; k < sec.sides; k++) {
      final (x0, z0) = sec.unit(k);
      final (x1, z1) = sec.unit((k + 1) % sec.sides);
      a1 += (x0 * z1 - x1 * z0) / 2;
    }
    a1 = a1.abs();
    var v = 0.0;
    const n = 60;
    for (var i = 0; i < n; i++) {
      final y = y0 + (y1 - y0) * (i + 0.5) / n;
      final r = radiusAt(knots, y) ?? 0;
      final ax = math.max(0.0, r * sec.sx - off),
          az = math.max(0.0, r * sec.sz - off);
      v += a1 * ax * az * (y1 - y0) / n;
    }
    return v * 1e6;
  }

  ItemInfo _info(Placing pl, Vector3 lo, Vector3 hi) {
    final inner = hollow ? wall : 0.0;
    final full = _volume(inner, liquidMax, inner);
    final (ly0, ly1) = liquidSpan;
    final liq = _volume(ly0, ly1, inner);
    final holdY = (prof.bodyLo + prof.bodyHi) / 2;
    final floaties = <FloatieInfo>[];
    final fl = p('floaties');
    final count = pieces.where((pc) => pc.name.startsWith('floatie_')).length;
    if (fl != 'none' && count > 0) {
      floaties.add(
        FloatieInfo(
          fl,
          count,
          fl == 'orbitz' ? 'suspended-drift' : 'sink-bounce',
          ItemKit.channel('floaty')!.valueIn(d),
        ),
      );
    }
    if (pieces.any((pc) => pc.name == 'marble')) {
      floaties.add(
        const FloatieInfo('marble', 1, 'trapped-rattle', 0xFFB8F0FF),
      );
    }
    return ItemInfo(
      family: d.family,
      container: c.id,
      material: p('material'),
      cap: cap,
      volumeMl: full,
      liquidMl: liq,
      liquidColor: ItemKit.channel('liquid')!.valueIn(d),
      clarity: p('clarity'),
      glow: p('glow') == 'on',
      fizz: p('fizz') == 'on' && !c.lying,
      smoke: p('smoke') == 'on' && !c.lying
          ? ItemKit.channel('smoke')!.valueIn(d)
          : null,
      floaties: floaties,
      hold: pl.apply(Vector3(0, holdY, 0)),
      holdRadius: outerMax(holdY - 0.005, holdY + 0.005),
      spout: pl.apply(strawTip ?? Vector3(0, math.max(h, capTop), 0)),
      bounds: (lo.clone(), hi.clone()),
      label: p('label'),
      carrier: p('carrier'),
    );
  }

  Map<String, ItemShot> _shots(
    List<ItemPiece> all,
    Placing pl,
    Vector3 lo,
    Vector3 hi,
  ) {
    final allLo = lo.clone(), allHi = hi.clone();
    for (final pc in carrierPieces) {
      final b = pc.mesh.bounds;
      allLo.x = math.min(allLo.x, b[0] + pc.position.x);
      allLo.z = math.min(allLo.z, b[2] + pc.position.z);
      allHi.x = math.max(allHi.x, b[3] + pc.position.x);
      allHi.y = math.max(allHi.y, b[4] + pc.position.y);
      allHi.z = math.max(allHi.z, b[5] + pc.position.z);
    }
    final mid = (lo + hi) / 2, allMid = (allLo + allHi) / 2;
    final size = hi - lo, allSize = allHi - allLo;
    final big = math.max(size.y, math.max(size.x, size.z));
    final allBig = math.max(allSize.y, math.max(allSize.x, allSize.z));
    final top = pl.apply(Vector3(0, math.max(h, capTop), 0));
    final capSpan = math.max(
      math.max(prof.mouthR * reach * 9, prof.maxR * reach * 3),
      0.07,
    );
    final holdY = (prof.bodyLo + prof.bodyHi) / 2;
    return {
      'full': ItemShot(allMid, allBig * 1.2, -0.28, 0.55),
      'item': ItemShot(mid, big * 1.15, -0.22, 0.5),
      'front': ItemShot(mid, big * 1.12, -0.05, 0),
      'label': ItemShot(
        pl.apply(Vector3(0, holdY, 0)),
        math.max(prof.bodyHi - prof.bodyLo, prof.maxR * 2) * 1.7,
        -0.08,
        0.15,
      ),
      'cap': ItemShot(top - Vector3(0, capSpan * 0.2, 0), capSpan, -0.55, 0.6),
      'inside': ItemShot(mid, big * 1.0, -0.12, 0.3),
      'top': ItemShot(mid, big * 1.15, -1.2, 0.4),
      'back': ItemShot(mid, big * 1.12, -0.1, math.pi),
    };
  }
}
