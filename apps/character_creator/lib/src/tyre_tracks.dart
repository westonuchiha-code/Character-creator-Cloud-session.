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

/// Snow carried onto bare ground, clean and as dirty slush (`dried`: half
/// melted).
const _snowTracks = [
  PaintTones(
    name: 'snow',
    thin: 0xC2CEE2,
    light: 0xFFFFFF,
    body: 0xEAF0F8,
    shade: 0xA8B6D2,
    shine: 0xFFFFFF,
    outline: 0x7C8AA8,
    driedThin: 0x7C8696,
    driedLight: 0xD8E0EA,
    driedBody: 0xAEB8C6,
    driedShade: 0x7A8494,
  ),
  PaintTones(
    name: 'slush',
    thin: 0x6A6E78,
    light: 0xC8CED8,
    body: 0x9EA2AC,
    shade: 0x64666E,
    shine: 0xE4E8EC,
    outline: 0x3C3E46,
    driedThin: 0x4A4E58,
    driedLight: 0x8C9098,
    driedBody: 0x6C7078,
    driedShade: 0x484C54,
  ),
];

/// Every colour a track comes in: the muds, the paints, then snow.
final trackColours = [
  for (final c in mudColours)
    TrackColour(c.name == 'brown' ? 'mud' : 'mud_${c.name}', TrackStuff.mud, c),
  for (final c in paintColours) TrackColour(c.name, TrackStuff.paint, c),
  for (final c in _snowTracks) TrackColour(c.name, TrackStuff.snow, c),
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

/// The tracks a tyre cuts in snow, by the ground under it: every winter
/// set (skid_kit's snow.dart, and its deep snow and slush), here for a
/// game whose ground is its own (a room's file brings those it needs).
final snowTrackSets = [
  skidSetById('snow')!,
  skidSetById('slush')!,
  ...snowSets,
];

/// The picture of snow set [s]'s tracks.
String snowTrackFile(SkidSet s) => 'snow_track_${s.id}.png';

/// What `tyre_tracks.json` says.
Map<String, Object?> tyreTracksJson() => {
  'format': 'tyre-tracks/1',
  'filter': 'nearest',
  'fade': 'opacity',
  'light': 'scene',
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
  // (Laid out as a room's skid marks: start, middle, end.)
  'inSnow': {
    ...skidMarksInfo()..remove('treads'),
    'sets': {
      for (final s in snowTrackSets) s.id: s.toJson(file: snowTrackFile(s)),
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
  for (final s in snowTrackSets)
    snowTrackFile(s): Uint8List.fromList(encodePng(_snowPicture(s))),
  tyreTracksFile: utf8.encode(
    const JsonEncoder.withIndent('  ').convert(tyreTracksJson()),
  ),
};

FxImage _snowPicture(SkidSet s) {
  final img = FxImage(s.width, s.height);
  final px = paintSkidAtlas(s);
  for (var i = 0; i < px.length; i++) {
    img.rgba
      ..[i * 4] = (px[i] >> 16) & 0xFF
      ..[i * 4 + 1] = (px[i] >> 8) & 0xFF
      ..[i * 4 + 2] = px[i] & 0xFF
      ..[i * 4 + 3] = px[i] >>> 24;
  }
  return img;
}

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
