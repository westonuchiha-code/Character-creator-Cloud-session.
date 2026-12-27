/// Builds a coin: one swept solid (its outline round, scalloped, square,
/// holed, hexagonal, a thin POG milk cap or a heavy slammer; the rim
/// plain, milled, beaded or stepped) with its art painted on both faces,
/// and beside it a stack of the same coins, an arcade token or prize
/// tickets. The coin stands on its edge on Y = 0, its front toward +Z.
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';

import 'design.dart';
import 'geometry.dart';
import 'keys.dart' show polyR;
import 'kit_build.dart';
import 'model.dart';
import 'paint.dart';
import 'registry.dart';
import 'sweep.dart';

/// A coin's outline: its angles and radius by angle (unit: the art's
/// square is -1..1), and a hole's radius (0: none).
(List<double>, double Function(double), double) coinOutline(
  String shape,
  bool milled,
) {
  final n = milled ? 48 : 32;
  List<double> ev(int k) => evenAngles(k, phase: -math.pi / 2);
  switch (shape) {
    case 'scallop':
      return (ev(48), (t) => 0.9 + 0.1 * math.sqrt(math.cos(6 * t).abs()), 0.0);
    case 'square':
      return (
        ev(n),
        (t) {
          final c = math.cos(t).abs(), s = math.sin(t).abs();
          return 0.82 / math.pow(math.pow(c, 5) + math.pow(s, 5), 0.2);
        },
        0.0,
      );
    case 'hex':
      final r = polyR([
        for (var k = 0; k < 6; k++)
          (
            math.cos(math.pi / 6 + k * math.pi / 3),
            math.sin(math.pi / 6 + k * math.pi / 3),
          ),
      ]);
      return (
        withAngles(ev(milled ? 48 : 24), evenAngles(6, phase: math.pi / 6)),
        r,
        0.0,
      );
    case 'holed':
      return (ev(n), (_) => 1.0, 0.27);
    default:
      return (
        ev(shape == 'pog' || shape == 'slammer' ? (milled ? 48 : 40) : n),
        (_) => 1.0,
        0.0,
      );
  }
}

class _Coin {
  _Coin(this.d) {
    shape = ItemKit.slot('coinShape')!.valueIn(d);
    rim = ItemKit.slot('rim')!.valueIn(d);
    final size = ItemKit.slider('coinSize')!.valueIn(d);
    final th = ItemKit.slider('coinThick')!.valueIn(d);
    final big = shape == 'pog' || shape == 'slammer';
    r = big ? 0.021 * (1 + 0.3 * size) : 0.013 * (1 + 0.45 * size);
    t =
        switch (shape) {
          'pog' => 0.0011 * (1 + 0.4 * th),
          'slammer' => 0.0042 * (1 + 0.4 * th),
          _ => 0.0019 * (1 + 0.5 * th),
        } /
        2;
    final (a, f, h) = coinOutline(shape, rim == 'milled');
    angles = a;
    shapeR = f;
    hole = h;
    w = shape == 'pog' ? 0.07 : 0.11;
  }
  final GameItemDesign d;
  late final String shape, rim;
  late final double r, t, hole, w;
  late final List<double> angles;
  late final double Function(double) shapeR;

  Loop loop(double s, {bool reeds = false}) {
    final base = polar(angles, shapeR);
    return [
      for (final (k, (x, y)) in base.indexed)
        () {
          final f = reeds && rim == 'milled' && k.isOdd ? 0.965 : 1.0;
          return (x * s * r * f, y * s * r * f);
        }(),
    ];
  }

  Loop holeLoop(double s) => polar(angles, (_) => hole * s * r);

  /// The coin's rings, back middle to front middle ([z] its depth).
  List<Ring> rings({double z0 = 0}) {
    final tf = t * 0.72, tm = (t + tf) / 2;
    final out = <Ring>[];
    final pog = shape == 'pog';
    final holed = hole > 0;
    Ring o(double s, double z, {bool reeds = false}) =>
        Ring(loop(s, reeds: reeds), z + z0);
    final back = <Ring>[];
    if (pog) {
      back.addAll([o(0.97, -t), o(1, -t * 0.4, reeds: true)]);
    } else {
      back.add(o(1 - w, -tf));
      if (rim == 'stepped') {
        back.addAll([o(1 - w * 0.78, -tm), o(1 - w * 0.5, -tm)]);
      }
      back.addAll([
        o(1 - w * 0.4, -t),
        o(0.985, -t),
        o(1, -t * 0.75, reeds: true),
      ]);
    }
    final front = [
      for (final ring in back.reversed) Ring(ring.pts, -(ring.z - z0) + z0),
    ];
    if (holed) {
      out.add(Ring(holeLoop(1.0), -tf * 0.7 + z0));
      out.add(Ring(holeLoop(1.08), -tf + z0));
    } else {
      out.add(Ring(apex(angles.length), (pog ? -t : -tf) + z0));
    }
    out.addAll(back);
    out.addAll(front);
    if (holed) {
      out.add(Ring(holeLoop(1.08), tf + z0));
      out.add(Ring(holeLoop(1.0), tf * 0.7 + z0));
    } else {
      out.add(Ring(apex(angles.length), (pog ? t : tf) + z0));
    }
    return out;
  }
}

/// [d] (a coin) as a model.
ItemModel buildCoin(GameItemDesign d, FacetLook look) {
  final c = _Coin(d);
  final parts = Parts();
  final r = c.r, t = c.t;
  final cy = r * c.shapeR(-math.pi / 2);
  final coin = parts.of('coin', Surf.solid);
  coin.transform = (q) => Vector3(q.x, q.y + cy, q.z);
  final rings = c.rings();
  BandUv uvOf(Tex front, Tex back, Tex edge) => (seg, _) {
    final z = (rings[seg].z + rings[(seg + 1) % rings.length].z) / 2;
    if (z > t * 0.7)
      return (q) => front.at(0.5 + q.x / (2 * r), 0.5 - q.y / (2 * r));
    if (z < -t * 0.7)
      return (q) => back.at(0.5 - q.x / (2 * r), 0.5 - q.y / (2 * r));
    return (q) => edge.at(
      (math.atan2(q.y, q.x) / (2 * math.pi)) % 1,
      (q.z + t) / (2 * t),
    );
  };
  sweep(
    coin,
    rings,
    uvOf(KAtlas.face, KAtlas.back, KAtlas.edge),
    closed: c.hole > 0,
  );

  // What is beside it.
  final extra = ItemKit.slot('coinExtra')!.valueIn(d);
  final count = ItemKit.slider('stackCount')!.valueIn(d).round();
  if (extra == 'stack') {
    final f = parts.of('stack', Surf.solid, carrier: true);
    final ox = r * 2.3, th = t * 2;
    f.transform = (q) => Vector3(q.x + ox, q.z, -q.y);
    final n = c.angles.length;
    final rs = <Ring>[Ring(apex(n), 0), Ring(c.loop(0.96), 0)];
    for (var i = 0; i < count; i++) {
      rs.add(Ring(c.loop(1), i * th + 0.15 * th));
      rs.add(Ring(c.loop(1), i * th + 0.85 * th));
      rs.add(Ring(c.loop(0.96), (i + 1) * th));
    }
    rs.add(Ring(apex(n), count * th));
    sweep(
      f,
      rs,
      (seg, _) => seg == rs.length - 2
          ? (q) => KAtlas.face.at(0.5 + q.x / (2 * r), 0.5 - q.y / (2 * r))
          : (q) => KAtlas.stackSide.at(
              (math.atan2(q.y, q.x) / (2 * math.pi)) % 1,
              0.5,
            ),
    );
  } else if (extra == 'token') {
    final f = parts.of('token', Surf.solid, carrier: true);
    final tr = 0.012, tt = 0.0012;
    final ox = -(r + tr + 0.006);
    f.transform = (q) => Vector3(q.x + ox, q.y + tr, q.z);
    final a = evenAngles(32, phase: -math.pi / 2);
    Loop l(double s) => polar(a, (_) => tr * s);
    final rs = [
      Ring(apex(32), -tt * 0.7),
      Ring(l(0.86), -tt * 0.7),
      Ring(l(0.9), -tt),
      Ring(l(1), -tt * 0.7),
      Ring(l(1), tt * 0.7),
      Ring(l(0.9), tt),
      Ring(l(0.86), tt * 0.7),
      Ring(apex(32), tt * 0.7),
    ];
    sweep(f, rs, (seg, _) {
      if (seg == 3) return flat(KAtlas.tokenEdge);
      final front = seg > 3;
      return (q) => KAtlas.token.at(
        0.5 + (front ? q.x : -q.x) / (2 * tr),
        0.5 - q.y / (2 * tr),
      );
    });
  } else if (extra == 'ticket') {
    final f = parts.of('tickets', Surf.solid, carrier: true);
    final z0 = t + 0.006;
    f.box(
      Vector3(-0.033, 0, z0),
      Vector3(0.033, 0.0006, z0 + 0.024),
      (q) => KAtlas.ticket.at((q.x + 0.033) / 0.066, (q.z - z0) / 0.024),
    );
  }

  final pieces = parts.pieces();
  final (lo, hi) = piecesBounds(pieces);
  final (allLo, allHi) = piecesBounds(pieces, carrier: true);
  final finish = ItemKit.slot('coinFinish')!.valueIn(d);
  final value = int.tryParse(ItemKit.slot('coinValue')!.valueIn(d)) ?? 1;
  final info = ItemInfo(
    family: 'coin',
    material: finish,
    hold: Vector3(0, cy, 0),
    holdRadius: t,
    bounds: (lo, hi),
    carrier: extra,
    points: {'face': Vector3(0, cy, t)},
    game: {
      'shape': c.shape,
      'rim': c.rim,
      'faceStyle': ItemKit.slot('faceStyle')!.valueIn(d),
      'front': ItemKit.slot('faceFront')!.valueIn(d),
      'back': ItemKit.slot('faceBack')!.valueIn(d),
      'background': ItemKit.slot('faceBg')!.valueIn(d),
      'value': value,
      'currency': switch (finish) {
        'card' => 'pog',
        'plastic' => 'token',
        'bimetal' => 'gold',
        _ => finish,
      },
      'diameterMm': ((2 * r) * 10000).round() / 10,
      'thicknessMm': ((2 * t) * 10000).round() / 10,
      'stack': extra == 'stack' ? count : 0,
    },
  );
  final plan = CoinFacePlan(c.shapeR, c.w, c.hole);
  return assemble(
    d: d,
    look: look,
    pieces: pieces,
    page: premultiplied(
      paintCoinPage(
        d,
        look.textureScale,
        plan,
        stack: extra == 'stack' ? count : 0,
      ),
    ),
    info: info,
    shots: shotsOf(
      lo,
      hi,
      allLo,
      allHi,
      detail: (Vector3(0, cy, 0), r * 2.6),
      end: (Vector3(0, cy * 1.6, 0), r * 1.6),
    ),
  );
}
