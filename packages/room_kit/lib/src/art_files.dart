/// Reading a room picture from its Pixel Forge file
/// (`assets/art/<id>.pixelforge.json`, baked into art_files.g.dart by
/// tool/bake_art.dart).
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:pixel_kit/pixel_kit.dart' as pk;

/// The picture in [json] (a Pixel Forge file: all its visible layers,
/// first frame) as [w]×[h] ARGB texels, 0 clear. The size must stay what
/// the room object expects.
Uint32List decodeArtFile(String id, String json, int w, int h) {
  final sprite = pk.Sprite.fromJson(jsonDecode(json));
  if (sprite.width != w || sprite.height != h) {
    throw StateError(
      'Room picture "$id" is ${sprite.width}x${sprite.height} but the room '
      'needs $w x $h: keep the canvas size when editing.',
    );
  }
  return sprite.flatten(0);
}

/// A short fingerprint of a file's text (tells an edited picture from one
/// still as exported; see assets/art/originals.txt).
String artFileHash(String json) {
  var h = 0x811C9DC5;
  for (final u in json.trim().codeUnits) {
    h = ((h ^ u) * 0x01000193) & 0xFFFFFFFF;
  }
  return h.toRadixString(16);
}
