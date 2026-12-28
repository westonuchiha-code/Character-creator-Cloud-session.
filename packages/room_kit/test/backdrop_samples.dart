// The far backdrop of the ready-made outdoor areas, checked a share at a
// time by backdrop_samples_1_test.dart to backdrop_samples_4_test.dart
// (building every area whole at every time of day takes minutes): every
// area has one, it is the same mesh at every time of day (only its
// colours change, so a game blends one time's file into the next), and
// it lights up at night.
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// How many files share the areas out.
const backdropShares = 4;

/// How bright colour [i] of [c] (ARGB) is, 0..3.
double _lum(List<int> c, int i) =>
    ((c[i] >> 16 & 255) + (c[i] >> 8 & 255) + (c[i] & 255)) / 255;

Mesh _backdrop(RoomDesign d) =>
    buildRoomModel(d).root.all
        .firstWhere((p) => p.name == 'area_backdrop')
        .mesh!;

/// The checks on every [backdropShares]th outdoor area from [share]
/// (0 to [backdropShares] - 1): every area is in exactly one share.
void backdropSampleTests(int share) {
  final outdoor = [
    for (final d in roomSamples)
      if (d.outdoor) d,
  ];

  test('there are outdoor areas to check in every share', () {
    expect(outdoor.length, greaterThan(8));
    expect(share, inInclusiveRange(0, backdropShares - 1));
  });

  for (var k = share; k < outdoor.length; k += backdropShares) {
    final d = outdoor[k];
    // (Each time of day built once for all the checks on this area.)
    late final at = {
      for (final t in DayTime.values) t: _backdrop(withTimeOfDay(d, t)),
    };
    group(d.name, () {
      test('has a far backdrop', () {
        expect(d.backdrop, isNot(AreaBackdrop.none));
        expect(_backdrop(d).triangleCount, greaterThan(100));
      });

      test('the same mesh at every time of day; only its colours '
          'change', () {
        final day = _backdrop(withTimeOfDay(d, DayTime.day));
        for (final t in DayTime.values) {
          expect(at[t]!.positions, day.positions, reason: t.name);
          expect(at[t]!.indices, day.indices, reason: t.name);
        }
        expect(at[DayTime.night]!.colors, isNot(day.colors));
      });

      test('far lights at night: unseen by day, the brightest things at '
          'night', () {
        final day = at[DayTime.day]!.colors!;
        final night = at[DayTime.night]!.colors!;
        final n = night.length;
        var most = 0.0, sum = 0.0;
        for (var i = 0; i < n; i++) {
          final l = _lum(night, i);
          sum += l;
          if (l > most) most = l;
        }
        final mean = sum / n;
        // (Lit windows and hill lights stand well out of the dark.)
        var lit = 0, litByDay = 0.0;
        for (var i = 0; i < n; i++) {
          if (_lum(night, i) > mean * 1.5 && _lum(night, i) > 1.2) {
            lit++;
            litByDay += _lum(day, i);
          }
        }
        expect(lit, greaterThanOrEqualTo(8), reason: '$lit lit');
        // By day those same corners are no brighter than the rest.
        var daySum = 0.0;
        for (var i = 0; i < n; i++) {
          daySum += _lum(day, i);
        }
        expect(litByDay / lit, lessThan(daySum / n * 1.35));
      });
    });
  }
}
