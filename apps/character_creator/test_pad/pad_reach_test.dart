// Every page works with a controller alone (the owner plays on a TV with
// a controller only): for each page of the character and the ride, on a
// TV and on the Retroid,
// - up and down reach every row (and stop at the ends);
// - left and right change a row's value, the character with it, and the
//   cursor stays on the row;
// - A opens the row's grid, every cell can be reached, A on a cell picks
//   it, and B closes a grid leaving the design as it was;
// - A on a button does its thing, and B gets back from whatever it opened;
// - the Start menu: LB and RB flip its pages, the d-pad reaches every row
//   of every page (each one whole on the screen, a 4K TV included), left
//   and right change its settings on the spot;
// - nothing throws.
// (Slow: run by chaos.yml, not with the other tests:
//   flutter test test_pad)
import 'dart:convert';
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/moves_picker.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rides/ride_controller.dart';
import 'package:character_creator/src/rides/ride_tabs.dart';
import 'package:character_creator/src/row_panel.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_creator/src/tabs.dart';
import 'package:character_creator/src/weapons/weapon_controller.dart';
import 'package:character_creator/src/weapons/weapon_tabs.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:ride_kit/ride_kit.dart';
import 'package:room_kit/room_kit.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/vehicles/vehicle_tabs.dart';
import 'package:character_creator/src/items/item_tabs.dart';
import 'package:item_kit/item_kit.dart'
    show GameItemDesign, ItemKit, gameItemPresets;

Future<CreatorHomeState> _pump(
  WidgetTester tester, {
  required int cat,
  required int sub,
  required Size size,
  SubjectKind subject = SubjectKind.character,
  List<WeaponDesign> weapons = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final dir = Directory.systemTemp.createTempSync('reach_test');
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
          rideLibrary: RideLibrary(services.storage)..loaded = true,
          weaponLibrary: WeaponLibrary(services.storage)
            ..loaded = true
            ..items.addAll(weapons),
          startCategory: cat,
          startSub: sub,
          startSubject: subject,
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
  return tester.state<CreatorHomeState>(find.byType(CreatorHome));
}

/// What a row shows as its value.
String _value(PageRow r) => switch (r) {
  ChoiceRow() => '${r.value} ${r.position}',
  ColourRow() => '${r.value}',
  NumberRow() => r.text,
  SwitchRow() => '${r.value}',
  ActionRow() => '${r.value}',
  _ => '',
};

/// Drives one page with the controller and checks it.
class _Driver {
  _Driver(this.tester, this.input, this.state, this.where);
  final WidgetTester tester;
  final CreatorInput input;

  /// Everything a row can change: the design and what is only shown.
  final String Function() state;
  final String where;

  PanelNav get nav => input.panelNav;
  List<PageRow> get rows => nav.rows();

  (int, String) get cursor {
    final r = rows;
    final i = nav.cursorIn(r);
    return (i, i < 0 ? '' : rowKey(r[i]));
  }

  PageRow? get row {
    final r = rows;
    final i = nav.cursorIn(r);
    return i < 0 ? null : r[i];
  }

  Future<void> press(PadButton b, [int frames = 1]) async {
    input.handlePad(b);
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  /// Backs out of anything on top (a grid, a dialog, a page).
  Future<void> backOut() async {
    for (var i = 0; i < 6; i++) {
      if (!input.mounted) return;
      final open =
          nav.layer != null ||
          padScopes.isNotEmpty ||
          Navigator.of(input.context).canPop();
      if (!open) return;
      await press(PadButton.east, 6);
    }
  }

  /// Up and down reach every row, and stop at the ends.
  Future<void> reach() async {
    final all = [
      for (final r in rows)
        if (r.selectable) rowKey(r),
    ];
    if (all.isEmpty) return;
    for (var i = 0; i < all.length + 2; i++) {
      await press(PadButton.up);
    }
    expect(cursor.$2, all.first, reason: '$where: up stops at the top');
    final seen = <String>[cursor.$2];
    for (var i = 0; i < all.length + 2; i++) {
      await press(PadButton.down);
      if (cursor.$2 != seen.last) seen.add(cursor.$2);
    }
    expect(seen, all, reason: '$where: down reaches every row in order');
    for (var i = 0; i < all.length + 2; i++) {
      await press(PadButton.up);
    }
  }

  /// Every row in turn: left/right, its grid, its button.
  Future<void> everyRow() async {
    final done = <String>{};
    for (var guard = 0; guard < 200; guard++) {
      final r = row;
      if (r == null) break;
      final key = cursor.$2;
      if (done.add(key)) await _check(r);
      await backOut();
      final was = cursor;
      await press(PadButton.down);
      if (cursor == was) break;
    }
  }

  Future<void> _check(PageRow r) async {
    final key = cursor.$2;
    final why = '$where › $key';
    if (r.steps) {
      final before = '${state()} ${_value(r)}';
      await press(PadButton.right, 2);
      var now = row;
      if ('${state()} ${now == null ? '' : _value(now)}' == before) {
        // (A number at its top end: left moves it.)
        await press(PadButton.left, 2);
        now = row;
      }
      expect(
        '${state()} ${now == null ? '' : _value(now)}',
        isNot(before),
        reason: '$why: left/right change it',
      );
      // (Unless the row went with the change: a page of prints in place
      // of "change into a top that takes them".)
      if (rows.any((r) => rowKey(r) == key)) {
        expect(cursor.$2, key, reason: '$why: the cursor stays on the row');
      } else {
        return;
      }
    }
    final opens =
        (r is ChoiceRow && r.opensGrid && r.choices.isNotEmpty) ||
        r is ColourRow;
    if (opens) await _grid(key, why);
    if (r is ActionRow && r.enabled) {
      // (A dialog or a page it opens is backed out of.)
      await press(PadButton.south, 8);
      await backOut();
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
      expect(nav.layer, isNull, reason: why);
    }
    expect(tester.takeException(), isNull, reason: why);
  }

  Future<void> _grid(String key, String why) async {
    // B closes it, and the design is as it was.
    final before = state();
    await press(PadButton.south, 2);
    expect(nav.layer, isA<GridLayer>(), reason: '$why: A opens the grid');
    await press(PadButton.right);
    await press(PadButton.east, 2);
    expect(nav.layer, isNull, reason: '$why: B closes the grid');
    expect(state(), before, reason: '$why: B leaves the design as it was');
    expect(cursor.$2, key, reason: '$why: the cursor stays on the row');
    // Every cell is reached (right goes through them in order).
    await press(PadButton.south, 2);
    final grid = nav.layer! as GridLayer;
    final n = PanelNav.cellCount(nav.rowOf(rows, grid)!);
    for (var i = 0; i < n + 1; i++) {
      await press(PadButton.left, 0);
      await press(PadButton.up, 0);
    }
    await tester.pump();
    expect(grid.at, 0, reason: '$why: up and left reach the first cell');
    final seen = {grid.at};
    for (var i = 0; i < n + 1; i++) {
      await press(PadButton.right, 0);
      seen.add(grid.at);
    }
    await tester.pump();
    expect(seen.length, n, reason: '$why: right reaches every cell');
    // Up goes a line up.
    if (n > grid.cols) {
      final at = grid.at;
      await press(PadButton.up);
      expect(grid.at, at - grid.cols, reason: '$why: up goes a line up');
      await press(PadButton.down);
      expect(grid.at, at, reason: '$why: down goes a line down');
    }
    await press(PadButton.east, 2);
    // A on a cell picks it: the first, the middle and the last.
    for (final cell in {0, n ~/ 2, n - 1}) {
      final r = rows.where((r) => rowKey(r) == key).firstOrNull;
      if (r == null) break;
      final was = '${state()} ${_value(r)}';
      await press(PadButton.south, 2);
      if (nav.layer is! GridLayer) break;
      nav.setCell(cell);
      await tester.pump();
      await press(PadButton.south, 3);
      final l = nav.layer;
      if (l is PickerLayer) {
        // The custom colour: the mixer, driven with the d-pad.
        final hue = l.h;
        await press(PadButton.right);
        await press(PadButton.right);
        expect(l.h, isNot(hue), reason: '$why: the mixer turns the hue');
        // (More colour and a little darker: a white or black start
        // changes too.)
        await press(PadButton.down);
        await press(PadButton.right);
        await press(PadButton.right);
        await press(PadButton.down);
        await press(PadButton.left);
        await press(PadButton.down);
        await press(PadButton.south, 2);
        expect(nav.layer, isNull, reason: '$why: "Use this colour" closes');
      }
      final many = r is ChoiceRow && r.kind == ChoiceKind.many;
      if (many) {
        expect(nav.layer, isA<GridLayer>(), reason: '$why: stays open');
        await press(PadButton.east, 2);
      }
      expect(nav.layer, isNull, reason: '$why: A on cell $cell picks it');
      final after = rows.where((r) => rowKey(r) == key).firstOrNull;
      final picked = r is ChoiceRow && r.choices[cell].selected;
      if (!picked && !(r is ColourRow && r.cells.length <= 1)) {
        expect(
          '${state()} ${after == null ? '' : _value(after)}',
          isNot(was),
          reason: '$why: A on cell $cell changes it',
        );
      }
      await backOut();
      if (after != null) {
        expect(cursor.$2, key, reason: '$why: the cursor stays on the row');
      }
      expect(tester.takeException(), isNull, reason: '$why: cell $cell');
    }
  }
}

void main() {
  tearDown(() {
    stagePlay
      ..move = StagePlay.rest
      ..pose = null
      ..posing = false;
  });

  for (final (screen, size) in [
    ('TV', const Size(1280, 720)),
    ('Retroid', const Size(451, 393)),
  ]) {
    for (final (ci, c) in categories.indexed) {
      for (final (si, s) in c.subs.indexed) {
        testWidgets('$screen: the pad drives ${c.label} › ${s.label}', (
          tester,
        ) async {
          final home = await _pump(tester, cat: ci, sub: si, size: size);
          final d = _Driver(
            tester,
            home,
            () => [
              jsonEncode(home.ctl.design.toJson()),
              home.ctl.mood,
              home.ctl.moodStrength,
              home.ctl.expression,
              stagePlay.move,
              stagePlay.pose,
            ].join('|'),
            '$screen ${c.label} › ${s.label}',
          );
          home.handlePad(PadButton.down);
          await tester.pump();
          if (c.id == 'body' && s.label == 'Shape') {
            // (Every body slider is a row here, so the walk reaches it.)
            final keys = {for (final r in d.rows) r.id};
            for (final id in BodyTweaks.ids) {
              expect(keys, contains('tweak.$id'), reason: '$screen $id');
            }
          }
          await d.reach();
          await d.everyRow();
          await d.backOut();
          expect(home.cat, ci, reason: 'the page never left');
          expect(tester.takeException(), isNull);
        });
      }
    }

    // The Jacket page with the see-through jacket on: its Worn open,
    // Plastic and Ready-made rows too.
    testWidgets('$screen: the pad drives the clear jacket\'s rows', (
      tester,
    ) async {
      final ci = categories.indexWhere(
        (c) => c.subs.any((s) => s.label == 'Jacket'),
      );
      final si = categories[ci].subs.indexWhere((s) => s.label == 'Jacket');
      final home = await _pump(tester, cat: ci, sub: si, size: size);
      home.ctl.set(home.ctl.design.copyWith(outer: 'jacket_clear_vinyl'));
      await tester.pump(const Duration(milliseconds: 50));
      final d = _Driver(
        tester,
        home,
        () => jsonEncode(home.ctl.design.toJson()),
        '$screen clear jacket',
      );
      home.handlePad(PadButton.down);
      await tester.pump();
      final ids = {for (final r in d.rows) r.id};
      expect(ids, containsAll(['jacket', 'open', 'clear:outer', 'clearLooks']));
      await d.reach();
      await d.everyRow();
      await d.backOut();
      expect(tester.takeException(), isNull);
    });

    final rideCats = rideCategories(skateboardType);
    for (final (ci, c) in rideCats.indexed) {
      for (final (pi, p) in c.pages.indexed) {
        testWidgets('$screen: the pad drives ride ${c.label} › ${p.label}', (
          tester,
        ) async {
          await _pump(
            tester,
            cat: ci,
            sub: pi,
            size: size,
            subject: SubjectKind.rides,
          );
          final ride = tester.state<RideHomeState>(find.byType(RideHome));
          // (The stickers page starts with two on, to have rows to move.)
          if (c.pages[pi].label == 'Stickers') {
            final t = skateboardType.stickers;
            ride.ctl.set(
              ride.ctl.design.copyWith(
                decals: [
                  ItemDecal(
                    part: skateboardType.surfaces.last.id,
                    art: t[0].$1,
                  ),
                  ItemDecal(
                    part: skateboardType.surfaces.last.id,
                    art: t[1].$1,
                  ),
                ],
              ),
            );
            ride.ctl.selectDecal(0);
            await tester.pump();
          }
          // (The snowboard's pages start on a snowboard, to have its rows.)
          if (c.id == 'snow') {
            ride.ctl.set(
              skateboardType
                  .slot(RideSlotKind.part, 'rideOn')!
                  .setIn(ride.ctl.design, 'snow'),
            );
            await tester.pump();
          }
          final d = _Driver(
            tester,
            ride,
            () => '${jsonEncode(ride.ctl.design.toJson())}|${ride.ctl.decal}',
            '$screen ride ${c.label} › ${p.label}',
          );
          ride.handlePad(PadButton.down);
          await tester.pump();
          await d.reach();
          await d.everyRow();
          await d.backOut();
          expect(ride.category.id, c.id, reason: 'the page never left');
          expect(tester.takeException(), isNull);
        });
      }
    }

    for (final (kind, shown) in const [
      (WeaponKind.sword, WeaponDesign('glassPaddle', '', 'Club')),
      (WeaponKind.shield, WeaponDesign('gunShield', '', 'Bang')),
    ]) {
      for (final (ci, c) in weaponCategoriesFor(kind).indexed) {
        for (final (pi, p) in c.pages.indexed) {
          testWidgets('$screen: the pad drives ${kind.name} ${c.label} › '
              '${p.label}', (tester) async {
            await _pump(
              tester,
              cat: ci,
              sub: pi,
              size: size,
              subject: SubjectKind.weapons,
              weapons: const [WeaponDesign('kiteShield', 'moss', 'Old guard')],
            );
            final w = tester.state<WeaponHomeState>(find.byType(WeaponHome));
            w.ctl.load(shown);
            w.goCategory(ci, pageIndex: pi);
            await tester.pump();
            final d = _Driver(
              tester,
              w,
              () => jsonEncode(w.ctl.design.toJson()),
              '$screen ${kind.name} ${c.label} › ${p.label}',
            );
            w.handlePad(PadButton.down);
            await tester.pump();
            await d.reach();
            await d.everyRow();
            await d.backOut();
            expect(w.category.id, c.id, reason: 'the page never left');
            expect(tester.takeException(), isNull);
          });
        }
      }
    }

    for (final (ci, c) in roomCategories.indexed) {
      testWidgets("$screen: the pad drives the room's ${c.label}", (
        tester,
      ) async {
        await _pump(
          tester,
          cat: ci,
          sub: 0,
          size: size,
          subject: SubjectKind.rooms,
        );
        final r = tester.state<RoomHomeState>(find.byType(RoomHome));
        // (A room with lights, lids and doors to switch.)
        if (c.id == 'logic') r.ctl.load(bedroomSample);
        // (An outdoor area with a street and a wall of cedars along it:
        // every row of the page is there.)
        if (c.id == 'surround') {
          r.ctl.load(
            const RoomDesign(
              name: 'Pass',
              width: 60,
              depth: 40,
              floor: 'phGrass',
              outdoor: true,
            ).copyWith(
              streets: const [
                RoomStreet(id: 'street1', points: [(0, 20), (59, 20)]),
                RoomStreet(id: 'street2', points: [(30, 0), (30, 12)]),
              ],
              linings: const [
                RoomLining(id: 'lining1', street: 'street1'),
                RoomLining(
                  id: 'lining2',
                  kind: LiningKind.rock,
                  street: 'street1',
                  right: true,
                ),
              ],
            ),
          );
        }
        // (An outdoor area with a building and a wing, its door linked.)
        if (c.id == 'buildings') {
          r.ctl.load(
            const RoomDesign(
              name: 'Street',
              width: 60,
              depth: 40,
              floor: 'phGrass',
              outdoor: true,
            ).copyWith(
              buildings: [
                BuildingType.house
                    .make('h', 10, 10)
                    .copyWith(
                      rooms: {'door': 'Hall'},
                      wings: const [
                        BuildingWing(
                          part: AreaBuilding(id: '', x: 0, z: 0, width: 8),
                        ),
                      ],
                    ),
              ],
            ),
          );
        }
        await tester.pump();
        final d = _Driver(
          tester,
          r,
          () =>
              '${jsonEncode(r.ctl.design.toJson())}|'
              '${r.ctl.held?.toJson()}|${r.category.id}',
          '$screen room ${c.label}',
        );
        switch (c.id) {
          case 'objects':
            await _roomObjects(tester, r, d);
          case 'place':
            await _roomPlace(tester, r, d);
          case 'openings':
            await _roomOpenings(tester, r, d);
          case 'platforms':
            await _roomPlatforms(tester, r, d, ci);
          case 'terrain':
            await _roomTerrain(tester, r, size);
          case 'battle':
            await _roomBattle(tester, r, size);
          case 'spots':
            await _roomSpots(tester, r, size);
          case 'logic':
            // (Every row, then links, contents and text by the pad.)
            r.handlePad(PadButton.down);
            await tester.pump();
            await d.reach();
            await d.everyRow();
            await d.backOut();
            await _roomLogic(tester, r, d);
          default:
            r.handlePad(PadButton.down);
            await tester.pump();
            await d.reach();
            await d.everyRow();
            await d.backOut();
            expect(r.category.id, c.id, reason: 'the page never left');
        }
        expect(tester.takeException(), isNull);
      });
    }

    // The Room page outdoors, with a ground patch (sloped) and a path:
    // every ground row reached and pressed.
    testWidgets("$screen: the pad drives the room's outdoor ground", (
      tester,
    ) async {
      await _pump(
        tester,
        cat: 0,
        sub: 0,
        size: size,
        subject: SubjectKind.rooms,
      );
      final r = tester.state<RoomHomeState>(find.byType(RoomHome));
      r.ctl.load(
        const RoomDesign(
          name: 'Yard',
          width: 24,
          depth: 20,
          floor: 'grass',
          outdoor: true,
          areas: [
            GroundArea(
              id: 'area1',
              x: 2,
              z: 2,
              width: 6,
              depth: 6,
              slope: RoomWall.left,
            ),
          ],
          paths: [
            RoomPath(id: 'path1', points: [(1, 10), (12, 10), (20, 4)]),
          ],
        ),
      );
      await tester.pump();
      final d = _Driver(
        tester,
        r,
        () =>
            '${jsonEncode(r.ctl.design.toJson())}|'
            '${r.ctl.held?.toJson()}|${r.category.id}',
        '$screen room outdoor ground',
      );
      r.handlePad(PadButton.down);
      await tester.pump();
      await d.reach();
      await d.everyRow();
      await d.backOut();
      expect(r.category.id, 'room', reason: 'the page never left');
      expect(tester.takeException(), isNull);
    });

    // The Vehicle Creator: every page of every category, on a vehicle
    // with everything on (so the rows that hide for some vehicles show),
    // and on a boat (whose wheel rows give way to a note).
    for (final (ci, c) in vehicleCategories.indexed) {
      for (final (pi, p) in c.pages.indexed) {
        for (final chassis in ['car', 'boat']) {
          testWidgets('$screen: the pad drives vehicle ${c.label} › '
              '${p.label} ($chassis)', (tester) async {
            await _pump(
              tester,
              cat: ci,
              sub: pi,
              size: size,
              subject: SubjectKind.vehicles,
            );
            final v = tester.state<VehicleHomeState>(find.byType(VehicleHome));
            v.ctl.load(
              v.ctl.design
                  .withPart('chassis', chassis)
                  .withPart('body', 'pickup')
                  .withPart('antenna', 'flag')
                  .withPart('decal', 'number'),
            );
            v.goCategory(ci, pageIndex: pi);
            await tester.pump();
            final d = _Driver(
              tester,
              v,
              () => jsonEncode(v.ctl.design.toJson()),
              '$screen vehicle ${c.label} › ${p.label} ($chassis)',
            );
            v.handlePad(PadButton.down);
            await tester.pump();
            await d.reach();
            await d.everyRow();
            await d.backOut();
            expect(v.category.id, c.id, reason: 'the page never left');
            expect(tester.takeException(), isNull);
          });
        }
      }
    }

    // The Item Creator: every page of every category, on a bottle with
    // everything on (floaties, smoke, a neck label) and on a can (whose
    // neck rows give way to notes).
    for (final (ci, c) in itemCategories.indexed) {
      for (final (pi, p) in c.pages.indexed) {
        for (final ready in ['Orbit Drift', 'Volt Energy']) {
          testWidgets('$screen: the pad drives item ${c.label} › '
              '${p.label} ($ready)', (tester) async {
            await _pump(
              tester,
              cat: ci,
              sub: pi,
              size: size,
              subject: SubjectKind.items,
            );
            final v = tester.state<ItemHomeState>(find.byType(ItemHome));
            final d = gameItemPresets.firstWhere((d) => d.name == ready);
            v.ctl.load(
              ready == 'Orbit Drift'
                  ? d.withPart('smoke', 'on').withPart('label', 'wrap')
                  : d,
            );
            v.goCategory(ci, pageIndex: pi);
            await tester.pump();
            final drv = _Driver(
              tester,
              v,
              () => jsonEncode(v.ctl.design.toJson()),
              '$screen item ${c.label} › ${p.label} ($ready)',
            );
            v.handlePad(PadButton.down);
            await tester.pump();
            await drv.reach();
            await drv.everyRow();
            await drv.backOut();
            expect(v.category.id, c.id, reason: 'the page never left');
            expect(tester.takeException(), isNull);
          });
        }
      }
    }

    // Keys, coins, gems, books, boxes, spiky balls, orbs and mushrooms: every page of their categories, on
    // two ready-made items each (one with an extra on, one plain; a
    // book read left to right and a manga), and a novel with every book
    // extra on (obi, tabs, clear cover, sticker, library label, tape).
    final loadedNovel = ItemKit.repair(
      const GameItemDesign(
        name: 'Loaded Novel',
        family: 'book',
        text: 'Lazy Kettle',
        parts: {
          'bookType': 'novel',
          'bookLayout': 'label_pasted',
          'bookLetters': 'foil',
          'bookObi': 'obi',
          'bookTabs': 'tabs',
          'bookJacket': 'clear',
          'bookSticker': 'price',
          'bookLabel': 'library',
          'bookTape': 'tape',
        },
      ),
    );
    GameItemDesign readyItem(String name) => name == loadedNovel.name
        ? loadedNovel
        : gameItemPresets.firstWhere((d) => d.name == name);
    for (final (fam, names) in const [
      ('key', ['Heart Key', 'Dungeon Key']),
      ('coin', ['Gold Stack', 'Skull POG']),
      ('gem', ['Diamond Stone', 'Crystal Cluster']),
      ('book', ['Spell Tome', 'Robot Manga', 'Loaded Novel']),
      ('box', ['Moving Box', 'Half-Open Parcel', 'Lid Box']),
      ('spikeball', ['Wobble Buzz Ball', 'Sea Mine', 'Cartoon Bomb']),
      (
        'orb',
        ["Classic Cat's Eye", 'Crystal Ball on a Stand', 'Jar of Marbles'],
      ),
      ('mushroom', ['Eyeball Mushrooms', 'Turkey Tail']),
      ('cure', ['Pill bottle', 'First-aid kit']),
      ('supply', ['Toolbox', 'Repair kit (clear lid)']),
      ('keyitem', ['Photograph', 'Wanted notice', 'Hand radio (clear ice)']),
      ('scrap', ['Gear', 'Old piston']),
      ('drop', ['Fang', 'Slime jelly']),
      ('material', ['Ore lump', 'Camera (clear grape)']),
      ('trinket', ['Ring', 'Power chip (clear orange)']),
      ('ammo', ['Pistol round', 'Open ammo crate']),
      ('bomb', ['Smoke grenade', 'Mine on legs']),
      ('pickup', ['Health canister', 'Power medallion']),
      ('food', ['Slice of toast', 'Toast with a bite taken']),
    ]) {
      for (final (ci, c) in itemCategoriesFor(fam).indexed) {
        for (final (pi, p) in c.pages.indexed) {
          for (final ready in names) {
            testWidgets('$screen: the pad drives item ${c.label} › '
                '${p.label} ($ready)', (tester) async {
              await _pump(
                tester,
                cat: 0,
                sub: 0,
                size: size,
                subject: SubjectKind.items,
              );
              final v = tester.state<ItemHomeState>(find.byType(ItemHome));
              v.ctl.load(readyItem(ready));
              await tester.pump();
              v.goCategory(ci, pageIndex: pi);
              await tester.pump();
              final drv = _Driver(
                tester,
                v,
                () => jsonEncode(v.ctl.design.toJson()),
                '$screen item ${c.label} › ${p.label} ($ready)',
              );
              v.handlePad(PadButton.down);
              await tester.pump();
              await drv.reach();
              await drv.everyRow();
              await drv.backOut();
              expect(v.category.id, c.id, reason: 'the page never left');
              expect(tester.takeException(), isNull);
            });
          }
        }
      }
    }

    for (final subject in SubjectKind.values) {
      testWidgets('$screen: the pad drives every page of the Start menu '
          '(${subject.name})', (tester) async {
        await _pump(tester, cat: 1, sub: 0, size: size, subject: subject);
        final CreatorInput input = switch (subject) {
          SubjectKind.rides => tester.state<RideHomeState>(
            find.byType(RideHome),
          ),
          SubjectKind.weapons => tester.state<WeaponHomeState>(
            find.byType(WeaponHome),
          ),
          SubjectKind.rooms => tester.state<RoomHomeState>(
            find.byType(RoomHome),
          ),
          SubjectKind.vehicles => tester.state<VehicleHomeState>(
            find.byType(VehicleHome),
          ),
          SubjectKind.items => tester.state<ItemHomeState>(
            find.byType(ItemHome),
          ),
          SubjectKind.cars => tester.state<CarHomeState>(find.byType(CarHome)),
          SubjectKind.monsters => tester.state<MonsterHomeState>(
            find.byType(MonsterHome),
          ),
          SubjectKind.character => tester.state<CreatorHomeState>(
            find.byType(CreatorHome),
          ),
        };
        input.setInputMode(InputMode.pad);
        await _menuPages(tester, input, size, subject: subject);
      });
    }

    testWidgets('$screen: the Start menu closes with B, Start and Resume', (
      tester,
    ) async {
      final clothes = categories.indexWhere((c) => c.id == 'clothes');
      final home = await _pump(tester, cat: clothes, sub: 0, size: size);
      home.setInputMode(InputMode.pad);
      await _menuEachWay(tester, home, '$screen character', () {
        return home.sub.label;
      });
    });

    testWidgets('$screen: the ride\'s Start menu closes with B, Start and '
        'Resume', (tester) async {
      await _pump(
        tester,
        cat: 1,
        sub: 0,
        size: size,
        subject: SubjectKind.rides,
      );
      final ride = tester.state<RideHomeState>(find.byType(RideHome));
      ride.setInputMode(InputMode.pad);
      await _menuEachWay(
        tester,
        ride,
        '$screen ride',
        () => ride.panelNav.page,
      );
    });
  }
}

/// The Start menu's pages with the pad alone: every row of every page is
/// reached (and is whole on the screen), LB and RB flip the pages round,
/// left and right change each setting and put it back.
Future<void> _menuPages(
  WidgetTester tester,
  CreatorInput input,
  Size screen, {
  required SubjectKind subject,
}) async {
  final what = switch (subject) {
    SubjectKind.character => 'character',
    SubjectKind.rides => 'ride',
    SubjectKind.weapons => 'weapon',
    SubjectKind.rooms => 'room',
    SubjectKind.vehicles => 'vehicle',
    SubjectKind.items => 'item',
    SubjectKind.cars => 'car',
    SubjectKind.monsters => 'monster',
  };
  Future<void> press(PadButton b) async {
    input.handlePad(b);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 30));
    }
  }

  /// The texts of the row with the cursor: its name, then its value.
  List<String> row() {
    final c = FocusManager.instance.primaryFocus?.context;
    final out = <String>[];
    void look(Element e) {
      if (e.widget case final Text t) out.add(t.data ?? '');
      e.visitChildren(look);
    }

    (c as Element?)?.visitChildren(look);
    return out;
  }

  void onScreen(String what) {
    final box =
        FocusManager.instance.primaryFocus!.context!.findRenderObject()!
            as RenderBox;
    final r = box.localToGlobal(Offset.zero) & box.size;
    final view = Offset.zero & screen;
    expect(
      r.left >= 0 &&
          r.top >= 0 &&
          r.right <= view.right + 0.5 &&
          r.bottom <= view.bottom + 0.5,
      isTrue,
      reason: '$what is at $r: not whole on the $screen screen',
    );
  }

  // (Something to undo, and then to redo, so both rows are there.)
  if (input is RoomHomeState) {
    // (A room has no shuffle: two changes.)
    input.ctl
      ..set(livingRoomSample)
      ..set(bedroomSample);
  } else {
    await press(PadButton.west);
    await press(PadButton.west);
  }
  await press(PadButton.start);
  expect(find.text('MENU'), findsOneWidget);
  await press(PadButton.down);
  expect(row().first, 'Undo');
  await press(PadButton.south);
  expect(find.text('MENU'), findsNothing, reason: 'Undo closes the menu');

  await press(PadButton.start);
  expect(row().first, 'Resume', reason: 'the cursor starts on Resume');
  // Down from the first row to the last, over every page.
  final seen = <String>[];
  for (var i = 0; i < 60; i++) {
    final name = row().first;
    if (seen.isNotEmpty && seen.last == name) break;
    seen.add(name);
    onScreen(name);
    await press(PadButton.down);
  }
  final want = [
    'Resume', 'Undo', 'Redo', //
    // (The Weapon and Ride Creators' ready-made and saved designs.)
    if (subject != SubjectKind.character) 'Load ',
    // (Walk mode: a character walks round the room.)
    if (subject == SubjectKind.rooms) 'Walk around',
    'Name: ', 'Randomise everything', //
    if (subject != SubjectKind.character) 'Character Creator',
    if (subject != SubjectKind.rides) 'Ride Creator',
    if (subject != SubjectKind.weapons) 'Weapon Creator',
    if (subject != SubjectKind.rooms) 'Room Creator',
    if (subject != SubjectKind.vehicles) 'Vehicle Creator',
    if (subject != SubjectKind.items) 'Item Creator',
    if (subject != SubjectKind.cars) 'Car Creator',
    if (subject != SubjectKind.monsters) 'Monster Creator',
    if (subject == SubjectKind.character) 'Character Creator (non-anime)',
    'Effects',
    'Game UI',
    'Sound effects',
    // (Our pixel fonts as game files.)
    'Fonts',
    'Game pack',
    'Save $what',
    'My saves', 'Load from Asset Locker',
    if (subject == SubjectKind.character) 'Load .glb file',
    'Export 3D model',
    // (A building or a dungeon whole: its rooms and the file joining them.)
    if (subject == SubjectKind.rooms) 'Export whole place',
    if (subject == SubjectKind.character) 'Export 3D model, all moves',
    if (subject == SubjectKind.character) 'Export 3D model with props',
    if (subject == SubjectKind.character) 'Export with separate equipment',
    if (subject == SubjectKind.character) 'Export equip set',
    // (What a .glb carries: the Save page's settings.)
    if (subject == SubjectKind.character) 'Faces in .glb',
    if (subject == SubjectKind.character) 'All loadouts in .glb',
    if (subject == SubjectKind.monsters) 'Colourways in .glb',
    if (subject == SubjectKind.cars) 'Damage stages in .glb',
    if (subject == SubjectKind.cars) 'Feelings in .glb',
    if (subject == SubjectKind.character) 'Colour variants in .glb',
    'Export picture',
    if (subject == SubjectKind.character) 'Make portraits',
    if (subject == SubjectKind.weapons ||
        subject == SubjectKind.items ||
        subject == SubjectKind.character)
      'Make inventory icon',
    'Look', 'Backdrop', 'Camera', //
    // (The lighting look the design is shown in.)
    if (subject == SubjectKind.character ||
        subject == SubjectKind.cars ||
        subject == SubjectKind.rooms)
      'Lighting',
    // (Blood on a character.)
    if (subject == SubjectKind.character) ...[
      'Blood',
      'Blood colour',
      'Blood fade',
    ],
    'Text size',
    if (subject == SubjectKind.character) 'Moves and poses',
    'Controls', 'Settings', 'About',
  ];
  expect(seen.length, want.length, reason: 'the rows: $seen');
  for (final (i, w) in want.indexed) {
    expect(seen[i], startsWith(w), reason: 'row $i of $seen');
  }
  // And back up to the first.
  for (var i = 0; i < seen.length; i++) {
    await press(PadButton.up);
  }
  expect(row().first, 'Resume', reason: 'up reaches the top again');

  // RB flips the pages round; LB the other way.
  final firsts = <String>[];
  for (var i = 0; i < 4; i++) {
    await press(PadButton.r1);
    firsts.add(row().first);
  }
  expect(firsts[0], startsWith('Save'));
  expect(firsts[1], 'Look');
  expect(firsts[2], 'Controls');
  expect(firsts[3], 'Resume', reason: 'RB wraps round');
  await press(PadButton.l1);
  expect(row().first, 'Controls', reason: 'LB wraps round');
  await press(PadButton.l1);
  expect(row().first, 'Look');

  // The settings: right changes each, left puts it back, A changes it
  // too; the menu stays open throughout.
  for (final name in [
    'Look',
    'Backdrop',
    'Camera',
    // (The lighting look: right steps to a look, left back to None.)
    if (subject == SubjectKind.character ||
        subject == SubjectKind.cars ||
        subject == SubjectKind.rooms)
      'Lighting',
    if (subject == SubjectKind.character) ...[
      'Blood',
      'Blood colour',
      'Blood fade',
    ],
    'Text size',
  ]) {
    expect(row().first, name);
    final was = row().last;
    await press(PadButton.right);
    expect(row().first, name, reason: 'the cursor stays on $name');
    expect(row().last, isNot(was), reason: '$name: right changes it');
    onScreen('$name, changed');
    await press(PadButton.left);
    expect(row().last, was, reason: '$name: left puts it back');
    await press(PadButton.south);
    expect(row().last, isNot(was), reason: '$name: A changes it');
    await press(PadButton.left);
    expect(row().last, was, reason: name);
    expect(find.text('MENU'), findsOneWidget, reason: name);
    // (Its colour and fade need some blood on.)
    if (name == 'Blood') await press(PadButton.right);
    await press(PadButton.down);
  }
  await press(PadButton.east);
  expect(find.text('MENU'), findsNothing, reason: 'B closes it');
  expect(padScopes, isEmpty);
  expect(tester.takeException(), isNull);
}

/// Opens the Start menu and closes it each way (B, Start, Resume, and B
/// after mashing everything in it): every time the pad comes back to the
/// page, with the cursor where it was, and up/down and the bumpers work.
Future<void> _menuEachWay(
  WidgetTester tester,
  CreatorInput input,
  String where,
  String Function() page,
) async {
  Future<void> press(PadButton b) async {
    input.handlePad(b);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 30));
    }
  }

  (int, String) cursor() {
    final rows = input.panelNav.rows();
    final i = input.panelNav.cursorIn(rows);
    return (i, i < 0 ? '' : rowKey(rows[i]));
  }

  await press(PadButton.down);
  final at = cursor();
  final onPage = page();
  expect(at.$1, isNonNegative, reason: '$where: a row to stand on');
  for (final how in ['B', 'Start', 'Resume', 'mashed, then B']) {
    await press(PadButton.start);
    expect(find.text('MENU'), findsOneWidget, reason: '$where $how');
    switch (how) {
      case 'B':
        await press(PadButton.east);
      case 'Start':
        await press(PadButton.start);
      case 'Resume':
        expect(find.text('Resume'), findsOneWidget);
        await press(PadButton.south);
      default:
        for (final b in [
          for (var i = 0; i < 20; i++) PadButton.down,
          PadButton.left,
          PadButton.right,
          PadButton.l1,
          PadButton.r1,
          PadButton.l2,
          PadButton.r2,
          PadButton.select,
          PadButton.north,
          PadButton.west,
          for (var i = 0; i < 20; i++) PadButton.up,
        ]) {
          await press(b);
        }
        expect(find.text('MENU'), findsOneWidget, reason: '$where $how');
        await press(PadButton.east);
    }
    expect(find.text('MENU'), findsNothing, reason: '$where: $how closes it');
    expect(padScopes, isEmpty, reason: '$where: $how hands the pad back');
    expect(page(), onPage, reason: '$where $how');
    expect(cursor(), at, reason: '$where: $how, the cursor where it was');
    await press(PadButton.r1);
    expect(page(), isNot(onPage), reason: '$where: $how, RB turns the page');
    await press(PadButton.l1);
    expect(page(), onPage, reason: '$where $how');
    expect(cursor(), at, reason: '$where $how');
    // (Up, or down if the cursor is on the first row.)
    final rows = input.panelNav.rows();
    final first = rows.indexWhere((r) => r.selectable);
    final last = rows.lastIndexWhere((r) => r.selectable);
    if (first != last) {
      final up = at.$1 != first;
      await press(up ? PadButton.up : PadButton.down);
      expect(cursor(), isNot(at), reason: '$where: $how, the d-pad moves');
      await press(up ? PadButton.down : PadButton.up);
      expect(cursor(), at, reason: '$where $how');
    }
  }
  expect(tester.takeException(), isNull);
}

/// The Objects page: A opens the picture grid, the d-pad reaches every
/// The Terrain page: every row (Make a terrain first, then the brush's
/// rows, its settings counted as what they change), then sculpting by
/// the pad: A uses the brush, X changes it, LB and RB its size, the
/// d-pad moves it, B is done.
Future<void> _roomTerrain(
  WidgetTester tester,
  RoomHomeState r,
  Size size,
) async {
  final c = r.ctl;
  final d = _Driver(
    tester,
    r,
    () =>
        '${jsonEncode(c.design.toJson())}|${c.terrainTool}|${c.brushSize}|'
        '${c.brushStrength}|${c.paintGround}|${r.category.id}',
    '$size room Terrain',
  );
  r.handlePad(PadButton.down);
  await tester.pump();
  await d.reach();
  await d.everyRow();
  await d.backOut();
  expect(r.category.id, 'terrain', reason: 'the page never left');
  // (A terrain again, and the brush driven by the pad.)
  if (c.design.terrain == null) c.makeTerrain();
  c
    ..setTool(tool: TerrainTool.raise, size: 3, strength: 10)
    ..cursorX = c.design.width ~/ 2
    ..cursorZ = c.design.depth ~/ 2;
  await tester.pump();
  r.startSculpting();
  await d.press(PadButton.south, 2);
  expect(hasTerrain(c.design), isTrue, reason: 'A raised the ground');
  await d.press(PadButton.west);
  expect(c.terrainTool, TerrainTool.lower, reason: 'X changes the brush');
  await d.press(PadButton.r1);
  expect(c.brushSize, 4, reason: 'RB makes it bigger');
  await d.press(PadButton.l1);
  expect(c.brushSize, 3, reason: 'LB makes it smaller');
  final (x, z) = (c.cursorX, c.cursorZ);
  await d.press(PadButton.up);
  expect((c.cursorX, c.cursorZ), isNot((x, z)), reason: 'the d-pad moves it');
  await d.press(PadButton.east, 2);
  expect(r.sculpting, isFalse, reason: 'B is done');
  expect(padScopes, isEmpty);
}

/// The Spots page: every row reached and pressed (adding spots), then
/// moving one with the pad: A picks up the spot under the cursor, the
/// d-pad moves it, A puts it down, X turns it, B is done.
Future<void> _roomSpots(WidgetTester tester, RoomHomeState r, Size size) async {
  final c = r.ctl;
  final d = _Driver(
    tester,
    r,
    () =>
        '${jsonEncode(c.design.toJson())}|${c.heldMark}|${c.chosenMark}|'
        '${r.category.id}',
    '$size room Spots',
  );
  r.handlePad(PadButton.down);
  await tester.pump();
  await d.reach();
  await d.everyRow();
  await d.backOut();
  expect(r.category.id, 'spots', reason: 'the page never left');
  // (A spot in the middle of the room, clear of its edges.)
  c
    ..cursorX = c.design.width ~/ 2
    ..cursorZ = c.design.depth ~/ 2;
  if (c.markHere == null) c.addMark(MarkKind.npc);
  final i = c.markHere!;
  final m = c.design.marks[i];
  await tester.pump();
  r.startSpotting();
  await d.press(PadButton.south);
  expect(c.heldMark, i, reason: 'A picks up the spot');
  await d.press(PadButton.up);
  await d.press(PadButton.up);
  await d.press(PadButton.south);
  expect(c.heldMark, isNull, reason: 'A puts it down');
  expect(c.design.marks[i], isNot(m), reason: 'it moved');
  await d.press(PadButton.west);
  expect(c.design.marks[i].facing, (m.facing + 45) % 360);
  await d.press(PadButton.east);
  expect(r.spotting, isFalse, reason: 'B is done');
  expect(padScopes, isEmpty);
}

/// The Battle page: every row reached and pressed (set up, then the
/// rows of a set-up), then moving a spot with the pad: A picks up the
/// spot under the cursor, the d-pad moves it, A puts it down, B is done.
Future<void> _roomBattle(
  WidgetTester tester,
  RoomHomeState r,
  Size size,
) async {
  final c = r.ctl;
  final d = _Driver(
    tester,
    r,
    () =>
        '${jsonEncode(c.design.toJson())}|${c.heldSpot}|${r.cam.battleView}|'
        '${r.category.id}',
    '$size room Battle',
  );
  r.handlePad(PadButton.down);
  await tester.pump();
  await d.reach();
  await d.everyRow();
  await d.backOut();
  expect(r.category.id, 'battle', reason: 'the page never left');
  if (c.design.battle == null) c.setUpBattle();
  await tester.pump();
  await d.reach();
  await d.everyRow();
  await d.backOut();
  if (c.design.battle == null) c.setUpBattle();
  final s = c.design.battle!.party[0];
  c
    ..cursorX = ((s.x + c.design.widthM / 2) / RoomDesign.cell).floor()
    ..cursorZ = ((s.z + c.design.depthM / 2) / RoomDesign.cell).floor();
  await tester.pump();
  r.startSpotting();
  await d.press(PadButton.south);
  expect(c.heldSpot, (BattleSide.party, 0), reason: 'A picks up the spot');
  await d.press(PadButton.up);
  await d.press(PadButton.up);
  await d.press(PadButton.south);
  expect(c.heldSpot, isNull, reason: 'A puts it down');
  expect(c.design.battle!.party[0], isNot(s), reason: 'it moved');
  await d.press(PadButton.east);
  expect(r.spotting, isFalse, reason: 'B is done');
  expect(padScopes, isEmpty);
}

/// object, B closes it leaving the room as it was, and A on an object
/// puts it in hand and goes to Place.
Future<void> _roomObjects(
  WidgetTester tester,
  RoomHomeState r,
  _Driver d,
) async {
  final nav = r.panelNav;
  await d.reach();
  final before = d.state();
  await d.press(PadButton.south, 2);
  final grid = nav.layer! as GridLayer;
  final n = PanelNav.cellCount(nav.rowOf(d.rows, grid)!);
  expect(n, roomObjects.length, reason: 'every object is in the grid');
  final seen = {grid.at};
  for (var i = 0; i < n + 1; i++) {
    await d.press(PadButton.right, 0);
    seen.add(grid.at);
  }
  await tester.pump();
  expect(seen.length, n, reason: 'right reaches every object');
  await d.press(PadButton.east, 2);
  expect(nav.layer, isNull, reason: 'B closes the grid');
  expect(d.state(), before, reason: 'B leaves the room as it was');
  await d.press(PadButton.south, 2);
  nav.setCell(n - 1);
  await tester.pump();
  await d.press(PadButton.south, 3);
  expect(nav.layer, isNull);
  expect(r.category.id, 'place', reason: 'A on an object goes to Place');
  expect(r.ctl.held?.type, roomObjects.last.id, reason: 'with it in hand');
}

/// Place: the d-pad moves the cursor (and back), A puts down what is in
/// hand, LB and RB turn it, a small thing goes on a table, A or B on an
/// object picks it up, B lets go of what is in hand.
Future<void> _roomPlace(WidgetTester tester, RoomHomeState r, _Driver d) async {
  final c = r.ctl;
  (int, int) at() => (c.cursorX, c.cursorZ);
  c
    ..cursorX = 4
    ..cursorZ = 3;
  c.hold('table');
  await tester.pump();
  for (final (go, back) in [
    (PadButton.up, PadButton.down),
    (PadButton.right, PadButton.left),
    (PadButton.down, PadButton.up),
    (PadButton.left, PadButton.right),
  ]) {
    final was = at();
    await d.press(go);
    expect(at(), isNot(was), reason: '$go moves the cursor');
    await d.press(back);
    expect(at(), was, reason: '$back moves it back');
  }
  // LB and RB turn what is in hand.
  await d.press(PadButton.l1);
  expect(c.held!.turn, 1);
  await d.press(PadButton.r1);
  expect(c.held!.turn, 0);
  // Y opens the Colour grid of what is in hand; right and A pick one.
  await d.press(PadButton.north, 2);
  expect(r.nav.layer, isNotNull, reason: 'Y opens the colourways');
  expect(r.camMode, isFalse);
  await d.press(PadButton.right, 2);
  await d.press(PadButton.south, 2);
  expect(r.nav.layer, isNull, reason: 'A picks one and shuts the grid');
  final way = c.held!.colourway;
  expect(way, isNotNull, reason: 'the colourway is on it');
  // A puts it down.
  await d.press(PadButton.south, 2);
  expect(c.held, isNull, reason: 'A puts it down');
  expect(c.design.objects.single.type, 'table');
  expect(c.design.objects.single.colourway, way, reason: 'it keeps it');
  final table = c.design.objects.single.id;
  // A mug on the table.
  c.hold('mug');
  c
    ..cursorX = 5
    ..cursorZ = 4;
  await tester.pump();
  await d.press(PadButton.south, 2);
  final mug = c.design.objects.last;
  expect(mug.type, 'mug');
  expect(mug.on, table, reason: 'stacked on the table');
  // B on the mug picks it up; B again lets go of it (it is gone).
  await d.press(PadButton.east, 2);
  expect(c.held?.type, 'mug');
  await d.press(PadButton.east, 2);
  expect(c.held, isNull);
  expect(c.design.objects.map((o) => o.type), ['table']);
  // A on the table picks it up; A puts it down somewhere else.
  await d.press(PadButton.south, 2);
  expect(c.held?.type, 'table');
  expect(c.design.objects, isEmpty);
  c.moveCursor(2, 2);
  await d.press(PadButton.south, 2);
  expect(c.design.objects.single.id, table, reason: 'the same table');
  // The bumpers turn an object where it stands.
  c
    ..cursorX = c.design.objects.single.x
    ..cursorZ = c.design.objects.single.z;
  await d.press(PadButton.l1, 2);
  expect(c.design.objects.single.turn, 1);
  // Undo takes it back; the page never left.
  c.undo();
  await tester.pump();
  expect(c.design.objects.single.turn, 0);
  expect(r.category.id, 'place');
}

/// Openings: A opens the style grid, right reaches every style, B shuts it
/// and leaves the room as it was, A on a style carries it to Place.
Future<void> _roomOpenings(
  WidgetTester tester,
  RoomHomeState r,
  _Driver d,
) async {
  final nav = r.panelNav;
  await d.reach();
  final before = d.state();
  await d.press(PadButton.south, 2);
  final grid = nav.layer! as GridLayer;
  final n = PanelNav.cellCount(nav.rowOf(d.rows, grid)!);
  // (The plain door and window come first, then every style.)
  expect(
    n,
    openingStyles.length + 2,
    reason: 'every door and window is in the grid',
  );
  final seen = {grid.at};
  for (var i = 0; i < n + 1; i++) {
    await d.press(PadButton.right, 0);
    seen.add(grid.at);
  }
  await tester.pump();
  expect(seen.length, n, reason: 'right reaches every style');
  await d.press(PadButton.east, 2);
  expect(nav.layer, isNull, reason: 'B closes the grid');
  expect(d.state(), before, reason: 'B leaves the room as it was');
  await d.press(PadButton.south, 2);
  await d.press(PadButton.south, 3);
  expect(r.category.id, 'place', reason: 'A on a style goes to Place');
  expect(r.ctl.heldOpening, isNotNull, reason: 'with it in hand');
}

/// Platforms: A on one of the four carries it to Place, A puts it down;
/// back on the page every row is reached for every way of moving, and
/// every row of one that turns and one with a path works.
Future<void> _roomPlatforms(
  WidgetTester tester,
  RoomHomeState r,
  _Driver d,
  int page,
) async {
  final nav = r.panelNav, c = r.ctl;
  c.load(const RoomDesign(name: 'Hall', width: 30, depth: 30));
  await tester.pump();
  await d.reach();
  final before = d.state();
  await d.press(PadButton.south, 2);
  final grid = nav.layer! as GridLayer;
  expect(
    PanelNav.cellCount(nav.rowOf(d.rows, grid)!),
    PlatformMade.values.length,
  );
  await d.press(PadButton.east, 2);
  expect(nav.layer, isNull, reason: 'B closes the grid');
  expect(d.state(), before, reason: 'B leaves the room as it was');
  await d.press(PadButton.south, 2);
  await d.press(PadButton.south, 3);
  expect(r.category.id, 'place', reason: 'A on a platform goes to Place');
  expect(c.held?.platform, isNotNull, reason: 'with it in hand');
  c
    ..cursorX = 13
    ..cursorZ = 13;
  await tester.pump();
  await d.press(PadButton.south, 2);
  // (Its page has a Remove: each way of moving starts from this room.)
  final room = c.design, put = room.objects.single;
  expect(put.platform, isNotNull, reason: 'A puts it down');
  r.goCategory(page);
  await tester.pump();
  for (final k in PlatformKind.values) {
    final (next, why) = changePlatform(room, put.id, put.platform!.moving(k));
    expect(why, isNull, reason: k.name);
    c
      ..set(next!)
      ..pickPlatform(put.id);
    await tester.pump();
    await d.press(PadButton.down);
    await d.reach();
    if (k != PlatformKind.turn && k != PlatformKind.path) continue;
    // (Past the first row: it goes to Place, as seen above.)
    await d.press(PadButton.down);
    await d.everyRow();
    await d.backOut();
    expect(r.category.id, 'platforms', reason: 'the page never left');
  }
  // Over a pit in a yard: put down by A, brought level with the floor by A
  // on its row; hung in a frame it cannot be, and the page says why.
  c.load(
    const RoomDesign(
      name: 'Yard',
      width: 30,
      depth: 30,
      openSky: true,
      pits: [RoomPit(id: 'pit1', x: 8, z: 8, width: 14, depth: 14, deep: 5)],
    ),
  );
  c.holdPlatform(PlatformMade.stone);
  r.goCategory(roomCategories.indexWhere((e) => e.id == 'place'));
  c
    ..cursorX = 13
    ..cursorZ = 13;
  await tester.pump();
  await d.press(PadButton.south, 2);
  final over = c.design.objects.single;
  expect(over.platform, isNotNull, reason: 'A puts it down over the pit');
  r.goCategory(page);
  await tester.pump();
  await d.reach();
  Future<void> goTo(String key) async {
    for (var i = 0; i < 60; i++) {
      await d.press(PadButton.up);
    }
    for (var i = 0; i < 60 && d.cursor.$2 != key; i++) {
      await d.press(PadButton.down);
    }
    expect(d.cursor.$2, key, reason: 'the row $key is reached');
  }

  await goTo('platformLevel');
  await d.press(PadButton.south, 2);
  expect(c.design.objects.single.platform!.top, 0);
  await goTo('platform:top');
  for (var i = 0; i < 10; i++) {
    await d.press(PadButton.left);
  }
  expect(c.design.objects.single.platform!.top, lessThan(0));
  await goTo('platformKind');
  final low = c.design;
  final kinds = PlatformKind.values;
  // (Round to Swing: the page keeps it as it was, and says why.)
  c.set(
    changePlatform(
      low,
      over.id,
      low.objects.single.platform!.moving(
        kinds[kinds.indexOf(PlatformKind.swing) - 1],
      ),
    ).$1!,
  );
  await tester.pump();
  final before2 = c.design;
  await d.press(PadButton.right);
  await tester.pump(const Duration(milliseconds: 300));
  expect(c.design, before2, reason: 'no frame over the pit');
  expect(find.textContaining(platformFramePit), findsWidgets);
}

/// Logic with the pad: pick the switch, Link to points the cursor (the
/// d-pad moves it, A links the lamp, A again unlinks, B is done), its
/// action steps; pick the chest, put coins in and count them; pick the
/// note and type its text on the pad keyboard.
Future<void> _roomLogic(WidgetTester tester, RoomHomeState r, _Driver d) async {
  var room = const RoomDesign(name: 'Pad logic', width: 10, depth: 8);
  for (final (type, x, z) in const [
    ('floorLamp', 6, 1),
    ('lgSwitch', 3, 0),
    ('crate', 7, 5),
    ('lgNote', 4, 6),
  ]) {
    room = placeObject(room, type, x, z, 0).$1!;
  }
  final c = r.ctl..load(room);
  await tester.pump();
  Future<void> goTo(String key) async {
    for (var i = 0; i < 40; i++) {
      await d.press(PadButton.up);
    }
    for (var i = 0; i < 40 && d.cursor.$2 != key; i++) {
      await d.press(PadButton.down);
    }
    expect(d.cursor.$2, key, reason: 'the row $key is reached');
  }

  Future<void> pick(String name) async {
    await goTo('logic:pick');
    for (var i = 0; i < 10; i++) {
      if ((d.row! as ChoiceRow).value == name) break;
      await d.press(PadButton.right);
    }
    expect((d.row! as ChoiceRow).value, name);
  }

  await pick('Wall switch');
  expect(c.picked, 'lgSwitch1');
  await goTo('link');
  await d.press(PadButton.south, 2);
  expect(r.pointing, isTrue, reason: 'A on Link to points');
  expect(padScopes, isNotEmpty);
  // The d-pad walks the cursor from the switch to the lamp.
  final (up, right) = r.cam.gridAxes;
  final steps = <(int, int), PadButton>{
    up: PadButton.up,
    (-up.$1, -up.$2): PadButton.down,
    right: PadButton.right,
    (-right.$1, -right.$2): PadButton.left,
  };
  for (var i = 0; i < 20 && c.thingHere != 'floorLamp1'; i++) {
    final dx = (6 - c.cursorX).sign, dz = (1 - c.cursorZ).sign;
    final was = (c.cursorX, c.cursorZ);
    await d.press(dx != 0 ? steps[(dx, 0)]! : steps[(0, dz)]!);
    expect((c.cursorX, c.cursorZ), isNot(was), reason: 'the d-pad moves it');
  }
  expect(c.thingHere, 'floorLamp1');
  await d.press(PadButton.south, 2);
  expect(c.design.object('lgSwitch1')!.links, [const RoomLink('floorLamp1')]);
  await d.press(PadButton.south, 2);
  expect(c.design.object('lgSwitch1')!.links, isEmpty, reason: 'A unlinks');
  await d.press(PadButton.south, 2);
  await d.press(PadButton.east, 2);
  expect(r.pointing, isFalse, reason: 'B is done');
  expect(padScopes, isEmpty);
  expect(c.design.object('lgSwitch1')!.links, hasLength(1));
  // The link's action steps with left and right.
  await goTo('act:floorLamp1');
  await d.press(PadButton.right, 2);
  expect(c.design.object('lgSwitch1')!.links.single.action, 'on');
  // The chest: coins in, two of them.
  await pick('Crate');
  await goTo('put');
  await d.press(PadButton.south, 2);
  expect(r.panelNav.layer, isA<GridLayer>());
  await d.press(PadButton.south, 3);
  expect(c.design.object('crate1')!.contents.single.name, 'Coins');
  await goTo('count:coins');
  await d.press(PadButton.right, 2);
  expect(c.design.object('crate1')!.contents.single.count, 2);
  // The note: typed on the pad keyboard.
  await pick('Note');
  await goTo('text');
  await d.press(PadButton.south, 8);
  expect(padScopes, isNotEmpty, reason: 'the pad keyboard is up');
  await d.press(PadButton.south, 2);
  await d.press(PadButton.start, 40);
  expect(padScopes, isEmpty);
  expect(c.design.object('lgNote1')!.text, isNotNull, reason: 'typed');
  expect(r.category.id, 'logic');
}
