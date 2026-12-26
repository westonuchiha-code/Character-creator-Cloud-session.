// Flush check for the bed parts (package:engine3d/flush_check.dart): each
// on every body, shut and (the work box) open. Each car is judged whole
// (every wrong pixel counts); close round the part, the wrong pixels it
// is in (the first number; the second is every wrong pixel of those
// views); no two triangles may lie flat on each other.
// BED_FLUSH_OUT=<file> writes the numbers there too.
import 'dart:io';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

/// Wrong pixels per 10000, at most.
const _limit = 15;

const _options = ['toolBoxes', 'bedRack', 'hardCover', 'workBox'];

bool _isOwn(Node n) => n.name.startsWith('bedTop.');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every bed part draws in order', () async {
    final out = StringBuffer();
    final bad = <String>[];
    for (final preset in CarKit.presets) {
      for (final id in _options) {
        final d = CarKit.repair(
          preset.copyWith(
            parts: {
              ...preset.parts,
              'bedTop': id,
              'roofRack': 'none',
              'roofSign': 'none',
              'topper': 'none',
              'decor': 'none',
              'backFit': 'none',
              'wing': 'none',
            },
          ),
        );
        expect(d.parts['bedTop'], id, reason: '${preset.body} $id');
        final car = await buildCar(d);
        final scene = Scene(sky: 0xFF000000)..root.add(car.root);
        final parts = car.root.byName();
        for (final pose in [
          CarPose.shut,
          if (car.model.movers.isNotEmpty) CarPose.allOpen,
        ]) {
          car.pose = pose;
          final name =
              '${preset.body}.$id.'
              '${pose == CarPose.shut ? 'shut' : 'open'}';
          final whole = flushCheck(name, scene, subject: car.root);
          final close = <String>[];
          for (final part in const [
            'bedTop.boxes',
            'bedTop.rack',
            'bedTop.cover',
            'bedTop.box',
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
                '$part ${mine.toStringAsFixed(1)}/'
                '${r.per10k.toStringAsFixed(1)}',
              );
              if (mine > _limit) {
                bad.add('$name.$part: $mine/10k in its own parts');
              }
            }
          }
          final cop = coplanarLayers(car.root).values
              .fold(0.0, (a, b) => a + b);
          out.writeln(
            '$name\t${whole.per10k.toStringAsFixed(1)}\t'
            '${close.join('\t')}\t${(cop * 1e4).toStringAsFixed(2)}',
          );
          if (whole.per10k > _limit) bad.add('$whole');
          if (cop > 0) bad.add('$name: coplanar ${cop * 1e4} cm²');
        }
        car.dispose();
      }
    }
    final path = Platform.environment['BED_FLUSH_OUT'];
    if (path != null) File(path).writeAsStringSync(out.toString());
    // ignore: avoid_print
    print(out);
    expect(bad, isEmpty, reason: bad.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 60)));
}
