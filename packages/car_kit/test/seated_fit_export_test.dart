// The seat check and the seated pose agree, read back from the exported
// files alone (every body's car .glb and a character .glb with its car
// seats, both loaded with engine3d and sat with seatGlbCharacter), for
// the three base bodies small, middle and tall, with tall hair, short
// hair and a hat:
// - a driver who is taken has the hands closed round the wheel's rim,
//   and nothing of the legs (their skinned surface) in the steering
//   wheel, its column or the dash;
// - a driver whose hands do not reach the wheel is turned down for it,
//   and the file's pose rests the hands, open, off the wheel;
// - a driver turned down for the knees has the seat as far back as it
//   goes;
// - a passenger who is taken has nothing of the legs in the dash.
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

/// The car model's [v] (car space, as built) in its file's axes, on its
/// wheels: nose +Z.
Vector3 _file(CarModel m, Vector3 v) => Vector3(-v.z, v.y + m.lift, v.x);

/// How far a point is outside a box seen in two directions ([a] across,
/// [b] along; 0 or less: inside that way); below 0: inside the box.
double _box(double a, double b) => a <= 0 && b <= 0
    ? math.max(a, b)
    : math.sqrt(math.pow(math.max(a, 0), 2) + math.pow(math.max(b, 0), 2));

/// The skinned surface of what [character]'s legs move (thighs, knees,
/// shins and what is worn on them), sampled over each triangle, in the
/// car file's space.
List<Vector3> _legSurface(Node character) {
  final out = <Vector3>[];
  character.visit(Matrix4.identity(), (n, world) {
    final mesh = n.mesh, skin = n.skin;
    if (mesh == null || skin == null || !n.visible) return;
    final p = mesh.positions, idx = mesh.indices;
    bool leg(int i) {
      var w = 0.0;
      for (var k = 0; k < 4; k++) {
        final j = skin.joints[skin.jointIndices[i * 4 + k]].name;
        if (j.startsWith('upperLeg') || j.startsWith('lowerLeg')) {
          w += skin.weights[i * 4 + k];
        }
      }
      return w >= 0.5;
    }

    Vector3 at(int i) =>
        world.transformed3(Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]));
    for (var t = 0; t + 2 < idx.length; t += 3) {
      final a = idx[t], b = idx[t + 1], c = idx[t + 2];
      if (!leg(a) && !leg(b) && !leg(c)) continue;
      final va = at(a), vb = at(b), vc = at(c);
      const s = 5;
      for (var i = 0; i <= s; i++) {
        for (var j = 0; i + j <= s; j++) {
          out.add(va * ((s - i - j) / s) + vb * (i / s) + vc * (j / s));
        }
      }
    }
  });
  return out;
}

/// The corners of [character]'s hands (the fists or open hands shown).
List<Vector3> _hands(Node character) {
  final out = <Vector3>[];
  character.visit(Matrix4.identity(), (n, world) {
    final mesh = n.mesh, skin = n.skin;
    if (mesh == null || skin == null || !n.visible) return;
    final p = mesh.positions;
    for (var i = 0; i < mesh.vertexCount; i++) {
      var w = 0.0;
      for (var k = 0; k < 4; k++) {
        final j = skin.joints[skin.jointIndices[i * 4 + k]].name;
        if (j == 'handL' || j == 'handR') w += skin.weights[i * 4 + k];
      }
      if (w < 0.5) continue;
      out.add(
        world.transformed3(Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2])),
      );
    }
  });
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the seat check and the seated pose agree, from the files', () async {
    final cars = <(CarModel, Uint8List, GltfModel)>[];
    for (final m in plainCars) {
      final glb = exportCarGlb(m);
      cars.add((m, glb, await loadGltfModel(glb, name: m.body.id)));
    }
    var drivers = 0, turned = 0, passengers = 0;
    final verdicts = <String>[], problems = <String>[];
    void check(bool ok, String what) {
      if (!ok) problems.add(what);
    }

    for (final (n, d) in [
      ('Juno', junoDesign),
      ('Kei', keiDesign),
      ('Bo', boDesign),
    ]) {
      for (final k in [Proportions.min, 1.0, Proportions.max]) {
        for (final (hair, hat) in [
          ('afro', null),
          ('buzzCut', null),
          ('mohawk', 'hat_top'),
        ]) {
          final who = '$n x$k $hair${hat == null ? '' : ' $hat'}';
          final spec = d
              .copyWith(
                hair: hair,
                proportions: Proportions(height: k, legs: k),
                accessories: {...d.accessories, PartSlot.head: ?hat},
              )
              .toSpec();
          final model = FacetModel.holding(
            spec,
            FacetLook.ps1,
            left: true,
            right: true,
          );
          final parts = seatedGlbParts(model, driverMoves: false);
          final glb = exportFacetGlb(
            model,
            clips: parts.clips,
            extras: parts.extras,
            hairVariants: parts.hairVariants,
            faces: false,
          );
          final character = await loadGltfModel(glb, name: who);
          for (final (m, carGlb, car) in cars) {
            final c = m.mounts.cabin, w = m.interior.wheel;
            final (centre0, axis0, rimR) = steeringRim(w, c);
            final centre = _file(m, centre0);
            final axis = Vector3(-axis0.z, axis0.y, axis0.x);
            final hub = _file(m, c.columnTo);
            final colFrom = _file(m, c.columnFrom);
            final seats = (_json(carGlb)['extras']! as Map)['seats']! as List;
            for (final seat in m.seats) {
              expect(seats, contains('seat_${seat.id}'));
              final e = seatGlbCharacter(
                carGlb: carGlb,
                car: car.node,
                characterGlb: glb,
                character: character,
                seat: seat.id,
              )!;
              updateSkins(car.node);
              final why = '${m.body.id} ${seat.id}, $who';
              final fits = e['fits'] == true;
              final reason = e['why'] as String?;
              expect(fits, reason == null, reason: why);
              final legs = _legSurface(character.node);
              expect(legs, isNotEmpty, reason: why);
              // Into the dash (a block from its face forward, between
              // its top and its lower edge): file z is car x.
              var dash = double.infinity;
              var dashAt = Vector3.zero();
              for (final q in legs) {
                final y = q.y - m.lift;
                final g = _box(
                  c.dashX - q.z,
                  math.max(c.dashLowY - y, y - c.dashTopY),
                );
                if (g < dash) {
                  dash = g;
                  dashAt = Vector3(q.z, y, -q.x);
                }
              }
              if (seat.driver) {
                drivers++;
                if (!fits) turned++;
                // The legs and the wheel (a disc the rim's size, as deep
                // as the wheel), its column (a bar 4.5 cm across).
                var wheel = double.infinity, column = double.infinity;
                final col = hub - colFrom;
                for (final q in legs) {
                  final dd = q - centre;
                  final off = dd.dot(axis);
                  final ring = (dd - axis * off).length;
                  wheel = math.min(
                    wheel,
                    _box(
                      ring - w.radius,
                      math.max(off - w.rim * 0.4, -w.dish - 0.03 - off),
                    ),
                  );
                  final t = ((q - colFrom).dot(col) / col.length2).clamp(
                    0.0,
                    1.0,
                  );
                  column = math.min(
                    column,
                    (colFrom + col * t - q).length - 0.0225,
                  );
                }
                // The hands and the rim.
                var hand = double.infinity;
                for (final q in _hands(character.node)) {
                  final dd = q - centre;
                  final off = dd.dot(axis);
                  final ring = (dd - axis * off).length;
                  hand = math.min(
                    hand,
                    math.sqrt(math.pow(ring - rimR, 2) + off * off) - w.rim / 2,
                  );
                }
                final grips = e['grips'] == true;
                final mm = (hand * 1000).round();
                if (grips) {
                  // Closed round the rim.
                  check(hand < 0.035, '$why: hands $mm mm off the rim');
                } else {
                  check(
                    reason?.contains('hands') ?? false,
                    '$why: not holding, but "$reason"',
                  );
                  check(hand > 0.01, '$why: open hands $mm mm off the rim');
                }
                if (reason != null && reason.contains('hands')) {
                  check(!grips, '$why: holding, but "$reason"');
                }
                final clear = wheel > 0 && column > 0 && dash > 0;
                if (fits) {
                  expect(
                    wheel,
                    greaterThan(0),
                    reason:
                        '$why: legs ${(wheel * 1000).round()} mm into '
                        'the wheel',
                  );
                  expect(column, greaterThan(0), reason: '$why: column');
                  expect(dash, greaterThan(0), reason: '$why: dash');
                }
                if (reason != null && reason.contains('knees') && !clear) {
                  // (Only once the seat is right back.)
                  final back = m.interior.cage == RollCage.none
                      ? slideBack
                      : slideBackCage;
                  check(
                    ((e['slide']! as num).toDouble() + back).abs() < 1e-3,
                    '$why: knees, but the seat not right back',
                  );
                }
              } else if (fits) {
                passengers++;
                if (seat.row == 0) {
                  check(
                    dash > 0,
                    '$why: legs ${(-dash * 1000).round()} mm into the dash '
                    '(at $dashAt)',
                  );
                }
              }
              car.node.children.remove(character.node);
            }
          }
        }
      }
    }
    // ignore: avoid_print
    print(
      '$drivers drivers, $turned turned down; $passengers passengers '
      'taken\n${verdicts.join('\n')}\nPROBLEMS\n${problems.join('\n')}',
    );
    expect(problems, isEmpty, reason: problems.join('\n'));
    expect(drivers - turned, greaterThan(turned));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
