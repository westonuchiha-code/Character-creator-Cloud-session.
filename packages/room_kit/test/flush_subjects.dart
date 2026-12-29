// What the flush-surface check draws for rooms (test/flush_test.dart,
// tool/flush_*): every catalogue object in each of its shapes (shut and
// open), room shells with each kind of opening (the finishes taken in
// turn), and the ready-made rooms. A new object, finish or sample is in
// it by itself.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:room_kit/room_kit.dart';

/// One thing to check: its scene, what to frame, what to do per view.
class FlushSubject {
  FlushSubject(
    this.name,
    this.scene,
    this.subject, {
    this.prepare,
    this.dispose,
  });
  final String name;
  final Scene scene;
  final Node subject;
  final void Function(Camera cam)? prepare;
  final void Function()? dispose;
}

Scene flushScene() => Scene(
  sky: 0x00000000,
  ambient: 0xFF6A6C74,
  sunDirection: Vector3(-0.3, -1, -0.5),
  sunColor: 0xFFE8E2D6,
  fogNear: 60,
  fogFar: 90,
);

/// Every object type in each shape it takes, and in each of its clear
/// colourways (their insides show: `obj:<id>@<colourway>`).
List<FlushSubject> objectSubjects() => [
  for (final t in roomObjects) ...[
    for (final open in [false, if (t.tags.container != null) true])
      () {
        final n = objectNode(t, state: {'on': true, 'open': open});
        return FlushSubject(
          'obj:${t.id}${open ? ':open' : ''}',
          flushScene()..root.add(n),
          n,
        );
      }(),
    for (final w in colourwaysOf(t))
      if (w.isClear)
        () {
          final n = objectNode(t, state: {'on': true}, colourway: w.id);
          return FlushSubject(
            'obj:${t.id}@${w.id}',
            flushScene()..root.add(n),
            n,
          );
        }(),
  ],
];

/// The shells to check: (name, design).
List<(String, RoomDesign)> shellDesigns() {
  final floors = [
    for (final f in roomFinishes)
      if (f.uses.contains(FinishUse.floor)) f.id,
  ];
  final walls = [
    for (final f in roomFinishes)
      if (f.uses.contains(FinishUse.walls)) f.id,
  ];
  final ceilings = [
    for (final f in roomFinishes)
      if (f.uses.contains(FinishUse.ceiling)) f.id,
  ];
  RoomOpening door(
    RoomWall w, {
    bool open = false,
    bool swingIn = true,
    bool hingeLeft = true,
  }) => RoomOpening(
    id: 'd${w.name}',
    kind: OpeningKind.door,
    wall: w,
    at: 2,
    open: open,
    swingIn: swingIn,
    hingeLeft: hingeLeft,
  );
  RoomOpening window(RoomWall w, {int width = 2, int at = 5}) => RoomOpening(
    id: 'w${w.name}',
    kind: OpeningKind.window,
    wall: w,
    at: at,
    width: width,
  );
  final variants = <(String, List<RoomOpening>)>[
    ('plain', []),
    ('start', startRoom.openings),
    ('doorOpenIn', [door(RoomWall.back, open: true)]),
    (
      'doorOpenOut',
      [door(RoomWall.back, open: true, swingIn: false, hingeLeft: false)],
    ),
    ('windows', [for (final w in RoomWall.values) window(w)]),
    ('wideWindow', [window(RoomWall.left, width: 4, at: 1)]),
    ('doorsAround', [for (final w in RoomWall.values) door(w)]),
    // Every door and window style: shut on the back wall, open (a
    // shutter half up) on the left. (The tall windows need a higher room:
    // below, so the pairs here stay as they were.)
    for (final s in openingStyles.where((s) => s.tall == null))
      (
        s.id,
        [
          RoomOpening.of('a${s.id}', s, RoomWall.back, 2),
          RoomOpening.of(
            'b${s.id}',
            s,
            RoomWall.left,
            1,
          ).copyWith(open: s.hinged, lift: s.roll ? 0.5 : 0),
        ],
      ),
  ];
  final n = math.max(variants.length, math.max(walls.length, floors.length));
  return [
    for (var i = 0; i < n; i++)
      () {
        final (name, openings) = variants[i % variants.length];
        final f = floors[i % floors.length],
            w = walls[i % walls.length],
            c = ceilings[i % ceilings.length];
        return (
          'shell:$name:$w',
          RoomDesign(
            name: name,
            floor: f,
            walls: w,
            ceiling: c,
            openings: openings,
          ),
        );
      }(),
    for (final (i, s) in openingStyles.where((s) => s.tall != null).indexed)
      for (final (j, w) in const [
        'cream',
        'brick',
        'dgRuinBlocks',
        'stripes',
      ].indexed)
        (
          'shell:${s.id}:$w',
          repairRoom(
            RoomDesign(
              name: s.id,
              height: const [4.0, 5.2, 6.4, 8.0][j],
              floor: floors[(i * 4 + j) % floors.length],
              walls: w,
              openings: [
                RoomOpening.of('a', s, RoomWall.back, 2),
                RoomOpening.of('b', s, RoomWall.left, 1).copyWith(
                  tall: () => 3.2,
                  glass: () => windowGlass[(i * 4 + j) % windowGlass.length].$1,
                ),
              ],
            ),
          ),
        ),
    // Bigger spaces: an L (inner corners, a door and a window on the
    // inner walls), a fenced yard with a gateway, a deck with stairs and
    // a ramp (each in a finish of its own).
    (
      'shell:lshape:white',
      RoomDesign(
        name: 'lshape',
        width: 12,
        depth: 10,
        walls: 'white',
        cut: {
          for (var x = 6; x < 12; x++)
            for (var z = 5; z < 10; z++) (x, z),
        },
        openings: const [
          RoomOpening(
            id: 'd',
            kind: OpeningKind.door,
            wall: RoomWall.front,
            line: 5,
            at: 8,
          ),
          RoomOpening(
            id: 'w',
            kind: OpeningKind.window,
            wall: RoomWall.right,
            line: 6,
            at: 6,
          ),
        ],
      ),
    ),
    (
      'shell:fence:hedge',
      const RoomDesign(
        name: 'fence',
        floor: 'grass',
        walls: 'hedge',
        outdoor: true,
        fence: 1.2,
        openings: [
          RoomOpening(
            id: 'g',
            kind: OpeningKind.door,
            wall: RoomWall.back,
            at: 3,
            width: 3,
          ),
        ],
      ),
    ),
    (
      'shell:deck:brick',
      const RoomDesign(
        name: 'deck',
        width: 14,
        depth: 14,
        height: 4.6,
        floor: 'paving',
        walls: 'brick',
        decks: [
          RoomDeck(
            id: 'k',
            x: 0,
            z: 0,
            width: 14,
            depth: 4,
            height: 2.4,
            stairs: [
              RoomStair(id: 's', side: RoomWall.front, at: 2, width: 2),
              RoomStair(id: 'r', ramp: true, side: RoomWall.front, at: 9),
            ],
          ),
        ],
      ),
    ),
  ];
}

Future<FlushSubject> roomSubject(String name, RoomDesign d) async {
  final v = await instantiateRoom(buildRoomModel(d));
  final scene = flushScene()..root.add(v.root);
  return FlushSubject(
    name,
    scene,
    v.root,
    prepare: (cam) => v.cutaway(cam.forward),
    dispose: v.dispose,
  );
}

/// Shells, then the ready-made rooms.
Future<List<FlushSubject>> roomSubjects() async => [
  for (final (name, d) in shellDesigns()) await roomSubject(name, d),
  for (final d in roomSamples) await roomSubject('room:${d.name}', d),
];

/// [s] checked from every view (rooms only from above).
FlushResult checkSubject(FlushSubject s, {Renderer? renderer, int? size}) {
  final room = s.name.startsWith('shell:') || s.name.startsWith('room:');
  final r = flushCheck(
    s.name,
    s.scene,
    subject: s.subject,
    views: flushViews(pitches: flushRoomPitches),
    size: size ?? (room ? 160 : 128),
    prepare: s.prepare,
    renderer: renderer,
  );
  if (!s.name.startsWith('room:')) {
    r.coplanar = coplanarLayers(s.subject).values.fold(0.0, (a, b) => a + b);
  }
  return r;
}
