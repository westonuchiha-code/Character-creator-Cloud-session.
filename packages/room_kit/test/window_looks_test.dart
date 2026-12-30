// A building's window looks (window_looks.dart): saved and read back, one
// number to a window however it curves, and all of it in the exported .glb.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _house = AreaBuilding(id: 'b', x: 20, z: 20, width: 18, depth: 16);

Map _glb(AreaBuilding b) {
  final bytes = exportRoomGlb(
    RoomDesign(
      name: 'windows',
      width: 60,
      depth: 60,
      floor: 'phGrass',
      outdoor: true,
      buildings: [b],
    ),
  );
  final n = bytes.buffer
      .asByteData(bytes.offsetInBytes)
      .getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(bytes.sublist(20, 20 + n))) as Map;
}

Map? _node(Map j, String end) => (j['nodes'] as List)
    .cast<Map>()
    .where((n) => '${n['name']}'.endsWith(end))
    .firstOrNull;

Map _material(Map j, Map node) {
  final mesh = (j['meshes'] as List)[node['mesh'] as int] as Map;
  final prim = (mesh['primitives'] as List).single as Map;
  expect((prim['attributes'] as Map).keys, contains('COLOR_0'));
  return (j['materials'] as List)[prim['material'] as int] as Map;
}

void main() {
  test('saved, read back, and left out when plain', () {
    expect(_house.toJson().containsKey('windows'), isFalse);
    final b = _house.copyWith(
      windows: const BuildingWindows(
        looks: [WindowLook.curtains, WindowLook.dirty],
        cloth: 0xFF884444,
        share: 0.5,
        picks: {
          2: WindowPick(look: WindowLook.blinds, lit: true, boards: true),
        },
      ),
    );
    final back = AreaBuilding.fromJson(jsonDecode(jsonEncode(b.toJson())));
    expect(back, b);
    expect(back.hashCode, b.hashCode);
    expect(b, isNot(_house));
    // (Bad data falls back.)
    final bad = BuildingWindows.fromJson(const {
      'looks': ['no', 'glass', 'glass'],
      'share': 9,
      'picks': {
        '-1': {},
        'x': 1,
        '3': {'look': 'no'},
      },
    });
    expect(bad.looks, [WindowLook.glass]);
    expect(bad.share, 1);
    expect(bad.picks, isEmpty);
  });

  test('every window has one number, on every form', () {
    for (final form in BuildingForm.values) {
      final b = _house.copyWith(form: form, ground: GroundFloor.shop);
      final panes = buildingPanes(b);
      expect(
        [for (final p in panes) p.n],
        [for (var i = 0; i < panes.length; i++) i],
        reason: form.name,
      );
      if (form != BuildingForm.walled) {
        expect(panes, isNotEmpty, reason: form.name);
      }
      // (The same whatever its looks are.)
      final other = buildingPanes(
        b.copyWith(
          windows: const BuildingWindows(picks: {1: WindowPick(boards: true)}),
        ),
      );
      expect(other.length, panes.length, reason: form.name);
    }
  });

  test('in the exported file on every form, day and lit', () {
    for (final form in BuildingForm.values) {
      if (form == BuildingForm.walled) continue;
      for (final lit in const [false, true]) {
        final j = _glb(
          _house.copyWith(
            form: form,
            lit: lit,
            windows: const BuildingWindows(
              looks: [WindowLook.curtains],
              share: 1,
              picks: {0: WindowPick(lit: false)},
            ),
          ),
        );
        final why = '${form.name} $lit';
        final day = _node(j, '_panes')!, night = _node(j, '_panes_lit')!;
        expect(_material(j, day)['name'], windowPanesMaterial, reason: why);
        expect(
          _material(j, night)['name'],
          windowPanesLitMaterial,
          reason: why,
        );
        expect((day['extras'] as Map)['litWhen'], isFalse);
        expect((night['extras'] as Map)['litWhen'], isTrue);
        // (The one window never lit; no painted rooms, no old glass.)
        expect(_node(j, '_panes_dark'), isNotNull, reason: why);
        expect(_node(j, '_windows'), isNull, reason: why);
      }
    }
  });

  test('boards are planks in the file; plain buildings have none of it', () {
    final plain = _glb(_house);
    expect(_node(plain, '_panes'), isNull);
    expect(_node(plain, '_building_boards_FF6E5A48'), isNull);
    final j = _glb(
      _house.copyWith(
        windows: const BuildingWindows(picks: {0: WindowPick(boards: true)}),
      ),
    );
    expect(
      (j['nodes'] as List).where(
        (n) => '${(n as Map)['name']}'.contains('boards'),
      ),
      isNotEmpty,
    );
    // (The other windows are as they were.)
    expect(_node(j, '_windows'), isNotNull);
  });

  test('a room\'s own windows: saved, and in the file day and night', () {
    for (final style in [
      null,
      for (final s in openingStyles)
        if (s.kind == OpeningKind.window) s.id,
    ]) {
      for (final look in WindowLook.values) {
        final d = RoomDesign(
          name: 'inside',
          width: 14,
          depth: 10,
          openings: [
            RoomOpening(
              id: 'w',
              kind: OpeningKind.window,
              wall: RoomWall.back,
              at: 4,
              width: openingStyle(style)?.cells ?? 5,
              style: style,
              pane: InsideWindow(look, cloth: 0xFF884444, boards: true),
            ),
          ],
        );
        final o = d.openings.single;
        expect(RoomOpening.fromJson(jsonDecode(jsonEncode(o.toJson()))), o);
        final bytes = exportRoomGlb(d);
        final n = bytes.buffer
            .asByteData(bytes.offsetInBytes)
            .getUint32(12, Endian.little);
        final j = jsonDecode(utf8.decode(bytes.sublist(20, 20 + n))) as Map;
        final why = '$style ${look.name}';
        final cloth = look == WindowLook.curtains || look == WindowLook.blinds;
        // (Glass blocks have no panes: only cloth and boards on them.)
        if (style != 'glassBlock' || cloth) {
          final part = cloth ? 'cloth' : 'pane';
          final day = _node(j, 'window_w_${part}_day')!;
          final night = _node(j, 'window_w_${part}_night')!;
          expect((day['extras'] as Map)['shownAt'], 'day', reason: why);
          expect((night['extras'] as Map)['shownAt'], 'night', reason: why);
          expect((night['extras'] as Map)['visible'], isFalse, reason: why);
          expect(_material(j, night)['name'], windowPanesMaterial);
        }
        expect(_node(j, 'window_w_glass'), isNull, reason: why);
        expect(
          (j['nodes'] as List).any(
            (n) => '${(n as Map)['name']}'.startsWith('window_w_boards'),
          ),
          isTrue,
          reason: why,
        );
      }
    }
    const plain = RoomOpening(
      id: 'w',
      kind: OpeningKind.window,
      wall: RoomWall.back,
      at: 4,
    );
    expect(plain.toJson().containsKey('pane'), isFalse);
  });

  test('a shop front is lit in one colour', () {
    const b = AreaBuilding(
      id: 'b',
      x: 20,
      z: 20,
      width: 24,
      depth: 14,
      form: BuildingForm.rounded,
      ground: GroundFloor.shop,
      floors: 1,
      windows: BuildingWindows(looks: [WindowLook.glow], share: 1),
    );
    const d = RoomDesign(
      name: 'shop',
      width: 70,
      depth: 60,
      floor: 'phGrass',
      outdoor: true,
      buildings: [b],
    );
    final colours = <int>{};
    void walk(RoomPart p) {
      if (p.name.endsWith('_panes_lit')) colours.addAll(p.mesh!.colors!);
      p.children.forEach(walk);
    }

    walk(buildRoomModel(d).root);
    expect(colours, hasLength(1));
  });
}
