// Flush check for the front and rear kits (package:engine3d/
// flush_check.dart): kits that between them use every option, on the Hot
// Hatch (shut and open, both drives for the first) and on each grey box
// (repaired to what it takes). Each car is judged whole and close round
// its nose and its tail; no two triangles may lie flat on each other.
// FLUSH_OUT=<file> writes the numbers there too.
import 'dart:io';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

/// Wrong pixels per 10000, at most.
const _limit = 15;

/// Kits that between them use every option of every kit slot.
const kits = <String, Map<String, String>>{
  'stock': {},
  'street': {
    'bumperF': 'lip',
    'grille': 'slats',
    'headlights': 'square',
    'lightCovers': 'clear',
    'fogLamps': 'square',
    'taillights': 'smoked',
    'bumperR': 'diffuser',
    'exhaust': 'twin',
  },
  'aero': {
    'bumperF': 'aero',
    'grille': 'intercooler',
    'towHook': 'strap',
    'headlights': 'roundTwin',
    'lightCovers': 'yellow',
    'taillights': 'clear',
    'bumperR': 'diffuser',
    'exhaust': 'oval',
  },
  'rally': {
    'bumperF': 'rally',
    'grille': 'mesh',
    'towHook': 'strap',
    'headlights': 'roundTwin',
    'fogLamps': 'rallyPods',
    'taillights': 'round',
    'exhaust': 'singleRound',
  },
  'rallyFogs': {
    'bumperF': 'rally',
    'grille': 'delete',
    'headlights': 'slant',
    'fogLamps': 'roundYellow',
    'taillights': 'ledBar',
    'exhaust': 'sideExit',
  },
  'retro': {
    'bumperF': 'steelBar',
    'grille': 'chromeRetro',
    'headlights': 'roundSingle',
    'lightCovers': 'eyelids',
    'fogLamps': 'roundYellow',
    'taillights': 'round',
    'bumperR': 'step',
    'exhaust': 'singleRound',
  },
  'offroad': {
    'bumperF': 'bullBar',
    'grille': 'mesh',
    'towHook': 'steel',
    'headlights': 'square',
    'fogLamps': 'rallyPods',
    'taillights': 'ledBar',
    'bumperR': 'towHitch',
    'exhaust': 'highExit',
    'ride': 'lifted',
  },
  'winch': {
    'bumperF': 'winch',
    'grille': 'slats',
    'headlights': 'roundSingle',
    'lightCovers': 'yellow',
    'fogLamps': 'square',
    'bumperR': 'step',
    'exhaust': 'highExit',
  },
  'low': {
    'bumperF': 'aero',
    'towHook': 'steel',
    'lightCovers': 'eyelids',
    'bumperR': 'towHitch',
    'exhaust': 'sideExit',
    'ride': 'slammed',
  },
};

/// The bumper at one [end] of a car (the kit's, or the body's own).
Node? _bumper(Map<String, Node> parts, String end) {
  for (final name in [
    'bumper.$end.${end == 'front' ? 'nose' : 'tail'}',
    'bumper.$end.bar',
    'bumper.$end',
  ]) {
    if (parts[name] != null) return parts[name];
  }
  return null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the kits between them use every option', () {
    for (final s in CarKit.kitSlots) {
      for (final o in s.options) {
        expect(
          kits.values.any((k) => (k[s.id] ?? s.options.first.id) == o.id),
          isTrue,
          reason: '${s.id}.${o.id}',
        );
      }
    }
  });

  test('every kit draws in order', () async {
    final out = StringBuffer();
    final bad = <String>[];
    final seen = <CarDesign>{};
    for (final b in carBodies) {
      for (final e in kits.entries) {
        for (final drive in Drive.values) {
          // (Left-hand drive: the kit is the same; one kit is enough.)
          if (drive == Drive.lhd && (b.id != 'hotHatch' || e.key != 'street')) {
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
            final results = [
              flushCheck(name, scene, subject: car.root),
              // Close round the nose and the tail (shut: the kit does not
              // move).
              if (pose == CarPose.shut)
                for (final part in [
                  _bumper(parts, 'front'),
                  _bumper(parts, 'rear'),
                ])
                  if (part != null)
                    flushCheck(
                      '$name.${part.name}',
                      scene,
                      subject: part,
                      views: flushViews(pitches: const [-0.25, 0.1], turns: 8),
                    ),
            ];
            final cop = coplanarLayers(car.root).values
                .fold(0.0, (a, b) => a + b);
            out.writeln(
              '$name\t'
              '${[for (final r in results) r.per10k.toStringAsFixed(1)].join('\t')}\t'
              '${(cop * 1e4).toStringAsFixed(2)}',
            );
            for (final r in results) {
              if (r.per10k > _limit) bad.add('$r');
            }
            if (cop > 0) bad.add('$name: coplanar ${cop * 1e4} cm²');
          }
          car.dispose();
        }
      }
    }
    final path = Platform.environment['FLUSH_OUT'];
    if (path != null) File(path).writeAsStringSync(out.toString());
    // ignore: avoid_print
    print(out);
    expect(bad, isEmpty, reason: bad.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 30)));
}
