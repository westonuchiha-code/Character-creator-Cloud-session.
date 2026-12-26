// A review sheet of the skid marks' blood versions (skid_kit's
// blood.dart): each laid as a game would, start, two of each drying
// piece, end, over its ground's colour.
//   flutter test tool/blood_marks_sheet_test.dart --dart-define=OUT=dir
import 'dart:io';
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show argbToPng;
import 'package:flutter_test/flutter_test.dart';
import 'package:skid_kit/skid_kit.dart';

const _out = String.fromEnvironment('OUT');
const _grounds = {
  'rubber': 0xFF58595E,
  'slush': 0xFFC9CFD6,
  'turf': 0xFF5C8A3A,
  'mud': 0xFF5E4634,
  'sand': 0xFFE0C898,
  'wetSand': 0xFFA89070,
  'gravel': 0xFF8A857C,
  'snow': 0xFFF2F5FA,
};
const _order = [0, 1, 1, 2, 2, 3, 3, 4, 4, 5];
const _scale = 2;

void _lay(
  Uint32List px,
  int w,
  int x0,
  int y0,
  SkidSet set,
  TreadPattern t,
  SkidMark m,
) {
  for (final (i, piece) in _order.indexed) {
    final strip = paintSkidBloodStrip(set, t, m, piece);
    for (var y = 0; y < set.strip * _scale; y++) {
      for (var x = 0; x < skidPiece * _scale; x++) {
        final c = strip[(y ~/ _scale) * skidPiece + x ~/ _scale];
        final a = (c >>> 24) / 255;
        if (a <= 0) continue;
        final at = (y0 + y) * w + x0 + i * skidPiece * _scale + x;
        final u = px[at];
        int ch(int s) =>
            ((c >> s & 255) * a + (u >> s & 255) * (1 - a)).round();
        px[at] = 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
      }
    }
  }
}

void main() {
  test('blood marks sheets', () {
    if (_out.isEmpty) return;
    final wide = _order.length * skidPiece * _scale;
    const gap = 6;
    // Every mark of the street tread on every ground.
    final street = treadById('street');
    for (final set in skidSets) {
      final row = set.strip * _scale + gap;
      final h = set.marks.length * row + gap;
      final px = Uint32List((wide + 2 * gap) * h)
        ..fillRange(0, (wide + 2 * gap) * h, _grounds[set.id]!);
      for (final (i, m) in set.marks.indexed) {
        _lay(px, wide + 2 * gap, gap, gap + i * row, set, street, m);
      }
      File('$_out/blood_marks_${set.id}.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(argbToPng(px, wide + 2 * gap, h));
    }
    // Every tread's rolling print and braking skid on hard ground.
    final rubber = skidSetById('rubber')!;
    final row = rubber.strip * _scale + gap;
    final h = treadPatterns.length * 2 * row + gap;
    final px = Uint32List((wide + 2 * gap) * h)
      ..fillRange(0, (wide + 2 * gap) * h, _grounds['rubber']!);
    for (final (i, t) in treadPatterns.indexed) {
      _lay(
        px,
        wide + 2 * gap,
        gap,
        gap + 2 * i * row,
        rubber,
        t,
        SkidMark.print,
      );
      _lay(
        px,
        wide + 2 * gap,
        gap,
        gap + (2 * i + 1) * row,
        rubber,
        t,
        SkidMark.brake,
      );
    }
    File('$_out/blood_marks_treads.png')
        .writeAsBytesSync(argbToPng(px, wide + 2 * gap, h));
  });
}
