import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_goofy.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
const out = String.fromEnvironment('OUT');
const only = String.fromEnvironment('ONLY');
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('gif', () async {
    Directory(out).createSync(recursive: true);
    final r = Renderer();
    final who = [junoDesign, keiDesign, boDesign];
    for (final (k, id) in goofyIds.indexed) {
      if (only.isNotEmpty && !only.split(',').contains(id)) continue;
      final d = who[k % 3];
      final model = FacetModel.build(d.toSpec(), FacetLook.ps1);
      final c = await instantiateFacet(model);
      final rig = Character('human', c.root, c.joints, c.rest, c.hipsY, liftRef: FacetCharacter.liftRef);
      final m = moveById(id)!;
      final clip = buildClip(m, rig);
      final x = bakeGlbClip(id, facetRig(model), use: gameClips[id]);
      print('$id ${d.name} speed ${x.extras['rootSpeed']} fit ${x.extras['fit']} arm ${x.extras['armFit']}');
      final h = c.hipsY * 2.05;
      final n = (m.duration * 30).round();
      for (final (v, yaw) in [('side', -90.0), ('front', -25.0)]) {
        for (var i = 0; i < n; i++) {
          restPose(rig);
          clip.apply(m.duration * i / n);
          updateSkins(c.root);
          final scene = Scene(sky: 0xFF39424E, fogNear: 50, fogFar: 90);
          scene.root.add(c.root);
          final cam = Camera(yaw: yaw * math.pi / 180, pitch: -0.08, fov: 26);
          cam.position = Vector3(0, h * 0.52, 0) - cam.forward * (h * 1.3 / 2 / math.tan(13 * math.pi / 180));
          final pr = ui.PictureRecorder();
          r.paint(ui.Canvas(pr), const ui.Size(400, 400), scene, cam, FacetLook.ps1.render.copyWith(fog: false));
          final img = await pr.endRecording().toImage(400, 400);
          final b = await img.toByteData(format: ui.ImageByteFormat.png);
          File('$out/${id}_${v}_${i.toString().padLeft(3, '0')}.png').writeAsBytesSync(b!.buffer.asUint8List());
          scene.root.children.remove(c.root);
        }
      }
    }
  }, timeout: Timeout.none);
}
