exec(open('/tmp/claude-0/s/954265419635/scratchpad/s2.py').read().split("edit('lib/src/design.dart'")[0])
edit('lib/src/room_items.dart',[
("RoomPart roomItemPart(PlacedObject o, RoomObjectType t, ItemModel m) {","""/// ([shade]: its colours times this, in a room with less light of its own
/// ([RoomLamps.daylight]): an item's light is in its page, so nothing
/// else would dim it.)
RoomPart roomItemPart(
  PlacedObject o,
  RoomObjectType t,
  ItemModel m, {
  int? shade,
}) {
  Mesh dimmed(Mesh m) {
    if (shade == null) return m;
    int by(int c) {
      int ch(int s) => (c >> s & 255) * (shade >> s & 255) ~/ 255;
      return c & 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
    }

    return Mesh(
      positions: m.positions,
      normals: m.normals,
      uvs: m.uvs,
      indices: m.indices,
      sortOffsets: m.sortOffsets,
      colors: Uint32List.fromList([
        for (var i = 0; i < m.vertexCount; i++) by(m.colors?[i] ?? 0xFFFFFFFF),
      ]),
    );
  }
"""),
("              mesh: p.mesh,\n              material: itemMaterial(p.surf, o.id),\n              position: at + shift,","              mesh: p.surf == Surf.solid ? dimmed(p.mesh) : p.mesh,\n              material: itemMaterial(p.surf, o.id),\n              position: at + shift,"),
("import 'dart:math' as math;\n","import 'dart:math' as math;\nimport 'dart:typed_data';\n"),
])
edit('lib/src/build.dart',[("? roomItemPart(o, t, item)","""? roomItemPart(
                  o,
                  t,
                  item,
                  shade: d.outdoor || d.lamps.daylight == 1
                      ? null
                      : colourFromHex(thingLightJson(d)['multiply']),
                )""")])
if bad:
    for b in bad: print(b)
else:
    for p,t in ALL.items(): open(p,'w').write(t)
    print('ok')
