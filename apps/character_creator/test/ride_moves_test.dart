// The riding moves (moves_ride.dart) on every base (the three frames at
// three sizes and both extreme sliders), for every stance class of
// ride_kit's decks: played through at 30 frames a second, no joint goes
// NaN, each sole on the deck is where the move puts it (within 3 mm) and
// flat on it (no corner of the shoe in the deck), the hips stay over the
// board, the hands stay off the body, the loops join up; standing, the
// soles are inside every one of the class's decks' foot zones (on the
// bolts when the figure's own stance is wider than the deck's); listed
// in a game export with the numbers a game lines the ride up by.
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_remix.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_kit/ride_kit.dart';

import 'equip_fit_common.dart' show equipBases;
import 'ride_common.dart';

Map<String, Matrix4> _worlds(Node root) {
  final out = <String, Matrix4>{};
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, w) {
      if (n.name.isNotEmpty) out[n.name] = w.clone();
    });
  }
  return out;
}

Quaternion _turn(Matrix4 m) {
  final r = m.getRotation();
  for (var c = 0; c < 3; c++) {
    final col = Vector3(r.entry(0, c), r.entry(1, c), r.entry(2, c))
      ..normalize();
    r.setColumn(c, col);
  }
  return Quaternion.fromRotation(r)..normalize();
}

/// [p] (the clip's axes) on the deck's own axes: the deck's lift and tip
/// undone.
Vector3 _onDeck(Vector3 p, double lift, double pitch, RideStance c) {
  final a = -pitch * math.pi / 180;
  final q = p - Vector3(0, lift, 0);
  final px = -c.widest / 2 - c.pivotBack;
  final dx = q.x - px, dy = q.y;
  return Vector3(
    px + dx * math.cos(a) - dy * math.sin(a),
    dx * math.sin(a) + dy * math.cos(a),
    q.z,
  );
}

void main() {
  test('every stance class has its riding moves', () {
    expect(rideStances.map((c) => c.id), containsAll(['s37', 's80']));
    for (final c in rideStances) {
      for (final k in rideKinds) {
        expect(moveById(rideMoveId(k, c.id)), isNotNull, reason: '$k ${c.id}');
      }
    }
    // Every deck shape is in a class, and its own ride names it.
    for (final s in deckShapes) {
      final d = skateboardType.start;
      final m = buildRideModel(d.copyWith(parts: {...d.parts, 'shape': s.id}));
      expect(m.attach.stance, stanceOfShape(s.id).id, reason: s.id);
    }
  });

  for (final (name, design) in equipBases) {
    test('riding moves on $name', () {
      final model = FacetModel.build(design.toSpec(), FacetLook.ps1);
      final rig = facetRig(model);
      restPose(rig);
      final rest = _worlds(rig.root);
      final size = rig.hipsY / 0.865;
      // The sole's corners and toe in the foot's own axes.
      final corners = <String, List<Vector3>>{};
      for (final f in ['footL', 'footR']) {
        final m = rest[f]!;
        final a = m.getTranslation();
        final k = a.y / 0.105;
        corners[f] = [
          for (final z in [0.235, -0.075])
            for (final x in [-0.05, 0.05])
              Matrix4.inverted(m)
                  .transformed3(Vector3(a.x + x * k, 0.004 * k, a.z + z * k)),
        ];
      }
      for (final id in rideIds) {
        final m = moveById(id)!;
        final clip = buildClip(m, rig);
        final fit = rideFitOf(clip);
        expect(fit, isNotNull, reason: id);
        final c = fit!.stance;
        var worst = 0.0, worstAt = '', sink = 0.0, sinkAt = '';
        Map<String, Matrix4>? first;
        final n = (m.duration * 30).round();
        for (var k = 0; k <= n; k++) {
          final t = math.min(k / 30, m.duration - 1e-6);
          restPose(rig);
          clip.apply(t);
          final w = _worlds(rig.root);
          for (final e in w.values) {
            expect(e.storage.every((v) => v.isFinite), isTrue, reason: id);
          }
          first ??= w;
          final (lift, pitch) = fit.board(t);
          final soles = fit.soles(t);
          for (final f in ['footL', 'footR']) {
            final jw = w[f]!, q = _turn(jw);
            final at =
                jw.getTranslation() +
                q.asRotationMatrix().transform(fit.contact[f]!.clone());
            final (want, deck) = soles[f]!;
            final off = (at - want).length;
            if (off > worst) {
              worst = off;
              worstAt = '$f at ${t.toStringAsFixed(2)}';
            }
            if (!deck) {
              // (beside the board: on the ground or above it)
              expect(at.y, greaterThan(-0.004), reason: '$id $f $t');
              expect(at.z, greaterThan(0.1), reason: '$id $f $t');
              continue;
            }
            // Flat on the deck: no corner of the sole under its top.
            final top = _onDeck(want, lift, pitch, c).y;
            for (final p in corners[f]!) {
              final d =
                  top -
                  _onDeck(
                    jw.getTranslation() +
                        q.asRotationMatrix().transform(p.clone()),
                    lift,
                    pitch,
                    c,
                  ).y;
              if (d > sink) {
                sink = d;
                sinkAt = '$f at ${t.toStringAsFixed(2)}';
              }
            }
          }
          // Balance: the hips over the board, between the feet.
          final hips = w['hips']!.getTranslation();
          final l = soles['footL']!.$1, r = soles['footR']!.$1;
          expect(
            hips.x,
            inInclusiveRange(
              math.min(fit.back.x, math.min(l.x, r.x)) - 0.06,
              math.max(fit.front.x, math.max(l.x, r.x)) + 0.06,
            ),
            reason: '$name $id hips x at $t',
          );
          expect(hips.z.abs(), lessThan(0.12 * size + 0.02), reason: id);
          // The hands off the body: out from the spine's line.
          final chest = w['chest']!.getTranslation();
          final spine = w['hips']!.getTranslation();
          final axis = (chest - spine).normalized();
          for (final h in ['handL', 'handR']) {
            final p = w[h]!.getTranslation() - spine;
            final out = (p - axis * p.dot(axis)).length;
            expect(out, greaterThan(0.16 * size), reason: '$name $id $h $t');
          }
        }
        expect(
          worst,
          lessThan(0.003),
          reason: '$name $id: a sole is $worst m off ($worstAt)',
        );
        expect(
          sink,
          lessThan(0.004),
          reason: '$name $id: a sole is $sink m in the deck ($sinkAt)',
        );
        if (m.loop) {
          restPose(rig);
          clip.apply(m.duration - 1e-4);
          final end = _worlds(rig.root);
          for (final j in ['handL', 'handR', 'footL', 'footR', 'head']) {
            final d =
                (end[j]!.getTranslation() - first![j]!.getTranslation()).length;
            expect(d, lessThan(0.02 * size), reason: '$id $j loop $d');
          }
        }
      }
    });
  }

  test('standing: the soles are in every deck\'s foot zones, on the bolts '
      'when the stance is wide enough', () {
    for (final (name, design) in equipBases) {
      final model = FacetModel.build(design.toSpec(), FacetLook.ps1);
      final rig = facetRig(model);
      for (final c in rideStances) {
        final clip = buildClip(moveById(rideMoveId('rideStand', c.id))!, rig);
        final fit = rideFitOf(clip)!;
        for (final shape in c.shapes) {
          final a = buildRideModel(rideDeckFor(c, shape)).attach;
          final (pos, _) = rideUnderFeet(a, fit.front, fit.back);
          // The soles on the ride's own axes.
          final front = fit.front - pos, back = fit.back - pos;
          final why = '$name ${c.id} $shape';
          expect(front.y, closeTo(a.frontFoot.y, 1e-6), reason: why);
          expect(front.x, lessThanOrEqualTo(a.frontFoot.x + 1e-4), reason: why);
          expect(
            front.x,
            greaterThanOrEqualTo(a.frontInner.x - 1e-4),
            reason: why,
          );
          expect(back.x, greaterThanOrEqualTo(a.backFoot.x - 1e-4));
          expect(back.x, lessThanOrEqualTo(a.backInner.x + 1e-4), reason: why);
          if (fit.width >= c.widest - 1e-6) {
            expect(
              (front.x - a.frontFoot.x).abs(),
              lessThan(stanceClassSpread / 2 + 1e-3),
              reason: '$why: on the bolts',
            );
          }
        }
      }
    }
  });

  test('a game export lists the riding moves with their ride numbers', () {
    final model = FacetModel.build(equipBases.first.$2.toSpec(), FacetLook.ps1);
    final rig = facetRig(model);
    for (final id in rideIds) {
      expect(gameClips[id]?.scene, 'field', reason: id);
      expect(gameClips[id]?.group, 'ride', reason: id);
    }
    final stand = bakeGlbClip('rideStand', rig, use: gameClips['rideStand']);
    final feet = stand.extras['rideFeet'] as Map;
    expect(feet['front'], hasLength(3));
    expect(stand.extras['rideStance'], 's37');
    expect(stand.extras['rideTurnDegrees'], 90);
    final push = bakeGlbClip(
      'ridePush_s80',
      rig,
      use: gameClips['ridePush_s80'],
    );
    expect(push.extras['rideStance'], 's80');
    expect(push.extras['rideSpeed'] as double, greaterThan(0.5));
    // A snowboard's: bound in, its ollie tipping about the tail.
    final c = snowStanceOf('mid');
    final bound = bakeGlbClip(
      rideMoveId('rideOllie', c.id),
      rig,
      use: gameClips[rideMoveId('rideOllie', c.id)],
    );
    expect(bound.extras['rideBound'], isTrue);
    expect(bound.extras['rideDeckY'], c.deckY);
    final bb = bound.extras['rideBoard'] as Map;
    expect(bb['pivot'], 'tail');
    expect(bb['pivotBack'], closeTo(c.pivotBack, 1e-4));
    expect(stand.extras.containsKey('rideBound'), isFalse);
    final ollie = bakeGlbClip('rideOllie', rig, use: gameClips['rideOllie']);
    final board = ollie.extras['rideBoard'] as Map;
    expect((board['lift'] as List).length, ollie.times.length);
    expect(
      (board['lift'] as List).cast<double>().reduce(math.max),
      greaterThan(0.2),
    );
    expect(
      (board['pitch'] as List).cast<double>().reduce(math.max),
      greaterThan(15),
    );
  });
}
