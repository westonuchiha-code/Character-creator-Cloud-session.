exec(open('/tmp/claude-0/s/954265419635/scratchpad/s2.py').read().split("edit('lib/src/design.dart'")[0])
A='../../apps/character_creator/'
edit(A+'MANUAL.md',[("- **Wall details** (Surfaces, any indoor room):\n","""- **Light** (Surfaces, any indoor room), all in percent of what it was:
  - **Room light** (10 to 100%): the light the room has without its lamps.
    At 100% the floor is already fully lit and lamps hardly show; turn it
    down and they make pools of light.
  - **Lamp brightness** (10 to 300%) and **Lamp reach** (30 to 300%):
    every lamp in the room. In a small room, less reach keeps the light
    round each lamp instead of washing over every wall.
- **Wall details** (Surfaces, any indoor room):
""")])
s=open(A+'EXPORTS.md').read()
i=s.index("| `wallTrim` | Indoors"); j=s.index("\n",i)
row=s[i:j]
edit(A+'EXPORTS.md',[(row,row+"\n| `lamps` | Indoors, only when set: `brightness` (0.1-3) and `reach` (0.3-3), times each lamp's own, and `daylight` (0.1-1), the room's own light (each 1 when left out). In the `.glb` the room's own light is baked into `COLOR_0`; indoor lamps are not baked, so a game can switch them: each lamp's `logic.light` has its `range` and `power` as they are in this room (already multiplied). The room's extras have `lamps` and, with less daylight, `light`: `ambient`, `sun`, `sunDirection`, and `onThings`, whose `multiply` is what to multiply the colours of characters and things a game adds by, so they are as dim as the room |")])
edit('../../LOG.md',[("- 2026-12-29 (Room Creator, `school-rooms`, step 4 of 5)","""- 2026-12-29 (Room Creator, `school-rooms`, step 5 of 5): an indoor room's lamp brightness, lamp reach and its own light. The washed-out look came mostly from the room's own daylight, which alone lights the floor fully, so that can be turned down too; it is baked into the .glb, items placed in the room dim with it, and Clip Studio's rooms are lit the same.
- 2026-12-29 (Room Creator, `school-rooms`, step 4 of 5)""")])
edit(A+'test/room_every_row_8_test.dart',[("""      const RoomDesign(
        name: 'Wall details',""","""      const RoomDesign(
        name: 'Wall details',
        lamps: RoomLamps(daylight: 0.5, brightness: 1.5, reach: 0.6),""")])
edit('test/room_lamps_test.dart',[("  test('a plain room says none of it","""  test('an item in the room dims with it', () {
    final json = ItemKit.startOf(itemFamilies.first).toJson();
    final type = itemTypeFor(json)!;
    int brightest(RoomLamps l) {
      final (d, why) = placeObject(
        RoomDesign(name: 'Items', lamps: l),
        type,
        4,
        4,
        from: PlacedObject(id: '', type: type, x: 4, z: 4, item: json),
      );
      expect(why, isNull);
      var most = 0;
      for (final p in buildRoomModel(d!).root.all) {
        if (!p.material.startsWith('item')) continue;
        final m = p.mesh!;
        for (var i = 0; i < m.vertexCount; i++) {
          final c = m.colors?[i] ?? 0xFFFFFFFF;
          most = c & 0xFF > most ? c & 0xFF : most;
        }
      }
      return most;
    }

    expect(brightest(RoomLamps.standard), 255);
    expect(brightest(low), lessThan(130));
  });

  test('a plain room says none of it"""),
("import 'package:room_kit/room_kit.dart';","import 'package:item_kit/item_kit.dart';\nimport 'package:room_kit/room_kit.dart';")])
if bad:
    for b in bad: print(b)
else:
    for p,t in ALL.items(): open(p,'w').write(t)
    print('ok')
