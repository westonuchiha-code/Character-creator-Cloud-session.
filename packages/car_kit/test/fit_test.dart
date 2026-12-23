// People fit the seats. A sample of Character Creator people, small to
// tall (the three base bodies at the proportion sliders' ends and
// middle), in every seat of every body with every kind of front seat:
// - the hips are on the cushion, between the seat's sides;
// - the head clears the roof lining; where it would not, the seat goes
//   down, then back, and never further than it can; the car is never
//   made bigger: who does not fit is turned down with a reason, and the
//   tallest person each seat takes is recorded on it;
// - the driver's feet are on the pedals and the hands on the wheel's
//   rim, the sit pose's own joints agreeing with the fit;
// - nobody's joints leave the cabin.
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// (name, spec) for each person of the sample.
List<(String, FacetSpec)> _sample() => [
  for (final (n, d) in [
    ('Juno', junoDesign),
    ('Kei', keiDesign),
    ('Bo', boDesign),
  ])
    for (final k in [Proportions.min, 1.0, Proportions.max])
      (
        '$n x$k',
        d
            .copyWith(
              proportions: Proportions(height: k, legs: k),
            )
            .toSpec(),
      ),
];

CarModel _build(String body, [Map<String, String> parts = const {}]) =>
    buildCarModel(CarKit.repair(CarDesign(parts: {'body': body, ...parts})));

/// [seat] as the body has it (not raised by the ride height).
CarSeat _stock(CarModel m, CarSeat seat) =>
    seat.copyWith(hip: seat.hip - Vector3(0, m.lift, 0));

/// Every body with every kind of front seat it takes.
Iterable<CarModel> _cars() sync* {
  for (final b in carBodies) {
    for (final s in Seats.values) {
      final o = CarKit.slot('seats')!.options.firstWhere((o) => o.id == s.name);
      if (CarKit.fitProblem(o, b) != null) continue;
      yield _build(b.id, {'seats': s.name});
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the sample spans small to tall', () {
    final hs = [for (final (_, s) in _sample()) s.height];
    expect(hs.reduce(math.min), lessThan(1.1));
    expect(hs.reduce(math.max), greaterThan(2.0));
  });

  test('a car sorts with the person in it', () {
    expect(carSortGroup, facetSortGroup);
  });

  test('everyone is sat properly in every seat, or turned down', () {
    final people = _sample();
    var fits = 0, turned = 0, moved = 0;
    for (final m in _cars()) {
      final c = m.mounts.cabin;
      for (final seat in m.seats) {
        final stock = _stock(m, seat);
        final where = '${m.body.id} ${m.interior.seats.name} ${seat.id}';
        for (final (name, spec) in people) {
          final p = Sitter.of(spec);
          final f = fitSeat(c, m.interior, stock, p);
          final who = '$where, $name';
          // The hips: over the cushion, between the seat's sides.
          expect(f.hip.y - (stock.cushionY - f.drop), closeTo(p.rise, 1e-9));
          expect(f.hip.z, stock.hip.z, reason: who);
          expect(p.legX + 0.05, lessThan(seat.half + 0.03), reason: who);
          // The seat: slid no further than its rails, down and back no
          // further than it goes; down first, back only then.
          expect(f.slide, inInclusiveRange(-slideBack, slideForward));
          // (Beside the driver, back only, as far as the legs need to
          // clear the dash.)
          if (!seat.driver) {
            expect(f.slide, lessThanOrEqualTo(0), reason: who);
          }
          expect(f.drop, inInclusiveRange(0, seat.maxDrop + 1e-9));
          expect(
            f.recline,
            inInclusiveRange(seat.recline, seat.maxRecline + 1e-9),
          );
          if (f.recline > seat.recline) {
            expect(f.drop, closeTo(seat.maxDrop, 1e-9), reason: who);
          }
          if (f.drop > 0 || f.recline > seat.recline) moved++;
          expect(f.roof, c.headroomY);
          if (!f.fits) {
            // Turned down, in words.
            turned++;
            expect(f.why, isNotNull, reason: who);
            if (!f.headroom) {
              expect(f.drop, closeTo(seat.maxDrop, 1e-9), reason: who);
              expect(f.recline, closeTo(seat.maxRecline, 1e-9), reason: who);
              expect(f.why, contains('roof'));
            }
            continue;
          }
          fits++;
          expect(f.why, isNull);
          expect(f.headTop + headClearance, lessThan(c.headroomY + 1e-6));
          // The sit pose's own joints (car space, at the ride height).
          final pose = seatedPose(spec, m, seat, fit: f);
          final j = pose.joints;
          Vector3 at(String n) => j[n]! - Vector3(0, m.lift, 0);
          expect(at('hips').y, closeTo(f.hip.y, 1e-6), reason: who);
          expect(at('hips').x, closeTo(f.hip.x, 1e-6), reason: who);
          expect(at('headTop').y, closeTo(f.headTop, 0.012), reason: who);
          expect(f.lean, inInclusiveRange(0, f.recline + 1e-9), reason: who);
          if (!seat.driver) expect(f.lean, f.recline, reason: who);
          expect(
            at('headTop').y,
            lessThan(c.headroomY - headClearance + 0.012),
            reason: who,
          );
          // The back leans back, the head is behind the hips.
          expect(at('neck').x, lessThan(at('hips').x), reason: who);
          for (final e in j.entries) {
            final v = e.value - Vector3(0, m.lift, 0);
            expect(
              v.z.abs(),
              lessThan(c.doorHalfWidth),
              reason: '$who ${e.key}',
            );
            expect(v.y, greaterThan(c.floorY - 0.001), reason: '$who ${e.key}');
            if (e.key != 'headTop') {
              expect(v.y, lessThan(c.headroomY), reason: '$who ${e.key}');
            }
          }
          for (final n in ['L', 'R']) {
            // The feet are ahead of the knees' roots, on the floor (a
            // driver too small for the pedals, who still fits now the feet
            // are not judged, may have them off it).
            expect(at('foot$n').x, greaterThan(at('hips').x), reason: who);
            if (f.reaches) {
              expect(
                at('foot$n').y - c.floorY,
                closeTo(p.ankleY, 0.03),
                reason: who,
              );
            }
          }
          if (seat.driver) {
            // (The feet and the pedals are not judged: a driver who fits
            // holds the wheel; feet that reach are at the pedals.)
            expect(f.grips, isTrue);
            final (centre, axis, radius) = steeringRim(m.interior.wheel, c);
            for (final n in ['L', 'R']) {
              // The feet at the pedals, not through the bulkhead.
              expect(at('toe$n').x, lessThan(c.pedalMax.x + 0.03), reason: who);
              if (f.reaches) {
                expect(
                  at('foot$n').x,
                  greaterThan(c.pedalMax.x - 0.3 - p.foot),
                  reason: who,
                );
              }
              // The palms on the rim.
              final d = at('palm$n') - centre;
              final off = d.dot(axis);
              final ring = (d - axis * off).length;
              expect(ring, closeTo(radius, 0.035), reason: '$who palm$n');
              expect(off.abs(), lessThan(0.05), reason: '$who palm$n');
            }
            // One hand each side of the wheel.
            expect(
              (at('palmL').z - centre.z) * (at('palmR').z - centre.z),
              lessThan(0),
            );
          }
        }
      }
    }
    // ignore: avoid_print
    print('$fits fits, $turned turned down, $moved with the seat down or back');
    expect(fits, greaterThan(turned * 4));
    expect(moved, greaterThan(20));
  });

  test('the tallest person each seat takes is recorded', () {
    for (final m in _cars()) {
      final c = m.mounts.cabin;
      for (final seat in m.seats) {
        final stock = _stock(m, seat);
        final where = '${m.body.id} ${m.interior.seats.name} ${seat.id}';
        expect(seat.tallest, tallestFor(c, m.interior, stock), reason: where);
        final at = fitSeat(c, m.interior, stock, Sitter.ofHeight(seat.tallest));
        expect(at.fits, isTrue, reason: where);
        if (seat.tallest < 2.4) {
          final over = fitSeat(
            c,
            m.interior,
            stock,
            Sitter.ofHeight(seat.tallest + 0.01),
          );
          expect(over.fits, isFalse, reason: where);
          if (!over.headroom) {
            // The seat was down and back as far as it goes for them.
            expect(over.drop, closeTo(seat.maxDrop, 1e-9), reason: where);
            expect(over.recline, closeTo(seat.maxRecline, 1e-9), reason: where);
          }
        }
        if (seat.driver) {
          expect(
            seat.shortest,
            shortestFor(c, m.interior, stock),
            reason: where,
          );
          final short = fitSeat(
            c,
            m.interior,
            stock,
            Sitter.ofHeight(seat.shortest),
          );
          // (The hands on the wheel, the knees clear: the feet and the
          // pedals are not judged.)
          expect(short.grips && short.knees, isTrue, reason: where);
        }
      }
    }
  });

  test('a seat that goes down and back takes taller people', () {
    // (Racing buckets are fixed shells: they sit lower instead.)
    final m = _build('hotHatch');
    final c = m.mounts.cabin;
    final seat = _stock(m, m.driverSeat);
    expect(seat.maxDrop, greaterThan(0.02));
    expect(seat.maxRecline, greaterThan(seat.recline + 0.1));
    double? first(bool Function(SeatFit) what) {
      for (var cm = 150; cm <= 240; cm++) {
        if (what(fitSeat(c, m.interior, seat, Sitter.ofHeight(cm / 100)))) {
          return cm / 100;
        }
      }
      return null;
    }

    final drops = first((f) => f.drop > 0)!;
    final reclines = first((f) => f.recline > seat.recline)!;
    expect(drops, lessThan(reclines));
    expect(reclines, lessThan(m.driverSeat.tallest));
    expect(m.driverSeat.tallest, greaterThan(drops + 0.1));
  });

  test('the car is never made bigger for a tall person', () {
    final tall = keiDesign
        .copyWith(
          proportions: const Proportions(
            height: Proportions.max,
            legs: Proportions.max,
          ),
        )
        .toSpec();
    for (final b in carBodies) {
      final m = _build(b.id);
      final before = (m.size.clone(), [...m.bounds], m.mounts.cabin.headroomY);
      final pose = seatedPose(tall, m, m.driverSeat);
      expect(m.size, before.$1);
      expect(m.bounds, before.$2);
      expect(m.mounts.cabin.headroomY, before.$3);
      expect(m.size, Vector3(b.length, b.height, b.width));
      if (!pose.fit.fits) {
        // Too tall for it: said so, and over the seat's recorded limit.
        expect(pose.fit.why, isNotNull);
      }
    }
  });

  test('who drives the Hot Hatch', () {
    final m = _build('hotHatch');
    final c = m.mounts.cabin;
    final drives = <String>[], not = <String>[];
    for (final (name, spec) in _sample()) {
      final f = fitSeat(
        c,
        m.interior,
        _stock(m, m.driverSeat),
        Sitter.of(spec),
      );
      (f.fits ? drives : not).add(name);
      // Everyone rides in front beside the driver.
      final beside = m.seats.firstWhere((s) => s.row == 0 && !s.driver);
      expect(
        fitSeat(c, m.interior, _stock(m, beside), Sitter.of(spec)).fits,
        isTrue,
        reason: name,
      );
    }
    // ignore: avoid_print
    print('drive: $drives; cannot: $not');
    // Up to the middle sizes and the tallest child do; the two tallest
    // grown-ups' knees meet the wheel wherever their hands still reach
    // it. (The feet and the pedals are not judged: a small child whose
    // hands hold the wheel drives.)
    expect(drives, containsAll(['Juno x1.0', 'Kei x1.0', 'Bo x1.15']));
    expect(drives.length, greaterThanOrEqualTo(5));
    for (final name in ['Juno x1.15', 'Kei x1.15']) {
      final spec = _sample().firstWhere((e) => e.$1 == name).$2;
      final f = fitSeat(
        c,
        m.interior,
        _stock(m, m.driverSeat),
        Sitter.of(spec),
      );
      expect(f.knees, isFalse, reason: name);
      expect(f.why, contains('knees'), reason: name);
    }
    expect(m.driverSeat.tallest, greaterThan(2.1));
  });

  test('a middling person drives every body', () {
    // (A racing bucket is a fixed shell: in the lowest coupe it takes
    // people up to about 1.7 m; the seats that adjust take 1.75 m
    // everywhere.)
    for (final m in _cars()) {
      final fixed = m.interior.seats == Seats.racing;
      final f = fitSeat(
        m.mounts.cabin,
        m.interior,
        _stock(m, m.driverSeat),
        fixed ? Sitter.ofHeight(1.68) : Sitter.of(keiDesign.toSpec()),
      );
      // (Except the Retro Coupe: its wheel sits low over the seat, and a
      // middling grown-up's knees meet it however far back the seat goes.)
      if (m.body.id == 'retroCoupe' && !fixed) {
        expect(f.knees, isFalse, reason: m.interior.seats.name);
        continue;
      }
      expect(
        f.fits,
        isTrue,
        reason: '${m.body.id} ${m.interior.seats.name}: ${f.why}',
      );
    }
  });

  test('left-hand drive seats the driver mirrored', () {
    final spec = keiDesign.toSpec();
    final r = _build('hotHatch');
    final l = _build('hotHatch', {'drive': 'lhd'});
    final a = seatedPose(spec, r, r.driverSeat);
    final b = seatedPose(spec, l, l.driverSeat);
    expect(b.fit.slide, closeTo(a.fit.slide, 1e-9));
    expect(b.joints['hips']!.z, closeTo(-a.joints['hips']!.z, 1e-9));
    expect(b.joints['headTop']!.y, closeTo(a.joints['headTop']!.y, 1e-9));
    // (The pedals keep their order: the right foot stays the right foot.)
    expect(b.joints['footR']!.z, greaterThan(b.joints['footL']!.z));
    expect(a.joints['footR']!.z, greaterThan(a.joints['footL']!.z));
    expect(b.joints['palmR']!.z, greaterThan(b.joints['palmL']!.z));
  });

  test('sitting someone sets the seat and puts them in the car', () async {
    final car = await buildCar(CarKit.start);
    // (Middle height in a top hat: the seat goes down for it. The
    // tallest grown-ups' knees meet this wheel.)
    final spec = keiDesign
        .copyWith(
          hair: 'buzzCut',
          accessories: {...keiDesign.accessories, PartSlot.head: 'hat_top'},
        )
        .toSpec();
    final who = await instantiateFacet(
      FacetModel.holding(spec, FacetLook.ps1, left: true, right: true),
    );
    final seat = car.model.driverSeat;
    final parts = car.root.byName();
    final cushion = parts[seat.cushion]!, back = parts[seat.back]!;
    final home = cushion.position.clone(), homeBack = back.position.clone();
    final pose = seatCharacter(who, car, seat);
    expect(pose.fit.fits, isTrue, reason: pose.fit.why);
    expect(pose.fit.drop, greaterThan(0));
    expect(car.root.children, contains(who.root));
    expect(cushion.position.y, closeTo(home.y - pose.fit.drop, 1e-9));
    expect(cushion.position.x, closeTo(home.x + pose.fit.slide, 1e-9));
    expect(back.position.x, closeTo(homeBack.x + pose.fit.slide, 1e-9));
    expect(who.root.position.x, closeTo(pose.fit.hip.x, 1e-9));
    expect(who.root.position.z, closeTo(seat.hip.z, 1e-9));
    // The joints are where the pose says (the character's own space
    // turned to face the car's front).
    final world = <Node, Vector3>{};
    car.root.visit(Matrix4.identity(), (n, m) => world[n] = m.getTranslation());
    for (final (name, slack) in [
      ('hips', 1e-4),
      ('footR', 2e-3),
      ('handL', 2e-3),
      ('head', 2e-3),
    ]) {
      expect(
        (world[who.joints[name]!]! - pose.joints[name]!).length,
        lessThan(slack),
        reason: name,
      );
    }
    // Someone small after them: the seat comes back up.
    final small = await instantiateFacet(
      FacetModel.holding(junoDesign.toSpec(), FacetLook.ps1),
    );
    car.root.children.remove(who.root);
    final p2 = seatCharacter(small, car, seat);
    expect(p2.fit.drop, 0);
    expect(cushion.position.y, closeTo(home.y, 1e-9));
    who.dispose();
    small.dispose();
    car.dispose();
  });
}
