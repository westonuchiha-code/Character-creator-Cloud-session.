/// The battle's effects, from vfx_kit's library: each flipbook drawn
/// once at the start (off the UI thread), then played as a sprite over
/// the spot it happens at.
library;

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart' show runInBackground;
import 'package:engine3d/engine3d.dart';
import 'package:vfx_kit/vfx_kit.dart';

/// The effects the fight uses, by what they are for.
final battleEffects = <String, VfxEffect>{
  'slash': swordSlash,
  'heavy': heavySlash,
  'punch': punchImpact,
  'kick': kickImpact,
  'bite': hitSpark,
  'thunder': lightningStrike,
  'venom': poisonHit,
  'screech': vapeWind,
  'heal': healSparkles,
  'potion': potionDrinkGlow,
  'guard': shieldBlock,
  'critical': criticalFlash,
  'cast': castCircle,
};

/// One effect's frames.
class Flipbook {
  Flipbook(this.fx, this.frames);
  final VfxEffect fx;
  final List<ui.Image> frames;
  double get length => fx.frames / fx.fps;
}

/// The size the effects' drawings are drawn at (some frames are bigger:
/// `VfxEffect.frameRoom`).
const _size = 128;

List<FxImage> _renderJob(String name) =>
    renderFrames(battleEffects[name]!, size: _size, room: true);

Future<Map<String, Flipbook>> loadEffects({bool inline = false}) async {
  final out = <String, Flipbook>{};
  final names = battleEffects.keys.toList();
  final rendered = await Future.wait([
    for (final n in names)
      inline ? Future.value(_renderJob(n)) : runInBackground(_renderJob, n),
  ]);
  for (final (i, n) in names.indexed) {
    out[n] = Flipbook(battleEffects[n]!, [
      for (final f in rendered[i]) await _image(f),
    ]);
  }
  return out;
}

Future<ui.Image> _image(FxImage f) {
  // (Pixels are handed over premultiplied.)
  final px = Uint8List.fromList(f.rgba);
  for (var i = 0; i < px.length; i += 4) {
    final a = px[i + 3];
    if (a == 255) continue;
    px[i] = px[i] * a ~/ 255;
    px[i + 1] = px[i + 1] * a ~/ 255;
    px[i + 2] = px[i + 2] * a ~/ 255;
  }
  final done = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    px,
    f.width,
    f.height,
    ui.PixelFormat.rgba8888,
    done.complete,
  );
  return done.future;
}

/// An effect playing at a spot in the field.
class EffectPlay {
  EffectPlay(this.book, this.at, {this.scale = 1, this.delay = 0});
  final Flipbook book;

  /// Where (read each frame: it may follow a fighter).
  final Vector3 Function() at;
  final double scale;
  double delay;
  double t = 0;

  bool get done => t >= book.length;

  ui.Image? get frame {
    if (delay > 0) return null;
    final i = (t * book.fx.fps).floor();
    return i < book.frames.length ? book.frames[i] : null;
  }

  void update(double dt) {
    if (delay > 0) {
      delay -= dt;
      return;
    }
    t += dt;
  }
}
