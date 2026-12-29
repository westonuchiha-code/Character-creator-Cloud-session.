// The first small piece as the player sees it: from behind the girl, in the
// PS1 look, drawn from real creator models.
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_kit/font_kit.dart';
import 'package:room_kit/room_kit.dart';

import 'route_test.dart' show beast, person, put, text;

const out = String.fromEnvironment('OUT', defaultValue: '.');
const only = String.fromEnvironment('ONLY');
const w = 1080.0, ph = 760.0, cap = 112.0, top = 84.0;
final v = Vector3.new;
final font = buildFontById('dialog')!;

/// Pixel text, [k] screen dots to a font dot.
Future<void> pixels(
  ui.Canvas c,
  String s,
  double x,
  double y, {
  int k = 4,
  int color = 0xFFFFFFFF,
  double width = 1000,
}) async {
  final lay = font.layout(
    s,
    style: PixelTextStyle(color: color, shadow: 0xFF000000),
    maxWidth: width ~/ k,
  );
  final b = PixelBuffer(lay.width + 2, lay.height + 2);
  font.drawLayout(b, lay, 0, 0);
  final done = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    b.pixels.buffer.asUint8List(),
    b.width,
    b.height,
    ui.PixelFormat.bgra8888,
    done.complete,
  );
  final img = await done.future;
  c.drawImageRect(
    img,
    ui.Rect.fromLTWH(0, 0, b.width * 1.0, b.height * 1.0),
    ui.Rect.fromLTWH(x, y, b.width * k * 1.0, b.height * k * 1.0),
    ui.Paint(),
  );
}

void coin(ui.Canvas c, double x, double y, double r) {
  c
    ..drawCircle(
      ui.Offset(x, y),
      r,
      ui.Paint()..color = const ui.Color(0xFF6A3C08),
    )
    ..drawCircle(
      ui.Offset(x, y),
      r * 0.85,
      ui.Paint()..color = const ui.Color(0xFFFFC62E),
    )
    ..drawCircle(
      ui.Offset(x - r * .2, y - r * .2),
      r * 0.4,
      ui.Paint()..color = const ui.Color(0xFFFFF0A0),
    );
}

/// Health (a wand's tank) and coins, all the player ever sees on screen.
Future<void> hud(ui.Canvas c, double full, int coins) async {
  void box(double x, double y, double bw, double bh, int col) => c.drawRect(
    ui.Rect.fromLTWH(x, y, bw, bh),
    ui.Paint()..color = ui.Color(col),
  );
  box(40, 32, 44, 132, 0xFF1A1428);
  box(52, 20, 20, 16, 0xFFE8E0F0);
  box(46, 38, 32, 120, 0xFF4A4460);
  box(46, 38 + 120 * (1 - full), 32, 120 * full, 0xFFB45CFF);
  box(50, 38 + 120 * (1 - full), 6, 120 * full, 0xFFE4BCFF);
  coin(c, 122, 58, 22);
  await pixels(c, '$coins', 154, 30, k: 4);
}

Future<void> talk(ui.Canvas c, String s) async {
  final p = ui.Paint()..color = const ui.Color(0xFF000000);
  c
    ..drawRect(const ui.Rect.fromLTWH(0, 0, w, 76), p)
    ..drawRect(const ui.Rect.fromLTWH(0, ph - 150, w, 150), p);
  await pixels(c, s, 50, ph - 128, k: 3);
}

class Shot {
  Shot(
    this.title,
    this.sub,
    this.room,
    this.eye,
    this.look,
    this.people, {
    this.fov = 62,
    this.sky = 0xFF17122A,
    this.ambient = 0xFF8A84A0,
    this.sun = 0xFFFFE8C8,
    this.open = false,
    this.lift = const {},
    this.over,
  });
  final String title, sub;
  final RoomDesign room;
  final Vector3 eye, look;
  final Future<List<Node>> Function() people;
  final double fov;
  final int sky, ambient, sun;
  final bool open;
  final Map<String, Vector3> lift;
  final Future<void> Function(ui.Canvas, ui.Offset? Function(Vector3))? over;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('player view', () async {
    final l = FontLoader('Sheet');
    for (final p in [
      '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
    ]) {
      if (File(p).existsSync()) {
        l.addFont(
          Future.value(ByteData.sublistView(File(p).readAsBytesSync())),
        );
      }
    }
    await l.load();
    final girl = junoDesign,
        friend = castDesigns.firstWhere((d) => d.name == 'Lima'),
        teacher = castDesigns.firstWhere((d) => d.name == 'Malt');
    const on = <String, Object?>{'on': true};
    const away = math.pi;
    RoomOpening hole(
      String id,
      RoomWall wall,
      int at, {
      OpeningKind kind = OpeningKind.door,
      int width = 3,
      String style = 'archway',
      bool open = true,
    }) => RoomOpening(
      id: id,
      kind: kind,
      wall: wall,
      at: at,
      width: width,
      style: style,
      open: open,
    );

    // 1: 6 x 16 m, looking down its length.
    var bus = RoomDesign(
      name: 'bus',
      width: 12,
      depth: 32,
      height: 3.4,
      floor: 'pkCarpet',
      walls: 'phLeatherWall',
      ceiling: 'phPaperCeiling',
      vaulted: true,
      openings: [
        for (final (i, z) in [2, 8, 14, 20].indexed) ...[
          hole(
            'l$i',
            RoomWall.left,
            z,
            kind: OpeningKind.window,
            width: 4,
            style: 'slider',
          ),
          hole(
            'r$i',
            RoomWall.right,
            z,
            kind: OpeningKind.window,
            width: 4,
            style: 'slider',
          ),
        ],
        hole('out', RoomWall.back, 4),
      ],
    );
    bus = put(bus, [
      for (final z in [1, 9, 17]) ('hlRunner', 4, z, 0),
      for (final z in [2, 8, 14, 20]) ('inSofa', 0, z, 1),
      for (final z in [2, 8, 14, 20]) ('inSofa', 10, z, 3),
      for (final z in [6, 12, 18]) ('floorLamp', 0, z, 0),
      for (final z in [6, 12, 18]) ('floorLamp', 11, z, 0),
    ], state: on);

    // 2: 14 x 16 m, wide steps up to the head teacher.
    var hall = RoomDesign(
      name: 'hall',
      width: 28,
      depth: 32,
      height: 7,
      floor: 'palaceChecker',
      walls: 'dgRuinRose',
      ceiling: 'beams',
      openings: [hole('l', RoomWall.left, 14), hole('r', RoomWall.right, 14)],
      decks: const [
        RoomDeck(
          id: 'd1',
          x: 0,
          z: 0,
          width: 28,
          depth: 8,
          height: 2,
          solid: true,
          lip: 0,
          stairs: [RoomStair(id: 's1', side: RoomWall.front, at: 10, width: 8)],
        ),
      ],
    );
    hall = put(hall, [
      ('hlRunner', 12, 18, 0),
      ('dgPillar', 5, 12, 0),
      ('dgPillar', 21, 12, 0),
      ('dgPillar', 5, 20, 0),
      ('dgPillar', 21, 20, 0),
      ('dwBrazier', 7, 9, 0),
      ('dwBrazier', 19, 9, 0),
      ('avChest', 24, 18, 3),
    ], state: on);
    hall = put(hall, [
      ('hlThrone', 13, 0, 0),
      ('avBanner', 4, 1, 0),
      ('avBanner', 8, 1, 0),
      ('avBanner', 18, 1, 0),
      ('avBanner', 22, 1, 0),
    ], level: 1);

    // 3: a walled yard under the open sky, stones to hop across.
    var yard = RoomDesign(
      name: 'yard',
      width: 28,
      depth: 48,
      height: 6,
      floor: 'grass',
      walls: 'dgRuinBlocks',
      openings: [],
      decks: const [
        RoomDeck(
          id: 'd1',
          x: 9,
          z: 38,
          width: 10,
          depth: 7,
          height: 1.2,
          solid: true,
          lip: 0,
          finish: 'dgRuinRose',
        ),
        RoomDeck(
          id: 'd4',
          x: 0,
          z: 0,
          width: 28,
          depth: 6,
          height: 1.8,
          solid: true,
          lip: 0,
          finish: 'dgRuinRose',
        ),
      ],
    );
    yard = put(yard, [
      for (final (x, z) in [(12, 29), (17, 22), (10, 17)])
        for (final (a, b) in [(0, 0), (2, 0), (0, 2), (2, 2)])
          ('dwPushBlock', x + a, z + b, 0),
      ('dwPlatform', 16, 14, 0),
      ('dwPlatform', 12, 11, 0),
      ('dwCrumbleTile', 15, 8, 0),
    ], state: on);
    yard = put(
      yard,
      [('avBanner', 9, 1, 0), ('avBanner', 17, 1, 0), ('avChest', 13, 1, 0)],
      level: 1,
      state: on,
    );

    // 4: a small round-topped classroom.
    var cls = RoomDesign(
      name: 'class',
      width: 20,
      depth: 22,
      height: 4.6,
      floor: 'phBoardFloor',
      walls: 'dgSewerGrape',
      ceiling: 'beams',
      openings: [],
    );
    cls = put(cls, [
      ('shelf', 1, 0, 0),
      ('shelf', 3, 0, 0),
      ('shelf', 15, 0, 0),
      ('shelf', 17, 0, 0),
      ('avBanner', 7, 1, 0),
      ('avBanner', 12, 1, 0),
      ('avCrystalBall', 5, 1, 0),
      ('desk', 1, 5, 1),
      ('desk', 1, 9, 1),
      ('desk', 17, 5, 3),
      ('desk', 17, 9, 3),
      ('dwWarpPlate', 9, 9, 0),
      ('dwBrazier', 9, 1, 0),
    ], state: on);

    // 5: the old cellar.
    var cellar = RoomDesign(
      name: 'cellar',
      width: 20,
      depth: 30,
      height: 4.4,
      floor: 'dgRuinFlags',
      walls: 'dgRuinCourses',
      ceiling: 'dgRuinCourses',
      vaulted: true,
      openings: [hole('out', RoomWall.back, 8, open: false)],
    );
    cellar = put(cellar, [
      ('dgPillar', 2, 4, 0),
      ('dgPillar', 16, 4, 0),
      ('dgPillar', 2, 14, 0),
      ('dgPillar', 16, 14, 0),
      ('dwBrazier', 5, 1, 0),
      ('dwBrazier', 14, 1, 0),
      ('dwPortcullis', 8, 1, 0),
      ('dgCrystals', 0, 9, 0),
      ('dgRubble', 16, 9, 0),
    ], state: on);

    Future<void> coins(
      ui.Canvas c,
      ui.Offset? Function(Vector3) at,
      Vector3 eye,
      List<Vector3> list,
    ) async {
      for (final p in list) {
        final o = at(p);
        if (o != null) coin(c, o.dx, o.dy, 150 / (p - eye).length);
      }
    }

    final busEye = v(0.35, 1.75, 6.6), yardEye = v(0.75, 3.35, 9.3);
    final shots = [
      Shot(
        '1  The bus',
        'The tiny van is huge inside. Walk, look round, pick up coins.',
        bus,
        busEye,
        v(-0.1, 1.05, 0),
        () async => [
          await person(girl, 'walk', 0.2, v(-0.05, 0, 3.9), away),
          await person(friend, 'wave', 0.45, v(0.75, 0, -0.6), -0.2),
        ],
        over: (c, at) async {
          await coins(c, at, busEye, [
            for (final z in [2.2, 1.2, 0.2, -0.8]) v(-1.75, 0.45, z),
          ]);
          await hud(c, 1, 4);
        },
      ),
      Shot(
        '2  The hall',
        'Talking scenes: black bars, words underneath, a new camera angle.',
        hall,
        v(1.9, 1.45, 3.6),
        v(-0.7, 1.45, -2),
        () async => [
          await person(girl, 'idle', 0.3, v(1.35, 0, 1.5), away + 0.7),
          await person(teacher, 'talk', 0.4, v(-0.55, 0, 0.1), 0.75),
        ],
        over: (c, at) => talk(
          c,
          'You are late. Good. Only boring people are on time. '
          'Your first class is across the yard. Mind the gaps.',
        ),
        ambient: 0xFF6A6078,
        sun: 0xFFB89A78,
      ),
      Shot(
        '3  The yard',
        'The way to class: jump the stones. Some move, some fall.',
        yard,
        yardEye,
        v(0.1, 1.55, 0),
        () async => [
          await person(girl, 'jumpBig', 0.5, v(0.15, 1.35, 5.7), away),
        ],
        sky: 0xFF2C6CD8,
        ambient: 0xFFA8A6B8,
        open: true,
        lift: {'dwPlatform': v(0, 1.0, 0), 'dwCrumbleTile': v(0, 1.4, 0)},
        over: (c, at) async {
          await coins(c, at, yardEye, [
            v(-0.9, 1.5, 3.2),
            v(2.5, 1.6, 0),
            v(-1.0, 1.7, -2.4),
            v(2.0, 2.0, -4.5),
          ]);
          await hud(c, 0.8, 23);
        },
      ),
      Shot(
        '4  The summoning class',
        'The spell game: press each button as the spark reaches it.',
        cls,
        v(0.2, 1.9, 5.2),
        v(0, 1.05, -1),
        () async => [
          await person(
            girl,
            'vapeSummonGround',
            0.55,
            v(-0.9, 0, 2.3),
            away - 0.3,
            wand: 'steelPen',
          ),
          await person(teacher, 'clap', 0.4, v(2.0, 0, -1.6), -0.6),
          await beast(
            'spider',
            'Peacock Jumper',
            'idle',
            0.3,
            v(0, 0.12, -0.3),
            0.3,
            1.5,
          ),
        ],
        over: (c, at) async {
          const o = ui.Offset(w / 2, 330);
          const r = 235.0;
          c.drawCircle(
            o,
            r,
            ui.Paint()
              ..style = ui.PaintingStyle.stroke
              ..strokeWidth = 26
              ..color = const ui.Color(0x66B45CFF),
          );
          c.drawArc(
            ui.Rect.fromCircle(center: o, radius: r),
            -math.pi / 2,
            2.05,
            false,
            ui.Paint()
              ..style = ui.PaintingStyle.stroke
              ..strokeWidth = 12
              ..color = const ui.Color(0xFFE4A8FF),
          );
          const keys = [
            ('A', 0xFF3FBF5A),
            ('B', 0xFFE0483C),
            ('X', 0xFF3C7CE8),
            ('Y', 0xFFF0B828),
            ('A', 0xFF3FBF5A),
          ];
          for (final (i, (s, col)) in keys.indexed) {
            final a = -math.pi / 2 + i * 2 * math.pi / 5;
            final p = o + ui.Offset(math.cos(a), math.sin(a)) * r;
            c
              ..drawCircle(
                p,
                42,
                ui.Paint()..color = const ui.Color(0xFF1A1428),
              )
              ..drawCircle(p, 36, ui.Paint()..color = ui.Color(col));
            await pixels(c, s, p.dx - 14, p.dy - 30, k: 5);
          }
          const sa = -math.pi / 2 + 2.05;
          final s = o + ui.Offset(math.cos(sa), math.sin(sa)) * r;
          for (final (rr, col) in const [
            (30.0, 0x55FFFFFF),
            (18.0, 0xAAFFF0C0),
            (9.0, 0xFFFFFFFF),
          ]) {
            c.drawCircle(s, rr, ui.Paint()..color = ui.Color(col));
          }
        },
      ),
      Shot(
        '5  The first fight',
        'You cast, the spider jumps in. Beat the slimes and the gate opens.',
        cellar,
        v(0.5, 2.0, 6.7),
        v(0.1, 0.9, 0),
        () async => [
          await person(
            girl,
            'vapeCast',
            0.7,
            v(-0.5, 0, 3.7),
            away,
            wand: 'steelPen',
          ),
          await beast(
            'spider',
            'Peacock Jumper',
            'legSpear',
            0.35,
            v(0.9, 0, 1.5),
            away - 0.2,
            1.5,
          ),
          await beast('slime', '', 'idle', 0.2, v(0.7, 0, -0.6), 0, 1.7),
          await beast('slime', '', 'idle', 0.6, v(-1.6, 0, -1.6), 0.3, 2.0),
          await beast('slime', '', 'idle', 0.4, v(2.4, 0, -2.6), -0.3, 1.8),
        ],
        ambient: 0xFF6E6888,
        over: (c, at) => hud(c, 0.55, 31),
      ),
    ];
    final list = only.isEmpty
        ? shots
        : [
            for (final s in shots)
              if (only.contains(s.title[0])) s,
          ];

    final h = top + list.length * (ph + cap);
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(0xFF241C38),
      );
    text(canvas, 'What the player sees', 24, 18, size: 42, bold: true);
    const size = ui.Size(w, ph);
    for (final (i, p) in list.indexed) {
      final y = top + i * (ph + cap);
      final view = await instantiateRoom(buildRoomModel(p.room));
      final d = p.look - p.eye;
      final cam = Camera(
        position: p.eye,
        yaw: math.atan2(-d.x, -d.z),
        pitch: math.asin(d.y / d.length),
        fov: p.fov,
        near: 0.05,
      );
      view.cutawayAt(p.eye);
      void walk(Node n) {
        if (p.open && n.name == 'ceiling') n.visible = false;
        for (final o in p.room.objects) {
          final up = p.lift[o.type];
          if (up != null && n.name == 'obj_${o.id}') {
            n.position = n.position + up;
          }
        }
        for (final c in [...n.children]) {
          walk(c);
        }
      }

      walk(view.root);
      final scene = Scene(
        sky: p.sky,
        ambient: p.ambient,
        sunDirection: Vector3(-0.3, -1, -0.5),
        sunColor: p.sun,
        fogNear: 14,
        fogFar: 60,
      )..root.add(view.root);
      view.light(scene);
      for (final n in await p.people()) {
        scene.root.add(n);
      }
      canvas
        ..save()
        ..translate(0, y + cap)
        ..clipRect(ui.Offset.zero & size);
      final renderer = Renderer();
      renderer.paint(canvas, size, scene, cam, const RenderOptions());
      ui.Offset? at(Vector3 q) {
        final t = cam.view.transformed3(q);
        if (t.z > -0.05) return null;
        final f = ph / 2 / math.tan(cam.fov * math.pi / 360);
        return ui.Offset(w / 2 + t.x / -t.z * f, ph / 2 - t.y / -t.z * f);
      }

      await p.over?.call(canvas, at);
      canvas.restore();
      text(canvas, p.title, 24, y + 8, size: 34, bold: true, color: 0xFFFFD23C);
      text(canvas, p.sub, 24, y + 54, size: 27);
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    File('$out/player_view.png').writeAsBytesSync(
      (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer
          .asUint8List(),
    );
  }, timeout: const Timeout(Duration(minutes: 15)));
}
