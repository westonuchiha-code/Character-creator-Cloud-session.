/// The soft shadow a character, a car or any thing stands in: a flat
/// dark blot on the ground under it, multiplied into the ground (white
/// at its rim: no edge shows), so things sit in a place and are not laid
/// on it. One picture ([shadowPixels]: four blots), sized and slid by
/// the look ([shadowPlace]): firm and dark at noon, long at golden hour,
/// faint and wide under cloud.
///
/// The export carries the picture (`shadow_blots.png`) and each look's
/// numbers; a game with real shadows of its own leaves it out.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import 'look.dart';

/// The picture: [shadowSize] wide, four blots high ([ShadowBlot]).
const shadowSize = 64;

/// The blots of the picture, top to bottom: round ones for people and
/// anything upright, box ones (a rounded rectangle) for cars and
/// furniture; each soft or firm.
enum ShadowBlot { roundSoft, roundFirm, boxSoft, boxFirm }

/// What the middle of a blot multiplies the ground by (red, green,
/// blue: a little blue in it, as shade is lit by the sky).
const shadowDeep = (0.30, 0.32, 0.42);

/// The picture's pixels (ARGB, [shadowSize] by 4 x [shadowSize]).
Uint32List shadowPixels() {
  const s = shadowSize;
  final px = Uint32List(s * s * 4)..fillRange(0, s * s * 4, 0xFFFFFFFF);
  int shade(double k) {
    int ch(double v) => ((1 - (1 - v) * k) * 255).round().clamp(0, 255);
    return 0xFF000000 |
        ch(shadowDeep.$1) << 16 |
        ch(shadowDeep.$2) << 8 |
        ch(shadowDeep.$3);
  }

  double ease(double t) {
    final c = t.clamp(0.0, 1.0);
    return c * c * (3 - 2 * c);
  }

  for (var y = 0; y < s; y++) {
    for (var x = 0; x < s; x++) {
      final dx = (x + 0.5 - s / 2) / (s / 2), dy = (y + 0.5 - s / 2) / (s / 2);
      final r = math.sqrt(dx * dx + dy * dy);
      // (A rounded rectangle's distance out: 0 at the middle, 1 at the
      // picture's edge, its corners rounded.)
      final qx = math.max(0.0, dx.abs() - 0.45),
          qy = math.max(0.0, dy.abs() - 0.45);
      final b = 0.45 * math.max(dx.abs(), dy.abs()) / 0.45 < 0.45
          ? math.max(dx.abs(), dy.abs())
          : 0.45 + math.sqrt(qx * qx + qy * qy);
      // Soft: fading all the way from the middle. Firm: whole most of
      // the way out, then a short fade. Gone before the picture's edge.
      px[y * s + x] = shade(1 - ease(r / 0.94));
      px[(s + y) * s + x] = shade(1 - ease((r - 0.5) / 0.42));
      px[(2 * s + y) * s + x] = shade(1 - ease((b - 0.1) / 0.84));
      px[(3 * s + y) * s + x] = shade(1 - ease((b - 0.55) / 0.38));
    }
  }
  return px;
}

/// The picture as an engine3d texture.
Future<ui.Image> shadowImage() =>
    imageFromArgb(shadowPixels(), shadowSize, shadowSize * 4);

/// Where a thing's shadow lies and how it looks: its size on the ground
/// ([width] across the thing, [depth] along it), how far its middle is
/// from the thing's ([dx], [dz], in the thing's own space), how dark
/// ([strength], 0 to 1: how much of the blot's darkness is used) and
/// which blot.
class ShadowPlace {
  const ShadowPlace({
    required this.width,
    required this.depth,
    required this.dx,
    required this.dz,
    required this.strength,
    required this.blot,
  });
  final double width, depth, dx, dz, strength;
  final ShadowBlot blot;
}

/// The shadow of a thing [width] by [height] by [depth] (metres) under
/// [look]. [box]: a car's or a table's rounded rectangle (else round).
/// [turn]: how far the thing is turned (degrees, as [FarLight.turn]
/// counts), and [frameTurn] the look's (a look set out round the camera:
/// the camera's turn less 180), so the slide goes the right way in the
/// thing's own space. Null: the look has no shadow.
ShadowPlace? shadowPlace(
  LightingLook look, {
  required double width,
  required double height,
  required double depth,
  bool box = false,
  double turn = 0,
  double frameTurn = 0,
}) {
  final s = look.shadow;
  if (s.strength <= 0) return null;
  // How far the main light throws the thing's top, and which way (away
  // from the light, on the ground, in the thing's own space).
  final sun = look.sun;
  var along = 0.0, ax = 0.0, az = 0.0;
  if (s.stretch > 0 && sun.height > 0 && sun.height < 88) {
    final e = math.max(sun.height, 12.0) * math.pi / 180;
    along = s.stretch * math.min(height / math.tan(e), height * 1.5);
    final a = (sun.turn + frameTurn - turn) * math.pi / 180;
    ax = -math.sin(a);
    az = math.cos(a);
  }
  final spread = 1.15 + 0.5 * s.soft;
  return ShadowPlace(
    width: width * spread + ax.abs() * along,
    depth: depth * spread + az.abs() * along,
    dx: ax * along / 2,
    dz: az * along / 2,
    strength: s.strength.clamp(0.0, 1.0),
    blot: box
        ? (s.soft >= 0.5 ? ShadowBlot.boxSoft : ShadowBlot.boxFirm)
        : (s.soft >= 0.5 ? ShadowBlot.roundSoft : ShadowBlot.roundFirm),
  );
}

/// How far over the ground a shadow lies (metres).
const shadowLift = 0.02;

/// A shadow as a node to put under a thing (a child of the thing's own
/// node, at its feet: it moves and turns with it). [image]: the picture
/// ([shadowImage], made once and shared). Named `shadow`.
Node shadowNode(ui.Image image, ShadowPlace p) {
  const n = 4;
  const e = 0.5 / shadowSize;
  final v0 = p.blot.index / 4 + e / 4, v1 = (p.blot.index + 1) / 4 - e / 4;
  final pos = <double>[], uvs = <double>[], nor = <double>[];
  final idx = <int>[];
  for (var j = 0; j <= n; j++) {
    for (var i = 0; i <= n; i++) {
      final s = i / n, t = j / n;
      pos.addAll([
        p.dx + (s - 0.5) * p.width,
        shadowLift,
        p.dz + (t - 0.5) * p.depth,
      ]);
      nor.addAll([0, 1, 0]);
      uvs.addAll([e + s * (1 - 2 * e), v0 + t * (v1 - v0)]);
    }
  }
  for (var j = 0; j < n; j++) {
    for (var i = 0; i < n; i++) {
      final a = j * (n + 1) + i, b = a + 1, c = a + n + 1, d = c + 1;
      idx.addAll([a, c, b, b, c, d]);
    }
  }
  return Node(
    name: 'shadow',
    mesh: Mesh(
      positions: Float32List.fromList(pos),
      normals: Float32List.fromList(nor),
      uvs: Float32List.fromList(uvs),
      indices: Uint32List.fromList(idx),
    ),
    material: Surface(
      texture: image,
      lit: false,
      clear: Clear(tint: p.strength, cover: 0, edge: 0, shine: 0),
      name: 'shadow',
    ),
  );
}
