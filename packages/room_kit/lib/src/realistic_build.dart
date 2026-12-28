part of 'build.dart';

// The realistic look ([RoomStyle.realistic]) put on a built room: its
// parts, shapes, places, names and logic as they are, each part's
// material and colours changed to what it is really made of
// (realistic_look.dart), its round corners shaded smooth, and the shade
// it keeps wherever things meet worked out at the corners it already has
// and kept in their colours. Nothing is cut finer for it: a room costs a
// game about what it did, and the .glb and the preview take the result
// as they take any room. Things standing indoors get the soft shadow
// pictures things outdoors have (shadow_build.dart).

/// Things whose round parts are too blocky for the look: made rounder
/// (each triangle bent into four), in it only.
const _roundedThings = {'wcSacks', 'hlUrn', 'inGlassCabinet'};

/// How much less light everything takes than in the normal look, whose
/// colours are bright paint.
const _dimmer = 0.88;

/// Faces meeting flatter than this are one round surface.
final _creaseCos = math.cos(50 * math.pi / 180);

/// How far something keeps the light off a corner (metres), on things
/// and on the room itself.
const _thingReach = 0.8, _shellReach = 1.1;

/// How far a shadow lies over an indoor floor (metres).
const _indoorShadowLift = 0.02;

/// Whether [material] is left as it is: skies, lights, shadows, what
/// Item Creator items are drawn with.
bool _keepsMaterial(String material) =>
    material == skyMaterial ||
    material == skyGlowMaterial ||
    material == haloMaterial ||
    material == wetShineMaterial ||
    material == shadowMaterial ||
    material == 'puddle' ||
    _glowPart(material) ||
    itemMaterialOf(material) != null;

bool _glowPart(String m) =>
    m == 'glow' || m == 'dim' || m.startsWith('glow:') || m.startsWith('dim:');

RoomModel _realisticModel(RoomModel m) {
  final d = m.design;
  final shell = <_ShadeTri>[];
  // (What the room itself is: its floor, walls, ceiling, decks.)
  void shellOf(RoomPart p, Matrix4 up) {
    if (p.name.startsWith('obj_') || p.stub) return;
    final at = up.multiplied(
      Matrix4.compose(p.position, p.rotation, Vector3.all(1)),
    );
    if (p.mesh case final mesh? when _isShell(m, p)) {
      _addTris(shell, mesh, at);
    }
    for (final c in p.children) {
      shellOf(c, at);
    }
  }

  if (!d.outdoor) shellOf(m.root, Matrix4.identity());
  final shellTree = _ShadeTree(shell);

  RoomPart shellPart(RoomPart p, Matrix4 up) {
    if (p.name.startsWith('obj_')) {
      final id = p.name.substring(4);
      final o = d.object(id);
      final out = _realisticThing(p, o?.type ?? '');
      if (!d.outdoor && o != null && !_hung(up)) {
        final t = roomObjectType(o.type);
        if (t != null &&
            t.mount == RoomMount.floor &&
            !t.cover &&
            o.on == null &&
            o.level == 0) {
          if (_objectShadow(d, id, o.type, p, lift: _indoorShadowLift)
              case final s?) {
            out.children.add(s);
          }
        }
      }
      return out;
    }
    final at = up.multiplied(
      Matrix4.compose(p.position, p.rotation, Vector3.all(1)),
    );
    if (_isShell(m, p)) {
      final mesh = p.mesh!;
      final colours = Uint32List.fromList([
        for (var i = 0; i < mesh.vertexCount; i++)
          realTimes(
            p.material == 'shell'
                ? naturalColour(mesh.colors?[i] ?? 0xFFFFFFFF)
                : mesh.colors?[i] ?? 0xFFFFFFFF,
            shellTree.t.isEmpty
                ? _dimmer
                : _dimmer *
                      _open(
                        shellTree,
                        at.transform3(_v3(mesh.positions, i)),
                        _turned(at, _v3(mesh.normals, i)),
                        _shellReach,
                        0.5,
                      ),
          ),
      ]);
      return _as(
        p,
        mesh: _recoloured(mesh, colours),
        children: [for (final c in p.children) shellPart(c, at)],
      );
    }
    // (Doors, windows, buildings' fittings, fences: things without an
    // object of their own.)
    final own = _realisticOwn(p, p.name, null);
    return _as(
      own,
      children: [...own.children, for (final c in p.children) shellPart(c, at)],
    );
  }

  final root = shellPart(m.root, Matrix4.identity());
  return RoomModel(
    d,
    root,
    {
      for (final e in m.textures.entries)
        e.key: realisticFinish(e.value.$1, e.value.$2, material: e.key),
    },
    m.lights,
    items: m.items,
  );
}

/// Whether what is under [up] hangs on a wall (its own node turned).
bool _hung(Matrix4 up) => up.getTranslation().length2 > 1e-9;

/// The room's own surfaces: in its finishes, or its plain edges.
bool _isShell(RoomModel m, RoomPart p) =>
    p.mesh != null &&
    (p.material == 'shell' || m.textures.containsKey(p.material));

RoomPart _as(
  RoomPart p, {
  Mesh? mesh,
  String? material,
  List<RoomPart>? children,
}) => RoomPart(
  p.name,
  mesh: mesh ?? p.mesh,
  material: material ?? p.material,
  position: p.position.clone(),
  rotation: p.rotation.clone(),
  children: children ?? [],
  extras: p.extras,
  layer: p.layer,
  visible: p.visible,
  wall: p.wall,
  run: p.run,
  stub: p.stub,
);

Mesh _recoloured(Mesh m, Uint32List colours) => Mesh(
  positions: m.positions,
  normals: m.normals,
  uvs: m.uvs,
  indices: m.indices,
  colors: colours,
  sortOffsets: m.sortOffsets,
);

Vector3 _v3(Float32List l, int i) =>
    Vector3(l[i * 3], l[i * 3 + 1], l[i * 3 + 2]);

Vector3 _turned(Matrix4 at, Vector3 n) =>
    at.transform3(n) - at.getTranslation();

/// Object [p] of [type] (its node), with what shades it: itself and the
/// ground it stands on.
RoomPart _realisticThing(RoomPart p, String type) {
  final tris = <_ShadeTri>[];
  void gather(RoomPart q, Matrix4 up) {
    if (!q.visible || q.extras['visible'] == false) return;
    final at = identical(q, p)
        ? up
        : up.multiplied(
            Matrix4.compose(q.position, q.rotation, Vector3.all(1)),
          );
    if (q.mesh case final mesh?
        when !_keepsMaterial(q.material) &&
            q.material != 'glass' &&
            q.material != 'clear') {
      _addTris(tris, mesh, at);
    }
    for (final c in q.children) {
      gather(c, at);
    }
  }

  gather(p, Matrix4.identity());
  final tree = _ShadeTree(tris);
  final mount = roomObjectType(type)?.mount;
  RoomPart walk(RoomPart q, Matrix4 up) {
    final at = identical(q, p)
        ? up
        : up.multiplied(
            Matrix4.compose(q.position, q.rotation, Vector3.all(1)),
          );
    final own = _realisticOwn(q, type, (
      tree,
      at,
      ground: mount == RoomMount.floor,
    ));
    return _as(
      own,
      children: [...own.children, for (final c in q.children) walk(c, at)],
    );
  }

  return walk(p, Matrix4.identity());
}

/// Part [p] itself (its children left out): its material and colours in
/// the look. Where its triangles are of more than one stuff the rest go
/// in parts of their own under it (`<name>_<stuff>`).
RoomPart _realisticOwn(
  RoomPart p,
  String type,
  (_ShadeTree, Matrix4, {bool ground})? shade,
) {
  final mesh = p.mesh;
  if (mesh == null || _keepsMaterial(p.material)) return _as(p);
  final cols = mesh.colors;
  if (p.material == 'backdrop' ||
      p.material == 'glass' ||
      p.material == 'clear') {
    return _as(
      p,
      mesh: cols == null
          ? mesh
          : _recoloured(
              mesh,
              Uint32List.fromList([for (final c in cols) naturalColour(c)]),
            ),
    );
  }
  final texture = p.material.startsWith('tex:')
      ? p.material.substring(4)
      : null;
  if (texture == null && p.material != 'objects') return _as(p);
  final plain = realPlainPictures[texture];

  // Every triangle's stuff, by its first corner's colour.
  final ix = mesh.indices;
  final byStuff = <RealStuff, List<int>>{};
  final stuffOf = <int, RealStuff>{};
  for (var t = 0; t < mesh.triangleCount; t++) {
    final c = cols == null ? 0xFFFFFFFF : cols[ix[t * 3]];
    final s = stuffOf[c] ??= realStuffOf(type, texture, c);
    (byStuff[s] ??= []).add(t);
  }
  if (byStuff.isEmpty) return _as(p);
  final normals = _roundNormals(mesh);
  // (Their flat-coloured parts: the plates, not the cupboard's doors.)
  final round =
      _roundedThings.contains(type) &&
      (texture == null || type != 'inGlassCabinet');
  final parts = <RoomPart>[];
  final order = byStuff.keys.toList()
    ..sort((a, b) => byStuff[b]!.length.compareTo(byStuff[a]!.length));
  final colourOf = <(RealStuff, int), int>{};
  for (final s in order) {
    final out = _RealMesh(mesh, s, shade);
    for (final t in byStuff[s]!) {
      out.triangle(
        t,
        normals,
        round,
        (c) => colourOf[(s, c)] ??= realColourOf(
          s,
          plain == null ? c : pictureColour(texture!),
          type,
        ),
      );
    }
    final first = parts.isEmpty;
    parts.add(
      RoomPart(
        first ? p.name : '${p.name}_${s.name}',
        mesh: out.build(),
        material: s == RealStuff.picture
            ? 'tex:rp_$texture'
            : 'tex:${s.texture}',
        position: first ? p.position.clone() : null,
        rotation: first ? p.rotation.clone() : null,
        extras: first ? p.extras : null,
        layer: p.layer,
        visible: first ? p.visible : true,
        wall: p.wall,
        run: first ? p.run : null,
        stub: p.stub,
      ),
    );
  }
  parts.first.children.addAll(parts.skip(1));
  return parts.first;
}

/// Each triangle corner's normal: smooth across faces that meet flatter
/// than [_creaseCos], sharp elsewhere.
Float32List _roundNormals(Mesh m) {
  final ix = m.indices, n = ix.length;
  final face = Float32List(n);
  final at = <(int, int, int), List<int>>{};
  for (var t = 0; t < n; t += 3) {
    final a = _v3(m.positions, ix[t]);
    var f = (_v3(m.positions, ix[t + 1]) - a).cross(
      _v3(m.positions, ix[t + 2]) - a,
    );
    // (Facing as its own corners say, whichever way round it is.)
    final own =
        _v3(m.normals, ix[t]) +
        _v3(m.normals, ix[t + 1]) +
        _v3(m.normals, ix[t + 2]);
    f = f.length2 < 1e-16 ? own : (f.dot(own) < 0 ? -f : f);
    if (f.length2 > 0) f.normalize();
    face.setRange(t, t + 3, f.storage);
    for (var k = 0; k < 3; k++) {
      final p = ix[t + k] * 3;
      (at[(
                (m.positions[p] * 5000).round(),
                (m.positions[p + 1] * 5000).round(),
                (m.positions[p + 2] * 5000).round(),
              )] ??=
              [])
          .add(t + k);
    }
  }
  final out = Float32List(n * 3);
  for (final corners in at.values) {
    for (final c in corners) {
      final f = c ~/ 3 * 3;
      var x = 0.0, y = 0.0, z = 0.0;
      for (final o in corners) {
        final g = o ~/ 3 * 3;
        if (face[f] * face[g] +
                face[f + 1] * face[g + 1] +
                face[f + 2] * face[g + 2] <
            _creaseCos) {
          continue;
        }
        x += face[g];
        y += face[g + 1];
        z += face[g + 2];
      }
      final l = math.sqrt(x * x + y * y + z * z);
      final k = l < 1e-9 ? 0.0 : 1 / l;
      out[c * 3] = l < 1e-9 ? 0 : x * k;
      out[c * 3 + 1] = l < 1e-9 ? 1 : y * k;
      out[c * 3 + 2] = l < 1e-9 ? 0 : z * k;
    }
  }
  return out;
}

/// The triangles of one part that are one stuff, being put together.
class _RealMesh {
  _RealMesh(this.from, this.stuff, this.shade) {
    final b = from.bounds;
    long = [b[3] - b[0], b[4] - b[1], b[5] - b[2]];
  }
  final Mesh from;
  final RealStuff stuff;
  final (_ShadeTree, Matrix4, {bool ground})? shade;
  late final List<double> long;

  final pos = <double>[], nor = <double>[], uv = <double>[], sort = <double>[];
  final col = <int>[], idx = <int>[];
  final _known =
      <(double, double, double, int, int, int, int, int, int), int>{};
  final _lit = <(int, int, int, int, int, int), double>{};

  void triangle(
    int t,
    Float32List normals,
    bool round,
    int Function(int colour) colour,
  ) {
    final v = [for (var k = 0; k < 3; k++) from.indices[t * 3 + k]];
    final p = [for (final i in v) _v3(from.positions, i)];
    final n = [for (var k = 0; k < 3; k++) _v3(normals, t * 3 + k)];
    final c = [
      for (final i in v)
        colour(from.colors == null ? 0xFFFFFFFF : from.colors![i]),
    ];
    // (The photo laid straight on, by the way it faces, in metres; a
    // drawn picture as it was.)
    final f = (p[1] - p[0]).cross(p[2] - p[0]);
    final ax = f.x.abs(), ay = f.y.abs(), az = f.z.abs();
    final (a, b) = ay >= ax && ay >= az ? (0, 2) : (ax >= az ? (2, 1) : (0, 1));
    final turn = switch (stuff) {
      // (Wood's grain runs along the piece.)
      RealStuff.wood ||
      RealStuff.paintedWood ||
      RealStuff.bark => long[a] > long[b],
      RealStuff.boards => long[b] > long[a],
      _ => false,
    };
    (double, double) uvAt(Vector3 q, int i) => stuff == RealStuff.picture
        ? (from.uvs[i * 2], from.uvs[i * 2 + 1])
        : turn
        ? (q[b] / stuff.metres, q[a] / stuff.metres)
        : (q[a] / stuff.metres, -q[b] / stuff.metres);
    final so = from.sortOffsets;
    void put(
      List<Vector3> p,
      List<Vector3> n,
      List<(double, double)> u,
      List<int> c,
    ) {
      for (var k = 0; k < 3; k++) {
        idx.add(_corner(p[k], n[k], u[k], c[k]));
      }
      if (so != null) {
        sort.addAll([so[t * 3], so[t * 3 + 1], so[t * 3 + 2]]);
      }
    }

    final u = [for (var k = 0; k < 3; k++) uvAt(p[k], v[k])];
    if (!round || stuff == RealStuff.picture) {
      put(p, n, u, c);
      return;
    }
    // (Rounder: a corner in the middle of each side, out on the curve
    // its two ends' normals make.)
    Vector3 between(int i, int j) {
      final m = (p[i] + p[j]) * 0.5;
      final a = m - n[i] * (m - p[i]).dot(n[i]);
      final b = m - n[j] * (m - p[j]).dot(n[j]);
      return m + ((a + b) * 0.5 - m) * 0.8;
    }

    Vector3 normal(int i, int j) => (n[i] + n[j])..normalize();
    final mp = [between(0, 1), between(1, 2), between(2, 0)];
    final mn = [normal(0, 1), normal(1, 2), normal(2, 0)];
    final mu = [for (var k = 0; k < 3; k++) uvAt(mp[k], v[k])];
    final mc = [c[0], c[1], c[2]];
    put(
      [p[0], mp[0], mp[2]],
      [n[0], mn[0], mn[2]],
      [u[0], mu[0], mu[2]],
      [c[0], mc[0], mc[2]],
    );
    put(
      [mp[0], p[1], mp[1]],
      [mn[0], n[1], mn[1]],
      [mu[0], u[1], mu[1]],
      [mc[0], c[1], mc[1]],
    );
    put(
      [mp[2], mp[1], p[2]],
      [mn[2], mn[1], n[2]],
      [mu[2], mu[1], u[2]],
      [mc[2], mc[1], c[2]],
    );
    put(mp, mn, mu, mc);
  }

  int _corner(Vector3 p, Vector3 n, (double, double) u, int c) {
    int r(double v, double k) => (v * k).round();
    final key = (
      p.x,
      p.y,
      p.z,
      r(n.x, 500),
      r(n.y, 500),
      r(n.z, 500),
      r(u.$1, 5000),
      r(u.$2, 5000),
      c,
    );
    return _known[key] ??= () {
      var k = 1.0;
      if (shade case (final tree, final at, :final ground)) {
        k =
            _lit[(
              r(p.x, 1000),
              r(p.y, 1000),
              r(p.z, 1000),
              r(n.x, 20),
              r(n.y, 20),
              r(n.z, 20),
            )] ??= _open(
              tree,
              at.transform3(p),
              _turned(at, n),
              _thingReach,
              0.45,
              ground: ground,
            );
      }
      pos.addAll([p.x, p.y, p.z]);
      nor.addAll([n.x, n.y, n.z]);
      uv.addAll([u.$1, u.$2]);
      col.add(realTimes(c, k * _dimmer));
      return col.length - 1;
    }();
  }

  Mesh build() => Mesh(
    positions: Float32List.fromList(pos),
    normals: Float32List.fromList(nor),
    uvs: Float32List.fromList(uv),
    colors: Uint32List.fromList(col),
    indices: Uint32List.fromList(idx),
    sortOffsets: sort.isEmpty ? null : Float32List.fromList(sort),
  );
}

// ------------------------------------------------------------- the shade

typedef _ShadeTri = (Vector3 a, Vector3 ab, Vector3 ac);

void _addTris(List<_ShadeTri> out, Mesh m, Matrix4 at) {
  final p = [
    for (var i = 0; i < m.vertexCount; i++) at.transform3(_v3(m.positions, i)),
  ];
  for (var t = 0; t < m.indices.length; t += 3) {
    final a = p[m.indices[t]];
    out.add((a, p[m.indices[t + 1]] - a, p[m.indices[t + 2]] - a));
  }
}

/// Which ways a corner looks for the light (round +z).
final List<Vector3> _shadeRays = [
  for (var i = 0; i < 12; i++)
    () {
      final z = 1 - (i + 0.5) / 12 * 0.95;
      final r = math.sqrt(1 - z * z), a = i * 2.399963;
      return Vector3(math.cos(a) * r, math.sin(a) * r, z);
    }(),
];

/// How light a corner at [p] facing [n] is: 1 in the open, down to
/// [least] where everything within [reach] is in its way. [ground]: the
/// floor (y 0) is in its way too.
double _open(
  _ShadeTree tree,
  Vector3 p,
  Vector3 n,
  double reach,
  double least, {
  bool ground = false,
}) {
  final o = p + n * 0.012;
  final side = (n.y.abs() < 0.9 ? Vector3(0, 1, 0) : Vector3(1, 0, 0)).cross(n)
    ..normalize();
  final up = n.cross(side);
  var open = 0.0;
  for (final r in _shadeRays) {
    final w = side * r.x + up * r.y + n * r.z;
    if (ground && o.y > 0 && w.y < 0) {
      final far = -o.y / w.y;
      if (far < reach * 0.6) continue;
    }
    if (!tree.blocked(o, w, reach)) open += 1;
  }
  return least + (1 - least) * open / _shadeRays.length;
}

/// Triangles in boxes in boxes, to ask whether one is in a ray's way.
class _ShadeTree {
  _ShadeTree(this.t) : _ids = List.generate(t.length, (i) => i) {
    if (t.isNotEmpty) _split(0, t.length);
  }
  final List<_ShadeTri> t;
  final List<int> _ids;
  final _box = <double>[];
  final _node = <(int from, int to, int left, int right)>[];

  int _split(int a, int b) {
    final lo = Vector3.all(double.infinity),
        hi = Vector3.all(double.negativeInfinity);
    for (var i = a; i < b; i++) {
      final (p, ab, ac) = t[_ids[i]];
      for (final q in [p, p + ab, p + ac]) {
        Vector3.min(lo, q, lo);
        Vector3.max(hi, q, hi);
      }
    }
    final me = _node.length;
    _node.add((a, b, -1, -1));
    _box.addAll([lo.x, lo.y, lo.z, hi.x, hi.y, hi.z]);
    if (b - a > 6) {
      final d = hi - lo;
      final k = d.x > d.y && d.x > d.z ? 0 : (d.y > d.z ? 1 : 2);
      double mid(int i) => 3 * t[i].$1[k] + t[i].$2[k] + t[i].$3[k];
      final part = _ids.sublist(a, b)..sort((x, y) => mid(x).compareTo(mid(y)));
      _ids.setRange(a, b, part);
      final m = (a + b) ~/ 2;
      final l = _split(a, m), r = _split(m, b);
      _node[me] = (a, b, l, r);
    }
    return me;
  }

  bool blocked(Vector3 o, Vector3 d, double far) {
    if (_node.isEmpty) return false;
    double inv(double v) => 1 / (v.abs() < 1e-9 ? 1e-9 : v);
    final ix = inv(d.x), iy = inv(d.y), iz = inv(d.z);
    final stack = <int>[0];
    while (stack.isNotEmpty) {
      final me = stack.removeLast();
      final b = me * 6;
      var t0 = 0.0, t1 = far;
      for (var k = 0; k < 3; k++) {
        final v = k == 0 ? ix : (k == 1 ? iy : iz), at = o[k];
        final x = (_box[b + k] - at) * v, y = (_box[b + 3 + k] - at) * v;
        t0 = math.max(t0, math.min(x, y));
        t1 = math.min(t1, math.max(x, y));
      }
      if (t0 > t1 + 1e-9) continue;
      final (from, to, l, r) = _node[me];
      if (l >= 0) {
        stack
          ..add(l)
          ..add(r);
        continue;
      }
      for (var i = from; i < to; i++) {
        final (a, ab, ac) = t[_ids[i]];
        final h = d.cross(ac);
        final det = ab.dot(h);
        if (det.abs() < 1e-12) continue;
        final s = o - a;
        final u = s.dot(h) / det;
        if (u < 0 || u > 1) continue;
        final c = s.cross(ab);
        final v = d.dot(c) / det;
        if (v < 0 || u + v > 1) continue;
        final w = ac.dot(c) / det;
        if (w > 0.004 && w < far) return true;
      }
    }
    return false;
  }
}
