/// The rim-scrape sparks a car's .glb carries (vfx_kit's `roadEffects`):
/// each a flipbook laid out in a grid, small enough to sit beside the
/// car's pages, and its sidecar (EXPORTS.md, Effects) saying how to play
/// it and the particles it is made of, for a game that emits its own.
library;

import 'dart:typed_data';

import 'package:vfx_kit/vfx_kit.dart'
    show VfxEffect, renderFrames, roadEffects, sidecar;

/// A spark flipbook's frame size in the car's file (pixels): vfx_kit's own
/// size, so the sparks are as fine as its other effects.
const sparkFrame = 64;

/// Its frames a row.
const sparkColumns = 4;

/// The image name of spark effect [name] in a car's .glb.
String sparkImageName(String name) => 'sparks:$name';

final _sheets = <String, (Uint32List, int, int)>{};

/// [fx]'s flipbook: ARGB (straight alpha), [sparkColumns] frames a row,
/// [sparkFrame] square each, left to right, top to bottom.
(Uint32List, int, int) sparkSheet(VfxEffect fx) => _sheets[fx.name] ??= () {
  final frames = renderFrames(fx, size: sparkFrame);
  final rows = (frames.length + sparkColumns - 1) ~/ sparkColumns;
  final w = sparkColumns * sparkFrame, h = rows * sparkFrame;
  final out = Uint32List(w * h);
  for (final (k, f) in frames.indexed) {
    final ox = (k % sparkColumns) * sparkFrame;
    final oy = (k ~/ sparkColumns) * sparkFrame;
    for (var y = 0; y < sparkFrame; y++) {
      for (var x = 0; x < sparkFrame; x++) {
        final i = (y * sparkFrame + x) * 4;
        final a = f.rgba[i + 3];
        if (a == 0) continue;
        out[(oy + y) * w + ox + x] =
            a << 24 | f.rgba[i] << 16 | f.rgba[i + 1] << 8 | f.rgba[i + 2];
      }
    }
  }
  return (out, w, h);
}();

/// [fx]'s sidecar as the car's file holds it: its picture is the image
/// [sparkImageName] in the file, laid out as [sparkSheet] lays it.
Map<String, Object?> sparkSidecar(VfxEffect fx) {
  final frames = fx.frames;
  return {
    ...sidecar(fx, frameSize: sparkFrame),
    'image': sparkImageName(fx.name),
    'columns': sparkColumns,
    'rows': (frames + sparkColumns - 1) ~/ sparkColumns,
  };
}

/// The spark effects, light to heavy.
List<VfxEffect> get rimSparkEffectsOrdered => roadEffects;
