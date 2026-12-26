// Flush check for the stickers on the glass (package:engine3d/
// flush_check.dart): the windscreen's banner, the back window's sticker
// and the side windows', each a face of its own just off its glass, on
// the Hot Hatch shut and open, both drives, alone and with what else
// stands at the glass (louvres, visors, a roof lip). Each car is judged
// whole and close round each sticker; no two triangles may lie flat on
// each other. (Liveries, panel stickers, plates' text, wear and dirt are
// paint: they add no faces.)
// FLUSH_OUT=<file> writes the numbers there too.
import 'dart:io';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

/// Wrong pixels per 10000, at most.
const _limit = 15;

const _all = {
  'banner': 'text',
  'stickerRear': 'stripYellow',
  'stickerWindow': 'cat',
  'livery': 'twinStripes',
  'number': 'roundel',
  'plateFront': 'none',
};

final _cars = <String, Map<String, String>>{
  'stickers': _all,
  'louvres': {
    ..._all,
    'stickerRear': 'chevrons',
    'louvres': 'slats',
    'visors': 'smoke',
    'wing': 'roofLip',
  },
  'tint': {
    'banner': 'plain',
    'stickerRear': 'bearYellow',
    'stickerWindow': 'die',
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the stickers on the glass draw in order', () async {
    final out = StringBuffer();
    final bad = <String>[];
    for (final e in _cars.entries) {
      for (final drive in Drive.values) {
        if (drive == Drive.lhd && e.key != 'stickers') continue;
        final d = CarKit.repair(
          CarDesign(
            parts: {'body': 'hotHatch', 'drive': drive.name, ...e.value},
          ),
        );
        final car = await buildCar(d);
        final scene = Scene(sky: 0xFF000000)..root.add(car.root);
        final parts = car.root.byName();
        final stickers = [
          for (final p in car.model.pieces)
            if (p.name.startsWith('sticker.')) parts[p.name]!,
        ];
        expect(stickers, hasLength(4));
        for (final pose in [CarPose.shut, CarPose.allOpen]) {
          car.pose = pose;
          final name =
              'hotHatch.${e.key}.${drive.name}.'
              '${pose == CarPose.shut ? 'shut' : 'open'}';
          final results = [
            flushCheck(name, scene, subject: car.root),
            for (final s in stickers)
              flushCheck(
                '$name.${s.name}',
                scene,
                subject: s,
                views: flushViews(pitches: const [-0.3, 0.05], turns: 8),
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
    final path = Platform.environment['FLUSH_OUT'];
    if (path != null) File(path).writeAsStringSync(out.toString());
    // ignore: avoid_print
    print(out);
    expect(bad, isEmpty, reason: bad.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 20)));
}
