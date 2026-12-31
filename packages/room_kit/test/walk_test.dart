// Walk mode's rules: where a person stands (the floor, up the stairs and
// the ramp to a deck, kept off walls, furniture and the deck's edge), what
// using a thing does (doors, lamps, switches with links, chests, notes,
// rides), where a ride's sitter goes as it turns, and a person drawn in
// the room's sort.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// Walks [m] from ([x], [z], [y]) along ([dx], [dz]) in [n] steps.
(double, double, double) _walk(
  WalkMap m,
  (double, double, double) p,
  double dx,
  double dz,
  int n,
) {
  var (x, z, y) = p;
  for (var i = 0; i < n; i++) {
    (x, z, y) = m.move(x, z, y, dx, dz);
  }
  return (x, z, y);
}

RoomDesign _logicRoom() {
  var d = const RoomDesign(
    name: 'Logic',
    width: 10,
    depth: 8,
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.left,
        at: 3,
      ),
      RoomOpening(
        id: 'door2',
        kind: OpeningKind.door,
        wall: RoomWall.right,
        at: 3,
        locked: true,
      ),
    ],
  );
  for (final (type, x, z) in const [
    ('floorLamp', 6, 1),
    ('lgSwitch', 3, 0),
    ('crate', 7, 5),
    ('lgNote', 4, 6),
    ('lgKey', 2, 6),
    ('chair', 5, 4),
  ]) {
    d = placeObject(d, type, x, z, 0).$1!;
  }
  d = toggleLink(d, 'lgSwitch1', 'floorLamp1').$1!;
  d = toggleLink(d, 'lgKey1', 'door2').$1!;
  d = addItem(d, 'crate1', RoomItem.named('coins', 3)).$1!;
  d = setText(d, 'lgNote1', 'Back at six');
  return d;
}

void main() {
  test('the floor plan, walls and furniture stop a person', () {
    final d = skaterBedroomSample;
    final m = WalkMap(d);
    final s = m.start();
    expect(m.fits(s.$1, s.$2, s.$3), isTrue);
    expect(s.$3, 0);
    // Walking at the left wall for a long way: stopped a radius off it.
    final (x, _, _) = _walk(m, s, -0.1, 0, 60);
    expect(x, closeTo(-d.widthM / 2 + WalkMap.radius, 0.09));
    // Nobody stands inside the bed (cells 0-3 x 0-4: its footprint).
    final bed = d.objects.firstWhere((o) => o.type == 'skBed');
    for (final (cx, cz) in objectCells(bed)) {
      final (px, pz) = d.cellCentre(cx, cz);
      expect(m.fits(px, pz, 0), isFalse, reason: 'bed cell $cx,$cz');
    }
    // A rug is walked over (where nothing stands on it).
    final rug = d.objects.firstWhere((o) => o.type == 'skRug');
    final free = objectCells(rug).where(
      (c) => !d.objects.any(
        (o) =>
            o != rug &&
            WalkMap.blocks(roomObjectType(o.type)!) &&
            objectCells(o).contains(c),
      ),
    );
    expect(free, isNotEmpty);
    final (rx, rz) = d.cellCentre(free.first.$1, free.first.$2);
    expect(m.standAt(rx, rz, 0), 0);
    // Walking anywhere for a long time never leaves the floor or ends up
    // inside furniture.
    var p = s;
    final rnd = math.Random(4);
    for (var i = 0; i < 600; i++) {
      final a = rnd.nextDouble() * 2 * math.pi;
      p = m.move(p.$1, p.$2, p.$3, math.cos(a) * 0.12, math.sin(a) * 0.12);
      expect(m.fits(p.$1, p.$2, p.$3), isTrue, reason: 'step $i');
    }
  });

  test('up the stairs and the ramp to the deck; its edge stops them', () {
    final d = mezzanineSample;
    final m = WalkMap(d);
    final k = d.decks.single;
    for (final s in k.stairs) {
      final mid = (s.at + s.width / 2) * RoomDesign.cell - d.widthM / 2;
      // (The cell past its foot: the ramp runs nearly to the front wall.)
      final foot =
          (math.min(k.z + k.depth + s.length(k.height), d.depth - 1) + 0.5) *
              RoomDesign.cell -
          d.depthM / 2;
      expect(m.standAt(mid, foot, 0), 0);
      final top = _walk(m, (mid, foot, 0), 0, -0.1, 80);
      expect(top.$3, k.height, reason: '${s.id}: up on the deck');
      final (cx, cz) = m.cellAt(top.$1, top.$2);
      expect(d.deckAt(cx, cz), isNotNull);
      // And back down.
      final down = _walk(m, top, 0, 0.1, 80);
      expect(down.$3, 0, reason: '${s.id}: back down');
    }
    // On the deck, walking off its open edge (not at the stairs): stopped.
    final edge = (k.z + k.depth) * RoomDesign.cell - d.depthM / 2;
    final x = 10 * RoomDesign.cell - d.widthM / 2;
    final on = _walk(m, (x, edge - 1, k.height), 0, 0.1, 40);
    expect(on.$3, k.height);
    expect(on.$2, lessThan(edge - WalkMap.radius + 0.01));
    // Under the deck there is headroom: the floor goes on under it.
    expect(m.surfaces(x, edge - 1), containsAll([0.0, k.height]));
  });

  test(
    'using things: doors, a switch and its lamp, a chest, a note, a key',
    () {
      var d = _logicRoom();
      expect(walkActions(d, 'door1').single.label, 'Open the door');
      var u = useThing(d, 'door1');
      expect(valueOf(u.design, 'door1'), 'open');
      expect(walkActions(u.design, 'door1').single.label, 'Close the door');
      expect(valueOf(useThing(u.design, 'door1').design, 'door1'), 'closed');
      // Locked: it says so and stays shut; the key unlocks it.
      u = useThing(d, 'door2');
      expect(u.say, 'It is locked.');
      expect(u.design, d);
      u = useThing(d, 'lgKey1');
      expect(valueOf(u.design, 'door2'), 'closed');
      expect(u.say, contains('door'));
      // The switch flips and its lamp goes off (it starts on).
      expect(valueOf(d, 'floorLamp1'), 'on');
      u = useThing(d, 'lgSwitch1');
      expect(valueOf(u.design, 'floorLamp1'), 'off');
      expect(u.changed, containsAll(['lgSwitch1', 'floorLamp1']));
      d = u.design;
      expect(
        walkActions(d, 'floorLamp1').single.label,
        'Switch on the floor lamp',
      );
      // The chest opens and says what is in it.
      u = useThing(d, 'crate1');
      expect(valueOf(u.design, 'crate1'), 'open');
      expect(u.say, 'Inside: 3 coins.');
      // The note is read.
      expect(walkActions(d, 'lgNote1').single.verb, 'read');
      expect(useThing(d, 'lgNote1', verb: 'read').say, 'Back at six');
      // A chair is sat on (the app does the sitting).
      expect(walkActions(d, 'chair1').single.verb, 'sit');
      // Only states change.
      expect(
        u.design.objects.map((o) => (o.id, o.x, o.z, o.turn)),
        d.objects.map((o) => (o.id, o.x, o.z, o.turn)),
      );
    },
  );

  test('what is in reach: the thing faced, near enough', () {
    final d = _logicRoom();
    final lamp = d.object('floorLamp1')!;
    final (lx, lz) = d.cellCentre(lamp.x, lamp.z);
    // Standing a cell in front of it (+z), facing it (-z: pi).
    expect(thingInReach(d, lx, lz + 0.6, 0, math.pi), 'floorLamp1');
    expect(thingInReach(d, lx, lz + 2, 0, math.pi), isNot('floorLamp1'));
    expect(thingInReach(d, -1, -0.5, 0, 0), isNull, reason: 'nothing near');
    // At the door, facing the wall.
    final (dx, dz) = d.cellCentre(0, 4);
    expect(thingInReach(d, dx + 0.2, dz, 0, -math.pi / 2), 'door1');
  });

  test('a ride seat goes round with its part', () async {
    var d = const RoomDesign(name: 'Park', width: 18, depth: 18, height: 6);
    d = placeObject(d, 'rdCarousel', 2, 2, 0).$1!;
    final id = d.objects.single.id;
    d = withValue(d, id, 'running');
    expect(walkActions(d, id).map((a) => a.verb), ['ride', 'run']);
    final v = await instantiateRoom(buildRoomModel(d));
    final seats = roomObjectType('rdCarousel')!.tags.seats;
    final kit = roomObjectType('rdCarousel')!.shape();
    for (final t in [0.0, 1.7, 4.2]) {
      v.setRide(id, t);
      final worlds = <String, Matrix4>{};
      v.root.visit(Matrix4.identity(), (n, w) => worlds[n.name] = w.clone());
      for (var i = 0; i < seats.length; i += 3) {
        final s = seats[i];
        final (at, _) = seatPose(d, id, i, t)!;
        // (The part's node: its mesh is moved by minus its pivot.)
        final pivot = kit.moving[s.part]!.pivot;
        final want = worlds['${id}_${s.part}']!.transformed3(
          Vector3(s.x, s.y, s.z) - pivot,
        );
        expect((at - want).length, lessThan(1e-4), reason: 'seat $i at $t');
      }
    }
    // Going round: a seat moves.
    final a = seatPose(d, id, 0, 0)!.$1, b = seatPose(d, id, 0, 3)!.$1;
    expect((a - b).length, greaterThan(0.3));
    v.dispose();
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('a person drawn in the room sort shows in front of the room', () async {
    final d = skaterBedroomSample;
    final v = await instantiateRoom(buildRoomModel(d));
    final scene = Scene(sky: 0)..root.add(v.root);
    Node person() => Node(
      name: 'person',
      mesh: boxMesh(0.42, 1.6, 0.3, split: 2),
      material: Surface(color: 0xFFFF00FF),
      position: Vector3(0.6, 0.8, 0.9),
      sortGroup: 1,
    );
    var p = person();
    scene.root.add(p);
    int wrong() {
      var n = 0;
      for (final (yaw, pitch) in flushViews(pitches: const [-0.35, -0.6])) {
        final cam = Camera(yaw: yaw, pitch: pitch, fov: 50, near: 0.05);
        cam.position = Vector3(0.6, 1.0, 0.9) - cam.forward * 3.2;
        v.cutawayAt(cam.position);
        flushFrame(
          Renderer(),
          scene,
          cam,
          160,
          blame: (shown, nearest) {
            if ((shown.node.name == 'person') !=
                (nearest.node.name == 'person')) {
              n++;
            }
          },
        );
      }
      return n;
    }

    final before = wrong();
    scene.root.children.remove(p);
    p = person();
    joinRoomSort(p);
    scene.root.add(p);
    final after = wrong();
    // ignore: avoid_print
    print(
      'person against the room, wrong pixels: $before before, $after after',
    );
    // (Measured 122 before, 78 after: what is left is where the box
    // stands in the clothes on the floor. Before was 1036, then 380, as
    // the walls' own pieces round a window were put right: how much the
    // joining gains is the walls' doing, so what counts is the result.)
    expect(after, lessThan(100));
    expect(after, lessThan(before));
    v.dispose();
  }, timeout: const Timeout(Duration(minutes: 3)));
}
