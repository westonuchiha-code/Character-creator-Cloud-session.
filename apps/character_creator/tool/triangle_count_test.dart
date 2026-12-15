// Triangle counts of every creator's bases, against their budgets.
//   flutter test tool/triangle_count_test.dart
// Prints a table (and writes it to OUT, if set).
import 'dart:io';

import 'package:character_creator/src/items/item_render.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rides/ride_render.dart';
import 'package:character_creator/src/triangles.dart';
import 'package:character_creator/src/vehicles/vehicle_render.dart';
import 'package:character_creator/src/weapons/weapon_controller.dart';
import 'package:character_creator/src/weapons/weapon_render.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:ride_kit/ride_kit.dart';
import 'package:room_kit/room_kit.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

void main() {
  final out = StringBuffer();
  void row(String kind, String base, int n, int budget) {
    final line =
        '$kind | $base | ${groupedCount(n)} | ${groupedCount(budget)}'
        '${n > budget ? ' | OVER' : ''}';
    out.writeln(line);
    // ignore: avoid_print
    print(line);
  }

  testWidgets('counts', (tester) async {
    await tester.runAsync(() async {
      final f = ModelFactory(inline: true);
      const ends = [
        ('slider min', Proportions.min, BodyTweaks.min),
        ('slider mid', 1.0, 0.0),
        ('slider max', Proportions.max, BodyTweaks.max),
      ];
      for (final (name, base) in [
        ('slim', junoDesign),
        ('lean', keiDesign),
        ('kid', boDesign),
      ]) {
        for (final (end, p, t) in ends) {
          final d = base.copyWith(
            proportions: Proportions(
              height: p,
              head: p,
              legs: p,
              shoulders: p,
              build: p,
            ),
            tweaks: BodyTweaks(
              torsoWidth: t,
              torsoLength: t,
              hips: t,
              armWidth: t,
              armLength: t,
              hands: t,
              legWidth: t,
              feet: t,
              neckLength: t,
              neckWidth: t,
            ),
          );
          for (final look in [FacetLook.ps1, FacetLook.clean]) {
            final c = await instantiateFacet(await f.build(d, look));
            row(
              'character',
              '$name $end ${look.label}',
              drawnTriangles(c.root),
              TriangleBudget.character,
            );
            c.dispose();
          }
        }
      }
      for (var seed = 1; seed <= 12; seed++) {
        final d = CharacterDesign.random(seed);
        final c = await instantiateFacet(await f.build(d, FacetLook.ps1));
        row(
          'character',
          'random $seed (${d.body})',
          drawnTriangles(c.root),
          TriangleBudget.character,
        );
        c.dispose();
      }

      final wf = WeaponFactory(inline: true);
      for (final t in weaponTypes) {
        final w = await instantiateWeapon(
          await wf.build(repairWeapon(WeaponDesign(t.id, '', ''))),
        );
        row('weapon', t.id, drawnTriangles(w.node), TriangleBudget.weapon);
        w.dispose();
      }

      final itf = ItemFactory(inline: true);
      for (final fam in itemFamilies.where((x) => x.ready)) {
        for (final d in ItemKit.presetsOf(fam.id)) {
          final i = await instantiateItem(await itf.build(d, FacetLook.ps1));
          row(
            'item',
            '${fam.id} ${d.name}',
            drawnTriangles(i.root),
            TriangleBudget.item,
          );
          i.dispose();
        }
      }

      final rf = RideFactory(inline: true);
      for (final t in RideKit.types.values) {
        for (final d in [t.start, ...t.presets]) {
          final r = await instantiateRide(
            await rf.build(RideKit.repair(d), FacetLook.ps1),
          );
          row(
            'ride',
            '${t.id} ${d.name}',
            drawnTriangles(r.root),
            TriangleBudget.ride,
          );
          r.dispose();
        }
      }

      final vf = VehicleFactory(inline: true);
      for (final d in vehiclePresets) {
        final v = await instantiateVehicle(
          await vf.build(VehicleKit.repair(d), FacetLook.ps1),
        );
        row(
          'vehicle',
          '${d.parts['chassis']}/${d.parts['body']} ${d.name}',
          drawnTriangles(v.root),
          TriangleBudget.vehicle,
        );
        v.dispose();
      }
      for (final body in VehicleKit.slot('body')!.options) {
        for (final chassis in VehicleKit.slot('chassis')!.options) {
          final d = VehicleKit.repair(
            VehicleKit.start.copyWith(
              parts: {
                ...VehicleKit.start.parts,
                'chassis': chassis.id,
                'body': body.id,
              },
            ),
          );
          final v = await instantiateVehicle(await vf.build(d, FacetLook.ps1));
          row(
            'vehicle',
            '${chassis.id}/${body.id}',
            drawnTriangles(v.root),
            TriangleBudget.vehicle,
          );
          v.dispose();
        }
      }

      for (final (name, d) in [
        ('start', startRoom),
        ('lShaped', lShapedSample),
        ('bigHall', bigHallSample),
        ('yard', yardSample),
        ('mezzanine', mezzanineSample),
        ('livingRoom', livingRoomSample),
        ('officeLobby', officeLobbySample),
        ('bedroom', bedroomSample),
        ('skaterBedroom', skaterBedroomSample),
        ('kitchen', kitchenSample),
        ('garage', garageSample),
        ('funPark', funParkSample),
      ]) {
        final v = await instantiateRoom(buildRoomModel(d));
        row('room', name, drawnTriangles(v.root), TriangleBudget.room);
        v.dispose();
      }
    });
    final path = Platform.environment['OUT'];
    if (path != null) File(path).writeAsStringSync(out.toString());
  });
}
