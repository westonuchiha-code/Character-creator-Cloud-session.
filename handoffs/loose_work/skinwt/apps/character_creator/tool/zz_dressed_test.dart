import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:character_kit/src/facet/realistic/face_art.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

const out = String.fromEnvironment('OUT');
const hairId = String.fromEnvironment('HAIR', defaultValue: 'low_hair_shaved');
const hairC = int.fromEnvironment('HC', defaultValue: 0), skinC = int.fromEnvironment('SK', defaultValue: 0);
const man = bool.fromEnvironment('MAN');
const sex = man ? RealisticSex.male : RealisticSex.female;
const who = man ? 'Man' : 'Woman';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('one body', () async {
    final base = RealisticDesign(sex: sex, outfit: ROutfit.of(sex)).face;
    double lum(int i) { final c = RFaceArt.swatch(i); return c.$1 + c.$2 + c.$3; }
    final by = [for (var i = 0; i < RFaceArt.tones; i++) i]..sort((a, b) => lum(a).compareTo(lum(b)));
    const tone = String.fromEnvironment('TONE');
    final face = tone == '' ? base : RFaceLook.fromJson({...base.toJson(), 'tone': tone == 'dark' ? by[2] : by[by.length - 3]});
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    final d = RealisticDesign(
      name: who,
      sex: sex, face: face,
      outfit: ROutfit.of(sex),
      clothes: {
        'hair': hairId,
        'top': man ? 'low_tee_star' : 'low_tank_crop',
        'bottom': man ? 'low_shorts_cutoff' : 'low_jeans_flared',
        'socks': 'none',
        'neck': 'none',
        'wrists': 'none',
        'shoes': 'low_shoe_barefoot',
      },
      colors: {if (hairC != 0) ColorChannel.hair: hairC, if (skinC != 0) ColorChannel.skin: skinC, ColorChannel.underpants: 0xFF2B2C33, ColorChannel.bra: 0xFF2B2C33},
    );
    expect(d.wear!.hair.id, hairId);
    final e = exportRealisticBody(d, faces: false);
    File('$out/$who.glb').writeAsBytesSync(e.glb);
    final m0 = await loadGltfModel(e.glb, name: who);
    const w = 860, h = 1150, bg = 0xFF9A9CA2;
    if (Platform.environment['HANDS'] != null) {
      final b = r; const w = 900, h = 700;
      final rec = ui.PictureRecorder(); final canvas = ui.Canvas(rec);
      for (final (k, (deg, x, y, sp)) in const [(90.0, 0.63, 0.94, 0.34), (270.0, 0.63, 0.94, 0.34), (60.0, 0.09, 0.1, 0.4), (90.0, 0.2, man ? 1.62 : 1.51, 0.2)].indexed) {
        final dist = sp / 2 / math.tan(9 * math.pi / 180);
        final cam = Camera(yaw: deg * math.pi / 180, pitch: -0.03, fov: 18, near: k == 1 ? dist - 0.16 : 0.02);
        cam.position = Vector3(x, y, 0) - cam.forward * dist;
        final scene = Scene(sky: 0xFF9A9CA2, fogNear: 50, fogFar: 90)..root.add(m0.node);
        final img = await b.renderImage(scene, cam, FacetLook.clean.render.copyWith(fog: false), width: w, height: h);
        canvas.drawImage(img, ui.Offset((k % 2) * 900.0, (k ~/ 2) * 700.0), ui.Paint()); b.clearCache();
      }
      final png = await (await rec.endRecording().toImage(1800, 1400)).toByteData(format: ui.ImageByteFormat.png);
      File('$out/${who}_hands.png').writeAsBytesSync(png!.buffer.asUint8List());
    }
    for (final (name, at, span) in const [('body', man ? 0.92 : 0.86, man ? 2.0 : 1.9), ('head', man ? 1.62 : 1.51, man ? 0.5 : 0.48)]) {
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)..drawColor(const ui.Color(bg), ui.BlendMode.src);
      for (final (k, deg) in const [0.0, 45.0, 90.0, 180.0].indexed) {
        const fov = 18.0;
        final cam = Camera(yaw: deg * math.pi / 180, pitch: -0.03, fov: fov, near: 0.02);
        cam.position = Vector3(0, at, 0) - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
        final scene = Scene(sky: bg, fogNear: 50, fogFar: 90)..root.add(m0.node);
        final img = await r.renderImage(scene, cam, FacetLook.clean.render.copyWith(fog: false), width: w, height: h);
        canvas.drawImage(img, ui.Offset((k % 2) * w.toDouble(), (k ~/ 2) * h.toDouble()), ui.Paint());
        r.clearCache();
      }
      final img = await rec.endRecording().toImage(w * 2, h * 2);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$out/${who}_$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
