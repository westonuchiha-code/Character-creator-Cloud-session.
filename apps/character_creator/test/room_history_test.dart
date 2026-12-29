import 'dart:typed_data';

import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_history.dart';
import 'package:character_creator/src/saved_library.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// The steps to undo of a world: kept small, and brought back exactly.
void main() {
  RoomDesign world() {
    final d = RoomDesign(
      name: 'W',
      width: 900,
      depth: 700,
      floor: 'phGrass',
      outdoor: true,
    );
    return d.copyWith(
      terrain: () => terrainFrom(
        d,
        (x, z) => x / 40,
        (x, z) => x > 50 ? 'phDirt' : 'phGrass',
      ),
    );
  }

  test('strokes, paint and other changes undone and redone one by one', () {
    final c = RoomController(world());
    final seen = <RoomDesign>[c.design];
    void step(void Function() change) {
      change();
      expect(c.design == seen.last, isFalse);
      seen.add(c.design);
    }

    c.terrainTool = TerrainTool.raise;
    step(() {
      // (One stroke of three dabs: one step.)
      expect(c.sculptAt(10, 10), isTrue);
      expect(c.sculptAt(14, 10, stroke: true), isTrue);
      expect(c.sculptAt(60, 30, stroke: true), isTrue);
      c.endStroke();
    });
    step(() => c.set(c.design.copyWith(name: 'Named')));
    step(() {
      c.terrainTool = TerrainTool.paint;
      c.paintGround = 'phDirt';
      expect(c.sculptAt(-100, -90), isTrue);
      c.endStroke();
    });
    step(() {
      // (A ground that was not there: another set of layers.)
      c.paintGround = 'phLitter';
      expect(c.sculptAt(-60, 90), isTrue);
      c.endStroke();
    });
    step(() => c.set(c.design.copyWith(width: 860)));
    for (var turn = 0; turn < 2; turn++) {
      for (var k = seen.length - 2; k >= 0; k--) {
        c.undo();
        expect(c.design, seen[k], reason: 'undone to $k');
      }
      expect(c.canUndo, isFalse);
      for (var k = 1; k < seen.length; k++) {
        c.redo();
        expect(c.design, seen[k], reason: 'redone to $k');
      }
      expect(c.canRedo, isFalse);
    }
  });

  test('a dab costs what it changed; too much held lets the oldest go', () {
    final a = world().terrain!;
    final b = a.brush(TerrainTool.raise, 100, 100, 8, 5)!;
    final p = TerrainPatch.between(a, b)!;
    expect(p.bytes, lessThan(20 * 20 * 5 + 1));
    expect(p.on(b), a);
    expect(TerrainPatch.between(b, a)!.on(a), b);

    final d = world();
    final steps = RoomSteps(100, room: 3 << 20);
    for (var k = 0; k < 12; k++) {
      // (The whole land another height: each step the whole of it.)
      final h = Float32List.fromList([
        for (final v in a.heights) v + k.toDouble(),
      ]);
      steps.add(
        d.copyWith(
          terrain: () => RoomTerrain(
            nx: a.nx,
            nz: a.nz,
            heights: h,
            grounds: a.grounds,
            paint: a.paint,
          ),
        ),
        SaveSlot(),
      );
    }
    expect(steps.bytes, lessThan(3 << 20));
    expect(steps.length, inInclusiveRange(2, 6));
  });
}
