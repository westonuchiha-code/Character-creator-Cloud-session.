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

/// Mud's tones: wet, dark with a little shine; dried, pale and dusty.
const mudTones = PaintTones(
  name: 'mud',
  thin: 0x5A432F,
  light: 0x6E5239,
  body: 0x4E3826,
  shade: 0x30211A,
  shine: 0xA08C74,
  outline: 0x1C130E,
  driedThin: 0x9A8260,
  driedLight: 0xB89E78,
  driedBody: 0x967C5A,
  driedShade: 0x6C563C,
);

/// Every colour a track comes in: mud, then the paints.
final trackColours = [mudTones, ...paintColours];

TrackStuff trackStuffOf(PaintTones c) =>
    c.name == 'mud' ? TrackStuff.mud : TrackStuff.paint;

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
String trackFile(PaintTones c, {bool dried = false}) =>
    'tyre_track_${c.name}${dried ? '_dried' : ''}.png';
String trackTintFile(TrackStuff s) => 'tyre_track_${s.name}_tint.png';

/// What `tyre_tracks.json` says.
Map<String, Object?> tyreTracksJson() => {
  'format': 'tyre-tracks/1',
  'filter': 'nearest',
  'premultipliedAlpha': false,
  ...trackLayoutJson(),
  'colours': {
    for (final c in trackColours)
      c.name: {
        ...c.toJson(),
        'files': {
          'fresh': trackFile(c),
          'dried': trackFile(c, dried: true),
          'tint': trackTintFile(trackStuffOf(c)),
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
          colourTrack(_atlas(trackStuffOf(c)), trackWidth, c, dried: dried),
        ),
      ),
  tyreTracksFile: utf8.encode(
    const JsonEncoder.withIndent('  ').convert(tyreTracksJson()),
  ),
};

/// A look at [tread]'s tracks in [c], 256 across: a rolling print, a
/// braking skid, a slide, a burnout and a flat, each from the puddle to
/// its end.
FxImage trackPreview(TreadPattern tread, PaintTones c) {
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
      final s = trackStripTones(trackStuffOf(c), tread, m, piece);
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
  return colourTrack(tones, 256, c);
}
