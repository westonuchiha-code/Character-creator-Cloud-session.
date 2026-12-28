/// A MOCK-UP (nothing in the creators uses it): a room built as always,
/// drawn in a natural look. No model changes: each part's material
/// decides which photo tile goes on it and how its colour is muted, and
/// the light (a low sun with shadows, dark corners, grime) is worked out
/// for each corner of its surfaces, cut finer for it.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart';

/// What a surface is really made of.
enum Stuff {
  wood('propWood', 0.9),
  boards('boards', 0.95),
  paintedWood('propPaint', 0.8),
  paintedMetal('propChipPaint', 1.1),
  steel('propSteel', 0.7),
  galvanised('sheet', 1.6),
  concrete('factoryConcrete', 2.2),
  plaster('stucco', 2.2),
  slabs('slab', 1.4),
  stucco('stucco', 2),
  cast('cast', 2),
  shutter('shutter', 1),
  card('propCardboard', 0.7),
  cloth('thatch', 0.16),
  rubber('asphalt', 0.5),
  plastic('stucco', 0.6),
  ceramic('stucco', 0.5),
  leaf('leaf', 0.3),
  rock('rock', 0.7),
  picture('', 1);

  const Stuff(this.tile, this.metres);
  final String tile;

  /// How wide one repeat of the tile is.
  final double metres;
}

final Map<String, (int, Uint8List)> _tiles = () {
  final out = <String, (int, Uint8List)>{};
  for (final f in ['nature_photos', 'dungeon_photos']) {
    final s = File('../../packages/room_kit/lib/src/$f.g.dart')
        .readAsStringSync();
    for (final m in RegExp(
      r"'(\w+)': \(\s*(\d+),((?:\s*'[A-Za-z0-9+/=]+',?)+)\s*\)",
    ).allMatches(s)) {
      final b = [for (final q in RegExp("'([^']+)'").allMatches(m[3]!)) q[1]!]
          .join();
      out[m[1]!] = (int.parse(m[2]!), base64Decode(b));
    }
  }
  return out;
}();

double _hash(int x, int y, int s) {
  var h = x * 374761393 + y * 668265263 + s * 1274126177;
  h = (h ^ (h >> 13)) * 1274126177 & 0x7fffffff;
  return ((h ^ (h >> 16)) & 0xffff) / 65535;
}

/// Smooth noise, 0..1, repeating every [n] cells.
double _noise(double x, double y, int n, int seed) {
  final xi = x.floor(), yi = y.floor();
  double at(int a, int b) => _hash(a % n, b % n, seed);
  double ease(double t) => t * t * (3 - 2 * t);
  final fx = ease(x - xi), fy = ease(y - yi);
  final a = at(xi, yi) * (1 - fx) + at(xi + 1, yi) * fx;
  final b = at(xi, yi + 1) * (1 - fx) + at(xi + 1, yi + 1) * fx;
  return a * (1 - fy) + b * fy;
}

int _rgb(num r, num g, num b) =>
    0xFF000000 |
    r.round().clamp(0, 255) << 16 |
    g.round().clamp(0, 255) << 8 |
    b.round().clamp(0, 255);
int _mix(int a, int b, double k) => _rgb(
  (a >> 16 & 255) * (1 - k) + (b >> 16 & 255) * k,
  (a >> 8 & 255) * (1 - k) + (b >> 8 & 255) * k,
  (a & 255) * (1 - k) + (b & 255) * k,
);
int _times(int a, double k) =>
    _rgb((a >> 16 & 255) * k, (a >> 8 & 255) * k, (a & 255) * k);

(double, double, double) _hsl(int c) {
  final r = (c >> 16 & 255) / 255,
      g = (c >> 8 & 255) / 255,
      b = (c & 255) / 255;
  final hi = math.max(r, math.max(g, b)), lo = math.min(r, math.min(g, b));
  final l = (hi + lo) / 2, d = hi - lo;
  if (d < 1e-4) return (0, 0, l);
  final s = l > 0.5 ? d / (2 - hi - lo) : d / (hi + lo);
  final h = hi == r
      ? (g - b) / d + (g < b ? 6 : 0)
      : (hi == g ? (b - r) / d + 2 : (r - g) / d + 4);
  return (h * 60, s, l);
}

int _fromHsl(double h, double s, double l) {
  double f(double n) {
    final k = (n + h / 30) % 12;
    return l -
        s *
            math.min(l, 1 - l) *
            math.max(-1, math.min(math.min(k - 3, 9 - k), 1));
  }

  return _rgb(f(0) * 255, f(8) * 255, f(4) * 255);
}

/// [c] as a faded, natural paint: pinks and purples turn to oxide red
/// and slate, the rest keep their hue, greyed. [strong]: warning paint
/// (cones, barriers), which really is bright, only dirty.
int natural(int c, {bool strong = false}) {
  var (h, s, l) = _hsl(c);
  if (h > 285 && h < 350) h = 8;
  if (h >= 245 && h <= 285) h = 215;
  s = strong ? math.min(s * 0.78, 0.72) : math.min(s * 0.42, 0.3);
  l = 0.09 + l * (strong ? 0.74 : 0.74);
  return _mix(_fromHsl(h, s, l), 0xFF8A7C66, strong ? 0.06 : 0.14);
}

int _wood(int c) {
  final l = _hsl(c).$3;
  return _mix(0xFF453224, 0xFFB48E62, ((l - 0.15) / 0.6).clamp(0.0, 1.0));
}

/// Which material a part is: by its texture first, then (flat colours)
/// by what it is part of and its colour.
Stuff stuffOf(String object, String material, int colour) {
  final m = material.contains(':') ? material.split(':')[1] : material;
  bool on(String s) => object.contains(s);
  if (material.startsWith('building:')) {
    if (m.startsWith('sheet')) return Stuff.galvanised;
    if (m.startsWith('stucco')) return Stuff.stucco;
    if (m.startsWith('cast')) return Stuff.cast;
    if (m.startsWith('shutter')) return Stuff.shutter;
    return Stuff.picture;
  }
  switch (m) {
    case 'np_boards':
      return Stuff.boards;
    case 'dg_wood' || 'wood' || 'bk_wicker' || 'dg_barrel':
      return Stuff.wood;
    case 'worn':
      return on('Fridge') ||
              on('Range') ||
              on('Sink') ||
              on('Kettle') ||
              on('Pendant')
          ? Stuff.paintedMetal
          : Stuff.paintedWood;
    case 'ph_enamel':
      return on('Cabinet') || on('Bedside')
          ? Stuff.paintedWood
          : Stuff.paintedMetal;
    case 'ph_gunmetal' || 'ph_silver_chrome' || 'ph_brass':
      return Stuff.steel;
    case 'ph_rubber':
      return Stuff.rubber;
    case 'ph_plastic':
      return on('Pendant') ? Stuff.paintedMetal : Stuff.plastic;
    case 'dg_cardboard':
      return Stuff.card;
    case 'np_concrete':
      return Stuff.concrete;
    case 'nt_rock':
      return Stuff.rock;
    case 'floor' || 'walls' || 'ceiling' || 'shell':
      return Stuff.plaster;
    case 'objects':
      final (h, s, l) = _hsl(colour);
      if (on('rug')) return Stuff.cloth;
      if (on('plant')) return h > 70 && h < 170 ? Stuff.leaf : Stuff.rubber;
      if (on('Urn') || on('mug')) return Stuff.ceramic;
      if (on('Barrier') || on('WarnPosts')) return Stuff.paintedMetal;
      if (on('table') || on('crate') || on('Crate')) {
        return h > 15 && h < 50 && s < 0.7 ? Stuff.wood : Stuff.plastic;
      }
      if (h > 14 && h < 40 && s > 0.2 && s < 0.6 && l < 0.6) return Stuff.wood;
      if (s < 0.18) return l > 0.8 ? Stuff.ceramic : Stuff.steel;
      return Stuff.plastic;
  }
  return Stuff.picture;
}

/// The colour a surface of [s] gets for the creator's colour [c].
int colourOf(Stuff s, int c, String object) {
  final warning =
      object.contains('Barri') ||
      object.contains('Cone') ||
      object.contains('Warn');
  return switch (s) {
    Stuff.wood || Stuff.boards => _wood(c),
    Stuff.card => _mix(natural(c), 0xFF9A7B55, 0.5),
    Stuff.leaf => _mix(natural(c), 0xFF4A5530, 0.55),
    Stuff.steel => _mix(natural(c), 0xFF6A6864, 0.5),
    Stuff.galvanised => _mix(natural(c), 0xFF7E8078, 0.35),
    Stuff.stucco || Stuff.cast => _mix(natural(c), 0xFF8C857A, 0.35),
    _ => natural(c, strong: warning),
  };
}

/// The picture of [s] in [colour], [n] texels square: the photo's own
/// grain (not cut to steps), stains, and wear down to what is under the
/// paint.
Uint32List paintStuff(Stuff s, int colour, int n) {
  final (size, tile) = _tiles[s.tile]!;
  double g(double x, double y) {
    final xi = x.floor(), yi = y.floor(), fx = x - xi, fy = y - yi;
    double at(int a, int b) => (tile[(b % size) * size + a % size] - 128) / 128;
    return (at(xi, yi) * (1 - fx) + at(xi + 1, yi) * fx) * (1 - fy) +
        (at(xi, yi + 1) * (1 - fx) + at(xi + 1, yi + 1) * fx) * fy;
  }

  final deep = switch (s) {
    Stuff.plastic || Stuff.ceramic => 0.5,
    Stuff.plaster || Stuff.stucco || Stuff.concrete => 1.0,
    Stuff.paintedMetal || Stuff.paintedWood => 0.8,
    Stuff.leaf || Stuff.wood => 1.0,
    Stuff.boards => 0.7,
    Stuff.slabs => 0.75,
    _ => 0.95,
  };
  final chip = switch (s) {
    Stuff.paintedWood => 0.30,
    Stuff.paintedMetal => 0.27,
    Stuff.galvanised => 0.25,
    Stuff.steel => 0.27,
    _ => 0.0,
  };
  final under = switch (s) {
    Stuff.paintedWood => 0xFF7A6048,
    _ => 0xFF6B4630,
  };
  final out = Uint32List(n * n);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final u = x / n, v = y / n;
      final grain = g(u * size, v * size);
      final stain =
          _noise(u * 4, v * 4, 4, 1) * 0.6 + _noise(u * 9, v * 9, 9, 2) * 0.4;
      final fine = _noise(u * 24, v * 24, 24, 3);
      final dirt = s == Stuff.plaster ? 0.35 : 1.0;
      var c = _times(
        colour,
        (1 + grain * deep) * (1 + (stain * 0.34 - 0.18) * dirt),
      );
      c = _mix(c, 0xFF4A3E30, (0.5 - stain).clamp(0.0, 0.3) * 0.7 * dirt);
      if (chip > 0) {
        final k = ((chip - (stain * 0.62 + fine * 0.38) - grain * 0.12) * 14)
            .clamp(0.0, 1.0);
        c = _mix(c, _times(under, 0.8 + fine * 0.5 + grain), k * 0.85);
      }
      out[y * n + x] = c;
    }
  }
  return out;
}

/// A drawn picture (labels, dials, food) greyed and aged.
Uint32List agePicture(Uint32List px) => Uint32List.fromList([
  for (final c in px)
    (c & 0xFF000000) |
        (_mix(natural(c, strong: true), natural(c), 0.55) & 0xFFFFFF),
]);

class _Tri {
  _Tri(this.p, this.n, this.uv, this.object, this.stuff, this.key);
  final List<Vector3> p, n;
  final List<(double, double)> uv;
  final String object;
  final Stuff stuff;
  final String key;
}

/// Boxes of triangles, for asking whether something is in the way.
class _Tree {
  _Tree(this.t) : ids = List.generate(t.length, (i) => i) {
    if (t.isNotEmpty) _split(0, t.length);
  }
  final List<List<Vector3>> t;
  final List<int> ids;
  final nodes = <(Vector3, Vector3, int, int, int, int)>[];

  int _split(int a, int b) {
    final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
    for (var i = a; i < b; i++) {
      for (final p in t[ids[i]]) {
        Vector3.min(lo, p, lo);
        Vector3.max(hi, p, hi);
      }
    }
    final me = nodes.length;
    nodes.add((lo, hi, a, b, -1, -1));
    if (b - a > 6) {
      final d = hi - lo;
      final k = d.x > d.y && d.x > d.z ? 0 : (d.y > d.z ? 1 : 2);
      double mid(int i) => t[i][0][k] + t[i][1][k] + t[i][2][k];
      final part = ids.sublist(a, b)..sort((x, y) => mid(x).compareTo(mid(y)));
      ids.setRange(a, b, part);
      final m = (a + b) ~/ 2;
      final l = _split(a, m), r = _split(m, b);
      nodes[me] = (lo, hi, a, b, l, r);
    }
    return me;
  }

  bool blocked(Vector3 o, Vector3 d, double far) {
    if (nodes.isEmpty) return false;
    final stack = [0];
    while (stack.isNotEmpty) {
      final (lo, hi, a, b, l, r) = nodes[stack.removeLast()];
      var t0 = 0.0, t1 = far;
      for (var k = 0; k < 3; k++) {
        final inv = 1 / (d[k].abs() < 1e-9 ? 1e-9 : d[k]);
        final x = (lo[k] - o[k]) * inv, y = (hi[k] - o[k]) * inv;
        t0 = math.max(t0, math.min(x, y));
        t1 = math.min(t1, math.max(x, y));
      }
      if (t0 > t1) continue;
      if (l >= 0) {
        stack
          ..add(l)
          ..add(r);
        continue;
      }
      for (var i = a; i < b; i++) {
        final q = t[ids[i]];
        final e1 = q[1] - q[0], e2 = q[2] - q[0];
        final h = d.cross(e2);
        final det = e1.dot(h);
        if (det.abs() < 1e-12) continue;
        final s = o - q[0];
        final u = s.dot(h) / det;
        if (u < 0 || u > 1) continue;
        final c = s.cross(e1);
        final v = d.dot(c) / det;
        if (v < 0 || u + v > 1) continue;
        final w = e2.dot(c) / det;
        if (w > 0.004 && w < far) return true;
      }
    }
    return false;
  }
}

/// The light of a place: where the sun comes from (towards the ground)
/// and the colours of the sun, the sky's own light and the lamps.
class NaturalLight {
  const NaturalLight({
    required this.sun,
    required this.sunColour,
    required this.sky,
    required this.bounce,
    this.lamp = 0,
    this.reach = 1.4,
  });
  final Vector3 sun;
  final Vector3 sunColour, sky, bounce;
  final double lamp, reach;
}

/// [view] (a room set up as always) turned to the natural look, seen
/// along [forward]. [figure]: where someone stands (their shadow).
Future<int> makeNatural(
  RoomView view,
  RoomModel model,
  Vector3 forward,
  NaturalLight light, {
  Vector3? figure,
  double finest = 0.2,
}) async {
  final tris = <_Tri>[], block = <List<Vector3>>[];
  final looks = <String, (Stuff, int)>{};
  final outdoor = model.design.outdoor;
  const keep = {
    'sky',
    'skyglow',
    'backdrop',
    'halo',
    'glass',
    'clear',
    'wetshine',
  };

  void walk(RoomPart p, Node n, Matrix4 up, String object, bool shown) {
    final at =
        up * Matrix4.compose(p.position, p.rotation, Vector3.all(1)) as Matrix4;
    final own = p.name.startsWith('obj_') ? p.name : object;
    final here = shown && n.visible;
    final mesh = p.mesh;
    if (mesh != null) {
      final sky =
          p.name.startsWith('sky') ||
          keep.contains(p.material) ||
          p.material.startsWith('glow') ||
          p.material.startsWith('dim') ||
          p.material.startsWith('shade') ||
          p.material.startsWith('halo');
      if (p.material == 'backdrop' || p.material == 'sky') {
        n.mesh = Mesh(
          positions: mesh.positions,
          normals: mesh.normals,
          uvs: mesh.uvs,
          indices: mesh.indices,
          colors: Uint32List.fromList([
            for (final c in mesh.colors!)
              p.material == 'sky'
                  ? _mix(natural(c), 0xFFB4B8B8, 0.55)
                  : _mix(natural(c), 0xFFA4A8A8, 0.5),
          ]),
        );
      }
      // (Whole walls and the ceiling keep the sun out though cut away.)
      final solid =
          !sky && (here || (p.run != null && !p.stub) || p.name == 'ceiling');
      if (solid) {
        final zero = at.transformed3(Vector3.zero());
        final b = mesh.bounds;
        final ext = [b[3] - b[0], b[4] - b[1], b[5] - b[2]];
        Vector3 pos(int i) => Vector3(
          mesh.positions[i * 3],
          mesh.positions[i * 3 + 1],
          mesh.positions[i * 3 + 2],
        );
        for (var i = 0; i < mesh.indices.length; i += 3) {
          final id = [for (var k = 0; k < 3; k++) mesh.indices[i + k]];
          final lp = [for (final v in id) pos(v)];
          final wp = [for (final v in lp) at.transformed3(v)];
          block.add(wp);
          if (!here) continue;
          final c = mesh.colors?[id[0]] ?? 0xFFFFFFFF;
          var s = stuffOf(own, p.material, c);
          var colour = c;
          if (p.material == 'floor') {
            // (Indoors its own planks or tiles, greyed and worn.)
            s = outdoor ? Stuff.slabs : Stuff.picture;
            colour = outdoor ? 0xFF8E8C86 : 0xFFFFFFFF;
          } else if (p.material == 'walls' ||
              p.material == 'shell' ||
              p.material == 'ceiling') {
            colour = p.material == 'ceiling' ? 0xFFFFFFFF : 0xFFCCC0A6;
          } else if (s == Stuff.picture) {
            // (Its picture has its own colours: the part's only tint it.)
            colour = own.contains('dc_spill')
                ? 0xFF3A3632
                : (c & 0xFFFFFF == 0xFFFFFF
                      ? c
                      : _mix(natural(c), 0xFFFFFFFF, 0.12));
            final id = p.material.split(':').last;
            if (id.contains('sack') ||
                id.contains('burlap') ||
                own.contains('Sacks')) {
              colour = _mix(natural(c), 0xFFB09870, 0.5);
            }
          } else if (p.material.startsWith('building:')) {
            final hex = p.material.split('_').last;
            colour = 0xFF000000 | (int.tryParse(hex, radix: 16) ?? 0x808080);
            colour = colourOf(s, colour, own);
          } else {
            colour = colourOf(s, c, own);
          }
          if (p.material == 'ceiling') s = Stuff.picture;
          // (Colours close to each other share a picture.)
          if (colour != 0xFFFFFFFF) {
            colour = 0xFF000000 | (colour & 0xF8F8F8) | 0x040404;
          }
          final face = (lp[1] - lp[0]).cross(lp[2] - lp[0]);
          final f = [face.x.abs(), face.y.abs(), face.z.abs()];
          final (ua, va) = f[1] >= f[0] && f[1] >= f[2]
              ? (0, 2)
              : (f[0] >= f[2] ? (2, 1) : (0, 1));
          // (Wood's grain runs along the piece.)
          final turn =
              (s == Stuff.wood && ext[ua] > ext[va]) ||
              (s == Stuff.boards && p.material != 'floor' && ext[va] > ext[ua]);
          final m = s.metres;
          final ownUv =
              s == Stuff.picture || p.material.startsWith('building:');
          final key = s == Stuff.picture
              ? 'as:${p.material}|${p.layer}|$colour'
              : '${s.name}:$colour|${p.layer}';
          looks[key] = (s, colour);
          tris.add(
            _Tri(
              wp,
              [
                for (final v in id)
                  (at.transformed3(
                          Vector3(
                            mesh.normals[v * 3],
                            mesh.normals[v * 3 + 1],
                            mesh.normals[v * 3 + 2],
                          ),
                        ) -
                        zero)
                    ..normalize(),
              ],
              [
                for (var k = 0; k < 3; k++)
                  if (ownUv)
                    (mesh.uvs[id[k] * 2], mesh.uvs[id[k] * 2 + 1])
                  else if (turn)
                    (lp[k][va] / m, lp[k][ua] / m)
                  else
                    (lp[k][ua] / m, -lp[k][va] / m),
              ],
              own,
              s,
              key,
            ),
          );
        }
        n.mesh = null;
      }
    }
    for (var i = 0; i < p.children.length; i++) {
      walk(p.children[i], n.children[i], at, own, here);
    }
  }

  walk(model.root, view.root, Matrix4.identity(), '-', true);

  if (figure != null) {
    // (Someone's shadow: a post about as big as they are.)
    for (final (y0, y1, r) in [
      (0.02, 0.85, 0.13),
      (0.85, 1.45, 0.2),
      (1.5, 1.75, 0.1),
    ]) {
      for (var i = 0; i < 8; i++) {
        Vector3 at(int k, double y) =>
            figure +
            Vector3(
              math.cos(k * math.pi / 4) * r,
              y,
              math.sin(k * math.pi / 4) * r,
            );
        block
          ..add([at(i, y0), at(i + 1, y0), at(i + 1, y1)])
          ..add([at(i, y0), at(i + 1, y1), at(i, y1)]);
      }
    }
  }
  final tree = _Tree(block);
  final toSun = (-light.sun).normalized();
  final rays = <Vector3>[];
  for (var i = 0; i < 20; i++) {
    final z = 1 - (i + 0.5) / 20, r = math.sqrt(1 - z * z), a = i * 2.399963;
    rays.add(Vector3(math.cos(a) * r, math.sin(a) * r, z));
  }
  final known = <String, int>{};
  int lit(Vector3 p, Vector3 n, Vector3 face) {
    final key =
        '${(p.x * 200).round()},${(p.y * 200).round()},${(p.z * 200).round()},'
        '${(n.x * 9).round()},${(n.y * 9).round()},${(n.z * 9).round()}';
    return known[key] ??= () {
      final o = p + face * 0.012;
      final side =
          (n.y.abs() < 0.9 ? Vector3(0, 1, 0) : Vector3(1, 0, 0)).cross(n)
            ..normalize();
      final up = n.cross(side);
      var open = 0.0;
      for (final r in rays) {
        if (!tree.blocked(o, side * r.x + up * r.y + n * r.z, light.reach)) {
          open += 1 / rays.length;
        }
      }
      final ao = 0.25 + 0.75 * open;
      final upness = 0.5 + 0.5 * n.y;
      var l = (light.sky * upness + light.bounce * (1 - upness)) * ao;
      final d = n.dot(toSun);
      if (d > 0) {
        // (Three rays: a soft edge.)
        var seen = 0;
        for (final j in [
          Vector3.zero(),
          Vector3(0.03, 0, 0.02),
          Vector3(-0.02, 0.02, -0.03),
        ]) {
          if (!tree.blocked(o, (toSun + j).normalized(), 60)) seen++;
        }
        l += light.sunColour * (d * seen / 3);
      }
      if (light.lamp > 0) {
        for (final lamp in model.lights.where((e) => e.on)) {
          final to = lamp.position - p, far = to.length;
          final k = n.dot(to / far);
          if (k <= 0 || far > lamp.tag.range) continue;
          final fall = math.pow(1 - far / lamp.tag.range, 2) as double;
          l +=
              Vector3(1, 0.78, 0.5) *
              (k * fall * light.lamp * (0.4 + 0.6 * ao));
        }
      }
      // (Dirt gathers low down and in patches.)
      final low =
          (1 - (p.y / 0.35)).clamp(0.0, 1.0) * (n.y.abs() < 0.5 ? 0.22 : 0.0);
      final patch =
          _noise(p.x * 0.7 + 40, p.z * 0.7 + 40 + p.y * 0.8, 97, 5) *
              (outdoor ? 0.24 : 0.1) +
          (outdoor ? 0.86 : 0.96);
      l *= (1 - low) * patch;
      return _rgb(l.x * 255, l.y * 255, l.z * 255);
    }();
  }

  final cut = <String, List<_Tri>>{};
  final big = outdoor ? 0.45 : finest;
  void split(_Tri t, int deep) {
    var worst = 0, len = 0.0;
    for (var k = 0; k < 3; k++) {
      final l = t.p[k].distanceTo(t.p[(k + 1) % 3]);
      if (l > len) {
        len = l;
        worst = k;
      }
    }
    if (len <= big || deep > 16) {
      (cut[t.key] ??= []).add(t);
      return;
    }
    final a = worst, b = (worst + 1) % 3, c = (worst + 2) % 3;
    final mp = (t.p[a] + t.p[b]) * 0.5, mn = (t.n[a] + t.n[b]).normalized();
    final mu = ((t.uv[a].$1 + t.uv[b].$1) / 2, (t.uv[a].$2 + t.uv[b].$2) / 2);
    _Tri piece(List<Vector3> p, List<Vector3> n, List<(double, double)> uv) =>
        _Tri(p, n, uv, t.object, t.stuff, t.key);
    split(
      piece([t.p[a], mp, t.p[c]], [t.n[a], mn, t.n[c]], [t.uv[a], mu, t.uv[c]]),
      deep + 1,
    );
    split(
      piece([mp, t.p[b], t.p[c]], [mn, t.n[b], t.n[c]], [mu, t.uv[b], t.uv[c]]),
      deep + 1,
    );
  }

  for (final t in tris) {
    split(t, 0);
  }
  var count = 0;
  for (final MapEntry(key: key, value: list) in cut.entries) {
    final (s, colour) = looks[key]!;
    final layer = int.parse(key.split('|')[1]);
    final surface = Surface(lit: false, name: key);
    if (s == Stuff.picture) {
      surface.color = colour;
      final material = key.substring(3).split('|')[0];
      final id = material.contains(':') ? material.split(':')[1] : material;
      final tex = roomTextures[id];
      final made = model.textures[material];
      if (tex != null) {
        surface.texture = await imageFromArgb(
          Uint32List.fromList([
            for (final (i, c) in agePicture(tex.pixels).indexed)
              tex.clear[i] == 1 ? 0 : c,
          ]),
          tex.w,
          tex.h,
        );
      } else if (made != null) {
        surface.texture = await imageFromArgb(
          agePicture(made.$2),
          made.$1.size,
          made.$1.size,
        );
      }
    } else {
      surface.texture = await imageFromArgb(
        paintStuff(s, colour, 128),
        128,
        128,
      );
    }
    final b = _Pack(list.length);
    for (final t in list) {
      final face = (t.p[1] - t.p[0]).cross(t.p[2] - t.p[0])..normalize();
      for (var k = 0; k < 3; k++) {
        b.add(
          t.p[k],
          t.n[k],
          t.uv[k],
          lit(t.p[k], t.n[k], t.n[k].dot(face) < 0 ? -face : face),
        );
      }
    }
    count += list.length;
    view.root.children.add(
      Node(
        name: 'natural_$key',
        mesh: b.mesh,
        material: surface,
        layer: layer,
        depthBias: layer < 0 ? 0 : 0.0,
      ),
    );
  }
  return count;
}

class _Pack {
  _Pack(int n)
    : p = Float32List(n * 9),
      nn = Float32List(n * 9),
      uv = Float32List(n * 6),
      c = Uint32List(n * 3);
  final Float32List p, nn, uv;
  final Uint32List c;
  int i = 0;
  void add(Vector3 at, Vector3 n, (double, double) t, int colour) {
    p.setAll(i * 3, at.storage);
    nn.setAll(i * 3, n.storage);
    uv
      ..[i * 2] = t.$1
      ..[i * 2 + 1] = t.$2;
    c[i++] = colour;
  }

  Mesh get mesh => Mesh(
    positions: p,
    normals: nn,
    uvs: uv,
    colors: c,
    indices: Uint32List.fromList(List.generate(c.length, (k) => k)),
  );
}
