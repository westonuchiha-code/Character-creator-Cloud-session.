import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:vector_math/vector_math_64.dart';

import 'animation.dart';
import 'camera.dart';
import 'mesh.dart';
import 'release.dart';
import 'scene.dart';
import 'sky.dart';

/// How the picture is made. The default is the PS1 look: low internal
/// resolution, vertices snapped to whole pixels (the wobble), unfiltered
/// textures, fog.
class RenderOptions {
  const RenderOptions({
    this.lowRes = 240,
    this.wobble = true,
    this.fog = true,
    this.drawDistance = 40,
    this.lighting = true,
    this.smoothTextures = false,
    this.wobbleStep = 1,
    this.pixelLighting = false,
    this.mipmaps = false,
    this.antiAlias = false,
    this.keepHue = false,
  });

  /// The clean look, "Dreamcast 2" (past the PS2, short of the PS3): full
  /// resolution, steady vertices, perspective-correct filtered textures
  /// with mip levels, lighting and fog worked out per pixel with more
  /// point lights, anti-aliased edges. Still low-end: no PBR. The last
  /// three are the graphics card's (`GpuRenderer`); the Classic renderer
  /// draws it as before (full resolution, steady, filtered).
  static const clean = RenderOptions(
    lowRes: 0,
    wobble: false,
    smoothTextures: true,
    drawDistance: 120,
    pixelLighting: true,
    mipmaps: true,
    antiAlias: true,
  );

  /// Internal picture height (0: the screen's own resolution).
  final int lowRes;

  /// Snap vertices to whole pixels of the internal picture.
  final bool wobble;

  /// With [wobble], the snap in pixels of the internal picture: 1 is the
  /// PS1's whole pixels, 0.5 snaps to half pixels (a lighter wobble).
  final double wobbleStep;
  final bool fog;

  /// Nothing beyond this distance is drawn.
  final double drawDistance;
  final bool lighting;
  final bool smoothTextures;

  /// Lighting and fog worked out for each pixel (smooth pools of point
  /// light, a softer fog), with up to `GpuRenderer.maxPixelLights` point
  /// lights; else per corner, as the PS1 did. Graphics card only.
  final bool pixelLighting;

  /// Textures drawn from smaller copies of themselves far away (no
  /// shimmer), blended between them; with [smoothTextures]. Graphics card
  /// only.
  final bool mipmaps;

  /// Smoothed edges (4x multisampling, where the card has it). Graphics
  /// card only.
  final bool antiAlias;

  /// Bright light keeps its colour: where a surface is lit past full
  /// brightness its red, green and blue are brought down together, so a
  /// strongly lit red stays red. Off (as every look was made): each stops
  /// at full by itself, and it goes toward white. Nothing lit less than
  /// that changes. Both renderers, per corner and per pixel.
  final bool keepHue;

  RenderOptions copyWith({
    int? lowRes,
    bool? wobble,
    bool? fog,
    double? drawDistance,
    bool? lighting,
    bool? smoothTextures,
    double? wobbleStep,
    bool? pixelLighting,
    bool? mipmaps,
    bool? antiAlias,
    bool? keepHue,
  }) => RenderOptions(
    lowRes: lowRes ?? this.lowRes,
    wobble: wobble ?? this.wobble,
    fog: fog ?? this.fog,
    drawDistance: drawDistance ?? this.drawDistance,
    lighting: lighting ?? this.lighting,
    smoothTextures: smoothTextures ?? this.smoothTextures,
    wobbleStep: wobbleStep ?? this.wobbleStep,
    pixelLighting: pixelLighting ?? this.pixelLighting,
    mipmaps: mipmaps ?? this.mipmaps,
    antiAlias: antiAlias ?? this.antiAlias,
    keepHue: keepHue ?? this.keepHue,
  );
}

class RenderStats {
  int triangles = 0, drawn = 0, batches = 0;

  /// Canvas draw calls of the last frame (vertex batches, fog passes, the
  /// sky) and how many different textures they used.
  int drawCalls = 0, textures = 0;

  /// Off-screen pictures made by the last frame (0 on the [LowResMode.layer]
  /// path; 1 a frame on the old [LowResMode.image] path).
  int images = 0;
  int width = 0, height = 0;
  double ms = 0;
}

/// How a low-resolution picture ([RenderOptions.lowRes]) is enlarged.
enum LowResMode {
  /// The scene is drawn small into a layer that a nearest-neighbour
  /// matrix filter enlarges: the engine pools that layer's render target
  /// (nothing is made and thrown away each frame). The default.
  layer,

  /// The old way: a new image each frame (`toImageSync`), drawn enlarged
  /// and disposed. Kept to compare with and to rule it in or out when a
  /// graphics driver misbehaves; it churns GPU render targets.
  image,
}

/// A projected triangle waiting to be drawn.
class _Tri {
  final xy = Float32List(6);
  final uv = Float32List(6);
  final rgb = Float32List(9);
  final fog = Float32List(3);

  /// See-through surfaces only: how much each corner turns away from the
  /// view (0 facing it, 1 edge on) and the sun's glint on it.
  final edge = Float32List(3), glint = Float32List(3);
  double depth = 0;
  int layer = 0;
  Surface? material;

  /// Its place in the order the triangles were made (ties in [depth]
  /// keep it, so equal depths never swap from one frame to the next).
  int order = 0;

  /// The node and the mesh triangle it came from, and its corners'
  /// depths (for [Renderer.lastOrder]).
  Node? node;
  int triangle = 0;
  final z = Float32List(3);

  /// Its node's [Node.sortGroup].
  int group = 0;

  /// Screen bounds (a pixel wider each way).
  double x0 = 0, y0 = 0, x1 = 0, y1 = 0;

  bool overlaps(_Tri o) => x0 < o.x1 && o.x0 < x1 && y0 < o.y1 && o.y0 < y1;
}

/// A triangle of a drawn frame ([Renderer.keepOrder]): the node and
/// mesh triangle it came from (a triangle cut by the near plane may
/// appear twice), its corners on screen (x, y in pixels of the picture
/// drawn) and in depth (camera z: more negative is farther), and the
/// key it was sorted by.
class DrawnTriangle {
  DrawnTriangle._(
    this.node,
    this.triangle,
    this.xy,
    this.z,
    this.depth,
    this.layer,
  );
  final Node node;
  final int triangle;
  final Float32List xy, z;
  final double depth;
  final int layer;
}

/// Triangles drawn with one texture, in order, and their screen bounds.
class _Run {
  _Run(this.texture, this.clear);
  final ui.Image? texture;
  final bool clear;
  final tris = <_Tri>[];
  double x0 = double.infinity,
      y0 = double.infinity,
      x1 = double.negativeInfinity,
      y1 = double.negativeInfinity;

  void add(_Tri t) {
    tris.add(t);
    x0 = math.min(x0, t.x0);
    y0 = math.min(y0, t.y0);
    x1 = math.max(x1, t.x1);
    y1 = math.max(y1, t.y1);
  }

  /// Whether [t] may cover or be covered by anything in this run.
  bool overlaps(_Tri t) {
    if (!(t.x0 < x1 && x0 < t.x1 && t.y0 < y1 && y0 < t.y1)) return false;
    for (final o in tris) {
      if (o.overlaps(t)) return true;
    }
    return false;
  }
}

/// One clipped vertex in camera space with everything it carries.
class _V {
  double x = 0, y = 0, z = 0, u = 0, v = 0, r = 0, g = 0, b = 0, fog = 0;
  double edge = 0, glint = 0;
  void lerp(_V a, _V c, double t) {
    x = a.x + (c.x - a.x) * t;
    y = a.y + (c.y - a.y) * t;
    z = a.z + (c.z - a.z) * t;
    u = a.u + (c.u - a.u) * t;
    v = a.v + (c.v - a.v) * t;
    r = a.r + (c.r - a.r) * t;
    g = a.g + (c.g - a.g) * t;
    b = a.b + (c.b - a.b) * t;
    fog = a.fog + (c.fog - a.fog) * t;
    edge = a.edge + (c.edge - a.edge) * t;
    glint = a.glint + (c.glint - a.glint) * t;
  }

  void copy(_V a) => lerp(a, a, 0);
}

double _ch(int c, int shift) => ((c >> shift) & 255) / 255;

/// How far past full brightness corner [k]'s light [rgb] takes the colour
/// ([r], [g], [b]) (1: not past it), for [RenderOptions.keepHue].
double _over(double r, double g, double b, Float32List rgb, int k) => math.max(
  1.0,
  math.max(r * rgb[k * 3], math.max(g * rgb[k * 3 + 1], b * rgb[k * 3 + 2])),
);

/// How much of spotlight [l] reaches a corner the light travels to along
/// (x, y, z) (a unit vector): 1 inside its beam, fading to 0 at its edge.
double _cone(SpotLight l, double x, double y, double z) {
  final c = x * l.direction.x + y * l.direction.y + z * l.direction.z;
  final (ci, co) = spotCosines(l);
  return ((c - co) / (ci - co)).clamp(0.0, 1.0);
}

/// The cosines of a spotlight's [SpotLight.inner] and [SpotLight.outer]
/// angles (the inner kept a little inside the outer).
(double, double) spotCosines(SpotLight l) {
  final co = math.cos(l.outer.clamp(0.5, 89.0) * math.pi / 180);
  final ci = math.cos(l.inner.clamp(0.0, l.outer - 0.25) * math.pi / 180);
  return (math.max(ci, co + 1e-4), co);
}

/// Draws scenes as sorted, lit, textured triangles (no depth buffer:
/// far to near, like the PS1's ordering table).
class Renderer {
  final stats = RenderStats();
  final _pool = <_Tri>[];
  int _used = 0;
  final _clipIn = List.generate(4, (_) => _V()),
      _clipOut = List.generate(4, (_) => _V());
  final _shaders = <(ui.Image, bool), ui.ImageShader>{};
  final _defaultMaterial = Surface(color: 0xFFC0C0C0);

  /// Keep [lastOrder] after each [draw] (for checks; costs a list a
  /// frame).
  bool keepOrder = false;

  /// With [keepOrder]: the last frame's triangles in the order they were
  /// drawn (far to near).
  List<DrawnTriangle> lastOrder = const [];

  /// How every renderer enlarges low-resolution pictures (see [LowResMode]).
  static LowResMode lowResMode = LowResMode.layer;

  /// Shaders kept at most (oldest dropped first): a face that changes
  /// every frame (talking) would otherwise keep every picture alive until
  /// [clearCache].
  static const shaderCacheSize = 48;

  /// Paints [scene] from [camera] into [size] on [canvas].
  ///
  /// [pixelRatio] is the device pixels per logical pixel of the canvas
  /// when it is drawn on screen (`MediaQuery.devicePixelRatioOf`); leave
  /// it at 1 for pictures made with `toImage`. With the PS1 look's
  /// [RenderOptions.lowRes] it keeps the low-resolution pixels the same
  /// size on any screen.
  void paint(
    ui.Canvas canvas,
    ui.Size size,
    Scene scene,
    Camera camera,
    RenderOptions o, {
    double pixelRatio = 1,
  }) {
    final watch = Stopwatch()..start();
    stats
      ..drawCalls = 0
      ..images = 0;
    // Device pixels per unit of this canvas: the screen's ratio times any
    // scale already on the canvas (a zoomed thumbnail, say). A low
    // resolution only applies when it is below the device pixels drawn.
    final m = canvas.getTransform();
    final s = math.max(
      1e-6,
      (math.sqrt(m[0] * m[0] + m[1] * m[1]) +
              math.sqrt(m[4] * m[4] + m[5] * m[5])) /
          2 *
          pixelRatio,
    );
    if (o.lowRes > 0 && o.lowRes < size.height * s) {
      final ih = o.lowRes,
          iw = math.max(1, (o.lowRes * size.width / size.height).round());
      if (lowResMode == LowResMode.image) {
        final rec = ui.PictureRecorder();
        draw(ui.Canvas(rec), iw.toDouble(), ih.toDouble(), scene, camera, o);
        final image = rec.endRecording().toImageSync(iw, ih);
        canvas.drawImageRect(
          image,
          ui.Rect.fromLTWH(0, 0, iw.toDouble(), ih.toDouble()),
          ui.Offset.zero & size,
          ui.Paint()..filterQuality = ui.FilterQuality.none,
        );
        releaseImage(image);
        stats
          ..images = 1
          ..drawCalls += 1;
      } else {
        _paintLayer(canvas, size, iw, ih, scene, camera, o, s);
      }
      stats
        ..width = iw
        ..height = ih;
    } else {
      draw(canvas, size.width, size.height, scene, camera, o);
      stats
        ..width = size.width.round()
        ..height = size.height.round();
    }
    stats.ms = watch.elapsedMicroseconds / 1000;
  }

  /// A picture of [scene] [width]×[height] pixels to keep (thumbnails,
  /// sheets, video frames): the caller's to dispose.
  Future<ui.Image> renderImage(
    Scene scene,
    Camera camera,
    RenderOptions o, {
    required int width,
    required int height,
  }) async {
    final rec = ui.PictureRecorder();
    paint(
      ui.Canvas(rec),
      ui.Size(width.toDouble(), height.toDouble()),
      scene,
      camera,
      o,
    );
    final pic = rec.endRecording();
    try {
      return await pic.toImage(width, height);
    } finally {
      ImageReleaser.instance.releaseLater(pic.dispose);
    }
  }

  /// The low-resolution picture without an image of its own: drawn at one
  /// device pixel per picture pixel into a layer, which a nearest-neighbour
  /// matrix filter enlarges to [size]. The layer's render target is the
  /// engine's to pool and reuse. [s] is device pixels per canvas unit.
  void _paintLayer(
    ui.Canvas canvas,
    ui.Size size,
    int iw,
    int ih,
    Scene scene,
    Camera camera,
    RenderOptions o,
    double s,
  ) {
    // Enlargement from the small drawing (iw×ih units of 1/s) to [size].
    final fx = size.width * s / iw, fy = size.height * s / ih;
    final small = ui.Rect.fromLTWH(0, 0, iw / s, ih / s);
    canvas
      ..save()
      ..clipRect(ui.Offset.zero & size)
      ..saveLayer(
        small.expandToInclude(ui.Offset.zero & size),
        ui.Paint()
          ..imageFilter = ui.ImageFilter.matrix(
            Matrix4.diagonal3Values(fx, fy, 1).storage,
            filterQuality: ui.FilterQuality.none,
          ),
      )
      ..clipRect(small)
      ..scale(1 / s);
    draw(canvas, iw.toDouble(), ih.toDouble(), scene, camera, o);
    canvas
      ..restore()
      ..restore();
    stats.drawCalls += 1;
  }

  /// Draws at [w]×[h] (pixels of the canvas given).
  void draw(
    ui.Canvas canvas,
    double w,
    double h,
    Scene scene,
    Camera camera,
    RenderOptions o,
  ) {
    final horizonColor = scene.skyHorizon;
    if (scene.skyGlow != null ||
        (scene.skyFadeAngle != null && horizonColor != null)) {
      // (A glowing sky: the grid both renderers draw.)
      final g = skyGrid(scene, camera, w.round(), h.round());
      final sx = w / w.round(), sy = h / h.round();
      canvas.drawVertices(
        ui.Vertices.raw(
          ui.VertexMode.triangles,
          Float32List.fromList([
            for (var i = 0; i < g.xy.length; i += 2) ...[
              g.xy[i] * sx,
              g.xy[i + 1] * sy,
            ],
          ]),
          colors: g.colours,
          indices: g.indices,
        ),
        ui.BlendMode.dst,
        ui.Paint(),
      );
    } else if (horizonColor == null) {
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = ui.Color(scene.sky),
      );
    } else {
      // Sky colour overhead fading to the horizon colour, which stays where
      // the horizon is as the camera tilts.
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
    stats.drawCalls++;
    _used = 0;
    stats
      ..triangles = 0
      ..drawn = 0
      ..batches = 0;
    if (_hasSkins(scene.root)) updateSkins(scene.root);
    final view = camera.view;
    final f = 1 / math.tan(camera.fov * math.pi / 360);
    final half = h / 2, cx = w / 2, cy = h / 2;
    final far = o.drawDistance;
    final fogNear = math.min(scene.fogNear, far * 0.8),
        fogFar = math.min(scene.fogFar, far);
    final sun = scene.sunDirection;
    final ar = _ch(scene.ambient, 16),
        ag = _ch(scene.ambient, 8),
        ab = _ch(scene.ambient, 0);
    final sr = _ch(scene.sunColor, 16),
        sg = _ch(scene.sunColor, 8),
        sb = _ch(scene.sunColor, 0);
    final moreN = math.min(scene.moreSuns.length, Scene.maxMoreSuns);
    final rim = scene.rim;
    final eye = camera.position;

    scene.root.visit(Matrix4.identity(), (node, world) {
      final mesh = node.mesh;
      if (mesh == null) return;
      final n = mesh.vertexCount;
      final mv = (view * world).storage, ws = world.storage;
      final vx = Float64List(n), vy = Float64List(n), vz = Float64List(n);
      final lr = Float32List(n),
          lg = Float32List(n),
          lb = Float32List(n),
          fog = Float32List(n);
      final p = mesh.positions, nm = mesh.normals;
      final parts =
          node.parts ??
          [(0, mesh.triangleCount, node.material ?? _defaultMaterial)];
      final anyLit = o.lighting && parts.any((e) => e.$3.lit);
      // See-through parts: how each corner faces the camera and the sun.
      final anyClear = parts.any((e) => e.$3.clear != null);
      final edge = anyClear ? Float32List(n) : null,
          glint = anyClear ? Float32List(n) : null;
      if (anyClear) {
        final Float64List q = mv;
        final vs = view.storage;
        // Toward the sun, in camera space.
        var lx = -(vs[0] * sun.x + vs[4] * sun.y + vs[8] * sun.z),
            ly = -(vs[1] * sun.x + vs[5] * sun.y + vs[9] * sun.z),
            lz = -(vs[2] * sun.x + vs[6] * sun.y + vs[10] * sun.z);
        final ll = math.sqrt(lx * lx + ly * ly + lz * lz) + 1e-9;
        lx /= ll;
        ly /= ll;
        lz /= ll;
        for (var i = 0; i < n; i++) {
          final x = p[i * 3], y = p[i * 3 + 1], z = p[i * 3 + 2];
          final px = q[0] * x + q[4] * y + q[8] * z + q[12];
          final py = q[1] * x + q[5] * y + q[9] * z + q[13];
          final pz = q[2] * x + q[6] * y + q[10] * z + q[14];
          final nx0 = nm[i * 3], ny0 = nm[i * 3 + 1], nz0 = nm[i * 3 + 2];
          var nx = q[0] * nx0 + q[4] * ny0 + q[8] * nz0;
          var ny = q[1] * nx0 + q[5] * ny0 + q[9] * nz0;
          var nz = q[2] * nx0 + q[6] * ny0 + q[10] * nz0;
          final nl = math.sqrt(nx * nx + ny * ny + nz * nz);
          final pl = math.sqrt(px * px + py * py + pz * pz);
          if (nl < 1e-9 || pl < 1e-9) continue;
          // Toward the camera from the corner.
          final ex = -px / pl, ey = -py / pl, ez = -pz / pl;
          var c = (nx * ex + ny * ey + nz * ez) / nl;
          if (c < 0) {
            // (Its back, seen through it or double-sided.)
            c = -c;
            nx = -nx;
            ny = -ny;
            nz = -nz;
          }
          final t = 1 - c;
          edge![i] = t * t;
          var hx = lx + ex, hy = ly + ey, hz = lz + ez;
          final hl = math.sqrt(hx * hx + hy * hy + hz * hz);
          if (hl < 1e-9) continue;
          hx /= hl;
          hy /= hl;
          hz /= hl;
          final h = math.max(0.0, (nx * hx + ny * hy + nz * hz) / nl);
          // (A broad highlight: low-poly corners are far apart.)
          final h2 = h * h, h4 = h2 * h2, h8 = h4 * h4;
          glint![i] = h8 * h4;
        }
      }
      for (var i = 0; i < n; i++) {
        final x = p[i * 3], y = p[i * 3 + 1], z = p[i * 3 + 2];
        vx[i] = mv[0] * x + mv[4] * y + mv[8] * z + mv[12];
        vy[i] = mv[1] * x + mv[5] * y + mv[9] * z + mv[13];
        vz[i] = mv[2] * x + mv[6] * y + mv[10] * z + mv[14];
        if (o.fog && scene.fogFar > scene.fogNear) {
          fog[i] = ((-vz[i] - fogNear) / math.max(0.001, fogFar - fogNear))
              .clamp(0.0, 1.0);
        }
        if (!anyLit) continue;
        // Normal in world space (uniform scale assumed).
        final nx0 = nm[i * 3], ny0 = nm[i * 3 + 1], nz0 = nm[i * 3 + 2];
        var nx = ws[0] * nx0 + ws[4] * ny0 + ws[8] * nz0;
        var ny = ws[1] * nx0 + ws[5] * ny0 + ws[9] * nz0;
        var nz = ws[2] * nx0 + ws[6] * ny0 + ws[10] * nz0;
        final len = math.sqrt(nx * nx + ny * ny + nz * nz);
        if (len > 0) {
          nx /= len;
          ny /= len;
          nz /= len;
        }
        final d = math.max(0.0, -(nx * sun.x + ny * sun.y + nz * sun.z));
        var r = ar + sr * d, g = ag + sg * d, b = ab + sb * d;
        for (var m = 0; m < moreN; m++) {
          final l = scene.moreSuns[m], ld = l.direction;
          final k =
              math.max(0.0, -(nx * ld.x + ny * ld.y + nz * ld.z)) * l.intensity;
          r += _ch(l.color, 16) * k;
          g += _ch(l.color, 8) * k;
          b += _ch(l.color, 0) * k;
        }
        if (scene.lights.isNotEmpty || rim != null) {
          final wx = ws[0] * x + ws[4] * y + ws[8] * z + ws[12];
          final wy = ws[1] * x + ws[5] * y + ws[9] * z + ws[13];
          final wz = ws[2] * x + ws[6] * y + ws[10] * z + ws[14];
          for (final l in scene.lights) {
            final dx = l.position.x - wx,
                dy = l.position.y - wy,
                dz = l.position.z - wz;
            final dist = math.sqrt(dx * dx + dy * dy + dz * dz) + 1e-6;
            var k =
                math.max(0.0, (nx * dx + ny * dy + nz * dz) / dist) *
                l.intensity /
                (1 + (dist / l.range) * (dist / l.range) * 4);
            if (l is SpotLight) {
              k *= _cone(l, -dx / dist, -dy / dist, -dz / dist);
            }
            r += _ch(l.color, 16) * k;
            g += _ch(l.color, 8) * k;
            b += _ch(l.color, 0) * k;
          }
          if (rim != null) {
            // Toward the camera from the corner.
            var ex = eye.x - wx, ey = eye.y - wy, ez = eye.z - wz;
            final el = math.sqrt(ex * ex + ey * ey + ez * ez) + 1e-9;
            ex /= el;
            ey /= el;
            ez /= el;
            final f = 1 - (nx * ex + ny * ey + nz * ez).clamp(0.0, 1.0);
            var k = math.pow(f, rim.power).toDouble() * rim.intensity;
            if (rim.direction case final rd?) {
              k *= (-(nx * rd.x + ny * rd.y + nz * rd.z) * 0.7 + 0.3).clamp(
                0.0,
                1.0,
              );
            }
            r += _ch(rim.color, 16) * k;
            g += _ch(rim.color, 8) * k;
            b += _ch(rim.color, 0) * k;
          }
        }
        lr[i] = r;
        lg[i] = g;
        lb[i] = b;
      }
      final idx = mesh.indices, uvs = mesh.uvs, vc = mesh.colors;
      final so = mesh.sortOffsets;
      for (final (start, count, material) in parts) {
        final lit = o.lighting && material.lit;
        final tex = material.texture;
        final tw = tex?.width.toDouble() ?? 1, th = tex?.height.toDouble() ?? 1;
        for (var t = start; t < start + count; t++) {
          final a = idx[t * 3], b = idx[t * 3 + 1], c = idx[t * 3 + 2];
          stats.triangles++;
          final za = vz[a], zb = vz[b], zc = vz[c];
          final near = -camera.near;
          if (za > near && zb > near && zc > near) continue; // behind
          if (za < -far && zb < -far && zc < -far) continue; // too far
          var k = 0;
          for (final i in [a, b, c]) {
            final v = _clipIn[k++];
            v
              ..x = vx[i]
              ..y = vy[i]
              ..z = vz[i]
              ..u = uvs[i * 2] * tw
              ..v = uvs[i * 2 + 1] * th
              ..r = (lit ? lr[i] : 1) * (vc == null ? 1 : _ch(vc[i], 16))
              ..g = (lit ? lg[i] : 1) * (vc == null ? 1 : _ch(vc[i], 8))
              ..b = (lit ? lb[i] : 1) * (vc == null ? 1 : _ch(vc[i], 0))
              ..fog = material.fogged ? fog[i] : 0
              ..edge = edge == null ? 0 : edge[i]
              ..glint = glint == null ? 0 : glint[i];
          }
          // Clip against the near plane (Sutherland–Hodgman, 3 → up to 4).
          var m = 0;
          for (var e = 0; e < 3; e++) {
            final p0 = _clipIn[e], p1 = _clipIn[(e + 1) % 3];
            final in0 = p0.z <= near, in1 = p1.z <= near;
            if (in0) _clipOut[m++].copy(p0);
            if (in0 != in1) {
              _clipOut[m++].lerp(p0, p1, (near - p0.z) / (p1.z - p0.z));
            }
          }
          var bias = node.depthBias;
          if (so != null) {
            // (Its offset turned into camera space: nearer is +z.)
            final ox = so[t * 3], oy = so[t * 3 + 1], oz = so[t * 3 + 2];
            bias += mv[2] * ox + mv[6] * oy + mv[10] * oz;
          }
          for (var q = 1; q + 1 < m; q++) {
            _emit(
              _clipOut[0],
              _clipOut[q],
              _clipOut[q + 1],
              material,
              node.layer,
              bias,
              node,
              t,
              f,
              half,
              cx,
              cy,
              o.wobble ? o.wobbleStep : 0,
            );
          }
        }
      }
    });

    // Far to near.
    final tris = _pool.sublist(0, _used)
      ..sort(
        (x, y) => x.layer != y.layer
            ? x.layer.compareTo(y.layer)
            : x.depth != y.depth
            ? x.depth.compareTo(y.depth)
            : x.order.compareTo(y.order),
      );
    if (exactSort) _exactOrder(tris);
    if (keepOrder) {
      lastOrder = [
        for (final t in tris)
          DrawnTriangle._(
            t.node!,
            t.triangle,
            Float32List.fromList(t.xy),
            Float32List.fromList(t.z),
            t.depth,
            t.layer,
          ),
      ];
    }
    _flush(canvas, tris, scene, o);
  }

  void _emit(
    _V a,
    _V b,
    _V c,
    Surface m,
    int layer,
    double bias,
    Node node,
    int triangle,
    double f,
    double half,
    double cx,
    double cy,
    double snap,
  ) {
    final t = _used < _pool.length ? _pool[_used] : (_pool..add(_Tri())).last;
    var k = 0;
    for (final v in [a, b, c]) {
      var sx = cx + v.x * f / -v.z * half, sy = cy - v.y * f / -v.z * half;
      if (snap == 1) {
        sx = sx.roundToDouble();
        sy = sy.roundToDouble();
      } else if (snap > 0) {
        sx = (sx / snap).roundToDouble() * snap;
        sy = (sy / snap).roundToDouble() * snap;
      }
      t.xy[k * 2] = sx;
      t.xy[k * 2 + 1] = sy;
      t.uv[k * 2] = v.u;
      t.uv[k * 2 + 1] = v.v;
      t.rgb[k * 3] = v.r;
      t.rgb[k * 3 + 1] = v.g;
      t.rgb[k * 3 + 2] = v.b;
      t.fog[k] = v.fog;
      t.edge[k] = v.edge;
      t.glint[k] = v.glint;
      k++;
    }
    final area =
        (t.xy[2] - t.xy[0]) * (t.xy[5] - t.xy[1]) -
        (t.xy[4] - t.xy[0]) * (t.xy[3] - t.xy[1]);
    // Screen y points down, so front faces (counter-clockwise) have area < 0.
    if (area == 0 || (area > 0 && !m.doubleSided)) return;
    final xy = t.xy;
    t.z
      ..[0] = a.z
      ..[1] = b.z
      ..[2] = c.z;
    t
      ..depth = (a.z + b.z + c.z) / 3 + bias
      ..layer = layer
      ..material = m
      ..order = _used
      ..node = node
      ..group = node.sortGroup
      ..triangle = triangle
      ..x0 = math.min(xy[0], math.min(xy[2], xy[4])) - 1
      ..x1 = math.max(xy[0], math.max(xy[2], xy[4])) + 1
      ..y0 = math.min(xy[1], math.min(xy[3], xy[5])) - 1
      ..y1 = math.max(xy[1], math.max(xy[3], xy[5])) + 1;
    _used++;
  }

  /// Orders the triangles of each [Node.sortGroup] truly where they
  /// overlap (see there). False: by their sort keys alone (to compare).
  static bool exactSort = true;

  /// Depth (scene units) within which two overlapping triangles of a sort
  /// group count as lying on each other: the higher [Node.depthBias]
  /// wins there (hair lying on the scalp, glasses on the face).
  static double exactSortSlack = 0.004;

  /// Reorders each sort group's triangles (in place, in the slots they
  /// took in [tris]): every pair that overlaps on screen is ordered by
  /// which is nearer at a point inside the overlap, and the rest keep
  /// the sorted order. Where the pairs go round in a circle (triangles
  /// that cut through each other), the one first in the sorted order goes
  /// first. A pair that overlaps by next to nothing (two thin wires
  /// crossing) has its say only where no bigger one is against it, and
  /// only between parts built with real gaps ([Node.sortSlack]): in a body
  /// whose parts pass through each other it says nothing.
  static void _exactOrder(List<_Tri> tris) {
    final groups = <int, List<int>>{};
    for (var i = 0; i < tris.length; i++) {
      final g = tris[i].group;
      if (g != 0) (groups[g] ??= <int>[]).add(i);
    }
    for (final slots in groups.values) {
      if (slots.length < 2) continue;
      final m = [for (final s in slots) tris[s]];
      final order = _orderGroup(m);
      for (var k = 0; k < slots.length; k++) {
        tris[slots[k]] = m[order[k]];
      }
    }
  }

  static final _poly = Float64List(32), _poly2 = Float64List(32);

  /// The draw order of [m] (sorted far to near) as indices into it.
  static List<int> _orderGroup(List<_Tri> m) {
    final n = m.length;
    // Screen grid: each pair is tried once, in the cell where the corner
    // of their bounds' overlap lies.
    var bx0 = double.infinity, by0 = double.infinity;
    var bx1 = -double.infinity, by1 = -double.infinity;
    for (final t in m) {
      bx0 = math.min(bx0, t.x0);
      by0 = math.min(by0, t.y0);
      bx1 = math.max(bx1, t.x1);
      by1 = math.max(by1, t.y1);
    }
    final span = math.max(bx1 - bx0, by1 - by0);
    final cells = math.max(1, math.min(48, math.sqrt(n).ceil()));
    final cs = math.max(1e-6, span / cells);
    final grid = List<List<int>?>.filled(cells * cells, null);
    int cell(double v, double o) => ((v - o) / cs).floor().clamp(0, cells - 1);
    for (var i = 0; i < n; i++) {
      final t = m[i];
      final cx0 = cell(t.x0, bx0), cx1 = cell(t.x1, bx0);
      final cy0 = cell(t.y0, by0), cy1 = cell(t.y1, by0);
      for (var y = cy0; y <= cy1; y++) {
        for (var x = cx0; x <= cx1; x++) {
          (grid[y * cells + x] ??= <int>[]).add(i);
        }
      }
    }
    final from = <int>[], to = <int>[], small = <bool>[];
    final ties = <(int, int)>[];
    for (var c = 0; c < grid.length; c++) {
      final list = grid[c];
      if (list == null || list.length < 2) continue;
      final gx = c % cells, gy = c ~/ cells;
      for (var a = 0; a < list.length; a++) {
        final i = list[a];
        final ti = m[i];
        for (var b = a + 1; b < list.length; b++) {
          final j = list[b];
          final tj = m[j];
          if (!ti.overlaps(tj)) continue;
          if (cell(math.max(ti.x0, tj.x0), bx0) != gx ||
              cell(math.max(ti.y0, tj.y0), by0) != gy) {
            continue;
          }
          final w = _pairOrder(ti, tj);
          final tiny = w.abs() == 1;
          if (w == 0) continue;
          if (w == _tie || (tiny && !(_gapped(ti) && _gapped(tj)))) {
            ties.add((i, j));
            continue;
          }
          small.add(tiny);
          // (The farther is drawn first: w < 0, i is.)
          if (w < 0) {
            from.add(i);
            to.add(j);
          } else {
            from.add(j);
            to.add(i);
          }
        }
      }
    }
    // The bigger ones first, by themselves.
    final sure = [
      for (var e = 0; e < from.length; e++)
        if (!small[e]) e,
    ];
    final order = _inOrder(
      n,
      [for (final e in sure) from[e]],
      [for (final e in sure) to[e]],
      null,
    );
    if (sure.length == from.length) return order;
    // Then the small ones too, in what that leaves open: every two that
    // overlap by more keep the order they have now, right or (where they
    // cut through each other) as good as it gets.
    final place = Int32List(n);
    for (var k = 0; k < n; k++) {
      place[order[k]] = k;
    }
    final first = <int>[], then = <int>[], thin = <bool>[];
    void keep(int a, int b) {
      first.add(math.min(place[a], place[b]));
      then.add(math.max(place[a], place[b]));
      thin.add(false);
    }

    for (final e in sure) {
      keep(from[e], to[e]);
    }
    for (final (i, j) in ties) {
      keep(i, j);
    }
    for (var e = 0; e < from.length; e++) {
      if (!small[e]) continue;
      final a = place[from[e]], b = place[to[e]];
      first.add(a);
      then.add(b);
      // (One that is right already stays so too.)
      thin.add(a > b);
    }
    return [for (final k in _inOrder(n, first, then, thin)) order[k]];
  }

  /// 0 to [n] - 1 with each of [from] before its [to], else as they are
  /// (Kahn's order, the earliest first). Where they go round in a circle
  /// the [small] ones give way, then the earliest goes first.
  static List<int> _inOrder(
    int n,
    List<int> from,
    List<int> to,
    List<bool>? small,
  ) {
    final indeg = Int32List(n), start = Int32List(n + 1);
    // (Those of them that are no small ones.)
    final held = Int32List(n);
    for (var e = 0; e < from.length; e++) {
      start[from[e] + 1]++;
      indeg[to[e]]++;
      if (small == null || !small[e]) held[to[e]]++;
    }
    for (var i = 0; i < n; i++) {
      start[i + 1] += start[i];
    }
    final next = Int32List(from.length), fill = Int32List.fromList(start);
    final weak = Uint8List(from.length);
    for (var e = 0; e < from.length; e++) {
      final k = fill[from[e]]++;
      next[k] = to[e];
      if (small != null && small[e]) weak[k] = 1;
    }
    // (Free; and free but for small ones, for when none is.)
    final heap = <int>[], almost = <int>[];
    void push(List<int> heap, int v) {
      heap.add(v);
      var k = heap.length - 1;
      while (k > 0) {
        final p = (k - 1) >> 1;
        if (heap[p] <= v) break;
        heap[k] = heap[p];
        k = p;
      }
      heap[k] = v;
    }

    int pop(List<int> heap) {
      final top = heap[0], last = heap.removeLast();
      if (heap.isNotEmpty) {
        var k = 0;
        while (true) {
          var c = 2 * k + 1;
          if (c >= heap.length) break;
          if (c + 1 < heap.length && heap[c + 1] < heap[c]) c++;
          if (heap[c] >= last) break;
          heap[k] = heap[c];
          k = c;
        }
        heap[k] = last;
      }
      return top;
    }

    for (var i = 0; i < n; i++) {
      if (indeg[i] == 0) {
        push(heap, i);
      } else if (held[i] == 0) {
        push(almost, i);
      }
    }
    final done = Uint8List(n);
    final out = <int>[];
    var scan = 0;
    while (out.length < n) {
      int v;
      if (heap.isNotEmpty) {
        v = pop(heap);
        if (done[v] == 1) continue;
      } else if (almost.isNotEmpty) {
        v = pop(almost);
        if (done[v] == 1) continue;
      } else {
        // A circle: the first left in the sorted order breaks it.
        while (done[scan] == 1) {
          scan++;
        }
        v = scan;
      }
      done[v] = 1;
      out.add(v);
      for (var e = start[v]; e < start[v + 1]; e++) {
        final u = next[e];
        if (weak[e] == 0) held[u]--;
        if (--indeg[u] == 0) {
          if (done[u] == 0) push(heap, u);
        } else if (weak[e] == 0 && held[u] == 0 && done[u] == 0) {
          push(almost, u);
        }
      }
    }
    return out;
  }

  /// Whether one side of the triangle [p] (turned [sgn]) has all of [q]
  /// outside it: they do not overlap. Most pairs end here.
  static bool _apart(Float32List p, Float32List q, double sgn) {
    final x0 = p[0], y0 = p[1], x1 = p[2], y1 = p[3], x2 = p[4], y2 = p[5];
    final u0 = q[0], v0 = q[1], u1 = q[2], v1 = q[3], u2 = q[4], v2 = q[5];
    bool out(double px, double py, double qx, double qy) {
      final ex = (qx - px) * sgn, ey = (qy - py) * sgn;
      return ex * (v0 - py) - ey * (u0 - px) <= 0 &&
          ex * (v1 - py) - ey * (u1 - px) <= 0 &&
          ex * (v2 - py) - ey * (u2 - px) <= 0;
    }

    return out(x0, y0, x1, y1) || out(x1, y1, x2, y2) || out(x2, y2, x0, y0);
  }

  /// [_pairOrder]'s answer where neither is clearly nearer: on each other
  /// with the same bias, or overlapping by too little to tell.
  static const _tie = 3;

  static bool _gapped(_Tri t) => t.node!.sortSlack != null;

  /// The smaller [Node.sortSlack] of [a]'s and [b]'s nodes.
  static double _slackOf(_Tri a, _Tri b) => math.min(
    a.node!.sortSlack ?? exactSortSlack,
    b.node!.sortSlack ?? exactSortSlack,
  );

  /// Which of [a] and [b] is nearer where they overlap on screen: -1 [a]
  /// is farther (drawn first), 1 [b] is, 0 they do not overlap (or lie
  /// on each other with the same bias). Twice that where they overlap by
  /// more than next to nothing.
  static int _pairOrder(_Tri a, _Tri b) {
    // [a] clipped to [b]'s inside.
    final bx = b.xy, ax = a.xy;
    final bArea =
        (bx[2] - bx[0]) * (bx[5] - bx[1]) - (bx[4] - bx[0]) * (bx[3] - bx[1]);
    final sgn = bArea < 0 ? -1.0 : 1.0;
    if (_apart(bx, ax, sgn)) return 0;
    final aArea =
        (ax[2] - ax[0]) * (ax[5] - ax[1]) - (ax[4] - ax[0]) * (ax[3] - ax[1]);
    if (_apart(ax, bx, aArea < 0 ? -1.0 : 1.0)) return 0;
    var src = _poly, dst = _poly2;
    var count = 3;
    for (var k = 0; k < 6; k++) {
      src[k] = ax[k];
    }
    for (var e = 0; e < 3 && count > 0; e++) {
      final px = bx[e * 2], py = bx[e * 2 + 1];
      final qx = bx[(e + 1) % 3 * 2], qy = bx[(e + 1) % 3 * 2 + 1];
      final ex = qx - px, ey = qy - py;
      var out = 0;
      for (var k = 0; k < count; k++) {
        final x0 = src[k * 2], y0 = src[k * 2 + 1];
        final k1 = (k + 1) % count;
        final x1 = src[k1 * 2], y1 = src[k1 * 2 + 1];
        final d0 = sgn * (ex * (y0 - py) - ey * (x0 - px));
        final d1 = sgn * (ex * (y1 - py) - ey * (x1 - px));
        if (d0 >= 0) {
          dst[out * 2] = x0;
          dst[out * 2 + 1] = y0;
          out++;
        }
        if ((d0 >= 0) != (d1 >= 0)) {
          final s = d0 / (d0 - d1);
          dst[out * 2] = x0 + (x1 - x0) * s;
          dst[out * 2 + 1] = y0 + (y1 - y0) * s;
          out++;
        }
      }
      count = out;
      final t = src;
      src = dst;
      dst = t;
    }
    if (count < 3) return 0;
    // Its area and middle.
    var area = 0.0, mx = 0.0, my = 0.0;
    for (var k = 0; k < count; k++) {
      final x0 = src[k * 2], y0 = src[k * 2 + 1];
      final k1 = (k + 1) % count;
      final x1 = src[k1 * 2], y1 = src[k1 * 2 + 1];
      final c = x0 * y1 - x1 * y0;
      area += c;
      mx += (x0 + x1) * c;
      my += (y0 + y1) * c;
    }
    if (area.abs() < 1e-7) return 0; // (Touching along an edge.)
    if (area.abs() < 0.002) return _tie;
    final sure = area.abs() < 0.04 ? 1 : 2;
    mx /= 3 * area;
    my /= 3 * area;
    // (Each counts as nearer by its node's depth bias, as it sorts.)
    final na = a.node!, nb = b.node!;
    final ba = na.depthBias, bb = nb.depthBias;
    final da = _depthAt(a, mx, my) - ba, db = _depthAt(b, mx, my) - bb;
    if (sure == 1) {
      // (A part's bias puts it on what it lies on; it must not say more
      // than the eye does.)
      if ((da - db) * (da + ba - db - bb) < 0) return _tie;
      for (var k = 0; k < count; k++) {
        final x = src[k * 2], y = src[k * 2 + 1];
        final d = _depthAt(a, x, y) - ba - _depthAt(b, x, y) + bb;
        if (d * (da - db) < 0) return _tie;
      }
    }
    if ((da - db).abs() <= _slackOf(a, b)) {
      if (ba == bb) return _tie;
      return ba < bb ? -sure : sure;
    }
    return da > db ? -sure : sure;
  }

  /// Distance in front of the camera of [t]'s surface at screen (x, y).
  static double _depthAt(_Tri t, double x, double y) {
    final p = t.xy, z = t.z;
    final area = (p[2] - p[0]) * (p[5] - p[1]) - (p[4] - p[0]) * (p[3] - p[1]);
    if (area.abs() < 1e-12) return -(z[0] + z[1] + z[2]) / 3;
    final l1 = ((x - p[0]) * (p[5] - p[1]) - (p[4] - p[0]) * (y - p[1])) / area;
    final l2 = ((p[2] - p[0]) * (y - p[1]) - (x - p[0]) * (p[3] - p[1])) / area;
    final l0 = 1 - l1 - l2;
    // (Perspective: 1/depth goes evenly across the screen.)
    final inv = l0 / -z[0] + l1 / -z[1] + l2 / -z[2];
    return inv <= 0 ? double.infinity : 1 / inv;
  }

  /// Gathers triangles into fewer runs of one texture: a triangle joins an
  /// earlier run of its texture when nothing drawn since then overlaps it
  /// on screen, so the picture is the same as drawing them in order (the
  /// painter's algorithm only cares about the order of what overlaps).
  /// Each run is one draw call (two with fog) instead of one for every
  /// change of texture: fewer calls for the graphics driver.
  static List<_Tri> _merge(List<_Tri> tris) {
    final runs = <_Run>[];
    for (final t in tris) {
      final tex = t.material!.texture;
      final clear = t.material!.clear != null;
      _Run? into;
      // (Looks back a few runs at most: enough for a character's few
      // textures, and cheap.)
      for (var k = runs.length - 1; k >= 0 && k >= runs.length - 8; k--) {
        final r = runs[k];
        if (identical(r.texture, tex) && r.clear == clear) {
          // (See-through triangles stay in their sorted place: moved
          // into an earlier run, they tint in a different order.)
          if (!clear) into = r;
          break;
        }
        if (r.overlaps(t)) break;
      }
      (into ?? (runs..add(_Run(tex, clear))).last).add(t);
    }
    return [for (final r in runs) ...r.tris];
  }

  /// Joins runs of one texture where that cannot change the picture (see
  /// [_merge]). False: draw strictly in depth order (to compare).
  static bool mergeBatches = true;

  void _flush(
    ui.Canvas canvas,
    List<_Tri> sorted,
    Scene scene,
    RenderOptions o,
  ) {
    final used = <ui.Image>{};
    for (final t in sorted) {
      final tex = t.material!.texture;
      if (tex != null) used.add(tex);
    }
    stats.textures = used.length;
    final anyClear = sorted.any((t) => t.material!.clear != null);
    final tris = mergeBatches && (used.isNotEmpty || anyClear)
        ? _merge(sorted)
        : sorted;
    var i = 0;
    while (i < tris.length) {
      final tex = tris[i].material!.texture;
      final clear = tris[i].material!.clear != null;
      var j = i;
      while (j < tris.length &&
          identical(tris[j].material!.texture, tex) &&
          (tris[j].material!.clear != null) == clear &&
          (tris[j].material!.clear?.glow ?? false) ==
              (tris[i].material!.clear?.glow ?? false) &&
          j - i < 4096) {
        j++;
      }
      if (clear) {
        _drawClear(canvas, tris, i, j, tex, o);
      } else {
        _drawBatch(canvas, tris, i, j, tex, scene, o);
      }
      i = j;
    }
  }

  void _drawBatch(
    ui.Canvas canvas,
    List<_Tri> tris,
    int from,
    int to,
    ui.Image? tex,
    Scene scene,
    RenderOptions o,
  ) {
    final n = to - from;
    final pos = Float32List(n * 6),
        uv = Float32List(n * 6),
        col = Int32List(n * 3);
    final fogCol = Int32List(n * 3);
    var anyFog = false;
    final fr = (scene.fogColor >> 16) & 255,
        fg = (scene.fogColor >> 8) & 255,
        fb = scene.fogColor & 255;
    for (var t = 0; t < n; t++) {
      final tri = tris[from + t];
      final mc = tri.material!.color;
      final mr = _ch(mc, 16), mg = _ch(mc, 8), mb = _ch(mc, 0);
      pos.setRange(t * 6, t * 6 + 6, tri.xy);
      uv.setRange(t * 6, t * 6 + 6, tri.uv);
      for (var k = 0; k < 3; k++) {
        final over = o.keepHue ? _over(mr, mg, mb, tri.rgb, k) : 1.0;
        var r = (mr * tri.rgb[k * 3] / over * 255).clamp(0.0, 255.0);
        var g = (mg * tri.rgb[k * 3 + 1] / over * 255).clamp(0.0, 255.0);
        var b = (mb * tri.rgb[k * 3 + 2] / over * 255).clamp(0.0, 255.0);
        final fo = tri.fog[k];
        if (tex == null && fo > 0) {
          // Untextured: blend straight to the fog colour.
          r += (fr - r) * fo;
          g += (fg - g) * fo;
          b += (fb - b) * fo;
        } else if (fo > 0.004) {
          anyFog = true;
        }
        col[t * 3 + k] =
            (0xFF << 24) | (r.round() << 16) | (g.round() << 8) | b.round();
        fogCol[t * 3 + k] =
            ((fo * 255).round() << 24) | (fr << 16) | (fg << 8) | fb;
      }
    }
    stats.drawn += n;
    stats.batches++;
    stats.drawCalls++;
    if (tex == null) {
      canvas.drawVertices(
        ui.Vertices.raw(ui.VertexMode.triangles, pos, colors: col),
        ui.BlendMode.dst,
        ui.Paint(),
      );
      return;
    }
    final shader = _shader(tex, o);
    canvas.drawVertices(
      ui.Vertices.raw(
        ui.VertexMode.triangles,
        pos,
        textureCoordinates: uv,
        colors: col,
      ),
      ui.BlendMode.modulate,
      ui.Paint()..shader = shader,
    );
    if (anyFog) {
      stats.drawCalls++;
      canvas.drawVertices(
        ui.Vertices.raw(ui.VertexMode.triangles, pos, colors: fogCol),
        ui.BlendMode.dst,
        ui.Paint(),
      );
    }
  }

  ui.ImageShader _shader(ui.Image tex, RenderOptions o) {
    final key = (tex, o.smoothTextures);
    var shader = _shaders.remove(key);
    shader ??= ui.ImageShader(
      tex,
      ui.TileMode.repeated,
      ui.TileMode.repeated,
      Matrix4.identity().storage,
      filterQuality: o.smoothTextures
          ? ui.FilterQuality.low
          : ui.FilterQuality.none,
    );
    // (Newest last; the oldest go when there are too many.)
    _shaders[key] = shader;
    while (_shaders.length > shaderCacheSize) {
      ImageReleaser.instance.releaseShader(
        _shaders.remove(_shaders.keys.first),
      );
    }
    return shader;
  }

  /// See-through triangles (see [Clear]): a filter multiplied into what
  /// is drawn, a cover of their own colour, then their glints added.
  void _drawClear(
    ui.Canvas canvas,
    List<_Tri> tris,
    int from,
    int to,
    ui.Image? tex,
    RenderOptions o,
  ) {
    final n = to - from;
    final pos = Float32List(n * 6), uv = Float32List(n * 6);
    final filter = Int32List(n * 3),
        cover = Int32List(n * 3),
        glint = Int32List(n * 3);
    var anyCover = false, anyGlint = false;
    int argb(double a, double r, double g, double b) =>
        ((a.clamp(0.0, 1.0) * 255).round() << 24) |
        ((r.clamp(0.0, 1.0) * 255).round() << 16) |
        ((g.clamp(0.0, 1.0) * 255).round() << 8) |
        (b.clamp(0.0, 1.0) * 255).round();
    for (var t = 0; t < n; t++) {
      final tri = tris[from + t];
      final m = tri.material!, c = m.clear!;
      final mr = _ch(m.color, 16), mg = _ch(m.color, 8), mb = _ch(m.color, 0);
      pos.setRange(t * 6, t * 6 + 6, tri.xy);
      uv.setRange(t * 6, t * 6 + 6, tri.uv);
      for (var k = 0; k < 3; k++) {
        final keep = 1 - tri.fog[k], e = tri.edge[k];
        final i = t * 3 + k;
        filter[i] = argb(c.tint * keep, mr, mg, mb);
        // Its own colour, lit, lighter toward the rims.
        final w = c.glow ? 0.0 : e * 0.5;
        final over = o.keepHue ? _over(mr, mg, mb, tri.rgb, k) : 1.0;
        final r = mr * tri.rgb[k * 3] / over;
        final g = mg * tri.rgb[k * 3 + 1] / over;
        final b = mb * tri.rgb[k * 3 + 2] / over;
        final ca = (c.cover + c.edge * e) * keep;
        if (ca > 0.004) anyCover = true;
        cover[i] = argb(ca, r + (1 - r) * w, g + (1 - g) * w, b + (1 - b) * w);
        final ga = c.shine * (tri.glint[k] + e * 0.2) * keep;
        if (ga > 0.004) anyGlint = true;
        glint[i] = argb(ga, 1, 1, 1);
      }
    }
    stats.drawn += n;
    stats.batches++;
    final shader = tex == null ? null : _shader(tex, o);
    void pass(Int32List colors, ui.BlendMode mode) {
      stats.drawCalls++;
      if (shader == null) {
        canvas.drawVertices(
          ui.Vertices.raw(ui.VertexMode.triangles, pos, colors: colors),
          ui.BlendMode.dst,
          ui.Paint()..blendMode = mode,
        );
      } else {
        canvas.drawVertices(
          ui.Vertices.raw(
            ui.VertexMode.triangles,
            pos,
            textureCoordinates: uv,
            colors: colors,
          ),
          ui.BlendMode.modulate,
          ui.Paint()
            ..shader = shader
            ..blendMode = mode,
        );
      }
    }

    // (Glowing: no filter, its colour added.)
    final glow = n > 0 && tris[from].material!.clear!.glow;
    if (!glow) pass(filter, ui.BlendMode.multiply);
    if (anyCover) pass(cover, glow ? ui.BlendMode.plus : ui.BlendMode.srcOver);
    if (anyGlint) {
      stats.drawCalls++;
      canvas.drawVertices(
        ui.Vertices.raw(ui.VertexMode.triangles, pos, colors: glint),
        ui.BlendMode.dst,
        ui.Paint()..blendMode = ui.BlendMode.plus,
      );
    }
  }

  static bool _hasSkins(Node n) {
    if (n.skin != null) return true;
    for (final c in n.children) {
      if (_hasSkins(c)) return true;
    }
    return false;
  }

  /// Forget cached shaders (call when textures are replaced or filtering
  /// changes). The shaders (and so their pictures) are let go late,
  /// through [ImageReleaser]: a frame the driver is still drawing may use
  /// them.
  void clearCache() {
    for (final s in _shaders.values) {
      ImageReleaser.instance.releaseShader(s);
    }
    _shaders.clear();
  }
}
