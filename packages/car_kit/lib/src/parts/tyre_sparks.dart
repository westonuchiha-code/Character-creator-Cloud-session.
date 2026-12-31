/// The rim-scrape sparks a car's .glb carries (vfx_kit's `roadEffects`):
/// each a flipbook laid out in a grid, small enough to sit beside the
/// car's pages, and its sidecar (EXPORTS.md, Effects) saying how to play
/// it and the particles it is made of, for a game that emits its own.
/// Each strength twice, from the side and end on, and how a game stands
/// them at a rim's contact so the sparks spray from it whatever side the
/// camera is on ([sparkPlacement]).
library;

import 'dart:typed_data';

import 'package:vfx_kit/vfx_kit.dart'
    show
        VfxEffect,
        drawnFrameSize,
        exportFrameSize,
        renderFrames,
        rimSparkEnds,
        rimSparkPixelsPerMetre,
        rimSparkSideSpread,
        rimSparkSides,
        roadEffects,
        sidecar;

/// [fx]'s frame size in the car's file (pixels, square): every spark
/// picture as fine as the others ([rimSparkPixelsPerMetre]), so a big
/// shower is a bigger frame, not coarser sparks; with the room round its
/// drawing, as it exports on its own.
int sparkFrameOf(VfxEffect fx) => exportFrameSize(fx);

/// How far out from the wheel's middle the upright side picture stands
/// from the contact (m), so the rim does not cut it.
const sparkSideOut = 0.03;

/// How far off the road the side picture lies when laid on it (m).
const sparkFlatLift = 0.03;

/// Its frames a row.
const sparkColumns = 4;

/// The image name of spark effect [name] in a car's .glb.
String sparkImageName(String name) => 'sparks:$name';

final _sheets = <String, (Uint32List, int, int)>{};

/// [fx]'s flipbook: ARGB (straight alpha), [sparkColumns] frames a row,
/// [sparkFrameOf] square each, left to right, top to bottom.
(Uint32List, int, int) sparkSheet(VfxEffect fx) => _sheets[fx.name] ??= () {
  final sparkFrame = sparkFrameOf(fx);
  final frames = renderFrames(fx, size: drawnFrameSize(fx), room: true);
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
    ...sidecar(fx),
    'image': sparkImageName(fx.name),
    'columns': sparkColumns,
    'rows': (frames + sparkColumns - 1) ~/ sparkColumns,
  };
}

/// Every spark effect a car's file carries: the three strengths from the
/// side, then the three end on.
List<VfxEffect> get rimSparkEffectsOrdered => roadEffects;

/// The spark effect [name] seen from the side.
VfxEffect sparkSide(String name) =>
    rimSparkSides.firstWhere((f) => f.name == name);

/// The same spray end on.
VfxEffect sparkEnd(String name) =>
    rimSparkEnds[rimSparkSides.indexWhere((f) => f.name == name)];

/// How a game stands the sparks at a rim contact (a car file's
/// `tyres.sparks.place`): three pictures of one spray. [rimRadius]: the
/// bare rim's rolling radius (m), how far back the end-on picture stands
/// to clear the wheel.
Map<String, Object?> sparkPlacement(double rimRadius) => {
  // (The pictures' alpha is their brightness, so either works.)
  'blend':
      'additive; or plain alpha, which keeps their colour over a bright '
      'sky by day',
  'light': 'glow',
  'pixelsPerMetre': rimSparkPixelsPerMetre,
  'contact':
      'a wheel\'s first rim contact (its outer flange) is enough: the '
      'inner one is under the car',
  'throwLine':
      'from the contact, against the way the wheel moves over the road '
      '(a car going straight ahead: towards its -Z)',
  'out':
      'across the throw line, flat on the road, from the wheel\'s middle '
      '(its hub) towards the contact',
  // The side picture stood on the road: the fan thrown up.
  'upright': {
    'effects': 'effects',
    'as': 'plane',
    'how':
        'the picture upright on the road, seen from both sides: its '
        'pivot on the contact, the frame\'s left (-x) along the throw '
        'line, the frame\'s up the road\'s up',
    // Metres off the contact along `out`.
    'out': sparkSideOut,
  },
  // The same picture laid on the road: the trail seen from above.
  'flat': {
    'effects': 'effects',
    'as': 'plane',
    'how':
        'the same picture lying on the road, seen from both sides: its '
        'pivot on the contact, the frame\'s left (-x) along the throw '
        'line, the frame\'s up along `out`',
    // Metres off the road.
    'lift': sparkFlatLift,
  },
  // The spray seen along the road.
  'end': {
    'effects': 'endEffects',
    'as': 'uprightBillboard',
    'how':
        'an upright picture turned about the road\'s up to face the '
        'camera, its pivot on the road',
    // Metres along the throw line from the contact (the rim's radius:
    // just clear of the wheel, so it is not buried in it from behind
    // and is hidden by it from ahead).
    'back': rimRadius,
    'opacity':
        'cos(a) squared, a = the angle, seen from above, between the throw '
        'line and the line from the camera to the contact',
  },
  // For a game that emits its own in 3D from the effects' particles:
  // how far apart they fly to the sides of the throw line, in all.
  'sideSpreadDegrees': rimSparkSideSpread,
};
