// Fit markers (racing), read back from the exported files alone: every
// body's car .glb says, seat by seat and for each base body, which
// heights are green, which work (green or yellow) and, band by band,
// every conflict (what into what, how far, where, in words); a
// character's .glb says how it drives every body and sits in every seat,
// each yellow and red with its conflicts, and agrees with its own
// carSeats (and with the car's bands at its height); the profile file
// names every body and says what the words mean. Nothing is refused:
// every character still has a seat entry in every car. Only what a
// player sees is judged: the feet and the pedals never are.
import 'dart:convert';

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Kei body [h] metres tall (its height slider).
CharacterDesign _kei(double h, {String hair = 'buzzCut', String? hat}) {
  var k = h / keiDesign.toSpec().height;
  for (var i = 0; i < 4; i++) {
    k *=
        h /
        keiDesign.copyWith(proportions: Proportions(height: k)).toSpec().height;
  }
  return keiDesign.copyWith(
    hair: hair,
    proportions: Proportions(height: k),
    accessories: {...keiDesign.accessories}
      ..remove(PartSlot.head)
      ..addAll({PartSlot.head: ?hat}),
  );
}

Map<String, Object?> _racing(Map<String, Object?> extras) =>
    ((extras['fitMarkers']! as Map)[racingProfile]! as Map)
        .cast<String, Object?>();

const _levels = ['green', 'yellow', 'red'];

/// The level of [conflicts]: the worst (none: green).
String _worst(List<Map> conflicts) => conflicts.fold(
  'green',
  (m, c) => _levels.indexOf(c['level'] as String) > _levels.indexOf(m)
      ? c['level'] as String
      : m,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final (lo, hi) = creatorHeights;

  test('every body\'s file marks its seats for every height', () async {
    expect(lo, lessThan(1.0));
    expect(hi, greaterThan(2.2));
    for (final m in plainCars) {
      final glb = exportCarGlb(m);
      // (Readable: engine3d loads it.)
      await loadGltfModel(glb, name: m.body.id);
      final extras = (glbJson(glb)!['extras']! as Map).cast<String, Object?>();
      final r = _racing(extras);
      final why = m.body.id;
      expect(r['profile'], racingProfile, reason: why);
      expect(r['version'], fitMarkerVersion, reason: why);
      expect(r['blocks'], isFalse, reason: why);
      expect(r['body'], m.body.id, reason: why);
      final seats = (r['seats']! as Map).cast<String, Object?>();
      expect(seats.keys.toSet(), {for (final s in m.seats) s.id}, reason: why);
      for (final seat in m.seats) {
        final s = (seats[seat.id]! as Map).cast<String, Object?>();
        final w = '$why ${seat.id}';
        expect(s['node'], 'seat_${seat.id}', reason: w);
        expect(s['driver'], seat.driver, reason: w);
        final bodies = (s['bodies']! as Map).cast<String, Object?>();
        expect(bodies.keys.toList(), fitBodies, reason: w);
        var someoneFits = false;
        for (final body in fitBodies) {
          final x = (bodies[body]! as Map).cast<String, Object?>();
          final wb = '$w $body';
          // The bands run from the shortest the body's height slider
          // makes to the tallest, in order, no gaps.
          final heights = (x['heights']! as List).cast<num>();
          expect(heights[0], greaterThanOrEqualTo(lo - 0.005), reason: wb);
          expect(heights[1], lessThanOrEqualTo(hi + 0.005), reason: wb);
          final bands = (x['bands']! as List).cast<Map>();
          expect(bands.first['from'], heights[0], reason: wb);
          expect(bands.last['to'], heights[1], reason: wb);
          for (var i = 1; i < bands.length; i++) {
            final gap = (bands[i]['from'] as num) - (bands[i - 1]['to'] as num);
            expect(gap, inInclusiveRange(0, 0.0101), reason: '$wb band $i');
          }
          for (final b in bands) {
            final marker = b['marker'];
            expect(_levels, contains(marker), reason: wb);
            final cs = ((b['conflicts'] as List?) ?? const []).cast<Map>();
            // Never a level without its reason; green has none.
            expect(cs.isEmpty, marker == 'green', reason: wb);
            expect(_worst(cs), marker, reason: wb);
            for (final c in cs) {
              expect(racingConflicts, contains(c['code']), reason: wb);
              expect(c['part'], isNotEmpty, reason: wb);
              expect(c['into'], isNotEmpty, reason: wb);
              final mm = (c['mm'] as List?)?.cast<num>();
              if (c['code'] == 'legInto' || c['code'] == 'headInRoof') {
                // How far, least to most over the band; a clip up to the
                // cut-off is yellow, deeper red.
                expect(mm![0], lessThanOrEqualTo(mm[1]), reason: wb);
                if (mm[1] <= fitYellowClip * 1000) {
                  expect(c['level'], 'yellow', reason: wb);
                }
                if (mm[0] > fitYellowClip * 1000) {
                  expect(c['level'], 'red', reason: wb);
                }
              }
            }
            for (final n in (b['notes'] as List?) ?? const []) {
              expect(racingNotes, contains(n), reason: wb);
            }
          }
          final works = (x['works'] as List?)?.cast<num>();
          final green = (x['green'] as List?)?.cast<num>();
          if (works == null) {
            expect(green, isNull, reason: wb);
            continue;
          }
          someoneFits = true;
          if (green != null) {
            expect(works[0], lessThanOrEqualTo(green[0]), reason: wb);
            expect(works[1], greaterThanOrEqualTo(green[1]), reason: wb);
          }
          // What happens outside: a red band with its conflicts, each way
          // it stops working.
          for (final (side, out) in [
            ('taller', works[1] < heights[1]),
            ('shorter', works[0] > heights[0]),
          ]) {
            if (!out) {
              expect(x[side], isNull, reason: '$wb $side');
              continue;
            }
            final o = (x[side]! as Map).cast<String, Object?>();
            expect(o['marker'], 'red', reason: '$wb $side');
            expect(o['conflicts'], isNotEmpty, reason: '$wb $side');
          }
        }
        expect(someoneFits, isTrue, reason: w);
        // A driver's hat too tall for the roof goes on the seat beside.
        final hat = (s['hatTooTall']! as Map).cast<String, Object?>();
        if (seat.driver) {
          final beside = m.seats.firstWhere((x) => x.row == 0 && !x.driver);
          expect(hat['what'], 'off', reason: w);
          expect(hat['onto'], 'seat_${beside.id}', reason: w);
          expect(hat['level'], 'yellow', reason: w);
        } else {
          expect(hat['what'], 'staysOn', reason: w);
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('a character\'s file marks how it drives every body', () async {
    // Grown-ups from short to the tallest and the base bodies,
    // bare-headed with short hair; a 1.85 m driver with a traffic cone
    // and one with an afro; the smallest child.
    final people = {
      'short': _kei(1.4),
      'middle': _kei(1.75),
      'kei 1.55': _kei(1.55),
      'kei 1.95': _kei(1.95),
      'juno': junoDesign.copyWith(
        hair: 'buzzCut',
        accessories: {...junoDesign.accessories}..remove(PartSlot.head),
      ),
      'bo': boDesign.copyWith(
        hair: 'buzzCut',
        accessories: {...boDesign.accessories}..remove(PartSlot.head),
      ),
      'tallest': _kei(hi),
      'cone': _kei(1.85, hat: 'hat_traffic_cone'),
      'afro': _kei(1.85, hair: 'afro'),
      'child': boDesign.copyWith(
        hair: 'buzzCut',
        accessories: {...boDesign.accessories}..remove(PartSlot.head),
        proportions: const Proportions(
          height: Proportions.min,
          legs: Proportions.min,
        ),
      ),
    };
    final carFiles = {
      for (final m in plainCars)
        m.body.id: _racing(
          (glbJson(exportCarGlb(m))!['extras']! as Map).cast<String, Object?>(),
        ),
    };
    final drivesBy = <String, Map<String, Object?>>{};
    final allCodes = <String>{};
    var agreed = 0;
    for (final e in people.entries) {
      final model = FacetModel.holding(
        e.value.toSpec(),
        FacetLook.ps1,
        left: true,
        right: true,
      );
      final parts = seatedGlbParts(model);
      final glb = exportFacetGlb(
        model,
        clips: parts.clips,
        extras: parts.extras,
        hairVariants: parts.hairVariants,
      );
      await loadGltfModel(glb, name: e.key);
      final extras = (glbJson(glb)!['extras']! as Map).cast<String, Object?>();
      final r = _racing(extras);
      final who = e.key;
      expect(r['profile'], racingProfile, reason: who);
      expect(r['blocks'], isFalse, reason: who);
      expect(
        (r['height']! as num).toDouble(),
        closeTo(model.spec.height, 0.006),
        reason: who,
      );
      final drives = (r['drives']! as Map).cast<String, Object?>();
      drivesBy[who] = drives;
      expect(drives.keys.toSet(), {for (final b in carBodies) b.id});
      // Every seat of every car, one entry each, the same as carSeats.
      final carSeats = (extras['carSeats']! as List).cast<Map>();
      final marks = (r['seats']! as List).cast<Map>();
      expect(marks.length, carSeats.length, reason: who);
      for (final c in carSeats) {
        final mk = marks.singleWhere(
          (x) => x['body'] == c['body'] && x['seat'] == c['seat'],
        );
        final w = '$who ${c['body']} ${c['seat']}';
        final cs = ((mk['conflicts'] as List?) ?? const []).cast<Map>();
        final codes = {for (final x in cs) x['code'] as String};
        allCodes.addAll(codes);
        // Never a level without its reasons: what, into what, how far,
        // where, in words.
        expect(cs.isEmpty, mk['marker'] == 'green', reason: w);
        expect(_worst(cs), mk['marker'], reason: w);
        for (final x in cs) {
          expect(racingConflicts, contains(x['code']), reason: w);
          for (final k in ['part', 'into', 'node', 'says']) {
            expect(x[k], isA<String>(), reason: '$w ${x['code']} $k');
          }
          if (x['code'] != 'hatOff') expect(x['mm'], isA<int>(), reason: w);
          if (x['code'] == 'legInto') {
            expect(x['mm'] as int, greaterThan(0), reason: w);
            expect(
              x['level'],
              (x['mm'] as int) <= fitYellowClip * 1000 ? 'yellow' : 'red',
              reason: w,
            );
            expect(x['says'], contains(x['part']), reason: w);
          }
          if (x['code'] == 'handsShort') expect(x['level'], 'red');
        }
        // The same as how the file sits them: the seat check judges only
        // what a player sees (head, hands, knees), as the markers do.
        final why = (c['why'] as String?) ?? '';
        expect(codes.contains('hatOff'), c['hatOff'] != null, reason: w);
        expect(
          codes.contains('hairFlattened'),
          c['flattensHair'] == true,
          reason: w,
        );
        expect(codes.contains('headInRoof'), why.contains('roof'), reason: w);
        expect(codes.contains('legInto'), why.contains('knees hit'), reason: w);
        expect(
          codes.contains('handsShort'),
          why.contains('hands do not reach'),
          reason: w,
        );
        expect(
          c['fits'] == false,
          codes.intersection({
            'headInRoof',
            'legInto',
            'handsShort',
          }).isNotEmpty,
          reason: w,
        );
        expect(why, isNot(contains('feet')), reason: w);
        final notes = ((mk['notes'] as List?) ?? const []).cast<String>();
        expect(
          notes.contains('seatLowered'),
          (c['drop']! as num) > 1e-4,
          reason: w,
        );
        if (c['seat'] == 'front.right') {
          expect(drives[c['body']], mk['marker'], reason: w);
        }
        // Bare-headed with short hair, the character agrees with the car
        // file's bands for its own body at its height on whether it is
        // red (away from where that changes: the bands are measured a
        // slider step apart).
        if ({'cone', 'afro'}.contains(who)) continue;
        final h = (r['height']! as num).toDouble();
        final body = switch (who) {
          'child' || 'bo' => boDesign.body,
          'juno' => junoDesign.body,
          _ => keiDesign.body,
        };
        final bands =
            ((((carFiles[c['body']]!['seats']! as Map)[c['seat']]!
                            as Map)['bodies']!
                        as Map)[body]!
                    as Map)['bands']!
                as List;
        bool redAt(double at) {
          var best = bands.first as Map;
          var d = double.infinity;
          for (final x in bands.cast<Map>()) {
            final from = (x['from'] as num).toDouble();
            final to = (x['to'] as num).toDouble();
            final e = at < from ? from - at : (at > to ? at - to : 0.0);
            if (e < d) (best, d) = (x, e);
          }
          return best['marker'] == 'red';
        }

        // (Only the heights the body's height slider makes.)
        final first = (bands.first as Map)['from'] as num;
        final last = (bands.last as Map)['to'] as num;
        if (h < first || h > last) continue;
        final says = {redAt(h - 0.02), redAt(h), redAt(h + 0.02)};
        if (says.length > 1) continue;
        expect(mk['marker'] == 'red', says.single, reason: '$w at $h m');
        agreed++;
      }
    }
    // The tallest drives a low car badly; a middle grown-up drives most
    // bodies; the cone comes off onto the seat and the afro is pressed
    // flat somewhere; the smallest child drives some bodies (the feet
    // and the pedals are not judged).
    expect(drivesBy['tallest']!['roadster'], 'red');
    expect(
      drivesBy['middle']!.values.where((v) => v != 'red').length,
      greaterThan(carBodies.length ~/ 2),
    );
    expect(drivesBy['child']!.values, contains('green'));
    expect(agreed, greaterThan(100));
    expect(
      allCodes,
      containsAll(['hatOff', 'hairFlattened', 'headInRoof', 'legInto']),
    );
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('the profile file names every body and what the words mean', () {
    final p =
        jsonDecode(jsonEncode(racingFitProfileJson())) as Map<String, Object?>;
    expect(p['kind'], 'fit_profile');
    expect(p['profile'], racingProfile);
    expect(p['version'], fitMarkerVersion);
    expect(p['blocks'], isFalse);
    expect((p['markers']! as Map).keys.toList(), _levels);
    expect((p['conflicts']! as Map).keys.toSet(), racingConflicts.keys.toSet());
    expect((p['notes']! as Map).keys.toSet(), racingNotes.keys.toSet());
    expect((p['cutoffs']! as Map)['yellowClipMm'], fitYellowClip * 1000);
    final bodies = (p['bodies']! as Map).cast<String, Object?>();
    expect(bodies.keys.toSet(), {for (final b in carBodies) b.id});
    // The same seats as each body's own file.
    for (final m in plainCars) {
      final own = _racing(
        (glbJson(exportCarGlb(m))!['extras']! as Map).cast<String, Object?>(),
      );
      expect(
        jsonEncode(bodies[m.body.id]),
        jsonEncode(own['seats']),
        reason: m.body.id,
      );
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
