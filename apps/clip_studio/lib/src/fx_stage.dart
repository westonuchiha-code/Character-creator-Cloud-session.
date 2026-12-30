/// vfx_kit effects in an engine3d scene, for movies: each flipbook frame
/// drawn on a camera-facing quad that stands in its place in the scene
/// (someone in front of a cloud covers it; someone behind is hidden by
/// it), cut out with a screen-door dither as the PS1 drew see-through
/// things; and a model materialising out of an effect by the effect's
/// own [Reveal] (engine3d's [Dissolve]), so a movie plays exactly what a
/// game reads from the effect's sidecar.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart' show RoomDesign, thingLightJson;
import 'package:vfx_kit/vfx_kit.dart' hide BlendMode, Key;
import 'package:vfx_kit/vfx_kit.dart' as vfx show BlendMode;

/// The light [area] (a Room Creator area, at its own time of day) puts on
/// things, for [FxBook.load]: its `onThings.multiply`, as a game reads it.
int fxLightIn(RoomDesign area) =>
    parseArgbHex(thingLightJson(area)['multiply']! as String);

/// An effect's flipbook, ready to draw: one surface a frame.
class FxBook {
  FxBook._(this.fx, this.frames);
  final VfxEffect fx;
  final List<Surface> frames;

  /// Renders every frame of [fx], its drawing [size] pixels square and
  /// the room round it (vfx_kit's own rasteriser), and cuts each out: a texel shows where its opacity beats
  /// a 4 x 4 ordered dither, so thin smoke is a sparse screen of pixels.
  /// Additive effects are cut out by brightness.
  ///
  /// [light]: the scene's light on things ([fxLightIn] of a Room Creator
  /// area, or 0xFFRRGGBB): what of the effect takes the scene's light
  /// (smoke, dust, water) is multiplied by it, what glows (fire, sparks)
  /// is not.
  static Future<FxBook> load(
    VfxEffect fx, {
    int size = 192,
    int light = 0xFFFFFFFF,
  }) async {
    final out = <Surface>[];
    for (final raw in renderFrames(fx, size: size, room: true)) {
      final f = litImage(fx, raw, light);
      final px = Uint32List(f.width * f.height);
      for (var y = 0; y < f.height; y++) {
        for (var x = 0; x < f.width; x++) {
          final i = (y * f.width + x) * 4;
          final r = f.rgba[i], g = f.rgba[i + 1], b = f.rgba[i + 2];
          // (By its own brightness, whatever the scene's light.)
          final a = fx.blend == vfx.BlendMode.additive
              ? raw.rgba.sublist(i, i + 4).reduce(math.max)
              : f.rgba[i + 3];
          final keep = a / 255 > (_bayer[(y & 3) * 4 + (x & 3)] + 0.5) / 16;
          px[y * f.width + x] = keep ? 0xFF000000 | r << 16 | g << 8 | b : 0;
        }
      }
      out.add(
        Surface(
          texture: await imageFromArgb(px, f.width, f.height),
          lit: false,
          fogged: false,
          doubleSided: true,
          crisp: true,
          name: fx.name,
        ),
      );
    }
    return FxBook._(fx, out);
  }

  static const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

  /// The frame [local] seconds in (null before it starts or after a
  /// one-shot ends).
  Surface? frameAt(double local) {
    if (local < 0) return null;
    var i = (local * fx.fps).floor();
    if (fx.loop) {
      i %= frames.length;
    } else if (i >= frames.length) {
      return null;
    }
    return frames[i];
  }
}

/// One effect playing in the scene from [start] (seconds), its pivot at
/// [where] (it can move), aimed along [aim] (for effects authored aimed,
/// like a jet), [scale] times its billboard size, until [until] if given
/// (a loop otherwise plays on).
class FxCue {
  FxCue(
    this.book,
    this.start,
    this.where, {
    this.aim,
    this.scale = 1,
    this.until,
  });
  final FxBook book;
  final double start, scale;
  final double? until;
  final Vector3 Function(double t) where;
  final Vector3 Function(double t)? aim;
}

/// The effects of a movie: [place] puts the cues playing at a moment on
/// quads facing the camera, under [root] (add it to the scene once).
class FxStage {
  final root = Node(name: 'fx');
  final cues = <FxCue>[];

  void add(FxCue c) => cues.add(c);

  /// Shows what plays at [t], facing [cam].
  void place(Camera cam, double t) {
    root.children.clear();
    final fwd = cam.forward;
    final right = fwd.cross(Vector3(0, 1, 0))..normalize();
    final up = right.cross(fwd)..normalize();
    for (final c in cues) {
      if (c.until != null && t >= c.until!) continue;
      final s = c.book.frameAt(t - c.start);
      if (s == null) continue;
      final fx = c.book.fx;
      final at = c.where(t);
      // Turned in the camera's plane so its authored right runs along
      // the aim as seen.
      var turn = 0.0;
      final aim = c.aim?.call(t);
      if (aim != null && fx.aimDegrees != null) {
        turn =
            math.atan2(aim.dot(up), aim.dot(right)) -
            fx.aimDegrees! * math.pi / 180;
      }
      final m = fx.frameMetres * c.scale;
      final ax = right * math.cos(turn) + up * math.sin(turn);
      final ay = up * math.cos(turn) - right * math.sin(turn);
      final x0 = -fx.framePivotX * m, x1 = (1 - fx.framePivotX) * m;
      final y0 = -(1 - fx.framePivotY) * m, y1 = fx.framePivotY * m;
      Vector3 corner(double x, double y) => at + ax * x + ay * y;
      final cs = [
        corner(x0, y1),
        corner(x1, y1),
        corner(x1, y0),
        corner(x0, y0),
      ];
      final pos = Float32List(12), nrm = Float32List(12);
      for (var k = 0; k < 4; k++) {
        pos.setAll(k * 3, [cs[k].x, cs[k].y, cs[k].z]);
        nrm.setAll(k * 3, [-fwd.x, -fwd.y, -fwd.z]);
      }
      root.add(
        Node(
          name: fx.name,
          mesh: Mesh(
            positions: pos,
            normals: nrm,
            uvs: Float32List.fromList([0, 0, 1, 0, 1, 1, 0, 1]),
            indices: Uint32List.fromList([0, 2, 1, 0, 3, 2]),
          ),
          material: s,
        ),
      );
    }
  }
}

/// A model materialising by an effect's [Reveal] (its sidecar's
/// `reveal`), the effect having started at [start]: not there before,
/// built up piece by piece with a glowing front, whole after.
class Materialiser {
  Materialiser(this.model, this.reveal, this.start)
    : _dissolve = Dissolve(model, key: reveal.key),
      _edge = Surface(color: reveal.edgeColour, lit: false, fogged: false);

  final Node model;
  final Reveal reveal;
  final double start;
  final Dissolve _dissolve;
  final Surface _edge;

  /// When it is whole.
  double get done => start + reveal.end;

  /// Shows it as it is at [t].
  void at(double t) {
    final p = reveal.progress(t - start);
    if (p <= 0) {
      model.visible = false;
      _dissolve.restore();
      return;
    }
    model.visible = true;
    if (p >= 1) {
      _dissolve.restore();
      return;
    }
    _dissolve.apply(
      front: p * (1 + reveal.edge),
      band: reveal.edge,
      edge: _edge,
    );
  }
}
