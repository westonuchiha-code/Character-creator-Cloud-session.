/// Recipe in, vertical MP4 out: builds the set and the cast (Locker
/// presets, Creator designs, .glb models, built-in people), lays the
/// dances on the song's beat, films it and pipes the frames and the song
/// through ffmpeg (H.264 + AAC).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:path/path.dart' as p;
import 'package:puppet_stage/clip_api.dart';

import 'audio.dart';
import 'export_figure.dart';
import 'exported.dart';
import 'thing_figure.dart';
import 'locker.dart';
import 'plan.dart';
import 'recipe.dart';

class ClipJob {
  ClipJob._(
    this.recipe,
    this.audio,
    this.map,
    this.movie,
    this.place,
    this.figures,
    this.dancers,
    this.renderW,
    this.renderH,
    this.overlay,
  );

  final Recipe recipe;

  /// The song, cut to the clip (null: silent).
  final Int16List? audio;
  final SongMap map;

  /// The dancers' actions and the shots.
  final Movie movie;
  final BuiltPlace place;
  final Map<Actor, Figure> figures;
  final List<Dancer> dancers;
  final int renderW, renderH;

  /// The caption, drawn once (RGBA, render size), or null.
  final Uint8List? overlay;

  final _renderer = GpuRenderer();
  final _cam = Camera();

  /// The camera of the last frame drawn.
  Camera get camera => _cam;
  final _steps = <Actor, List<Step>>{};

  /// Who each shot films, and the camera's sideways follow of them.
  final _subjects = <List<Actor>>[];
  final _anchors = <String>[];
  final _track = Vector3.zero();
  int _trackShot = -1, _lastFrame = -9;

  /// Frees the Creator people's painted faces.
  void dispose() {
    for (final f in figures.values) {
      if (f is FacetFigure) f.dispose();
      if (f is ExportFigure) f.dispose();
    }
  }

  /// Where [a]'s [joint] is on the floor plan now, against where they
  /// stand.
  Vector3 _jointOffset(Actor a, String joint) {
    final fig = figures[a]!;
    final hips = fig.root.find(joint) ?? fig.root.find('hips');
    if (hips == null) return Vector3.zero();
    Vector3? at;
    fig.root.visit(Matrix4.identity(), (n, w) {
      if (identical(n, hips)) at = w.getTranslation();
    });
    final h = at;
    if (h == null) return Vector3.zero();
    // Up and down too (a squat, a jump), half as much, from where the joint
    // sat the first time it was looked at.
    final rest = _restY.putIfAbsent((a, joint), () => h.y);
    return Vector3(h.x - a.x, (h.y - rest) * 0.5, h.z - a.z);
  }

  final _restY = <(Actor, String), double>{};

  /// Notes where the joints the camera follows sit standing still.
  void _measureRest() {
    for (final a in figures.keys) {
      for (final j in const ['head', 'chest', 'hips']) {
        _jointOffset(a, j);
      }
    }
  }

  /// Keeps the shot's dancers centred when a step carries them sideways
  /// (eased, and settled at once on a cut or a jump in time).
  void _follow(int frame, double t) {
    var shot = -1;
    final shots = movie.shots;
    for (var k = 0; k < shots.length; k++) {
      if (shots[k].time <= t + 1e-6) shot = k;
    }
    if (shot < 0 || shot >= _subjects.length) return;
    final who = _subjects[shot];
    final want = Vector3.zero();
    for (final a in who) {
      want.add(_jointOffset(a, _anchors[shot]));
    }
    want.scale(1 / who.length);
    if (shot != _trackShot || frame != _lastFrame + 1) {
      _track.setFrom(want);
    } else {
      _track.add((want - _track)..scale(0.25));
    }
    _trackShot = shot;
    _lastFrame = frame;
    _cam.position.add(_track);
  }

  int get frameCount => (seconds * recipe.fps).round();

  /// The clip's length.
  double get seconds => audio!.length / 2 / rate;

  /// Reads the song, builds the set and the cast, and plans the clip.
  static Future<ClipJob> prepare(
    Recipe r, {
    void Function(String) log = _quiet,
    CreatorFactory? factory,
  }) async {
    Int16List? clip;
    SongMap map;
    double length;
    if (r.song == null) {
      // No song: a silent clip timed to the tempo alone.
      length = math.max(1.0, r.length);
      clip = Int16List((length * rate).round() * 2);
    } else {
      final songFile = r.resolve(r.song!);
      // (The last song read is kept: the app rebuilds a clip on every change.)
      final pcm = _songPath == songFile && _song != null
          ? _song!
          : (_song = await readSong(songFile));
      _songPath = songFile;
      final available = pcm.length / 2 / rate - r.start;
      length = math.min(r.length, available);
      if (length < 1) {
        throw FormatException('The song ends before ${r.start} s');
      }
      clip = slice(pcm, r.start, length);
    }
    if (r.song == null) {
      final bpm = r.bpm ?? 120;
      map = SongMap.fromAudio(clip, bpm, offset: (r.offset ?? 0) % (60 / bpm));
    } else if (r.songMap != null) {
      final full = SongMap.fromJson(
        jsonDecode(File(r.resolve(r.songMap!)).readAsStringSync()) as Map,
      );
      // Bars of the full song that the clip covers, re-timed from its start.
      final first = ((r.start - full.offset) / full.barSeconds).ceil();
      final offset = full.timeOf(first) - r.start;
      final bars = ((length - offset) / full.barSeconds).ceil();
      map = SongMap(
        bpm: full.bpm,
        offset: offset,
        bars: full.bars.sublist(
          first.clamp(0, full.bars.length),
          (first + bars).clamp(0, full.bars.length),
        ),
      );
    } else {
      final (bpm, found) = findBeat(clip, bpm: r.bpm);
      var offset = r.offset != null ? r.offset! % (60 / bpm) : found;
      // (A beat that lands a hair before the start is on the start.)
      if (60 / bpm - offset < 0.03) offset = 0;
      map = SongMap.fromAudio(clip, bpm, offset: offset);
    }
    // The map covers whole bars; the clip is exactly [length].
    if (map.seconds < length) {
      final more = ((length - map.seconds) / map.barSeconds).ceil();
      map = SongMap(
        bpm: map.bpm,
        offset: map.offset,
        bars: [
          ...map.bars,
          for (var i = 0; i < more; i++)
            map.bars.isEmpty ? const BarInfo('outro') : map.bars.last,
        ],
      );
    }
    log(
      '${p.basename(r.path)}: ${length.toStringAsFixed(1)} s, '
      '${map.bpm.toStringAsFixed(1)} BPM, first beat '
      '${map.offset.toStringAsFixed(2)} s',
    );

    final set = StageSet.values.where((s) => s.name == r.set).firstOrNull;
    if (set == null) {
      throw FormatException(
        'set: "${r.set}" is not one of '
        '${StageSet.values.map((s) => s.name).join(', ')}',
      );
    }
    final place = await buildPlace(Place(set: set));
    factory ??= CreatorFactory(inline: true);
    final locker = Locker(r.locker == null ? null : r.resolve(r.locker!));
    final spots = lineUp(r.cast.length);
    final figures = <Actor, Figure>{};
    final dancers = <Dancer>[];
    for (final (i, c) in r.cast.indexed) {
      final (x, z) = spots[i];
      final (actor, fig, height) = await castMember(
        c,
        r.resolve,
        locker,
        factory,
        x,
        z,
        clean: r.clean,
      );
      place.scene.root.add(fig.root);
      figures[actor] = fig;
      dancers.add((actor: actor, height: height, dances: c.dances));
      log('  ${actor.name}: ${height.toStringAsFixed(2)} m');
    }
    final planner = ClipPlanner(map, r)
      ..figures = figures
      ..choreograph(dancers);
    final rw = r.width ~/ r.renderScale, rh = r.height ~/ r.renderScale;
    final cap = r.caption;
    final overlay = cap == null
        ? null
        : await captionOverlay(cap, rw, rh, r.width / rw);
    if (overlay != null) {
      // The rows the words cover, plus a little air: shots keep them clear.
      var first = rh, last = -1;
      for (var y = 0; y < rh; y++) {
        for (var x = 0; x < rw; x++) {
          if (overlay[(y * rw + x) * 4 + 3] != 0) {
            first = math.min(first, y);
            last = y;
            break;
          }
        }
      }
      if (last >= 0) {
        if (first < rh / 2) {
          planner.top = (last / rh + 0.02).clamp(0.0, 0.5);
        } else {
          planner.bottom = (1 - first / rh + 0.02).clamp(0.0, 0.5);
        }
      }
    }
    final movie = Movie(
      actors: [for (final d in dancers) d.actor],
      shots: planner.shoot(dancers, rw.toDouble(), rh.toDouble()),
    );
    for (final e in figures.entries) {
      final f = e.value;
      if (f is FacetFigure) await f.prepare(facesOf(e.key));
    }
    log(
      '  ${movie.shots.length} shots; dances: '
      '${dancers.first.actor.actions.map((a) => a.move).toSet().join(', ')}',
    );
    return ClipJob._(
        r,
        clip,
        map,
        movie,
        place,
        figures,
        dancers,
        rw,
        rh,
        overlay,
      )
      .._subjects.addAll(planner.subjects)
      .._anchors.addAll(planner.anchors)
      .._measureRest();
  }

  /// The picture at frame [i] as RGBA bytes ([renderW] x [renderH]).
  Future<Uint8List> frame(int i) async {
    final t = i / recipe.fps;
    for (final e in figures.entries) {
      final a = e.key;
      final st = stateAt(a, t, _steps[a] ??= plan(a));
      e.value.show(st, groundY: place.ground(st.x, st.z), now: t);
    }
    cameraAt(movie, t, _cam);
    _follow(i, t);
    final fx = cameraFx(map, recipe.camera, t);
    _cam
      ..fov *= fx.fov
      ..yaw += fx.yaw
      ..pitch += fx.pitch
      ..position.y += fx.dy;
    final out = await paintFrame(
      _renderer,
      place,
      _cam,
      renderW,
      renderH,
      clean: recipe.clean,
      film: recipe.film,
      frame: i,
    );
    if (overlay case final o?) blendOverlay(out, o);
    return out;
  }

  /// Renders the whole clip to the recipe's MP4.
  ///
  /// [progress] hears 0..1 as frames go out; [cancelled] stops it early
  /// (nothing is written then, and null comes back).
  Future<File?> render({
    void Function(String) log = _quiet,
    void Function(double)? progress,
    bool Function()? cancelled,
  }) async {
    final tmp = Directory.systemTemp.createTempSync('clip_render');
    try {
      // The song only times the clip; it goes into the file when asked.
      final withSound = recipe.audio && recipe.song != null;
      final wav = p.join(tmp.path, 'song.wav');
      if (withSound) writeWav(wav, audio!);
      return await encodeVideo(
        out: recipe.resolve(recipe.out),
        count: frameCount,
        frame: frame,
        width: renderW,
        height: renderH,
        outWidth: recipe.width,
        outHeight: recipe.height,
        fps: recipe.fps,
        clean: recipe.clean,
        wav: withSound ? wav : null,
        log: log,
        progress: progress,
        cancelled: cancelled,
      );
    } finally {
      tmp.deleteSync(recursive: true);
    }
  }
}

/// Pipes [count] frames ([frame] gives each as RGBA, [width] x [height])
/// through ffmpeg into the H.264 MP4 [out], scaled to [outWidth] x
/// [outHeight], with the song in [wav] if given (else silent), at x264's
/// quality [crf] (18: near lossless; higher: smaller files).
/// [progress] hears 0..1; [cancelled] stops it early (nothing is written
/// then, and null comes back).
Future<File?> encodeVideo({
  required String out,
  required int count,
  required Future<Uint8List> Function(int) frame,
  required int width,
  required int height,
  required int outWidth,
  required int outHeight,
  required int fps,
  bool clean = false,
  String? wav,
  int crf = 18,
  void Function(String) log = _quiet,
  void Function(double)? progress,
  bool Function()? cancelled,
}) async {
  Directory(p.dirname(out)).createSync(recursive: true);
  final withSound = wav != null;
  final scaled = width != outWidth || height != outHeight;
  final proc = await Process.start(ffmpeg, [
    '-hide_banner', '-loglevel', 'error', '-y', //
    '-f', 'rawvideo', '-pix_fmt', 'rgba',
    '-s', '${width}x$height', '-r', '$fps', '-i', '-',
    if (withSound) ...['-i', wav],
    if (scaled) ...[
      '-vf',
      'scale=$outWidth:$outHeight:flags=${clean ? 'bicubic' : 'neighbor'}',
    ],
    '-c:v', 'libx264', '-preset', 'medium', '-crf', '$crf',
    '-pix_fmt', 'yuv420p',
    if (withSound) ...['-c:a', 'aac', '-b:a', '192k', '-shortest'] else '-an',
    '-movflags', '+faststart', out,
  ]);
  final errors = StringBuffer();
  final err = proc.stderr.transform(utf8.decoder).listen(errors.write);
  final watch = Stopwatch()..start();
  try {
    for (var i = 0; i < count; i++) {
      if (cancelled?.call() ?? false) {
        proc.kill();
        await proc.exitCode;
        await err.cancel();
        final partial = File(out);
        if (partial.existsSync()) partial.deleteSync();
        return null;
      }
      proc.stdin.add(await frame(i));
      await proc.stdin.flush();
      progress?.call((i + 1) / count);
      if (i % (fps * 5) == 0 && i > 0) {
        log(
          '  frame $i/$count (${(watch.elapsedMilliseconds / i).round()} ms '
          'a frame)',
        );
      }
    }
    await proc.stdin.close();
  } catch (_) {
    proc.kill();
    rethrow;
  }
  final code = await proc.exitCode;
  await err.cancel();
  if (code != 0) {
    throw ProcessException(ffmpeg, const [], '$errors', code);
  }
  log(
    '  wrote $out (${(watch.elapsedMilliseconds / 1000).toStringAsFixed(0)} '
    's)',
  );
  return File(out);
}

/// One person from a recipe: the actor, their figure and their height.
/// [resolve] finds a file named in the recipe.
Future<(Actor, Figure, double)> castMember(
  CastEntry c,
  String Function(String) resolve,
  Locker locker,
  CreatorFactory factory,
  double x,
  double z, {
  bool clean = false,
}) async {
  if (c.glb != null) {
    final file = locker.model(c.glb!) ?? resolve(c.glb!);
    if (!File(file).existsSync()) {
      throw FileSystemException('No .glb model "${c.glb}"', file);
    }
    final bytes = File(file).readAsBytesSync();
    if (isCharacterGlb(bytes)) {
      // A Character Creator export: played from the file, as a game would.
      final name = c.name ?? glbName(bytes) ?? c.label;
      final fig = await exportFigure(
        bytes,
        name: name,
        file: file,
        gear: c.gear == null
            ? null
            : [
                for (final g in c.gear!)
                  (
                    glb: File(locker.model(g.file) ?? resolve(g.file))
                        .readAsBytesSync(),
                    on: g.on,
                  ),
              ],
      );
      final a = Actor(
        kind: Kind.man,
        name: name,
        model: ModelRef(p.basenameWithoutExtension(file), 'glb', c.label),
        x: x,
        z: z,
      )..mood = c.mood;
      return (a, fig, fig.rig.hipsY / 0.54);
    }
    final kind = exportKind(bytes);
    if (kind != null) {
      // Another creator's export (a car, ride, item, weapon, vehicle or
      // monster), as its file has it.
      return _thing(bytes, c, x, z, p.basenameWithoutExtension(file));
    }
    final size = c.size ?? glbHeight(bytes) ?? 1.75;
    final fig = await loadModelFigure(
      bytes,
      'glb',
      height: size,
      turn: c.turn,
      ownWalk: false,
      name: c.label,
    );
    if (!fig.humanoid) {
      throw FormatException(
        '${c.label}: the model has no skeleton Puppet Stage can drive',
      );
    }
    final a = Actor(
      kind: Kind.man,
      name: c.name ?? glbName(bytes) ?? c.label,
      model: ModelRef(p.basenameWithoutExtension(file), 'glb', c.label),
      size: size,
      turn: c.turn,
      ownWalk: false,
      x: x,
      z: z,
    );
    return (a, fig, size);
  }
  if (c.preset != null || c.design != null) {
    final file = c.preset != null
        ? locker.preset(c.preset!) ?? resolve(c.preset!)
        : resolve(c.design!);
    if (!File(file).existsSync()) {
      throw FileSystemException('No Creator design "${c.label}"', file);
    }
    final raw = File(file).readAsBytesSync();
    final read = readCreatorPreset(raw);
    if (read == null || read.$1 != CreatorKind.character) {
      // Another creator's design: made into its export in memory, as
      // its creator's Export menu makes it.
      final glb = await thingExport(
        raw,
        exportLook(clean: clean),
        inline: factory.inline,
      );
      if (glb == null) {
        throw FormatException('${c.label}: not a design the creators make');
      }
      return _thing(glb, c, x, z, p.basenameWithoutExtension(file));
    }
    final a = creatorActor(read.$1, read.$2, x: x, z: z)..mood = c.mood;
    if (c.name != null) a.name = c.name!;
    // Made into its export in memory (the Creator's own "all moves"
    // .glb) and played from that, as any game would play it: every
    // Creator move, its faces and its gear.
    final ExportFigure fig;
    try {
      final glb = await exportCharacter(
        read.$2,
        exportLook(clean: clean),
        inline: factory.inline,
      );
      fig = await exportFigure(glb, name: a.name);
    } catch (e) {
      // (Shuffled people are all saved as "Juno": say which file it is.)
      final id = p.basenameWithoutExtension(file);
      throw FormatException(
        '${c.label} (preset ${c.preset != null && c.preset != id ? '"${c.preset}", ' : ''}id $id): $e',
      );
    }
    return (a, fig, fig.rig.hipsY / 0.54);
  }
  final kind = Kind.values.where((k) => k.name == c.kind).firstOrNull;
  if (kind == null) {
    throw FormatException(
      'kind: "${c.kind}" is not one of '
      '${Kind.values.map((k) => k.name).join(', ')}',
    );
  }
  final a = Actor(kind: kind, name: c.name ?? kind.label, x: x, z: z);
  final fig = builtFigure(a);
  return (a, fig, (fig.rig?.hipsY ?? 0.95) / 0.54);
}

Future<(Actor, Figure, double)> _thing(
  Uint8List glb,
  CastEntry c,
  double x,
  double z,
  String id,
) async {
  final fig = await ThingFigure.load(glb, name: c.label);
  final a = Actor(
    kind: Kind.man,
    name: c.name ?? c.label,
    model: ModelRef(id, 'glb', c.label),
    x: x,
    z: z,
  );
  return (a, fig, fig.size.length > 1 ? fig.size[1] : 1.0);
}

/// One picture of [place] through [cam] as RGBA bytes ([w] x [h]): the
/// PS1 look (or [clean]), then the [film] look (frame [frame] of it).
Future<Uint8List> paintFrame(
  Renderer renderer,
  BuiltPlace place,
  Camera cam,
  int w,
  int h, {
  bool clean = false,
  String? film,
  int frame = 0,
}) async {
  place.follow(cam);
  await GpuRenderer.prepare();
  final image = await renderer.renderImage(
    place.scene,
    cam,
    clean ? RenderOptions.clean : RenderOptions(lowRes: math.max(240, h ~/ 4)),
    width: w,
    height: h,
  );
  final data = (await image.toByteData())!.buffer.asUint8List();
  image.dispose();
  final look = film == null ? null : FilmLook.presets[film];
  var out = data;
  if (look != null && !look.isNone) {
    final px = Uint32List(w * h);
    for (var k = 0; k < px.length; k++) {
      px[k] =
          0xFF000000 |
          (data[k * 4] << 16) |
          (data[k * 4 + 1] << 8) |
          data[k * 4 + 2];
    }
    final looked = applyLook(px, w, h, look, frame);
    out = Uint8List(px.length * 4);
    for (var k = 0; k < px.length; k++) {
      final v = looked[k];
      out[k * 4] = (v >> 16) & 0xFF;
      out[k * 4 + 1] = (v >> 8) & 0xFF;
      out[k * 4 + 2] = v & 0xFF;
      out[k * 4 + 3] = 255;
    }
  }
  return out;
}

void _quiet(String _) {}

String? _songPath;
Int16List? _song;

bool _fontLoaded = false;

/// A real font for captions (tests start with a placeholder font).
Future<void> _loadFont() async {
  if (_fontLoaded) return;
  final candidates = [
    Platform.environment['CLIP_FONT'],
    r'C:\Windows\Fonts\arialbd.ttf',
    r'C:\Windows\Fonts\segoeuib.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
    '/system/fonts/Roboto-Bold.ttf',
  ].whereType<String>();
  for (final f in candidates) {
    if (!File(f).existsSync()) continue;
    final l = FontLoader('ClipCaption')
      ..addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    await l.load();
    _fontLoaded = true;
    return;
  }
}

/// Lays [over] (premultiplied RGBA) on the picture [out].
void blendOverlay(Uint8List out, Uint8List over) {
  for (var k = 0; k < over.length; k += 4) {
    final al = over[k + 3];
    if (al == 0) continue;
    for (var c = 0; c < 3; c++) {
      out[k + c] = (over[k + c] + out[k + c] * (255 - al) / 255).round();
    }
  }
}

/// The caption, white with a dark outline, as premultiplied RGBA.
Future<Uint8List> captionOverlay(Caption c, int w, int h, double scale) async {
  await _loadFont();
  final size = c.size / scale;
  ui.Paragraph para(ui.Paint paint) {
    final b =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(
              textAlign: ui.TextAlign.center,
              fontFamily: 'ClipCaption',
              fontSize: size,
              fontWeight: ui.FontWeight.w700,
              maxLines: 4,
            ),
          )
          ..pushStyle(ui.TextStyle(foreground: paint))
          ..addText(c.text);
    return b.build()..layout(ui.ParagraphConstraints(width: w * 0.86));
  }

  final stroke = para(
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = size * 0.16
      ..strokeJoin = ui.StrokeJoin.round
      ..color = const ui.Color(0xFF101014),
  );
  final fill = para(ui.Paint()..color = const ui.Color(0xFFFFFFFF));
  final y = switch (c.at) {
    'bottom' => h * 0.80 - fill.height,
    'middle' => (h - fill.height) / 2,
    _ => h * 0.05,
  };
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  final at = ui.Offset(w * 0.07, y);
  canvas
    ..drawParagraph(stroke, at)
    ..drawParagraph(fill, at);
  final img = await rec.endRecording().toImage(w, h);
  final data = (await img.toByteData())!.buffer.asUint8List();
  img.dispose();
  return data;
}
