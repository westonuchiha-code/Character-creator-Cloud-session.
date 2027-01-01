import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_gpu/gpu.dart' as gpu;
import 'package:vector_math/vector_math.dart' as vm;
import 'package:vector_math/vector_math_64.dart';

import '../animation.dart';
import '../camera.dart';
import '../mesh.dart';
import '../release.dart';
import '../renderer.dart';
import '../scene.dart';
import '../sky.dart';
import 'shader_bundle.g.dart';

/// Draws scenes on the graphics card (Flutter GPU) with a real depth
/// buffer: meshes are uploaded once and drawn whole, with no sorting of
/// solid triangles. Lighting and fog are worked out per corner, as in the
/// Classic [Renderer]; the PS1 look's low resolution, wobble and affine
/// textures are kept. The clean look ([RenderOptions.clean], "Dreamcast
/// 2") adds what [RenderOptions.pixelLighting], [RenderOptions.mipmaps]
/// and [RenderOptions.antiAlias] ask for: lighting and fog per pixel
/// with up to [maxPixelLights] point lights, textures with mip levels
/// blended between them, and 4x multisampled edges.
///
/// Needs Impeller with Flutter GPU switched on (the app's Windows runner,
/// Android manifest or Linux runner; `flutter test --enable-impeller
/// --enable-flutter-gpu` in tests). Call [prepare] once; until it has
/// succeeded, or where Flutter GPU is not available, [paint] draws with
/// the Classic renderer it extends ([onGpu] tells which). With
/// [keepOrder] on it draws with the Classic one too (its sorted order is
/// what [lastOrder] reports).
///
/// See-through surfaces ([Surface.clear]) are drawn after the solid ones,
/// their triangles sorted far to near, tested against the depth buffer
/// but not written to it, in the Classic renderer's three passes (filter,
/// cover, glint). [Node.depthBias] and [Node.layer] nudge depth a little,
/// so things lying flat on others still win (a layer below 0 goes back 1 cm
/// a metre away per layer, in proportion to distance, so its order holds
/// across big ground squares; triangles reaching behind the camera are
/// clipped as any other; in the PS1 look a ground layer's snapped corner
/// takes its own plane's depth where it lands, so coplanar layers cut
/// differently keep their order far off too); the sort-only settings (sort
/// groups, slack, [Mesh.sortOffsets] of solid parts) are not needed and
/// ignored. Skinned meshes are bent on the CPU as before; their corners
/// go to the card again only when they moved. Up to [maxLights] point
/// lights (the ones that light the camera's surroundings most, when a
/// scene has more).
///
/// [paint] draws the scene into one of a few picture targets the
/// renderer takes in turn: a recorded picture of it is good until the
/// renderer has painted a few more. For pictures kept (thumbnails,
/// sheets, video frames) use [renderImage], which draws into a target of
/// its own.
class GpuRenderer extends Renderer {
  /// Point lights drawn at most (the shaders' limit) with lighting per
  /// corner, and with lighting per pixel ([RenderOptions.pixelLighting]).
  static const maxLights = 32, maxPixelLights = 64;

  /// False: every GpuRenderer draws with the Classic renderer (an app's
  /// Classic or gentle graphics setting); true again: the card.
  static bool enabled = true;

  /// Whether the last [paint] drew on the graphics card.
  bool get onGpu => _onGpu;
  bool _onGpu = false;

  /// Why the graphics card is not used (null: it is, or [prepare] has not
  /// finished yet).
  static String? get unavailableReason => _reason;
  static String? _reason;

  /// Whether Flutter GPU and the shaders are ready.
  static bool get available => _core != null;

  /// Whether the card smooths edges ([RenderOptions.antiAlias]) and gives
  /// textures mip levels ([RenderOptions.mipmaps]); without, the clean
  /// look goes without them.
  static bool get antiAliasAvailable => _core?.msaa ?? false;
  static bool get mipmapsAvailable => _core?.mips ?? false;

  static _Core? _core;
  static Future<bool>? _preparing;

  /// Sets up Flutter GPU and the shaders (once; later calls return the
  /// same answer). False where it is not available ([unavailableReason]).
  static Future<bool> prepare() => _preparing ??= _prepare();

  static Future<bool> _prepare() async {
    try {
      final ctx = gpu.gpuContext;
      final lib = await gpu.ShaderLibrary.fromBytes(
        ByteData.sublistView(base64Decode(shaderBundleBase64)),
      );
      if (lib == null) throw StateError('the shaders did not load');
      _core = _Core(ctx, lib);
      return true;
    } catch (e) {
      _reason = _short(e);
      return false;
    }
  }

  static String _short(Object e) {
    final s = '$e'.replaceFirst('Exception: ', '');
    return s.length > 160 ? '${s.substring(0, 160)}...' : s;
  }

  /// Off: every run of see-through triangles is its own draw, off the
  /// screen or not (for tests:
  /// the picture must be the same).
  @visibleForTesting
  static bool mergeClear = true;

  /// The bytes of its own copies a mesh on the card keeps in the app's
  /// memory (null: it is not on the card).
  @visibleForTesting
  static int? copyBytes(Mesh mesh) => _core?.meshes[mesh]?.copyBytes;

  final _frame = _FrameState();

  /// Times this renderer sent a skinned mesh's corners to the card again
  /// (only when they moved).
  int get vertexUploads => _frame.uploads;

  /// Pictures for [renderImage] are made one at a time: the one in the
  /// making, if any. (None: nothing to wait for. Never a ready-made
  /// finished future: one made on a clock that is not running, as a
  /// widget test's between its pumps, never answers a picture asked for
  /// in real time, and that picture waited for ever.)
  Future<void>? _offscreen;

  @override
  void paint(
    ui.Canvas canvas,
    ui.Size size,
    Scene scene,
    Camera camera,
    RenderOptions o, {
    double pixelRatio = 1,
  }) {
    final core = _core;
    if (core == null || !enabled || size.isEmpty || keepOrder) {
      _onGpu = false;
      super.paint(canvas, size, scene, camera, o, pixelRatio: pixelRatio);
      return;
    }
    try {
      _paintGpu(core, canvas, size, scene, camera, o, pixelRatio);
      _onGpu = true;
    } catch (e) {
      // (Something the card or driver refused: Classic from now on.)
      _reason = _short(e);
      _core = null;
      _onGpu = false;
      super.paint(canvas, size, scene, camera, o, pixelRatio: pixelRatio);
    }
  }

  /// The picture's size in pixels for [size] at [s] device pixels per
  /// canvas unit (the low resolution, if it is lower).
  static (int, int) _pictureSize(ui.Size size, RenderOptions o, double s) {
    if (o.lowRes > 0 && o.lowRes < size.height * s) {
      return (
        math.max(1, (o.lowRes * size.width / size.height).round()),
        o.lowRes,
      );
    }
    return (
      math.max(1, (size.width * s).round()),
      math.max(1, (size.height * s).round()),
    );
  }

  void _paintGpu(
    _Core core,
    ui.Canvas canvas,
    ui.Size size,
    Scene scene,
    Camera camera,
    RenderOptions o,
    double pixelRatio,
  ) {
    final watch = Stopwatch()..start();
    _resetStats();
    // Device pixels per canvas unit (as the Classic renderer works it out).
    final m = canvas.getTransform();
    final s = math.max(
      1e-6,
      (math.sqrt(m[0] * m[0] + m[1] * m[1]) +
              math.sqrt(m[4] * m[4] + m[5] * m[5])) /
          2 *
          pixelRatio,
    );
    final (iw, ih) = _pictureSize(size, o, s);
    final aa = o.antiAlias && core.msaa;
    final (color, image, depth, multi) = _frame.nextTarget(core, iw, ih, aa);
    _frame.render(
      core,
      _frame.host ??= _HostRing(core.ctx),
      color,
      depth,
      iw,
      ih,
      scene,
      camera,
      o,
      stats,
      multi: multi,
    );
    _enlarge(canvas, image, iw, ih, size);
    stats
      ..drawCalls += 2
      ..width = iw
      ..height = ih
      ..ms = watch.elapsedMicroseconds / 1000;
  }

  /// The bytes this renderer holds on the card for its frames' passing
  /// data (uniforms, moving corners, see-through triangles' order).
  int get frameBytes =>
      (_frame.host?.held ?? 0) + (_frame.offscreenHost?.held ?? 0);

  void _resetStats() => stats
    ..drawCalls = 0
    ..images = 0
    ..triangles = 0
    ..drawn = 0
    ..batches = 0
    ..textures = 0;

  static void _enlarge(
    ui.Canvas canvas,
    ui.Image image,
    int iw,
    int ih,
    ui.Size size,
  ) => canvas.drawImageRect(
    image,
    ui.Rect.fromLTWH(0, 0, iw.toDouble(), ih.toDouble()),
    ui.Offset.zero & size,
    ui.Paint()..filterQuality = ui.FilterQuality.none,
  );

  /// A picture of [scene] [width]×[height] pixels, drawn on the graphics
  /// card into a target of its own (thumbnails, sheets, video frames): it
  /// is the caller's to keep (and dispose). Textures still being copied to
  /// the card are waited for. Without the card, the Classic renderer's.
  @override
  Future<ui.Image> renderImage(
    Scene scene,
    Camera camera,
    RenderOptions o, {
    required int width,
    required int height,
  }) async {
    if (_core == null || !enabled || keepOrder) {
      // (Classic pictures need no turn of their own.)
      _onGpu = false;
      return super.renderImage(scene, camera, o, width: width, height: height);
    }
    final before = _offscreen;
    final done = Completer<void>();
    final turn = _offscreen = done.future;
    try {
      if (before != null) await before;
      final core = _core;
      if (core == null || !enabled) {
        _onGpu = false;
        return await super.renderImage(
          scene,
          camera,
          o,
          width: width,
          height: height,
        );
      }
      try {
        await core.textures.ready(
          core,
          scene.root,
          mipped: o.mipmaps && o.smoothTextures,
        );
        return await _renderImageGpu(core, scene, camera, o, width, height);
      } catch (e) {
        _reason = _short(e);
        _core = null;
        _onGpu = false;
        return await super.renderImage(
          scene,
          camera,
          o,
          width: width,
          height: height,
        );
      }
    } finally {
      if (identical(_offscreen, turn)) _offscreen = null;
      done.complete();
    }
  }

  Future<ui.Image> _renderImageGpu(
    _Core core,
    Scene scene,
    Camera camera,
    RenderOptions o,
    int width,
    int height,
  ) async {
    final watch = Stopwatch()..start();
    _resetStats();
    final size = ui.Size(width.toDouble(), height.toDouble());
    final (iw, ih) = _pictureSize(size, o, 1);
    final color = core.ctx.createTexture(
      gpu.StorageMode.devicePrivate,
      iw,
      ih,
      format: core.ctx.defaultColorFormat,
    );
    final aa = o.antiAlias && core.msaa;
    final (depth, multi) = _frame.offscreenDepth(core, iw, ih, aa);
    _frame.render(
      core,
      _frame.offscreenHost ??= _HostRing(core.ctx),
      color,
      depth,
      iw,
      ih,
      scene,
      camera,
      o,
      stats,
      keep: true,
      multi: multi,
    );
    final image = color.asImage();
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    _enlarge(canvas, image, iw, ih, size);
    final pic = rec.endRecording();
    stats
      ..drawCalls += 2
      ..width = iw
      ..height = ih
      ..ms = watch.elapsedMicroseconds / 1000;
    _onGpu = true;
    try {
      return await pic.toImage(width, height);
    } finally {
      releaseImage(image);
      ImageReleaser.instance.releaseLater(pic.dispose);
    }
  }

  /// Also lets go of the card's copies of textures (late: a frame being
  /// drawn may still read them).
  @override
  void clearCache() {
    super.clearCache();
    _core?.textures.releaseAll();
  }

  /// Lets go of the picture targets (they are released late, like every
  /// picture that may have been drawn).
  void dispose() => _frame.dropTargets();
}

/// Flutter GPU, the shaders and what every renderer shares.
class _Core {
  _Core(this.ctx, gpu.ShaderLibrary lib)
    : vert = lib['SceneVertex']!,
      frag = lib['SceneFragment']! {
    pipeline = ctx.createRenderPipeline(vert, frag);
    frameSlot = vert.getUniformSlot('FrameInfo');
    objectSlot = vert.getUniformSlot('ObjectInfo');
    fragSlot = frag.getUniformSlot('FragInfo');
    texSlot = frag.getUniformSlot('tex');
    for (final name in _frameMembers) {
      final at = frameSlot.getMemberOffsetInBytes(name);
      if (at == null) throw StateError('no $name in FrameInfo');
      frameAt[name] = at ~/ 4;
    }
    frameFloats = (frameSlot.sizeInBytes ?? 0) ~/ 4;
    for (final name in ['model', 'color', 'flags']) {
      objectAt[name] = objectSlot.getMemberOffsetInBytes(name)! ~/ 4;
    }
    objectFloats = (objectSlot.sizeInBytes ?? 0) ~/ 4;
    for (final name in ['fog_color', 'mode', 'clear']) {
      fragAt[name] = fragSlot.getMemberOffsetInBytes(name)! ~/ 4;
    }
    fragFloats = (fragSlot.sizeInBytes ?? 0) ~/ 4;
    lightSlot = frag.getUniformSlot('LightInfo');
    for (final name in _lightMembers) {
      final at = lightSlot.getMemberOffsetInBytes(name);
      if (at == null) throw StateError('no $name in LightInfo');
      lightAt[name] = at ~/ 4;
    }
    lightFloats = (lightSlot.sizeInBytes ?? 0) ~/ 4;
    msaa = _ask(() => ctx.doesSupportOffscreenMSAA);
    mips = _ask(() => ctx.doesSupportManuallyMippedTextures);
    white = ctx.createTexture(gpu.StorageMode.hostVisible, 1, 1)
      ..overwrite(ByteData(4)..setUint32(0, 0xFFFFFFFF));
  }

  static const _frameMembers = [
    'view_proj',
    'view',
    'ambient',
    'sun_dir',
    'sun_color',
    'fog',
    'snap',
    'lights',
    'light_pos',
    'light_color',
    'light_dir',
    'more_dir',
    'more_color',
    'rim_color',
    'rim_dir',
    'eye_pos',
  ];

  static const _lightMembers = [
    'ambient',
    'sun_dir',
    'sun_color',
    'fog',
    'lights',
    'light_pos',
    'light_color',
    'light_dir',
    'more_dir',
    'more_color',
    'rim_color',
    'rim_dir',
    'eye_pos',
  ];

  static bool _ask(bool Function() q) {
    try {
      return q();
    } catch (_) {
      return false;
    }
  }

  final gpu.GpuContext ctx;
  final gpu.Shader vert, frag;
  late final gpu.RenderPipeline pipeline;
  late final gpu.UniformSlot frameSlot, objectSlot, fragSlot, texSlot;
  late final gpu.UniformSlot lightSlot;
  final frameAt = <String, int>{},
      objectAt = <String, int>{},
      fragAt = <String, int>{},
      lightAt = <String, int>{};
  late final int frameFloats, objectFloats, fragFloats, lightFloats;

  /// Whether the card draws multisampled pictures (anti-aliasing), and
  /// samples textures whose mip levels were made here.
  late final bool msaa, mips;
  late final gpu.Texture white;

  /// Meshes on the card (static ones are uploaded once).
  final meshes = Expando<_GpuMesh>();

  /// The card's copies of textures.
  final textures = _Textures();

  /// Frames drawn (by every renderer), to update a mesh once a frame.
  int frame = 0;
}

/// The card's copy of each texture (a picture already on the card is
/// used as it is, without a copy), kept for the pictures used most
/// recently and let go late ([ImageReleaser]): a frame being drawn may
/// still read it. For the clean look a second copy with mip levels
/// (smaller and smaller halves, made here) is kept too.
class _Textures {
  final _kept = LinkedHashMap<ui.Image, gpu.Texture>.identity();
  final _copying = HashMap<ui.Image, Future<void>>.identity();
  final _mipped = LinkedHashMap<ui.Image, gpu.Texture>.identity();
  final _mipping = HashMap<ui.Image, Future<void>>.identity();

  /// Pictures whose copy with mip levels could not be made.
  final _noMips = Set<ui.Image>.identity();

  /// Kept at most (the oldest go first), of each kind.
  static const maxKept = 256;

  /// Copies made of pictures the card could not use as they are, and
  /// textures waiting to be let go (for tests and logs).
  int copies = 0;
  final _late = <gpu.Texture>{};
  int get waiting => _late.length;

  /// Copies made with mip levels.
  int mipCopies = 0;

  /// The card's copy of [image] (null while it is being made). [mipped]:
  /// the one with mip levels (the plain one until that is made); the
  /// second value tells which came back.
  (gpu.Texture?, bool) look(_Core core, ui.Image image, bool mipped) {
    if (mipped && core.mips) {
      final have = _mipped[image];
      if (have != null) return (have, have.mipLevelCount > 1);
      if (!_mipping.containsKey(image) && !_noMips.contains(image)) {
        _startMips(core, image);
      }
    }
    return (of(core, image), false);
  }

  /// The card's copy of [image] (null while it is being made).
  gpu.Texture? of(_Core core, ui.Image image) {
    final have = _kept[image];
    if (have != null) return have;
    if (_copying.containsKey(image)) return null;
    try {
      return _keep(_kept, image, gpu.Texture.fromImage(core.ctx, image));
    } catch (_) {
      // (Not on the card as it is: copy its pixels over.)
    }
    final w = image.width, h = image.height;
    late final Future<void> job;
    job =
        Future(() async {
          final data = await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          if (data == null) return;
          final t = core.ctx.createTexture(gpu.StorageMode.hostVisible, w, h)
            ..overwrite(data);
          copies++;
          _keep(_kept, image, t);
        }).catchError((Object _) {}).whenComplete(() {
          if (identical(_copying[image], job)) _copying.remove(image);
        });
    _copying[image] = job;
    return null;
  }

  /// Makes [image]'s copy with mip levels: each level half the last,
  /// every texel the average of the four under it.
  void _startMips(_Core core, ui.Image image) {
    final w = image.width, h = image.height;
    late final Future<void> job;
    job =
        Future(() async {
              final data = await image.toByteData(
                format: ui.ImageByteFormat.rawRgba,
              );
              if (data == null) return;
              final levels = gpu.Texture.fullMipCount(w, h);
              final t = core.ctx.createTexture(
                gpu.StorageMode.hostVisible,
                w,
                h,
                mipLevelCount: levels,
              );
              var px = data.buffer.asUint8List(
                data.offsetInBytes,
                data.lengthInBytes,
              );
              var lw = w, lh = h;
              t.overwrite(ByteData.sublistView(px));
              for (var level = 1; level < levels; level++) {
                final nw = math.max(1, lw >> 1), nh = math.max(1, lh >> 1);
                px = _half(px, lw, lh, nw, nh);
                t.overwrite(ByteData.sublistView(px), mipLevel: level);
                lw = nw;
                lh = nh;
              }
              mipCopies++;
              _keep(_mipped, image, t);
            })
            .catchError((Object _) {
              _noMips.add(image);
            })
            .whenComplete(() {
              if (identical(_mipping[image], job)) _mipping.remove(image);
            });
    _mipping[image] = job;
  }

  /// [src] ([w]×[h] RGBA, premultiplied) shrunk to [nw]×[nh]: each texel
  /// the average of the (up to) four under it.
  static Uint8List _half(Uint8List src, int w, int h, int nw, int nh) {
    final out = Uint8List(nw * nh * 4);
    for (var y = 0; y < nh; y++) {
      final y0 = math.min(h - 1, y * 2), y1 = math.min(h - 1, y * 2 + 1);
      for (var x = 0; x < nw; x++) {
        final x0 = math.min(w - 1, x * 2), x1 = math.min(w - 1, x * 2 + 1);
        final a = (y0 * w + x0) * 4,
            b = (y0 * w + x1) * 4,
            c = (y1 * w + x0) * 4,
            d = (y1 * w + x1) * 4;
        final o = (y * nw + x) * 4;
        for (var k = 0; k < 4; k++) {
          out[o + k] =
              (src[a + k] + src[b + k] + src[c + k] + src[d + k] + 2) >> 2;
        }
      }
    }
    return out;
  }

  gpu.Texture _keep(
    LinkedHashMap<ui.Image, gpu.Texture> kept,
    ui.Image image,
    gpu.Texture t,
  ) {
    kept[image] = t;
    while (kept.length > maxKept) {
      final first = kept.keys.first;
      _letGo(kept.remove(first)!);
    }
    return t;
  }

  void _letGo(gpu.Texture t) {
    _late.add(t);
    ImageReleaser.instance.releaseLater(
      () => _late.remove(t),
      bytes: t.storageMode == gpu.StorageMode.hostVisible
          ? t.width * t.height * (t.mipLevelCount > 1 ? 16 : 12) ~/ 3
          : 0,
    );
  }

  /// Waits until every texture under [root] is on the card ([mipped]:
  /// with its mip levels).
  Future<void> ready(_Core core, Node root, {bool mipped = false}) async {
    // (Each picture, and whether any surface draws it smooth.)
    final wanted = LinkedHashMap<ui.Image, bool>.identity();
    void want(Surface? s) {
      final t = s?.texture;
      if (t != null) wanted[t] = (wanted[t] ?? false) || !s!.crisp;
    }

    root.visit(Matrix4.identity(), (node, _) {
      want(node.material);
      for (final p in node.parts ?? const <(int, int, Surface)>[]) {
        want(p.$3);
      }
    });
    for (final MapEntry(key: image, value: smooth) in wanted.entries) {
      if (smooth && mipped && core.mips && !_noMips.contains(image)) {
        look(core, image, true);
        final job = _mipping[image];
        if (job != null) await job;
        if (_mipped.containsKey(image)) continue;
      }
      if (of(core, image) != null) continue;
      final job = _copying[image];
      if (job != null) await job;
    }
  }

  /// Lets go of every copy (late).
  void releaseAll() {
    for (final t in [..._kept.values, ..._mipped.values]) {
      _letGo(t);
    }
    _kept.clear();
    _mipped.clear();
    _noMips.clear();
  }
}

/// A mesh's vertices (position, normal, uv, colour: 12 floats each) and
/// indices on the card.
class _GpuMesh {
  _GpuMesh(this.vertices, this.indices, this.wide)
    : view = gpu.BufferView(
        vertices,
        offsetInBytes: 0,
        lengthInBytes: vertices.sizeInBytes,
      );
  gpu.DeviceBuffer vertices;
  final gpu.DeviceBuffer indices;

  /// Where its vertices are read from this frame.
  gpu.BufferView view;

  /// 32-bit indices (else 16-bit).
  final bool wide;

  /// Skinned meshes: the corners last sent (and their positions and
  /// normals, to compare), whether they went with a frame's passing data
  /// (else they lie in [vertices]), and the frame they were last looked
  /// at. A mesh drawn without a skin keeps none of these copies (null).
  Float32List? last, lastPositions, lastNormals;
  bool passing = false;
  int frame = -1;

  int get copyBytes => [
    last,
    lastPositions,
    lastNormals,
  ].fold(0, (n, list) => n + (list?.lengthInBytes ?? 0));

  static Float32List interleave(Mesh mesh) {
    final n = mesh.vertexCount;
    final out = Float32List(n * 12);
    final p = mesh.positions, nm = mesh.normals, uv = mesh.uvs;
    final c = mesh.colors;
    for (var i = 0; i < n; i++) {
      final o = i * 12;
      out[o] = p[i * 3];
      out[o + 1] = p[i * 3 + 1];
      out[o + 2] = p[i * 3 + 2];
      out[o + 3] = nm[i * 3];
      out[o + 4] = nm[i * 3 + 1];
      out[o + 5] = nm[i * 3 + 2];
      out[o + 6] = uv[i * 2];
      out[o + 7] = uv[i * 2 + 1];
      if (c == null) {
        out[o + 8] = out[o + 9] = out[o + 10] = out[o + 11] = 1;
      } else {
        final v = c[i];
        out[o + 8] = ((v >> 16) & 255) / 255;
        out[o + 9] = ((v >> 8) & 255) / 255;
        out[o + 10] = (v & 255) / 255;
        out[o + 11] = 1;
      }
    }
    return out;
  }

  /// Puts [mesh] on the card. [moves]: a skin moves it, so what was sent
  /// is kept to compare ([refresh]).
  static _GpuMesh upload(gpu.GpuContext ctx, Mesh mesh, {required bool moves}) {
    final data = interleave(mesh);
    final v = ctx.createDeviceBufferWithCopy(ByteData.sublistView(data));
    final wide = mesh.vertexCount > 65535;
    final ix = wide
        ? Uint32List.fromList(mesh.indices)
        : Uint16List.fromList(mesh.indices);
    // (Index data padded to 4 bytes.)
    final bytes = ByteData((ix.lengthInBytes + 3) & ~3);
    bytes.buffer.asUint8List().setAll(0, ix.buffer.asUint8List());
    final gm = _GpuMesh(v, ctx.createDeviceBufferWithCopy(bytes), wide);
    if (moves) gm._keep(mesh, data);
    return gm;
  }

  void _keep(Mesh mesh, Float32List data) {
    last = data;
    lastPositions = Float32List.fromList(mesh.positions);
    lastNormals = Float32List.fromList(mesh.normals);
  }

  /// A skinned mesh after its bones moved: its corners go to the card
  /// again only if they changed. While they keep changing they ride
  /// with the frame's passing data ([host]); once they hold still they
  /// are put in a buffer of their own. [keep]: straight into one (a
  /// picture drawn apart from the frames on screen); so does a mesh that
  /// got its skin after it was put on the card, the first time.
  /// True when they were sent again.
  bool refresh(
    gpu.GpuContext ctx,
    _FrameData host,
    Mesh mesh,
    int frame, {
    bool keep = false,
  }) {
    if (this.frame == frame) return false;
    this.frame = frame;
    final same =
        _same(lastPositions, mesh.positions) &&
        _same(lastNormals, mesh.normals);
    if (same) {
      // Held still: into a buffer of its own, if it rode with a frame.
      if (passing) _own(ctx, last!);
      return false;
    }
    final first = last == null;
    final data = interleave(mesh);
    _keep(mesh, data);
    if (keep || first) {
      _own(ctx, data);
    } else {
      view = host.emplace(ByteData.sublistView(data));
      passing = true;
    }
    return true;
  }

  static bool _same(Float32List? a, Float32List b) {
    if (a == null || a.length != b.length) return false;
    for (var i = 0; i < b.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _own(gpu.GpuContext ctx, Float32List data) {
    vertices = ctx.createDeviceBufferWithCopy(ByteData.sublistView(data));
    view = gpu.BufferView(
      vertices,
      offsetInBytes: 0,
      lengthInBytes: vertices.sizeInBytes,
    );
    passing = false;
  }
}

/// One frame's passing data (uniforms, moving corners, the order of
/// see-through triangles), in blocks on the card that are filled again
/// each time the frame comes round. (Flutter GPU's own HostBuffer takes a
/// new block every time a frame runs past one and never fills it again,
/// so a frame with more than a megabyte of data grew for ever; and it
/// throws when a piece starts inside a block and ends past it.)
class _FrameData {
  _FrameData(this.ctx);
  final gpu.GpuContext ctx;

  /// The usual length of a block; a piece longer than this gets a block
  /// of its own length.
  static const block = 1 << 20;

  /// Blocks a frame has not needed for this many turns are let go.
  static const keepFor = 120;

  final _blocks = <gpu.DeviceBuffer>[];
  final _lengths = <int>[], _idle = <int>[];
  int _at = 0, _offset = 0;

  /// Being read by the card: not to be written.
  int busy = 0;

  /// The bytes held on the card.
  int get held => _lengths.fold(0, (a, b) => a + b);

  /// Starts the frame again from its first block.
  void reset() {
    for (var i = _blocks.length - 1; i > 0; i--) {
      final used = i < _at || i == _at && _offset > 0;
      _idle[i] = used ? 0 : _idle[i] + 1;
      if (_idle[i] <= keepFor) continue;
      _blocks.removeAt(i);
      _lengths.removeAt(i);
      _idle.removeAt(i);
    }
    _at = 0;
    _offset = 0;
  }

  /// Puts [bytes] on the card for this frame.
  gpu.BufferView emplace(ByteData bytes) {
    final n = bytes.lengthInBytes, align = ctx.minimumUniformByteAlignment;
    var o = (_offset + align - 1) ~/ align * align;
    while (_at < _blocks.length && o + n > _lengths[_at]) {
      _at++;
      o = 0;
    }
    if (_at == _blocks.length) {
      final length = math.max(block, n);
      _blocks.add(ctx.createDeviceBuffer(gpu.StorageMode.hostVisible, length));
      _lengths.add(length);
      _idle.add(0);
    }
    final b = _blocks[_at];
    if (!b.overwrite(bytes, destinationOffsetInBytes: o)) {
      throw StateError('Could not write $n bytes at $o of ${_lengths[_at]}');
    }
    _offset = o + n;
    return gpu.BufferView(b, offsetInBytes: o, lengthInBytes: n);
  }
}

/// The frames' passing data taken in turn, never one the card may still
/// be reading: pictures drawn faster than the card draws them
/// (renderImage in a row, a sheet of figures) would have their uniforms
/// overwritten while still queued, so figures were drawn with another's
/// matrices and colours (split figures, spikes, stray shapes). Another
/// frame is added instead; frames above [usual] go again once free.
class _HostRing {
  _HostRing(this.ctx);
  final gpu.GpuContext ctx;
  static const usual = 4;
  final _frames = <_FrameData>[];
  late _FrameData _now;
  int _at = 0;

  /// The bytes held on the card by all frames.
  int get held => _frames.fold(0, (a, f) => a + f.held);

  /// The frame to fill next (its memory free).
  _FrameData next() {
    if (_frames.length > usual) {
      final extra = _frames.lastIndexWhere((f) => f.busy == 0);
      if (extra >= usual) _frames.removeAt(extra);
    }
    for (var i = 1; i <= _frames.length && _frames.length >= usual; i++) {
      final k = (_at + i) % _frames.length;
      if (_frames[k].busy > 0) continue;
      _at = k;
      return _now = _frames[k]..reset();
    }
    _frames.add(_now = _FrameData(ctx));
    _at = _frames.length - 1;
    return _now;
  }

  /// Sends [cb] (filled from [next]'s frame), which is busy until the
  /// card has done it.
  void submit(gpu.CommandBuffer cb) {
    final frame = _now..busy += 1;
    cb.submit(completionCallback: (_) => frame.busy--);
  }
}

/// A part of a node waiting to be drawn.
class _Draw {
  _Draw(this.node, this.world, this.start, this.count, this.surface);
  final Node node;
  final Float32List world;
  final int start, count;
  final Surface surface;

  /// Its uniforms on the card this frame.
  gpu.BufferView? object;
}

/// Runs of see-through triangles of one part drawn together, and where
/// on the screen they are.
class _ClearBatch {
  _ClearBatch(this.draw, this.adds);
  final int draw;

  /// It only adds light (a glow): the order of such does not matter.
  final bool adds;

  /// Each run's first and last place in the order.
  final runs = <(int, int)>[];
  double x0 = double.infinity, y0 = double.infinity;
  double x1 = double.negativeInfinity, y1 = double.negativeInfinity;

  void add(int i, int j, Float64List box) {
    runs.add((i, j));
    for (var k = i; k < j; k++) {
      x0 = math.min(x0, box[k * 4]);
      y0 = math.min(y0, box[k * 4 + 1]);
      x1 = math.max(x1, box[k * 4 + 2]);
      y1 = math.max(y1, box[k * 4 + 3]);
    }
  }

  /// Whether a triangle of the run [i] to [j] may cover one of these.
  bool meets(int i, int j, Float64List box) {
    for (var k = i; k < j; k++) {
      final a0 = box[k * 4], b0 = box[k * 4 + 1];
      final a1 = box[k * 4 + 2], b1 = box[k * 4 + 3];
      if (a0 > x1 || a1 < x0 || b0 > y1 || b1 < y0) continue;
      for (final (r, e) in runs) {
        for (var q = r; q < e; q++) {
          if (a0 <= box[q * 4 + 2] &&
              a1 >= box[q * 4] &&
              b0 <= box[q * 4 + 3] &&
              b1 >= box[q * 4 + 1]) {
            return true;
          }
        }
      }
    }
    return false;
  }
}

/// One renderer's frames: its picture targets and per-frame buffers.
class _FrameState {
  _HostRing? host, offscreenHost;
  final _colors = <gpu.Texture>[];
  final _images = <ui.Image>[];
  gpu.Texture? _depth, _offDepth;
  int _w = 0, _h = 0, _next = 0;

  /// With anti-aliasing: the multisampled colour target drawn into (and
  /// resolved into the picture target), and for pictures drawn apart.
  gpu.Texture? _multi, _offMulti;
  bool _aa = false, _offAa = false;

  /// Skinned meshes' corners sent again.
  int uploads = 0;
  final _defaultSurface = Surface(color: 0xFFC0C0C0);

  /// Picture targets kept and used in turn: the card may still be
  /// showing the last ones while the next is drawn.
  static const ring = 3;

  void dropTargets() {
    for (final i in _images) {
      releaseImage(i);
    }
    _images.clear();
    _colors.clear();
    _depth = null;
    _offDepth = null;
    _multi = null;
    _offMulti = null;
    _w = _h = 0;
  }

  /// The next picture target (its colour, that as an image, depth, and
  /// with [aa] the multisampled colour target to draw into).
  (gpu.Texture, ui.Image, gpu.Texture, gpu.Texture?) nextTarget(
    _Core core,
    int w,
    int h,
    bool aa,
  ) {
    if (w != _w || h != _h || _colors.length != ring || aa != _aa) {
      for (final i in _images) {
        releaseImage(i);
      }
      _images.clear();
      _colors.clear();
      for (var i = 0; i < ring; i++) {
        final t = core.ctx.createTexture(
          gpu.StorageMode.devicePrivate,
          w,
          h,
          format: core.ctx.defaultColorFormat,
        );
        _colors.add(t);
        _images.add(t.asImage());
      }
      _depth = _depthTexture(core, w, h, aa);
      _multi = aa ? _multiTexture(core, w, h) : null;
      _aa = aa;
      _w = w;
      _h = h;
    }
    final k = _next;
    _next = (_next + 1) % ring;
    return (_colors[k], _images[k], _depth!, _multi);
  }

  /// The depth target for pictures drawn apart ([GpuRenderer.renderImage])
  /// and, with [aa], their multisampled colour target.
  (gpu.Texture, gpu.Texture?) offscreenDepth(
    _Core core,
    int w,
    int h,
    bool aa,
  ) {
    final d = _offDepth;
    if (d == null || d.width != w || d.height != h || aa != _offAa) {
      _offDepth = _depthTexture(core, w, h, aa);
      _offMulti = aa ? _multiTexture(core, w, h) : null;
      _offAa = aa;
    }
    return (_offDepth!, _offMulti);
  }

  static gpu.Texture _depthTexture(_Core core, int w, int h, bool aa) =>
      core.ctx.createTexture(
        gpu.StorageMode.deviceTransient,
        w,
        h,
        format: core.ctx.defaultDepthStencilFormat,
        sampleCount: aa ? 4 : 1,
      );

  static gpu.Texture _multiTexture(_Core core, int w, int h) =>
      core.ctx.createTexture(
        gpu.StorageMode.deviceTransient,
        w,
        h,
        format: core.ctx.defaultColorFormat,
        sampleCount: 4,
      );

  /// Draws [scene] into [color] ([w]×[h]). [keep]: a picture drawn apart
  /// from the frames on screen (what it reads must outlast them).
  void render(
    _Core core,
    _HostRing ring,
    gpu.Texture color,
    gpu.Texture depth,
    int w,
    int h,
    Scene scene,
    Camera camera,
    RenderOptions o,
    RenderStats stats, {
    bool keep = false,
    gpu.Texture? multi,
  }) {
    final frameNo = ++core.frame;
    final host = ring.next();
    final perPixel = o.pixelLighting;
    if (_hasSkins(scene.root)) updateSkins(scene.root);

    // The frame's settings.
    final far = math.max(camera.near * 2, o.drawDistance);
    final f = 1 / math.tan(camera.fov * math.pi / 360);
    final aspect = w / h;
    final n = camera.near;
    final proj = Matrix4.zero()
      ..setEntry(0, 0, f / aspect)
      ..setEntry(1, 1, f)
      ..setEntry(2, 2, far / (n - far))
      ..setEntry(2, 3, n * far / (n - far))
      ..setEntry(3, 2, -1);
    final view = camera.view;
    final fi = Float32List(core.frameFloats);
    void put(String name, List<double> v) => fi.setAll(core.frameAt[name]!, v);
    void rgb(String name, int c, [double k = 1]) => put(name, [
      ((c >> 16) & 255) / 255 * k,
      ((c >> 8) & 255) / 255 * k,
      (c & 255) / 255 * k,
      1,
    ]);
    put('view_proj', (proj * view as Matrix4).storage);
    put('view', view.storage);
    rgb('ambient', scene.ambient);
    final sun = scene.sunDirection;
    put('sun_dir', [sun.x, sun.y, sun.z, 0]);
    rgb('sun_color', scene.sunColor);
    final fogOn = o.fog && scene.fogFar > scene.fogNear;
    put('fog', [
      math.min(scene.fogNear, far * 0.8),
      math.min(scene.fogFar, far),
      fogOn ? 1 : 0,
      0,
    ]);
    put('snap', [
      w.toDouble(),
      h.toDouble(),
      o.wobble ? o.wobbleStep : 0,
      o.wobble ? 1 : 0,
    ]);
    final lights = _lightsFor(
      scene,
      camera,
      perPixel ? GpuRenderer.maxPixelLights : GpuRenderer.maxLights,
    );
    final more = math.min(scene.moreSuns.length, Scene.maxMoreSuns);
    put('lights', [
      perPixel ? 0 : lights.length.toDouble(),
      !o.lighting
          ? 0
          : o.keepHue
          ? 2
          : 1,
      perPixel ? 1 : 0,
      more.toDouble(),
    ]);
    if (!perPixel) _putLights(fi, core.frameAt, lights);
    for (var i = 0; i < more; i++) {
      final l = scene.moreSuns[i], c = l.color;
      fi.setAll(core.frameAt['more_dir']! + i * 4, [
        l.direction.x,
        l.direction.y,
        l.direction.z,
        0,
      ]);
      fi.setAll(core.frameAt['more_color']! + i * 4, [
        ((c >> 16) & 255) / 255 * l.intensity,
        ((c >> 8) & 255) / 255 * l.intensity,
        (c & 255) / 255 * l.intensity,
        1,
      ]);
    }
    if (scene.rim case final rim?) {
      final c = rim.color, d = rim.direction;
      put('rim_color', [
        ((c >> 16) & 255) / 255 * rim.intensity,
        ((c >> 8) & 255) / 255 * rim.intensity,
        (c & 255) / 255 * rim.intensity,
        rim.power,
      ]);
      put('rim_dir', [d?.x ?? 0, d?.y ?? 0, d?.z ?? 0, d == null ? 0 : 1]);
    }
    final eye = camera.position;
    // (w: clip z at the camera, the projection's own offset: the vertex
    // shader makes its depth nudges of it.)
    put('eye_pos', [eye.x, eye.y, eye.z, n * far / (n - far)]);
    final frameView = host.emplace(ByteData.sublistView(fi));

    // The lights again for the fragment shader (lighting per pixel).
    final li = Float32List(core.lightFloats);
    void lput(String name, List<double> v) => li.setAll(core.lightAt[name]!, v);
    for (final (name, floats) in const [
      ('ambient', 4),
      ('sun_dir', 4),
      ('sun_color', 4),
      ('eye_pos', 4),
      ('more_dir', 16),
      ('more_color', 16),
      ('rim_color', 4),
      ('rim_dir', 4),
    ]) {
      final at = core.frameAt[name]!;
      lput(name, fi.sublist(at, at + floats));
    }
    final fogAt = core.frameAt['fog']!;
    lput('fog', fi.sublist(fogAt, fogAt + 4));
    lput('lights', [
      perPixel ? lights.length.toDouble() : 0,
      !o.lighting
          ? 0
          : o.keepHue
          ? 2
          : 1,
      perPixel ? 1 : 0,
      more.toDouble(),
    ]);
    if (perPixel) _putLights(li, core.lightAt, lights);
    final lightView = host.emplace(ByteData.sublistView(li));

    // What to draw: solid parts by layer, see-through ones after.
    final solid = <_Draw>[], clear = <_Draw>[];
    scene.root.visit(Matrix4.identity(), (node, world) {
      final mesh = node.mesh;
      if (mesh == null || mesh.triangleCount == 0) return;
      final ws = Float32List.fromList(world.storage);
      final parts =
          node.parts ??
          [(0, mesh.triangleCount, node.material ?? _defaultSurface)];
      for (final (start, count, surface) in parts) {
        if (count <= 0) continue;
        final d = _Draw(node, ws, start, count, surface);
        (surface.clear != null ? clear : solid).add(d);
      }
    });
    _stableSortBy(solid, (d) => d.node.layer.toDouble());

    final skyA = ((scene.sky >> 24) & 255) / 255;
    final target = gpu.RenderTarget.singleColor(
      gpu.ColorAttachment(
        texture: multi ?? color,
        resolveTexture: multi == null ? null : color,
        storeAction: multi == null
            ? gpu.StoreAction.store
            : gpu.StoreAction.multisampleResolve,
        // The sky (premultiplied); a fading one is drawn over it.
        clearValue: vm.Vector4(
          skyA * ((scene.sky >> 16) & 255) / 255,
          skyA * ((scene.sky >> 8) & 255) / 255,
          skyA * (scene.sky & 255) / 255,
          skyA,
        ),
      ),
      depthStencilAttachment: gpu.DepthStencilAttachment(
        texture: depth,
        depthClearValue: 1,
      ),
    );
    final cb = core.ctx.createCommandBuffer();
    final pass = cb.createRenderPass(target)
      ..bindPipeline(core.pipeline)
      ..setWindingOrder(gpu.WindingOrder.counterClockwise)
      ..setDepthWriteEnable(true)
      ..setDepthCompareOperation(gpu.CompareFunction.lessEqual)
      ..bindUniform(core.frameSlot, frameView)
      ..bindUniform(core.lightSlot, lightView);

    final fogColor = scene.fogColor;
    final fragViews = <(bool, bool, int, Clear?), gpu.BufferView>{};
    gpu.BufferView fragView(
      bool textured,
      int mode,
      Clear? c, {
      bool mipped = false,
    }) => fragViews[(textured, mipped, mode, c)] ??= host.emplace(
      ByteData.sublistView(
        Float32List(math.max(12, core.fragFloats))
          ..setAll(core.fragAt['fog_color']!, [
            ((fogColor >> 16) & 255) / 255,
            ((fogColor >> 8) & 255) / 255,
            (fogColor & 255) / 255,
            1,
          ])
          ..setAll(core.fragAt['mode']!, [
            textured ? 1 : 0,
            mode.toDouble(),
            mipped ? 1 : 0,
            c != null && c.glow ? 1 : 0,
          ])
          ..setAll(core.fragAt['clear']!, [
            c?.tint ?? 0,
            c?.cover ?? 0,
            c?.edge ?? 0,
            c?.shine ?? 0,
          ]),
      ),
    );
    final mipped = o.mipmaps && o.smoothTextures;
    // (Crisp surfaces: their texels as they are, in every look.)
    final crispSampler = gpu.SamplerOptions(
      widthAddressMode: gpu.SamplerAddressMode.repeat,
      heightAddressMode: gpu.SamplerAddressMode.repeat,
    );
    final sampler = gpu.SamplerOptions(
      minFilter: o.smoothTextures
          ? gpu.MinMagFilter.linear
          : gpu.MinMagFilter.nearest,
      magFilter: o.smoothTextures
          ? gpu.MinMagFilter.linear
          : gpu.MinMagFilter.nearest,
      mipFilter: mipped ? gpu.MipFilter.linear : gpu.MipFilter.nearest,
      widthAddressMode: gpu.SamplerAddressMode.repeat,
      heightAddressMode: gpu.SamplerAddressMode.repeat,
    );
    final used = <gpu.Texture>{};
    final of = Float32List(math.max(24, core.objectFloats));
    final ma = core.objectAt['model']!,
        ca = core.objectAt['color']!,
        fa = core.objectAt['flags']!;

    final horizon = scene.skyHorizon;
    if (horizon != null || scene.skyGlow != null) {
      _drawSky(
        core,
        host,
        pass,
        fragView(false, 0, null),
        of,
        ma,
        ca,
        fa,
        scene,
        camera,
        w,
        h,
        far,
        f,
        view,
      );
      stats.drawCalls++;
    }

    gpu.Texture? lastTex;
    var lastCrisp = false;
    gpu.BufferView? lastFrag, lastVerts;
    _Draw? lastObjectOf;

    /// The mesh of [d] on the card, its corners bound.
    _GpuMesh bindMesh(_Draw d) {
      final mesh = d.node.mesh!;
      var gm = core.meshes[mesh];
      if (gm == null) {
        gm = core.meshes[mesh] = _GpuMesh.upload(
          core.ctx,
          mesh,
          moves: d.node.skin != null,
        )..frame = frameNo;
      } else if (d.node.skin != null) {
        if (gm.refresh(core.ctx, host, mesh, frameNo, keep: keep)) uploads++;
      }
      if (!identical(lastVerts, gm.view)) {
        pass.bindVertexBuffer(gm.view);
        lastVerts = gm.view;
      }
      return gm;
    }

    /// Binds what [d] is drawn with in [mode] (0 solid, 1 filter,
    /// 2 cover, 3 glint).
    void bindLook(_Draw d, int mode) {
      final node = d.node, s = d.surface;
      if (!identical(lastObjectOf, d)) {
        if (d.object == null) {
          final c = s.color;
          of
            ..setAll(ma, d.world)
            ..setAll(ca, [
              ((c >> 16) & 255) / 255,
              ((c >> 8) & 255) / 255,
              (c & 255) / 255,
              1,
            ])
            ..setAll(fa, [
              s.lit ? 1 : 0,
              s.fogged ? 1 : 0,
              node.depthBias + node.layer * 0.01,
              s.clear != null ? 1 : 0,
            ]);
          d.object = host.emplace(ByteData.sublistView(of));
        }
        lastObjectOf = d;
        pass.bindUniform(core.objectSlot, d.object!);
      }
      final img = mode == 3 ? null : s.texture;
      final (tex, withMips) = img == null
          ? (null, false)
          : core.textures.look(core, img, mipped && !s.crisp);
      final fv = fragView(tex != null, mode, s.clear, mipped: withMips);
      if (!identical(fv, lastFrag)) {
        pass.bindUniform(core.fragSlot, fv);
        lastFrag = fv;
      }
      final t = tex ?? core.white;
      if (!identical(t, lastTex) || s.crisp != lastCrisp) {
        pass.bindTexture(
          core.texSlot,
          t,
          sampler: s.crisp ? crispSampler : sampler,
        );
        lastTex = t;
        lastCrisp = s.crisp;
      }
      if (tex != null) used.add(tex);
      pass.setCullMode(
        s.doubleSided ? gpu.CullMode.none : gpu.CullMode.backFace,
      );
    }

    for (final d in solid) {
      final gm = bindMesh(d);
      final isz = gm.wide ? 4 : 2;
      pass.bindIndexBuffer(
        gpu.BufferView(
          gm.indices,
          offsetInBytes: d.start * 3 * isz,
          lengthInBytes: d.count * 3 * isz,
        ),
        gm.wide ? gpu.IndexType.int32 : gpu.IndexType.int16,
      );
      bindLook(d, 0);
      pass.drawIndexed(d.count * 3);
      stats
        ..drawCalls += 1
        ..batches += 1
        ..triangles += d.count
        ..drawn += d.count;
    }

    if (clear.isNotEmpty) {
      final see = skyA < 1 || horizon != null && ((horizon >> 24) & 255) < 255;
      _drawClear(
        clear,
        see,
        view,
        f,
        w,
        h,
        2 + (o.wobble ? o.wobbleStep.toDouble() : 0),
        host,
        pass,
        bindMesh,
        bindLook,
        stats,
      );
    }
    ring.submit(cb);
    stats.textures = used.length;
  }

  /// See-through triangles, those lying on the ground ([Clear.ground])
  /// first, then far to near (each counts as nearer by its
  /// node's depth bias and its mesh's sort offset, as in the Classic
  /// renderer), drawn in runs of one part each: a filter multiplied into
  /// what is behind, a cover of their own colour, then their glints
  /// added. They are tested against the depth buffer but not written to
  /// it.
  ///
  /// A run is drawn together with an earlier one of its part when nothing
  /// between them in the order can lie over it on the screen (or both and
  /// all between only add light): the picture is the same, in far fewer
  /// draws.
  static void _drawClear(
    List<_Draw> clear,
    bool seeThrough,
    Matrix4 view,
    double f,
    int w,
    int h,
    double pad,
    _FrameData host,
    gpu.RenderPass pass,
    _GpuMesh Function(_Draw) bindMesh,
    void Function(_Draw, int) bindLook,
    RenderStats stats,
  ) {
    final multiply = gpu.ColorBlendEquation(
      sourceColorBlendFactor: gpu.BlendFactor.zero,
      destinationColorBlendFactor: gpu.BlendFactor.sourceColor,
      sourceAlphaBlendFactor: gpu.BlendFactor.zero,
      destinationAlphaBlendFactor: gpu.BlendFactor.one,
    );
    final over = gpu.ColorBlendEquation();
    // (Where the background is see-through: the filter's own colour under
    // what is there, as a multiply blend over nothing shows it.)
    final under = gpu.ColorBlendEquation(
      sourceColorBlendFactor: gpu.BlendFactor.oneMinusDestinationAlpha,
      destinationColorBlendFactor: gpu.BlendFactor.one,
      sourceAlphaBlendFactor: gpu.BlendFactor.oneMinusDestinationAlpha,
      destinationAlphaBlendFactor: gpu.BlendFactor.one,
    );
    final add = gpu.ColorBlendEquation(
      sourceColorBlendFactor: gpu.BlendFactor.one,
      destinationColorBlendFactor: gpu.BlendFactor.one,
      sourceAlphaBlendFactor: gpu.BlendFactor.one,
      destinationAlphaBlendFactor: gpu.BlendFactor.one,
    );
    final modes = [
      for (final d in clear)
        [
          // (Glowing: no filter, its colour added.)
          if (!d.surface.clear!.glow) (1, multiply),
          if (seeThrough && !d.surface.clear!.glow) (4, under),
          if (d.surface.clear!.cover > 0.004 || d.surface.clear!.edge > 0.004)
            (2, d.surface.clear!.glow ? add : over),
          if (d.surface.clear!.shine > 0.004) (3, add),
        ],
    ];
    // What is off the screen is not drawn. Between two runs of a part of
    // several passes it still parts them (their passes are not mixed).
    final skip = GpuRenderer.mergeClear;
    final parts = modes.any((m) => m.length > 1);
    // Each triangle's depth (camera z: more negative is farther).
    final depth = <double>[], from = <int>[], tri = <int>[];
    // Where each is on the screen: left, bottom, right, top, the screen
    // from -1 to 1, [pad] pixels wider all round (the PS1 look moves
    // corners by half its step); everywhere if a corner is beside or
    // behind the camera.
    final boxes = <double>[];
    final sx = f * h / w, px = pad * 2 / w, py = pad * 2 / h;
    final vs = view.storage;
    for (var di = 0; di < clear.length; di++) {
      final d = clear[di];
      final mesh = d.node.mesh!;
      final p = mesh.positions, idx = mesh.indices, so = mesh.sortOffsets;
      final ws = d.world;
      // Camera z of a point in the mesh's space: one row of view * world.
      final r0 = vs[2] * ws[0] + vs[6] * ws[1] + vs[10] * ws[2];
      final r1 = vs[2] * ws[4] + vs[6] * ws[5] + vs[10] * ws[6];
      final r2 = vs[2] * ws[8] + vs[6] * ws[9] + vs[10] * ws[10];
      final r3 = vs[2] * ws[12] + vs[6] * ws[13] + vs[10] * ws[14] + vs[14];
      final bias = d.node.depthBias;
      final m = (view * Matrix4.fromList(d.world) as Matrix4).storage;
      stats.triangles += d.count;
      // (What lies on the ground first, under all the rest.)
      final ground = d.surface.clear!.ground;
      for (var t = d.start; t < d.start + d.count; t++) {
        var x0 = double.infinity, y0 = double.infinity;
        var x1 = double.negativeInfinity, y1 = double.negativeInfinity;
        var behind = 0, cut = false;
        for (var c = 0; c < 3; c++) {
          final v = idx[t * 3 + c] * 3;
          final x = p[v], y = p[v + 1], z = p[v + 2];
          final d = -(m[2] * x + m[6] * y + m[10] * z + m[14]);
          if (d < 0.02) {
            cut = true;
            if (d < -0.02) behind++;
            continue;
          }
          final u = (m[0] * x + m[4] * y + m[8] * z + m[12]) * sx / d;
          final q = (m[1] * x + m[5] * y + m[9] * z + m[13]) * f / d;
          x0 = math.min(x0, u);
          x1 = math.max(x1, u);
          y0 = math.min(y0, q);
          y1 = math.max(y1, q);
        }
        // Behind the camera or off the screen: nothing to draw.
        var off = behind == 3;
        if (cut) {
          x0 = y0 = double.negativeInfinity;
          x1 = y1 = double.infinity;
        } else {
          off = x0 - px > 1 || x1 + px < -1 || y0 - py > 1 || y1 + py < -1;
        }
        if (off && skip) {
          if (!parts) continue;
          x0 = double.nan;
        }
        boxes
          ..add(x0 - px)
          ..add(y0 - py)
          ..add(x1 + px)
          ..add(y1 + py);
        final a = idx[t * 3] * 3,
            b = idx[t * 3 + 1] * 3,
            c = idx[t * 3 + 2] * 3;
        final x = (p[a] + p[b] + p[c]) / 3,
            y = (p[a + 1] + p[b + 1] + p[c + 1]) / 3,
            z = (p[a + 2] + p[b + 2] + p[c + 2]) / 3;
        var dz = r0 * x + r1 * y + r2 * z + r3 + bias;
        if (so != null) {
          dz += r0 * so[t * 3] + r1 * so[t * 3 + 1] + r2 * so[t * 3 + 2];
        }
        depth.add(ground ? dz - 1e9 : dz);
        from.add(di);
        tri.add(t);
      }
    }
    final order = List<int>.generate(depth.length, (i) => i)
      ..sort((x, y) {
        final c = depth[x].compareTo(depth[y]);
        return c != 0 ? c : x - y;
      });

    pass
      ..setDepthWriteEnable(false)
      ..setColorBlendEnable(true);
    // What is drawn, in order: its triangles and where they are.
    final shown = Int32List(order.length);
    final box = Float64List(order.length * 4);
    var count = 0;
    final batches = <_ClearBatch>[];
    for (var i = 0, j = 0; i < order.length; i = j) {
      // A run: triangles of one part next to each other in the order.
      final di = from[order[i]];
      final start = count;
      while (j < order.length && from[order[j]] == di) {
        final k = order[j++], o = k * 4;
        if (boxes[o].isNaN) continue;
        shown[count] = tri[k];
        box.setRange(count * 4, count * 4 + 4, boxes, o);
        count++;
      }
      if (count == start || modes[di].isEmpty) continue;
      final adds = clear[di].surface.clear!.glow;
      _ClearBatch? to;
      final stop = GpuRenderer.mergeClear
          ? math.max(0, batches.length - _lookBack)
          : 0;
      for (
        var b = batches.length - 1;
        GpuRenderer.mergeClear && b >= stop;
        b--
      ) {
        final other = batches[b];
        final free = adds && other.adds;
        if (other.draw == di && (free || modes[di].length == 1)) {
          to = other;
          break;
        }
        if (!free && other.meets(start, count, box)) break;
        if (other.draw == di) {
          to = other;
          break;
        }
      }
      if (to == null) batches.add(to = _ClearBatch(di, adds));
      to.add(start, count, box);
    }

    // The corners' order for all of them, sent once.
    var narrow = 0, wide = 0;
    final starts = <int>[], counts = <int>[];
    final meshes = [for (final d in clear) d.node.mesh!];
    for (final b in batches) {
      final n = b.runs.fold(0, (a, r) => a + r.$2 - r.$1) * 3;
      counts.add(n);
      if (meshes[b.draw].vertexCount > 65535) {
        starts.add(wide);
        wide += n;
      } else {
        starts.add(narrow);
        narrow += (n + 1) & ~1;
      }
    }
    final ix16 = Uint16List(narrow), ix32 = Uint32List(wide);
    for (var k = 0; k < batches.length; k++) {
      final b = batches[k], idx = meshes[b.draw].indices;
      final List<int> to = meshes[b.draw].vertexCount > 65535 ? ix32 : ix16;
      var o = starts[k];
      for (final (r, e) in b.runs) {
        for (var q = r; q < e; q++) {
          final t = shown[q] * 3;
          to[o++] = idx[t];
          to[o++] = idx[t + 1];
          to[o++] = idx[t + 2];
        }
      }
    }
    final view16 = narrow == 0
        ? null
        : host.emplace(ByteData.sublistView(ix16));
    final view32 = wide == 0 ? null : host.emplace(ByteData.sublistView(ix32));
    for (var k = 0; k < batches.length; k++) {
      final d = clear[batches[k].draw], n = counts[k];
      final gm = bindMesh(d);
      final size = gm.wide ? 4 : 2, all = (gm.wide ? view32 : view16)!;
      pass.bindIndexBuffer(
        gpu.BufferView(
          all.buffer,
          offsetInBytes: all.offsetInBytes + starts[k] * size,
          lengthInBytes: n * size,
        ),
        gm.wide ? gpu.IndexType.int32 : gpu.IndexType.int16,
      );
      for (final (mode, blend) in modes[batches[k].draw]) {
        pass.setColorBlendEquation(blend);
        bindLook(d, mode);
        pass.drawIndexed(n);
        stats.drawCalls++;
      }
      stats
        ..batches += 1
        ..drawn += n ~/ 3;
    }
  }

  /// How many batches back a run looks for one of its part.
  static const _lookBack = 96;

  /// A sky fading from [top] overhead to [horizon] at the horizon (as
  /// the Classic renderer's gradient, which stays where the horizon is as
  /// the camera tilts): a strip across the screen far away, behind
  /// everything.
  static void _drawSky(
    _Core core,
    _FrameData host,
    gpu.RenderPass pass,
    gpu.BufferView fragView,
    Float32List of,
    int ma,
    int ca,
    int fa,
    Scene scene,
    Camera camera,
    int w,
    int h,
    double far,
    double f,
    Matrix4 view,
  ) {
    // (The same grid as the Classic renderer's: the fade from the top
    // colour to the horizon's, and a glow if there is one.)
    final g = skyGrid(scene, camera, w, h);
    final toWorld = Matrix4.inverted(view);
    final d = far * 0.5, aspect = w / h;
    final n = g.colours.length;
    final data = Float32List(n * 12);
    for (var i = 0; i < n; i++) {
      final x = g.xy[i * 2], y = g.xy[i * 2 + 1], c = g.colours[i];
      final p = toWorld.transform3(
        Vector3((x / w * 2 - 1) * d * aspect / f, (1 - y / h * 2) * d / f, -d),
      );
      data.setAll(i * 12, [
        p.x, p.y, p.z, 0, 0, 1, 0, 0, //
        ((c >> 16) & 255) / 255, ((c >> 8) & 255) / 255, (c & 255) / 255, 1,
      ]);
    }
    final count = g.indices.length;
    final ix = Uint16List((count + 1) & ~1)..setAll(0, g.indices);
    of
      ..setAll(ma, Matrix4.identity().storage)
      ..setAll(ca, [1, 1, 1, 1])
      ..setAll(fa, [0, 0, 0, 0]);
    final verts = host.emplace(ByteData.sublistView(data));
    final index = host.emplace(ByteData.sublistView(ix));
    pass
      ..setDepthWriteEnable(false)
      ..setDepthCompareOperation(gpu.CompareFunction.always)
      ..setCullMode(gpu.CullMode.none)
      ..bindVertexBuffer(verts)
      ..bindIndexBuffer(
        gpu.BufferView(
          index.buffer,
          offsetInBytes: index.offsetInBytes,
          lengthInBytes: count * 2,
        ),
        gpu.IndexType.int16,
      )
      ..bindUniform(core.objectSlot, host.emplace(ByteData.sublistView(of)))
      ..bindUniform(core.fragSlot, fragView)
      ..bindTexture(core.texSlot, core.white)
      ..drawIndexed(count)
      ..setDepthWriteEnable(true)
      ..setDepthCompareOperation(gpu.CompareFunction.lessEqual);
  }

  static bool _hasSkins(Node n) {
    if (n.skin != null) return true;
    for (final c in n.children) {
      if (_hasSkins(c)) return true;
    }
    return false;
  }

  /// Sorts by [key] keeping the order of equal keys.
  static void _stableSortBy(List<_Draw> list, double Function(_Draw) key) {
    final keyed = [for (var i = 0; i < list.length; i++) (key(list[i]), i)];
    keyed.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2 - b.$2);
    final copy = List.of(list);
    for (var i = 0; i < keyed.length; i++) {
      list[i] = copy[keyed[i].$2];
    }
  }
}

/// Writes [lights] into a uniform block's floats [to] (its members at
/// [at]): each one's place and range, colour, and beam (a spotlight's
/// direction and cone; any other lights all round).
void _putLights(Float32List to, Map<String, int> at, List<PointLight> lights) {
  for (var i = 0; i < lights.length; i++) {
    final l = lights[i], c = l.color;
    to.setAll(at['light_pos']! + i * 4, [
      l.position.x,
      l.position.y,
      l.position.z,
      l.range,
    ]);
    final (inner, outer) = l is SpotLight ? spotCosines(l) : (-1.0, -2.0);
    to.setAll(at['light_color']! + i * 4, [
      ((c >> 16) & 255) / 255 * l.intensity,
      ((c >> 8) & 255) / 255 * l.intensity,
      (c & 255) / 255 * l.intensity,
      inner,
    ]);
    final d = l is SpotLight ? l.direction : null;
    to.setAll(at['light_dir']! + i * 4, [
      d?.x ?? 0,
      d?.y ?? 0,
      d?.z ?? 0,
      outer,
    ]);
  }
}

/// The point lights a frame draws: all of them, or the [max] that light
/// the camera's surroundings most.
List<PointLight> _lightsFor(Scene scene, Camera camera, int max) {
  final all = scene.lights;
  if (all.length <= max) return all;
  final eye = camera.position;
  double reach(PointLight l) {
    final r = (l.position - eye).length / math.max(1e-6, l.range);
    return l.intensity / (1 + r * r * 4);
  }

  final ranked = [...all]..sort((a, b) => reach(b).compareTo(reach(a)));
  return ranked.sublist(0, max);
}
