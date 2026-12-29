// The first small piece as the player sees it: from behind the girl, in the
// PS1 look, drawn from real creator models.
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_kit/font_kit.dart';
import 'package:game_ui_kit/game_ui_kit.dart';
import 'package:item_kit/item_kit.dart';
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

/// A coin from the Item Creator, [r] metres across half, turned to [yaw].
Future<Node> coin(
  String name,
  Vector3 at, {
  double r = 0.2,
  double yaw = 0,
}) async {
  final d = ItemKit.presetsOf('coin').firstWhere((p) => p.name == name);
  final item = await buildItemNode(ItemKit.repair(d));
  const real = 0.021;
  return Node(
      name: 'coin',
      position: at - v(0, r, 0),
      rotation: Quaternion.axisAngle(v(0, 1, 0), yaw),
    )
    ..scale = Vector3.all(r / real)
    ..add(item.root);
}

/// One picture of a Game UI piece, [k] screen dots to a dot.
Future<void> piece(
  ui.Canvas c,
  Px p,
  double x,
  double y,
  double k, {
  int cut = 0,
  double? width,
}) async {
  final done = Completer<ui.Image>();
  final argb = Uint32List.fromList([
    for (final q in p.px)
      if (q >> 24 == 0) 0 else q,
  ]);
  ui.decodeImageFromPixels(
    argb.buffer.asUint8List(),
    p.w,
    p.h,
    ui.PixelFormat.bgra8888,
    done.complete,
  );
  final img = await done.future;
  final wide = width ?? p.w * k;
  void part(double sx, double sw, double dx, double dw) => c.drawImageRect(
    img,
    ui.Rect.fromLTWH(sx, 0, sw, p.h * 1.0),
    ui.Rect.fromLTWH(x + dx, y, dw, p.h * k),
    ui.Paint(),
  );
  final e = cut * k;
  if (cut > 0) {
    part(0, cut * 1.0, 0, e);
    part(p.w - cut * 1.0, cut * 1.0, wide - e, e);
  }
  part(cut * 1.0, p.w - cut * 2.0, e, wide - e * 2);
}

UiPiece uiPiece(String id) =>
    uiPieces(uiThemes.firstWhere((t) => t.id == 'neon'))
        .firstWhere((p) => p.id == id);

/// Health and coins, in Game UI pieces, with the coin's own model beside
/// its count.
Future<void> hud(ui.Canvas c, double full, int coins) async {
  const k = 5.0, wide = 300.0;
  final fill = uiPiece('bar_fill');
  await piece(
    c,
    uiPiece('bar_frame').frames.first,
    36,
    32,
    k,
    cut: 3,
    width: wide,
  );
  await piece(
    c,
    fill.frames[fill.frameNames!.indexOf('hp')],
    36 + 2 * k,
    32 + 2 * k,
    k,
    width: (wide - 4 * k) * full,
  );
  const o = ui.Rect.fromLTWH(38, 88, 68, 68);
  final scene = Scene(
    sky: 0xFF000000,
    ambient: 0xFFFFFFFF,
    sunColor: 0xFF000000,
    fogNear: 200,
    fogFar: 300,
  )..root.add(await coin('Holo Ghost POG', v(0, 0, 0)));
  c
    ..save()
    ..clipPath(ui.Path()..addOval(o))
    ..translate(o.left, o.top);
  Renderer().paint(
    c,
    o.size,
    scene,
    Camera(position: v(0, 0, 0.57), fov: 40, near: 0.05),
    const RenderOptions(lowRes: 34),
  );
  c.restore();
  final digits = uiPiece('digits_hud');
  var x = 122.0;
  for (final ch in '$coins'.split('')) {
    final i = digits.glyphs!.indexOf(ch);
    await piece(c, digits.frames[i], x, 122 - digits.frames[i].h * 2.5, 5);
    x += (digits.glyphWidths![i] + 1) * 5;
  }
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
    this.lights = const [],
    this.lamps = 1,
    this.fog = 0xFF2A3550,
    this.horizon,
    this.far,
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

  /// Extra lights: (x, y, z, colour, range, strength).
  final List<(double, double, double, int, double, double)> lights;
  final int fog;

  /// How bright the room's own lamps burn (1: as built).
  final double lamps;
  final int? horizon;

  /// An outdoor area drawn round the room, for what stands past its walls.
  final RoomDesign? far;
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

    // 2: 14 x 16 m: the head teacher's seat up wide steps, a gallery on
    // columns down one side, windows down the other.
    var hall = RoomDesign(
      name: 'hall',
      width: 28,
      depth: 32,
      height: 7,
      floor: 'palaceChecker',
      walls: 'dgRuinRose',
      ceiling: 'dgRuinRose',
      vaulted: true,
      openings: [
        hole('l', RoomWall.left, 14),
        for (final (i, z) in [9, 11, 19, 21, 25, 27].indexed)
          hole(
            'w$i',
            RoomWall.left,
            z,
            kind: OpeningKind.window,
            width: 2,
            style: 'arch',
          ),
      ],
      decks: const [
        RoomDeck(
          id: 'd1',
          x: 0,
          z: 0,
          width: 28,
          depth: 7,
          height: 1.4,
          solid: true,
          lip: 0,
          stairs: [RoomStair(id: 's1', side: RoomWall.front, at: 9, width: 10)],
        ),
        RoomDeck(id: 'd2', x: 0, z: 8, width: 5, depth: 24, height: 3.2),
      ],
    );
    hall = put(hall, [
      ('hlRunner', 12, 12, 0),
      ('hlRunner', 12, 20, 0),
      ('dwBrazier', 6, 8, 0),
      ('dwBrazier', 20, 8, 0),
      ('hlUrn', 9, 13, 0),
      ('hlUrn', 18, 13, 0),
      ('avChest', 25, 14, 3),
      ('tsPlanter', 19, 22, 0),
    ], state: on);
    hall = put(
      hall,
      [
        ('hlThrone', 13, 0, 0),
        ('tsColumn', 10, 1, 0),
        ('tsColumn', 16, 1, 0),
        ('avBanner', 4, 1, 0),
        ('avBanner', 22, 1, 0),
        ('avBanner', 8, 1, 0),
        ('avBanner', 18, 1, 0),
        ('dwBrazier', 1, 4, 0),
        ('dwBrazier', 25, 4, 0),
      ],
      level: 1,
      state: on,
    );

    // 3: a cloistered yard under the open sky, stones to hop across to the
    // door at the foot of the tower.
    var yard = RoomDesign(
      name: 'yard',
      width: 28,
      depth: 42,
      height: 6,
      floor: 'grass',
      walls: 'dgRuinBlocks',
      openings: [
        for (final wall in [RoomWall.left, RoomWall.right])
          for (final z in [10, 15, 20, 25, 30])
            hole(
              '${wall.name}$z',
              wall,
              z,
              kind: OpeningKind.window,
              width: 2,
              style: 'arch',
            ),
      ],
      decks: const [
        RoomDeck(
          id: 'd1',
          x: 6,
          z: 34,
          width: 12,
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
          depth: 7,
          height: 1.8,
          solid: true,
          lip: 0,
          finish: 'dgRuinRose',
        ),
        RoomDeck(id: 'd2', x: 0, z: 8, width: 4, depth: 26, height: 3),
        RoomDeck(id: 'd3', x: 24, z: 8, width: 4, depth: 26, height: 3),
      ],
    );
    yard = put(yard, [
      for (final (x, z) in [(9, 26), (15, 21), (10, 16)])
        for (final (a, b) in [(0, 0), (2, 0), (0, 2), (2, 2)])
          ('dwPushBlock', x + a, z + b, 0),
      ('dwPlatform', 15, 14, 0),
      ('dwPlatform', 12, 11, 0),
      ('dwCrumbleTile', 14, 8, 0),
      ('tsFountain', 18, 26, 0),
      ('ntTreeCypress', 21, 9, 0),
      ('tsPlanter', 5, 26, 1),
      ('tsBench', 21, 18, 1),
      ('ntFlowerMound', 7, 14, 0),
      ('ntFlowerMound', 20, 14, 0),
      ('ntFlowerMound', 6, 31, 0),
    ], state: on);
    yard = put(yard, [
      ('dwStoneDoor', 13, 0, 0),
      ('vgArch', 11, 1, 0),
      ('tsColumn', 8, 0, 0),
      ('tsColumn', 18, 0, 0),
      ('avBanner', 5, 0, 0),
      ('avBanner', 21, 0, 0),
      ('dwBrazier', 8, 4, 0),
      ('dwBrazier', 18, 4, 0),
      ('ntBushCone', 1, 1, 0),
      ('ntBushCone', 25, 1, 0),
    ], level: 1);
    // What stands past the yard's walls: the school's towers and domes.
    const yardFar = RoomDesign(
      name: 'far',
      width: 120,
      depth: 120,
      height: 3,
      floor: 'grass',
      walls: 'hedge',
      outdoor: true,
      fence: 0,
      openings: [],
      buildings: [
        AreaBuilding(
          id: 't1',
          x: 53,
          z: 20,
          width: 14,
          depth: 14,
          form: BuildingForm.tower,
          floors: 4,
          storey: 4,
          upper: UpperFloors.portholes,
          ground: GroundFloor.plain,
          wallColour: 0xFFF2D8B0,
          roofColour: 0xFFE8663C,
          accent: 0xFF2E9C94,
          sign: false,
        ),
        AreaBuilding(
          id: 't2',
          x: 28,
          z: 14,
          width: 20,
          depth: 20,
          form: BuildingForm.cone,
          floors: 2,
          storey: 4,
          upper: UpperFloors.portholes,
          ground: GroundFloor.plain,
          wallColour: 0xFFF0A890,
          roofColour: 0xFF2E9C94,
          sign: false,
        ),
        AreaBuilding(
          id: 't3',
          x: 72,
          z: 16,
          width: 20,
          depth: 20,
          form: BuildingForm.dome,
          floors: 2,
          storey: 4,
          upper: UpperFloors.portholes,
          ground: GroundFloor.plain,
          wallColour: 0xFFB8D8E8,
          roofColour: 0xFFF2B63C,
          sign: false,
        ),
      ],
    );

    // 4: a small round-topped classroom: desks down both sides, the circle
    // in the middle, the teacher's jars and tubes along the far wall.
    var cls = RoomDesign(
      name: 'class',
      width: 20,
      depth: 22,
      height: 4.6,
      floor: 'phBoardFloor',
      walls: 'pkPaperStars',
      ceiling: 'dgSewerBrick',
      vaulted: true,
      openings: [
        for (final wall in [RoomWall.left, RoomWall.right])
          for (final z in [3, 9, 15])
            hole(
              '${wall.name}$z',
              wall,
              z,
              kind: OpeningKind.window,
              width: 2,
              style: 'arch',
            ),
      ],
    );
    cls = put(cls, [
      ('skRug', 8, 8, 0),
      ('dwWarpPlate', 9, 9, 0),
      ('bkTube', 1, 0, 0),
      ('bkTube', 16, 0, 0),
      ('shelf', 4, 0, 0),
      ('inGlassCabinet', 13, 0, 0),
      ('avBanner', 7, 0, 0),
      ('avBanner', 11, 0, 0),
      ('dwBrazier', 9, 1, 0),
      ('avCrystalBall', 6, 2, 0),
      ('avCrystalBall', 13, 2, 0),
      ('skDoorDesk', 2, 5, 1),
      ('skDoorDesk', 2, 11, 1),
      ('skDoorDesk', 16, 5, 3),
      ('skDoorDesk', 16, 11, 3),
      ('ktSchoolChair', 1, 6, 1),
      ('ktSchoolChair', 1, 12, 1),
      ('ktSchoolChair', 18, 7, 3),
      ('ktSchoolChair', 18, 13, 3),
      ('dgCrystals', 0, 16, 0),
      ('dwCage', 4, 3, 0),
      ('ktJarShelves', 0, 7, 1),
      ('ktJarShelves', 19, 7, 3),
    ], state: on);
    cls = put(cls, [('skPendant', 6, 7, 0), ('skPendant', 13, 7, 0)]);

    // 5: the old cellar: a brick vault, a ledge down each side, the gate
    // under its arch at the far end.
    var cellar = RoomDesign(
      name: 'cellar',
      width: 20,
      depth: 30,
      height: 4.6,
      floor: 'dgRuinFlags',
      walls: 'dgSewerBrick',
      ceiling: 'dgSewerBrick',
      vaulted: true,
      openings: [hole('out', RoomWall.back, 8, open: false)],
      decks: const [
        RoomDeck(
          id: 'l',
          x: 0,
          z: 0,
          width: 3,
          depth: 30,
          height: 1,
          solid: true,
          lip: 0,
          finish: 'dgRuinCourses',
        ),
        RoomDeck(
          id: 'r',
          x: 17,
          z: 0,
          width: 3,
          depth: 30,
          height: 1,
          solid: true,
          lip: 0,
          finish: 'dgRuinCourses',
        ),
      ],
    );
    cellar = put(cellar, [
      ('dwPortcullis', 8, 1, 0),
      ('vgArch', 7, 2, 0),
      ('dwBrazier', 4, 3, 0),
      ('dwBrazier', 14, 3, 0),
      ('dgPillar', 3, 8, 0),
      ('dgPillar', 15, 8, 0),
      ('dgPillar', 3, 17, 0),
      ('dgPillar', 15, 17, 0),
      ('dgGrate', 9, 9, 0),
      ('dgGrate', 9, 19, 0),
      ('dgRubble', 13, 12, 0),
      ('dgFallenBlocks', 4, 21, 0),
      ('vgBarrel', 15, 22, 0),
      ('dwCage', 5, 12, 0),
    ], state: on);
    cellar = put(
      cellar,
      [
        ('dgCrystals', 0, 12, 0),
        ('dgCrystals', 18, 5, 0),
        ('vgBarrel', 0, 3, 0),
        ('vgBarrel', 0, 20, 0),
        ('crate', 1, 6, 0),
        ('vgBarrel', 18, 14, 0),
        ('dgStalagmites', 18, 20, 0),
        ('avLantern', 1, 16, 0),
        ('avLantern', 18, 10, 0),
      ],
      level: 1,
      state: on,
    );

    final busEye = v(0.35, 1.75, 6.6), yardEye = v(-0.5, 3.45, 9.3);
    final shots = [
      Shot(
        '1  The bus',
        'The tiny van is huge inside. Walk, look round, pick up coins.',
        bus,
        busEye,
        v(-0.1, 1.05, 0),
        () async => [
          for (final (i, z) in [2.2, 1.2, 0.2, -0.8].indexed)
            await coin('Holo Ghost POG', v(-1.55, 0.6, z), yaw: 0.5 - i * 0.25),
          await person(girl, 'walk', 0.2, v(-0.05, 0, 3.9), away),
          await person(friend, 'wave', 0.45, v(0.75, 0, -0.6), -0.2),
        ],
        over: (c, at) async {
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
          await person(girl, 'idle', 0.3, v(1.75, 0, 1.6), away + 0.7),
          await person(teacher, 'talk', 0.4, v(-0.55, 0, 0.1), 0.75),
        ],
        over: (c, at) => talk(
          c,
          'You are late. Good. Only boring people are on time. '
          'Your first class is across the yard. Mind the gaps.',
        ),
        ambient: 0xFF2C2844,
        sun: 0xFF000000,
        lights: [
          (-6.3, 1.6, -2.5, 0xFF6FA8FF, 7, 1.5),
          (-6.3, 1.6, 3.5, 0xFF6FA8FF, 7, 1.5),
          (0, 2.6, -6.2, 0xFFFFC070, 4, 1.3),
        ],
      ),
      Shot(
        '3  The yard',
        'The way to class: jump the stones. Some move, some fall.',
        yard,
        yardEye,
        v(0.35, 1.7, 0),
        () async => [
          for (final (i, p) in [
            v(-1.5, 1.8, 3.5),
            v(1.5, 1.8, 1),
            v(-1, 1.8, -1.5),
            v(1, 2.0, -3.25),
            v(-0.5, 2.0, -4.75),
            v(0.5, 2.3, -6.25),
          ].indexed)
            await coin(
              i == 5 ? 'Chrome Slammer' : 'Holo Ghost POG',
              p,
              r: i == 5 ? 0.32 : 0.24,
              yaw: 0.5 - i * 0.2,
            ),
          await person(girl, 'jumpBig', 0.5, v(-1.5, 1.35, 5.6), away),
        ],
        sky: 0xFF2C6CD8,
        horizon: 0xFFBFE4F4,
        fog: 0xFFBFE4F4,
        ambient: 0xFF8E90B0,
        sun: 0xFFFFE6B8,
        open: true,
        far: yardFar,
        lift: {'dwPlatform': v(0, 1.0, 0), 'dwCrumbleTile': v(0, 1.4, 0)},
        over: (c, at) async {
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
        ambient: 0xFF2E2850,
        sun: 0xFF000000,
        lamps: 0.5,
        lights: [
          (0, 0.9, -0.4, 0xFF7CF0FF, 5, 2),
          (-4.6, 1.6, -3.5, 0xFF6FA8FF, 4, 1.3),
          (4.6, 1.6, -3.5, 0xFF6FA8FF, 4, 1.3),
          (-4.6, 1.6, 2.5, 0xFF6FA8FF, 4, 1.3),
          (4.6, 1.6, 2.5, 0xFF6FA8FF, 4, 1.3),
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
          for (final (i, id) in const ['a', 'b', 'x', 'y', 'a'].indexed) {
            final a = -math.pi / 2 + i * 2 * math.pi / 5;
            final p = o + ui.Offset(math.cos(a), math.sin(a)) * r;
            final b = uiPiece('face_$id').frames[i == 0 ? 1 : 0];
            await piece(c, b, p.dx - b.w * 3, p.dy - b.h * 3, 6);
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
          await beast('slime', '', 'idle', 0.6, v(-1.0, 0, -2.4), 0.3, 2.0),
          await beast('slime', '', 'idle', 0.4, v(2.4, 0, -2.6), -0.3, 1.8),
        ],
        ambient: 0xFF2E3250,
        sun: 0xFF000000,
        lamps: 0.7,
        lights: [
          (-4.2, 1.9, -1.3, 0xFFB070FF, 4, 1.6),
          (4.2, 1.9, -4.8, 0xFFB070FF, 4, 1.6),
          (0, 1.2, -1.5, 0xFF70F090, 4, 0.9),
          (0.5, 2.6, 5.5, 0xFFFFB878, 6, 0.9),
        ],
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
        skyHorizon: p.horizon,
        ambient: p.ambient,
        sunDirection: Vector3(-0.3, -1, -0.5),
        sunColor: p.sun,
        fogColor: p.fog,
        fogNear: 14,
        fogFar: 60,
      );
      if (p.far != null) {
        final far = await instantiateRoom(buildRoomModel(p.far!));
        for (final n in far.root.children) {
          if (!n.name.startsWith('building')) n.visible = false;
        }
        scene.root.add(far.root);
      }
      scene.root.add(view.root);
      view.light(scene);
      for (final l in scene.lights) {
        l.intensity *= p.lamps;
      }
      for (final (x, y, z, col, range, power) in p.lights) {
        scene.lights.add(
          PointLight(
            position: Vector3(x, y, z),
            color: col,
            range: range,
            intensity: power,
          ),
        );
      }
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
