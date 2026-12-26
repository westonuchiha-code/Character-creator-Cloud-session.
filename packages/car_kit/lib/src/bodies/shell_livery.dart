/// The stickers on a body's glass, from its [Shape] (each a small face
/// of its own standing just off the glass, skinned from its tile on the
/// page), as the Hot Hatch's (hot_hatch_livery.dart).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Vector3;

import '../geometry.dart';
import '../model.dart';
import '../paint/livery.dart';
import '../paint/page.dart';
import 'shell.dart';

/// How far a sticker stands off its glass.
const _off = 0.003;

/// The stickers on [S]'s glass for [spec]: the windscreen's banner along
/// its top, the back window's sticker at its top, one in each fixed side
/// window (a body with none: in each door's).
// ignore: non_constant_identifier_names
List<CarPiece> shellWindowStickers(Shape S, LiverySpec spec) {
  final out = <CarPiece>[];
  Facets facets() => Facets(page: pageTexels.toDouble());

  if (spec.bannerArt case final art?) {
    // The windscreen's plane, and the way out of it.
    final ds = S.headerS - S.cowlS, dy = S.headerY - S.cowlY;
    final len = math.sqrt(ds * ds + dy * dy);
    final n = Vector3(dy / len, ds / len, 0) * _off;
    Vector3 w(double y, double z) => S.at(S.screenS(y), y, z) + n;
    double half(double y) => S.glassZ(y) - 0.045 - 0.004;
    final top = S.roofEdgeY - 0.008;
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
    final texel = spec.rearTexel;
    final (top, room, mover) = switch (S.rear) {
      HatchRear() => (S.roofEdgeY - 0.075, 1.0, 'hatch'),
      BedRear r => (r.window.y1 - 0.02, r.window.z1 * 2 - 0.04, null),
      DeckRear() => (
        S.roofEdgeY - 0.06,
        2 * S.glassZ(S.roofEdgeY) - 0.16,
        null,
      ),
      PanelDeckRear r => (r.window.y1 - 0.02, r.window.z1 * 2 - 0.04, null),
      BootRear() => (S.roofEdgeY - 0.085, 0.8, null),
    };
    final lean = (S.rearFootS - S.backTopS) / (S.roofEdgeY - S.rearFootY);
    Vector3 h(double y, double z) => S.at(S.backS(y) - 0.012 + _off, y, z);
    final w2 = math.min(art.w * texel, room) / 2;
    final tex = 2 * w2 / art.w;
    final foot = top - art.h * tex / math.sqrt(1 + lean * lean);
    out.add(
      CarPiece(
        'sticker.rear',
        (facets()..face(
              [h(top, -w2), h(top, w2), h(foot, w2), h(foot, -w2)],
              Whole(stickerTex(Atlas.rearSticker, art)),
              toward: Vector3(-1, 0, 0),
            ))
            .build(),
        mover: mover,
      ),
    );
  }

  if (spec.windowArt case final art?) {
    const texel = 0.011;
    final w2 = art.w * texel / 2;
    // In the last fixed window, towards its front; a body with none: at
    // the back of the last door's glass (it opens with the door).
    final door = S.doors.last;
    final (s0, mover) = S.windows.isEmpty
        ? (door.s1 - 0.06 - w2, door.id)
        : (S.windows.last.$1 + 0.1 + w2, null);
    final top = S.glassTopY - 0.16, foot = top - art.h * texel;
    for (final k in [1.0, -1.0]) {
      Vector3 g(double s, double y) =>
          S.at(s, y, k * (S.glassZ(y) - 0.015 + _off));
      // (Its top edge left to right as it is seen from outside.)
      final a = s0 + k * w2, b = s0 - k * w2;
      final name = k > 0 ? 'right' : 'left';
      out.add(
        CarPiece(
          'sticker.window.$name',
          (facets()..face(
                [g(a, top), g(b, top), g(b, foot), g(a, foot)],
                Whole(stickerTex(Atlas.windowSticker, art)),
                toward: Vector3(0, 0, k),
              ))
              .build(),
          mover: mover == null ? null : '$mover.$name',
        ),
      );
    }
  }
  return out;
}
