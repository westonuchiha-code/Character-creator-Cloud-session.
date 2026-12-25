// The picture on a car's itasha wrap: a portrait of a character made in
// the Character Creator (the portrait camera, happy), or any picture
// from the Asset Locker, made small enough to be saved in the car's
// design and painted into its texture (car_kit's paint/wrap.dart).
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart' show CarPicture;
import 'package:character_kit/facet.dart';

import '../graphics_safety.dart';
import '../portraits.dart';

/// [img]'s pixels as a wrap picture ([img] is the caller's to dispose).
Future<CarPicture> _pictureOf(ui.Image img) async {
  final bytes = (await img.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  ))!.buffer.asUint8List();
  return CarPicture.fromRgba(bytes, img.width, img.height);
}

/// A happy head-and-shoulders portrait of [d] in [look], cut out, as a
/// wrap picture.
Future<CarPicture> wrapPictureOfCharacter(
  CharacterDesign d,
  FacetLook look,
) async {
  final rig = await PortraitRig.build(d, look);
  try {
    return await GraphicsSafety.gpuWork(() async {
      await rig.setMood(Mood.joy);
      final img = await rig.shot(bust: false, w: 192, h: 192);
      final pic = await _pictureOf(img);
      // (Never drawn on screen: safe to free at once.)
      img.dispose();
      return pic;
    });
  } finally {
    rig.dispose();
  }
}

/// The PNG or JPEG [bytes] (a Locker picture) as a wrap picture; null:
/// not a picture.
Future<CarPicture?> wrapPictureOfBytes(Uint8List bytes) async {
  try {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    codec.dispose();
    final pic = await _pictureOf(frame.image);
    frame.image.dispose();
    return pic;
  } on Exception {
    return null;
  }
}
