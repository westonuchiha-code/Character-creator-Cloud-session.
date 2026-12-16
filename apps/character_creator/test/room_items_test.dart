// Items made in the Item Creator in the Room Creator: a saved item is
// picked on the Objects page (with the pad), put down in Place, saved
// with the room, loaded back and exported with it.
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/items/item_controller.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rides/ride_controller.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/row_panel.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  test('a saved item placed in a room saves, reloads and exports', () {
    final c = RoomController(
      const RoomDesign(name: 'Shop', width: 10, depth: 10),
    );
    final items = [
      ItemKit.startOf('potion'),
      ItemKit.startOf('book'),
      ItemKit.startOf('gem'),
    ];
    for (final (i, it) in items.indexed) {
      c
        ..cursorX = 1 + i * 3
        ..cursorZ = 2;
      expect(c.holdItem(it.toJson()), isTrue);
      if (i == 1) c.turn(1);
      expect(c.place(), isTrue, reason: it.family);
    }
    final placed = c.design.objects;
    expect(placed.map((o) => o.item?['family']), ['potion', 'book', 'gem']);
    expect(placed[1].turn, 1);

    // Picked up and put down again: the same item.
    c
      ..cursorX = placed.first.x
      ..cursorZ = placed.first.z;
    expect(c.pickUp(), isTrue);
    expect(c.held?.item, placed.first.item);
    c.cursorZ = 6;
    expect(c.place(), isTrue);
    expect(c.design.objects.last.item, placed.first.item);

    // Saved (the Asset Locker's bytes, as the saves keep it) and back.
    final back = roomFromBytes(roomBytes(c.design));
    expect(back, c.design);
    final lib = RoomLibrary(_NoStorage());
    expect(lib.decode(lib.encode(c.design)), c.design);

    // Exported with the room: each item a node with its design.
    final glb = roomGlbJob((c.design.toJson(), FacetLook.ps1.index));
    final j = glbJson(glb);
    final nodes = [
      for (final n in j['nodes'] as List)
        if ((n as Map)['extras'] case {'object': 'item'} && final x) x,
    ];
    expect(nodes.map((x) => x['family']).toSet(), {'potion', 'book', 'gem'});
    expect(RoomDesign.fromJson((j['extras'] as Map)['design']), c.design);
  });

  testWidgets('the pad picks a saved item on the Objects page', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('room_items_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    await tester.runAsync(() async {
      final items = ItemLibrary(services.storage);
      await items.load();
      await items.save(ItemKit.startOf('coin').copyWith(name: 'Gold coin'));
      await items.save(ItemKit.startOf('key').copyWith(name: 'Old key'));
    });
    final factory = ModelFactory(inline: true);
    final objects = roomCategories.indexWhere((c) => c.id == 'objects');
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => CreatorApp(
          factory: factory,
          thumbs: ThumbCache(factory, enabled: false),
          home: CreatorHome(
            sfx: Sfx(enabled: false),
            library: CharacterLibrary(services.storage)..loaded = true,
            rideLibrary: RideLibrary(services.storage)..loaded = true,
            startCategory: objects,
            startSubject: SubjectKind.rooms,
          ),
        ),
      ),
    );
    final r = tester.state<RoomHomeState>(find.byType(RoomHome));
    for (var i = 0; i < 50 && !(r.s.items?.loaded ?? false); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(r.s.items!.items.map((d) => d.name), ['Old key', 'Gold coin']);
    final nav = r.panelNav;
    Future<void> press(PadButton b, [int frames = 2]) async {
      r.handlePad(b);
      for (var i = 0; i < frames; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    // Down to the Items row, A opens its grid, right to the coin, A.
    for (var i = 0; i < 8; i++) {
      final rows = nav.rows();
      final at = nav.cursorIn(rows);
      if (at >= 0 && rowKey(rows[at]) == 'items') break;
      await press(PadButton.down);
    }
    final rows = nav.rows();
    expect(rowKey(rows[nav.cursorIn(rows)]), 'items', reason: 'reached');
    await press(PadButton.south);
    final grid = nav.layer! as GridLayer;
    expect(PanelNav.cellCount(nav.rowOf(rows, grid)!), 2);
    await press(PadButton.right);
    await press(PadButton.south, 3);
    expect(nav.layer, isNull);
    expect(r.category.id, 'place', reason: 'A on an item goes to Place');
    expect(r.ctl.held?.item?['name'], 'Gold coin');
    // (Its node in hand is built off the frame; then A puts it down.)
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    await press(PadButton.south, 3);
    expect(r.ctl.design.objects.single.item?['name'], 'Gold coin');
    expect(tester.takeException(), isNull);
  });
}

/// Storage that is never touched (the library only encodes here).
class _NoStorage implements AppStorage {
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}
