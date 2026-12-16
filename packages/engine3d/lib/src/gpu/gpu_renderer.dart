import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_gpu/gpu.dart' as gpu;
import 'package:vector_math/vector_math.dart' as vm;
import 'package:vector_math/vector_math_64.dart';

import '../animation.dart';
import '../camera.dart';
import '../mesh.dart';
import '../release.dart';
import '../renderer.dart';
import '../scene.dart';
import 'shader_bundle.g.dart';

/// Draws scenes on the graphics card (Flutter GPU) with a real depth
/// buffer: meshes are uploaded once and drawn whole, with no sorting of
/// solid triangles. Lighting and fog are worked out per corner, as in the
/// Classic [Renderer]; the PS1 look's low resolution, wobble and affine
/// textures are kept.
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
/// so things lying flat on others still win; the sort-only settings (sort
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
  /// Point lights drawn at most (the shaders' limit).
  static const maxLights = 32;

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

  final _frame = _FrameState();

  /// Times this renderer sent a skinned mesh's corners to the card again
  /// (only when they moved).
  int get vertexUploads => _frame.uploads;

  /// Pictures for [renderImage] are made one at a time.
  Future<void> _offscreen = Future.value();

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
    final (color, image, depth) = _frame.nextTarget(core, iw, ih);
    final host = _frame.host ??= core.ctx.createHostBuffer();
    host.reset();
    _frame.render(core, host, color, depth, iw, ih, scene, camera, o, stats);
    _enlarge(canvas, image, iw, ih, size);
    stats
      ..drawCalls += 2
      ..width = iw
      ..height = ih
      ..ms = watch.elapsedMicroseconds / 1000;
  }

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
    _offscreen = done.future;
    try {
      await before;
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
        await core.textures.ready(core, scene.root);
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
    final depth = _frame.offscreenDepth(core, iw, ih);
    final host = _frame.offscreenHost ??= core.ctx.createHostBuffer();
    host.reset();
    _frame.render(
      core,
      host,
      color,
      depth,
      iw,
      ih,
      scene,
      camera,
      o,
      stats,
      keep: true,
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
    'eye_pos',
  ];

  final gpu.GpuContext ctx;
  final gpu.Shader vert, frag;
  late final gpu.RenderPipeline pipeline;
  late final gpu.UniformSlot frameSlot, objectSlot, fragSlot, texSlot;
  final frameAt = <String, int>{},
      objectAt = <String, int>{},
      fragAt = <String, int>{};
  late final int frameFloats, objectFloats, fragFloats;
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
/// still read it.
class _Textures {
  final _kept = LinkedHashMap<ui.Image, gpu.Texture>.identity();
  final _copying = HashMap<ui.Image, Future<void>>.identity();

  /// Kept at most (the oldest go first).
  static const maxKept = 256;

  /// Copies made of pictures the card could not use as they are, and
  /// textures waiting to be let go (for tests and logs).
  int copies = 0;
  final _late = <gpu.Texture>{};
  int get waiting => _late.length;

  /// The card's copy of [image] (null while it is being made).
  gpu.Texture? of(_Core core, ui.Image image) {
    final have = _kept[image];
    if (have != null) return have;
    if (_copying.containsKey(image)) return null;
    try {
      return _keep(image, gpu.Texture.fromImage(core.ctx, image));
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
          _keep(image, t);
        }).catchError((Object _) {}).whenComplete(() {
          if (identical(_copying[image], job)) _copying.remove(image);
        });
    _copying[image] = job;
    return null;
  }

  gpu.Texture _keep(ui.Image image, gpu.Texture t) {
    _kept[image] = t;
    while (_kept.length > maxKept) {
      final first = _kept.keys.first;
      _letGo(_kept.remove(first)!);
    }
    return t;
  }

  void _letGo(gpu.Texture t) {
    _late.add(t);
    ImageReleaser.instance.releaseLater(
      () => _late.remove(t),
      bytes: t.storageMode == gpu.StorageMode.hostVisible
          ? t.width * t.height * 4
          : 0,
    );
  }

  /// Waits until every texture under [root] is on the card.
  Future<void> ready(_Core core, Node root) async {
    final wanted = <ui.Image>{};
    root.visit(Matrix4.identity(), (node, _) {
      final t = node.material?.texture;
      if (t != null) wanted.add(t);
      for (final p in node.parts ?? const <(int, int, Surface)>[]) {
        final pt = p.$3.texture;
        if (pt != null) wanted.add(pt);
      }
    });
    for (final image in wanted) {
      if (of(core, image) != null) continue;
      final job = _copying[image];
      if (job != null) await job;
    }
  }

  /// Lets go of every copy (late).
  void releaseAll() {
    for (final t in _kept.values) {
      _letGo(t);
    }
    _kept.clear();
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
  /// at.
  Float32List? last, lastPositions, lastNormals;
  bool passing = false;
  int frame = -1;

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

  static _GpuMesh upload(gpu.GpuContext ctx, Mesh mesh) {
    final data = interleave(mesh);
    final v = ctx.createDeviceBufferWithCopy(ByteData.sublistView(data));
    final wide = mesh.vertexCount > 65535;
    final ix = wide
        ? Uint32List.fromList(mesh.indices)
        : Uint16List.fromList(mesh.indices);
    // (Index data padded to 4 bytes.)
    final bytes = ByteData((ix.lengthInBytes + 3) & ~3);
    bytes.buffer.asUint8List().setAll(0, ix.buffer.asUint8List());
    return _GpuMesh(v, ctx.createDeviceBufferWithCopy(bytes), wide)
      ..last = data
      ..lastPositions = Float32List.fromList(mesh.positions)
      ..lastNormals = Float32List.fromList(mesh.normals);
  }

  /// A skinned mesh after its bones moved: its corners go to the card
  /// again only if they changed. While they keep changing they ride
  /// with the frame's passing data ([host]); once they hold still they
  /// are put in a buffer of their own. [keep]: straight into one (a
  /// picture drawn apart from the frames on screen).
  /// True when they were sent again.
  bool refresh(
    gpu.GpuContext ctx,
    gpu.HostBuffer host,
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
    final data = interleave(mesh);
    lastPositions = Float32List.fromList(mesh.positions);
    lastNormals = Float32List.fromList(mesh.normals);
    last = data;
    if (keep) {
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

/// A part of a node waiting to be drawn.
class _Draw {
  _Draw(this.node, this.world, this.start, this.count, this.surface);
  final Node node;
  final Float32List world;
  final int start, count;
  final Surface surface;
}

/// One renderer's frames: its picture targets and per-frame buffers.
class _FrameState {
  gpu.HostBuffer? host, offscreenHost;
  final _colors = <gpu.Texture>[];
  final _images = <ui.Image>[];
  gpu.Texture? _depth, _offDepth;
  int _w = 0, _h = 0, _next = 0;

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
    _w = _h = 0;
  }

  /// The next picture target (its colour, that as an image, and depth).
  (gpu.Texture, ui.Image, gpu.Texture) nextTarget(_Core core, int w, int h) {
    if (w != _w || h != _h || _colors.length != ring) {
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
      _depth = _depthTexture(core, w, h);
      _w = w;
      _h = h;
    }
    final k = _next;
    _next = (_next + 1) % ring;
    return (_colors[k], _images[k], _depth!);
  }

  /// The depth target for pictures drawn apart ([GpuRenderer.renderImage]).
  gpu.Texture offscreenDepth(_Core core, int w, int h) {
    final d = _offDepth;
    if (d != null && d.width == w && d.height == h) return d;
    return _offDepth = _depthTexture(core, w, h);
  }

  static gpu.Texture _depthTexture(_Core core, int w, int h) =>
      core.ctx.createTexture(
        gpu.StorageMode.deviceTransient,
        w,
        h,
        format: core.ctx.defaultDepthStencilFormat,
      );

  /// Draws [scene] into [color] ([w]×[h]). [keep]: a picture drawn apart
  /// from the frames on screen (what it reads must outlast them).
  void render(
    _Core core,
    gpu.HostBuffer host,
    gpu.Texture color,
    gpu.Texture depth,
    int w,
    int h,
    Scene scene,
    Camera camera,
    RenderOptions o,
    RenderStats stats, {
    bool keep = false,
  }) {
    final frameNo = ++core.frame;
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
    final lights = _lightsFor(scene, camera);
    put('lights', [lights.length.toDouble(), o.lighting ? 1 : 0, 0, 0]);
    for (var i = 0; i < lights.length; i++) {
      final l = lights[i];
      fi.setAll(core.frameAt['light_pos']! + i * 4, [
        l.position.x,
        l.position.y,
        l.position.z,
        l.range,
      ]);
      final c = l.color;
      fi.setAll(core.frameAt['light_color']! + i * 4, [
        ((c >> 16) & 255) / 255 * l.intensity,
        ((c >> 8) & 255) / 255 * l.intensity,
        (c & 255) / 255 * l.intensity,
        1,
      ]);
    }
    final eye = camera.position;
    put('eye_pos', [eye.x, eye.y, eye.z, 1]);
    final frameView = host.emplace(ByteData.sublistView(fi));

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
        texture: color,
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
      ..bindUniform(core.frameSlot, frameView);

    final fogColor = scene.fogColor;
    final fragViews = <(bool, int, Clear?), gpu.BufferView>{};
    gpu.BufferView fragView(bool textured, int mode, Clear? c) =>
        fragViews[(textured, mode, c)] ??= host.emplace(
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
                0,
                0,
              ])
              ..setAll(core.fragAt['clear']!, [
                c?.tint ?? 0,
                c?.cover ?? 0,
                c?.edge ?? 0,
                c?.shine ?? 0,
              ]),
          ),
        );
    final sampler = gpu.SamplerOptions(
      minFilter: o.smoothTextures
          ? gpu.MinMagFilter.linear
          : gpu.MinMagFilter.nearest,
      magFilter: o.smoothTextures
          ? gpu.MinMagFilter.linear
          : gpu.MinMagFilter.nearest,
      widthAddressMode: gpu.SamplerAddressMode.repeat,
      heightAddressMode: gpu.SamplerAddressMode.repeat,
    );
    final used = <gpu.Texture>{};
    final of = Float32List(math.max(24, core.objectFloats));
    final ma = core.objectAt['model']!,
        ca = core.objectAt['color']!,
        fa = core.objectAt['flags']!;

    final horizon = scene.skyHorizon;
    if (horizon != null) {
      _drawSky(
        core,
        host,
        pass,
        fragView(false, 0, null),
        of,
        ma,
        ca,
        fa,
        scene.sky,
        horizon,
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
    gpu.BufferView? lastFrag, lastVerts, lastObject;
    _Draw? lastObjectOf;

    /// The mesh of [d] on the card, its corners bound.
    _GpuMesh bindMesh(_Draw d) {
      final mesh = d.node.mesh!;
      var gm = core.meshes[mesh];
      if (gm == null) {
        gm = core.meshes[mesh] = _GpuMesh.upload(core.ctx, mesh)
          ..frame = frameNo;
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
        lastObject = host.emplace(ByteData.sublistView(of));
        lastObjectOf = d;
        pass.bindUniform(core.objectSlot, lastObject!);
      }
      final img = mode == 3 ? null : s.texture;
      final tex = img == null ? null : core.textures.of(core, img);
      final fv = fragView(tex != null, mode, s.clear);
      if (!identical(fv, lastFrag)) {
        pass.bindUniform(core.fragSlot, fv);
        lastFrag = fv;
      }
      final t = tex ?? core.white;
      if (!identical(t, lastTex)) {
        pass.bindTexture(core.texSlot, t, sampler: sampler);
        lastTex = t;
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
      _drawClear(clear, see, view, host, pass, bindMesh, bindLook, stats);
    }
    cb.submit();
    stats.textures = used.length;
  }

  /// See-through triangles, far to near (each counts as nearer by its
  /// node's depth bias and its mesh's sort offset, as in the Classic
  /// renderer), drawn in runs of one part each: a filter multiplied into
  /// what is behind, a cover of their own colour, then their glints
  /// added. They are tested against the depth buffer but not written to
  /// it.
  static void _drawClear(
    List<_Draw> clear,
    bool seeThrough,
    Matrix4 view,
    gpu.HostBuffer host,
    gpu.RenderPass pass,
    _GpuMesh Function(_Draw) bindMesh,
    void Function(_Draw, int) bindLook,
    RenderStats stats,
  ) {
    // Each triangle's depth (camera z: more negative is farther).
    final depth = <double>[], from = <int>[], tri = <int>[];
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
      for (var t = d.start; t < d.start + d.count; t++) {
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
        depth.add(dz);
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
    var i = 0;
    while (i < order.length) {
      // A run: triangles of one part next to each other in the order.
      final di = from[order[i]];
      var j = i;
      while (j < order.length && from[order[j]] == di) {
        j++;
      }
      final d = clear[di];
      final gm = bindMesh(d);
      final idx = d.node.mesh!.indices;
      final n = (j - i) * 3;
      final ByteData bytes;
      if (gm.wide) {
        final ix = Uint32List(n);
        for (var k = i; k < j; k++) {
          final t = tri[order[k]] * 3, o = (k - i) * 3;
          ix[o] = idx[t];
          ix[o + 1] = idx[t + 1];
          ix[o + 2] = idx[t + 2];
        }
        bytes = ByteData.sublistView(ix);
      } else {
        final ix = Uint16List((n + 1) & ~1);
        for (var k = i; k < j; k++) {
          final t = tri[order[k]] * 3, o = (k - i) * 3;
          ix[o] = idx[t];
          ix[o + 1] = idx[t + 1];
          ix[o + 2] = idx[t + 2];
        }
        bytes = ByteData.sublistView(ix);
      }
      final view = host.emplace(bytes);
      pass.bindIndexBuffer(
        gpu.BufferView(
          view.buffer,
          offsetInBytes: view.offsetInBytes,
          lengthInBytes: n * (gm.wide ? 4 : 2),
        ),
        gm.wide ? gpu.IndexType.int32 : gpu.IndexType.int16,
      );
      final c = d.surface.clear!;
      for (final (mode, blend, on) in [
        (1, multiply, true),
        (4, under, seeThrough),
        (2, over, c.cover > 0.004 || c.edge > 0.004),
        (3, add, c.shine > 0.004),
      ]) {
        if (!on) continue;
        pass.setColorBlendEquation(blend);
        bindLook(d, mode);
        pass.drawIndexed(n);
        stats.drawCalls++;
      }
      stats
        ..batches += 1
        ..triangles += j - i
        ..drawn += j - i;
      i = j;
    }
  }

  /// A sky fading from [top] overhead to [horizon] at the horizon (as
  /// the Classic renderer's gradient, which stays where the horizon is as
  /// the camera tilts): a strip across the screen far away, behind
  /// everything.
  static void _drawSky(
    _Core core,
    gpu.HostBuffer host,
    gpu.RenderPass pass,
    gpu.BufferView fragView,
    Float32List of,
    int ma,
    int ca,
    int fa,
    int top,
    int horizon,
    Camera camera,
    int w,
    int h,
    double far,
    double f,
    Matrix4 view,
  ) {
    final hy = h / 2 + math.tan(camera.pitch) * f * h / 2;
    final ty = hy - h * 0.9;
    final ys = <double>{
      0,
      h.toDouble(),
      ty.clamp(0.0, h.toDouble()),
      hy.clamp(0.0, h.toDouble()),
    }.toList()..sort();
    final toWorld = Matrix4.inverted(view);
    final d = far * 0.5, aspect = w / h;
    final data = Float32List(ys.length * 2 * 12);
    for (final (i, y) in ys.indexed) {
      final k = hy == ty ? 1.0 : ((y - ty) / (hy - ty)).clamp(0.0, 1.0);
      double ch(int s) =>
          (((top >> s) & 255) +
              (((horizon >> s) & 255) - ((top >> s) & 255)) * k) /
          255;
      for (final (j, x) in [0.0, w.toDouble()].indexed) {
        final p = toWorld.transform3(
          Vector3(
            (x / w * 2 - 1) * d * aspect / f,
            (1 - y / h * 2) * d / f,
            -d,
          ),
        );
        data.setAll((i * 2 + j) * 12, [
          p.x, p.y, p.z, 0, 0, 1, 0, 0, ch(16), ch(8), ch(0), 1, //
        ]);
      }
    }
    final ix = Uint16List(((ys.length - 1) * 6 + 1) & ~1);
    for (var i = 0; i + 1 < ys.length; i++) {
      final a = i * 2;
      ix.setAll(i * 6, [a, a + 2, a + 1, a + 1, a + 2, a + 3]);
    }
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
          lengthInBytes: (ys.length - 1) * 6 * 2,
        ),
        gpu.IndexType.int16,
      )
      ..bindUniform(core.objectSlot, host.emplace(ByteData.sublistView(of)))
      ..bindUniform(core.fragSlot, fragView)
      ..bindTexture(core.texSlot, core.white)
      ..drawIndexed((ys.length - 1) * 6)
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

/// The point lights a frame draws: all of them, or the
/// [GpuRenderer.maxLights] that light the camera's surroundings most.
List<PointLight> _lightsFor(Scene scene, Camera camera) {
  final all = scene.lights;
  if (all.length <= GpuRenderer.maxLights) return all;
  final eye = camera.position;
  double reach(PointLight l) {
    final r = (l.position - eye).length / math.max(1e-6, l.range);
    return l.intensity / (1 + r * r * 4);
  }

  final ranked = [...all]..sort((a, b) => reach(b).compareTo(reach(a)));
  return ranked.sublist(0, GpuRenderer.maxLights);
}
