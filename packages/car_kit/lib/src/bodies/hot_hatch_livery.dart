/// The Hot Hatch's livery: the lines its liveries follow, where its
/// stickers go, and the stickers on its glass (each a small face of its
/// own standing just off the glass, skinned from its tile on the page).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Vector3;

import '../geometry.dart';
import '../model.dart';
import '../paint/livery.dart';
import '../paint/page.dart';
import 'hot_hatch.dart';
import 'hot_hatch_build.dart' show hatchPaintFrame;
import 'hot_hatch_shape.dart';

typedef _S = HatchShape;

/// The lines the Hot Hatch's liveries follow.
const hatchLiveryFrame = LiveryFrame(
  body: hotHatch,
  frame: hatchPaintFrame,
  crease: _S.crease,
  stripTop: _S.crease + 0.036,
  sill: _S.sillY,
  lamp: (
    z0: _S.headZ0 * _S.kz,
    z1: _S.headZ1 * _S.kz,
    y0: _S.headY0,
    y1: _S.headY1,
  ),
);

/// Where the Hot Hatch takes its stickers: the number high on the door,
/// the makers' labels along the side's foot (two on the door, one
/// before the rear arch), a sticker on the rear quarter between the
/// door and the arch, one on the bonnet.
/// (Metres back on the car as built.)
const hatchDecalSpots = DecalSpots(
  number: (1.463, 0.612),
  doorRow: [(1.206, 0.335), (1.772, 0.335), (2.37, 0.335)],
  quarter: (2.37, 0.675),
  bonnet: (0.381, 0),
);

/// How far a sticker stands off its glass.
const _off = 0.003;

/// The stickers on the Hot Hatch's glass for [spec]: the windscreen's
/// banner along its top, the back window's sticker at its top (it lifts
/// with the hatch), one in each quarter window.
List<CarPiece> hatchWindowStickers(LiverySpec spec) {
  final out = <CarPiece>[];
  Facets facets() => Facets(page: pageTexels.toDouble());

  if (spec.bannerArt case final art?) {
    // The windscreen's plane, and the way out of it.
    const ds = _S.headerS - _S.cowlS, dy = _S.headerY - _S.cowlY;
    final len = math.sqrt(ds * ds + dy * dy);
    final n = Vector3(dy / len, ds / len, 0) * _off;
    Vector3 w(double y, double z) => _S.at(_S.screenS(y), y, z) + n;
    double half(double y) => _S.glassZ(y) - 0.045 - 0.004;
    const top = 1.332;
    // (As tall as its texels are wide.)
    final texel = 2 * half(top) / art.w;
    final foot = top - art.h * texel * dy / len;
    out.add(
      CarPiece(
        'sticker.banner',
        (facets()..face(
              [
                w(top, half(top)),
                w(top, -half(top)),
                w(foot, -half(foot)),
                w(foot, half(foot)),
              ],
              Whole(stickerTex(Atlas.banner, art)),
              toward: Vector3(1, 1, 0),
            ))
            .build(),
      ),
    );
  }

  if (spec.rearArt case final art?) {
    const lean = 0.152 / 0.485;
    final texel = spec.rearTexel;
    Vector3 h(double y, double z) => _S.at(_S.hatchS(y) - 0.012 + _off, y, z);
    final w2 = art.w * texel / 2;
    const top = 1.265;
    final foot = top - art.h * texel / math.sqrt(1 + lean * lean);
    out.add(
      CarPiece(
        'sticker.rear',
        (facets()..face(
              [h(top, -w2), h(top, w2), h(foot, w2), h(foot, -w2)],
              Whole(stickerTex(Atlas.rearSticker, art)),
              toward: Vector3(-1, 0, 0),
            ))
            .build(),
        mover: 'hatch',
      ),
    );
  }

  if (spec.windowArt case final art?) {
    const texel = 0.011, s0 = 2.52, top = 1.12;
    final w2 = art.w * texel / 2, foot = top - art.h * texel;
    for (final k in [1.0, -1.0]) {
      Vector3 g(double s, double y) =>
          _S.at(s, y, k * (_S.glassZ(y) - 0.015 + _off));
      // (Its top edge left to right as it is seen from outside.)
      final a = s0 + k * w2, b = s0 - k * w2;
      out.add(
        CarPiece(
          'sticker.window.${k > 0 ? 'right' : 'left'}',
          (facets()..face(
                [g(a, top), g(b, top), g(b, foot), g(a, foot)],
                Whole(stickerTex(Atlas.windowSticker, art)),
                toward: Vector3(0, 0, k),
              ))
              .build(),
        ),
      );
    }
  }
  return out;
}
