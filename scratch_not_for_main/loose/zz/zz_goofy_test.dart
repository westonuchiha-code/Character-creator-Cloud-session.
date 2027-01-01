import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_goofy.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/moves/fists.dart';
import 'package:character_creator/src/moves/moves_kicks.dart';
import 'package:character_creator/src/moves/moves_boxing.dart';
import 'package:character_creator/src/moves/moves_gestures.dart';
import 'package:character_creator/src/moves/moves_swagger.dart';
import 'package:character_creator/src/moves/moves_drama.dart';
import 'package:character_creator/src/moves/moves_party.dart';
import 'package:character_creator/src/moves/moves_falls.dart';
import 'package:character_creator/src/moves/moves_cheers.dart';
import 'package:character_creator/src/moves/moves_short_dances.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
const out = String.fromEnvironment('OUT');
const every = int.fromEnvironment('EVERY', defaultValue: 1);
const only = String.fromEnvironment('ONLY');
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('gif', () async {
    Directory(out).createSync(recursive: true);
    final r = Renderer();
    final who = [junoDesign, keiDesign];
    for (final (k, id) in (goofyIds.toList() + shortDanceIds + cheerIds + tumbleIds + kickIds + boxingIds + gestureIds + swaggerIds + dramaIds + partyIds + ['benchLaugh', 'standCrossedRock']).indexed) {
      if (only.isNotEmpty && !only.split(',').contains(id)) continue;
      final d = who[k % 2];
      final model = FacetModel.build(d.toSpec(), FacetLook.ps1);
      final c = await instantiateFacet(model);
      final rig = Character('human', c.root, c.joints, c.rest, c.hipsY, liftRef: FacetCharacter.liftRef);
      for (final x in ['L', 'R']) if (moveHand(id, x) case final h?) c.setHandShape(x, HandShape.named(h));
      final m = moveById(id)!;
      final clip = buildClip(m, rig);
      final x = bakeGlbClip(id, facetRig(model), use: gameClips[id]);
      print('$id ${d.name} speed ${x.extras['rootSpeed']} fit ${x.extras['fit']} arm ${x.extras['armFit']}');
      final h = c.hipsY * 2.05;
      final n = (m.duration * 30).round();
      var lo = 9.0, hi = -9.0, lx = 9.0, hx = -9.0;
      for (var i = 0; i <= n; i++) {
        restPose(rig);
        clip.apply(math.min(m.duration * i / n, m.duration - 1e-6));
        c.root.visit(Matrix4.identity(), (q, w) {
          if (identical(q, c.joints['head']) || identical(q, c.joints['footL'])) {
            final z = w.getTranslation().z;
            lo = math.min(lo, z);
            hi = math.max(hi, z);
            lx = math.min(lx, w.getTranslation().x);
            hx = math.max(hx, w.getTranslation().x);
          }
        });
      }
      final mid = (lo + hi) / 2;
      for (final (v, yaw) in goofyIds.contains(id) ? [('side', -90.0), ('front', -25.0)] : [('side', -50.0), ('front', 0.0)]) {
        for (var i = 0; i < n; i += every) {
          restPose(rig);
          clip.apply(m.duration * i / n);
          updateSkins(c.root);
          final scene = Scene(sky: 0xFF39424E, fogNear: 50, fogFar: 90);
          scene.root.add(c.root);
          final fall = (tumbleIds.contains(id) || id == 'dramaScream' || id == 'dramaCartwheel' || id == 'dramaSplits' || id == 'dramaHairToss' || id == 'partyCrawl');
          final cam = Camera(yaw: (fall && v == 'side' ? -90 : fall ? -30 : yaw) * math.pi / 180, pitch: fall ? -0.22 : -0.08, fov: 26);
          if (id == 'benchLaugh') scene.root.add(Node(mesh: boxMesh(1.0, 0.42, 0.42), material: Surface(color: 0xFF4A5F8C))..position.setValues(0, 0.20, -0.4));
          if (fall && id != 'skyDive') scene.root.add(Node(mesh: planeMesh(8, 8, split: 24), material: Surface(color: 0xFF5B6B62))..layer = -1);
          final far = fall && id != 'skyDive' && id != 'offBalance';
          final near = far ? mid : 0.0, wide = far ? math.max(1.6, (hi - lo + 0.55) / h * 1.3) : 1.6;
          cam.position = Vector3(far ? (lx + hx) / 2 : 0, h * (id == 'skyDive' ? 0.68 : id.startsWith('gest') ? 0.74 : fall ? 0.42 : id.startsWith(RegExp('cheer|kick|box|gest|swag|stand|drama|party|bench')) ? 0.6 : 0.52), near) - cam.forward * (h * (id.startsWith('gest') ? 0.8 : fall ? wide : id.startsWith(RegExp('cheer|kick|box|gest|swag|stand')) ? 1.62 : 1.3) / 2 / math.tan(13 * math.pi / 180));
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
