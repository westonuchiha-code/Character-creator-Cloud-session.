part of 'build.dart';

// Mountain roads' rock faces and retaining walls built (road_hill.dart),
// a span of a dozen metres or so at a time (`street_hill_<street>_...`), in
// the room at the height of their road. The land beside them is the
// terrain's own, and so is the ground laid from a face's top back onto it
// (at a drop, from the road out to it).

List<RoomPart> _hillParts(
  RoomDesign d,
  StreetNet net,
  Map<String, RoomFinish> finishes, [
  RoomRegion? only,
]) {
  final land = hillLandOf(d);
  if (land == null) return const [];
  final out = <RoomPart>[];
  for (final (k, run) in land.runs.indexed) {
    final look = run.look;
    // (A wall with paint or a mural on it anywhere.)
    final painted =
        run.face == HillFace.wall &&
        (look.wallColour != null ||
            muralOver(
              d,
              run.street,
              run.points.first.s,
              run.points.last.s,
              right: run.right,
            ));
    var first = 0;
    final spans = hillSpans(run).toList();
    for (final (n, pts) in spans.indexed) {
      final from = first;
      first += pts.length - 1;
      final mid = pts[pts.length ~/ 2];
      if (only != null && !only.holds(mid.x, mid.z, regionRound + 8)) continue;
      final id = hillNode(net, land.runs, k, n);
      final p = _object(
        hillFaceType(
          pts,
          rock: run.face == HillFace.rock,
          up: run.up,
          tan: run.face.tan,
          edge: hillEdge,
          first: from,
          capStart: n == 0,
          capEnd: n == spans.length - 1,
          paint: look.wallColour,
          // (No ribs under a mural.)
          smooth: (s) =>
              muralOver(d, run.street, s - 0.3, s + 0.3, right: run.right),
        ),
        PlacedObject(
          id: id,
          type: 'ntfRockFace',
          x: 0,
          z: 0,
          colourway: look.colourway,
        ),
      );
      p.children.forEach(_skyLit);
      final top = _hillGround(d, run, pts, from, finishes, id);
      out.add(
        RoomPart(
          id,
          position: Vector3(pts.first.x, 0, pts.first.z),
          children: [...p.children, ...top],
          extras: {
            'street': 'hill',
            'of': net.streets[run.street].id,
            'kind': run.face.name,
            'where': run.up ? 'uphill' : 'drop',
            // (Seen from far off too: world_far.dart.)
            if (painted) 'painted': true,
          },
        ),
      );
    }
  }
  return out;
}

/// Turns a steep face's light a little to the sky: a tall face by a road
/// has the light of the open sky and the road before it, and is not black
/// on the side away from the sun. (The ground on its top is lit as all
/// ground is.)
void _skyLit(RoomPart p) {
  if (p.name.contains('_ground')) return;
  final n = p.mesh?.normals;
  if (n != null) {
    for (var i = 0; i < n.length; i += 3) {
      if (n[i + 1].abs() > 0.7) continue;
      final v = Vector3(n[i], n[i + 1] + 0.75, n[i + 2])..normalize();
      n
        ..[i] = v.x
        ..[i + 1] = v.y
        ..[i + 2] = v.z;
    }
  }
  p.children.forEach(_skyLit);
}

/// The ground at the top of a face's span [pts] (its first is point
/// [first] of the face): in the land's own finish there.
List<RoomPart> _hillGround(
  RoomDesign d,
  HillRun run,
  List<HillPoint> pts,
  int first,
  Map<String, RoomFinish> finishes,
  String id,
) {
  final rock = run.face == HillFace.rock, tan = run.face.tan;
  final o = pts.first;
  final meshes = <String, _StreetMesh>{};
  (Vector3, Vector3) edges(int j) {
    final q = pts[j];
    final rough = rock ? hillTopRough(first + j, run.up) : 0.0;
    Vector3 at(double out, double y) =>
        Vector3(q.x + q.bx * out, y, q.z + q.bz * out);
    return run.up
        ? (at(q.height / tan + rough, q.y + q.height), at(q.back, q.backY))
        : (at(-hillEdge, q.y + 0.03), at(0, q.y + 0.03));
  }

  for (var j = 0; j + 1 < pts.length; j++) {
    final (a, b) = edges(j);
    final (e, c) = edges(j + 1);
    final under = (b + c) / 2;
    final ground = groundFinishHere(d, under.x, under.z);
    final mat = groundMaterial(d, ground);
    final f = finishes[mat] ??= _groundOr(d, ground);
    final m = meshes[mat] ??= _StreetMesh();
    final n = (b - a).cross(e - a);
    if (n.length2 < 1e-9) continue;
    if (n.y < 0) n.negate();
    n.normalize();
    final ix = [
      for (final v in [a, b, c, e])
        m._vert(v.x - o.x, v.y, v.z - o.z, n, v.x / f.metres, v.z / f.metres),
    ];
    m
      .._tri(ix[0], ix[1], ix[2], n)
      .._tri(ix[0], ix[2], ix[3], n);
  }
  return [
    for (final e in meshes.entries)
      RoomPart(
        '${id}_ground${meshes.length > 1 ? '_${e.key.split(':').last}' : ''}',
        mesh: e.value.build(0),
        material: e.key,
        extras: const {'street': 'hill'},
      ),
  ];
}
