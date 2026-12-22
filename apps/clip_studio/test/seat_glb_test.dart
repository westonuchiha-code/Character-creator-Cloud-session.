// Clip Studio sits people in cars from the exported files alone (a car
// .glb and a character .glb with its car seats, read from disk), where
// the creator sits them (car_kit's seatCharacter, as the chase's riders
// are sat), flattened hair and all.
import 'dart:io';
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// The shown hair's corners under [root], in its space.
List<Vector3> _hair(Node root, bool Function(String) isHair) {
  updateSkins(root);
  final out = <Vector3>[];
  root.visit(Matrix4.identity(), (n, world) {
    if (!isHair(n.name) || n.mesh == null) return;
    final q = n.mesh!.positions;
    for (var i = 0; i + 2 < q.length; i += 3) {
      out.add(world.transformed3(Vector3(q[i], q[i + 1], q[i + 2])));
    }
  });
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'a seated person from exported files, as the creator sits them',
    () async {
      final dir = Directory.systemTemp.createTempSync('seat_glb');
      addTearDown(() => dir.deleteSync(recursive: true));
      for (final (body, d) in [
        ('hotHatch', junoDesign.copyWith(hair: 'heroSpikes')),
        ('roadster', keiDesign.copyWith(hair: 'sweptUpSpikes')),
      ]) {
        final m = plainCars.firstWhere((c) => c.body.id == body);
        final model = FacetModel.holding(
          d.toSpec(),
          FacetLook.ps1,
          left: true,
          right: true,
        );
        final parts = seatedGlbParts(model);
        final carFile = File(p.join(dir.path, '$body.glb'))
          ..writeAsBytesSync(exportCarGlb(m));
        final whoFile = File(p.join(dir.path, '${d.name}.glb'))
          ..writeAsBytesSync(
            exportFacetGlb(
              model,
              clips: parts.clips,
              extras: parts.extras,
              hairVariants: parts.hairVariants,
              faces: false,
            ),
          );
        // Read back as Clip Studio reads models.
        final carBytes = carFile.readAsBytesSync();
        final whoBytes = whoFile.readAsBytesSync();
        final car = await loadGltfModel(carBytes, name: body);
        final who = await loadGltfModel(whoBytes, name: d.name);
        // The creator's way.
        final live = await instantiateCar(m);
        final person = await instantiateFacet(model);
        final turn = Node(
          rotation: Quaternion.axisAngle(Vector3(0, 1, 0), -math.pi / 2),
        );
        for (final seat in m.seats) {
          final why = '$body ${seat.id}';
          final e = seatGlbCharacter(
            carGlb: carBytes,
            car: car.node,
            characterGlb: whoBytes,
            character: who,
            seat: seat.id,
          );
          expect(e, isNotNull, reason: why);
          final fromFiles = _hair(car.node, (n) => n.startsWith('mesh_hair'));
          seatCharacter(person, live, seat);
          turn.children
            ..clear()
            ..add(live.root);
          final creator = _hair(turn, (n) => n == 'skin:hair');
          expect(fromFiles, hasLength(creator.length), reason: why);
          var most = 0.0;
          for (var i = 0; i < creator.length; i++) {
            most = math.max(most, (fromFiles[i] - creator[i]).length);
          }
          expect(most, lessThan(0.002), reason: why);
          car.node.children.remove(who.node);
        }
        person.dispose();
        live.dispose();
      }
    },
  );
}
