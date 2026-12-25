// The far backdrop round an outdoor area (area_backdrop_build.dart):
// every outdoor sample has one, it is the same mesh at every time of
// day (only its colours change, so a game blends one time's file into
// the next), it lights up at night, and the exported file draws it
// without fog as the Room Creator does.
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomPart _backdrop(RoomDesign d) =>
    buildRoomModel(d).root.all.firstWhere((p) => p.name == 'area_backdrop');

/// How bright colour [i] of [c] (ARGB) is, 0..3.
double _lum(List<int> c, int i) =>
    ((c[i] >> 16 & 255) + (c[i] >> 8 & 255) + (c[i] & 255)) / 255;

void main() {
  final outdoor = [
    for (final d in roomSamples)
      if (d.outdoor) d,
  ];

  test('every outdoor sample has a far backdrop', () {
    expect(outdoor.length, greaterThan(8));
    for (final d in outdoor) {
      expect(d.backdrop, isNot(AreaBackdrop.none), reason: d.name);
      expect(_backdrop(d).mesh!.triangleCount, greaterThan(100));
    }
  });

  test('the same mesh at every time of day; only its colours change', () {
    for (final d in outdoor) {
      final day = _backdrop(withTimeOfDay(d, DayTime.day)).mesh!;
      for (final t in DayTime.values) {
        final m = _backdrop(withTimeOfDay(d, t)).mesh!;
        expect(m.positions, day.positions, reason: '${d.name} ${t.name}');
        expect(m.indices, day.indices, reason: '${d.name} ${t.name}');
      }
      final night = _backdrop(withTimeOfDay(d, DayTime.night)).mesh!;
      expect(night.colors, isNot(day.colors), reason: d.name);
    }
  });

  test('far lights at night: unseen by day, the brightest things at '
      'night', () {
    for (final d in outdoor) {
      final day = _backdrop(withTimeOfDay(d, DayTime.day)).mesh!.colors!;
      final night = _backdrop(withTimeOfDay(d, DayTime.night)).mesh!.colors!;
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
      expect(lit, greaterThanOrEqualTo(8), reason: '${d.name}: $lit lit');
      // By day those same corners are no brighter than the rest.
      var daySum = 0.0;
      for (var i = 0; i < n; i++) {
        daySum += _lum(day, i);
      }
      expect(litByDay / lit, lessThan(daySum / n * 1.35), reason: d.name);
    }
  });

  test('the file draws the backdrop without fog', () {
    final j = glbJson(exportRoomGlb(roadSample));
    final mats = (j['materials']! as List).cast<Map>();
    final b = mats.firstWhere((m) => m['name'] == 'backdrop');
    expect((b['extras'] as Map)['fogged'], false);
  });
}
