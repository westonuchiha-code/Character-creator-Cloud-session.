// lib/src/ob_boombox_object.dart
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'kg_shapes.dart';
import 'pack_art.dart' show to15;
import 'skater_art.dart';
import 'skater_graphics.dart' show Art;

const _face = 'ob_boombox_face';
const _silver = 0xFFC8D0DA, _ink = 0xFF1E1A2A, _pink = 0xFFFF388C;
const _lime = 0xFFC8F442, _white = 0xFFFFFFFF;
const _zero = 0.0; // Bilateral centreline.
const _width = 0.46, _height = 0.28; // Cell envelope including grip.
const _shellH = 0.188, _shellD = 0.17; // Feet use the bottom 12 mm.
const _shellY = 0.106, _shellZ = -0.015; // Back -100 mm, front +70 mm.
const _footX = 0.156, _footY = 0.010; // Paired rubber runners.
const _footW = 0.068, _footH = 0.020, _footD = 0.13; // 8 mm embed.
const _postX = 0.124, _postY = 0.222; // Uprights overlap shell and grip.
const _postW = 0.024, _postH = 0.060, _postD = 0.026; // Square stock.
const _gripW = 0.28, _gripH = 0.028, _gripD = 0.036; // Printed carry bar.
const _gripY = _height - _gripH / 2; // Top at 280 mm.
const _speakerX = 0.144, _speakerY = 0.105; // Matched left/right axes.
const _root = 0.072, _lip = 0.094, _crest = 0.100; // Drum depths.
const _edge = 0.096, _apex = 0.081; // Recessed cone stays above shell.
const _outerR = 0.075, _bevelR = 0.070, _innerR = 0.061; // Lime surround.
const _sides = 10; // Facets per drum.
const _rimR = 0.078, _rimTop = 0.083; // Surround's straight rim.
const _deckW = 0.118, _deckH = 0.066, _deckD = 0.010; // Tape bezel.
const _deckY = 0.108,
    _deckZ = 0.077; // Back 2 mm off the case, front 12 mm proud.
const _barW = 0.012,
    _barD = 0.0085,
    _barZ = 0.08825; // Back 2 mm off the bezel.
const _barPitch = 0.021, _barBase = 0.091; // Common lower edge.
const _bars = [0.018, 0.032, 0.026, 0.036]; // Four beat heights.
const _ledW = 0.012, _ledH = 0.010, _ledD = 0.019; // Five light pipes.
const _ledPitch = 0.019, _ledY = 0.165, _ledZ = 0.072; // Above tape.
const _lightY = 0.14, _lightZ = 0.12; // Virtual emitter ahead of panel.
const _tw = 32, _th = 16; // Source picture dimensions.

final obObjects = <RoomObjectType>[
  RoomObjectType(
    'obBoombox',
    'Boombox',
    'Electronics',
    1,
    1,
    _height,
    _shape,
    small: true,
    tags: const RoomTags(
      light: LightTag(_zero, _lightY, _lightZ, colour: 0xFFFF7AC8, range: 3),
      sound: 'boombox',
    ),
  ),
];

// Assign the art only to +Z. Other faces sample the dark corner texel.
void _panel(
  ShapeKit k,
  double w,
  double h,
  double d,
  double y,
  double z,
  double u,
  double v,
  double spanU,
  double spanV,
) {
  final m = boxMesh(w, h, d, split: 1);
  for (var i = 0; i < m.positions.length ~/ 3; i++) {
    final front = m.normals[3 * i + 2] > 0.9;
    final a = m.positions[3 * i] / w + 0.5;
    final b = 0.5 - m.positions[3 * i + 1] / h;
    m.uvs[2 * i] = (front ? u + a * spanU : 0.5) / _tw;
    m.uvs[2 * i + 1] = (front ? v + b * spanV : 0.5) / _th;
  }
  k.mesh(
    m,
    _white,
    at: Vector3(_zero, y, z),
    tex: _face,
    map: const TexMap.mesh(),
  );
}

// Rigid +90 degree X rotation. Keep the loft winding and facet normals.
void _speaker(ShapeKit k, double side) {
  final at = Vector3(side * _speakerX, _speakerY, _zero);
  void place(Mesh m, bool cone) {
    final u = side < 0 ? 5.0 : 27.0; // Grille centres in texels.
    const v = 11.0, radius = 4.85; // Keep samples inside each 10x10 patch.
    for (var i = 0; i < m.positions.length ~/ 3; i++) {
      final j = 3 * i;
      for (final a in [m.positions, m.normals]) {
        final y = a[j + 1];
        a[j + 1] = -a[j + 2];
        a[j + 2] = y;
      }
      if (cone) {
        m.uvs[2 * i] = (u + radius * m.positions[j] / _innerR) / _tw;
        m.uvs[2 * i + 1] = (v - radius * m.positions[j + 1] / _innerR) / _th;
      }
    }
    k.mesh(
      m,
      cone ? _white : _lime,
      at: at,
      tex: cone ? _face : 'plastic',
      map: cone ? const TexMap.mesh() : const TexMap(0.5, 0.5),
    );
  }

  const join = KgRing(_edge, _innerR, _innerR);
  // A stepped surround: a straight rim, a chamfer in, a lip, then the
  // slope down to the dish.
  place(
    kgLoft(const [
      KgRing(_root, _rimR, _rimR),
      KgRing(_rimTop, _rimR, _rimR),
      KgRing(_rimTop + 0.004, _outerR, _outerR),
      KgRing(_lip, _outerR, _outerR),
      KgRing(_crest, _bevelR, _bevelR),
      join,
    ], _sides),
    false,
  );
  place(kgLoft(const [join], _sides, apexY: _apex), true);
}

// The case: three boxes pushed into each other, so every long edge is
// taken off in two steps (a 12 mm bevel; the builder cuts what is inside).
void _case(ShapeKit k) {
  const bev = 0.012, h = _shellH, d = _shellD, w = _width;
  void plastic(double bh, double bd) => k.box(
    w,
    bh,
    bd,
    _silver,
    0,
    _shellY,
    _shellZ,
    tex: 'plastic',
    map: kgGrain,
  );
  plastic(h - 2 * bev, d);
  plastic(h, d - 2 * bev);
  plastic(h - bev, d - bev);
}

// A round control on the front: a dial, [r] wide, [out] proud of [z0].
void _dial(ShapeKit k, double x, double y, double z0, double r, double out) {
  final m = kgLoft(
    [KgRing(0, r, r), KgRing(out * 0.7, r, r), KgRing(out, r * 0.78, r * 0.78)],
    8,
    apexY: out,
  );
  for (var i = 0; i < m.positions.length ~/ 3; i++) {
    final j = 3 * i;
    for (final a in [m.positions, m.normals]) {
      final y = a[j + 1];
      a[j + 1] = -a[j + 2];
      a[j + 2] = y;
    }
  }
  k.mesh(
    m,
    _ink,
    at: Vector3(x, y, z0),
    tex: 'plastic',
    map: const TexMap(0.5, 0.5),
  );
}

void _shape(ShapeKit k) {
  void plastic(
    double w,
    double h,
    double d,
    int c,
    double x,
    double y,
    double z,
  ) => k.box(w, h, d, c, x, y, z, tex: 'plastic', map: const TexMap(0.5, 0.5));
  _case(k);
  const front = _shellZ + _shellD / 2; // The case's front face.
  for (final side in [-1.0, 1.0]) {
    plastic(_footW, _footH, _footD, _ink, side * _footX, _footY, _shellZ);
    // Handle posts, each on a collar sitting on the case's top.
    plastic(_postW, _postH, _postD, _pink, side * _postX, _postY, _shellZ);
    plastic(0.036, 0.010, 0.042, _ink, side * _postX, 0.205, _shellZ);
    _speaker(k, side);
  }
  // The deck's door: a frame round it set into the case front, the door
  // proud of the frame.
  const fd = 0.0075, fz = front + fd / 2 - 0.002, fw = 0.009;
  const gx = _deckW / 2, gy = _deckH / 2;
  plastic(_deckW + 2 * fw, fw, fd, _ink, 0, _deckY + gy + fw / 2, fz);
  plastic(_deckW + 2 * fw, fw, fd, _ink, 0, _deckY - gy - fw / 2, fz);
  plastic(fw, _deckH, fd, _ink, gx + fw / 2, _deckY, fz);
  plastic(fw, _deckH, fd, _ink, -gx - fw / 2, _deckY, fz);
  // Transport keys and two dials under the deck, proud of the case.
  const keyY = 0.047, keyD = 0.010;
  for (final (i, c) in [_pink, _lime, _pink].indexed) {
    plastic(
      0.017,
      0.020,
      keyD,
      c,
      (i - 1) * 0.022,
      keyY,
      front + keyD / 2 - 0.002,
    );
  }
  for (final side in [-1.0, 1.0]) {
    _dial(k, side * 0.049, keyY, front - 0.002, 0.0095, 0.013);
  }
  // A short whip aerial at the back corner, leaning in.
  kgRod(
    k,
    Vector3(0.19, 0.209, -0.075),
    Vector3(0.17, 0.274, -0.075),
    0.006,
    _silver,
  );
  plastic(0.012, 0.008, 0.012, _lime, 0.1695, 0.2745, -0.075);
  plastic(0.016, 0.008, 0.016, _ink, 0.19, 0.204, -0.075);
  // Grip and tape window rectangle coordinates in source pixels.
  _panel(k, _gripW, _gripH, _gripD, _gripY, _shellZ, 0, 0, 32, 6);
  _panel(k, _deckW, _deckH, _deckD, _deckY, _deckZ, 10, 6, 12, 10);
  for (final (i, h) in _bars.indexed) {
    k.box(
      _barW,
      h,
      _barD,
      0xFFFF7AC8,
      (i - 1.5) * _barPitch,
      _barBase + h / 2,
      _barZ,
      group: 'glow',
    );
  }
  for (var i = 0; i < 5; i++) {
    k.box(
      _ledW,
      _ledH,
      _ledD,
      i < 3
          ? _lime
          : i == 3
          ? 0xFFFFBB42
          : _pink,
      (i - 2) * _ledPitch,
      _ledY,
      _ledZ,
      group: 'glow',
    );
  }
}

// Spread into roomTextures. The picture is read from assets/art/
// ob_boombox_face.pixelforge.json (a Pixel Forge file) when baked; this is
// the code that draws it (tool/export_art_test.dart writes the file).
final obTextures = <String, RoomTexture>{
  _face: RoomTexture.drawn(_face, _tw, _th, boomboxFaceArt),
};

/// The boombox's 32x16 face: NEO-FM on the grip (rows 0-5), a dotted
/// speaker cone left and right (x 0-9 / 22-31, rows 6-15) and the tape
/// window (x 10-21, rows 6-15). Texel (0,0) is the dark the panel sides use.
Uint32List boomboxFaceArt() {
  final a = Art(_tw, _th);
  final ink = to15(0xFF1E1A2A), slate = to15(0xFF39415A);
  final steel = to15(0xFF62738B), pale = to15(0xFF949CAC);
  final white = to15(0xFFF4EEDC), pinkC = to15(0xFFFF388C);
  final limeC = to15(0xFFC8F442), rose = to15(0xFFE67BA4);
  final plum = to15(0xFF522952);
  a.fill(ink);
  // NEO-FM: 3-wide letters, 5 tall, from row 0 (row 5 stays ink).
  const glyphs = {
    'N': ['1001', '1101', '1011', '1001', '1001'],
    'E': ['111', '100', '110', '100', '111'],
    'O': ['111', '101', '101', '101', '111'],
    'F': ['111', '100', '110', '100', '100'],
    'M': ['10001', '11011', '10101', '10001', '10001'],
  };
  var x = 2;
  void letter(String ch, int col) {
    final g = glyphs[ch]!;
    for (var r = 0; r < 5; r++) {
      for (var c = 0; c < g[r].length; c++) {
        if (g[r][c] == '1') a.set(x + c, r, col);
      }
    }
    x += g[0].length + 1;
  }

  letter('N', white);
  letter('E', white);
  letter('O', white);
  a.rect(x, 2, 3, 1, limeC); // the dash
  x += 4;
  letter('F', pinkC);
  letter('M', pinkC);
  // Speaker cones: a dotted ring pattern round (cx, 11), dust cap in the
  // middle. The samples stay within 4.85 texels of the centre.
  for (final cx in [5.0, 27.0]) {
    for (var y = 6; y < 16; y++) {
      for (var px = cx.toInt() - 5; px < cx.toInt() + 5; px++) {
        final dx = px + 0.5 - cx, dy = y + 0.5 - 11.0;
        final r = math.sqrt(dx * dx + dy * dy);
        if (r > 4.95) continue;
        a.set(
          px,
          y,
          r < 1.6
              ? pale
              : (px + y).isEven
              ? steel
              : slate,
        );
      }
    }
  }
  // Tape window: rose top edge and left edge, plum bottom and right edge.
  a.rect(10, 6, 12, 1, rose);
  a.rect(10, 15, 12, 1, plum);
  a.rect(10, 7, 1, 8, rose);
  a.rect(21, 7, 1, 8, plum);
  a.rect(11, 8, 10, 6, slate);
  for (final rx in [12, 18]) {
    a.rect(rx, 9, 3, 3, ink);
    a.set(rx + 1, 10, pale);
  }
  a.rect(15, 12, 3, 1, steel);
  return a.px;
}
