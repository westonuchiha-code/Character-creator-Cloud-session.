// The portrait renderer behind tool/portraits_test.dart: one head-and-
// shoulders face and one bust (to mid-chest) of a character in a mood, on
// a transparent background, from one fixed camera and light so every
// character and mood lines up in a dialogue box or menu.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';

/// The camera's turn round the character (radians): square-on, a touch
/// to the side.
const portraitYaw = 0.22;

/// Bust pictures are this many times taller than wide.
const bustAspect = 1.5;

/// Finds a character: a design JSON file, a Locker preset name, or one of
/// the origins (Juno, Kei, Bo). Returns the design and a file-safe name.
(CharacterDesign, String) findCharacter(String ref, {String? lockerDir}) {
  final file = File(ref);
  if (ref.isNotEmpty && file.existsSync()) {
    final d = CharacterDesign.fromJson(jsonDecode(file.readAsStringSync()));
    return (d, file.uri.pathSegments.last.split('.').first);
  }
  for (final d in facetBaseDesigns) {
    if (d.name.toLowerCase() == ref.toLowerCase()) return (d, d.name);
  }
  final root =
      lockerDir ??
      '${Platform.environment['USERPROFILE'] ?? Platform.environment['HOME']}'
          '/Documents/Asset Locker';
  final presets = Directory('$root/Presets');
  if (presets.existsSync()) {
    for (final f in presets.listSync().whereType<File>()) {
      if (!f.path.endsWith('.info.json')) continue;
      final info = jsonDecode(f.readAsStringSync());
      if (info is! Map ||
          info['name'].toString().toLowerCase() != ref.toLowerCase()) {
        continue;
      }
      final data = File(f.path.replaceFirst('.info.json', '.json'));
      if (!data.existsSync()) continue;
      try {
        final d = CharacterDesign.fromJson(jsonDecode(data.readAsStringSync()));
        return (d, info['name'].toString());
      } on FormatException {
        continue; // (a preset that is not a character)
      }
    }
  }
  throw ArgumentError('No character "$ref": not a file, an origin or a preset');
}

/// The camera looking at the middle of the band from [top] down to
/// [bottom] (heights in metres).
Camera portraitCamera(double top, double bottom, {double fov = 20}) {
  final span = top - bottom;
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: portraitYaw, pitch: -0.03, fov: fov);
  cam.position = Vector3(0, (top + bottom) / 2, 0) - cam.forward * dist;
  return cam;
}

/// A built character posed for portraits.
class PortraitRig {
  PortraitRig._(this.c, this.look, this.scene, this.face, this.bust);
  final FacetCharacter c;
  final FacetLook look;
  final Scene scene;
  final Camera face, bust;
  final _r = Renderer();

  static Future<PortraitRig> build(CharacterDesign d, FacetLook look) async {
    final model = FacetModel.build(d.toSpec(), look);
    final c = await instantiateFacet(model);
    relaxArms(c, 8);
    final s = model.spec;
    final h = s.height, head = s.head.height, chin = h - head;
    final scene = Scene(
      sky: 0x00000000,
      ambient: 0xFFB4B4B8,
      sunDirection: Vector3(0.45, -0.6, -0.66),
      sunColor: 0xFF5C5A54,
      fogNear: 50,
      fogFar: 90,
    )..root.add(c.root);
    final face = portraitCamera(h + head * 0.12, chin - head * 0.62);
    final chest = s.neckY - (s.neckY - s.hipsY) * 0.5;
    final bt = h + head * 0.14, mid = (bt + chest) / 2, half = (bt - chest) * 0.68;
    final bust = portraitCamera(mid + half, mid - half, fov: 22);
    return PortraitRig._(c, look, scene, face, bust);
  }

  /// [m] null: no mood on.
  Future<void> setMood(Mood? m) async {
    if (m == null) {
      c.setFace(FacetFace.neutral);
    } else {
      await c.setFaceState(FaceState.mood(m));
    }
  }

  /// A picture [w] x [h]; the caller disposes it.
  Future<ui.Image> shot({
    required bool bust,
    required int w,
    required int h,
  }) async {
    final rec = ui.PictureRecorder();
    _r.paint(
      ui.Canvas(rec),
      ui.Size(w.toDouble(), h.toDouble()),
      scene,
      bust ? this.bust : face,
      look.render.copyWith(fog: false),
    );
    final pic = rec.endRecording();
    final img = await pic.toImage(w, h);
    pic.dispose();
    _r.clearCache();
    return img;
  }

  Future<List<int>> png(ui.Image i) async =>
      (await i.toByteData(format: ui.ImageByteFormat.png))!.buffer
          .asUint8List();

  void dispose() => c.dispose();
}
