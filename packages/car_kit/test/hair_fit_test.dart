// Hair counts when a seat is set: tall hair (spikes, big hair) sets the
// seat down and back like a taller person's head would, and what still
// does not fit is flattened against the roof lining, so nothing pokes
// through (nor out at the back glass or the sides); short hair sits as
// if there were none. Every
// seat of every body, the three base bodies at the proportion sliders'
// ends and middle, short and tall hair.
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

const _short = 'buzzCut';
const _tall = [
  'pompadour',
  'heroSpikes',
  'mohawk',
  'sweptUpSpikes',
  'afro',
  'flatTop',
  'libertySpikes',
  'bigPerm',
  'locsHighTop',
  'spongeHighTop',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('tall hair stays under every roof; short hair sits as before', () async {
    final people = <(String, String, FacetCharacter)>[];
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
            '$n x$k',
            '$n x$k $hair',
            await instantiateFacet(
              FacetModel.holding(spec, FacetLook.ps1, left: true, right: true),
            ),
          ));
        }
      }
    }
    var fits = 0, turned = 0, lowered = 0, flattened = 0, headAgainst = 0;
    for (final b in carBodies) {
      final car = await buildCar(
        CarKit.repair(CarDesign(parts: {'body': b.id})),
      );
      final c = car.model.mounts.cabin, lift = car.model.lift;
      final side = math.min(
        c.halfWidth,
        math.min(c.doorHalfWidth, c.roofHalfWidth),
      );
      for (final seat in car.model.seats) {
        for (final (_, name, who) in people) {
          final why = '${b.id} ${seat.id}, $name';
          car.root.children.remove(who.root);
          final pose = seatCharacter(who, car, seat);
          final spec = who.model.spec;
          if (spec.hair.name == _short || who.model.spec.hairPart == _short) {
            // As if there were no hair (the head alone).
            final bare = seatedPose(
              spec,
              car.model,
              seat,
              headwear: headwearProfile(who.model),
              legs: legProfile(who.model),
            );
            // (At most a hair's breadth back, where the back of the head
            // was right under the roof's slope.)
            expect(pose.fit.drop, closeTo(bare.fit.drop, 1e-9), reason: why);
            expect(pose.fit.recline, closeTo(bare.fit.recline, 0.011));
            // (Beside the driver, the seat slides back for the legs as set
            // for that recline: a step of its rails with it.)
            expect(
              pose.fit.slide,
              closeTo(bare.fit.slide, seat.driver ? 1e-9 : 0.0051),
              reason: why,
            );
          }
          if (pose.fit.flattensHair) flattened++;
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
          // (As the skins have them: the hair as flattened.)
          final skins = <Skin>[];
          Skin? hairSkin;
          who.root.visit(Matrix4.identity(), (n, _) {
            if (n.skin != null) skins.add(n.skin!);
            if (n.name == 'skin:hair') hairSkin = n.skin;
          });
          // The roof over every corner on the head; the back glass and
          // the sides beside the hair (where the head itself is not
          // already against them: the hair over it then lies flat).
          var headBack = -1.0, headSide = -1.0;
          for (final hairPass in [false, true]) {
            for (final sk in skins) {
              if ((sk == hairSkin) != hairPass) continue;
              final pos = sk.bindPositions, j = sk.jointIndices;
              final w = sk.weights;
              for (var v = 0; v < pos.length ~/ 3; v++) {
                var onHead = 0.0;
                for (var k = 0; k < 4; k++) {
                  if (j[v * 4 + k] == FJ.head) onHead += w[v * 4 + k];
                }
                if (onHead < 0.5) continue;
                final x = head.x + (pos[v * 3 + 2] - bind.z);
                final y = head.y + (pos[v * 3 + 1] - bind.y) - lift;
                final z = head.z - (pos[v * 3] - bind.x);
                // (Hair lying on the shelf at the glass's foot: a hair's
                // breadth over it.)
                final back = math.min(backAt(c, y), backAt(c, y + 0.002)) - x;
                final out = z.abs() - side;
                if (!hairPass) {
                  headBack = math.max(headBack, back);
                  headSide = math.max(headSide, out);
                }
                final over = [
                  y - c.headroomAt(x),
                  if (hairPass) ...[
                    // (Hair over a head that is itself against them, or
                    // nearly, is pressed onto it: a centimetre at most.)
                    back - math.max(0, headBack + 0.01),
                    out - math.max(0, headSide + 0.01),
                  ],
                ].reduce(math.max);
                if (over > worst) {
                  worst = over;
                  wx = x;
                  wy = y;
                }
              }
            }
          }
          if (headBack > 0.002 || headSide > 0.002) headAgainst++;
          expect(
            worst,
            lessThan(0.002),
            reason:
                '$why: ${(worst * 1000).round()} mm over, at '
                '(${wx.toStringAsFixed(2)}, ${wy.toStringAsFixed(2)})',
          );
        }
      }
      for (final (_, _, who) in people) {
        car.root.children.remove(who.root);
      }
      car.dispose();
    }
    for (final (_, _, who) in people) {
      who.dispose();
    }
    // ignore: avoid_print
    print(
      'fits $fits (seat lowered $lowered, hair flattened $flattened), '
      'turned down $turned; head itself against the back or a side '
      '$headAgainst',
    );
    expect(flattened, greaterThan(0));
    expect(fits, greaterThan(turned));
  });
}
