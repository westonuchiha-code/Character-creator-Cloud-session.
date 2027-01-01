import 'dart:math' as math;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:room_kit/room_kit.dart';

const layouts = <String, List<(int, int, int, int)>>{
  'long': [(0, 0, 24, 6), (0, 18, 24, 6), (0, 6, 6, 12), (18, 6, 6, 12)],
  'tall': [(0, 0, 6, 24), (18, 0, 6, 24), (6, 0, 12, 6), (6, 18, 12, 6)],
  'wheel': [(0, 0, 18, 6), (18, 0, 6, 18), (6, 18, 18, 6), (0, 6, 6, 18)],
};
double? hit(Vector3 o, Vector3 d, Vector3 a, Vector3 b, Vector3 c) {
  final e1 = b - a, e2 = c - a, p = d.cross(e2), det = e1.dot(p);
  if (det < 1e-12) return null;
  final t = o - a, u = t.dot(p) / det;
  if (u < -1e-6 || u > 1 + 1e-6) return null;
  final q = t.cross(e1), v = d.dot(q) / det;
  if (v < -1e-6 || u + v > 1 + 1e-6) return null;
  final k = e2.dot(q) / det;
  return k > 0 ? k : null;
}

void main() {
  test('gaps', () async {
    final rnd = math.Random(int.parse(const String.fromEnvironment('SEED', defaultValue: '1')));
    var tried = 0, badRooms = 0;
    for (var n = 0; n < 420; n++) {
      final kinds = ['plain', 'rough', 'outdoor', 'snow', 'crumbled', 'slab'];
      final kind = kinds[n % kinds.length];
      final look = rnd.nextBool() ? FacetLook.ps1 : FacetLook.clean;
      final real = rnd.nextBool(); final withStairs = n % 5 < 4; const withLamp = false;
      final W = 16 + rnd.nextInt(24), D = 16 + rnd.nextInt(24);
      // The open square's cells, and how the four blocks take the corners.
      final bx = 2 + rnd.nextInt(5), bz = 2 + rnd.nextInt(5), ex = W - 2 - rnd.nextInt(5), ez = D - 2 - rnd.nextInt(5);
      final m = rnd.nextInt(3), off = rnd.nextBool() ? 0 : 1;
      final r = switch (m) {
        0 => [(off, off, W - 2 * off, bz - off), (off, ez, W - 2 * off, D - off - ez), (off, bz, bx - off, ez - bz), (ex, bz, W - off - ex, ez - bz)],
        1 => [(off, off, bx - off, D - 2 * off), (ex, off, W - off - ex, D - 2 * off), (bx, off, ex - bx, bz - off), (bx, ez, ex - bx, D - off - ez)],
        _ => [(off, off, ex - off, bz - off), (ex, off, W - off - ex, ez - off), (bx, ez, W - off - bx, D - off - ez), (off, bz, bx - off, D - off - bz)],
      };
      final h = (8 + rnd.nextInt(28)) / 10, lip = [0.0, 0.2, 0.5, 1.0][rnd.nextInt(4)];
      final fin = [null, 'dgSewerBrick', 'dgRuinCourses'][rnd.nextInt(3)];
      final d = repairRoom(RoomDesign(
        name: 'ring', width: W, depth: D, height: 7, outdoor: kind == 'outdoor' || kind == 'snow',
        rough: kind == 'rough', crumbled: kind == 'crumbled', snow: kind == 'snow' ? 0.8 : 0,
        style: real ? RoomStyle.realistic : RoomStyle.values.first,
        floor: 'dgRuinFlags', walls: 'dgRuinCourses',
        decks: [for (final (i, q) in r.indexed) RoomDeck(id: 'k$i', x: q.$1, z: q.$2, width: q.$3, depth: q.$4, height: h, solid: kind != 'slab', lip: lip, finish: fin, stairs: [if (withStairs && i == n % 4) RoomStair(id: 's', side: switch ((m, i)) { (0, 0) || (1, 2) || (2, 0) => RoomWall.front, (0, 1) || (1, 3) || (2, 2) => RoomWall.back, (0, 2) || (1, 0) || (2, 3) => RoomWall.right, _ => RoomWall.left }, at: ((i < 2) == (m == 0) ? bx : bz) + 3, width: 2)])],
      ));
      if (d.decks.length != 4 || d.decks.any((k) => (k.height - d.decks[0].height).abs() > 1e-6)) continue;
      tried++;
      final hh = d.decks[0].height;
      final tris = <(Vector3, Vector3, Vector3)>[];
      void walk(Node n, Matrix4 at) {
        final m = at * n.local;
        if (n.mesh != null && n.name.startsWith('deck_')) {
          Vector3 v(int i) => m.transformed3(Vector3(n.mesh!.positions[i * 3], n.mesh!.positions[i * 3 + 1], n.mesh!.positions[i * 3 + 2]));
          final ix = n.mesh!.indices;
          for (var i = 0; i < ix.length; i += 3) tris.add((v(ix[i]), v(ix[i + 1]), v(ix[i + 2])));
        }
        for (final c in n.children) walk(c, m);
      }
      walk((await loadGltfModel(exportRoomGlb(d, look: look))).node, Matrix4.identity());
      final x0 = bx * .5 - W * .25, x1 = ex * .5 - W * .25, z0 = bz * .5 - D * .25, z1 = ez * .5 - D * .25;
      var bad = 0, noCull = 0; Vector3? eg;
      for (var i = 0; i < 900; i++) {
        final sx = rnd.nextBool(), sz = rnd.nextBool();
        final a = rnd.nextDouble() * 0.9 + 0.02;
        final top = hh;
        final y = kind == 'slab' ? hh - 0.02 - rnd.nextDouble() * 0.15 : 0.04 + rnd.nextDouble() * (top - 0.08);
        final cx = sx ? x0 : x1, cz = sz ? z0 : z1;
        final t = rnd.nextBool() ? Vector3(cx, y, cz + (sz ? a : -a)) : Vector3(cx + (sx ? a : -a), y, cz);
        final o = Vector3((x0 + x1) / 2 + rnd.nextDouble() - .5, y, (z0 + z1) / 2 + rnd.nextDouble() - .5);
        final dir = (t - o)..normalize();
        double? s;
        for (final (p, q, w) in tris) { final k = hit(o, dir, p, q, w); if (k != null && (s == null || k < s)) s = k; }
        if (s == null || s > (t - o).length + 0.3) { bad++; eg = t; }
      }
      if (bad > 0) { badRooms++; print('   stairs ${[for (final k in d.decks) for (final q in k.stairs) '${k.id} ${q.side.name} at ${q.at} w ${q.width} cells ${q.cells(k).toList().first}..${q.cells(k).toList().last}']}'); print('$kind ${look.name} real=$real stairs=$withStairs layout=$m off=$off ${W}x$D b=($bx,$bz) e=($ex,$ez) h=$hh lip=$lip fin=$fin: $bad of 900, e.g. $eg'); }
    }
    print('tried $tried, bad $badRooms');
  }, timeout: const Timeout(Duration(minutes: 9)));
}
