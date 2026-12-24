// Flush check for the taxi and patrol parts (package:engine3d/
// flush_check.dart): a taxi with each sign and the fare meter, a patrol
// car with each light bar and the push bar (rally pods on it), a car
// with the single beacon, a car with the meter alone, on every body, shut and open, with every one
// of their lamps unlit and lit. Each car is judged whole, close round
// what stands on its roof and round its push bar, and cut away (the roof
// and the glass off) round its fare meter; no two triangles may lie flat
// on each other. These cars are kits of their own: the car with as much
// on it as fits (test/export_designs.dart) keeps its roof rack, which a
// sign replaces. SERVICE_FLUSH_OUT=<file> writes the numbers there too.
import 'dart:io';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

/// Wrong pixels per 10000, at most.
const _limit = 15;

/// The parts of the top taken off for a look into the cabin.
const _top = [
  'roof',
  'headliner',
  'glass',
  'visor',
  'louvre',
  'light.sign',
  'light.beacon',
];

/// The service cars: their look and the parts over it.
final _cars = <String, (CarColorway, Map<String, String>)>{
  'lantern': (
    taxiLooks[0],
    {'roofSign': 'taxiLantern', 'fareMeter': 'dash', 'dash': 'screen'},
  ),
  'globe': (
    taxiLooks[1],
    {'roofSign': 'taxiGlobe', 'fareMeter': 'dash', 'dash': 'gaugePod'},
  ),
  'bar': (
    patrolLooks[0],
    {
      'roofSign': 'patrolBar',
      'bumperF': 'pushBar',
      'fogLamps': 'rallyPods',
      'towHook': 'steel',
    },
  ),
  'vee': (
    patrolLooks[1],
    {'roofSign': 'patrolVee', 'bumperF': 'pushBar', 'fogLamps': 'square'},
  ),
  'beacon': (
    const CarColorway('', {}),
    {'roofSign': 'beacon', 'doorCrest': 'crestLeaf'},
  ),
  // (No sign: a cab off duty keeps its meter.)
  'meter': (const CarColorway('', {}), {'fareMeter': 'dash'}),
};

const _lit = CarLights(
  beam: Beam.low,
  sign: true,
  meter: true,
  beacon: true,
  fogs: true,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the cars between them use every taxi and patrol part', () {
    for (final s in CarKit.serviceSlots) {
      for (final o in s.options) {
        expect(
          _cars.values.any(
            (c) =>
                (c.$2[s.id] ?? c.$1.parts[s.id] ?? s.options.first.id) == o.id,
          ),
          isTrue,
          reason: '${s.id}.${o.id}',
        );
      }
    }
    expect(
      _cars.values.any((c) => c.$2['bumperF'] == FrontBumper.pushBar.name),
      isTrue,
    );
  });

  test('every taxi and patrol car draws in order', () async {
    final out = StringBuffer();
    final bad = <String>[];
    for (final preset in CarKit.presets) {
      for (final e in _cars.entries) {
        final (look, over) = e.value;
        final base = look.applyTo(preset);
        final d = CarKit.repair(base.copyWith(parts: {...base.parts, ...over}));
        // (What a body cannot take, it says: a fog lamp's seat, a dash
        // part; the service parts themselves go on every body.)
        for (final id in [RoofSign.slot, FareMeter.slot, FrontBumper.slot]) {
          if (over[id] != null) {
            expect(d.parts[id], over[id], reason: '${preset.body} $id');
          }
        }
        final car = await buildCar(d);
        final scene = Scene(sky: 0xFF000000)..root.add(car.root);
        final parts = car.root.byName();
        for (final (pose, lights) in [
          (CarPose.shut, CarLights.off),
          (CarPose.shut, _lit),
          if (car.model.movers.isNotEmpty) (CarPose.allOpen, CarLights.off),
        ]) {
          car.pose = pose;
          car.lights = lights;
          final name =
              '${preset.body}.${e.key}.'
              '${pose == CarPose.shut ? 'shut' : 'open'}'
              '${lights == CarLights.off ? '' : '.lit'}';
          final results = [flushCheck(name, scene, subject: car.root)];
          if (pose == CarPose.shut) {
            // Close round what stands on the roof and round the push bar.
            for (final part in ['roof.sign', 'pushbar']) {
              if (parts[part] case final n?) {
                results.add(
                  flushCheck(
                    '$name.$part',
                    scene,
                    subject: n,
                    views: flushViews(pitches: const [-0.35, 0.05], turns: 8),
                  ),
                );
              }
            }
            // Cut away, close round the fare meter (lit: its lit look).
            final meter = [
              for (final p in parts.entries)
                if (p.key.startsWith('light.meter') && p.value.visible) p.value,
            ];
            if (meter.isNotEmpty) {
              final off = [
                for (final p in parts.entries)
                  if (_top.any(p.key.startsWith) && p.value.visible) p.value,
              ];
              for (final n in off) {
                n.visible = false;
              }
              results.add(
                flushCheck(
                  '$name.meter',
                  scene,
                  subject: meter.first,
                  views: flushViews(pitches: const [-0.7, -0.3], turns: 8),
                ),
              );
              for (final n in off) {
                n.visible = true;
              }
            }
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
    final path = Platform.environment['SERVICE_FLUSH_OUT'];
    if (path != null) File(path).writeAsStringSync(out.toString());
    // ignore: avoid_print
    print(out);
    expect(bad, isEmpty, reason: bad.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 30)));
}
