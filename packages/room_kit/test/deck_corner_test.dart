// Raised blocks (decks) of one height round an open square: at its inner
// corners their sides and their lips close, read back from the .glb.
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// Where the ray from [o] along [d] meets the front of triangle [t].
double? _hit(Vector3 o, Vector3 d, (Vector3, Vector3, Vector3) t) {
  final (a, b, c) = t;
  final e1 = b - a, e2 = c - a, p = d.cross(e2), det = e1.dot(p);
  if (det < 1e-12) return null;
  final s = o - a, u = s.dot(p) / det;
  if (u < -1e-6 || u > 1 + 1e-6) return null;
  final q = s.cross(e1), v = d.dot(q) / det;
  if (v < -1e-6 || u + v > 1 + 1e-6) return null;
  final k = e2.dot(q) / det;
  return k > 0 ? k : null;
}

/// How four blocks take the corners of the square from cell 6 to 18.
const _layouts = {
  'rows whole': [(0, 0, 24, 6), (0, 18, 24, 6), (0, 6, 6, 12), (18, 6, 6, 12)],
  'columns whole': [
    (0, 0, 6, 24),
    (18, 0, 6, 24),
    (6, 0, 12, 6),
    (6, 18, 12, 6),
  ],
  'each takes one': [
    (0, 0, 18, 6),
    (18, 0, 6, 18),
    (6, 18, 18, 6),
    (0, 6, 6, 18),
  ],
};

void main() {
  for (final MapEntry(key: how, value: cells) in _layouts.entries) {
    test('inner corners of equal blocks close: $how', () async {
      for (final kind in ['solid', 'own sides', 'rough', 'outdoor', 'slab']) {
        for (final look in [FacetLook.ps1, FacetLook.clean]) {
          for (final style in RoomStyle.values) {
            for (final (h, lip) in [(1.0, 0.2), (2.0, 1.0), (3.3, 0.0)]) {
              final d = repairRoom(
                RoomDesign(
                  name: 'ring',
                  width: 24,
                  depth: 24,
                  height: 8,
                  style: style,
                  outdoor: kind == 'outdoor',
                  rough: kind == 'rough',
                  decks: [
                    for (final (i, (x, z, w, dd)) in cells.indexed)
                      RoomDeck(
                        id: 'k$i',
                        x: x,
                        z: z,
                        width: w,
                        depth: dd,
                        height: h,
                        solid: kind != 'slab',
                        lip: lip,
                        finish: kind == 'own sides' ? 'dgSewerBrick' : null,
                      ),
                  ],
                ),
              );
              final why = '$how $kind ${look.name} ${style.name} $h lip $lip';
              expect(d.decks, hasLength(4), reason: why);
              final top = d.decks.first.height;
              final rail = d.decks.first.parapetHeight;
              final tris = <(Vector3, Vector3, Vector3)>[];
              void walk(Node n, Matrix4 at) {
                final m = at * n.local;
                if (n.mesh case final g? when n.name.startsWith('deck_')) {
                  Vector3 v(int i) => m.transformed3(
                    Vector3(
                      g.positions[i * 3],
                      g.positions[i * 3 + 1],
                      g.positions[i * 3 + 2],
                    ),
                  );
                  for (var i = 0; i < g.indices.length; i += 3) {
                    tris.add((
                      v(g.indices[i]),
                      v(g.indices[i + 1]),
                      v(g.indices[i + 2]),
                    ));
                  }
                }
                for (final c in n.children) {
                  walk(c, m);
                }
              }

              final glb = exportRoomGlb(d, look: look);
              walk((await loadGltfModel(glb)).node, Matrix4.identity());
              double? first(Vector3 o, Vector3 dir) {
                double? s;
                for (final t in tris) {
                  final k = _hit(o, dir, t);
                  if (k != null && (s == null || k < s)) s = k;
                }
                return s;
              }

              for (final sx in [-1.0, 1.0]) {
                for (final sz in [-1.0, 1.0]) {
                  // The last metre of each side, from the open square.
                  final lo = kind == 'slab' ? top - RoomDeck.slab : 0.0;
                  final hi = top + (kind == 'rough' ? 0 : rail);
                  for (var i = 0; i < 6; i++) {
                    for (var j = 0; j < 5; j++) {
                      final y = lo + (hi - lo) * (j + 0.5) / 5;
                      final along = 3 - (i + 0.3) / 6;
                      for (final at in [
                        Vector3(sx * 3, y, sz * along),
                        Vector3(sx * along, y, sz * 3),
                      ]) {
                        final o = Vector3(0, y, 0);
                        final s = first(o, (at - o)..normalize());
                        expect(s, isNotNull, reason: '$why: side at $at');
                        expect(
                          s,
                          lessThan((at - o).length + 0.3),
                          reason: '$why: side at $at',
                        );
                      }
                    }
                  }
                  // The lips' own corner, from above.
                  if (rail > 0) {
                    const p = RoomDeck.parapetThickness / 2;
                    final o = Vector3(sx * (3 + p), top + 3, sz * (3 + p));
                    final s = first(o, Vector3(0, -1, 0))!;
                    expect(
                      o.y - s,
                      greaterThan(top + rail * 0.5),
                      reason: '$why: the lip at corner $sx, $sz',
                    );
                    // (And solid there, where the room says what is.)
                    if (kind != 'outdoor') {
                      final m = Vector3(o.x, top + rail / 2, o.z);
                      expect(
                        roomSolids(d).any((s) {
                          final a = (s['min']! as List).cast<num>();
                          final b = (s['max']! as List).cast<num>();
                          return a[0] < m.x &&
                              m.x < b[0] &&
                              a[1] < m.y &&
                              m.y < b[1] &&
                              a[2] < m.z &&
                              m.z < b[2];
                        }),
                        isTrue,
                        reason: '$why: the lip is solid at $sx, $sz',
                      );
                    }
                  }
                }
              }
            }
          }
        }
      }
    }, timeout: const Timeout(Duration(minutes: 6)));
  }
}
