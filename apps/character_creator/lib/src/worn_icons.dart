// Inventory icons of worn things (master list step 4): every garment and
// accessory of an equip set (a top, a jacket, trousers, socks, shoes, a
// hat, glasses, earrings, a chain, a ring...) as a small picture, the kind
// a JRPG's equip screen shows beside each line, in the same style and
// size as the weapon and item icons (icons.dart): the thing alone on a
// transparent background, in the set's look, framed to fill the icon.
//
// Each icon is drawn from the very file the game gets (the piece's .glb
// in the set), so it shows the piece in the colours it is worn in. It is
// written beside that file (`top/Hoodie icon.png` beside `top/Hoodie.glb`)
// and listed in `equip.json` on the item's line (`icon`).
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';

import 'graphics_safety.dart';
import 'icons.dart';

/// The name an item's icon file ends with, after its id.
const wornIconSuffix = ' icon.png';

/// The file of the icon of the equip set item [id] (`top/Hoodie` ->
/// `top/Hoodie icon.png`).
String wornIconFile(String id) => '$id$wornIconSuffix';

/// The angle a worn thing in [slot] is seen from in its icon (radians;
/// the character faces +Z, the camera looks at its front): clothes from
/// the front, turned a little so they show their depth, a little from
/// above; shoes and socks from the outer side, three-quarter, from above,
/// so the pair reads as shoes; hats from a little higher, so the crown
/// shows.
({double yaw, double pitch}) wornIconView(String slot) => switch (slot) {
  pieceFeet || pieceSocks => (yaw: 0.95, pitch: -0.32),
  'head' => (yaw: 0.4, pitch: -0.3),
  'face' => (yaw: 0.3, pitch: -0.1),
  _ => (yaw: 0.3, pitch: -0.14),
};

/// The icon of an equip set piece ([glb]: its file, [slot]: its slot) in
/// [render], [size] pixels square, as a PNG: the garment alone, without
/// the bare skin of the zones it takes in ([skin]: [bareSkinColours]).
/// Seen from [view] if given (the item's own, `iconView` in
/// `equip.json`: [AccessoryPart.iconView]), else [wornIconBestView].
/// [bothSides]: both sides of it drawn (the item's `iconBothSides`:
/// [AccessoryPart.iconBothSides]).
Future<Uint8List> wornIconPng(
  Uint8List glb,
  String slot,
  RenderOptions render, {
  Set<int> skin = const {},
  int size = inventoryIconSize,
  ({double yaw, double pitch})? view,
  bool bothSides = false,
}) => GraphicsSafety.gpuWork(() async {
  final model = await loadGltfModel(glb, name: 'piece');
  // (Seen in its bind pose, as it is built: no skeleton needed.)
  model.node.visit(Matrix4.identity(), (n, _) {
    n.skin = null;
    if (!bothSides) return;
    n.material?.doubleSided = true;
    for (final (_, _, s) in n.parts ?? const <(int, int, Surface)>[]) {
      s.doubleSided = true;
    }
  });
  if (skin.isNotEmpty) await dropSkin(model.node, skin);
  closePairs(model.node);
  // (The view chosen first: things side by side are laid out across it.)
  final v = view ?? wornIconBestView(model.node, slot);
  final turn = iconTurn(yaw: v.yaw, pitch: v.pitch);
  sideBySide(model.node, turn);
  final first = await iconPng(model.node, turn, render, size: size);
  // (Specks dropped, it is framed again without them.)
  if (!await dropSpecks(model.node, turn, first, size)) return first;
  return iconPng(model.node, turn, render, size: size);
});

/// A bit of an icon (pixels joined side or corner) smaller than this
/// share of its biggest bit, and than [speckPixels], is a speck: a fleck
/// of a hem's shadow on a knee, a stray triangle. No part of the thing.
const speckShare = 0.05;

/// See [speckShare] (at 128 pixels square; scaled with the icon).
const speckPixels = 120;

/// Leaves out of what is under [root] (seen turned by [turn], as
/// [iconPng] frames it, in [png], [size] pixels square) the triangles
/// that show only on specks of [png] ([speckShare]). Whether there
/// were any.
Future<bool> dropSpecks(
  Node root,
  Quaternion turn,
  Uint8List png,
  int size,
) async {
  final codec = await ui.instantiateImageCodec(png);
  final img = (await codec.getNextFrame()).image;
  final px = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  img.dispose();
  // (Its bits: each pixel's bit, and each bit's size.)
  final bit = List<int>.filled(size * size, -1);
  final sizes = <int>[];
  for (var i = 0; i < bit.length; i++) {
    if (bit[i] >= 0 || px.getUint8(i * 4 + 3) == 0) continue;
    final id = sizes.length;
    var count = 0;
    final todo = [i];
    bit[i] = id;
    while (todo.isNotEmpty) {
      final j = todo.removeLast();
      count++;
      final x = j % size, y = j ~/ size;
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          final nx = x + dx, ny = y + dy;
          if (nx < 0 || ny < 0 || nx >= size || ny >= size) continue;
          final k = ny * size + nx;
          if (bit[k] >= 0 || px.getUint8(k * 4 + 3) == 0) continue;
          bit[k] = id;
          todo.add(k);
        }
      }
    }
    sizes.add(count);
  }
  if (sizes.length < 2) return false;
  final most = sizes.reduce(math.max);
  final limit = speckPixels * size * size / (128 * 128);
  final specks = {
    for (final (id, n) in sizes.indexed)
      if (n < most * speckShare && n < limit) id,
  };
  if (specks.isEmpty) return false;
  // (Where each triangle's middle lands, framed as iconPng frames it.)
  final stand = Node(name: 'icon', rotation: turn, children: [root]);
  final holder = Node(children: [stand]);
  final cam = iconCamera(holder);
  final t = math.tan(cam.fov / 2 * math.pi / 180);
  var any = false;
  holder.visit(Matrix4.identity(), (n, world) {
    final m = n.mesh;
    if (m == null || !n.visible) return;
    final shown = List<bool>.filled(m.triangleCount, true);
    final v = Vector3.zero();
    for (var tri = 0; tri < m.triangleCount; tri++) {
      // (A triangle whose cloth shows only in specks: most of it is
      // left out by its picture, so its middle can be anywhere.)
      var speck = false, rest = false;
      final c = [for (var k = 0; k < 3; k++) m.indices[tri * 3 + k]];
      for (final (a, b) in _samples) {
        for (var q = 0; q < 3; q++) {
          v[q] =
              m.positions[c[0] * 3 + q] * (1 - a - b) +
              m.positions[c[1] * 3 + q] * a +
              m.positions[c[2] * 3 + q] * b;
        }
        world.transform3(v);
        final d = math.max(cam.position.z - v.z, 1e-4) * t;
        final sx = (v.x - cam.position.x) / d;
        final sy = (v.y - cam.position.y) / d;
        final x = ((sx + 1) / 2 * size).floor();
        final y = ((1 - sy) / 2 * size).floor();
        if (x < 0 || y < 0 || x >= size || y >= size) continue;
        final id = bit[y * size + x];
        if (id < 0) continue;
        if (specks.contains(id)) {
          speck = true;
        } else {
          rest = true;
        }
      }
      if (speck && !rest) shown[tri] = false;
    }
    if (!shown.contains(false)) return;
    any = true;
    _keepOnly(n, shown);
  });
  stand.children.clear();
  return any;
}

/// [files] (an equip set's, by path) with the icon of every item its
/// `equip.json` lists added, each beside its piece's file
/// ([wornIconFile]), and `equip.json` saying so (each item's `icon`:
/// its file, size and bytes; the set's `iconSize`). Made in [render]
/// (the set's look).
Future<Map<String, Uint8List>> addWornIcons(
  Map<String, Uint8List> files,
  RenderOptions render, {
  int size = inventoryIconSize,
}) async {
  final out = Map<String, Uint8List>.of(files);
  final index =
      jsonDecode(utf8.decode(files[equipSetFile]!)) as Map<String, Object?>;
  final body = files[(index['body'] as Map?)?['file']];
  final skin = body == null ? <int>{} : await bareSkinColours(body);
  for (final item in (index['items']! as List).cast<Map<String, Object?>>()) {
    final glb = files[item['file']];
    if (glb == null) continue;
    final view = item['iconView'] as Map?;
    final png = await wornIconPng(
      glb,
      item['slot']! as String,
      render,
      skin: skin,
      size: size,
      view: view == null
          ? null
          : (
              yaw: (view['yaw']! as num).toDouble(),
              pitch: (view['pitch']! as num).toDouble(),
            ),
      bothSides: item['iconBothSides'] == true,
    );
    final file = wornIconFile(item['id']! as String);
    out[file] = png;
    item['icon'] = {'file': file, 'size': size, 'bytes': png.length};
  }
  index['iconSize'] = size;
  out[equipSetFile] = utf8.encode(
    const JsonEncoder.withIndent('  ').convert(index),
  );
  return out;
}

/// How far apart (of the wider one's width) the two halves of a pair
/// are left by [closePairs].
const pairGap = 0.25;

/// Brings the two halves of a pair worn far apart (earrings, hair clips
/// on both sides, horns) together, side by side, so each reads at an
/// icon's size and not as two specks: if what is under [root] splits
/// across its middle (left and right, x) with a gap wider than
/// twice [pairGap] of the wider half, each half is moved in until the gap
/// is [pairGap] of it. Things that run across the middle (a hat, a
/// headband, a top) are left as they are. Changes the meshes in place.
void closePairs(Node root) {
  final hits = <(Float32List, Matrix4)>[];
  var lo = double.infinity, hi = -double.infinity;
  final v = Vector3.zero();
  root.visit(Matrix4.identity(), (n, world) {
    final p = n.mesh?.positions;
    if (p == null) return;
    for (var i = 0; i < p.length; i += 3) {
      v.setValues(p[i], p[i + 1], p[i + 2]);
      world.transform3(v);
      if (v.x < lo) lo = v.x;
      if (v.x > hi) hi = v.x;
    }
    hits.add((p, world.clone()));
  });
  if (hits.isEmpty || hi <= lo) return;
  final mid = (lo + hi) / 2;
  var leftHi = -double.infinity, rightLo = double.infinity;
  for (final (p, world) in hits) {
    for (var i = 0; i < p.length; i += 3) {
      v.setValues(p[i], p[i + 1], p[i + 2]);
      world.transform3(v);
      if (v.x < mid) {
        if (v.x > leftHi) leftHi = v.x;
      } else if (v.x < rightLo) {
        rightLo = v.x;
      }
    }
  }
  final wide = [leftHi - lo, hi - rightLo].reduce((a, b) => a > b ? a : b);
  final gap = rightLo - leftHi;
  if (wide <= 0 || gap <= wide * pairGap * 2) return;
  final shift = (gap - wide * pairGap) / 2;
  for (final (p, world) in hits) {
    // (The world shift along x, in the mesh's own space.)
    final inv = Matrix4.inverted(world)..setTranslationRaw(0, 0, 0);
    final along = inv.transform3(Vector3(shift, 0, 0));
    for (var i = 0; i < p.length; i += 3) {
      v.setValues(p[i], p[i + 1], p[i + 2]);
      world.transform3(v);
      final k = v.x < mid ? 1.0 : -1.0;
      p[i] += along.x * k;
      p[i + 1] += along.y * k;
      p[i + 2] += along.z * k;
    }
  }
}

/// The other angles a thin accessory (a headband, a claw clip, a tiara,
/// a ring) may be seen from in its icon, if its slot's own
/// ([wornIconView]) shows it nearly edge on: turned to either side or
/// round to the back (a clip worn at the back of the head), from a
/// little or high above (a ring on a finger pointing down).
List<({double yaw, double pitch})> wornIconOtherViews(String slot) {
  final v = wornIconView(slot);
  return [
    for (final yaw in [v.yaw, v.yaw + 1.2, v.yaw - 1.2, v.yaw + math.pi])
      for (final pitch in [v.pitch, -0.6, -1.2])
        if (yaw != v.yaw || pitch != v.pitch) (yaw: yaw, pitch: pitch),
  ];
}

/// How much bigger (its outline's area: [shownArea]) another view must
/// show a thing for its icon to use it ([wornIconBestView]).
const wornIconBetterView = 1.6;

/// A thing that shows less than this ([shownArea]) from its slot's own
/// angle is seen nearly edge on there (a tiara, a halo, hair clips).
const wornIconThin = 0.25;

/// The angle the thing under [root] (worn in [slot]) is seen from in its
/// icon: its slot's own ([wornIconView]); if it is thin from there
/// ([wornIconThin]), one of [wornIconOtherViews] that shows it
/// [wornIconBetterView] times bigger. Clothes, glasses and masks always
/// from the front (that is how they read); hats too, unless thin (from
/// above, a brim hides the hat). Rings always take the angle that shows
/// them most: each follows its finger, so no one angle suits all.
({double yaw, double pitch}) wornIconBestView(Node root, String slot) {
  final own = wornIconView(slot);
  const front = {
    pieceTop,
    pieceOuter,
    pieceBottoms,
    pieceSocks,
    pieceFeet,
    'face',
  };
  if (front.contains(slot)) return own;
  final mine = shownArea(root, iconTurn(yaw: own.yaw, pitch: own.pitch));
  if (slot != 'hands' && mine >= wornIconThin) return own;
  // (Rings: which view shows it most by how much of the square round its
  // outline it covers, each place counted once: a band seen from the
  // side, front and back over each other, is no bigger than it looks;
  // its face, seen face on, is. Other things as their area adds up.)
  final measure = slot == 'hands' ? _coverShare : shownArea;
  var best = own;
  var most =
      measure(root, iconTurn(yaw: own.yaw, pitch: own.pitch)) *
      wornIconBetterView;
  for (final o in wornIconOtherViews(slot)) {
    final a = measure(root, iconTurn(yaw: o.yaw, pitch: o.pitch));
    if (a > most) {
      most = a;
      best = o;
    }
  }
  return best;
}

/// How much of the square round its outline the triangles under [root],
/// turned by [turn] and seen straight down -Z, cover (0-1; each place
/// counted once, unlike [shownArea]).
double _coverShare(Node root, Quaternion turn) {
  final (area, side) = _cover(root, turn);
  return side > 0 ? area / (side * side) : 0;
}

/// The area the triangles under [root] (turned by [turn], seen straight
/// down -Z) cover, each place once, on a grid of [cells] a side over
/// their outline; and that outline's longer side.
(double, double) _cover(Node root, Quaternion turn, {int cells = 64}) {
  final tris = <List<double>>[];
  var x0 = double.infinity, x1 = -double.infinity;
  var y0 = double.infinity, y1 = -double.infinity;
  final spin = Matrix4.compose(Vector3.zero(), turn, Vector3.all(1));
  root.visit(spin, (n, world) {
    final m = n.mesh;
    if (m == null) return;
    final p = m.positions, idx = m.indices;
    final xs = Float64List(p.length ~/ 3), ys = Float64List(p.length ~/ 3);
    final v = Vector3.zero();
    for (var i = 0; i < xs.length; i++) {
      v.setValues(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]);
      world.transform3(v);
      xs[i] = v.x;
      ys[i] = v.y;
      x0 = math.min(x0, v.x);
      x1 = math.max(x1, v.x);
      y0 = math.min(y0, v.y);
      y1 = math.max(y1, v.y);
    }
    for (var t = 0; t + 2 < idx.length; t += 3) {
      final a = idx[t], b = idx[t + 1], c = idx[t + 2];
      tris.add([xs[a], ys[a], xs[b], ys[b], xs[c], ys[c]]);
    }
  });
  final side = math.max(x1 - x0, y1 - y0);
  if (!(side > 0)) return (0.0, 0.0);
  final cell = side / cells;
  final grid = Uint8List(cells * cells);
  for (final t in tris) {
    final (ax, ay, bx, by, cx, cy) = (t[0], t[1], t[2], t[3], t[4], t[5]);
    final d = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay);
    if (d.abs() < 1e-18) continue;
    final i0 = math.max(
      0,
      ((math.min(ax, math.min(bx, cx)) - x0) / cell).floor(),
    );
    final i1 = math.min(
      cells - 1,
      ((math.max(ax, math.max(bx, cx)) - x0) / cell).floor(),
    );
    final j0 = math.max(
      0,
      ((math.min(ay, math.min(by, cy)) - y0) / cell).floor(),
    );
    final j1 = math.min(
      cells - 1,
      ((math.max(ay, math.max(by, cy)) - y0) / cell).floor(),
    );
    for (var j = j0; j <= j1; j++) {
      final y = y0 + (j + 0.5) * cell;
      for (var i = i0; i <= i1; i++) {
        final x = x0 + (i + 0.5) * cell;
        // (the cell's middle inside the triangle, either way round)
        final u = ((bx - x) * (cy - y) - (cx - x) * (by - y)) / d;
        final v = ((cx - x) * (ay - y) - (ax - x) * (cy - y)) / d;
        if (u >= 0 && v >= 0 && u + v <= 1) grid[j * cells + i] = 1;
      }
    }
  }
  var n = 0;
  for (final g in grid) {
    n += g;
  }
  return (n * cell * cell, side);
}

/// The area the triangles under [root], turned by [turn], cover seen
/// straight down -Z, over the square of their outline's longer side
/// (so a thing seen edge on, a thin line, comes out small whatever its
/// size). Overlaps count twice: a measure, not a picture.
double shownArea(Node root, Quaternion turn) {
  var area = 0.0;
  var x0 = double.infinity, x1 = -double.infinity;
  var y0 = double.infinity, y1 = -double.infinity;
  final spin = Matrix4.compose(Vector3.zero(), turn, Vector3.all(1));
  root.visit(spin, (n, world) {
    final m = n.mesh;
    if (m == null) return;
    final p = m.positions, idx = m.indices;
    final xs = Float64List(p.length ~/ 3), ys = Float64List(p.length ~/ 3);
    final v = Vector3.zero();
    for (var i = 0; i < xs.length; i++) {
      v.setValues(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]);
      world.transform3(v);
      xs[i] = v.x;
      ys[i] = v.y;
      x0 = math.min(x0, v.x);
      x1 = math.max(x1, v.x);
      y0 = math.min(y0, v.y);
      y1 = math.max(y1, v.y);
    }
    for (var t = 0; t + 2 < idx.length; t += 3) {
      final a = idx[t], b = idx[t + 1], c = idx[t + 2];
      area +=
          ((xs[b] - xs[a]) * (ys[c] - ys[a]) -
                  (xs[c] - xs[a]) * (ys[b] - ys[a]))
              .abs() /
          2;
    }
  });
  final side = math.max(x1 - x0, y1 - y0);
  return side > 0 ? area / (side * side) : 0;
}

/// Leaves out of what is under [root] the bare skin ([skin]: its
/// colours, [bareSkinColours]): its texels from the pictures, and the
/// triangles with too little else ([minCloth]). A piece takes in whole the
/// zones of the body it hides, so a game can hide them: where the
/// garment does not reach, its picture there is the skin (a belly above
/// low trousers, the legs under a skirt). An icon shows the garment
/// alone. See-through plastic is kept.
Future<void> dropSkin(Node root, Set<int> skin) async {
  final nodes = <Node>[];
  root.visit(Matrix4.identity(), (n, _) {
    if (n.mesh != null) nodes.add(n);
  });
  final pixels = <ui.Image, (Uint8List, int, int)>{};
  final masked = <ui.Image, ui.Image>{};
  // (Per picture, which of its texels are skin.)
  Future<(Uint8List, int, int)?> read(Surface s) async {
    final img = s.texture;
    if (img == null) return null;
    if (pixels[img] case final p?) return p;
    final b = await img.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    if (b == null) return null;
    final w = img.width, h = img.height;
    final isSkin = Uint8List(w * h);
    for (var i = 0; i < isSkin.length; i++) {
      if (skin.contains(_texelAt(b, i))) isSkin[i] = 1;
    }
    // (The skin's texels left out too: a triangle half skin, half cloth
    // at a waistband or a hem keeps only its cloth.)
    final argb = Uint32List(w * h);
    for (var i = 0; i < argb.length; i++) {
      argb[i] = isSkin[i] == 1
          ? 0
          : (b.getUint8(i * 4 + 3) << 24) | _texelAt(b, i) & 0xFFFFFF;
    }
    masked[img] = await imageFromArgb(argb, w, h);
    return pixels[img] = (isSkin, w, h);
  }

  for (final n in nodes) {
    final m = n.mesh!;
    final parts = n.parts ?? [(0, m.triangleCount, n.material ?? Surface())];
    final tris = m.triangleCount;
    // (Per triangle: how many of its samples are cloth, of _samples.)
    final cloth = List<int>.filled(tris, _samples.length);
    for (final (start, count, surface) in parts) {
      final tex = surface.clear == null ? await read(surface) : null;
      if (tex == null) continue;
      final (px, w, h) = tex;
      for (var t = start; t < start + count; t++) {
        final c = [for (var k = 0; k < 3; k++) m.indices[t * 3 + k]];
        var got = 0;
        for (final (a, b) in _samples) {
          final u =
              m.uvs[c[0] * 2] * (1 - a - b) +
              m.uvs[c[1] * 2] * a +
              m.uvs[c[2] * 2] * b;
          final v =
              m.uvs[c[0] * 2 + 1] * (1 - a - b) +
              m.uvs[c[1] * 2 + 1] * a +
              m.uvs[c[2] * 2 + 1] * b;
          final x = (u * w).floor().clamp(0, w - 1);
          final y = (v * h).floor().clamp(0, h - 1);
          if (px[y * w + x] == 0) got++;
        }
        cloth[t] = got;
      }
    }
    // (Left out: triangles with too little cloth to show.)
    final shown = [for (var t = 0; t < tris; t++) cloth[t] >= minCloth];
    _keepOnly(n, shown);
  }
  // (Each surface's picture, its skin left out.)
  for (final n in nodes) {
    for (final s in {n.material, ...?n.parts?.map((p) => p.$3)}) {
      if (s == null || s.clear != null) continue;
      if (masked[s.texture] case final img?) s.texture = img;
    }
  }
}

/// [n]'s mesh with only its triangles [shown] (and their corners: an
/// icon is framed by them), its materials' ranges to match.
void _keepOnly(Node n, List<bool> shown) {
  final m = n.mesh!;
  if (!shown.contains(false)) return;
  final parts = n.parts ?? [(0, m.triangleCount, n.material ?? Surface())];
  final keep = <int>[];
  final kept = <(int, int, Surface)>[];
  for (final (start, count, surface) in parts) {
    final from = keep.length ~/ 3;
    for (var t = start; t < start + count; t++) {
      if (!shown[t]) continue;
      keep.addAll([for (var k = 0; k < 3; k++) m.indices[t * 3 + k]]);
    }
    final got = keep.length ~/ 3 - from;
    if (got > 0) kept.add((from, got, surface));
  }
  final at = <int, int>{};
  final order = <int>[];
  final idx = Uint32List(keep.length);
  for (final (i, v) in keep.indexed) {
    idx[i] = at.putIfAbsent(v, () {
      order.add(v);
      return order.length - 1;
    });
  }
  Float32List take(Float32List from, int k) => Float32List.fromList([
    for (final v in order)
      for (var a = 0; a < k; a++) from[v * k + a],
  ]);
  final colors = m.colors;
  n.mesh = Mesh(
    positions: take(m.positions, 3),
    normals: take(m.normals, 3),
    uvs: take(m.uvs, 2),
    indices: idx,
    colors: colors == null
        ? null
        : Uint32List.fromList([for (final v in order) colors[v]]),
  );
  if (n.parts != null) n.parts = kept;
  if (keep.isEmpty) n.visible = false;
}

/// Lays the things of an attached piece worn on two or more points (a
/// ring on each hand, a bracelet on each wrist, an earring in each ear)
/// side by side across the icon (seen turned by [turn]), the
/// character's right one first (on the icon's left), [pairGap] of the
/// widest apart, centred. In its file each is in the
/// frame of its own attach point, so loaded as it is they all sit on
/// one spot, one inside the other. Nothing else is moved.
void sideBySide(Node root, [Quaternion? turn]) {
  final spin = Matrix4.compose(
    Vector3.zero(),
    turn ?? Quaternion.identity(),
    Vector3.all(1),
  );
  final back = (turn ?? Quaternion.identity()).inverted();
  final groups = <Node>[];
  void find(Node n) {
    if (n.name.startsWith('piece_')) {
      groups.add(n);
      return;
    }
    n.children.forEach(find);
  }

  find(root);
  if (groups.length < 2) return;
  groups.sort((a, b) {
    final ra = a.name.endsWith('R') ? 0 : 1, rb = b.name.endsWith('R') ? 0 : 1;
    return ra != rb ? ra - rb : a.name.compareTo(b.name);
  });
  // (Each one's box, in its own frame.)
  final boxes = [
    for (final g in groups)
      () {
        final lo = Vector3.all(double.infinity);
        final hi = Vector3.all(-double.infinity);
        final v = Vector3.zero();
        g.visit(spin, (n, world) {
          final p = n.mesh?.positions;
          if (p == null) return;
          for (var i = 0; i < p.length; i += 3) {
            v.setValues(p[i], p[i + 1], p[i + 2]);
            world.transform3(v);
            Vector3.min(lo, v, lo);
            Vector3.max(hi, v, hi);
          }
        });
        return (lo, hi);
      }(),
  ];
  final shown = [
    for (final (i, b) in boxes.indexed)
      if (b.$1.x.isFinite) (groups[i], b.$1, b.$2),
  ];
  if (shown.length < 2) return;
  final widest = shown
      .map((e) => e.$3.x - e.$2.x)
      .reduce((a, b) => a > b ? a : b);
  final gap = widest * pairGap;
  final total =
      shown.map((e) => e.$3.x - e.$2.x).reduce((a, b) => a + b) +
      gap * (shown.length - 1);
  var x = -total / 2;
  for (final (g, lo, hi) in shown) {
    final mid = (lo + hi) * 0.5;
    g.position = back.rotated(Vector3(x - lo.x, -mid.y, -mid.z));
    x += hi.x - lo.x + gap;
  }
}

/// The bare body's zones whose picture is all bare skin, whatever
/// underclothes it wears: its arms, its legs below the thigh (boxer
/// shorts' legs reach down them) and its neck.
final _skinZone = RegExp(
  '$bareZonePrefix(neck|upperArm|foreArm|hand|shin|foot)',
);

/// How near (each of red, green and blue) a colour of the bare body's
/// trunk or thighs must be to one of its bare skin ([_skinZone]) to be
/// skin too: the skin there is shaded its own way (a belly, a thigh);
/// underclothes are far from it.
const skinNear = 28;

/// [bareSkinColours] looks at each triangle of the bare body at the
/// points of a grid this many a side (inside it, off its edges).
const _skinGrid = 8;

/// Every colour of bare skin on an equip set's bare body ([bodyGlb]: its
/// file): the texels of its arms, shins, feet and neck (across each
/// triangle, [_skinGrid]: all its shading, a knee's too), and those of
/// the rest of it within [skinNear] of them. A piece fitted to that body
/// paints its skin in exactly these.
Future<Set<int>> bareSkinColours(Uint8List bodyGlb) async {
  final model = await loadGltfModel(bodyGlb, name: 'body');
  final sure = <int>{}, maybe = <int>{};
  final nodes = <Node>[];
  model.node.visit(Matrix4.identity(), (n, _) {
    if (n.mesh != null && n.name.contains(bareZonePrefix)) nodes.add(n);
  });
  for (final n in nodes) {
    final img = n.material?.texture;
    if (img == null) continue;
    final px = await img.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    if (px == null) continue;
    final into = _skinZone.hasMatch(n.name) ? sure : maybe;
    final w = img.width, h = img.height, m = n.mesh!;
    for (var t = 0; t < m.triangleCount; t++) {
      final c = [for (var k = 0; k < 3; k++) m.indices[t * 3 + k]];
      // (Across all of it, its edges left out: what is over them on the
      // page is another zone's.)
      for (var a = 1; a < _skinGrid; a++) {
        for (var b = 1; a + b < _skinGrid; b++) {
          final wa = a / _skinGrid, wb = b / _skinGrid;
          final u =
              m.uvs[c[0] * 2] * (1 - wa - wb) +
              m.uvs[c[1] * 2] * wa +
              m.uvs[c[2] * 2] * wb;
          final v =
              m.uvs[c[0] * 2 + 1] * (1 - wa - wb) +
              m.uvs[c[1] * 2 + 1] * wa +
              m.uvs[c[2] * 2 + 1] * wb;
          into.add(_texel(px, w, h, u, v));
        }
      }
    }
  }
  int ch(int v, int s) => (v >> s) & 255;
  bool near(int a, int b) =>
      [16, 8, 0].every((s) => (ch(a, s) - ch(b, s)).abs() <= skinNear);
  return {
    ...sure,
    for (final c in maybe)
      if (sure.any((s) => near(c, s))) c,
  };
}

/// Where in a triangle [dropSkin] looks (the weights of its second and
/// third corners): its middle, and three rings of three out toward its
/// corners and edges.
const _samples = [
  (1 / 3, 1 / 3),
  (0.1, 0.1),
  (0.8, 0.1),
  (0.1, 0.8),
  (0.2, 0.2),
  (0.6, 0.2),
  (0.2, 0.6),
  (0.45, 0.45),
  (0.1, 0.45),
  (0.45, 0.1),
];

/// How many of [_samples] of a triangle must be cloth for an icon to
/// keep it ([dropSkin]).
const minCloth = 3;

/// The colour (ARGB, opaque) at [u], [v] of a [w] x [h] picture.
int _texel(ByteData px, int w, int h, double u, double v) {
  final x = (u * w).floor().clamp(0, w - 1);
  final y = (v * h).floor().clamp(0, h - 1);
  return _texelAt(px, y * w + x);
}

/// The colour (ARGB, opaque) of texel [i] of an RGBA picture.
int _texelAt(ByteData px, int i) =>
    0xFF000000 |
    px.getUint8(i * 4) << 16 |
    px.getUint8(i * 4 + 1) << 8 |
    px.getUint8(i * 4 + 2);
