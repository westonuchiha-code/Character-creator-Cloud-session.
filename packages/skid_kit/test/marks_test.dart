// The skid marks (marks.dart): every set's picture is its layout's size,
// every mark of every tread is there, the pieces join (the start's end
// and the end's start are the middle's), and each tread leaves its own
// print.
import 'package:flutter_test/flutter_test.dart';
import 'package:skid_kit/skid_kit.dart';

void main() {
  test('every set: its picture, its layout, every mark there', () {
    for (final set in skidSets) {
      final px = paintSkidAtlas(set);
      expect(px.length, set.width * set.height, reason: set.id);
      final json = set.toJson(file: 'x.png');
      expect(json['size'], [set.width, set.height]);
      expect((json['rects']! as Map).length, treadPatterns.length);
      for (final t in treadPatterns) {
        for (final m in set.marks) {
          final r = set.rect(t, m, 1);
          var marked = 0;
          for (var y = r[1]; y < r[1] + r[3]; y++) {
            for (var x = r[0]; x < r[0] + r[2]; x++) {
              if (px[y * set.width + x] >>> 24 > 0) marked++;
            }
          }
          expect(marked, greaterThan(r[2] * 4), reason: '${set.id} ${t.id} $m');
        }
      }
    }
  });

  test('the pieces join: start and end meet the middle', () {
    for (final set in skidSets) {
      for (final t in treadPatterns) {
        for (final m in set.marks) {
          final start = paintSkidStrip(set, t, m, 0);
          final middle = paintSkidStrip(set, t, m, 1);
          final end = paintSkidStrip(set, t, m, 2);
          for (var y = 0; y < set.strip; y++) {
            final row = y * skidPiece;
            final why = '${set.id} ${t.id} ${m.name} row $y';
            // (The start's last column is the middle's last: so it meets
            // the middle's first as the middle meets itself.)
            expect(start[row + 63], middle[row + 63], reason: why);
            expect(end[row], middle[row], reason: why);
          }
        }
      }
    }
  });

  test('each tread leaves its own print and braking skid', () {
    for (final set in skidSets) {
      for (final m in [SkidMark.print, SkidMark.brake]) {
        final seen = <String>{};
        for (final t in treadPatterns) {
          seen.add(paintSkidStrip(set, t, m, 1).join(','));
        }
        // (Two treads may drag the same stripes when locked; their prints
        // all differ.)
        expect(
          seen.length,
          m == SkidMark.print ? treadPatterns.length : greaterThan(6),
          reason: '${set.id} $m',
        );
      }
    }
  });

  test('the shared facts a game reads', () {
    final info = skidMarksInfo();
    expect(info['piece'], skidPiece);
    expect(info['tyre'], skidTyre);
    expect((info['types']! as Map).keys, [
      for (final m in SkidMark.values) m.name,
    ]);
    expect(info['treads'], hasLength(treadPatterns.length));
  });
}
