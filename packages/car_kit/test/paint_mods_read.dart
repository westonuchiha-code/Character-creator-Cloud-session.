// Reading a car's exported file back: its pictures and its data.
import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// The JSON and the binary chunk of a .glb.
(Map<String, Object?>, Uint8List) glbParts(Uint8List glb) {
  final b = ByteData.sublistView(glb);
  final jsonLen = b.getUint32(12, Endian.little);
  final json =
      jsonDecode(utf8.decode(glb.sublist(20, 20 + jsonLen)))
          as Map<String, Object?>;
  final binAt = 20 + jsonLen;
  final binLen = b.getUint32(binAt, Endian.little);
  return (json, Uint8List.sublistView(glb, binAt + 8, binAt + 8 + binLen));
}

/// The picture of the texture called [name] in [glb] as opaque ARGB
/// texels, row by row, and its width (null: the file has none).
(Uint32List, int)? glbTexture(Uint8List glb, String name) {
  final (json, bin) = glbParts(glb);
  final textures = (json['textures'] as List? ?? const []).cast<Map>();
  final images = (json['images'] as List? ?? const []).cast<Map>();
  final views = (json['bufferViews'] as List).cast<Map>();
  for (final t in textures) {
    if (t['name'] != name) continue;
    final v = views[images[t['source'] as int]['bufferView'] as int];
    final at = (v['byteOffset'] as int?) ?? 0;
    final png = img.decodePng(
      Uint8List.sublistView(bin, at, at + (v['byteLength'] as int)),
    )!;
    final out = Uint32List(png.width * png.height);
    for (var y = 0; y < png.height; y++) {
      for (var x = 0; x < png.width; x++) {
        final q = png.getPixel(x, y);
        out[y * png.width + x] =
            0xFF000000 | q.r.toInt() << 16 | q.g.toInt() << 8 | q.b.toInt();
      }
    }
    return (out, png.width);
  }
  return null;
}

/// The car's game data in [glb].
Map<String, Object?> glbGameData(Uint8List glb) =>
    ((glbParts(glb).$1['extras'] as Map)['gameData'] as Map)
        .cast<String, Object?>();
