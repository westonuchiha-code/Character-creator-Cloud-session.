def ed(p,rs):
    s=open(p).read()
    for a,b in rs:
        assert s.count(a)>=1,(p,a)
        s=s.replace(a,b,1)
    open(p,'w').write(s)
ed('lib/src/scene/prepared.dart',[
('''/// in `depthBias` or `sortGroup` stay apart and keep them (a sky, a far
/// backdrop).''','''/// in `depthBias` or `sortGroup` stay apart and keep them (a sky, a far
/// backdrop). [whole]: the nodes that are never split into squares, and
/// keep their order (an area's own sky and backdrop, all round it).'''),
('''  bool keepOrder = false,
  int? maxVertices,
}) async {''','''  bool keepOrder = false,
  bool Function(int node)? whole,
  int? maxVertices,
}) async {'''),
('''    final mesh = n.mesh!;
''','''    final mesh = n.mesh!;
    final one = whole?.call(index) ?? false;
    final ordered = keepOrder || one;
'''),
('''          keepOrder ? n.depthBias : 0.0,
          keepOrder ? n.sortGroup : 0,''','''          ordered ? n.depthBias : 0.0,
          ordered ? n.sortGroup : 0,'''),
('_join(mesh, start, count, m, cell, bucket','_join(mesh, start, count, m, one ? null : cell, bucket'),
])
ed('lib/src/scene/loaded_model.dart',[('''            layer: p.layer,
''','''            layer: p.layer,
            depthBias: p.depthBias,
            sortGroup: p.sortGroup,
''')])
ed('lib/src/scene/area_view.dart',[
('''  final model = await prepareModel(
    glb,
    bytes,
    cell: _cell,
''','''  // (The sky and the far backdrop stand all round the area: whole, not
  // cut into the ground's squares.)
  final sky = <int>{}, backdrop = <int>{};
  void far(int i, Set<int>? within) {
    final into = switch (glb.extrasOf(i)['area']) {
      'sky' => sky,
      'backdrop' => backdrop,
      _ => within,
    };
    into?.add(i);
    for (final c in glb.childrenOf(i)) {
      far(c, into);
    }
  }

  for (final r in glb.roots) {
    far(r, null);
  }
  final model = await prepareModel(
    glb,
    bytes,
    cell: _cell,
    whole: (node) => sky.contains(node) || backdrop.contains(node),
'''),
('''            group: apart[node] == null ? '' : glb.nameOf(apart[node]!),
''','''            group: sky.contains(node)
                ? skyGroup
                : apart[node] == null
                ? ''
                : glb.nameOf(apart[node]!),
'''),
('''/// Reads an area's file (a background job''','''/// The group of an area's sky: kept round the camera.
const skyGroup = 'area_sky';

/// Reads an area's file (a background job'''),
('''  /// How far there is anything to see: across the area.
  double get reach => (area.boundsMax - area.boundsMin).length + 20;
''','''  /// How far there is anything to see: across everything the file
  /// shows, its far backdrop too.
  late final double reach = () {
    final b = area.extras['bounds']! as Json;
    final (x0, y0, z0) = jsonXyz(b['min'], 'bounds.min');
    final (x1, y1, z1) = jsonXyz(b['max'], 'bounds.max');
    return Vec3(x1 - x0, y1 - y0, z1 - z0).length + 20;
  }();
'''),
('''    for (final (:mesh, :node) in _model.nodes) {
''','''    for (final (:mesh, :node) in _model.nodes) {
      if (mesh.group == skyGroup) {
        node
          ..position = eye.clone()
          ..visible = true;
        shownTriangles += mesh.mesh.triangleCount;
        continue;
      }
'''),
("import '../world/area.dart';","import '../sim/vec.dart' show Vec3;\nimport '../world/area.dart';"),
])
