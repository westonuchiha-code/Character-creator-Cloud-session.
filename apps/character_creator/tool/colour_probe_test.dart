// Every colour row the clothes and jewellery pages offer, tried on its
// own: each part worn on a plain figure (short hair, no hat, no jacket),
// each of its channels set to two far-apart colours, the pictures of the
// cast (front, back, face, bust and the close-ups) compared. A channel
// that changes no pixel anywhere is a row that does nothing.
//
//   flutter test tool/colour_probe_test.dart
//   SLOTS=shoes,head (just those)
import 'dart:io';

import 'package:character_creator/src/catalog.dart';
import 'package:character_creator/src/catalog_wear.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart' show TextureCache;
import 'package:flutter_test/flutter_test.dart';

import '../test/cast/cast_harness.dart';

void main() {
  testWidgets('every colour row shows on the model', (t) async {
    TextureCache.instance.enabled = false;
    addTearDown(() => TextureCache.instance.enabled = true);
    final only = Platform.environment['SLOTS']?.split(',').toSet();
    final base = junoDesign.copyWith(
      hair: 'buzzCut',
      accessories: const {},
      outer: null,
    );
    final scopes = {
      PartSlot.top: ColorScope.top,
      PartSlot.bottom: ColorScope.bottom,
      PartSlot.shoes: ColorScope.shoes,
    };
    final dead = <String>[];
    for (final slot in [
      PartSlot.top,
      PartSlot.bottom,
      PartSlot.shoes,
      PartSlot.head,
      PartSlot.face,
      PartSlot.neck,
      PartSlot.ears,
      PartSlot.wrists,
      PartSlot.hands,
      PartSlot.back,
      PartSlot.waist,
    ]) {
      if (only != null && !only.contains(slot.name)) continue;
      for (final part in partsFor(base, slot)) {
        final worn = switch (slot) {
          PartSlot.top => base.copyWith(top: part.id),
          // (A short top: the waistband and its buttons show.)
          PartSlot.bottom => base.copyWith(
            bottom: part.id,
            top: 'top_crop_tank',
          ),
          PartSlot.shoes => base.copyWith(shoes: part.id),
          _ => wearing(base, slot, part.id),
        };
        final scope = scopes[slot];
        CharacterDesign paint(String ch, int c) => scope == null
            ? withColors(worn, {ch: c})
            : withScopedColors(worn, scope, {ch: c});
        final frame = worn.toSpec();
        for (final ch in partChannels(part)) {
          final a = paint(ch, 0xFFFF20E0), b = paint(ch, 0xFF10C020);
          final x = await renderViews(t, a, frame: frame);
          final y = await renderViews(t, b, frame: frame);
          final px = [
            for (var v = 0; v < Views.names.length; v++)
              changedPixels(x.px[v], y.px[v]),
          ];
          var close = 0;
          if (px.every((n) => n < 6)) {
            final ca = await renderClose(t, a, frame, closeUps);
            final cb = await renderClose(t, b, frame, closeUps);
            for (var i = 0; i < closeUps.length; i++) {
              close += changedPixels(ca[i], cb[i]);
            }
          }
          final line =
              '${slot.name} ${part.id} $ch: px=${px.join('/')} close=$close';
          // ignore: avoid_print
          print(line);
          if (px.every((n) => n < 6) && close < 6) dead.add(line);
        }
      }
    }
    // ignore: avoid_print
    print('DEAD (${dead.length}):\n${dead.join('\n')}');
  }, timeout: const Timeout(Duration(minutes: 60)));
}
