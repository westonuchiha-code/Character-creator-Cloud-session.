// The tracks a tyre leaves after paint or mud, as files (skid_kit's
// tracks.dart draws them, vfx_kit's paint colours colour them): one
// picture a colour, wet and dried, with every tread's every mark in it,
// a grey one of each to tint, and `tyre_tracks.json` (EXPORTS.md, "Tyre
// tracks in paint and mud").
import 'dart:convert';
import 'dart:typed_data';

import 'package:skid_kit/skid_kit.dart';
import 'package:vfx_kit/vfx_kit.dart';

/// The data file's name.
const tyreTracksFile = 'tyre_tracks.json';

/// A colour a track comes in: its name in the files (`mud` the brown one,
/// `mud_red`..., `blue`...), what it is and its tones.
class TrackColour {
  const TrackColour(this.name, this.stuff, this.tones);
  final String name;
  final TrackStuff stuff;
  final PaintTones tones;
}

/// Every colour a track comes in: the muds, then the paints.
final trackColours = [
  for (final c in mudColours)
    TrackColour(c.name == 'brown' ? 'mud' : 'mud_${c.name}', TrackStuff.mud, c),
  for (final c in paintColours) TrackColour(c.name, TrackStuff.paint, c),
];

final _atlases = <TrackStuff, Uint8List>{};
Uint8List _atlas(TrackStuff s) => _atlases[s] ??= trackAtlas(s);

/// A map of tones ([trackTones]) in [c] (null: the greys to tint).
FxImage colourTrack(
  Uint8List tones,
  int width,
  PaintTones? c, {
  bool dried = false,
}) {
  final img = FxImage(width, tones.length ~/ width);
  for (var i = 0; i < tones.length; i++) {
    final t = tones[i];
    if (t == 0) continue;
    final int rgb;
    if (c == null) {
      rgb = PaintTone.grey[t] * 0x010101;
    } else {
      rgb = (dried
          ? [
              0,
              c.driedThin,
              c.driedLight,
              c.driedBody,
              c.driedShade,
              c.driedLight,
            ]
          : [0, c.thin, c.light, c.body, c.shade, c.shine])[t];
    }
    img.rgba
      ..[i * 4] = (rgb >> 16) & 0xFF
      ..[i * 4 + 1] = (rgb >> 8) & 0xFF
      ..[i * 4 + 2] = rgb & 0xFF
      ..[i * 4 + 3] = 255;
  }
  return img;
}

/// A track picture's file name.
String trackFile(TrackColour c, {bool dried = false}) =>
    'tyre_track_${c.name}${dried ? '_dried' : ''}.png';
String trackTintFile(TrackStuff s) => 'tyre_track_${s.name}_tint.png';

/// What `tyre_tracks.json` says.
Map<String, Object?> tyreTracksJson() => {
  'format': 'tyre-tracks/1',
  'filter': 'nearest',
  'fade': 'opacity',
  'premultipliedAlpha': false,
  ...trackLayoutJson(),
  'colours': {
    for (final c in trackColours)
      c.name: {
        'stuff': c.stuff.name,
        ...c.tones.toJson(),
        'files': {
          'fresh': trackFile(c),
          'dried': trackFile(c, dried: true),
          'tint': trackTintFile(c.stuff),
        },
      },
  },
  'tint': {
    'greys': {
      for (var i = 1; i < trackTones.length; i++)
        trackTones[i]: PaintTone.grey[i],
    },
    'files': {for (final s in TrackStuff.values) s.name: trackTintFile(s)},
  },
};

/// Every tyre track file by name, for the background.
Map<String, Uint8List> tyreTrackFilesJob(Object? _) => {
  for (final s in TrackStuff.values)
    trackTintFile(s): Uint8List.fromList(
      encodePng(colourTrack(_atlas(s), trackWidth, null)),
    ),
  for (final c in trackColours)
    for (final dried in [false, true])
      trackFile(c, dried: dried): Uint8List.fromList(
        encodePng(
          colourTrack(_atlas(c.stuff), trackWidth, c.tones, dried: dried),
        ),
      ),
  tyreTracksFile: utf8.encode(
    const JsonEncoder.withIndent('  ').convert(tyreTracksJson()),
  ),
};

/// A look at [tread]'s tracks in [c], 256 across: a rolling print, a
/// braking skid, a slide, a burnout and a flat, each from the puddle to
/// its end.
FxImage trackPreview(TreadPattern tread, TrackColour c) {
  final tones = Uint8List(256 * 256);
  const marks = [
    SkidMark.print,
    SkidMark.brake,
    SkidMark.yaw,
    SkidMark.burnout,
    SkidMark.flat,
  ];
  for (final (row, m) in marks.indexed) {
    for (final (i, piece) in const [0, 1, 3, 5].indexed) {
      final s = trackStripTones(c.stuff, tread, m, piece);
      for (var y = 0; y < trackStrip; y++) {
        tones.setRange(
          (8 + row * trackStrip + y) * 256 + i * skidPiece,
          (8 + row * trackStrip + y) * 256 + (i + 1) * skidPiece,
          s,
          y * skidPiece,
        );
      }
    }
  }
  return colourTrack(tones, 256, c.tones);
}
