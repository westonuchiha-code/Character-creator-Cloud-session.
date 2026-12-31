// The route of the first small piece, drawn from real creator models.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: '.');
const w = 1080.0, ph = 640.0, cap = 118.0, top = 120.0;

void text(
  ui.Canvas c,
  String s,
  double x,
  double y, {
  double size = 30,
  int color = 0xFFF6EFDC,
  bool bold = false,
  double width = 1040,
}) {
  final b =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(
            fontFamily: 'Sheet',
            fontSize: size,
            height: 1.2,
            fontWeight: bold ? ui.FontWeight.bold : ui.FontWeight.normal,
          ),
        )
        ..pushStyle(ui.TextStyle(color: ui.Color(color)))
        ..addText(s);
  c.drawParagraph(
    b.build()..layout(ui.ParagraphConstraints(width: width)),
    ui.Offset(x, y),
  );
}

RoomDesign put(
  RoomDesign d,
  List<(String, int, int, int)> items, {
  Map<String, Object?>? state,
  int level = 0,
}) {
  for (final (t, x, z, r) in items) {
    final (n, why) = placeObject(d, t, x, z, r, state: state, level: level);
    if (n == null) {
      print('${d.name}: $t at $x,$z: $why');
      continue;
    }
    d = n;
  }
  return d;
}

Future<Node> person(
  CharacterDesign d,
  String move,
  double t,
  Vector3 at,
  double yaw, {
  String? wand,
}) async {
  final look = FacetLook.clean;
  final c = await instantiateFacet(
    FacetModel.holding(d.toSpec(), look, right: wand != null),
  );
  if (wand != null)
    attachWeapon(
      c,
      await instantiateWeapon(buildWeaponModel(WeaponDesign(wand))!),
    );
  final rig = Character(
    'human',
    c.root,
    c.joints,
    c.rest,
    c.hipsY,
    liftRef: FacetCharacter.liftRef,
  );
  final m = moveById(move);
  if (m == null) {
    print('no move $move');
  } else {
    restPose(rig);
    buildClip(m, rig).apply(m.duration * t);
    c.animate(0);
  }
  return Node(
    name: 'p',
    position: at,
    rotation: Quaternion.axisAngle(Vector3(0, 1, 0), yaw),
  )..add(c.root);
}

Future<Node> beast(
  String type,
  String preset,
  String clip,
  double t,
  Vector3 at,
  double yaw, [
  double scale = 1,
]) async {
  final k = MonsterKit.of(type)!;
  final d = k.presets.firstWhere(
    (p) => p.name == preset,
    orElse: () => k.presets.first,
  );
  final m = await instantiateMonster(
    buildMonsterModel(MonsterKit.repair(d), FacetLook.clean),
  );
  final c = m.model.clip(clip)!;
  m.pose(clip, c.duration * t);
  return Node(
      name: 'm',
      position: at,
      rotation: Quaternion.axisAngle(Vector3(0, 1, 0), yaw),
    )
    ..scale = Vector3.all(scale)
    ..add(m.root);
}

ui.Offset? project(Camera c, Vector3 p) {
  final v = c.view.transformed3(p);
  if (v.z > -0.05) return null;
  final f = ph / 2 / math.tan(c.fov * math.pi / 360);
  return ui.Offset(w / 2 + v.x / -v.z * f, ph / 2 - v.y / -v.z * f);
}

class Panel {
  Panel(
    this.title,
    this.sub,
    this.room,
    this.yaw,
    this.pitch,
    this.dist,
    this.aim,
    this.people,
    this.path, {
    this.lift = const {},
    this.marks = const [],
  });
  final String title, sub;
  final RoomDesign room;
  final double yaw, pitch, dist;
  final Vector3 aim;
  final Future<List<Node>> Function() people;
  final List<Vector3> path;
  final Map<String, Vector3> lift;
  final List<(String, Vector3)> marks;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('route', () async {
    final l = FontLoader('Sheet');
    for (final p in [
      '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
    ]) {
      if (File(p).existsSync())
        l.addFont(
          Future.value(ByteData.sublistView(File(p).readAsBytesSync())),
        );
    }
    await l.load();
    for (final t in ['spider', 'slime']) {
      print(
        '$t: ${[for (final p in MonsterKit.of(t)!.presets) p.name].join(', ')}',
      );
    }
    final girl = junoDesign,
        friend = castDesigns.firstWhere((d) => d.name == 'Lima'),
        teacher = castDesigns.firstWhere((d) => d.name == 'Malt');
    RoomOpening door(
      String id,
      RoomWall wall,
      int at, {
      bool open = true,
      String style = 'archway',
    }) => RoomOpening(
      id: id,
      kind: OpeningKind.door,
      wall: wall,
      at: at,
      width: 3,
      style: style,
      open: open,
    );
    const on = <String, Object?>{'on': true};

    var bus = RoomDesign(
      name: 'bus',
      width: 30,
      depth: 10,
      height: 3,
      floor: 'pkCarpet',
      walls: 'phLeatherWall',
      ceiling: 'phPaperCeiling',
      openings: [
        for (final (i, x) in [2, 8, 14, 20].indexed)
          RoomOpening(
            id: 'w$i',
            kind: OpeningKind.window,
            wall: RoomWall.back,
            at: x,
            width: 4,
            style: 'slider',
          ),
        door('in', RoomWall.left, 4, style: 'entry'),
      ],
    );
    bus = put(bus, [
      ('hlRunner', 2, 3, 1),
      ('hlRunner', 10, 3, 1),
      ('hlRunner', 18, 3, 1),
    ]);
    bus = put(bus, [
      ('inSofa', 1, 0, 0),
      ('inSofa', 7, 0, 0),
      ('inSofa', 13, 0, 0),
      ('inSofa', 19, 0, 0),
      ('inSofa', 4, 8, 2),
      ('inSofa', 11, 8, 2),
      ('shelf', 25, 0, 0),
      ('shelf', 27, 0, 0),
      ('avCrystalBall', 24, 7, 0),
      ('floorLamp', 17, 8, 0),
      ('floorLamp', 5, 0, 0),
      ('floorLamp', 11, 0, 0),
      ('hlThrone', 27, 4, 3),
    ], state: on);

    var hall = RoomDesign(
      name: 'hall',
      width: 32,
      depth: 20,
      height: 7,
      floor: 'palaceChecker',
      walls: 'dgRuinRose',
      ceiling: 'beams',
      openings: [
        door('in', RoomWall.left, 12),
        door('out', RoomWall.right, 12),
      ],
      decks: const [
        RoomDeck(
          id: 'd1',
          x: 10,
          z: 0,
          width: 12,
          depth: 5,
          height: 1.6,
          solid: true,
          lip: 0,
          stairs: [RoomStair(id: 's1', side: RoomWall.front, at: 4, width: 4)],
        ),
      ],
    );
    hall = put(hall, [
      ('hlRunner', 2, 12, 1),
      ('hlRunner', 22, 12, 1),
      ('dgPillar', 6, 16, 0),
      ('dgPillar', 26, 7, 0),
      ('avBanner', 1, 1, 0),
      ('avBanner', 5, 1, 0),
      ('avBanner', 25, 1, 0),
      ('avBanner', 29, 1, 0),
      ('dwBrazier', 27, 5, 0),
      ('hlUrn', 9, 6, 0),
      ('hlUrn', 22, 6, 0),
      ('avChest', 28, 17, 2),
    ], state: on);
    hall = put(hall, [('hlThrone', 15, 0, 0)], level: 1);

    var course = RoomDesign(
      name: 'course',
      width: 48,
      depth: 14,
      height: 7,
      floor: 'dgRuinMoss',
      walls: 'dgRuinBlocks',
      ceiling: 'beams',
      openings: [],
      decks: const [
        RoomDeck(
          id: 'd1',
          x: 0,
          z: 0,
          width: 8,
          depth: 14,
          height: 2,
          solid: true,
          lip: 0,
        ),
        RoomDeck(
          id: 'd2',
          x: 17,
          z: 0,
          width: 9,
          depth: 14,
          height: 2,
          solid: true,
          lip: 0,
        ),
        RoomDeck(
          id: 'd3',
          x: 39,
          z: 0,
          width: 9,
          depth: 14,
          height: 3,
          solid: true,
          lip: 0,
        ),
      ],
    );
    course = put(course, [
      ('dwPlatform', 9, 5, 0),
      ('dwPlatform', 14, 8, 0),
      ('dwCrumbleTile', 27, 7, 0),
      ('dwCrumbleTile', 30, 5, 0),
      ('dwCrumbleTile', 33, 7, 0),
      ('dwPlatform', 36, 6, 0),
    ], state: on);
    course = put(
      course,
      [
        ('dwPushBlock', 19, 4, 0),
        ('dwPlate', 22, 8, 0),
        ('dwFlameJet', 24, 3, 0),
        ('hlUrn', 1, 1, 0),
        ('avBanner', 4, 1, 0),
        ('avBanner', 44, 1, 0),
        ('avChest', 42, 2, 0),
      ],
      level: 1,
      state: on,
    );

    var cls = RoomDesign(
      name: 'class',
      width: 24,
      depth: 16,
      height: 4.5,
      floor: 'phBoardFloor',
      walls: 'dgSewerGrape',
      ceiling: 'beams',
      openings: [
        door('in', RoomWall.left, 11),
        door('out', RoomWall.right, 11),
      ],
    );
    cls = put(cls, [
      ('shelf', 0, 0, 0),
      ('shelf', 2, 0, 0),
      ('shelf', 20, 0, 0),
      ('shelf', 22, 0, 0),
      ('avCrystalBall', 7, 1, 0),
      ('avCrystalBall', 16, 1, 0),
      ('desk', 1, 5, 1),
      ('desk', 1, 9 - 1, 1),
      ('desk', 20, 5, 3),
      ('desk', 20, 8, 3),
      ('dwWarpPlate', 11, 7, 0),
      ('avBanner', 9, 1, 0),
      ('avBanner', 13, 1, 0),
      ('dwBrazier', 5, 1, 0),
      ('dwBrazier', 17, 2, 0),
    ], state: on);

    var fight = RoomDesign(
      name: 'fight',
      width: 30,
      depth: 20,
      height: 5,
      floor: 'dgRuinFlags',
      walls: 'dgRuinCourses',
      ceiling: 'beams',
      openings: [
        door('in', RoomWall.left, 10),
        door('out', RoomWall.back, 14, open: false),
      ],
    );
    fight = put(fight, [
      ('dgPillar', 4, 3, 0),
      ('dgPillar', 24, 3, 0),
      ('dgPillarBroken', 25, 14, 0),
      ('dwBrazier', 11, 1, 0),
      ('dwBrazier', 18, 1, 0),
      ('dgRubble', 26, 10, 0),
      ('dgCrystals', 1, 1, 0),
      ('dwPortcullis', 14, 1, 0),
    ], state: on);

    final v = Vector3.new;
    final panels = [
      Panel(
        '1  The bus',
        'A tiny kei van stops for you. Inside it is huge. Meet a friend, learn to walk and jump.',
        bus,
        0.12,
        -0.55,
        11.0,
        v(0, 0.1, 0.5),
        () async => [
          await person(girl, 'walk', 0.2, v(-3.4, 0, 0.1), math.pi / 2),
          await person(friend, 'wave', 0.45, v(0.4, 0, 0.3), -math.pi / 2),
        ],
        [v(-7, 0.05, 0.2), v(-4, 0.05, 0.2), v(0, 0.05, 0), v(5.6, 0.05, 0)],
      ),
      Panel(
        '2  The hall',
        'The way in. The head teacher talks. Find the first coins, then follow your friend to class.',
        hall,
        0.16,
        -0.52,
        15.0,
        v(0, 0.9, 0.2),
        () async => [
          await person(girl, 'run', 0.3, v(-3.5, 0, 1.9), math.pi / 2),
          await person(friend, 'pointWay', 0.5, v(3.6, 0, 0.9), -0.6),
          await person(teacher, 'talk', 0.4, v(0, 1.6, -3.0), 0),
        ],
        [
          v(-8, 0.05, 2),
          v(-3, 0.05, 2),
          v(0, 0.05, 2.4),
          v(4, 0.05, 2.2),
          v(8, 0.05, 2),
        ],
      ),
      Panel(
        '3  The obstacle course',
        'Jump the moving platforms, push the block on the plate, run over tiles that fall.',
        course,
        0.1,
        -0.48,
        17.5,
        v(0, 0.9, 0.3),
        () async => [
          await person(girl, 'jumpBig', 0.5, v(-6.6, 2.2, 0.0), math.pi / 2),
          for (final (x0, x1) in [(-8.0, -3.5), (1.0, 7.5)])
            Node(
              mesh: planeMesh(x1 - x0, 7),
              material: Surface(color: 0xFF1E6E8C, lit: false),
              position: v((x0 + x1) / 2, 0.12, 0),
            ),
        ],
        [
          v(-11, 2.1, 0),
          v(-8.4, 2.1, 0),
          v(-7, 3.0, -0.4),
          v(-5.7, 2.4, 0.5),
          v(-4.5, 3.0, 1),
          v(-2.8, 2.1, 0.5),
          v(0.6, 2.1, 0.5),
          v(2, 2.9, 0.5),
          v(3.6, 2.9, -0.3),
          v(5, 2.9, 0.4),
          v(6.6, 3.4, 0),
          v(8.4, 3.1, 0),
          v(10.8, 3.1, 0),
        ],
        lift: {'dwPlatform': v(0, 1.8, 0), 'dwCrumbleTile': v(0, 1.9, 0)},
        marks: [
          ('moving', v(-7.1, 1.0, 1.4)),
          ('push', v(-1.6, 3.6, -2)),
          ('falling', v(3.2, 1.0, 1.4)),
        ],
      ),
      Panel(
        '4  The summoning class',
        'The spell game: press each button as the spark passes it. Three rounds. Then your spider appears.',
        cls,
        0.0,
        -0.45,
        9.0,
        v(0, 0.75, 0),
        () async => [
          await person(
            girl,
            'vapeSummonGround',
            0.55,
            v(-2.0, 0, 1.2),
            2.0,
            wand: 'steelPen',
          ),
          await person(teacher, 'clap', 0.4, v(2.3, 0, -1.2), -1.0),
          await beast(
            'spider',
            'Peacock Jumper',
            'idle',
            0.3,
            v(0, 0.15, 0),
            -0.6,
            1.6,
          ),
        ],
        [],
      ),
      Panel(
        '5  The first fight',
        'Slimes in the old cellar. You cast, the spider jumps in. Win and the gate opens.',
        fight,
        0.12,
        -0.45,
        11.0,
        v(0, 0.6, 0.4),
        () async => [
          await person(
            girl,
            'vapeCast',
            0.7,
            v(-3.0, 0, 1.6),
            1.5,
            wand: 'steelPen',
          ),
          await beast(
            'spider',
            'Peacock Jumper',
            'legSpear',
            0.35,
            v(-0.4, 0, 0.6),
            1.5,
            1.6,
          ),
          await beast('slime', '', 'idle', 0.2, v(2.2, 0, 0.4), -1.5, 1.5),
          await beast(
            'slime',
            MonsterKit.of('slime')!.presets[16].name,
            'idle',
            0.6,
            v(3.4, 0, 2.2),
            -1.7,
            1.8,
          ),
          await beast(
            'slime',
            MonsterKit.of('slime')!.presets[18].name,
            'idle',
            0.4,
            v(3.6, 0, -1.6),
            -1.3,
            1.6,
          ),
        ],
        [v(-7.4, 0.05, 0.6), v(-4, 0.05, 1.6)],
      ),
    ];
    final h = top + panels.length * (ph + cap);
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(0xFF241C38),
      );
    text(
      canvas,
      'The first small piece: the route',
      24,
      16,
      size: 42,
      bold: true,
    );
    text(
      canvas,
      'A sketch made from things we already have. About 12 minutes to play.',
      24,
      72,
      size: 25,
      color: 0xFFBFB4DC,
    );
    final renderer = Renderer();
    const look = RenderOptions(lowRes: 0, wobble: false, fog: false);
    for (final (i, p) in panels.indexed) {
      final y = top + i * (ph + cap);
      final view = await instantiateRoom(buildRoomModel(p.room));
      final cam = Camera(yaw: p.yaw, pitch: p.pitch, fov: 40, near: 0.05);
      cam.position = p.aim - cam.forward * p.dist;
      view.cutaway(cam.forward);
      void walk(Node n) {
        for (final e in p.lift.entries) {
          for (final o in p.room.objects) {
            if (o.type == e.key && n.name == 'obj_${o.id}')
              n.position = n.position + e.value;
          }
        }
        for (final c in [...n.children]) {
          walk(c);
        }
      }

      walk(view.root);
      final scene = Scene(
        sky: 0xFF17122A,
        ambient: 0xFF8A84A0,
        sunDirection: Vector3(-0.3, -1, -0.5),
        sunColor: 0xFFFFE8C8,
        fogNear: 200,
        fogFar: 300,
      )..root.add(view.root);
      view.light(scene);
      for (final n in await p.people()) {
        scene.root.add(n);
      }
      canvas
        ..save()
        ..translate(0, y + cap)
        ..clipRect(const ui.Rect.fromLTWH(0, 0, w, ph));
      renderer.paint(canvas, const ui.Size(w, ph), scene, cam, look);
      final pts = [for (final q in p.path) project(cam, q)].nonNulls.toList();
      final dot = ui.Paint()..color = const ui.Color(0xFFFFD23C);
      for (var k = 0; k + 1 < pts.length; k++) {
        final n = math.max(1, ((pts[k + 1] - pts[k]).distance / 20).round());
        for (var j = 0; j < n; j++) {
          canvas.drawCircle(ui.Offset.lerp(pts[k], pts[k + 1], j / n)!, 5, dot);
        }
      }
      if (pts.length > 1) {
        final a = pts.last, dir = (pts.last - pts[pts.length - 2]).direction;
        final path = ui.Path()
          ..moveTo(a.dx + 18 * math.cos(dir), a.dy + 18 * math.sin(dir))
          ..lineTo(
            a.dx + 16 * math.cos(dir + 2.3),
            a.dy + 16 * math.sin(dir + 2.3),
          )
          ..lineTo(
            a.dx + 16 * math.cos(dir - 2.3),
            a.dy + 16 * math.sin(dir - 2.3),
          )
          ..close();
        canvas.drawPath(path, dot);
      }
      for (final (s, q) in p.marks) {
        final o = project(cam, q)!;
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(
            ui.Rect.fromLTWH(o.dx - 8, o.dy - 4, s.length * 15.0 + 18, 36),
            const ui.Radius.circular(8),
          ),
          ui.Paint()..color = const ui.Color(0xCC241C38),
        );
        text(canvas, s, o.dx, o.dy, size: 24);
      }
      if (i == 0) {
        // The van outside, in a corner.
        final car = await buildCar(
          CarKit.repair(CarDesign(parts: {'body': 'keiVan'})),
        );
        final s2 =
            Scene(
                sky: 0xFF3A3560,
                ambient: 0xFFA09AB8,
                sunDirection: Vector3(-0.4, -1, -0.5),
                sunColor: 0xFFFFE8C8,
                fogNear: 200,
                fogFar: 300,
              )
              ..root.add(
                Node(
                  mesh: planeMesh(40, 40),
                  material: Surface(color: 0xFF4A4660, lit: false),
                  layer: -1,
                ),
              )
              ..root.add(car.root);
        final c2 = Camera(yaw: 0.7, pitch: -0.2, fov: 24, near: 0.05);
        c2.position = Vector3(0, 0.85, 0) - c2.forward * 9.5;
        const r = ui.Rect.fromLTWH(756, 14, 310, 200);
        canvas
          ..save()
          ..translate(r.left, r.top)
          ..clipRect(ui.Rect.fromLTWH(0, 0, r.width, r.height));
        renderer.paint(canvas, r.size, s2, c2, look);
        canvas.restore();
        canvas.drawRect(
          r,
          ui.Paint()
            ..style = ui.PaintingStyle.stroke
            ..strokeWidth = 4
            ..color = const ui.Color(0xFFFFD23C),
        );
        text(canvas, 'outside', r.left + 10, r.top + 6, size: 22);
      }
      canvas.restore();
      renderer.clearCache();
      text(canvas, p.title, 24, y + 8, size: 34, bold: true, color: 0xFFFFD23C);
      text(canvas, p.sub, 24, y + 52, size: 25);
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    File('$out/route.png').writeAsBytesSync(
      (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer
          .asUint8List(),
    );
  }, timeout: const Timeout(Duration(minutes: 15)));
}
