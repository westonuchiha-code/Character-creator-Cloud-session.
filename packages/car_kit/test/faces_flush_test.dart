// The whole fronts (master list 10m4) drawn by the Classic renderer:
// every front option alone on every body, as body_parts_flush_test
// checks every option (the whole car, then close round each piece the
// option adds or changes), and the fronts together. The lamps' lids
// are checked shut and open.
//   FACES_FLUSH_OUT=<file>   writes every row
//   FACES_FLUSH_ONLY=a,b     only these cases
//   FACES_FLUSH_BODIES=a,b   only these bodies
import 'dart:io';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

/// Wrong pixels per 10000, at most: the whole car, close round a piece.
const _limit = 15, _closeLimit = 22;

/// The fronts, each alone on the stock car, and sets of them.
const _cases = <String, Map<String, String>>{
  'roundPod': {'headlights': 'roundPod'},
  'roundEyes': {'headlights': 'roundEyes'},
  'frogEye': {'headlights': 'frogEye'},
  'popUp': {'headlights': 'popUp'},
  'cutIn': {'headlights': 'cutIn'},
  'boxFour': {'headlights': 'boxFour'},
  'slim': {'headlights': 'slim'},
  'chromeBar': {'grille': 'chromeBar'},
  'overrider': {'bumperF': 'overrider'},
  'wideMouth': {'bumperF': 'wideMouth'},
  'retroFace': {
    'headlights': 'roundEyes',
    'grille': 'chromeBar',
    'bumperF': 'overrider',
  },
  'frogFace': {
    'headlights': 'frogEye',
    'grille': 'delete',
    'bumperF': 'overrider',
    'lightCovers': 'eyelids',
  },
  'boxFace': {
    'headlights': 'boxFour',
    'grille': 'chromeBar',
    'bumperF': 'chunky',
    'lightCovers': 'clear',
  },
  'boxLids': {'headlights': 'boxFour', 'lightCovers': 'eyelids'},
  'slimFace': {
    'headlights': 'slim',
    'grille': 'delete',
    'bumperF': 'wideMouth',
    'lightCovers': 'yellow',
  },
  'lidFace': {
    'headlights': 'popUp',
    'grille': 'delete',
    'bumperF': 'wideMouth',
    'fogLamps': 'roundYellow',
  },
  'cutFace': {
    'headlights': 'cutIn',
    'grille': 'mesh',
    'bumperF': 'aero',
    'lightCovers': 'eyelids',
  },
};

String _key(CarPiece p) =>
    '${p.mesh.positions.length}:${p.mesh.indices.length}:'
    '${p.mesh.positions.fold(0.0, (a, b) => a + b).toStringAsFixed(4)}';

const _lit = CarLights(beam: Beam.low, fogs: true);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final only = Platform.environment['FACES_FLUSH_ONLY']?.split(',');
  final bodies = Platform.environment['FACES_FLUSH_BODIES']?.split(',');
  final out = StringBuffer();
  for (final b in carBodies) {
    if (bodies != null && !bodies.contains(b.id)) continue;
    test('${b.id}: every front draws in order', () async {
      final bad = <String>[];
      final stock = buildCarModel(
        CarKit.repair(CarDesign(parts: {'body': b.id})),
      );
      final stockKeys = {for (final p in stock.pieces) p.name: _key(p)};
      for (final e in _cases.entries) {
        if (only != null && !only.contains(e.key)) continue;
        final d = CarKit.repair(CarDesign(parts: {'body': b.id, ...e.value}));
        for (final want in e.value.entries) {
          expect(
            d.parts[want.key],
            want.value,
            reason: '${b.id} ${e.key}: kept by the repair',
          );
        }
        final car = await buildCar(d);
        final scene = Scene(sky: 0xFF000000)..root.add(car.root);
        final nodes = car.root.byName();
        final fresh = [
          for (final p in car.model.pieces)
            if (p.name != 'body' && stockKeys[p.name] != _key(p)) p.name,
        ];
        final lids = car.model.movers.any((m) => m.id == 'lamps');
        for (final (pose, lights) in [
          (CarPose.shut, CarLights.off),
          (CarPose.shut, _lit),
          if (lids) (const CarPose({'lamps': 1}), CarLights.off),
          if (lids) (const CarPose({'lamps': 1}), _lit),
        ]) {
          car.pose = pose;
          car.lights = lights;
          final name =
              '${b.id}.${e.key}.${pose == CarPose.shut ? 'shut' : 'open'}'
              '${lights == CarLights.off ? '' : '.lit'}';
          final rows = <String>[];
          final whole = flushCheck(
            name,
            scene,
            subject: car.root,
            views: flushViews(pitches: const [-0.45, 0.15], turns: 8),
          );
          rows.add(whole.per10k.toStringAsFixed(1));
          if (whole.per10k > _limit) bad.add('$whole');
          for (final part in fresh) {
            final n = nodes[part];
            if (n == null || !n.visible) continue;
            final pairs = <String, int>{};
            // (Wrong pixels between two of the stock body's own pieces
            // are the body's: printed, and judged by the bodies' tests.)
            var all = 0, mine = 0;
            final r = flushCheck(
              '$name.$part',
              scene,
              subject: n,
              views: flushViews(pitches: const [-0.25, 0.1], turns: 8),
              blame: (shown, nearest) {
                final k = '${shown.node.name} over ${nearest.node.name}';
                pairs[k] = (pairs[k] ?? 0) + 1;
                all++;
                if (fresh.contains(shown.node.name) ||
                    fresh.contains(nearest.node.name)) {
                  mine++;
                }
              },
            );
            if (r.per10k > _closeLimit) {
              final top = pairs.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value));
              out.writeln('  $name.$part: ${top.take(5).join(', ')}');
              final dir = Platform.environment['FACES_FLUSH_PICS'];
              if (dir != null) {
                // The worst view, as the engine draws it.
                final rec = ui.PictureRecorder();
                final canvas = ui.Canvas(rec);
                flushCheck(
                  name,
                  scene,
                  subject: n,
                  size: 512,
                  views: [
                    flushViews(
                      pitches: const [-0.25, 0.1],
                      turns: 8,
                    )[r.worstView],
                  ],
                  canvasFor: (_) => canvas,
                );
                final image = await rec.endRecording().toImage(512, 512);
                final png = await image.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                File('$dir/$name.$part.png')
                    .writeAsBytesSync(png!.buffer.asUint8List());
              }
            }
            rows.add('$part ${r.per10k.toStringAsFixed(1)}');
            final own = all == 0 ? r.per10k : r.per10k * mine / all;
            if (own > _closeLimit) {
              bad.add('$r');
            } else if (r.per10k > _closeLimit) {
              out.writeln(
                '  $name.$part: ${own.toStringAsFixed(1)}/10k in the '
                'front\'s own parts, the rest the body\'s',
              );
            }
          }
          final cop = coplanarLayers(car.root).values
              .fold(0.0, (a, b) => a + b);
          if (cop > 0) bad.add('$name: coplanar ${cop * 1e4} cm²');
          out.writeln(
            '$name\t${rows.join('\t')}\t${(cop * 1e4).toStringAsFixed(2)}',
          );
        }
        car.dispose();
      }
      expect(bad, isEmpty, reason: bad.join('\n'));
    }, timeout: const Timeout(Duration(minutes: 60)));
  }
  tearDownAll(() {
    final path = Platform.environment['FACES_FLUSH_OUT'];
    if (path != null) File(path).writeAsStringSync(out.toString());
    // ignore: avoid_print
    print(out);
  });
}
