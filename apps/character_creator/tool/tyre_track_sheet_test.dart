// A sheet of the tyre tracks in mud and paint: every tread (a row each),
// its rolling print then its braking skid, from the puddle to nothing,
// the colours taking turns; and every mark of one tread in mud.
//   flutter test tool/tyre_track_sheet_test.dart --dart-define=OUT=dir
import 'dart:io';
import 'dart:typed_data';

import 'package:character_creator/src/tyre_tracks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skid_kit/skid_kit.dart';
import 'package:vfx_kit/vfx_kit.dart';

const _out = String.fromEnvironment('OUT');
const _order = [0, 1, 2, 3, 4, 5];

void main() {
  test('tyre track sheet', () {
    if (_out.isEmpty) return;
    const sc = 2, gap = 6;
    final wide = _order.length * skidPiece * sc;
    const row = trackStrip * sc + gap;
    void sheet(
      String name,
      List<List<(TreadPattern, SkidMark, TrackColour)>> r,
    ) {
      final w = r.first.length * (wide + gap) + gap, h = r.length * row + gap;
      final img = FxImage(w, h);
      for (var i = 0; i < w * h; i++) {
        img.rgba.setAll(i * 4, const [0x72, 0x73, 0x78, 255]);
      }
      for (final (j, cells) in r.indexed) {
        for (final (i, (t, m, c)) in cells.indexed) {
          for (final (k, piece) in _order.indexed) {
            final pic = colourTrack(
              Uint8List.fromList(trackStripTones(c.stuff, t, m, piece)),
              skidPiece,
              c.tones,
            );
            for (var y = 0; y < trackStrip * sc; y++) {
              for (var x = 0; x < skidPiece * sc; x++) {
                final o = ((y ~/ sc) * skidPiece + x ~/ sc) * 4;
                if (pic.rgba[o + 3] == 0) continue;
                final to =
                    ((gap + j * row + y) * w +
                        gap +
                        i * (wide + gap) +
                        k * skidPiece * sc +
                        x) *
                    4;
                img.rgba.setRange(to, to + 3, pic.rgba, o);
              }
            }
          }
        }
      }
      File('$_out/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(encodePng(img));
    }

    sheet('tyre_tracks', [
      for (final (i, t) in treadPatterns.indexed)
        [
          (t, SkidMark.print, trackColours[i % 4]),
          (t, SkidMark.print, trackColours[4 + (i * 3 + 2) % 8]),
        ],
    ]);
    sheet('tyre_track_marks', [
      for (final (i, m) in trackMarks.indexed)
        [
          (treadById('allTerrain'), m, trackColours[i % 4]),
          (treadById('allTerrain'), m, trackColours[4 + (i * 3) % 8]),
        ],
    ]);
  });
}
