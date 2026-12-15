// Portraits: head-and-shoulders face pictures of a character, one per
// basic emotion (the kind a game shows beside its dialogue box), from one
// fixed camera and light so every character and emotion lines up. A
// transparent background; the faces are character_kit's moods.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';

import 'graphics_safety.dart';
import 'render.dart' show relaxArms;

/// The camera's turn round the character (radians): square-on, a touch
/// to the side.
const portraitYaw = 0.22;

/// Bust pictures are this many times taller than wide.
const bustAspect = 1.5;

/// Portraits saved from the creator are this many pixels square.
const portraitSize = 256;

/// One emotion of a portrait set: its id (file-safe), its label, and the
/// mood that shows it (null: the face with no mood on).
class PortraitEmotion {
  const PortraitEmotion(this.id, this.label, this.mood);
  final String id, label;
  final Mood? mood;
}

/// The basic emotions a portrait set covers, each the closest mood.
const portraitEmotions = [
  PortraitEmotion('neutral', 'Neutral', null),
  PortraitEmotion('happy', 'Happy', Mood.joy),
  PortraitEmotion('laughing', 'Laughing', Mood.laughter),
  PortraitEmotion('sad', 'Sad', Mood.sadness),
  PortraitEmotion('crying', 'Crying', Mood.crying),
  PortraitEmotion('angry', 'Angry', Mood.anger),
  PortraitEmotion('surprised', 'Surprised', Mood.surprise),
  PortraitEmotion('scared', 'Scared', Mood.fear),
  PortraitEmotion('worried', 'Worried', Mood.worry),
  PortraitEmotion('disgusted', 'Disgusted', Mood.disgust),
  PortraitEmotion('embarrassed', 'Embarrassed', Mood.embarrassment),
  PortraitEmotion('determined', 'Determined', Mood.determination),
  PortraitEmotion('smirk', 'Smirk', Mood.smug),
  PortraitEmotion('wink', 'Wink', Mood.flirtyWink),
  PortraitEmotion('pout', 'Pout', Mood.pout),
  PortraitEmotion('sleepy', 'Sleepy', Mood.sleepiness),
  PortraitEmotion('excited', 'Excited', Mood.excitement),
  PortraitEmotion('thinking', 'Thinking', Mood.thinking),
];

/// The Locker name of [name]'s portrait in [e].
String portraitName(String name, PortraitEmotion e) =>
    '${name.trim().isEmpty ? 'Character' : name.trim()} - ${e.label}';

/// The camera looking at the middle of the band from [top] down to
/// [bottom] (heights in metres).
Camera portraitCamera(double top, double bottom, {double fov = 20}) {
  final span = top - bottom;
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: portraitYaw, pitch: -0.03, fov: fov);
  cam.position = Vector3(0, (top + bottom) / 2, 0) - cam.forward * dist;
  return cam;
}

/// [scene] through [cam] as a picture [w] x [h] (the sky's colour behind
/// it: transparent for a clear one); the caller disposes it. Portraits and
/// inventory icons share it.
Future<ui.Image> renderPicture(
  Renderer r,
  Scene scene,
  Camera cam,
  RenderOptions render,
  int w,
  int h,
) async {
  final rec = ui.PictureRecorder();
  r.paint(
    ui.Canvas(rec),
    ui.Size(w.toDouble(), h.toDouble()),
    scene,
    cam,
    render,
  );
  final pic = rec.endRecording();
  final img = await pic.toImage(w, h);
  pic.dispose();
  r.clearCache();
  return img;
}

/// [i] as a PNG.
Future<Uint8List> pngOf(ui.Image i) async =>
    (await i.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();

/// A built character posed for portraits.
class PortraitRig {
  PortraitRig._(this.c, this.render, this.scene, this.face, this.bust);
  final FacetCharacter c;
  final RenderOptions render;
  final Scene scene;
  final Camera face, bust;
  final _r = Renderer();

  /// [model]: [d] already built (off the UI thread); [render]: the look's
  /// own without fog unless given.
  static Future<PortraitRig> build(
    CharacterDesign d,
    FacetLook look, {
    FacetModel? model,
    RenderOptions? render,
  }) async {
    final m = model ?? FacetModel.build(d.toSpec(), look);
    final c = await GraphicsSafety.gpuWork(() => instantiateFacet(m));
    relaxArms(c, 8);
    final s = m.spec;
    final h = s.height, head = s.head.height, chin = h - head;
    final scene = Scene(
      sky: 0x00000000,
      ambient: 0xFFB4B4B8,
      sunDirection: Vector3(0.45, -0.6, -0.66),
      sunColor: 0xFF5C5A54,
      fogNear: 50,
      fogFar: 90,
    )..root.add(c.root);
    // (Tall hair and hats stay in: the top of the model, a little room
    // over it, up to a point so the face stays big.)
    final b = boundsOf(c.root);
    final top = b == null
        ? h + head * 0.12
        : (b[4] + head * 0.06).clamp(h + head * 0.12, h + head * 0.7);
    final face = portraitCamera(top, chin - head * 0.62);
    final chest = s.neckY - (s.neckY - s.hipsY) * 0.5;
    final bt = h + head * 0.14,
        mid = (bt + chest) / 2,
        half = (bt - chest) * 0.68;
    final bust = portraitCamera(mid + half, mid - half, fov: 22);
    return PortraitRig._(
      c,
      render ?? look.render.copyWith(fog: false),
      scene,
      face,
      bust,
    );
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
  Future<ui.Image> shot({required bool bust, required int w, required int h}) =>
      renderPicture(_r, scene, bust ? this.bust : face, render, w, h);

  Future<Uint8List> png(ui.Image i) => pngOf(i);

  /// The face portrait in [e], [size] pixels square, as a PNG.
  Future<Uint8List> portrait(PortraitEmotion e, {int size = portraitSize}) =>
      GraphicsSafety.gpuWork(() async {
        await setMood(e.mood);
        final img = await shot(bust: false, w: size, h: size);
        final bytes = await png(img);
        // (Never drawn on screen: safe to free at once.)
        img.dispose();
        return bytes;
      });

  void dispose() => c.dispose();
}
