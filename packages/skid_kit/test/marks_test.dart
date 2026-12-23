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

  popped();
}

// Popped tyres' marks (car_kit's tyres: a flat, a bare rim).
void popped() {
  double lum(int c) => ((c >> 16 & 255) + (c >> 8 & 255) + (c & 255)) / 3 / 255;

  /// The middle piece's marked pixels: how many, how bright, and how many
  /// rows across the strip carry any.
  (int, double, int) stats(SkidSet set, SkidMark m) {
    final px = paintSkidStrip(set, treadById('street'), m, 1);
    var n = 0, rows = 0;
    var sum = 0.0;
    for (var y = 0; y < set.strip; y++) {
      var any = false;
      for (var x = 0; x < skidPiece; x++) {
        final c = px[y * skidPiece + x];
        if (c >>> 24 == 0) continue;
        n++;
        sum += lum(c);
        any = true;
      }
      if (any) rows++;
    }
    return (n, n == 0 ? 0 : sum / n, rows);
  }

  test('popped tyres leave their marks on every ground set', () {
    for (final set in skidSets) {
      expect(set.marks, containsAll([SkidMark.flat, SkidMark.rimScrape]));
    }
  });

  test('a flat smears wider than a rolling print; a rim scrapes pale '
      'narrow gouges on rubber', () {
    final rubber = skidSetById('rubber')!;
    final (printN, _, printRows) = stats(rubber, SkidMark.print);
    final (flatN, _, flatRows) = stats(rubber, SkidMark.flat);
    final (_, brakeLum, _) = stats(rubber, SkidMark.brake);
    final (rimN, rimLum, _) = stats(rubber, SkidMark.rimScrape);
    expect(flatRows, greaterThanOrEqualTo(printRows));
    expect(flatN, greaterThan(printN * 0.8));
    // (Bare metal on asphalt: lighter than rubber's marks, and far less
    // of the strip than a tyre's.)
    expect(rimLum, greaterThan(brakeLum + 0.1));
    expect(rimN, lessThan(flatN));
  });
}
