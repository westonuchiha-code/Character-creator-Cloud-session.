/// The live vertical preview: the clip's recipe rebuilt (small) a moment
/// after each change, drawn still or played on its beat, with the song
/// only when asked.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:audio_kit/audio_kit.dart' show ClipPlayer;
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:puppet_stage/clip_api.dart' show CreatorFactory;

import '../recipe.dart';
import '../render.dart';
import 'library.dart';

class Preview extends ChangeNotifier {
  Preview({this.scale = 3, this.auto = true});

  /// The preview draws at 1/[scale] of the clip's size.
  final int scale;

  /// Rebuild by itself after changes (tools call [rebuild] instead).
  final bool auto;

  /// Creator people are built in the background and kept.
  final factory = CreatorFactory();

  ClipJob? job;
  ui.Image? image;

  /// What it is doing, or what went wrong (null: showing the clip).
  String? status;
  bool failed = false;

  bool playing = false;

  /// Play the song with the preview.
  bool sound = false;

  /// Where in the clip the picture is (seconds).
  double time = 2;

  Timer? _debounce, _tick;
  int _generation = 0;
  bool _drawing = false;
  String _last = '';
  final _clock = Stopwatch();
  ClipPlayer? _player;

  /// Rebuilds for [recipe] (a moment later, once changes settle).
  void update(Map<String, Object?> recipe) {
    final key = jsonEncode({...recipe}..remove('name'));
    if (key == _last) return;
    _last = key;
    if (!auto) return;
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => unawaited(rebuild(recipe)),
    );
  }

  Future<void> rebuild(Map<String, Object?> recipe) async {
    final gen = ++_generation;
    status = 'Setting the stage...';
    failed = false;
    notifyListeners();
    try {
      final r = Recipe.fromJson({
        ...recipe,
        'renderScale': scale,
      }, p.join(recipesDir, 'preview.json'));
      final built = await ClipJob.prepare(r, factory: factory);
      if (gen != _generation) {
        built.dispose();
        return;
      }
      job?.dispose();
      job = built;
      status = null;
      if (time > built.seconds) time = 0;
      await draw();
      if (playing) await _startSound();
    } catch (e) {
      if (gen != _generation) return;
      status = _plain(e);
      failed = true;
      notifyListeners();
    }
  }

  static String _plain(Object e) {
    if (e is FileSystemException) return '${e.message}: ${e.path ?? ''}';
    if (e is FormatException) return e.message;
    if (e is ProcessException) return 'ffmpeg could not read the song';
    return '$e';
  }

  /// Draws the frame at [time].
  Future<void> draw() async {
    final j = job;
    if (j == null || _drawing) return;
    _drawing = true;
    try {
      final i = (time * j.recipe.fps).floor().clamp(0, j.frameCount - 1);
      final px = await j.frame(i);
      final img = await _decode(px, j.renderW, j.renderH);
      if (!identical(j, job)) {
        img.dispose();
        return;
      }
      image?.dispose();
      image = img;
      notifyListeners();
    } finally {
      _drawing = false;
    }
  }

  static Future<ui.Image> _decode(Uint8List px, int w, int h) {
    final c = Completer<ui.Image>();
    ui.decodeImageFromPixels(px, w, h, ui.PixelFormat.rgba8888, c.complete);
    return c.future;
  }

  /// Plays from the start of the clip, looping.
  Future<void> play() async {
    if (playing) return;
    playing = true;
    time = 0;
    _clock
      ..reset()
      ..start();
    _tick = Timer.periodic(const Duration(milliseconds: 33), (_) {
      final j = job;
      if (j == null) return;
      var t = _clock.elapsedMicroseconds / 1e6;
      if (t >= j.seconds) {
        _clock
          ..reset()
          ..start();
        t = 0;
        unawaited(_startSound());
      }
      time = t;
      unawaited(draw());
    });
    await _startSound();
    notifyListeners();
  }

  Future<void> _startSound() async {
    final j = job;
    await _player?.stop();
    if (!sound || !playing || j == null || j.recipe.song == null) return;
    try {
      _player ??= ClipPlayer();
      final song = j.recipe.resolve(j.recipe.song!);
      if (_soundFile != song) {
        await _player!.load(File(song));
        _soundFile = song;
      }
      _clock
        ..reset()
        ..start();
      await _player!.play(from: j.recipe.start, to: j.recipe.start + j.seconds);
    } catch (_) {}
  }

  String? _soundFile;

  Future<void> stop() async {
    playing = false;
    _tick?.cancel();
    _tick = null;
    _clock.stop();
    await _player?.stop();
    time = 2;
    await draw();
    notifyListeners();
  }

  Future<void> setSound(bool on) async {
    sound = on;
    if (playing) {
      if (on) {
        await _startSound();
      } else {
        await _player?.stop();
      }
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _tick?.cancel();
    unawaited(_player?.stop());
    _player?.dispose();
    job?.dispose();
    image?.dispose();
    super.dispose();
  }
}
