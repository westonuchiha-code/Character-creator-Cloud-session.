// The scrapyard's junk (scrap_props.dart): each heap stands on the
// ground inside its own footprint, is as tall as it says, is made of
// solid faces turned outwards, and stays light enough for a yard full.
import 'package:engine3d/engine3d.dart' show loadGltfModel, Mesh, Node;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  test('every heap fits its footprint, stands on the ground, stays light', () {
    for (final t in scrapObjects) {
      final k = t.shape();
      var tris = 0;
      var x = 0.0, z = 0.0, lo = 1e9, hi = -1e9;
      for (final p in k.parts) {
        final m = p.mesh;
        tris += m.triangleCount;
        for (var i = 0; i < m.positions.length; i += 3) {
          x = x > m.positions[i].abs() ? x : m.positions[i].abs();
          z = z > m.positions[i + 2].abs() ? z : m.positions[i + 2].abs();
          final y = m.positions[i + 1];
          if (y < lo) lo = y;
          if (y > hi) hi = y;
        }
      }
      // ignore: avoid_print
      print('SCRAP ${t.id}: $tris tris, half $x x $z, $lo to $hi');
      expect(x, lessThanOrEqualTo(t.w * RoomDesign.cell / 2), reason: t.id);
      expect(z, lessThanOrEqualTo(t.d * RoomDesign.cell / 2), reason: t.id);
      expect(lo, inInclusiveRange(-0.001, 0.06), reason: t.id);
      expect(hi, closeTo(t.height, 0.08), reason: t.id);
      expect(tris, lessThan(6500), reason: t.id);
    }
  });

  test('the heaps go out in the file whole, with their pictures', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final (id, way) in [
      ('spHeapBig', null),
      ('spHeapBig', 'grape'),
      ('spHeap', null),
      ('spHeap', 'rusted'),
    ]) {
      final t = roomObjectType(id)!;
      const bare = RoomDesign(
        name: 'yard',
        width: 32,
        depth: 32,
        floor: 'phDirt',
        outdoor: true,
      );
      final empty = bare.copyWith(terrain: () => RoomTerrain.flat(bare));
      final (d, why) = placeObject(
        empty,
        id,
        16 - t.w ~/ 2,
        16 - t.d ~/ 2,
        0,
        from: PlacedObject(id: '', type: id, x: 0, z: 0, colourway: way),
      );
      expect(why, isNull, reason: id);
      final file = (await loadGltfModel(exportRoomGlb(d!), name: 'yard')).node;
      final heap = _find(file, (n) => n.name == 'obj_${d.objects.single.id}');
      expect(heap, isNotNull, reason: id);
      final meshes = <Mesh>[];
      final pictures = <Object>{};
      void walk(Node n) {
        if (n.name.endsWith('_shadow')) return;
        if (n.mesh case final m?) {
          meshes.add(m);
          if (n.material?.texture case final p?) pictures.add(p);
        }
        n.children.forEach(walk);
      }

      walk(heap!);
      final made = t.shape().parts;
      expect(
        meshes.fold(0, (n, m) => n + m.triangleCount),
        made.fold(0, (n, p) => n + p.mesh.triangleCount),
        reason: '$id: every triangle',
      );
      // (Every car's paint its own picture, and the rest's, and the earth.)
      expect(
        pictures.length,
        {for (final p in made) p.tex}.length,
        reason: '$id: every picture',
      );
      expect(_find(heap, (n) => n.name.endsWith('_shadow')), isNotNull);
    }
  });
}

Node? _find(Node n, bool Function(Node) want) {
  if (want(n)) return n;
  for (final c in n.children) {
    if (_find(c, want) case final f?) return f;
  }
  return null;
}
