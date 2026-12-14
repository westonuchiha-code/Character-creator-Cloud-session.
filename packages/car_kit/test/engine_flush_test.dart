// Flush check for the engine bay and the underside (package:engine3d/
// flush_check.dart): setups that between them use every option (and a
// bonnet with a scoop, with vents, with pins), on every body. Each car
// is judged whole with everything shut (the bay is not drawn then) and
// with everything open, from below, and close round its engine bay from
// above: on the Hot Hatch under its raised bonnet and with the bonnet
// taken off; on a grey box (a solid block: nothing opens yet) with the
// block and its generic cabin taken off. No camera sits inside the
// cabin. No two triangles may lie flat on each other.
// ENGINE_FLUSH_OUT=<file> writes the numbers there too.
import 'dart:io';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

/// Wrong pixels per 10000, at most.
const _limit = 15;

/// Engine bays and undersides that between them use every option.
const setups = <String, Map<String, String>>{
  'stock': {'bonnet': 'twinVents'},
  'turbo': {
    'engine': 'turboThree',
    'intercooler': 'top',
    'intake': 'pod',
    'strutBrace': 'bar',
    'battery': 'race',
    'radiator': 'race',
    'bonnet': 'scoop',
    'exhaust': 'singleRound',
  },
  'swap': {
    'engine': 'fourSwap',
    'intercooler': 'front',
    'grille': 'intercooler',
    'intake': 'pod',
    'strutBrace': 'bar',
    'skidPlates': 'plates',
    'spareWheel': 'under',
    'bonnet': 'ventedRace',
    'exhaust': 'twin',
    'bumperR': 'diffuser',
  },
  'electric': {
    'engine': 'electric',
    'skidPlates': 'plates',
    'spareWheel': 'under',
    'bonnet': 'pins',
  },
  'offroad': {
    'engine': 'turboThree',
    'ride': 'lifted',
    'skidPlates': 'plates',
    'exhaust': 'sideExit',
  },
  'low': {'ride': 'lowered', 'exhaust': 'oval', 'spareWheel': 'under'},
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the setups between them use every option', () {
    for (final s in CarKit.engineSlots) {
      for (final o in s.options) {
        expect(
          setups.values.any((k) => (k[s.id] ?? s.options.first.id) == o.id),
          isTrue,
          reason: '${s.id}.${o.id}',
        );
      }
    }
  });

  test('every engine bay and underside draws in order', () async {
    final out = StringBuffer();
    final bad = <String>[];
    final seen = <CarDesign>{};
    final renderer = Renderer();
    for (final b in carBodies) {
      final box = modelledBodies[b.id] == null;
      for (final e in setups.entries) {
        final d = CarKit.repair(CarDesign(parts: {'body': b.id, ...e.value}));
        if (!seen.add(d)) continue;
        final car = await buildCar(d);
        final m = car.model;
        final scene = Scene(sky: 0xFF000000)..root.add(car.root);
        final parts = car.root.byName();
        final name = '${b.id}.${e.key}';
        final results = <FlushResult>[];

        // Shut: the whole car, and from below.
        car.pose = CarPose.shut;
        results.add(flushCheck('$name.shut', scene, subject: car.root));
        results.add(
          flushCheck(
            '$name.under',
            scene,
            subject: car.root,
            views: flushViews(pitches: const [0.6, 1.1], turns: 8),
          ),
        );
        var cop = coplanarLayers(car.root).values.fold(0.0, (a, b) => a + b);

        // Open: the whole car, then close round the bay from above.
        car.pose = CarPose.allOpen;
        results.add(flushCheck('$name.open', scene, subject: car.root));
        cop += coplanarLayers(car.root).values.fold(0.0, (a, b) => a + b);
        final bay = m.mounts.find(MountKind.engineBay) as BoxMount;
        final bounds = [
          bay.min.x,
          bay.min.y + m.lift,
          bay.min.z,
          bay.max.x,
          bay.max.y + m.lift,
          bay.max.z,
        ];
        final front = bay.place == EnginePlace.front;
        // (A grey box is one solid block: it comes off, with its glass.
        // The Hot Hatch: under its bonnet, then with the bonnet off.)
        for (final off in [
          if (!box) const <String>[],
          box ? const ['body', 'glass'] : const ['bonnet'],
        ]) {
          final hidden = [
            for (final p in parts.entries)
              if (off.any(p.key.startsWith) && p.value.visible) p.value,
            // (A block's generic cabin is laid out without its engine:
            // its floor runs through the bay's box until the body is
            // modelled. The engine is judged with the underside and
            // the wheels.)
            if (box)
              for (final p in m.pieces)
                if (p.cabin) parts[p.name]!,
          ];
          for (final n in hidden) {
            n.visible = false;
          }
          final r = FlushResult('$name.bay${off.isEmpty ? '' : '.bare'}');
          var k = 0;
          for (final (yaw, pitch) in flushViews(
            pitches: const [-1.2, -0.85, -0.55],
            turns: 8,
          )) {
            final cam = flushCamera(bounds, yaw, pitch);
            // Not from inside the cabin (behind a bay in front, under
            // the roof), nor from inside a block's cabin.
            final p = cam.position;
            final inside =
                p.y < b.height + m.lift + 0.05 &&
                p.x.abs() < b.length / 2 &&
                p.z.abs() < b.width / 2 &&
                (!front || p.x < bay.min.x);
            if (inside) continue;
            r.add(flushFrame(renderer, scene, cam, 128), k++);
          }
          expect(r.views, greaterThan(8), reason: r.name);
          results.add(r);
          for (final n in hidden) {
            n.visible = true;
          }
        }
        out.writeln(
          '$name\t'
          '${[for (final r in results) '${r.name.split('.').skip(2).join('.')} ${r.per10k.toStringAsFixed(1)} (${r.views})'].join('\t')}\t'
          '${(cop * 1e4).toStringAsFixed(2)}',
        );
        for (final r in results) {
          if (r.per10k > _limit) bad.add('$r');
        }
        if (cop > 0) bad.add('$name: coplanar ${cop * 1e4} cm²');
        car.dispose();
      }
    }
    final path = Platform.environment['ENGINE_FLUSH_OUT'];
    if (path != null) File(path).writeAsStringSync(out.toString());
    // ignore: avoid_print
    print(out);
    expect(bad, isEmpty, reason: bad.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 45)));
}
