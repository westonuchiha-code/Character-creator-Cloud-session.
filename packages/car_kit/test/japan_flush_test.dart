// Flush check for the retro front and the shop box (package:engine3d/
// flush_check.dart): the ribbed panel, the round pods and the chunky
// bumper together in each of their looks, each of the three alone on a
// stock car, and with what else may stand at the nose (lamp covers, fog
// lamps, rally lamps, a tow hook, a snorkel, the steel bumpers) on
// every body, shut and open, unlit and lit; the box with its hatch shut
// and open, on every body with a bed. Each car is judged whole (every
// wrong pixel counts); close round its nose's parts and round its box,
// the wrong pixels these parts are in (the first number; the second is
// every wrong pixel of those views, the body's own among them); no two
// triangles may lie flat on each other.
// JAPAN_FLUSH_OUT=<file> writes the numbers there too.
import 'dart:io';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

/// Wrong pixels per 10000, at most.
const _limit = 15;

const _front = {
  'grille': 'ribbed',
  'headlights': 'roundPod',
  'bumperF': 'chunky',
};

/// The cars: a look (or none) and the parts over it.
final _cars = <String, (CarColorway?, Map<String, String>)>{
  for (final (i, look) in shopLooks.indexed) 'look$i': (look, const {}),
  'panel': (null, {'grille': 'ribbed'}),
  'pods': (null, {'headlights': 'roundPod'}),
  'chunky': (null, {'bumperF': 'chunky'}),
  'clear': (
    null,
    {..._front, 'lightCovers': 'clear', 'fogLamps': 'roundYellow'},
  ),
  'eyelids': (
    null,
    {
      ..._front,
      'lightCovers': 'eyelids',
      'fogLamps': 'square',
      'towHook': 'steel',
    },
  ),
  'yellow': (
    null,
    {
      ..._front,
      'lightCovers': 'yellow',
      'towHook': 'strap',
      'snorkel': 'snorkel',
      'exhaust': 'highExit',
    },
  ),
  // (Four rally lamps on a bar before the panel.)
  'rally': (null, {..._front, 'fogLamps': 'rallyPods'}),
  'rallyPanel': (null, {'grille': 'ribbed', 'fogLamps': 'rallyPods'}),
  // (The panel and the pods behind the other bumpers' steel.)
  'bull': (
    null,
    {'grille': 'ribbed', 'headlights': 'roundPod', 'bumperF': 'bullBar'},
  ),
  'push': (
    null,
    {'grille': 'ribbed', 'headlights': 'roundPod', 'bumperF': 'pushBar'},
  ),
  'winch': (
    null,
    {'grille': 'ribbed', 'headlights': 'roundPod', 'bumperF': 'winch'},
  ),
  'box': (
    null,
    {'backFit': 'shopBox', 'snorkel': 'snorkel', 'exhaust': 'highExit'},
  ),
};

const _lit = CarLights(beam: Beam.low, fogs: true);

/// The pieces of the retro front and the box (by how their names start).
const _own = [
  'grille',
  'pod.',
  'lamp.head',
  'light.head',
  'lens.head',
  'cover.head',
  'eyelid',
  'bumper.front',
  'back.box',
];

bool _isOwn(Node n) => _own.any(n.name.startsWith);

/// Cars known to draw out of order close round one part, and why: they
/// are measured and printed, not held to the limit there (whole, they
/// are).
const _known = {
  // With a snorkel, the Micro Van's shell, nose panel, engine bay and
  // snorkel order each other in a circle seen low from the front
  // corner; the renderer breaks the circle at whatever sorts first, and
  // with this front that is the ribbed panel's own layers (one view of
  // the sixteen). Without any one of those four, or on any other body,
  // it draws in order.
  'microVan.yellow': 'pod.right',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every car with the retro front or the box draws in order', () async {
    final out = StringBuffer();
    final bad = <String>[], known = <String>[];
    final only = Platform.environment['JAPAN_FLUSH_ONLY'];
    for (final preset in CarKit.presets) {
      for (final e in _cars.entries) {
        if (only != null && !only.split(',').contains(e.key)) continue;
        final (look, over) = e.value;
        final base = look?.applyTo(preset) ?? preset;
        final d = CarKit.repair(base.copyWith(parts: {...base.parts, ...over}));
        // (The three front parts go on every body.)
        for (final id in _front.keys) {
          final want = over[id] ?? look?.parts[id];
          if (want != null && _front[id] == want) {
            expect(d.parts[id], want, reason: '${preset.body} ${e.key} $id');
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
          final close = <String>[];
          // Close round the nose's parts and round the box.
          for (final part in [
            'grille.panel',
            'pod.right',
            'pod.left',
            'back.box.shell',
            'back.box.hatch',
          ]) {
            if (parts[part] case final n? when n.visible) {
              var own = 0;
              final r = flushCheck(
                '$name.$part',
                scene,
                subject: n,
                views: flushViews(pitches: const [-0.35, 0.05], turns: 8),
                blame: (shown, nearest) {
                  if (_isOwn(shown.node) || _isOwn(nearest.node)) own++;
                },
              );
              final mine = r.covered == 0 ? 0.0 : own * 1e4 / r.covered;
              close.add(
                '${mine.toStringAsFixed(1)}/${r.per10k.toStringAsFixed(1)}',
              );
              if (mine > _limit) {
                final why = '$name.$part: $mine/10k in its own parts';
                if (_known['${preset.body}.${e.key}'] == part) {
                  known.add(why);
                } else {
                  bad.add(why);
                }
              }
            }
          }
          final cop = coplanarLayers(car.root).values
              .fold(0.0, (a, b) => a + b);
          out.writeln(
            '$name\t'
            '${[for (final r in results) r.per10k.toStringAsFixed(1), ...close].join('\t')}\t'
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
    final path = Platform.environment['JAPAN_FLUSH_OUT'];
    if (path != null) File(path).writeAsStringSync(out.toString());
    // ignore: avoid_print
    print('$out\nknown:\n${known.join('\n')}');
    expect(bad, isEmpty, reason: bad.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 60)));
}
