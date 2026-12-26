// Flush check for the three-wheel layout and the show truck's add-ons
// (package:engine3d/flush_check.dart): on every body, the three-wheeler
// alone, with the painted panels, the sign board, the ivy and the
// gears, the add-ons on four wheels, and on a shop box where the body
// takes one; shut and open. Each car is judged whole (every wrong pixel
// counts); close round these parts, the wrong pixels they are in (the
// first number; the second is every wrong pixel of those views); no
// two triangles may lie flat on each other.
// SHOW_FLUSH_OUT=<file> writes the numbers there too.
import 'dart:io';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

/// Wrong pixels per 10000, at most.
const _limit = 15;

const _three = {'nose': 'cowlTwin'};

final _cars = <String, Map<String, String>>{
  'three': _three,
  'show': {..._three, 'artPanel': 'waves', 'topper': 'crest', 'decor': 'both'},
  'showFour': {'artPanel': 'desert', 'topper': 'board', 'decor': 'both'},
  'box': {
    ..._three,
    'backFit': 'shopBox',
    'artPanel': 'gears',
    'topper': 'crest',
    'decor': 'both',
  },
  // (A working truck's fittings, test/work_truck_test.dart: each where
  // the body has a place for it.)
  'work': {
    'roofRack': 'ladder',
    'cabGuard': 'frame',
    'rearCabin': 'cargoFloor',
    'backFit': 'paper',
  },
  // (The kei faces' small parts, test/face_extras_test.dart: with a
  // scoop, with vents.)
  'extras': {
    'mirrors': 'fender',
    'bonnet': 'scoop',
    'louvres': 'slats',
    'sideLouvres': 'slats',
    'aerial': 'whip',
    'cornerLamps': 'amber',
  },
  // (The show exhausts, test/pipes_test.dart: each form, some with
  // what they must stand clear of.)
  'quad': {'engine': 'stockThree', 'exhaust': 'quad', 'bumperR': 'diffuser'},
  'sidePipes': {
    'engine': 'stockThree',
    'exhaust': 'sidePipes',
    'skirts': 'aero',
  },
  'takeyari': {
    'engine': 'stockThree',
    'exhaust': 'takeyari',
    'wing': 'ducktail',
  },
  'takeyariTall': {
    'engine': 'stockThree',
    'exhaust': 'takeyariTall',
    'pipeFinish': 'black',
  },
  'takeyariCross': {
    'engine': 'stockThree',
    'exhaust': 'takeyariCross',
    'bumperR': 'towHitch',
  },
  'takeyariRoof': {
    'engine': 'stockThree',
    'exhaust': 'takeyariRoof',
    'roofRack': 'basket',
  },
  'takeyariZigzag': {
    'engine': 'stockThree',
    'exhaust': 'takeyariZigzag',
    'pipeFinish': 'painted',
    'overfenders': 'bubble',
  },
  'takeyariOrgan': {'engine': 'stockThree', 'exhaust': 'takeyariOrgan'},
  // (The show wings, test/show_wings_test.dart: with what stands near
  // them.)
  'wingStands': {'wing': 'stands'},
  'wingWhale': {'wing': 'whaleTail', 'louvres': 'slats'},
  'wingGoal': {'wing': 'goalPost', 'exhaust': 'takeyariTall'},
  'wingFlaps': {'wing': 'butterfly'},
  // (The side parts, test/side_parts_test.dart: together, and with
  // what runs along the same sides.)
  'sideAll': {
    'overfenders': 'box',
    'mudFlaps': 'painted',
    'sideMoulding': 'chrome',
    'sidePanels': 'ribbed',
  },
  'sideSkirts': {
    'overfenders': 'skirts',
    'mudFlaps': 'black',
    'sideMoulding': 'rub',
    'skirts': 'aero',
  },
  'sideFat': {'overfenders': 'fatRear', 'sidePanels': 'ribbed'},
  // (What stands on the roof, test/roof_parts_test.dart: with each
  // other, and with what else stands up there.)
  'roofCrown': {
    'roofShow': 'spikeCrown',
    'roofPoles': 'flags',
    'sunVisor': 'visor',
  },
  'roofFins': {
    'roofShow': 'hornFins',
    'roofPoles': 'whips',
    'sunVisor': 'litSign',
    'wing': 'tallUpright',
  },
  'roofHorns': {
    'roofShow': 'airHorns',
    'roofPoles': 'radio',
    'sunVisor': 'visor',
    'exhaust': 'takeyariRoof',
  },
  'roofBall': {
    'roofShow': 'mirrorBall',
    'roofPoles': 'flags',
    'aerial': 'whip',
  },
  'roofRackHorns': {
    'roofShow': 'hornRack',
    'roofPoles': 'whips',
    'wing': 'stands',
  },
  'roofKayak': {
    'roofLoad': 'kayak',
    'roofPoles': 'flags',
    'sunVisor': 'visor',
    'wing': 'goalPost',
  },
  'roofCases': {'roofLoad': 'luggage', 'roofPoles': 'radio'},
  'roofBoards': {'roofLoad': 'surfboard', 'sunVisor': 'litSign'},
  'roofPod': {'roofLoad': 'pod', 'roofPoles': 'whips'},
  'roofCage': {'roofShow': 'rollCage', 'roofPoles': 'radio'},
  'roofTent': {'roofLoad': 'tentBox'},
  'roofTraction': {'roofLoad': 'boards', 'sunVisor': 'visor'},
  'roofLamps': {
    'roofRack': 'podRack',
    'roofPoles': 'flags',
    'sunVisor': 'visor',
  },
  // (The show lamps, test/lamp_parts_test.dart.)
  'lampsBand': {
    'dayLights': 'halo',
    'noseStrip': 'lampBand',
    'rearBar': 'lightBar',
  },
  'lampsLed': {
    'dayLights': 'ledStrips',
    'noseStrip': 'lightStrip',
    'rearBar': 'louvres',
  },
  // (What is hung on the nose, test/nose_mods_test.dart.)
  'noseAll': {
    'chin': 'deppa',
    'canards': 'twin',
    'oilCooler': 'front',
    'noseSpare': 'nose',
  },
  'noseBoard': {'chin': 'billboard', 'canards': 'single'},
  // (Group B, test/finish_b_test.dart: the oil cooler pipe, the red
  // front lamps.)
  'nosePipe': {'oilCooler': 'pipe', 'noseStrip': 'redLamps'},
  'noseJaws': {'chin': 'jaws'},
  'noseTusks': {'chin': 'tusks', 'oilCooler': 'front'},
  'noseSplit': {'chin': 'splitter', 'canards': 'twin'},
  'nosePoint': {'chin': 'deppaPoint', 'noseSpare': 'nose'},
  // (A front-mount intercooler where the engine is not in front: a show
  // core out on the nose, its hoses looping; in the grille; on a chin.)
  'noseCooler': {'engine': 'turboThree', 'intercooler': 'front'},
  'noseCoolerGrille': {
    'engine': 'turboThree',
    'intercooler': 'front',
    'grille': 'intercooler',
  },
  'noseCoolerChin': {
    'engine': 'turboThree',
    'intercooler': 'front',
    'oilCooler': 'front',
    'chin': 'deppa',
  },
  'vents': {
    'mirrors': 'fender',
    'bonnet': 'ventedRace',
    'sideLouvres': 'slats',
    'cornerLamps': 'amber',
    'bumperF': 'chunky',
  },
};

const _own = [
  'nose.',
  'fork.',
  'blank.',
  'art.',
  'sign.',
  'decor.',
  'roof.rack',
  'roof.ladder',
  'guard.',
  'back.paper',
  'exhaust',
  'mirror.',
  'bonnet.addon',
  'roof.scoop',
  'louvres',
  'aerial',
  'lamp.corner',
  'light.corner',
  'rearWing.show',
  'flare.',
  'roof.fins',
  'roof.cage',
  'roof.crown',
  'roof.ball',
  'roof.horn',
  'roof.poles',
  'roof.load',
  'visor.',
  'light.sign.visor',
  'lamp.day.',
  'light.day.',
  'lamp.strip',
  'light.strip',
  'lamp.bar',
  'light.bar',
  'louvre.tail',
  'flap.',
  'moulding.',
  'ribs.',
  'chin',
  'canard.',
  'cooler.',
  'spare.nose',
  'lamp.beacon',
  'light.beacon',
];

bool _isOwn(Node n) => _own.any(n.name.startsWith);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every three-wheeler and show truck draws in order', () async {
    final out = StringBuffer();
    final bad = <String>[];
    final only = Platform.environment['SHOW_FLUSH_ONLY'];
    for (final preset in CarKit.presets) {
      for (final e in _cars.entries) {
        if (only != null && !only.split(',').contains(e.key)) continue;
        final d = CarKit.repair(
          preset.copyWith(parts: {...preset.parts, ...e.value}),
        );
        // (A box only where the body takes one.)
        if (e.key == 'box' && d.parts['backFit'] != 'shopBox') continue;
        for (final id in e.value.keys) {
          if (id == 'backFit' || e.key == 'work') continue;
          // (A show exhaust's company is fitted where the body takes
          // it; the exhaust itself on every body.)
          if (e.value.containsKey('exhaust') && id != 'exhaust') continue;
          expect(d.parts[id], e.value[id], reason: '${preset.body} $id');
        }
        final car = await buildCar(d);
        final scene = Scene(sky: 0xFF000000)..root.add(car.root);
        final parts = car.root.byName();
        for (final pose in [
          CarPose.shut,
          if (car.model.movers.isNotEmpty) CarPose.allOpen,
        ]) {
          // (A load lying over the engine's lid in a bed keeps it shut:
          // the export says so, `back.overEngineLid`.)
          car.pose =
              pose != CarPose.shut && car.model.back['overEngineLid'] == true
              ? pose.withPart(CarPose.engineCover, 0)
              : pose;
          // (A load on the roof keeps doors that open up over it shut:
          // the export says so, `roofParts.roofLoad.keepsShut`.)
          if (pose != CarPose.shut) {
            for (final id in roofLoadKeepsShut(
              RoofLoad.of(d),
              car.model.mounts,
            )) {
              car.pose = car.pose.withPart(id, 0);
            }
          }
          final name =
              '${preset.body}.${e.key}.'
              '${pose == CarPose.shut ? 'shut' : 'open'}';
          final whole = flushCheck(name, scene, subject: car.root);
          final close = <String>[];
          for (final part in [
            'nose.cowl',
            'fork.front.centre',
            'blank.front.right',
            'art.right',
            'art.left',
            'art.right.0',
            'sign.board',
            'decor.gear.0',
            'decor.ivy',
            'roof.rack',
            'guard.cab',
            'back.paper',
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
    final path = Platform.environment['SHOW_FLUSH_OUT'];
    if (path != null) File(path).writeAsStringSync(out.toString());
    // ignore: avoid_print
    print('$out');
    expect(bad, isEmpty, reason: bad.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 60)));
}
