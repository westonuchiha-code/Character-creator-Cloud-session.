// Clip Studio stands a character export on a ride export (a longboard
// .glb), from the files alone, as a game would: the board goes under the
// feet where the character's riding clips for its stance class put them
// (`rideFeet`, EXPORTS.md "Riding"), inside the deck's foot zones, and
// rises in an ollie; walking cruises and running pushes.
import 'dart:convert';
import 'dart:io';

import 'package:character_creator/exports_api.dart';
import 'package:character_kit/facet.dart';
import 'package:clip_studio/clip_studio.dart';
import 'package:clip_studio/src/export_figure.dart';
import 'package:clip_studio/src/thing_figure.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:puppet_stage/clip_api.dart' show ActorState;

Vector3 _v(Object? l) {
  final a = (l as List).cast<num>();
  return Vector3(a[0].toDouble(), a[1].toDouble(), a[2].toDouble());
}

/// How far [q] is from the segment [a]-[b].
double _toSegment(Vector3 q, Vector3 a, Vector3 b) {
  final d = b - a;
  final k = d.length2 == 0 ? 0.0 : ((q - a).dot(d) / d.length2).clamp(0, 1);
  return (a + d * k.toDouble() - q).length;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a character export rides a ride export', () async {
    final dir = Directory.systemTemp.createTempSync('ride_glb');
    addTearDown(() => dir.deleteSync(recursive: true));
    File(
      p.join(dir.path, 'Juno.glb'),
    ).writeAsBytesSync(facetGlbJob((junoDesign.toJson(), FacetLook.ps1.index)));
    File(p.join(dir.path, 'board.json')).writeAsStringSync(
      jsonEncode({
        'kind': 'ride',
        'version': 1,
        'type': 'skateboard',
        'name': 'Long',
        'parts': {'shape': 'longboard'},
      }),
    );
    final f = File(p.join(dir.path, 'scene.json'))
      ..writeAsStringSync(
        jsonEncode({
          'kind': 'scene',
          'cast': [
            {'name': 'Board', 'design': 'board.json'},
            {'name': 'Juno', 'glb': 'Juno.glb', 'ride': 'Board'},
          ],
          'actions': {
            'Juno': [
              {
                'walk': [2, 0],
              },
            ],
          },
          'shots': [
            {'length': 1, 'framing': 'wide'},
          ],
        }),
      );
    final job = await SceneJob.prepare(SceneRecipe.load(f.path));
    addTearDown(job.dispose);
    final board = job.figures[job.actors['Board']]! as ThingFigure;
    final juno = job.figures[job.actors['Juno']]! as ExportFigure;
    expect(board.kind, 'ride');
    final stance = board.extras['stance'];
    expect(stance, 's80');
    expect(juno.rideStance, 's80');

    // Walking cruises, running pushes, standing stands: the longboard's
    // class of each.
    expect(juno.clipFor('walk'), 'rideCruise@s80');
    expect(juno.clipFor('run'), 'ridePush@s80');
    expect(juno.clipFor('idle'), 'rideStand@s80');
    expect(juno.clipFor('rideOllie'), 'rideOllie@s80');

    // The ride file's foot points in the rider's space, as placed now.
    Node? holder, under;
    juno.root.visit(Matrix4.identity(), (n, _) {
      for (final c in n.children) {
        if (c.name == 'ride') (holder, under) = (c, n);
      }
    });
    expect(holder, isNotNull);
    (Vector3, Vector3, Map) placed(String move, double t) {
      juno.show(ActorState(0, 0, 0, move, t));
      Matrix4? turn, base;
      juno.root.visit(Matrix4.identity(), (n, w) {
        if (n.name == 'rideTurn') turn = w.clone();
        if (identical(n, under)) base = w.clone();
      });
      final m = Matrix4.inverted(base!)..multiply(turn!);
      final feet = juno.clipInfo[juno.clipFor(move)]!['rideFeet'] as Map;
      return (
        m.transformed3(_v(board.extras['frontFoot'])),
        m.transformed3(_v(board.extras['backFoot'])),
        feet,
      );
    }

    final zones = board.extras['footZones'] as Map;
    final (front, back, feet) = placed('idle', 0);
    final mid = (front + back) * 0.5;
    final want = (_v(feet['front']) + _v(feet['back'])) * 0.5;
    expect((mid - want).length, lessThan(0.002));
    // Each sole inside its foot zone (bolt to inner end), on the ride.
    Matrix4? turn, base;
    juno.root.visit(Matrix4.identity(), (n, w) {
      if (n.name == 'rideTurn') turn = w.clone();
      if (identical(n, under)) base = w.clone();
    });
    final m = Matrix4.inverted(base!)..multiply(turn!);
    for (final which in ['front', 'back']) {
      final z = (zones[which] as List).map((e) => m.transformed3(_v(e)));
      final sole = _v(feet[which]);
      expect(_toSegment(sole, z.first, z.last), lessThan(0.004), reason: which);
    }

    // The ollie lifts the board under the feet at its apex.
    final (oFront, oBack, _) = placed('rideOllie', 0.58);
    expect((oFront + oBack).y / 2 - mid.y, greaterThan(0.08));

    // The scene plays: frames come out with the board under her.
    expect(await job.frame(15), isNotEmpty);
  }, timeout: Timeout.none);
}
