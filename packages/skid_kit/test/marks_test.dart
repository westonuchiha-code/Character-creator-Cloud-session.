// The skid marks (marks.dart): every set's picture is its layout's size,
// every mark of every tread is there, the pieces join (the start's end
// and the end's start are the middle's), and each tread leaves its own
// print.
import 'dart:typed_data';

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

  test('snow over each ground shows that ground: no two alike', () {
    final seen = <String>{};
    for (final set in snowSets) {
      seen.add(
        paintSkidStrip(set, treadById('street'), SkidMark.brake, 1).join(','),
      );
      expect(skidSetById(set.id), set);
    }
    expect(seen, hasLength(snowSets.length));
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

  blood();
  popped();
  tracks();
}

// The marks' blood versions (blood.dart).
void blood() {
  // How many pixels of a blood strip are blood: those that are not the
  // ground's own mark under it (on hard ground: any at all).
  int bloody(
    SkidSet set,
    TreadPattern t,
    SkidMark m,
    int piece, {
    int from = 0,
    int to = skidPiece,
  }) {
    final px = paintSkidBloodStrip(set, t, m, piece);
    final under = set.margin > 0
        ? paintSkidStrip(set, t, m, piece == 5 ? 2 : 1)
        : Uint32List(px.length);
    var n = 0;
    for (var i = 0; i < px.length; i++) {
      final x = i % skidPiece;
      if (x >= from && x < to && px[i] != under[i]) n++;
    }
    return n;
  }

  test('every mark of every tread on every ground has its blood version, '
      'laid out as its layout says', () {
    for (final set in skidSets) {
      final px = paintSkidBloodAtlas(set);
      final w = bloodWidth(set);
      expect(px.length, w * bloodHeight(set), reason: set.id);
      final json = bloodJson(set, file: 'x.png');
      expect(json['size'], [w, bloodHeight(set)]);
      expect(json['pieces'], bloodPieces);
      final rects = (json['rects']! as Map).cast<String, Map>();
      expect(rects.keys, [for (final t in treadPatterns) t.id]);
      for (final t in treadPatterns) {
        expect(rects[t.id]!.keys, [for (final m in set.marks) m.name]);
        for (final m in set.marks) {
          final pieces = (rects[t.id]![m.name] as Map).cast<String, List>();
          expect(pieces.keys, bloodPieces);
          // (The wet piece in the picture is the wet strip, and bloody.)
          final r = pieces['wet']!.cast<int>();
          expect(r, bloodRect(set, t, m, 1));
          final strip = paintSkidBloodStrip(set, t, m, 1);
          for (var y = 0; y < r[3]; y++) {
            for (var x = 0; x < r[2]; x++) {
              expect(px[(r[1] + y) * w + r[0] + x], strip[y * skidPiece + x]);
            }
          }
          expect(
            bloody(set, t, m, 1),
            greaterThan(skidPiece * 2),
            reason: '${set.id} ${t.id} ${m.name}',
          );
        }
      }
    }
  });

  test('the blood fades as the tyre dries: a pool at the start, each piece '
      'less than the one before, none left at the end', () {
    for (final set in skidSets) {
      for (final t in treadPatterns) {
        for (final m in set.marks) {
          final why = '${set.id} ${t.id} ${m.name}';
          final n = [
            for (var i = 0; i < bloodPieces.length; i++) bloody(set, t, m, i),
          ];
          for (var i = 2; i <= 4; i++) {
            expect(n[i], lessThan(n[i - 1]), reason: '$why: piece $i');
          }
          expect(n[5], lessThan(n[4]), reason: '$why: the end');
          expect(
            bloody(set, t, m, 5, from: 48),
            0,
            reason: '$why: the end dry',
          );
          // (The pool: solid blood where the tyre met it.)
          expect(
            bloody(set, t, m, 0, from: 10, to: 30),
            greaterThan(20 * skidTyre * 0.6),
            reason: '$why: the pool',
          );
        }
      }
    }
  });

  test('the blood pieces join: the start meets the wet piece, the end the '
      'faint one; on soft ground the rut is still there under it', () {
    for (final set in skidSets) {
      for (final t in treadPatterns) {
        for (final m in set.marks) {
          final start = paintSkidBloodStrip(set, t, m, 0);
          final wet = paintSkidBloodStrip(set, t, m, 1);
          final faint = paintSkidBloodStrip(set, t, m, 4);
          final end = paintSkidBloodStrip(set, t, m, 5);
          final plain = paintSkidStrip(set, t, m, 1);
          for (var y = 0; y < set.strip; y++) {
            final row = y * skidPiece;
            final why = '${set.id} ${t.id} ${m.name} row $y';
            expect(start[row + 63], wet[row + 63], reason: why);
            expect(end[row], faint[row], reason: why);
          }
          if (set.margin > 0) {
            // (The ground's own mark still shows where the blood has
            // gone: most of the faint piece is the plain rut.)
            var marked = 0, same = 0;
            for (var i = 0; i < faint.length; i++) {
              if (plain[i] >>> 24 == 0) continue;
              marked++;
              if (faint[i] == plain[i]) same++;
            }
            expect(
              same,
              greaterThan(marked * 0.4),
              reason: '${set.id} ${t.id} ${m.name}',
            );
          }
        }
      }
    }
  });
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

// The tracks in paint and mud (tracks.dart).
void tracks() {
  test('every tread leaves every mark in paint and in mud: laid out as the '
      'layout says, a puddle first, running out to nothing, joined', () {
    final layout = trackLayoutJson();
    expect(layout['size'], [trackWidth, trackHeight]);
    final rects = (layout['rects']! as Map).cast<String, Map>();
    expect(rects.keys, [for (final t in treadPatterns) t.id]);
    int count(Uint8List s, [int from = 0, int to = skidPiece]) {
      var n = 0;
      for (var i = 0; i < s.length; i++) {
        if (s[i] != 0 && i % skidPiece >= from && i % skidPiece < to) n++;
      }
      return n;
    }

    for (final stuff in TrackStuff.values) {
      final px = trackAtlas(stuff);
      expect(px, hasLength(trackWidth * trackHeight));
      expect(px.toSet(), {for (var i = 0; i < trackTones.length; i++) i});
      for (final t in treadPatterns) {
        expect(rects[t.id]!.keys, [for (final m in trackMarks) m.name]);
        for (final m in trackMarks) {
          final why = '${stuff.name} ${t.id} ${m.name}';
          final s = [
            for (var i = 0; i < bloodPieces.length; i++)
              trackStripTones(stuff, t, m, i),
          ];
          final r = ((rects[t.id]![m.name] as Map)['wet'] as List).cast<int>();
          for (var y = 0; y < r[3]; y++) {
            for (var x = 0; x < r[2]; x++) {
              if (px[(r[1] + y) * trackWidth + r[0] + x] !=
                  s[1][y * skidPiece + x]) {
                fail('$why at $x,$y');
              }
            }
          }
          expect(count(s[0], 10, 30), greaterThan(20 * skidTyre * 0.6));
          expect(count(s[1]), greaterThan(skidPiece * 2), reason: why);
          for (var i = 2; i <= 5; i++) {
            expect(count(s[i]), lessThan(count(s[i - 1])), reason: '$why $i');
          }
          expect(count(s[5], 48), 0, reason: '$why: the end');
          for (var y = 0; y < trackStrip; y++) {
            final row = y * skidPiece;
            expect(s[0][row + 63], s[1][row + 63], reason: '$why row $y');
            expect(s[5][row], s[4][row], reason: '$why row $y');
          }
        }
      }
    }
  });
}
