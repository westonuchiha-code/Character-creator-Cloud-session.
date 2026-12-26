// Flush check for the front and rear kits (package:engine3d/
// flush_check.dart): kits that between them use every option, on the Hot
// Hatch (shut and open, both drives for the first) and on each grey box
// (repaired to what it takes). Each car is judged whole and close round
// its nose and its tail; no two triangles may lie flat on each other.
// The sides and aero the same way: combos that between them use every
// aero option, on every body, shut and open; on the Hot Hatch close
// round each add-on too (a grey box is a few big faces: judged whole).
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
    'engine': 'turboThree',
    'intercooler': 'front',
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
  // (A patrol car's push bar, the pods on its top rail.)
  'patrol': {
    'exhaust': 'quad',
    'bumperF': 'pushBar',
    'towHook': 'steel',
    'headlights': 'square',
    'fogLamps': 'rallyPods',
    'taillights': 'smoked',
  },
  // (A mobile shop's front: the ribbed panel, the pods, the chunky
  // bumper; test/japan_flush_test.dart has it with the rest.)
  'shop': {
    'exhaust': 'sidePipes',
    'bumperF': 'chunky',
    'grille': 'ribbed',
    'headlights': 'roundPod',
    'towHook': 'strap',
    'taillights': 'round',
  },
  'low': {
    'bumperF': 'aero',
    'towHook': 'steel',
    'lightCovers': 'eyelids',
    'bumperR': 'towHitch',
    'exhaust': 'sideExit',
    'ride': 'slammed',
  },
  // (The whole fronts; test/faces_flush_test.dart has each on every
  // body.)
  'eyes': {
    'exhaust': 'takeyari',
    'bumperF': 'overrider',
    'grille': 'chromeBar',
    'headlights': 'roundEyes',
  },
  'frog': {
    'bumperF': 'overrider',
    'grille': 'delete',
    'headlights': 'frogEye',
    'exhaust': 'takeyariTall',
  },
  'boxFour': {
    'exhaust': 'takeyariCross',
    'bumperF': 'chunky',
    'grille': 'chromeBar',
    'headlights': 'boxFour',
  },
  'slimFace': {
    'exhaust': 'takeyariRoof',
    'bumperF': 'wideMouth',
    'grille': 'delete',
    'headlights': 'slim',
  },
  'lids': {
    'bumperF': 'wideMouth',
    'grille': 'delete',
    'headlights': 'popUp',
    'exhaust': 'takeyariZigzag',
  },
  'cut': {
    'bumperF': 'aero',
    'grille': 'mesh',
    'headlights': 'cutIn',
    'exhaust': 'takeyariOrgan',
  },
  // (The car-mods group B kit parts, test/finish_b_test.dart.)
  'micro': {
    'bumperF': 'micro',
    'lightCovers': 'smoked',
    'fogLamps': 'squareYellow',
    'exhaust': 'centre',
  },
  'longTail': {'bumperR': 'longTail'},
  'single': {'exhaust': 'takeyariSingle'},
};

/// Sides and aero that between them use every option of every aero slot.
const aeros = <String, Map<String, String>>{
  'track': {
    'skirts': 'aero',
    'overfenders': 'riveted',
    'mirrors': 'aero',
    'bonnet': 'ventedRace',
    'wing': 'gtHigh',
    'aeroFinish': 'carbon',
    'ride': 'lowered',
  },
  'street': {
    'skirts': 'plain',
    'overfenders': 'bubble',
    'visors': 'smoke',
    'bonnet': 'scoop',
    'wing': 'roofLip',
    'louvres': 'slats',
    'roofRack': 'lightBar',
  },
  'offroad': {
    'skirts': 'rockSliders',
    'overfenders': 'offroad',
    'bonnet': 'pins',
    'roofRack': 'basket',
    'snorkel': 'snorkel',
    'aeroFinish': 'black',
    'ride': 'lifted',
  },
  'classic': {
    'skirts': 'stepBar',
    'mirrors': 'fender',
    'bonnet': 'twinVents',
    'wing': 'ducktail',
    'louvres': 'slats',
    'roofRack': 'rack',
  },
  'drift': {
    'skirts': 'aero',
    'overfenders': 'riveted',
    'mirrors': 'aero',
    'bonnet': 'twinVents',
    'wing': 'swanNeck',
    'roofRack': 'podRack',
    'aeroFinish': 'black',
    'ride': 'slammed',
    'tyre': 'stretched',
  },
  'cruiser': {
    'visors': 'smoke',
    'wing': 'gtLow',
    'roofRack': 'ladder',
    'snorkel': 'snorkel',
  },
  // (The show wings and the later flares: each also in
  // show_truck_flush_test.dart with what stands near it.)
  'plank': {'wing': 'itappane', 'overfenders': 'box'},
  'whale': {'wing': 'whaleTail', 'overfenders': 'fatRear'},
  'upright': {'wing': 'tallUpright', 'overfenders': 'skirts'},
  'shark': {'wing': 'sharkFin'},
  'goal': {'wing': 'goalPost'},
  'flaps': {'wing': 'butterfly'},
  'stands': {'wing': 'stands', 'mirrors': 'bus', 'louvres': 'mesh'},
  // (Group B: the riveted flares' other sizes, the bonnet bulge.)
  'rivetSlim': {'overfenders': 'rivetedSlim', 'bonnet': 'bulge'},
  'rivetWide': {'overfenders': 'rivetedWide'},
};

/// Wrong pixels per 10000 at most with only one add-on in the picture
/// (the rear flares' legs lie along the bumper's corners: 16 to 20).
const _closeLimit = 22;

/// The add-ons looked at close up (the first piece of each).
const _addOns = [
  'skirt',
  'flare.front',
  'flare.rear',
  'mirror',
  'bonnet.',
  'rearWing',
  'louvres',
  'roof.',
  'snorkel',
];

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
            final whole = flushCheck(name, scene, subject: car.root);
            // (The close views from behind a bumper stand inside the
            // cabin: its parts are put away for them. The interior has
            // its own check, interior_flush_test.dart.)
            final inside = [
              for (final p in car.model.pieces)
                if (p.cabin && parts[p.name]!.visible) parts[p.name]!,
            ];
            for (final n in inside) {
              n.visible = false;
            }
            final results = [
              whole,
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
            for (final n in inside) {
              n.visible = true;
            }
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

  test('the aero combos between them use every option', () {
    for (final s in CarKit.aeroSlots) {
      for (final o in s.options) {
        expect(
          aeros.values.any((k) => (k[s.id] ?? s.options.first.id) == o.id),
          isTrue,
          reason: '${s.id}.${o.id}',
        );
      }
    }
  });

  test('every aero combo draws in order', () async {
    final out = StringBuffer();
    final bad = <String>[];
    final seen = <CarDesign>{};
    for (final b in carBodies) {
      for (final e in aeros.entries) {
        for (final drive in Drive.values) {
          // (Left-hand drive: mirrors, visors and the snorkel change
          // sides; the Hot Hatch shows it.)
          if (drive == Drive.lhd &&
              (b.id != 'hotHatch' || !e.value.containsKey('snorkel'))) {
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
              // Close round each add-on.
              for (final start
                  in modelledBodies[b.id] != null ? _addOns : const <String>[])
                for (final part
                    in parts.entries
                        .where((p) => p.key.startsWith(start))
                        .take(1))
                  flushCheck(
                    '$name.${part.key}',
                    scene,
                    subject: part.value,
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
            for (final (i, r) in results.indexed) {
              if (r.per10k > (i == 0 ? _limit : _closeLimit)) bad.add('$r');
            }
            if (cop > 0) bad.add('$name: coplanar ${cop * 1e4} cm²');
          }
          car.dispose();
        }
      }
    }
    final path = Platform.environment['AERO_FLUSH_OUT'];
    if (path != null) File(path).writeAsStringSync(out.toString());
    // ignore: avoid_print
    print(out);
    expect(bad, isEmpty, reason: bad.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 45)));
}
