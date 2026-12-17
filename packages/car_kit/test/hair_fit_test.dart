// Hair counts when a seat is set: tall hair (spikes, big hair) sets the
// seat down and back like a taller person's head would, so it stays
// under the roof lining; short hair sits as if there were none. Every
// seat of every body, the three base bodies at the proportion sliders'
// ends and middle, short and tall hair.
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

const _short = 'buzzCut';
const _tall = ['pompadour', 'heroSpikes', 'mohawk', 'sweptUpSpikes'];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('tall hair stays under every roof; short hair sits as before', () async {
    final people = <(String, FacetCharacter)>[];
    for (final (n, d) in [
      ('Juno', junoDesign),
      ('Kei', keiDesign),
      ('Bo', boDesign),
    ]) {
      for (final k in [Proportions.min, 1.0, Proportions.max]) {
        for (final hair in [_short, ..._tall]) {
          final spec = d
              .copyWith(
                hair: hair,
                proportions: Proportions(height: k, legs: k),
              )
              .toSpec();
          people.add((
            '$n x$k $hair',
            await instantiateFacet(
              FacetModel.holding(spec, FacetLook.ps1, left: true, right: true),
            ),
          ));
        }
      }
    }
    var fits = 0, turned = 0, lowered = 0;
    for (final b in carBodies) {
      final car = await buildCar(
        CarKit.repair(CarDesign(parts: {'body': b.id})),
      );
      final c = car.model.mounts.cabin, lift = car.model.lift;
      for (final seat in car.model.seats) {
        for (final (name, who) in people) {
          final why = '${b.id} ${seat.id}, $name';
          car.root.children.remove(who.root);
          final pose = seatCharacter(who, car, seat);
          final spec = who.model.spec;
          if (spec.hair.name == _short || who.model.spec.hairPart == _short) {
            // As if there were no hair.
            final bare = seatedPose(spec, car.model, seat);
            // (At most a hair's breadth back, where the back of the head
            // was right under the roof's slope.)
            expect(pose.fit.drop, closeTo(bare.fit.drop, 1e-9), reason: why);
            expect(pose.fit.recline, closeTo(bare.fit.recline, 0.011));
            expect(pose.fit.slide, closeTo(bare.fit.slide, 1e-9));
          }
          if (!pose.fit.fits) {
            // Turned down, the seat as far down and back as it goes.
            turned++;
            expect(pose.fit.why, isNotNull, reason: why);
            continue;
          }
          fits++;
          if (pose.fit.drop > 0 || pose.fit.recline > seat.recline) lowered++;
          // Every corner on the head (the hair, a hat), where it is in the
          // car: under the roof lining over it.
          final world = <Node, Matrix4>{};
          car.root.visit(Matrix4.identity(), (n, m) => world[n] = m);
          final head = world[who.joints['head']!]!.getTranslation();
          final bind = facetBindJoints(spec)['head']!;
          var worst = -1.0, wx = 0.0, wy = 0.0;
          for (final part in who.model.parts.values) {
            final pos = part.mesh.positions, j = part.joints;
            final w = part.weights;
            for (var v = 0; v < part.mesh.vertexCount; v++) {
              var onHead = 0.0;
              for (var k = 0; k < 4; k++) {
                if (j[v * 4 + k] == FJ.head) onHead += w[v * 4 + k];
              }
              if (onHead < 0.5) continue;
              final x = head.x + (pos[v * 3 + 2] - bind.z);
              final y = head.y + (pos[v * 3 + 1] - bind.y) - lift;
              final over = y - c.headroomAt(x);
              if (over > worst) {
                worst = over;
                wx = x;
                wy = y;
              }
            }
          }
          expect(
            worst,
            lessThan(0.002),
            reason:
                '$why: ${(worst * 1000).round()} mm over, at '
                '(${wx.toStringAsFixed(2)}, ${wy.toStringAsFixed(2)})',
          );
        }
      }
      for (final (_, who) in people) {
        car.root.children.remove(who.root);
      }
      car.dispose();
    }
    for (final (_, who) in people) {
      who.dispose();
    }
    // ignore: avoid_print
    print('fits $fits (seat lowered $lowered), turned down $turned');
    expect(fits, greaterThan(turned));
  });
}
