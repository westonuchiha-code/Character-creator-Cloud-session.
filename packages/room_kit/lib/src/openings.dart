part of 'build.dart';

// The door and window styles ([openingStyles]) built in our low-poly way:
// the hole is cut into the wall (round and arched holes too: the wall's
// faces go round them, and a reveal lines the cut), the leaf, sashes and
// panes sit recessed inside it, and the trim stands proud of the wall on
// both sides. Every layer keeps 2 mm or more off the next one; blocks
// that meet are pushed into each other so the builder cuts what is
// inside (docs/MODEL_RULES.md). Glass is a painted opaque pane (blue
// bands, tape), as the pack asks: no see-through sheet to sort.

/// How far a styled opening's hole keeps in from the ends of its cells:
/// its trim stands in that band, so two openings side by side never
/// touch.
const openingInset = 0.05;

/// The trim's width and how far it stands off the wall.
const _trimW = openingInset, _trimD = 0.022;

/// A styled opening's leaf: its thickness, and how far its room face is
/// set back in the hole.
const _leafD = 0.045, _leafBack = 0.015;

/// Where [o]'s hole goes up a wall [h] high, [l] wide: (bottom, top).
/// A round hole is square; a shutter leaves room for its housing.
(double, double) openingSpan(RoomOpening o, double l, double h) {
  final top = math.min(o.top, h - (o.roll ? 0.32 : 0.08));
  if (o.styleInfo?.tall case final shape?) {
    // (As tall as the wall takes, its sill lower before it is squat.)
    final top = math.min(o.top, h - 0.15);
    final bottom = math.max(
      RoomOpening.minSill,
      math.min(o.bottom, top - RoomOpening.minTall),
    );
    if (shape != TallShape.round) return (bottom, top);
    final across = math.min(l, h - 0.15 - RoomOpening.minSill);
    final y0 = math.max(RoomOpening.minSill, math.min(bottom, top - across));
    return (y0, y0 + across);
  }
  if (o.style == 'round') {
    final mid = (o.bottom + top) / 2;
    return (mid - l / 2, mid + l / 2);
  }
  return (o.bottom, top);
}

/// A round or arched hole's outline (wall space, from u = [a]) and the
/// middle its rays come from (null: a rectangle).
(List<(double, double)>, (double, double))? _holeShape(
  RoomOpening o,
  double a,
  double l,
  double y0,
  double y1,
) {
  if (o.styleInfo?.tall case final t? when t != TallShape.rect) {
    return tallOutline(t, a, l, y0, y1);
  }
  switch (o.style) {
    case 'round':
      final c = (a + l / 2, (y0 + y1) / 2);
      return (_arc(c, l / 2, 15, 360, 12), c);
    case 'arch' || 'archway':
      final r = l / 2, c = (a + r, y1 - r);
      return (
        [..._arc(c, r, 0, 180, 8, closed: false), (a, y0), (a + l, y0)],
        c,
      );
  }
  return null;
}

/// Points round [c] at radius [r], [n] steps from [from] degrees over
/// [span] (closed: the last step back to the first is left out).
List<(double, double)> _arc(
  (double, double) c,
  double r,
  double from,
  double span,
  int n, {
  bool closed = true,
}) => [
  for (var i = 0; i < n + (closed ? 0 : 1); i++)
    () {
      final t = (from + span * i / n) * math.pi / 180;
      return (c.$1 + r * math.cos(t), c.$2 + r * math.sin(t));
    }(),
];

/// A triangle facing [n] (its corners turned to suit).
void _tri(
  MeshBuilder b,
  Vector3 p,
  Vector3 q,
  Vector3 r,
  Vector3 n, {
  List<(double, double)> uv = const [(0, 0), (1, 0), (1, 1)],
}) {
  final c = (q - p).cross(r - p);
  if (c.length < 1e-9) return;
  var (q2, r2, uq, ur) = (q, r, uv[1], uv[2]);
  if (c.dot(n) < 0) (q2, r2, uq, ur) = (r, q, uv[2], uv[1]);
  final i = b.vertex(p.x, p.y, p.z, n.x, n.y, n.z, uv[0].$1, uv[0].$2);
  b.vertex(q2.x, q2.y, q2.z, n.x, n.y, n.z, uq.$1, uq.$2);
  b.vertex(r2.x, r2.y, r2.z, n.x, n.y, n.z, ur.$1, ur.$2);
  b.triangle(i, i + 1, i + 2);
}

/// The wall round a shaped hole, in the hole's rectangle [u0]..[u1] ×
/// [y0]..[y1]: the inside face (in the finish, [metres] a repeat) and
/// the outside face from each outline point out to the rectangle along
/// its ray from the middle, and the reveal lining the cut.
void _shapedWall(
  MeshBuilder inner,
  MeshBuilder shell,
  List<(double, double)> poly,
  (double, double) c,
  double u0,
  double u1,
  double y0,
  double y1,
  double metres, {
  double depth = wallThickness,
  double? shellMetres,
}) {
  final t = depth;
  (double, double) hit((double, double) p) {
    final dx = p.$1 - c.$1, dy = p.$2 - c.$2;
    var k = double.infinity;
    if (dx > 1e-9) k = math.min(k, (u1 - c.$1) / dx);
    if (dx < -1e-9) k = math.min(k, (u0 - c.$1) / dx);
    if (dy > 1e-9) k = math.min(k, (y1 - c.$2) / dy);
    if (dy < -1e-9) k = math.min(k, (y0 - c.$2) / dy);
    return (c.$1 + dx * k, c.$2 + dy * k);
  }

  (double, double) uv((double, double) p) => (p.$1 / metres, 1 - p.$2 / metres);
  // (A yard's outside face is in the finish too, running on the other
  // way: it is seen from behind.)
  (double, double) backUv((double, double) p) =>
      (-p.$1 / shellMetres!, 1 - p.$2 / shellMetres);
  bool onEdge((double, double) p, (double, double) q) =>
      ((p.$1 - u0).abs() < 1e-6 && (q.$1 - u0).abs() < 1e-6) ||
      ((p.$1 - u1).abs() < 1e-6 && (q.$1 - u1).abs() < 1e-6) ||
      ((p.$2 - y0).abs() < 1e-6 && (q.$2 - y0).abs() < 1e-6) ||
      ((p.$2 - y1).abs() < 1e-6 && (q.$2 - y1).abs() < 1e-6);
  final front = Vector3(0, 0, 1), back = Vector3(0, 0, -1);
  for (var i = 0; i < poly.length; i++) {
    final p = poly[i], q = poly[(i + 1) % poly.length];
    final hp = hit(p), hq = hit(q);
    for (final (z, n, b) in [(0.0, front, inner), (-t, back, shell)]) {
      Vector3 v((double, double) a) => Vector3(a.$1, a.$2, z);
      final w = b == inner;
      _tri(
        b,
        v(p),
        v(q),
        v(hq),
        n,
        uv: w
            ? [uv(p), uv(q), uv(hq)]
            : shellMetres != null
            ? [backUv(p), backUv(q), backUv(hq)]
            : const [(0, 0), (1, 0), (1, 1)],
      );
      _tri(
        b,
        v(p),
        v(hq),
        v(hp),
        n,
        uv: w
            ? [uv(p), uv(hq), uv(hp)]
            : shellMetres != null
            ? [backUv(p), backUv(hq), backUv(hp)]
            : const [(0, 0), (1, 0), (1, 1)],
      );
    }
    if (onEdge(p, q)) continue;
    // (The reveal: facing in, toward the middle.)
    final ex = q.$1 - p.$1, ey = q.$2 - p.$2;
    var n = Vector3(-ey, ex, 0)..normalize();
    if (n.x * (c.$1 - p.$1) + n.y * (c.$2 - p.$2) < 0) n = -n;
    final a0 = Vector3(p.$1, p.$2, 0), a1 = Vector3(q.$1, q.$2, 0);
    final b0 = Vector3(p.$1, p.$2, -t), b1 = Vector3(q.$1, q.$2, -t);
    if (shellMetres case final m?) {
      // (Round the reveal: along the cut, and in.)
      final along = math.sqrt(ex * ex + ey * ey) / m, deep = t / m;
      _tri(shell, a0, a1, b1, n, uv: [(0, 0), (along, 0), (along, deep)]);
      _tri(shell, a0, b1, b0, n, uv: [(0, 0), (along, deep), (0, deep)]);
      continue;
    }
    _tri(shell, a0, a1, b1, n);
    _tri(shell, a0, b1, b0, n);
  }
}

/// A flat convex outline [poly] made solid from [z0] to [z1] (texture
/// coordinates across its bounds: once over).
Mesh _prism(List<(double, double)> poly, double z0, double z1) {
  final b = MeshBuilder();
  var x0 = double.infinity, x1 = -double.infinity;
  var y0 = double.infinity, y1 = -double.infinity;
  var cx = 0.0, cy = 0.0;
  for (final (x, y) in poly) {
    x0 = math.min(x0, x);
    x1 = math.max(x1, x);
    y0 = math.min(y0, y);
    y1 = math.max(y1, y);
    cx += x / poly.length;
    cy += y / poly.length;
  }
  (double, double) uv(double x, double y) =>
      ((x - x0) / (x1 - x0), (y1 - y) / (y1 - y0));
  for (var i = 0; i < poly.length; i++) {
    final (px, py) = poly[i];
    final (qx, qy) = poly[(i + 1) % poly.length];
    for (final (z, n) in [(z1, Vector3(0, 0, 1)), (z0, Vector3(0, 0, -1))]) {
      _tri(
        b,
        Vector3(cx, cy, z),
        Vector3(px, py, z),
        Vector3(qx, qy, z),
        n,
        uv: [uv(cx, cy), uv(px, py), uv(qx, qy)],
      );
    }
    var n = Vector3(qy - py, -(qx - px), 0)..normalize();
    if (n.x * (px - cx) + n.y * (py - cy) < 0) n = -n;
    _tri(b, Vector3(px, py, z0), Vector3(qx, qy, z0), Vector3(qx, qy, z1), n);
    _tri(b, Vector3(px, py, z0), Vector3(qx, qy, z1), Vector3(px, py, z1), n);
  }
  return b.build();
}

/// A ring between the outlines [outer] and [inner] (same count, same
/// rays), solid from [z0] to [z1]; [closed]: round, else an arc with its
/// two ends capped.
Mesh _ring(
  List<(double, double)> outer,
  List<(double, double)> inner,
  double z0,
  double z1, {
  bool closed = true,
}) {
  final b = MeshBuilder();
  final n = outer.length;
  var cx = 0.0, cy = 0.0;
  for (final (x, y) in inner) {
    cx += x / n;
    cy += y / n;
  }
  Vector3 v((double, double) p, double z) => Vector3(p.$1, p.$2, z);
  for (var i = 0; i < (closed ? n : n - 1); i++) {
    final j = (i + 1) % n;
    for (final (z, nn) in [(z1, Vector3(0, 0, 1)), (z0, Vector3(0, 0, -1))]) {
      _tri(b, v(inner[i], z), v(inner[j], z), v(outer[j], z), nn);
      _tri(b, v(inner[i], z), v(outer[j], z), v(outer[i], z), nn);
    }
    for (final (ring, out) in [(outer, true), (inner, false)]) {
      final p = ring[i], q = ring[j];
      var nn = Vector3(q.$2 - p.$2, -(q.$1 - p.$1), 0)..normalize();
      final away = nn.x * (p.$1 - cx) + nn.y * (p.$2 - cy) > 0;
      if (away != out) nn = -nn;
      _tri(b, v(p, z0), v(q, z0), v(q, z1), nn);
      _tri(b, v(p, z0), v(q, z1), v(p, z1), nn);
    }
  }
  if (!closed) {
    for (final i in [0, n - 1]) {
      final p = inner[i], q = outer[i];
      final other = inner[i == 0 ? 1 : n - 2];
      var nn = Vector3(q.$2 - p.$2, -(q.$1 - p.$1), 0)..normalize();
      if (nn.x * (other.$1 - p.$1) + nn.y * (other.$2 - p.$2) > 0) nn = -nn;
      _tri(b, v(p, z0), v(q, z0), v(q, z1), nn);
      _tri(b, v(p, z0), v(q, z1), v(p, z1), nn);
    }
  }
  return b.build();
}

/// The colours of the styles (main, trim, metal).
const _chrome = 0xFFC8D0DA, _steelGrey = 0xFF9098A4, _darkSteel = 0xFF3A3642;
const _worn = TexMap(0.5, 0.5);

/// [parts] as room parts, one per texture (carved against each other).
List<RoomPart> _kitParts(String name, List<ShapePart> parts) {
  final by = <String?, List<ShapePart>>{};
  for (final p in parts) {
    (by[p.map == null ? null : p.tex] ??= []).add(p);
  }
  return [
    for (final e in by.entries)
      RoomPart(
        e.key == null ? name : '${name}_${e.key}',
        mesh: _merge(e.value, all: parts, cull: parts),
        material: e.key == null ? 'objects' : 'tex:${e.key}',
      ),
  ];
}

/// The trim round a hole [l] wide from [y0] to [y1], on both faces of
/// the wall; a window's sill inside.
void _casing(
  ShapeKit k,
  double l,
  double y0,
  double y1,
  int c, {
  bool sill = false,
}) {
  const w = _trimW, d = _trimD, t = wallThickness;
  for (final inside in [true, false]) {
    final z = inside ? 0.002 + d / 2 : -t - 0.002 - d / 2;
    final bottom = y0 > 0 && !(inside && sill) ? y0 - w : y0;
    for (final x in [-w / 2, l + w / 2]) {
      k.box(
        w,
        y1 - bottom,
        d,
        c,
        x,
        (y1 + bottom) / 2,
        z,
        tex: 'worn',
        map: _worn,
      );
    }
    k.box(l + 2 * w, w, d, c, l / 2, y1 + w / 2, z, tex: 'worn', map: _worn);
    if (y0 > 0 && !(inside && sill)) {
      k.box(l, w, d, c, l / 2, y0 - w / 2, z, tex: 'worn', map: _worn);
    }
  }
  if (sill) {
    k.box(
      l + 2 * w,
      0.045,
      0.075,
      shade(c, 1.08),
      l / 2,
      y0 - 0.0225,
      0.002 + 0.0375,
      tex: 'worn',
      map: _worn,
    );
  }
}

/// A sash from [x0] to [x1], [y0] to [y1], [sd] thick round [zc]: its
/// frame, a painted pane per lite ([cols] × [rows], [pane] picks each
/// one's picture) and muntins between the lites, in front of and behind
/// the panes (never through them).
void _sash(
  ShapeKit k,
  double x0,
  double x1,
  double y0,
  double y1,
  double zc,
  double sd,
  int cols,
  int rows,
  int c,
  String Function(int i, int j) pane, {
  double bar = 0.05,
  double mun = 0.03,
}) {
  final w = x1 - x0, h = y1 - y0;
  k.box(
    bar,
    h,
    sd,
    c,
    x0 + bar / 2,
    (y0 + y1) / 2,
    zc,
    tex: 'worn',
    map: _worn,
  );
  k.box(
    bar,
    h,
    sd,
    c,
    x1 - bar / 2,
    (y0 + y1) / 2,
    zc,
    tex: 'worn',
    map: _worn,
  );
  for (final y in [y0 + bar / 2, y1 - bar / 2]) {
    k.box(
      w - 2 * bar,
      bar,
      sd,
      c,
      (x0 + x1) / 2,
      y,
      zc,
      tex: 'worn',
      map: _worn,
    );
  }
  final ix0 = x0 + bar, ix1 = x1 - bar, iy0 = y0 + bar, iy1 = y1 - bar;
  final cw = (ix1 - ix0) / cols, ch = (iy1 - iy0) / rows;
  for (var i = 0; i < cols; i++) {
    for (var j = 0; j < rows; j++) {
      // (Each pane runs 1 cm into the frame round it, cut where it is in.)
      final px0 = ix0 + i * cw - (i == 0 ? 0.01 : 0);
      final px1 = ix0 + (i + 1) * cw + (i == cols - 1 ? 0.01 : 0);
      final py0 = iy0 + j * ch - (j == 0 ? 0.01 : 0);
      final py1 = iy0 + (j + 1) * ch + (j == rows - 1 ? 0.01 : 0);
      final pw = px1 - px0, ph = py1 - py0;
      k.box(
        pw,
        ph,
        0.008,
        0xFFFFFFFF,
        (px0 + px1) / 2,
        (py0 + py1) / 2,
        zc,
        tex: pane(i, j),
        map: TexMap(pw, ph, u0: -pw / 2, v0: ph / 2),
      );
    }
  }
  final md = sd / 2 - 0.004 - 0.003;
  for (final s in [1.0, -1.0]) {
    final z = zc + s * (0.006 + md / 2);
    for (var i = 1; i < cols; i++) {
      k.box(mun, iy1 - iy0, md, c, ix0 + i * cw, (iy0 + iy1) / 2, z);
    }
    for (var j = 1; j < rows; j++) {
      for (var i = 0; i < cols; i++) {
        final a = ix0 + i * cw + (i == 0 ? 0 : mun / 2);
        final b = ix0 + (i + 1) * cw - (i == cols - 1 ? 0 : mun / 2);
        k.box(b - a, mun, md, c, (a + b) / 2, iy0 + j * ch, z);
      }
    }
  }
}

/// A styled opening in the gap from [u0] to [u1] (wall space).
RoomPart _styledOpening(
  RoomOpening o,
  double u0,
  double u1,
  double h, [
  double maxOpen = doorOpenAngle,
  double depth = wallThickness,
]) {
  final s = o.styleInfo!;
  final l = u1 - u0;
  final (y0, y1) = openingSpan(o, l, h);
  const t = wallThickness;
  final frame = ShapeKit();
  final children = <RoomPart>[];
  final extras = <String, Object?>{'opening': o.id, 'style': s.id};

  if (!s.leaf) {
    // An open passage: the bare hole, lined by the wall's own reveal
    // (nothing stands in it: no trim, no leaf).
    extras['passage'] = {
      'width': round4(l),
      'height': round4(y1),
      'shape': s.id == 'archway' ? 'arch' : 'square',
    };
  } else if (s.hinged) {
    final c = _doorColour[s.id]!;
    _casing(frame, l, 0, y1, shade(c, 0.86));
    final leaf = ShapeKit();
    final dir = o.hingeLeft ? 1.0 : -1.0;
    final lw = l - 0.006;
    _leaf(leaf, s.id, lw, 0.006, y1 - 0.004, dir, c);
    final swing = o.open ? (o.swingIn ? -1.0 : 1.0) * dir * maxOpen : 0.0;
    // (Swinging in, the pivot is on its room face; out, on its outside
    // face: the leaf turns clear of the reveal either way.)
    final pz = -_leafBack - (o.swingIn ? 0 : _leafD);
    final shift = o.swingIn ? 0.0 : _leafD;
    final parts = [
      for (final p in leaf.parts)
        ShapePart(
          p.group,
          p.mesh,
          p.colour,
          Matrix4.translation(Vector3(0, 0, shift)) * p.transform,
          half: p.half,
          tex: p.tex,
          map: p.map,
        ),
    ];
    children.add(
      RoomPart(
        'door_${o.id}',
        position: Vector3(o.hingeLeft ? 0.003 : l - 0.003, 0, pz),
        rotation: Quaternion.axisAngle(Vector3(0, 1, 0), swing),
        extras: {
          'opening': o.id,
          'style': s.id,
          'tags': ['door'],
          ...o.logicExtras,
          'door': {
            'width': round4(l),
            'height': round4(y1),
            'swing': o.swingIn ? 'in' : 'out',
            'hinge': o.hingeLeft ? 'left' : 'right',
            'openAngle': round4(o.swingIn ? -dir * maxOpen : dir * maxOpen),
            'axis': 'Y',
          },
        },
        children: _kitParts('door_${o.id}_leaf', parts),
      ),
    );
  } else if (s.roll) {
    _shutter(frame, l, y1);
    final hh = y1 - y0;
    // (The curtain hangs down to the bottom bar's top, never into it.)
    final full = hh - _shutterBar;
    final curtain = ShapeKit()
      ..box(
        l - 0.01,
        full,
        0.02,
        0xFFFFFFFF,
        l / 2,
        -full / 2,
        0,
        tex: 'op_shutter',
        map: TexMap(1.0, 0.5, u0: -(l - 0.01) / 2, v0: 0),
      );
    final down = 1 - o.lift;
    final drop = shutterDrop(hh, down);
    children.add(
      RoomPart(
        'door_${o.id}',
        position: Vector3(0, y1, -t / 2),
        visible: drop > 0.001,
        extras: {
          'opening': o.id,
          'style': s.id,
          'tags': ['door'],
          ...o.logicExtras,
          'door': {
            'width': round4(l),
            'height': round4(hh),
            'roll': true,
            'lift': o.lift,
            'axis': 'Y',
          },
        },
        children: [
          RoomPart(
            'door_${o.id}_curtain',
            mesh: _merge(_scaledY(curtain.parts, math.max(0.001, drop))),
            material: 'tex:op_shutter',
          ),
        ],
      ),
    );
    final bar = ShapeKit()
      ..box(
        l - 0.01,
        _shutterBar,
        0.05,
        _steelGrey,
        l / 2,
        _shutterBar / 2,
        0,
        tex: 'worn',
        map: _worn,
      );
    for (final z in [0.031, -0.031]) {
      for (final x in [l * 0.25, l * 0.75]) {
        bar.box(0.16, 0.02, 0.012, _darkSteel, x, 0.03, z);
      }
    }
    children.add(
      RoomPart(
        'shutterbar_${o.id}',
        position: Vector3(0, y1 - hh * down, -t / 2),
        children: _kitParts('shutterbar_${o.id}', bar.parts),
      ),
    );
  } else {
    if (s.tall case final shape?) {
      final line = tallOutline(shape, 0, l, y0, y1);
      // (A yard's thick wall: its outside surround on its outside.)
      _tallFrame(frame, shape, l, y0, y1, line, depth);
      children.add(_tallGlass(o, shape, l, y0, y1, line));
    } else {
      final poly = _holeShape(o, 0, l, y0, y1);
      _window(frame, s.id, l, y0, y1, poly);
    }
    extras['window'] = {
      'width': round4(l),
      'sill': round4(y0),
      'top': round4(y1),
      if (s.tall != null) ...{
        'shape': s.tall!.name,
        'glass': o.glassPattern,
        'tint': o.glassTint,
      },
    };
  }
  var frameParts = _kitParts('opening_${o.id}_frame', frame.parts);
  if (o.shines) frameParts = _litPanes(o, frameParts);
  return RoomPart(
    '${s.kind == OpeningKind.door ? 'doorway' : 'window'}_${o.id}',
    position: Vector3(u0, 0, 0),
    extras: s.kind == OpeningKind.door && s.leaf ? {'style': s.id} : extras,
    children: [...frameParts, ...children],
  );
}

/// A shutter's bottom bar's height.
const _shutterBar = 0.05;

/// How much of its full length a shutter's curtain shows in a hole
/// [hh] tall, [down] of the way down (0: rolled up out of sight).
double shutterDrop(double hh, double down) =>
    math.max(0, hh * down - _shutterBar) / (hh - _shutterBar);

/// [parts] squashed to [k] of their height down from y = 0 (a shutter's
/// curtain rolled part way up).
List<ShapePart> _scaledY(List<ShapePart> parts, double k) => [
  for (final p in parts)
    ShapePart(
      p.group,
      p.mesh,
      p.colour,
      Matrix4.compose(Vector3.zero(), Quaternion.identity(), Vector3(1, k, 1)) *
          p.transform,
      tex: p.tex,
      map: p.map == null
          ? null
          : TexMap(p.map!.metresU, p.map!.metresV / k, u0: p.map!.u0, v0: 0),
    ),
];

const _doorColour = <String, int>{
  'entry': 0xFF2E8C8C,
  'plank': 0xFFE0508C,
  'porthole': 0xFFF0C030,
  'steel': 0xFF7A4AB0,
  'slatted': 0xFF6AB83C,
};

/// A door's leaf ([style]), [lw] wide, from [yb] to [yt], hinged at x =
/// 0 and running along [dir] × x, its room face at z = 0 (the leaf is
/// [_leafD] thick behind it). Things on its faces keep 5 cm or more off
/// the hinge so they swing clear of the trim.
void _leaf(
  ShapeKit k,
  String style,
  double lw,
  double yb,
  double yt,
  double dir,
  int c,
) {
  const d = _leafD;
  final xmin = dir > 0 ? 0.0 : -lw;
  final lh = yt - yb;
  // A box of the leaf at (x, y, z) in leaf terms (x from the hinge), its
  // texture over the whole leaf once ([whole]) or worn paint.
  void box(
    double w,
    double h,
    double dd,
    int col,
    double x,
    double y,
    double z, {
    String? tex = 'worn',
    bool whole = false,
    double turnX = 0,
  }) {
    final bx = dir * x;
    k.box(
      w,
      h,
      dd,
      col,
      bx,
      y,
      z,
      turnX: turnX,
      tex: tex,
      map: tex == null
          ? null
          : whole
          ? TexMap(lw, lh, u0: xmin - bx, v0: yt - y)
          : _worn,
    );
  }

  final mid = (yb + yt) / 2;
  void knob(double y) {
    for (final z in [0.02, -d - 0.02]) {
      box(0.05, 0.05, 0.04, _chrome, lw - 0.08, y, z, tex: null);
    }
  }

  switch (style) {
    case 'entry':
      // Stiles and rails round two panels set 1 cm back on both faces,
      // our own stickers on them.
      const sw = 0.12;
      final rails = [(yt - 0.06, 0.12), (1.0, 0.14), (yb + 0.11, 0.22)];
      for (final x in [sw / 2, lw - sw / 2]) {
        box(sw, lh, d, c, x, mid, -d / 2);
      }
      for (final (y, hh) in rails) {
        box(lw - 2 * sw, hh, d, c, lw / 2, y, -d / 2);
      }
      final panel = shade(c, 0.92);
      final up0 = 1.07, up1 = yt - 0.12, lo0 = yb + 0.22, lo1 = 0.93;
      box(
        lw - 2 * sw,
        up1 - up0,
        d / 2,
        panel,
        lw / 2,
        (up0 + up1) / 2,
        -d / 2,
      );
      box(
        lw - 2 * sw,
        lo1 - lo0,
        d / 2,
        panel,
        lw / 2,
        (lo0 + lo1) / 2,
        -d / 2,
      );
      final face = -d / 4 + 0.003;
      for (final (id, x, y) in [
        ('star', 0.34, 1.55),
        ('bolt', 0.64, 1.3),
        ('alien', 0.5, 0.52),
      ]) {
        final tx = roomTexture('sticker_$id')!;
        k.mesh(
          cutoutMesh(tx, tx.w / 64, tx.h / 64),
          0xFFFFFFFF,
          at: Vector3(dir * lw * x, y, face),
          tex: 'sticker_$id',
          map: const TexMap.mesh(),
        );
      }
      knob(1.0);
    case 'plank':
      // Five boards in two pinks, two battens on the room face, a latch.
      for (var i = 0; i < 5; i++) {
        final pw = lw / 5;
        box(
          pw,
          lh,
          d,
          i.isEven ? c : shade(c, 0.9),
          pw * (i + 0.5),
          mid,
          -d / 2,
        );
      }
      for (final y in [yb + 0.35, yt - 0.35]) {
        box(
          lw - 0.1,
          0.12,
          0.02,
          shade(c, 0.8),
          0.05 + (lw - 0.1) / 2,
          y,
          0.01,
        );
      }
      box(0.08, 0.16, 0.012, _darkSteel, lw - 0.1, 1.0, 0.006, tex: null);
      box(0.03, 0.1, 0.03, _steelGrey, lw - 0.1, 1.0, 0.027, tex: null);
      box(0.03, 0.1, 0.03, _steelGrey, lw - 0.1, 1.0, -d - 0.015, tex: null);
    case 'porthole':
      // A leaf round a square hole; the round porthole's pane sits back in
      // it, a chrome ring on each face covers the hole's corners.
      const s = 0.34, cy = 1.45;
      final h0 = cy - s / 2, h1 = cy + s / 2;
      box(lw, h0 - yb, d, c, lw / 2, (yb + h0) / 2, -d / 2);
      box(lw, yt - h1, d, c, lw / 2, (h1 + yt) / 2, -d / 2);
      final side = (lw - s) / 2;
      box(side, s, d, c, side / 2, cy, -d / 2);
      box(side, s, d, c, lw - side / 2, cy, -d / 2);
      box(
        s,
        s,
        0.008,
        0xFFFFFFFF,
        lw / 2,
        cy,
        -d / 2,
        tex: 'op_pane',
        whole: false,
      );
      final rc = (0.0, 0.0);
      final outer = _arc(rc, 0.27, 15, 360, 12),
          inner = _arc(rc, 0.15, 15, 360, 12);
      for (final (z0, z1) in [(0.0, 0.02), (-d - 0.02, -d)]) {
        k.mesh(
          _ring(outer, inner, z0, z1),
          _chrome,
          at: Vector3(dir * lw / 2, cy, 0),
        );
      }
      for (final z in [0.003, -d - 0.003]) {
        box(
          lw - 0.12,
          0.24,
          0.006,
          _steelGrey,
          0.06 + (lw - 0.12) / 2,
          yb + 0.14,
          z,
        );
      }
      box(0.05, 0.07, 0.02, _chrome, lw - 0.08, 1.0, 0.01, tex: null);
      box(0.14, 0.03, 0.03, _chrome, lw - 0.14, 1.0, 0.035, tex: null);
      box(0.14, 0.03, 0.03, _chrome, lw - 0.14, 1.0, -d - 0.015, tex: null);
    case 'steel':
      // A slab with our painted X braces and rivets, flat bars proud round
      // it and across its middle, a pull bar.
      box(
        lw,
        lh,
        d,
        0xFFFFFFFF,
        lw / 2,
        mid,
        -d / 2,
        tex: 'op_steel',
        whole: true,
      );
      final bar = shade(c, 0.8);
      for (final z in [0.004, -d - 0.004]) {
        // (The hinge side's bar keeps 5 cm off the hinge.)
        for (final x in [0.085, lw - 0.035]) {
          box(0.07, lh, 0.008, bar, x, mid, z);
        }
        for (final y in [yb + 0.035, 1.05, yt - 0.035]) {
          box(lw - 0.19, 0.07, 0.008, bar, (0.12 + lw - 0.07) / 2, y, z);
        }
      }
      box(
        0.03,
        0.32,
        0.03,
        _chrome,
        lw - 0.1,
        1.0,
        0.008 + 0.037 + 0.015,
        tex: null,
      );
      for (final y in [0.89, 1.11]) {
        box(
          0.02,
          0.02,
          0.037,
          _steelGrey,
          lw - 0.1,
          y,
          0.008 + 0.0185,
          tex: null,
        );
      }
    case 'slatted':
      // Stiles and rails round slanted louvres (see-through between).
      const sw = 0.1;
      final f0 = yb + 0.22, f1 = yt - 0.12;
      for (final x in [sw / 2, lw - sw / 2]) {
        box(sw, lh, d, c, x, mid, -d / 2);
      }
      box(lw - 2 * sw, 0.12, d, c, lw / 2, yt - 0.06, -d / 2);
      box(lw - 2 * sw, 0.22, d, c, lw / 2, yb + 0.11, -d / 2);
      final n = ((f1 - f0 - 0.04) / 0.085).floor();
      final gap = (f1 - f0) / n;
      for (var i = 0; i < n; i++) {
        box(
          lw - 2 * sw - 0.002,
          0.065,
          0.012,
          shade(c, 0.88),
          lw / 2,
          f0 + gap * (i + 0.5),
          -d / 2,
          turnX: -0.55,
        );
      }
      knob(1.0);
  }
}

/// A roll-up shutter's housing over the hole and its guide rails.
void _shutter(ShapeKit k, double l, double y1) {
  const c = 0xFF8A8290;
  k.box(
    l + 0.1,
    0.3,
    0.24,
    c,
    l / 2,
    y1 + 0.15,
    0.002 + 0.12,
    tex: 'worn',
    map: _worn,
  );
  for (final x in [-0.025, l + 0.025]) {
    k.box(
      0.05,
      y1,
      0.05,
      0xFF6A6470,
      x,
      y1 / 2,
      0.002 + 0.025,
      tex: 'worn',
      map: _worn,
    );
    k.box(0.05, y1, 0.04, 0xFF6A6470, x, y1 / 2, -wallThickness - 0.002 - 0.02);
  }
}

/// A window of [style] in a hole [l] wide from [y0] to [y1] ([poly]: a
/// shaped hole's outline, from x = 0).
void _window(
  ShapeKit k,
  String style,
  double l,
  double y0,
  double y1,
  (List<(double, double)>, (double, double))? poly,
) {
  const t = wallThickness;
  String pane(int i, int j) => 'op_pane';
  switch (style) {
    case 'taped':
      const c = 0xFFEADCB8;
      _casing(k, l, y0, y1, shade(c, 0.9), sill: true);
      for (final (a, b, side) in [(0.0, l / 2, 0), (l / 2, l, 1)]) {
        _sash(
          k,
          a + (side == 0 ? 0.004 : 0),
          b - (side == 1 ? 0.004 : 0),
          y0 + 0.004,
          y1 - 0.004,
          -0.045,
          0.04,
          1,
          3,
          c,
          (i, j) => (j + side).isEven ? 'op_pane_tape' : 'op_pane',
        );
        final hx = side == 0 ? l / 2 - 0.03 : l / 2 + 0.03;
        k.box(0.025, 0.12, 0.025, _chrome, hx, (y0 + y1) / 2, -0.025 + 0.0125);
      }
    case 'slider':
      const c = 0xFF4AB8C8;
      _casing(k, l, y0, y1, shade(c, 0.88), sill: true);
      _sash(
        k,
        0.004,
        l / 2 + 0.025,
        y0 + 0.004,
        y1 - 0.004,
        -0.035,
        0.035,
        1,
        1,
        c,
        pane,
      );
      _sash(
        k,
        l / 2 - 0.025,
        l - 0.004,
        y0 + 0.004,
        y1 - 0.004,
        -0.085,
        0.035,
        1,
        1,
        c,
        pane,
      );
      k.box(0.025, 0.14, 0.02, _chrome, 0.03, (y0 + y1) / 2, -0.0175 + 0.01);
      k.box(
        0.025,
        0.14,
        0.02,
        _chrome,
        l - 0.03,
        (y0 + y1) / 2,
        -0.0675 + 0.01,
      );
    case 'round':
      const c = 0xFFE0508C;
      final (outline, centre) = poly!;
      final r = l / 2;
      final ringOut = _arc(centre, r + 0.05, 15, 360, 12);
      k.mesh(
        _ring(ringOut, outline, 0.002, 0.03),
        shade(c, 0.9),
        tex: 'worn',
        map: _worn,
      );
      k.mesh(_ring(ringOut, outline, -t - 0.026, -t - 0.002), shade(c, 0.9));
      for (var i = 0; i < 4; i++) {
        final a = i * math.pi / 2;
        k.box(
          0.04,
          0.04,
          0.01,
          _steelGrey,
          centre.$1 + math.cos(a) * (r + 0.02),
          centre.$2 + math.sin(a) * (r + 0.02),
          0.035,
          turnZ: math.pi / 4,
        );
      }
      k.mesh(
        _prism(outline, -0.044, -0.036),
        0xFFFFFFFF,
        tex: 'op_pane',
        map: const TexMap.mesh(),
      );
      final inR = r * math.cos(math.pi / 12);
      for (final (z0, z1) in [(-0.034, -0.014), (-0.066, -0.046)]) {
        final zc = (z0 + z1) / 2, dd = z1 - z0;
        k.box(0.035, inR * 2, dd, c, centre.$1, centre.$2, zc);
        for (final s in [-1.0, 1.0]) {
          k.box(
            inR - 0.0175,
            0.035,
            dd,
            c,
            centre.$1 + s * (inR + 0.0175) / 2,
            centre.$2,
            zc,
          );
        }
      }
    case 'glassBlock':
      const c = 0xFFB8B0A8;
      _casing(k, l, y0, y1, c, sill: true);
      k.box(l, y1 - y0, 0.03, 0xFFD0C8BC, l / 2, (y0 + y1) / 2, -0.06);
      final n = 4, cw = l / n, ch = (y1 - y0) / n;
      for (var i = 0; i < n; i++) {
        for (var j = 0; j < n; j++) {
          final bw = cw - 0.03, bh = ch - 0.03;
          k.box(
            bw,
            bh,
            0.08,
            0xFFFFFFFF,
            cw * (i + 0.5),
            y0 + ch * (j + 0.5),
            -0.06,
            tex: 'op_glassblock',
            map: TexMap(bw, bh, u0: -bw / 2, v0: bh / 2),
          );
        }
      }
    case 'arch':
      const c = 0xFF8A4AC0;
      final (outline, centre) = poly!;
      final r = l / 2, ys = centre.$2;
      final arcIn = _arc(centre, r, 0, 180, 8, closed: false);
      final arcOut = _arc(centre, r + _trimW, 0, 180, 8, closed: false);
      final tc = shade(c, 0.88);
      k.mesh(
        _ring(arcOut, arcIn, 0.002, 0.002 + _trimD, closed: false),
        tc,
        tex: 'worn',
        map: _worn,
      );
      k.mesh(
        _ring(arcOut, arcIn, -t - 0.002 - _trimD, -t - 0.002, closed: false),
        tc,
      );
      for (final inside in [true, false]) {
        final z = inside ? 0.002 + _trimD / 2 : -t - 0.002 - _trimD / 2;
        final yb = inside ? y0 : y0 - _trimW;
        for (final x in [-_trimW / 2, l + _trimW / 2]) {
          k.box(
            _trimW,
            ys - yb,
            _trimD,
            tc,
            x,
            (ys + yb) / 2,
            z,
            tex: 'worn',
            map: _worn,
          );
        }
        if (!inside) k.box(l, _trimW, _trimD, tc, l / 2, y0 - _trimW / 2, z);
      }
      k.box(
        l + 2 * _trimW,
        0.045,
        0.075,
        shade(c, 0.95),
        l / 2,
        y0 - 0.0225,
        0.002 + 0.0375,
        tex: 'worn',
        map: _worn,
      );
      k.mesh(
        _prism(outline, -0.044, -0.036),
        0xFFFFFFFF,
        tex: 'op_pane',
        map: const TexMap.mesh(),
      );
      for (final (z0, z1) in [(-0.034, -0.014), (-0.066, -0.046)]) {
        final zc = (z0 + z1) / 2, dd = z1 - z0;
        k.box(
          0.035,
          ys + r - 0.004 - y0,
          dd,
          c,
          centre.$1,
          (y0 + ys + r - 0.004) / 2,
          zc,
        );
        for (final s in [-1.0, 1.0]) {
          k.box(
            r - 0.0175,
            0.035,
            dd,
            c,
            centre.$1 + s * (r + 0.0175) / 2,
            ys,
            zc,
          );
        }
        for (final a in [math.pi / 4, 3 * math.pi / 4]) {
          const r0 = 0.06;
          final r1 = r - 0.04;
          final m = (r0 + r1) / 2;
          k.box(
            r1 - r0,
            0.03,
            dd,
            c,
            centre.$1 + math.cos(a) * m,
            ys + math.sin(a) * m,
            zc,
            turnZ: a,
          );
        }
      }
    case 'factory':
      const c = 0xFFF07A2A;
      _casing(k, l, y0, y1, shade(c, 0.88), sill: true);
      _sash(
        k,
        0.004,
        l - 0.004,
        y0 + 0.004,
        y1 - 0.004,
        -0.06,
        0.07,
        3,
        3,
        c,
        pane,
        bar: 0.06,
        mun: 0.04,
      );
      for (final x in [-_trimW / 2, l + _trimW / 2]) {
        k.box(
          0.05,
          0.05,
          0.008,
          _steelGrey,
          x,
          y1 + _trimW / 2,
          0.002 + _trimD + 0.004,
        );
      }
  }
}
