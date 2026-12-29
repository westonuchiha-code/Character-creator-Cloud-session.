// The paintbrush moves in a character's exported .glb, on every base (the
// three frames at three sizes and both extreme sliders) with a hand
// brush, a fan brush, the longest one-handed brush and both staff
// brushes: read back from the files alone (the character's .glb, the
// brush's own .glb on its `grip_R`).
//  * a brush export carries the brush moves for its size, in the battle
//    scene's `paint` group, listed in the file's `clipSet.paint`; an
//    export without a brush (bare hands, a sword) carries none;
//  * each clip's `paint` extras give its marks, with cues at the same
//    times, and every base fits (`fits`);
//  * read back at each mark's time, the brush's `paint_tip` node is
//    where the mark says; a wall stroke's tip runs straight in the wall's
//    plane and a move's dabs all meet the same wall; the slam's tip is
//    on the ground;
//  * with a staff brush the left fist is on the brush's `grip_second`
//    all through the work, and the clip says its left hand is a fist;
//  * a staff brush's arms do not jump between two of the file's frames, on
//    any regular body: the only quick turn is an elbow opening as the
//    staff takes the hand along (the slam's blow);
//  * the brush never goes into the body: the head, the torso, the legs,
//    the other arm (one-handed), any deeper than it is in the battle
//    stance the move starts from and ends in (a stance that itself has
//    the brush in the body is printed: the stance's, not the move's).
//
//   flutter test test/brush_moves_test.dart [--dart-define=SHOW=true]
//     [--dart-define=BRUSH=staff]
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves_brush.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'brush_common.dart';
import 'equip_fit_common.dart' show equipBases;

const _show = bool.fromEnvironment('SHOW');

/// Only the brushes of the kit whose name has this in it (all: none).
const _only = String.fromEnvironment('BRUSH');

/// How deep (metres) the brush may graze the body before it counts.
const _slack = 0.012;

Vector3 _v3(Object? o) {
  final l = (o! as List).cast<num>();
  return Vector3(l[0].toDouble(), l[1].toDouble(), l[2].toDouble());
}

/// The degrees between two turns.
double _between(Quaternion a, Quaternion b) {
  final d = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w;
  return 2 * math.acos(d.abs().clamp(0.0, 1.0)) * 180 / math.pi;
}

/// How far the elbow of [side] is bent in the pose [w], degrees.
double _elbow(Map<String, Matrix4> w, String side) {
  final e = w['lowerArm$side']!.getTranslation();
  final a = (w['upperArm$side']!.getTranslation() - e).normalized();
  final b = (w['hand$side']!.getTranslation() - e).normalized();
  return math.acos(a.dot(b).clamp(-1.0, 1.0)) * 180 / math.pi;
}

/// Bodies that are only ever simple NPCs: their arms are not held to it.
bool _npcOnly(String base) =>
    base.startsWith('Mini') || base.startsWith('Extreme');

/// How far [p] is inside the capsule from [a] to [b], [r] round.
double _inBone(Vector3 p, Vector3 a, Vector3 b, double r) {
  final ab = b - a;
  final u = ((p - a).dot(ab) / ab.length2).clamp(0.0, 1.0);
  return r - (p - (a + ab * u)).length;
}

void main() {
  test('only a brush export carries the brush moves, those for its size', () {
    expect(glbMoveIds().where(brushPaint.containsKey), isEmpty);
    for (final l in Loadout.values) {
      expect(
        glbMoveIds(all: true, loadout: l).where(brushPaint.containsKey),
        isEmpty,
        reason: l.name,
      );
    }
    final hand = brushIdsFor(BrushSize.dagger);
    final staff = brushIdsFor(BrushSize.staff);
    expect(hand, brushIdsFor(BrushSize.sword));
    expect(hand, [
      for (final e in brushPaint.entries)
        if (!e.value.staff) e.key,
    ]);
    expect(staff, [
      for (final e in brushPaint.entries)
        if (e.value.staff) e.key,
    ]);
    expect(hand, isNotEmpty);
    expect(staff, isNotEmpty);
    for (final id in brushMoveIds) {
      expect(gameClips[id], (scene: 'battle', group: 'paint'));
      // (a brush move has no per-loadout variant)
      for (final l in Loadout.values) {
        expect(hasLoadoutVariant(id, l), isFalse);
      }
    }
    // (every kind of mark has a move, for either size)
    for (final ids in [hand, staff]) {
      for (final kind in ['stroke', 'dab', 'splatter']) {
        expect(
          ids.any((id) => brushPaint[id]!.marks.any((m) => m.kind == kind)),
          isTrue,
          reason: kind,
        );
      }
    }
  });

  for (final (baseName, base) in equipBases) {
    test('$baseName: the brush moves, read back', () async {
      final lines = <String>[];
      final wrong = <String>[];
      final stances = <String>{};
      for (final (brushName, brush) in brushKit) {
        if (!brushName.contains(_only)) continue;
        final x = await exportWithBrush(base, brush);
        final ids = brushIdsFor(x.info.size);
        final staff = x.info.size == BrushSize.staff;
        final k = weaponScale(x.spec);
        final set = (glbJson(x.glb)!['extras']! as Map)['clipSet']! as Map;
        expect((set['paint']! as Map)['clips'], ids);
        expect((set['paint']! as Map)['hands'], staff ? 2 : 1);
        final tipNode = x.brush.find('paint_tip')!;
        final secondNode = x.brush.find('grip_second');
        expect(secondNode != null, staff);
        // The body's measures (the gear envelope's: gear_envelope_test).
        final spec = x.spec;
        final size = spec.height / juno.height;
        final legR = [for (final r in spec.leg) r.rx].reduce(math.max) * 0.9;
        final armR = foreArmRadius(spec);
        final headH = spec.head.height;
        final mesh = x.brush.find('mesh_weapon')?.mesh ?? _firstMesh(x.brush);
        for (final id in ids) {
          final who = '$baseName, $brushName, $id';
          expect(x.model.animations.containsKey(id), isTrue, reason: who);
          final extras = x.clipExtras[id]!;
          final paint = (extras['paint']! as Map).cast<String, Object?>();
          final use = brushPaint[id]!;
          expect(extras['scene'], 'battle');
          expect(extras['group'], 'paint');
          expect(extras['loop'], isFalse);
          expect(paint['tool'], 'paint_tip');
          expect(paint['hands'], staff ? 2 : 1);
          expect((extras['hands']! as Map)['L'], staff ? 'fist' : 'open');
          if (paint['fits'] != true) {
            wrong.add('$who: does not fit: ${paint['why']}');
          }
          final marks = (paint['marks']! as List).cast<Map>();
          expect(marks.length, use.marks.length);
          // The cues: each mark's start, a stroke's end, the blow.
          final events = (extras['events']! as List).cast<Map>();
          for (final (i, m) in use.marks.indexed) {
            expect(
              events.any(
                (e) =>
                    e['event'] == 'paint' &&
                    e['mark'] == i &&
                    e['t'] == m.from &&
                    e['kind'] == m.kind,
              ),
              isTrue,
              reason: who,
            );
            if (m.kind == 'stroke') {
              expect(
                events.any(
                  (e) =>
                      e['event'] == 'paintEnd' &&
                      e['mark'] == i &&
                      e['t'] == m.to,
                ),
                isTrue,
              );
            }
          }
          expect(events.any((e) => e['event'] == 'hit'), use.hit != null);
          for (final e in events) {
            expect(
              (e['t'] as num) >= 0 && (e['t'] as num) <= use.marks.last.to + 1,
              isTrue,
            );
          }

          Vector3 tipAt(double t) =>
              x.pose(id, t)[tipNode.name]!.getTranslation();
          var worstTip = 0.0;
          void near(Vector3 got, Object? want, String what) {
            final d = (got - _v3(want)).length;
            worstTip = math.max(worstTip, d);
            if (d > 0.003) {
              wrong.add(
                '$who: paint_tip ${(d * 100).toStringAsFixed(1)} cm '
                'from the mark\'s $what',
              );
            }
          }

          double? wall;
          void onWall(Vector3 p, String what) {
            wall ??= p.z;
            if ((p.z - wall!).abs() > 0.005) {
              wrong.add(
                '$who: $what ${((p.z - wall!) * 100).toStringAsFixed(1)} cm '
                'off the wall',
              );
            }
          }

          for (final (i, m) in marks.indexed) {
            final u = use.marks[i];
            expect(m['kind'], u.kind);
            expect(m['surface'], u.surface);
            if (u.kind == 'stroke') {
              final a = tipAt(u.from), b = tipAt(u.to);
              near(a, m['start'], 'start');
              near(b, m['end'], 'end');
              expect((m['length'] as num) > 0.12 * size, isTrue, reason: who);
              expect((m['width'] as num) > 0, isTrue);
              final path = (m['path']! as List).cast<List>();
              expect(path.length, greaterThan(4));
              final along = (b - a).normalized();
              for (final p in path) {
                final t = (p[0] as num).toDouble();
                final at = tipAt(t);
                near(at, p.sublist(1), 'path at $t');
                if (u.surface == 'wall') {
                  onWall(at, 'the stroke at $t');
                  final d = at - a;
                  final off = (d - along * d.dot(along)).length;
                  if (off > 0.006) {
                    wrong.add(
                      '$who: the stroke bends '
                      '${(off * 100).toStringAsFixed(1)} cm at $t',
                    );
                  }
                }
              }
              if (u.surface == 'wall') {
                expect(_v3(m['normal']), Vector3(0, 0, -1));
                // (the head laid across the way it goes: a flat head's
                // full width, for a brush held in one hand)
                if (!staff) {
                  expect(
                    (m['width'] as num) > 0.9 * x.info.headWidth * k,
                    isTrue,
                    reason: '$who: stroke width ${m['width']}',
                  );
                }
              }
            } else {
              final at = tipAt(u.from);
              near(at, m['point'], 'point');
              if (u.surface == 'wall') onWall(at, 'the dab at ${u.from}');
              if (u.surface == 'ground' && at.y.abs() > 0.03) {
                wrong.add(
                  '$who: the tip is ${(at.y * 100).toStringAsFixed(1)} cm '
                  'off the ground',
                );
              }
              if (u.kind == 'splatter') {
                final v = _v3(m['tipVelocity']);
                // (a smaller figure's is as much slower)
                expect(
                  v.length > 1.2 * size,
                  isTrue,
                  reason: '$who: tip speed $v',
                );
              }
            }
          }

          // The arms on a staff: no joint jumps from one frame to the next.
          if (staff && !_npcOnly(baseName)) {
            final last = (x.model.animations[id]!.duration * 30).floor() - 1;
            final poses = [
              for (var f = 0; f <= last; f++)
                {
                  for (final s in ['L', 'R'])
                    for (final j in [
                      'chest',
                      'upperArm$s',
                      'lowerArm$s',
                      'hand$s',
                    ])
                      j: x.pose(id, f / 30)[j]!.clone(),
                },
            ];
            for (final s in ['L', 'R']) {
              for (final (from, j) in [
                ('chest', 'upperArm$s'),
                ('upperArm$s', 'lowerArm$s'),
              ]) {
                final q = [
                  for (final w in poses)
                    Quaternion.fromRotation(
                      (Matrix4.inverted(w[from]!) * w[j]! as Matrix4)
                          .getRotation(),
                    )..normalize(),
                ];
                for (var f = 1; f + 1 < q.length; f++) {
                  final a = _between(q[f - 1], q[f]);
                  final b = _between(q[f], q[f + 1]);
                  final before = f > 1 ? _between(q[f - 2], q[f - 1]) : 0.0;
                  final spike =
                      math.min(a, b) > 25 &&
                      _between(q[f - 1], q[f + 1]) < math.min(a, b) * 0.6;
                  final snap = a > 45 && math.max(before, b) < a * 0.25;
                  if (!spike && !snap) continue;
                  final opens = (_elbow(poses[f], s) - _elbow(poses[f - 1], s))
                      .abs();
                  final what =
                      '$who: $j turns ${a.round()} degrees in one frame at '
                      '${(f / 30).toStringAsFixed(2)} s (the elbow opens '
                      '${opens.round()})';
                  if (j.startsWith('lowerArm') && opens > a * 0.8) {
                    lines.add(what);
                  } else {
                    wrong.add(what);
                  }
                }
              }
            }
          }

          // The body, all through: the second hand, the brush clear of it.
          final clip = x.model.animations[id]!;
          final d = clip.duration;
          var worstSecond = 0.0, worstIn = 0.0;
          var worstWhat = '';
          // (How deep the brush already is in the stance the move starts
          // from and ends in: the stance's own, not the move's.)
          var stanceIn = 0.0;
          final n = (d * 30).round();
          for (var f = 0; f <= n; f++) {
            final t = math.min(d * f / n, d - 1e-4);
            final w = x.pose(id, t);
            Vector3 at(String j) => w[j]!.getTranslation();
            if (staff && t > 0.4 && t < d - 0.5) {
              final gap =
                  (w[secondNode!.name]!.getTranslation() - at('grip_L')).length;
              worstSecond = math.max(worstSecond, gap);
            }
            final head = w['head']!;
            final up = head.getRotation().transformed(Vector3(0, 1, 0));
            final headC = head.getTranslation() + up * (headH * 0.45);
            final torsoA = at('spine'), torsoB = at('neck');
            final chest = w['chest']!.getRotation();
            final side = chest.transformed(Vector3(1, 0, 0));
            final front = chest.transformed(Vector3(0, 0, 1));
            double inTorso(Vector3 p) {
              final ab = torsoB - torsoA;
              final u = (p - torsoA).dot(ab) / ab.length2;
              if (u < 0 || u > 1) return -1;
              final q = p - (torsoA + ab * u);
              final ex = q.dot(side) / (0.12 * size),
                  ez = q.dot(front) / (0.085 * size);
              return (1 - math.sqrt(ex * ex + ez * ez)) * 0.085 * size;
            }

            final world = w[x.brush.name]! * _meshLocal(x.brush, mesh);
            final grip = at('grip_R');
            void note(String what, double depth) {
              if (depth > worstIn) {
                worstIn = depth;
                worstWhat = '$what at ${t.toStringAsFixed(2)} s';
              }
            }

            final before = worstIn;
            final beforeWhat = worstWhat;
            for (var v = 0; v < mesh.vertexCount; v++) {
              final p = world.transformed3(
                Vector3(
                  mesh.positions[v * 3],
                  mesh.positions[v * 3 + 1],
                  mesh.positions[v * 3 + 2],
                ),
              );
              if ((p - grip).length < 0.16 * size) continue;
              note('the head', headH * 0.40 - (p - headC).length);
              note('the torso', inTorso(p));
              for (final s in ['L', 'R']) {
                note(
                  'the thigh',
                  _inBone(p, at('upperLeg$s'), at('lowerLeg$s'), legR),
                );
                note(
                  'the shin',
                  _inBone(p, at('lowerLeg$s'), at('foot$s'), legR * 0.8),
                );
              }
              if (!staff) {
                note(
                  'the left arm',
                  _inBone(p, at('upperArmL'), at('lowerArmL'), armR * 1.1),
                );
                note(
                  'the left fore arm',
                  _inBone(p, at('lowerArmL'), at('handL'), armR),
                );
              }
            }
            if (f == 0) {
              stanceIn = worstIn;
              if (stanceIn > _slack) {
                stances.add(
                  '$baseName, $brushName: the stance has the brush '
                  '${(stanceIn * 100).toStringAsFixed(1)} cm into $worstWhat',
                );
              }
              worstIn = before;
              worstWhat = beforeWhat;
            }
          }
          if (staff && worstSecond > 0.05 * size) {
            wrong.add(
              '$who: grip_second ${(worstSecond * 100).toStringAsFixed(1)} cm '
              'from the left fist',
            );
          }
          if (worstIn > math.max(stanceIn, 0) + _slack) {
            wrong.add(
              '$who: the brush ${(worstIn * 100).toStringAsFixed(1)} cm into '
              '$worstWhat',
            );
          }
          lines.add(
            '$who: fits ${paint['fits']}${paint['why'] ?? ''}, tip '
            '${(worstTip * 1000).toStringAsFixed(1)} mm, second '
            '${(worstSecond * 100).toStringAsFixed(1)} cm, in '
            '${(worstIn * 100).toStringAsFixed(1)} cm ($worstWhat)',
          );
        }
      }
      if (_show) {
        // ignore: avoid_print
        print(lines.join('\n'));
      }
      if (stances.isNotEmpty) {
        // ignore: avoid_print
        print(stances.join('\n'));
      }
      expect(wrong, isEmpty, reason: wrong.join('\n'));
    }, timeout: const Timeout(Duration(minutes: 20)));
  }
}

Mesh _firstMesh(Node n) {
  Mesh? found;
  n.visit(Matrix4.identity(), (c, _) => found ??= c.mesh);
  return found!;
}

/// The place of [mesh]'s node under [brush], in [brush]'s own frame.
Matrix4 _meshLocal(Node brush, Mesh mesh) {
  var out = Matrix4.identity();
  for (final c in brush.children) {
    c.visit(Matrix4.identity(), (n, w) {
      if (identical(n.mesh, mesh)) out = w.clone();
    });
  }
  return out;
}
