// Flush check for the interior (package:engine3d/flush_check.dart):
// interiors that between them use every option, on the Hot Hatch (shut
// and all open, both drives for the first) and on each grey box
// (repaired to what its cabin takes). Each car is judged whole (the
// cabin through its glass and its open doors), then cut away (the roof
// and the glass off) from above, and close round the seats; no two
// triangles may lie flat on each other. A driver is sat in two of them.
// INTERIOR_FLUSH_OUT=<file> writes the numbers there too.
import 'dart:io';

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

/// Wrong pixels per 10000, at most.
const _limit = 15;

/// Interiors that between them use every option of every interior slot.
const interiors = <String, Map<String, String>>{
  'stock': {},
  'keiStock': {
    'seats': 'bench',
    'seatCover': 'velour',
    'shifter': 'column',
    // (How worn it is: the door cards laid over and the broken back.)
    'interiorWear': 'used',
  },
  'race': {
    'seats': 'racing',
    'rollCage': 'full',
    'harness': 'fourPoint',
    'steering': 'deepDish',
    'shifter': 'short',
    'dash': 'gaugePod',
    'mats': 'chequer',
    'rearCabin': 'cargoFloor',
    'seatCover': 'sportCloth',
    'seatSides': 'cloth',
    'ornament': 'helmet',
  },
  'retro': {
    'seats': 'splitBench',
    'seatCover': 'corduroy',
    'seatSides': 'suede',
    'steering': 'thinRetro',
    'shifter': 'column',
    'shiftKnob': 'tall',
    'interiorWear': 'worn',
    'ornament': 'figure',
    'curtains': 'tied',
  },
  'vip': {
    'seats': 'captain',
    'seatCover': 'quilted',
    'steering': 'threeSpoke',
    'shiftKnob': 'clear',
    'dash': 'screen',
    'mats': 'chequer',
    'seatSides': 'leather',
    'interiorWear': 'wrecked',
    'ornament': 'charm',
    'curtains': 'drawn',
  },
  'cargo': {
    'seatCover': 'check',
    'steering': 'smallRace',
    'rollCage': 'half',
    'rearCabin': 'foldFlat',
    'shiftKnob': 'tall',
    'ornament': 'airHorns',
  },
};

/// The slots that only paint the cabin page (seat covers and sides).
const _paintOnly = {'seatCover', 'seatSides'};

/// What comes off for the cut-away.
const _top = ['roof', 'headliner', 'glass', 'visor', 'louvre'];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the interiors between them use every option', () {
    for (final s in CarKit.interiorSlots) {
      // (The covers only paint: the next test shows they leave every
      // triangle where it was.)
      if (_paintOnly.contains(s.id)) continue;
      for (final o in s.options) {
        expect(
          interiors.values.any((k) => (k[s.id] ?? s.options.first.id) == o.id),
          isTrue,
          reason: '${s.id}.${o.id}',
        );
      }
    }
  });

  test('seat covers and sides leave every triangle as it was', () {
    List<double> shape(CarModel m) => [
      for (final p in m.pieces) ...[...p.mesh.positions, ...p.position.storage],
    ];
    for (final b in carBodies) {
      for (final e in interiors.entries) {
        final d = CarKit.repair(CarDesign(parts: {'body': b.id, ...e.value}));
        final base = shape(buildCarModel(d));
        for (final id in _paintOnly) {
          for (final o in CarKit.slot(id)!.options) {
            expect(
              shape(buildCarModel(d.withPart(id, o.id))),
              base,
              reason: '${b.id} ${e.key} $id.${o.id}',
            );
          }
        }
      }
    }
  });

  test('every interior draws in order', () async {
    final out = StringBuffer();
    final bad = <String>[];
    final seen = <CarDesign>{};
    for (final b in carBodies) {
      for (final e in interiors.entries) {
        for (final drive in Drive.values) {
          if (drive == Drive.lhd && (b.id != 'hotHatch' || e.key != 'race')) {
            continue;
          }
          final d = CarKit.repair(
            CarDesign(parts: {'body': b.id, 'drive': drive.name, ...e.value}),
          );
          if (!seen.add(d)) continue;
          final car = await buildCar(d);
          final scene = Scene(sky: 0xFF000000)..root.add(car.root);
          final parts = car.root.byName();
          for (final pose in [
            CarPose.shut,
            if (car.model.movers.isNotEmpty) CarPose.allOpen,
          ]) {
            car.pose = pose;
            final name =
                '${b.id}.${e.key}.${drive.name}.'
                '${pose == CarPose.shut ? 'shut' : 'open'}';
            final whole = flushCheck(name, scene, subject: car.root);
            final cop = coplanarLayers(car.root).values
                .fold(0.0, (a, b) => a + b);
            // Cut away: the roof and the glass off, from above, and
            // close round the driver's seat.
            final results = <FlushResult>[];
            if (pose == CarPose.shut) {
              // (A grey box is one solid block round its cabin: the
              // whole block comes off with its glass.)
              final box = modelledBodies[b.id] == null;
              final off = [
                for (final p in parts.entries)
                  if ((p.key == 'body' && box || _top.any(p.key.startsWith)) &&
                      p.value.visible)
                    p.value,
              ];
              for (final n in off) {
                n.visible = false;
              }
              results.add(
                flushCheck(
                  '$name.cut',
                  scene,
                  subject: car.root,
                  views: flushViews(pitches: const [-0.9, -0.5], turns: 8),
                ),
              );
              final seat =
                  parts[car.model.driverSeat.cushion] ??
                  parts.entries
                      .firstWhere((p) => p.key.startsWith('seat.'))
                      .value;
              results.add(
                flushCheck(
                  '$name.seat',
                  scene,
                  subject: seat,
                  views: flushViews(pitches: const [-0.7, -0.35], turns: 8),
                ),
              );
              for (final n in off) {
                n.visible = true;
              }
            }
            out.writeln(
              '$name\t${whole.per10k.toStringAsFixed(1)}\t'
              '${[for (final r in results) r.per10k.toStringAsFixed(1)].join('\t')}\t'
              '${(cop * 1e4).toStringAsFixed(2)}',
            );
            if (whole.per10k > _limit) bad.add('$whole');
            for (final r in results) {
              if (r.per10k > _limit) bad.add('$r');
            }
            if (cop > 0) bad.add('$name: coplanar ${cop * 1e4} cm²');
          }
          car.dispose();
        }
      }
    }
    final path = Platform.environment['INTERIOR_FLUSH_OUT'];
    if (path != null) File(path).writeAsStringSync(out.toString());
    // ignore: avoid_print
    print(out);
    expect(bad, isEmpty, reason: bad.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 45)));

  test('a driver in the seat draws in order through the glass', () async {
    final out = StringBuffer();
    final bad = <String>[];
    for (final e in [interiors.entries.first, interiors.entries.elementAt(2)]) {
      final car = await buildCar(
        CarKit.repair(CarDesign(parts: {'body': 'hotHatch', ...e.value})),
      );
      final who = await instantiateFacet(
        FacetModel.holding(
          keiDesign.toSpec(),
          FacetLook.ps1,
          left: true,
          right: true,
        ),
      );
      seatCharacter(who, car, car.model.driverSeat);
      final scene = Scene(sky: 0xFF000000)..root.add(car.root);
      for (final pose in [CarPose.shut, CarPose.allOpen]) {
        car.pose = pose;
        final name =
            'hotHatch.${e.key}.driver.${pose == CarPose.shut ? 'shut' : 'open'}';
        final r = flushCheck(name, scene, subject: car.root);
        out.writeln('$name\t${r.per10k.toStringAsFixed(1)}');
        if (r.per10k > _limit) bad.add('$r');
      }
      who.dispose();
      car.dispose();
    }
    // ignore: avoid_print
    print(out);
    expect(bad, isEmpty, reason: bad.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
