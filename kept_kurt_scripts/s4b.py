exec(open('/tmp/claude-0/s/954265419635/scratchpad/s2.py').read().split("edit('lib/src/design.dart'")[0])
edit('lib/src/wall_trim_build.dart',[
("""/// lower band, that part too. [shape]: how the finished meshes follow the
/// wall.
""","""/// lower band, that part too. [shape]: how the finished meshes follow the
/// wall ([faces]: each as it was and as it became).
"""),
("""  Mesh m,
  Mesh Function(Mesh) shape,
) {
  final t = d.trim;
  final own""","""  Mesh m,
  Mesh Function(Mesh) shape, [
  List<(Mesh, Mesh)>? faces,
]) {
  Mesh shaped(Mesh m) {
    final s = shape(m);
    faces?.add((m, s));
    return s;
  }

  final t = d.trim;
  final own"""),
("return [RoomPart(name, mesh: shape(m), material: material)];","return [RoomPart(name, mesh: shaped(m), material: material)];"),
("RoomPart(name, mesh: shape(high), material: material),","RoomPart(name, mesh: shaped(high), material: material),"),
("RoomPart('${name}_band', mesh: shape(low), material: ledgeMaterial(band)),","RoomPart(\n        '${name}_band',\n        mesh: shaped(low),\n        material: ledgeMaterial(band),\n      ),"),
("""/// The face of a moulding: (out""","""/// How a moulding follows a rough or broken wall: each of its points
/// moved as the wall's own face is under it ([faces]: its insides, flat
/// and as they are), so it lies on the stones and not on the line they
/// were made from.
Mesh Function(Mesh) _onFaces(List<(Mesh, Mesh)> faces) {
  final near = <int, List<(Mesh, Mesh, int)>>{};
  var u0 = double.infinity, u1 = -double.infinity, top = 0.0;
  for (final (m, s) in faces) {
    for (var t = 0; t < m.indices.length; t += 3) {
      var a = double.infinity, b = -double.infinity;
      for (var k = 0; k < 3; k++) {
        final i = m.indices[t + k] * 3;
        a = math.min(a, m.positions[i]);
        b = math.max(b, m.positions[i]);
        top = math.max(top, m.positions[i + 1]);
      }
      u0 = math.min(u0, a);
      u1 = math.max(u1, b);
      for (var k = (a * 2).floor(); k <= (b * 2).floor(); k++) {
        (near[k] ??= []).add((m, s, t));
      }
    }
  }
  Vector3 moved(double u, double y) {
    u = u.clamp(u0 + 1e-5, u1 - 1e-5);
    y = y.clamp(1e-5, top - 1e-5);
    var best = double.infinity;
    var out = Vector3.zero();
    for (final (m, s, t) in near[(u * 2).floor()] ?? const []) {
      Vector3 p(Mesh g, int k) => _v3(g.positions, g.indices[t + k]);
      final a = p(m, 0), b = p(m, 1), c = p(m, 2);
      final den = (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y);
      if (den.abs() < 1e-12) continue;
      final f = ((b.y - c.y) * (u - c.x) + (c.x - b.x) * (y - c.y)) / den;
      final g = ((c.y - a.y) * (u - c.x) + (a.x - c.x) * (y - c.y)) / den;
      final h = 1 - f - g;
      // (How far outside it: the nearest one, by a hole's edge.)
      final off = -math.min(0.0, math.min(f, math.min(g, h)));
      if (off >= best) continue;
      best = off;
      out =
          (p(s, 0) - a) * f.clamp(0.0, 1.0) +
          (p(s, 1) - b) * g.clamp(0.0, 1.0) +
          (p(s, 2) - c) * h.clamp(0.0, 1.0);
      if (off <= 1e-9) break;
    }
    return out;
  }

  return (m) {
    final p = Float32List.fromList(m.positions);
    for (var i = 0; i + 2 < p.length; i += 3) {
      final o = moved(p[i], p[i + 1]);
      p[i] += o.x;
      p[i + 1] += o.y;
      // (A little prouder: over the ridges between its points.)
      p[i + 2] += o.z + (p[i + 2] > 1e-6 ? 0.015 : 0);
    }
    return _faceted(p, m);
  };
}

/// The face of a moulding: (out"""),
("final step = d.rough || d.crumbled ? 0.5 : meshGrain(d);","final step = d.rough || d.crumbled ? 0.125 : meshGrain(d);"),
("""    final n = math.max(1, ((b - a) / (blocks ? 0.6 : step)).ceil());
""","""    final n = math.max(
      1,
      ((b - a) / (blocks ? math.max(0.6, step) : step)).ceil(),
    );
"""),
])
if False: pass
edit('lib/src/build.dart',[
("..._wallInsides(d, wall, '${name}_inside', inner.build(), onGround),","..._wallInsides(\n        d,\n        wall,\n        '${name}_inside',\n        inner.build(),\n        onGround,\n        faces,\n      ),"),
("..._wallMouldings(d, run, f, onGround),","..._wallMouldings(\n        d,\n        run,\n        f,\n        d.rough || d.crumbled ? _onFaces(faces) : (m) => m,\n      ),"),
("  final name = run.name, stubName = run.name.replaceFirst('wall_', 'stub_');\n","  final faces = <(Mesh, Mesh)>[];\n  final name = run.name, stubName = run.name.replaceFirst('wall_', 'stub_');\n"),
])
edit('test/wall_details_test.dart',[
("expect(nodes, contains('wall_back_inside_band'));\n    expect(nodes.any((n) => '$n'.startsWith('wall_back_trim')), isTrue);","expect(nodes, contains('wall_right_inside_band'));\n    expect(nodes.any((n) => '$n'.startsWith('wall_right_trim')), isTrue);"),
])
if bad:
    for b in bad: print(b)
else:
    for p,t in ALL.items(): open(p,'w').write(t)
    print('ok')
