// The side windows wind down: on every body each door's glass is a part
// of its own on its door, goes down inside the door (between its card
// and its skin, no deeper than the door), is cut at the belt where
// nothing hides the inside of the door, keeps its damage stages, and is
// in the .glb as a node of its own with how far it opens. And the
// marker: whether someone beside it can lean out.
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

CarDesign _car(String body, [Map<String, String> parts = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...parts}));

List<Vector3> _points(CarPiece p) => [
  for (var i = 0; i < p.mesh.positions.length; i += 3)
    Vector3(
          p.mesh.positions[i],
          p.mesh.positions[i + 1],
          p.mesh.positions[i + 2],
        ) +
        p.position,
];

/// [v] (car space, shut) with the window on [m] [open].
Vector3 _moved(CarMover m, Vector3 v, double open) =>
    Quaternion.axisAngle(
      m.axis,
      m.angle * open,
    ).asRotationMatrix().transformed(v - m.pivot) +
    m.pivot +
    m.slide! * open;

void main() {
  for (final b in carBodies) {
    group(b.id, () {
      final m = buildCarModel(_car(b.id));
      test('each door with glass has a window part, on it', () {
        expect([
          for (final w in m.windows) w.id,
        ], unorderedEquals(windowIdsFor(b)));
        expect(m.windows, isNotEmpty);
        expect(m.windows.length.isEven, isTrue);
        for (final w in m.windows) {
          final mv = m.movers.firstWhere((x) => x.id == w.id);
          expect(mv, same(w.mover));
          expect(mv.on, w.door);
          expect(m.movers.any((x) => x.id == w.door), isTrue);
          expect(mv.slide, isNotNull);
          expect(mv.sill, isNotNull);
          final glass = m.pieces.firstWhere((p) => p.name == 'glass.${w.door}');
          expect(glass.mover, w.id);
          expect(glass.glass, isTrue);
          // It goes down at least far enough for an arm, and no further
          // than it is tall.
          expect(w.drop, greaterThan(0.25), reason: w.id);
          expect(w.drop, lessThanOrEqualTo(w.height), reason: w.id);
          final (wide, tall) = w.openingSize;
          expect(wide, greaterThan(0.4), reason: w.id);
          // (Its lower end, where its top edge is not level with its
          // foot.)
          expect(tall, lessThan(w.drop + 0.01), reason: w.id);
          expect(tall, greaterThan(w.drop - 0.05), reason: w.id);
          // The left is the right's mirror.
          final twin = m.windows.firstWhere(
            (o) =>
                o.id ==
                (w.id.endsWith('right')
                    ? w.id.replaceAll('right', 'left')
                    : w.id.replaceAll('left', 'right')),
          );
          expect(twin.drop, closeTo(w.drop, 1e-4));
          expect(twin.mover.slide!.z, closeTo(-w.mover.slide!.z, 1e-4));
        }
      });

      test('wound down it is inside its door', () {
        for (final w in m.windows) {
          final side = w.out.z;
          final door = m.pieces.firstWhere((p) => p.name == w.door);
          final pts = _points(door);
          final belt = math.min(w.corners[0].y, w.corners[1].y);
          final foot = pts.map((v) => v.y).reduce(math.min);
          final glass = m.pieces.firstWhere((p) => p.name == 'glass.${w.door}');
          for (final open in [0.25, 0.5, 0.75, 1.0]) {
            final moved = [
              for (final v in _points(glass)) _moved(w.mover, v, open),
            ];
            // (Along each edge of the pane, where it is under the belt:
            // between the door's inner face and its skin there.)
            for (var i = 0; i < moved.length; i++) {
              for (var j = i + 1; j < moved.length; j++) {
                for (var t = 0.0; t <= 1.0; t += 0.05) {
                  final v = moved[i] + (moved[j] - moved[i]) * t;
                  if (v.y > belt - 0.012) continue;
                  final why = '${w.id} at $open: $v';
                  final walls = _through(
                    door,
                    v.x,
                    v.y,
                  ).map((z) => z * side).toList();
                  if (walls.length < 2) {
                    // (Past the door's end: never by much.)
                    expect(
                      _through(door, v.x - 0.03, v.y).length +
                          _through(door, v.x + 0.03, v.y).length,
                      greaterThan(1),
                      reason: why,
                    );
                    continue;
                  }
                  final card = walls.reduce(math.min);
                  final skin = walls.reduce(math.max);
                  // (Where the glass stands in from the card at the
                  // belt, its foot passes in front of the card's top
                  // as it starts down: as far as the window says.)
                  expect(
                    v.z * side,
                    greaterThan(card + 0.002 - w.inCabin * 1.2),
                    reason: why,
                  );
                  expect(v.z * side, lessThan(skin - 0.001), reason: why);
                  expect(v.y, greaterThan(foot + 0.02), reason: why);
                }
              }
            }
          }
          expect(w.inCabin, lessThan(0.025), reason: w.id);
          if (!const [
            'roadster',
            'gullwingCoupe',
            'microVan',
            'retroCoupe',
          ].contains(b.id)) {
            expect(w.inCabin, 0, reason: w.id);
          }
          // Fully open, what it says is left open is: the pane's top
          // edge is down at the opening's foot.
          final top = [
            for (final v in [w.corners[2], w.corners[3]]) _moved(w.mover, v, 1),
          ];
          final o = w.opening;
          expect(top[0].y, closeTo(o[1].y, 0.05), reason: w.id);
          expect(top[1].y, closeTo(o[0].y, 0.05), reason: w.id);
          if (w.full) {
            for (final v in top) {
              expect(
                (v - w.mover.pivot).dot(w.mover.sill!),
                lessThan(0.03),
                reason: w.id,
              );
            }
          }
        }
      });

      test('the live car: cut at the belt, whole again shut', () async {
        final c = await buildCar(_car(b.id));
        Node node(String name) {
          Node? hit;
          // (A part's node is before its own piece of the same name.)
          c.root.visit(Matrix4.identity(), (n, _) {
            if (n.name == name) hit ??= n;
          });
          return hit!;
        }

        for (final w in m.windows) {
          final part = node(w.id), glass = node('glass.${w.door}');
          expect(node(w.door).children, contains(part), reason: w.id);
          expect(part.children, contains(glass), reason: w.id);
          final whole = glass.mesh!;
          final area = _area(whole);
          var last = area;
          for (final open in [0.25, 0.5, 0.75, 1.0]) {
            c.pose = CarPose({w.id: open});
            // What is drawn is over the belt, once the part has moved.
            final mesh = glass.mesh!;
            final turn = Quaternion.axisAngle(
              w.mover.axis,
              w.mover.angle * open,
            ).asRotationMatrix();
            for (var i = 0; i < mesh.positions.length; i += 3) {
              final v =
                  turn.transformed(
                    Vector3(
                          mesh.positions[i],
                          mesh.positions[i + 1],
                          mesh.positions[i + 2],
                        ) +
                        glass.position,
                  ) +
                  w.mover.slide! * open;
              expect(
                v.dot(w.mover.sill!),
                greaterThan(-1e-4),
                reason: '${w.id} at $open',
              );
            }
            // Less of it the further down, about as much as is over
            // the belt.
            final now = glass.visible ? _area(mesh) : 0.0;
            expect(now, lessThan(last - 1e-4), reason: '${w.id} at $open');
            last = now;
          }
          expect(
            last,
            lessThan(area * (1 - w.drop / w.height) + 0.02),
            reason: w.id,
          );
          if (w.full) expect(last, lessThan(0.012), reason: w.id);
          c.pose = CarPose.shut;
          expect(glass.mesh, same(whole), reason: w.id);
          expect(glass.visible, isTrue);
        }
        // Every window down at once, and with the doors open: the pane
        // goes with its door.
        c.pose = CarPose.windowsDown;
        final w = m.windows.first;
        final glass = node('glass.${w.door}');
        Vector3 at() {
          late Vector3 p;
          c.root.visit(Matrix4.identity(), (n, world) {
            if (n == node(w.id)) p = world.getTranslation();
          });
          return p;
        }

        final shut = at();
        c.pose = CarPose({...CarPose.windowsDown.open, w.door: 1});
        expect((at() - shut).length, greaterThan(0.05));
        expect(node(w.id).children, contains(glass));
        c.dispose();
      });

      test('it draws in order half down and down', () async {
        final c = await buildCar(_car(b.id));
        final scene = Scene()..root.add(c.root);
        for (final open in [0.5, 1.0]) {
          c.pose = CarPose({for (final w in m.windows) w.id: open});
          final r = flushCheck(
            '${b.id} windows $open',
            scene,
            subject: c.root,
            views: flushViews(pitches: const [-0.45, 0.15], turns: 8),
          );
          expect(r.per10k, lessThan(15), reason: '$r');
          final cop = coplanarLayers(c.root).values.fold(0.0, (a, x) => a + x);
          expect(cop, 0, reason: '${b.id} at $open');
        }
        c.dispose();
      });

      test('the .glb: a node of its own under its door, how it opens', () {
        final json = glbJson(exportCarGlb(m))!;
        final nodes = (json['nodes'] as List).cast<Map>();
        int at(String name) => nodes.indexWhere((n) => n['name'] == name);
        final data = ((json['extras'] as Map)['gameData'] as Map)['windows'];
        expect((data as List).length, m.windows.length);
        for (final w in m.windows) {
          final n = nodes[at(w.id)], door = nodes[at(w.door)];
          expect(door['children'], contains(at(w.id)), reason: w.id);
          final x = n['extras'] as Map;
          expect(x['opens'], isTrue);
          expect(x['window'], isTrue);
          expect(x['on'], w.door);
          expect(x['full'], w.full);
          expect(x['drop'], closeTo(w.drop, 1e-3));
          expect(x['paneHeight'], closeTo(w.height, 1e-3));
          // (The file's axes: nose +Z, up +Y.)
          final slide = (x['slide'] as List).cast<num>();
          expect(slide[1], closeTo(w.mover.slide!.y, 1e-3));
          expect((x['sill'] as List)[1], greaterThan(0.9));
          expect(x.containsKey('axis'), w.mover.angle != 0);
          // Its glass is under it, at every damage stage.
          final kids = [
            for (final k in (n['children'] as List).cast<int>())
              nodes[k]['name'] as String,
          ];
          expect(kids, contains('glass.${w.door}'), reason: w.id);
          final stages = {
            for (final k in (n['children'] as List).cast<int>())
              (nodes[k]['extras'] as Map?)?['damageStage'],
          };
          expect(
            stages,
            containsAll(['beatUp', 'damaged', 'wrecked']),
            reason: w.id,
          );
          // The game data names it, with its opening and the marker.
          final g = data.cast<Map>().firstWhere((e) => e['id'] == w.id);
          expect(g['node'], w.id);
          expect(g['door'], w.door);
          expect(g['drop'], closeTo(w.drop, 1e-3));
          final o = g['opening'] as Map;
          expect((o['corners'] as List).length, 4);
          expect(o['height'], closeTo(w.openingSize.$2, 1e-3));
          // (The file's right side is -x.)
          final out = (o['out'] as List).cast<num>();
          expect(out[0].sign, -w.out.z.sign, reason: w.id);
          final lean = g['leanOut'] as Map;
          expect(['green', 'yellow', 'red'], contains(lean['level']));
        }
      });

      test('its damage stages ride it, and wind down', () async {
        final part = [for (final p in damagePartsOf(b.id)) p.id].firstWhere(
          (id) => id.startsWith('window.door') && id.endsWith('right'),
        );
        final w = m.windows.firstWhere((x) => x.id == part);
        for (final stage in DamageStage.values.skip(1)) {
          final d = damagePart(_car(b.id), part, stage);
          final dm = buildCarModel(d);
          final mine = [
            for (final p in dm.pieces)
              if ((p.damagePart ?? damagePartOf(p, b.id)) == part) p,
          ];
          expect(mine, isNotEmpty, reason: '$part $stage');
          for (final p in mine) {
            expect(
              p.mover,
              p.name.contains('.roof') ? w.door : w.id,
              reason: '$part $stage ${p.name}',
            );
          }
          final c = await buildCar(d);
          c.pose = CarPose({w.id: 0.5});
          c.pose = CarPose({w.id: 1});
          c.pose = CarPose.shut;
          c.dispose();
        }
      });
    });
  }

  test('who can lean out of which window', () {
    final levels = <String, String>{};
    for (final b in carBodies) {
      final m = buildCarModel(_car(b.id));
      for (final g in (m.gameData['windows'] as List).cast<Map>()) {
        final lean = g['leanOut'] as Map;
        if ((g['id'] as String).endsWith('right')) {
          levels['${b.id} ${g['id']}'] =
              '${lean['level']} ${lean['seat']} arm ${lean['arm']} '
              'head ${lean['head']} of ${lean['heights']} '
              '${lean['conflicts']}';
        }
        // A level is green only with nothing in the way.
        final all = [
          if (lean['conflicts'] case final List l) ...l,
          if (lean['conflicts'] case final Map by)
            for (final l in by.values) ...l as List,
        ];
        expect(lean['level'] == 'green', all.isEmpty, reason: '$g');
      }
    }
    // ignore: avoid_print
    levels.forEach((k, v) => print('$k: $v'));
  });
}

double _area(Mesh m) {
  var a = 0.0;
  Vector3 at(int v) => Vector3(
    m.positions[v * 3],
    m.positions[v * 3 + 1],
    m.positions[v * 3 + 2],
  );
  for (var t = 0; t < m.indices.length; t += 3) {
    final p = at(m.indices[t]);
    a += (at(m.indices[t + 1]) - p).cross(at(m.indices[t + 2]) - p).length / 2;
  }
  return a;
}

/// Where the line along z through (x, y) meets [piece]'s faces (z each).
List<double> _through(CarPiece piece, double x, double y) {
  final v = piece.mesh.positions, ix = piece.mesh.indices;
  final o = piece.position;
  final out = <double>[];
  for (var i = 0; i < ix.length; i += 3) {
    final a = ix[i] * 3, b = ix[i + 1] * 3, c = ix[i + 2] * 3;
    final ax = v[a] + o.x, ay = v[a + 1] + o.y, az = v[a + 2] + o.z;
    final bx = v[b] + o.x, by = v[b + 1] + o.y, bz = v[b + 2] + o.z;
    final cx = v[c] + o.x, cy = v[c + 1] + o.y, cz = v[c + 2] + o.z;
    final den = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy);
    if (den.abs() < 1e-12) continue;
    final l1 = ((by - cy) * (x - cx) + (cx - bx) * (y - cy)) / den;
    final l2 = ((cy - ay) * (x - cx) + (ax - cx) * (y - cy)) / den;
    final l3 = 1 - l1 - l2;
    if (l1 < -1e-6 || l2 < -1e-6 || l3 < -1e-6) continue;
    out.add(l1 * az + l2 * bz + l3 * cz);
  }
  return out;
}
