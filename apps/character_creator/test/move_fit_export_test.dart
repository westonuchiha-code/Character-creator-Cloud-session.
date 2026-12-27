// The moves' fit markers are in the exported file and say what its own
// triangles do (EXPORTS.md, Fit markers: `fitMarkers.moves`): read back
// from a base body's .glb (nothing red: it is what every body is
// measured against) and from the short wide body's, whose arms cannot
// get round its head.
import 'package:character_creator/src/move_fit.dart';
import 'package:character_creator/src/moves/floor_rest.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_more.dart' show jumpTimings;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'move_fit_common.dart';

Map<String, Object?> _moves(Map<String, Object?> json) =>
    ((json['extras'] as Map)['fitMarkers'] as Map)[movesFitProfile]
        as Map<String, Object?>;

/// Each clip's own `fit`, by clip name, from the animations' extras.
Map<String, Map<String, Object?>> _fits(Map<String, Object?> json) => {
  for (final a in (json['animations'] as List).cast<Map<String, Object?>>())
    if ((a['extras'] as Map?)?['fit'] case final Map<String, Object?> f)
      a['name'] as String: f,
};

void _checkBlock(Map<String, Object?> json) {
  final moves = _moves(json);
  expect(moves['profile'], 'moves');
  expect(moves['version'], 'fit-profile/1');
  expect(moves['blocks'], false);
  expect(moves['cutoffs'], {'yellowClipMm': 25, 'redClipMm': 60});
  // (the cars' markers are still beside it)
  expect(((json['extras'] as Map)['fitMarkers'] as Map)['racing'], isNotNull);
  final fits = _fits(json);
  expect(fits, isNotEmpty);
  // Every move's clip has a marker; the file's block lists every yellow
  // and red with its reasons and counts them all.
  final counts = {'green': 0, 'yellow': 0, 'red': 0};
  final listed = moves['clips'] as Map;
  for (final e in fits.entries) {
    final marker = e.value['marker'] as String;
    counts[marker] = counts[marker]! + 1;
    if (marker == 'green') {
      expect(e.value['conflicts'], isNull, reason: e.key);
      expect(listed[e.key], isNull, reason: e.key);
      continue;
    }
    expect((listed[e.key] as Map)['marker'], marker, reason: e.key);
    final conflicts = (e.value['conflicts'] as List).cast<Map>();
    expect(conflicts, isNotEmpty, reason: e.key);
    expect(
      conflicts.any((c) => c['level'] == 'red'),
      marker == 'red',
      reason: e.key,
    );
    for (final c in conflicts) {
      expect(moveFitCodes, contains(c['code']), reason: e.key);
      expect(c['level'], (c['mm'] as int) > 60 ? 'red' : 'yellow');
      expect(c['mm'], greaterThan(25));
      for (final k in ['part', 'into', 'node', 'says']) {
        expect(c[k], isA<String>(), reason: '${e.key} $k');
      }
      expect(c['time'], isA<num>());
    }
  }
  expect(moves['counts'], counts);
  expect(
    moves['marker'],
    counts['red']! > 0
        ? 'red'
        : counts['yellow']! > 0
        ? 'yellow'
        : 'green',
  );
  // (three.js reads the file's own copy of the clips' extras)
  final copy = (json['extras'] as Map)['clips'] as Map;
  for (final e in fits.entries) {
    expect((copy[e.key] as Map)['fit'], e.value, reason: e.key);
  }
}

/// The moves made to rest on the floor, at every frame of the exported
/// clip: nothing of the body more than 3 cm under it.
void _checkFloor(MoveFitExport x) {
  final floor = moveFitKinds.indexOf('floor');
  const danced = {'riverBow', 'riverSweep', 'roboCop', 'pushUp', 'fidget'};
  for (final id in {...floorRestMoves, ...jumpTimings.keys, ...danced}) {
    final d = moveById(id)!.duration;
    for (var i = 0; i / 30 < d; i++) {
      x.pose(id, i / 30);
      final hit = x.body.measure()[floor];
      expect(hit.depth / x.size, lessThan(0.03), reason: '$id at ${i / 30} s');
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a base body: every move marked, none red', () async {
    final x = await MoveFitExport.of(
      moveFitSpread.firstWhere((c) => c.$1 == 'juno').$2,
    );
    final json = glbJson(x.glb)!;
    _checkBlock(json);
    final fits = _fits(json);
    for (final id in x.moveIds) {
      expect(fits[id], isNotNull, reason: '$id has no fit marker');
    }
    // (red here: a move, a base body or the measuring changed; look at
    // it, then write lib/src/move_fit_base.dart again)
    expect(_moves(json)['counts'], containsPair('red', 0));
    _checkFloor(x);
    // The slav squat's fore arms lie over the knees: the hands in front
    // of them, not hanging behind the hips.
    for (var t = 0.0; t < 4; t += 0.25) {
      x.pose('squatLow', t);
      final at = <String, Vector3>{};
      x.model.node.visit(
        Matrix4.identity(),
        (n, w) => at[n.name] = w.getTranslation(),
      );
      for (final side in ['L', 'R']) {
        final hand = at['hand$side']!, knee = at['lowerLeg$side']!;
        expect(hand.z, greaterThan(knee.z + 0.05), reason: 'squatLow at $t');
        expect(hand.y, greaterThan(knee.y), reason: 'squatLow at $t');
      }
    }
    // Falling to the knees, the hips go down all the way (feet swung over
    // too low would be pushed up by the floor, and the body with them).
    var last = double.infinity;
    for (var t = 1.0; t < 1.9; t += 1 / 30) {
      x.pose('sadKneel', t);
      var y = 0.0;
      x.model.node.visit(Matrix4.identity(), (n, w) {
        if (n.name == 'hips') y = w.getTranslation().y;
      });
      expect(y, inExclusiveRange(0.2, last + 0.012), reason: 'sadKneel at $t');
      last = y;
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('the short wide body: red where its arms meet its head, as the '
      'file\'s own triangles show', () async {
    final x = await MoveFitExport.of(
      moveFitSpread.firstWhere((c) => c.$1 == 'shortest').$2,
    );
    final json = glbJson(x.glb)!;
    _checkBlock(json);
    final moves = _moves(json);
    expect(moves['marker'], 'red');
    final fit = _fits(json)['ledgeDrop']!;
    expect(fit['marker'], 'red');
    final c = (fit['conflicts'] as List).cast<Map>().firstWhere(
      (c) => c['code'] == 'armInHead',
    );
    expect(c['into'], 'head');
    // Read back: the exported clip at that moment, measured on the
    // file's own skinned triangles, has the arm that deep in the head.
    x.pose('ledgeDrop', (c['time'] as num).toDouble());
    final hit = x.body.measure()[moveFitKinds.indexOf('armHead')];
    expect(moveFitParts[hit.into], 'head');
    expect(hit.depth * 1000, greaterThan((c['mm'] as int) * 0.7));
    _checkFloor(x);
    // The moves made right for every body are not marked for the floor
    // on it: lying down, the big jumps, the grief kneel.
    for (final id in ['lie', 'sleep', 'jumpBig', 'jumpBigForward']) {
      final conflicts =
          (_fits(json)[id]!['conflicts'] as List?)?.cast<Map>() ?? const [];
      expect(
        conflicts.where((c) => c['code'] == 'underFloor'),
        isEmpty,
        reason: id,
      );
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
