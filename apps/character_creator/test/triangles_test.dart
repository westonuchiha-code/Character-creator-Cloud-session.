import 'dart:io';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:car_kit/car_kit.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/items/item_render.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rides/ride_render.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_creator/src/triangles.dart';
import 'package:character_creator/src/vehicles/vehicle_render.dart';
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_creator/src/weapons/weapon_render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ride_kit/ride_kit.dart';
import 'package:room_kit/room_kit.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

/// What the renderer goes through drawing [root] alone.
int _rendered(Node root) {
  final scene = Scene()..root.add(root);
  final r = Renderer();
  final rec = ui.PictureRecorder();
  r.paint(
    Canvas(rec),
    const Size(320, 240),
    scene,
    Camera()..position = Vector3(0, 1, 6),
    RenderOptions.clean,
  );
  rec.endRecording().dispose();
  return r.stats.triangles;
}

Future<CreatorHomeState> _pump(
  WidgetTester tester,
  SubjectKind subject,
  Size size,
) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final dir = Directory.systemTemp.createTempSync('creator_triangles_test');
  addTearDown(() => dir.deleteSync(recursive: true));
  final services = (await tester.runAsync(
    () => ShellServices.create(appConfig, root: dir),
  ))!;
  final factory = ModelFactory(inline: true);
  await tester.pumpWidget(
    ShellApp(
      services: services,
      home: (_) => CreatorApp(
        factory: factory,
        thumbs: ThumbCache(factory, enabled: false),
        home: CreatorHome(
          sfx: Sfx(enabled: false),
          library: CharacterLibrary(services.storage)..loaded = true,
          startSubject: subject,
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
  return tester.state<CreatorHomeState>(find.byType(CreatorHome));
}

void main() {
  // (The real font of the readout: the test font is far wider.)
  setUpAll(() async {
    final l = FontLoader('Barlow');
    for (final f in ['Barlow-600.ttf', 'Barlow-700.ttf']) {
      final bytes = File('assets/fonts/$f').readAsBytesSync();
      l.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await l.load();
  });

  test('counts are written with thousands set apart', () {
    expect(groupedCount(0), '0');
    expect(groupedCount(999), '999');
    expect(groupedCount(1240), '1,240');
    expect(groupedCount(49846), '49,846');
    expect(groupedCount(1234567), '1,234,567');
  });

  test('hidden nodes and material ranges count as the renderer draws', () {
    final box = boxMesh(1, 1, 1);
    final hidden = Node(mesh: boxMesh(1, 1, 1), visible: false)
      ..add(Node(mesh: boxMesh(1, 1, 1)));
    final ranged = Node(mesh: boxMesh(1, 1, 1))
      ..parts = [(0, 4, Surface()), (6, 2, Surface())];
    final root = Node(mesh: box)..children.addAll([hidden, ranged]);
    expect(drawnTriangles(root), box.triangleCount + 6);
    expect(drawnTriangles(root), _rendered(root));
  });

  testWidgets('each kind of model counts what the renderer draws', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final checked = <String, int>{};
      Future<void> check(String what, Node root) async {
        final n = drawnTriangles(root);
        expect(n, greaterThan(0), reason: what);
        expect(n, _rendered(root), reason: what);
        checked[what] = n;
      }

      final f = ModelFactory(inline: true);
      for (final d in [junoDesign, keiDesign, boDesign]) {
        final c = await instantiateFacet(await f.build(d, FacetLook.ps1));
        await check(d.body, c.root);
        c.dispose();
      }
      final w = await instantiateWeapon(
        await WeaponFactory(inline: true)
            .build(WeaponDesign(weaponTypes.first.id, '')),
      );
      await check('weapon', w.node);
      w.dispose();
      final i = await instantiateItem(
        await ItemFactory(inline: true).build(ItemKit.start, FacetLook.ps1),
      );
      await check('item', i.root);
      i.dispose();
      final r = await instantiateRide(
        await RideFactory(inline: true)
            .build(RideKit.repair(skateboardType.start), FacetLook.ps1),
      );
      await check('ride', r.root);
      r.dispose();
      final v = await instantiateVehicle(
        await VehicleFactory(inline: true)
            .build(VehicleKit.start, FacetLook.ps1),
      );
      await check('vehicle', v.root);
      v.dispose();
      final room = await instantiateRoom(buildRoomModel(startRoom));
      await check('room', room.root);
      room.dispose();
      // Every car body, stock, shut (as the Car Creator first shows it)
      // and with the engine bay open.
      for (final id in modelledBodies.keys) {
        final m = buildCarModel(
          CarKit.repair(CarDesign(name: id, parts: {'body': id})),
        );
        final c = await instantiateCar(m);
        await check('car $id', c.root);
        c.pose = CarPose({m.bayAccess: 1}, CarLights.off);
        await check('car $id, bay open', c.root);
        expect(
          checked['car $id, bay open'],
          greaterThan(checked['car $id']!),
          reason: id,
        );
        c.dispose();
      }
      expect(checked.length, 8 + 2 * modelledBodies.length);
      // ignore: avoid_print
      print(
        [for (final e in checked.entries) '${e.key}: ${e.value}'].join('\n'),
      );
    });
  });

  for (final (name, size) in [
    ('desktop', const Size(1280, 800)),
    ('phone', const Size(412, 860)),
    ('Retroid', const Size(450, 390)),
  ]) {
    testWidgets('every creator shows its triangles on a $name screen', (
      tester,
    ) async {
      for (final (subject, budget) in [
        (SubjectKind.character, TriangleBudget.character),
        (SubjectKind.weapons, TriangleBudget.weapon),
        (SubjectKind.items, TriangleBudget.item),
        (SubjectKind.rooms, TriangleBudget.room),
        (SubjectKind.rides, TriangleBudget.ride),
        (SubjectKind.vehicles, TriangleBudget.vehicle),
        (SubjectKind.cars, TriangleBudget.car),
        (SubjectKind.monsters, monsterTriangleBudget),
      ]) {
        await _pump(tester, subject, size);
        final readout = find.byKey(const Key('triangleReadout'));
        for (var i = 0; i < 300 && readout.evaluate().isEmpty; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump(const Duration(milliseconds: 30));
        }
        expect(readout, findsOneWidget, reason: '$subject');
        final text = tester.widget<Text>(
          find.descendant(of: readout, matching: find.byType(Text)),
        );
        expect(
          text.data,
          matches(RegExp('^[0-9,]+ / ${groupedCount(budget)} triangles\$')),
          reason: '$subject',
        );
        // (On screen whole, clear of the view buttons.)
        final box = tester.getRect(readout);
        final frame = tester.getRect(
          find.ancestor(of: readout, matching: find.byType(ClipRect)).first,
        );
        expect(
          frame.intersect(box),
          box,
          reason: '$subject: $box is cut by its preview $frame',
        );
        final view = find.byKey(const Key('viewButton'));
        if (view.evaluate().isNotEmpty) {
          expect(box.overlaps(tester.getRect(view)), isFalse);
        }
        expect(tester.takeException(), isNull, reason: '$subject');
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 50));
      }
    });
  }
}
