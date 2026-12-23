// The driver moves read back from the exported files alone (every body's
// car .glb and a character .glb with its car seats, both loaded with
// engine3d, sat with seatGlbCharacter, each move's clip played key by
// key), for the three base bodies small, middle and tall:
// - every body has every move listed in the file's `driverMoves`, its
//   clip in the file where the hands reach the wheel;
// - each move's marker (green, yellow, red) is the worst of its
//   conflicts, never better than the seat's own marker in the same file
//   (`fitMarkers.racing`), whose conflicts it carries; every conflict is
//   explained;
// - on the skinned mesh, no move takes the head and hair further into
//   the roof lining, the side glass or the back glass, or the arms into
//   the doors or the roof (the throwing arm out only through the
//   driver's door window, over its sill), than the seat pose itself
//   plus what its conflicts say: a green move not at all;
// - the hands that stay on the wheel are on its rim at every key (or as
//   far off as a conflict says), and both are back on it at the end;
// - the throw's hand is out of the window at its release (or a
//   throwShort says it is not), the celebrating fist up over the
//   shoulder (or a fistLow says the roof keeps it down).
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(Uint8List.sublistView(glb, 20, 20 + len)))
      as Map<String, Object?>;
}

/// The car model's [v] (car space, the model's) in its file's axes.
Vector3 _file(Vector3 v) => Vector3(-v.z, v.y, v.x);

/// The file's [v] back in car space.
Vector3 _car(Vector3 v) => Vector3(v.z, v.y, -v.x);

/// The skinned corners of [character] (in the car file's space) moving
/// at least half with a joint [take] passes, by node.
List<Vector3> _corners(Node character, bool Function(String joint) take) {
  final out = <Vector3>[];
  character.visit(Matrix4.identity(), (n, world) {
    final mesh = n.mesh, skin = n.skin;
    if (mesh == null || skin == null || !n.visible) return;
    final p = mesh.positions;
    for (var i = 0; i < mesh.vertexCount; i++) {
      var w = 0.0;
      for (var k = 0; k < 4; k++) {
        if (take(skin.joints[skin.jointIndices[i * 4 + k]].name)) {
          w += skin.weights[i * 4 + k];
        }
      }
      if (w < 0.5) continue;
      out.add(
        world.transformed3(Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2])),
      );
    }
  });
  return out;
}

/// How far a pose is into the car: head over the roof, at the side, at
/// the back; arms through the doors, the roof.
typedef _Into = (double, double, double, double, double);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('driver moves fit in every body, from the files', () async {
    final cars = <(CarModel, Uint8List, GltfModel)>[];
    for (final m in plainCars) {
      final glb = exportCarGlb(m);
      cars.add((m, glb, await loadGltfModel(glb, name: m.body.id)));
    }
    final problems = <String>[];
    var made = 0, keys = 0;
    final levels = <String, int>{};
    final worksByMove = <String, int>{};
    void check(bool ok, String what) {
      if (!ok) problems.add(what);
    }

    for (final (n, d) in [
      ('Juno', junoDesign),
      ('Kei', keiDesign),
      ('Bo', boDesign),
    ]) {
      for (final k in [Proportions.min, 1.0, Proportions.max]) {
        final who = '$n x$k';
        final spec = d
            .copyWith(
              proportions: Proportions(height: k, legs: k),
            )
            .toSpec();
        final model = FacetModel.build(spec, FacetLook.ps1);
        final parts = seatedGlbParts(model);
        final glb = exportFacetGlb(
          model,
          clips: parts.clips,
          extras: parts.extras,
          hairVariants: parts.hairVariants,
          faces: false,
        );
        final json = _json(glb);
        final extras = json['extras']! as Map;
        final moves = (extras['driverMoves']! as List)
            .cast<Map<String, Object?>>();
        final seatMarkers =
            (((extras['fitMarkers']! as Map)['racing']! as Map)['seats']!
                    as List)
                .cast<Map>();
        final anims = {
          for (final a in json['animations']! as List)
            (a as Map)['name'] as String: a,
        };
        final character = await loadGltfModel(glb, name: who);
        for (final (m, carGlb, car) in cars) {
          final c = m.mounts.cabin;
          final w = m.interior.wheel;
          final (centre0, axis0, rimR) = steeringRim(w, c);
          final centre = _file(centre0 + Vector3(0, m.lift, 0));
          final axis = _file(axis0);
          final seat = m.seats.firstWhere((s) => s.driver);
          final mine = moves.where((e) => e['body'] == m.body.id).toList();
          expect(
            [for (final e in mine) e['move']],
            [for (final v in DriverMove.values) v.id],
            reason: '$who ${m.body.id}',
          );
          final entry = seatGlbCharacter(
            carGlb: carGlb,
            car: car.node,
            characterGlb: glb,
            character: character,
            seat: seat.id,
          )!;
          final b = m.body;
          final s0 = b.length / 2 - seat.hip.x;
          final door =
              b.doors.where((x) => x.fromS <= s0 && s0 <= x.toS).firstOrNull ??
              b.doors.first;
          final winFront = b.x(door.fromS) - 0.06;
          final winRear = b.x(door.toS) + 0.06;
          double sill(double x) => b.lowerTop(b.length / 2 - x) + m.lift;
          final doorSide = seat.hip.z >= 0 ? 1.0 : -1.0;

          double toRim(Vector3 q) {
            final dd = q - centre;
            final off = dd.dot(axis);
            final ring = (dd - axis * off).length;
            return math.sqrt(math.pow(ring - rimR, 2) + off * off) - w.rim / 2;
          }

          _Into into({required bool throwing}) {
            updateSkins(character.node);
            var roof = -1.0, side = -1.0, back = -1.0;
            for (final f in _corners(character.node, (j) => j == 'head')) {
              final q = _car(f);
              roof = math.max(roof, q.y - (c.headroomAt(q.x) + m.lift));
              side = math.max(
                side,
                q.z.abs() - driverSideWall(m, q.x, q.y, sill),
              );
              back = math.max(back, backAt(c, q.y - m.lift) - q.x);
            }
            var doors = -1.0, armRoof = -1.0;
            for (final f in _corners(
              character.node,
              (j) => j.contains('Arm') || j.startsWith('hand'),
            )) {
              final q = _car(f);
              final roofY = c.headroomAt(q.x) + m.lift;
              armRoof = math.max(armRoof, q.y - roofY);
              final out = q.z.abs() - driverSideWall(m, q.x, q.y, sill);
              if (out <= 0) continue;
              if (throwing &&
                  q.z * doorSide > 0 &&
                  q.y > sill(q.x) &&
                  q.y < roofY - 0.01 &&
                  q.x < winFront &&
                  q.x > winRear) {
                continue;
              }
              doors = math.max(doors, out);
            }
            return (roof, side, back, doors, armRoof);
          }

          final rest = into(throwing: true);
          final seatMarker = seatMarkers.firstWhere(
            (x) => x['body'] == m.body.id && x['seat'] == seat.id,
          );
          final seatLevel = FitMarker.values.byName(
            seatMarker['marker']! as String,
          );
          for (final e in mine) {
            final why = '$who ${m.body.id} ${e['move']}';
            final clip = e['clip']! as String;
            final marker = FitMarker.values.byName(e['marker']! as String);
            final conflicts = (e['conflicts'] as List? ?? const []).cast<Map>();
            // (One answer: the move carries the seat's own conflicts, is
            // never better than the seat, and is the worst of them all.)
            expect(marker.index, greaterThanOrEqualTo(seatLevel.index));
            expect(
              [
                for (final c in conflicts)
                  if (c['during'] == 'seat') c['code'],
              ],
              [
                for (final c in (seatMarker['conflicts'] as List? ?? const []))
                  (c as Map)['code'],
              ],
              reason: why,
            );
            expect(
              conflicts.fold(FitMarker.green, (l, c) {
                final v = FitMarker.values.byName(c['level']! as String);
                return v.index > l.index ? v : l;
              }),
              marker,
              reason: why,
            );
            for (final c in conflicts) {
              expect(
                racingConflicts.containsKey(c['code']) ||
                    driverMoveConflicts.containsKey(c['code']),
                isTrue,
                reason: '$why ${c['code']}',
              );
              expect((c['says'] as String?)?.isNotEmpty, isTrue, reason: why);
            }
            // (What the move's own conflicts allow, metres, by code.)
            double allows(String code) => conflicts
                .where((c) => c['during'] == 'move' && c['code'] == code)
                .fold(0.0, (v, c) => math.max(v, (c['mm']! as int) / 1000));
            if (entry['grips'] != true) {
              expect(anims, isNot(contains(clip)), reason: why);
              expect(marker, FitMarker.red, reason: why);
              continue;
            }
            made++;
            levels[marker.name] = (levels[marker.name] ?? 0) + 1;
            if (marker != FitMarker.red) {
              worksByMove[e['move']! as String] =
                  (worksByMove[e['move']] ?? 0) + 1;
            }
            final a = anims[clip];
            expect(a, isNotNull, reason: why);
            final ex = (a!['extras']! as Map);
            expect(ex['group'], 'carDrive', reason: why);
            expect(ex['seatClip'], entry['clip'], reason: why);
            expect(ex['marker'], marker.name, reason: why);
            final moveRed = conflicts.any(
              (c) => c['during'] == 'move' && c['level'] == 'red',
            );
            final anim = character.animations[clip]!;
            final move = DriverMove.values.firstWhere((v) => v.id == e['move']);
            expect(anim.duration, closeTo(move.duration, 1e-3), reason: why);
            final turns = (e['wheelTurn']! as Map)['angles']! as List;
            final n = turns.length;
            expect(n, (move.duration * driverMoveFps).round() + 1);
            for (var i = 0; i < n; i++) {
              final t = i / driverMoveFps;
              anim.apply(math.min(t, anim.duration));
              keys++;
              final throwing = move == DriverMove.throwOut;
              final now = into(throwing: throwing);
              final hands = {
                for (final h in ['handL', 'handR'])
                  h: _corners(
                    character.node,
                    (j) => j == h,
                  ).fold(double.infinity, (v, q) => math.min(v, toRim(q))),
              };
              // (The hands that keep the wheel: both, but for the one
              // that leaves it.)
              final leaves = switch (move) {
                DriverMove.lookBackLeft => 'handL',
                DriverMove.lookBackRight => 'handR',
                DriverMove.throwOut => doorSide > 0 ? 'handR' : 'handL',
                DriverMove.celebrate => doorSide > 0 ? 'handL' : 'handR',
                _ => null,
              };
              for (final h in hands.entries) {
                if (h.key == leaves && i != 0 && i != n - 1) continue;
                check(
                  h.value < 0.035 + allows('moveHandOffWheel'),
                  '$why t${t.toStringAsFixed(2)}: ${h.key} '
                  '${(h.value * 1000).round()} mm off the rim',
                );
              }
              // (The file's mesh against the model's corners.)
              const slack = 0.006;
              final names = ['roof', 'side', 'back', 'door', 'arm roof'];
              final codes = [
                'moveHeadInRoof',
                'moveHeadInSide',
                'moveHeadInBack',
                'moveArmInDoor',
                'moveArmInRoof',
              ];
              final was = [rest.$1, rest.$2, rest.$3, rest.$4, rest.$5];
              final got = [now.$1, now.$2, now.$3, now.$4, now.$5];
              for (var q = 0; q < 5; q++) {
                check(
                  got[q] <= math.max(was[q], 0) + allows(codes[q]) + slack,
                  '$why t${t.toStringAsFixed(2)}: ${names[q]} '
                  '${(got[q] * 1000).round()} mm (seated '
                  '${(was[q] * 1000).round()} mm)',
                );
              }
              if (throwing &&
                  allows('throwShort') == 0 &&
                  (t - 0.6).abs() < 1e-6) {
                // (Out of the window at the release.)
                final hand = doorSide > 0 ? 'handR' : 'handL';
                final out = _corners(
                  character.node,
                  (j) => j == hand,
                ).fold(-1.0, (v, f) => math.max(v, _car(f).z * doorSide));
                check(
                  out > c.doorHalfWidth,
                  '$why: the hand not out of the window at the release',
                );
              }
              if (move == DriverMove.celebrate &&
                  !moveRed &&
                  allows('fistLow') == 0 &&
                  i == 9) {
                // (The fist up over the shoulder.)
                final hand = doorSide > 0 ? 'handL' : 'handR';
                final top = _corners(
                  character.node,
                  (j) => j == hand,
                ).fold(-1.0, (v, f) => math.max(v, f.y));
                final shoulder = _corners(
                  character.node,
                  (j) => j == (hand == 'handL' ? 'upperArmL' : 'upperArmR'),
                ).fold(-1.0, (v, f) => math.max(v, f.y));
                check(top > shoulder, '$why: the fist not up');
              }
            }
          }
          car.node.children.remove(character.node);
        }
      }
    }
    // ignore: avoid_print
    print(
      '$made moves made, $levels, $keys keys\n'
      'green or yellow by move: $worksByMove\n'
      'PROBLEMS\n${problems.join('\n')}',
    );
    expect(problems, isEmpty, reason: problems.take(40).join('\n'));
    // (Red moves are mostly seats that are red themselves: the smallest
    // child, the tallest grown-up; every move works for most drivers.)
    final works = made - (levels['red'] ?? 0);
    expect(works, greaterThan((levels['red'] ?? 0) * 2));
    for (final v in DriverMove.values) {
      expect(worksByMove[v.id] ?? 0, greaterThan(40), reason: v.id);
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
