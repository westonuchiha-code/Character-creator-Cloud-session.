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
/// triangles. Lighting and fog are worked out per corner, as in the
/// Classic [Renderer]; the PS1 look's low resolution, wobble and affine
/// textures are kept.
///
/// Needs Impeller with Flutter GPU switched on (the app's Windows runner,
/// Android manifest or Linux runner; `flutter test --enable-impeller
/// --enable-flutter-gpu` in tests). Call [prepare] once; until it has
/// succeeded, or where Flutter GPU is not available, [paint] draws with
/// the Classic renderer it extends ([onGpu] tells which).
///
/// First version: see-through surfaces get only their tint and cover
/// (no glints), and the sort-only settings (sort groups, sort offsets)
/// are not needed and ignored. [Node.depthBias] and [Node.layer] nudge
/// depth a little, so things lying flat on others still win.
class GpuRenderer extends Renderer {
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
    if (core == null || size.isEmpty) {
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
    stats
      ..drawCalls = 0
      ..images = 0
      ..triangles = 0
      ..drawn = 0
      ..batches = 0
      ..textures = 0;
    // Device pixels per canvas unit (as the Classic renderer works it out).
    final m = canvas.getTransform();
    final s = math.max(
      1e-6,
      (math.sqrt(m[0] * m[0] + m[1] * m[1]) +
              math.sqrt(m[4] * m[4] + m[5] * m[5])) /
          2 *
          pixelRatio,
    );
    int iw, ih;
    if (o.lowRes > 0 && o.lowRes < size.height * s) {
      ih = o.lowRes;
      iw = math.max(1, (o.lowRes * size.width / size.height).round());
    } else {
      iw = math.max(1, (size.width * s).round());
      ih = math.max(1, (size.height * s).round());
    }
    _sky(canvas, size, scene, camera);
    final image = _frame.render(core, iw, ih, scene, camera, o, stats);
    canvas.drawImageRect(
      image,
      ui.Rect.fromLTWH(0, 0, iw.toDouble(), ih.toDouble()),
      ui.Offset.zero & size,
      ui.Paint()..filterQuality = ui.FilterQuality.none,
    );
    stats
      ..drawCalls += 2
      ..width = iw
      ..height = ih
      ..ms = watch.elapsedMicroseconds / 1000;
  }

  /// The sky, drawn on the canvas behind the picture (as the Classic one).
  void _sky(ui.Canvas canvas, ui.Size size, Scene scene, Camera camera) {
    final w = size.width, h = size.height;
    final horizonColor = scene.skyHorizon;
    if (horizonColor == null) {
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = ui.Color(scene.sky),
      );
      return;
    }
    final fy = 1 / math.tan(camera.fov * math.pi / 360);
    final horizon = h / 2 + math.tan(camera.pitch) * fy * h / 2;
    final top = horizon - h * 0.9;
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()
        ..shader = ui.Gradient.linear(
          ui.Offset(0, top),
          ui.Offset(0, horizon),
          [ui.Color(scene.sky), ui.Color(horizonColor)],
        ),
    );
  }

  @override
  void clearCache() {
    super.clearCache();
    _frame.clearTextures();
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
  final frameAt = <String, int>{}, objectAt = <String, int>{};
  late final int frameFloats, objectFloats, fragFloats;
  late final gpu.Texture white;

  /// Meshes on the card (static ones are uploaded once).
  final meshes = Expando<_GpuMesh>();
}

/// A mesh's vertices (position, normal, uv, colour: 12 floats each) and
/// indices on the card.
class _GpuMesh {
  _GpuMesh(this.vertices, this.indices, this.wide);
  gpu.DeviceBuffer vertices;
  final gpu.DeviceBuffer indices;

  /// 32-bit indices (else 16-bit).
  final bool wide;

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
    final v = ctx.createDeviceBufferWithCopy(
      ByteData.sublistView(interleave(mesh)),
    );
    final wide = mesh.vertexCount > 65535;
    final ix = wide
        ? Uint32List.fromList(mesh.indices)
        : Uint16List.fromList(mesh.indices);
    // (Index data padded to 4 bytes.)
    final bytes = ByteData((ix.lengthInBytes + 3) & ~3);
    bytes.buffer.asUint8List().setAll(0, ix.buffer.asUint8List());
    return _GpuMesh(v, ctx.createDeviceBufferWithCopy(bytes), wide);
  }
}

/// A part of a node waiting to be drawn.
class _Draw {
  _Draw(this.node, this.world, this.start, this.count, this.surface);
  final Node node;
  final Float32List world;
  final int start, count;
  final Surface surface;
  double distance = 0;
}

/// One renderer's frame: its picture targets and per-frame buffers.
class _FrameState {
  gpu.HostBuffer? _host;
  final _colors = <gpu.Texture>[];
  final _images = <ui.Image>[];
  gpu.Texture? _depth;
  int _w = 0, _h = 0, _next = 0;
  final _textures = Expando<gpu.Texture>();
  final _waiting = Expando<bool>();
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
    _w = _h = 0;
  }

  void clearTextures() {
    // (Expandos cannot be emptied: the cards' copies go with their
    // pictures. New pictures get new copies.)
  }

  void _targets(_Core core, int w, int h) {
    if (w == _w && h == _h && _colors.length == ring) return;
    dropTargets();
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
    _depth = core.ctx.createTexture(
      gpu.StorageMode.deviceTransient,
      w,
      h,
      format: core.ctx.defaultDepthStencilFormat,
    );
    _w = w;
    _h = h;
  }

  /// The card's copy of [image] (null while it is being made).
  gpu.Texture? _texture(_Core core, ui.Image image) {
    final have = _textures[image];
    if (have != null) return have;
    if (_waiting[image] == true) return null;
    try {
      return _textures[image] = gpu.Texture.fromImage(core.ctx, image);
    } catch (_) {
      // (Not on the card as it is: copy its pixels over.)
    }
    _waiting[image] = true;
    final w = image.width, h = image.height;
    image
        .toByteData(format: ui.ImageByteFormat.rawRgba)
        .then((data) {
          if (data == null) return;
          final t = core.ctx.createTexture(gpu.StorageMode.hostVisible, w, h)
            ..overwrite(data);
          _textures[image] = t;
        })
        .catchError((Object _) {});
    return null;
  }

  ui.Image render(
    _Core core,
    int w,
    int h,
    Scene scene,
    Camera camera,
    RenderOptions o,
    RenderStats stats,
  ) {
    _targets(core, w, h);
    final host = _host ??= core.ctx.createHostBuffer();
    host.reset();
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
    final lights = scene.lights.take(8).toList();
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
        if (surface.clear != null) {
          final dx = ws[12] - eye.x, dy = ws[13] - eye.y, dz = ws[14] - eye.z;
          d.distance = dx * dx + dy * dy + dz * dz;
          clear.add(d);
        } else {
          solid.add(d);
        }
      }
    });
    _stableSortBy(solid, (d) => d.node.layer.toDouble());
    _stableSortBy(clear, (d) => -d.distance);

    final k = _next;
    _next = (_next + 1) % ring;
    final target = gpu.RenderTarget.singleColor(
      gpu.ColorAttachment(
        texture: _colors[k],
        clearValue: vm.Vector4(0, 0, 0, 0),
      ),
      depthStencilAttachment: gpu.DepthStencilAttachment(
        texture: _depth!,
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
    final fragViews = <(bool, int, double), gpu.BufferView>{};
    gpu.BufferView fragView(bool textured, int mode, double amount) =>
        fragViews[(textured, mode, amount)] ??= host.emplace(
          ByteData.sublistView(
            Float32List(math.max(8, core.fragFloats))..setAll(0, [
              ((fogColor >> 16) & 255) / 255,
              ((fogColor >> 8) & 255) / 255,
              (fogColor & 255) / 255,
              1,
              textured ? 1 : 0,
              mode.toDouble(),
              amount,
              0,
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

    gpu.Texture? lastTex;
    gpu.BufferView? lastFrag;
    Mesh? lastMesh;
    void draw(_Draw d, int mode, double amount) {
      final node = d.node, mesh = node.mesh!, s = d.surface;
      var gm = core.meshes[mesh];
      if (gm == null) {
        gm = core.meshes[mesh] = _GpuMesh.upload(core.ctx, mesh);
      } else if (node.skin != null && !identical(lastMesh, mesh)) {
        // (Skinned: its corners moved this frame.)
        gm.vertices = core.ctx.createDeviceBufferWithCopy(
          ByteData.sublistView(_GpuMesh.interleave(mesh)),
        );
      }
      if (!identical(lastMesh, mesh)) {
        pass.bindVertexBuffer(
          gpu.BufferView(
            gm.vertices,
            offsetInBytes: 0,
            lengthInBytes: gm.vertices.sizeInBytes,
          ),
        );
        lastMesh = mesh;
      }
      final isz = gm.wide ? 4 : 2;
      pass.bindIndexBuffer(
        gpu.BufferView(
          gm.indices,
          offsetInBytes: d.start * 3 * isz,
          lengthInBytes: d.count * 3 * isz,
        ),
        gm.wide ? gpu.IndexType.int32 : gpu.IndexType.int16,
      );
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
          0,
        ]);
      pass.bindUniform(core.objectSlot, host.emplace(ByteData.sublistView(of)));
      final img = s.texture;
      final tex = img == null ? null : _texture(core, img);
      final fv = fragView(tex != null, mode, amount);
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
      pass.drawIndexed(d.count * 3);
      stats.drawCalls++;
      stats.batches++;
    }

    for (final d in solid) {
      draw(d, 0, 0);
      stats.triangles += d.count;
      stats.drawn += d.count;
    }
    if (clear.isNotEmpty) {
      pass
        ..setDepthWriteEnable(false)
        ..setColorBlendEnable(true);
      for (final d in clear) {
        final c = d.surface.clear!;
        // A filter multiplied into what shows through...
        pass.setColorBlendEquation(
          gpu.ColorBlendEquation(
            sourceColorBlendFactor: gpu.BlendFactor.zero,
            destinationColorBlendFactor: gpu.BlendFactor.sourceColor,
            sourceAlphaBlendFactor: gpu.BlendFactor.zero,
            destinationAlphaBlendFactor: gpu.BlendFactor.one,
          ),
        );
        draw(d, 1, c.tint);
        // ...and a cover of its own colour.
        if (c.cover > 0.004) {
          pass.setColorBlendEquation(gpu.ColorBlendEquation());
          draw(d, 2, c.cover);
        }
        stats.triangles += d.count;
        stats.drawn += d.count;
      }
    }
    cb.submit();
    stats.textures = used.length;
    return _images[k];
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
