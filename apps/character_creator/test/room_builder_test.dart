// The Room Creator's room builder worker (rooms/room_builder.dart): a
// terrain area built in the worker comes back the same as built here,
// brush dab after brush dab (its caches carry over).
import 'package:character_creator/src/rooms/room_builder.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

String _summary(RoomModel m) {
  final b = StringBuffer();
  for (final p in m.root.all) {
    b.write('${p.name}:${p.mesh?.triangleCount ?? 0}:${p.layer};');
  }
  for (final e in m.textures.entries) {
    var h = 0;
    for (final v in e.value.$2) {
      h = (h * 31 + v) & 0x3FFFFFFF;
    }
    b.write('${e.key}=$h;');
  }
  return b.toString();
}

void main() {
  test('the worker builds what the UI thread would', () async {
    RoomBuilder.useWorker = true;
    final c = RoomController(
      const RoomDesign(
        name: 'Worker',
        width: 40,
        depth: 40,
        floor: 'grass',
        outdoor: true,
      ),
    )..makeTerrain();
    c.setTool(tool: TerrainTool.raise, size: 5, strength: 8);
    c.sculptAt(-3, -2);
    c.setTool(tool: TerrainTool.paint, size: 3, strength: 8, ground: 'phDirt');
    c.sculptAt(2, 3);
    final first = await RoomBuilder.instance.build(c.design);
    expect(_summary(first), _summary(buildRoomModel(c.design)));
    // (A second dab: the worker's warm build still matches.)
    c.sculptAt(4, 3, stroke: true);
    final second = await RoomBuilder.instance.build(c.design);
    expect(_summary(second), _summary(buildRoomModel(c.design)));
    expect(_summary(second), isNot(_summary(first)));
    expect(second.design, c.design);
    expect(RoomBuilder.instance.workerBuilds, 2);
  });
}
