// Cars in scene recipes, from their exported files: a car .glb on the
// set with character exports sat in its seats (their carSeat_* clips,
// car_kit's seating), driving along, and face shots that find a clear
// line to a face past the car's pillars, roof and doors (the face/cabin
// shot helper). Other creators' designs (a monster) are exported in
// memory and stood on the set too.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_creator/exports_api.dart';
import 'package:character_kit/facet.dart';
import 'package:clip_studio/clip_studio.dart';
import 'package:clip_studio/src/export_figure.dart';
import 'package:clip_studio/src/thing_figure.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:path/path.dart' as p;
import 'package:room_kit/room_kit.dart' show startRoom;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('riders in a car, and face shots past its pillars', () async {
    final dir = Directory.systemTemp.createTempSync('car_scene');
    addTearDown(() => dir.deleteSync(recursive: true));
    final car = plainCars.firstWhere((c) => c.body.id == 'hotHatch');
    File(p.join(dir.path, 'hatch.glb')).writeAsBytesSync(exportCarGlb(car));
    File(
      p.join(dir.path, 'Juno.glb'),
    ).writeAsBytesSync(facetGlbJob((junoDesign.toJson(), FacetLook.ps1.index)));
    File(p.join(dir.path, 'spider.json'))
        .writeAsStringSync(jsonEncode(spiderType.start.toJson()));
    final angles = [0, 40, 70, 100, 140, 180, -40, -70, -100, -140];
    final f = File(p.join(dir.path, 'scene.json'))
      ..writeAsStringSync(
        jsonEncode({
          'kind': 'scene',
          'cast': [
            {
              'name': 'Hatch',
              'glb': 'hatch.glb',
              'at': [-1, 0, 90],
            },
            {
              'name': 'Juno',
              'glb': 'Juno.glb',
              'seat': {'in': 'Hatch', 'seat': car.driverSeat.id},
              'facing': 90,
              'gear': <Object>[],
            },
            {
              'name': 'Spider',
              'design': 'spider.json',
              'at': [1, -3],
            },
          ],
          'actions': {
            'Hatch': [
              {
                'walk': [1, 0],
              },
            ],
          },
          'shots': [
            for (final a in angles)
              {'length': 0.5, 'subject': 'Juno', 'framing': 'face', 'angle': a},
          ],
        }),
      );
    final job = await SceneJob.prepare(SceneRecipe.load(f.path));
    addTearDown(job.dispose);
    final hatch = job.figures[job.actors['Hatch']]!;
    final juno = job.figures[job.actors['Juno']]! as ExportFigure;
    expect(hatch, isA<ThingFigure>());
    expect(job.figures[job.actors['Spider']], isA<ThingFigure>());
    expect(juno.seated, isNotNull);
    expect(juno.seated!['clip'], startsWith('carSeat_hotHatch_'));

    // She rides along: her face moves with the car.
    final a = job.faceAt('Juno', 0), b = job.faceAt('Juno', 1.2);
    expect(b.x - a.x, greaterThan(1));

    // Every face shot sees her face; at least one wanted angle was
    // blocked by the car and had to move.
    var moved = 0;
    for (final (i, ang) in angles.indexed) {
      final t = job.starts[i] + 0.25;
      final face = job.faceAt('Juno', t);
      final c = job.cameras[i].$1;
      final eye = Vector3(c[0], c[1], c[2]);
      expect(job.sightClear(eye, face, t), isTrue, reason: 'angle $ang');
      // Where the wanted angle alone would stand (as far, as high).
      final dist = math.sqrt(
        math.pow(eye.x - face.x, 2) + math.pow(eye.z - face.z, 2),
      );
      final r = (90 + ang) * math.pi / 180;
      final want = Vector3(
        face.x + math.sin(r) * dist,
        eye.y,
        face.z + math.cos(r) * dist,
      );
      if (!job.sightClear(want, face, t)) moved++;
    }
    expect(moved, greaterThan(0));
  }, timeout: Timeout.none);

  test('a room .glb as the set, rebuilt from its file', () async {
    final dir = Directory.systemTemp.createTempSync('room_glb');
    addTearDown(() => dir.deleteSync(recursive: true));
    final glb = packThingJob((
      'room',
      utf8.encode(jsonEncode(startRoom.toJson())),
      FacetLook.ps1.index,
    )).glb;
    File(p.join(dir.path, 'room.glb')).writeAsBytesSync(glb);
    final f = File(p.join(dir.path, 'scene.json'))
      ..writeAsStringSync(
        jsonEncode({
          'kind': 'scene',
          'set': {'room': 'room.glb'},
          'cast': [
            {'kind': 'woman', 'name': 'A'},
          ],
          'shots': [
            {'length': 1, 'framing': 'wide'},
          ],
        }),
      );
    final job = await SceneJob.prepare(SceneRecipe.load(f.path));
    addTearDown(job.dispose);
    expect(job.roomDesign, isNotNull);
    expect(
      job.roomDesign!.objects.map((o) => o.id),
      startRoom.objects.map((o) => o.id),
    );
    expect(await job.frame(0), isNotEmpty);
  });
}
